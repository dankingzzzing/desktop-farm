extends "res://tests/yard_studio.gd"
## Captures the actual G planner and actual player camera on the same paved board.
## --road-baseline bypasses J13-only checks for comparable pre-change evidence.

func _board() -> Vector2i:
 for origin in [Vector2i(-4,21),Vector2i(8,15),Vector2i(13,20),Vector2i(-22,20),Vector2i(24,14)]:
  for z in range(-5,6):
   for x in range(-5,6):
    var at:Vector2i=origin+Vector2i(x,z)
    var legal:=true
    for row in 5:
     for col in 5:
      if not farm.yard.road_error(at+Vector2i(col,row)).is_empty():legal=false;break
     if not legal:break
    if legal:return at
 return Vector2i(999,999)

func _stroke_kind(kind:String,a:Vector2i,b:Vector2i)->void:
 studio.choose(kind)
 _mouse(_screen(Yard.center(a)),true)
 _mouse(_screen(Yard.center(b)),false)

func _blocked_square()->Vector2i:
 for origin in [Vector2i(-4,9),Vector2i(9,7),Vector2i(12,14),Vector2i(-10,16),Vector2i(-4,21)]:
  for z in range(-7,8):
   for x in range(-7,8):
    var p:=origin+Vector2i(x,z) as Vector2i
    var n:=0
    for i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
     if not farm.yard.road_error(p+i).is_empty():n+=1
    if n==1:return p
 return Vector2i(999,999)

func run()->void:
 print("J13_ROAD_PID ",OS.get_process_id())
 farm=root.get_node("Farm")
 if not farm.test_mode or not OS.get_cmdline_user_args().has("--save-dir="+farm.save_dir) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  quit(2);return
 if DisplayServer.get_name()!="headless":capture_dir=OS.get_environment("FARM_YARD_DIR")
 var baseline:bool=OS.get_cmdline_user_args().has("--road-baseline")
 preload("res://tests/established_farm.gd").prepare(farm)
 for id in farm.construction.ORDER:farm.construction.data().levels[id]=farm.construction.max_level(id)
 farm.coins=5000;farm.minute=760.;farm.muted=true;farm.weather="sun";farm.weather_mode="sun"
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 studio=game.building_editor.yard
 _key(KEY_G)
 await process_frame
 studio.set_process(false) # Isolated desktop cursor never drives the injected player event.
 studio.find_child("RoadWidth1",true,false).pressed.emit()
 var anchor:=_board()
 check(anchor.x!=999,"real 5x5 clear board")
 if anchor.x==999:quit(4);return
 print("J13_ROAD_ANCHOR ",anchor)
 studio.focus(Yard.center(anchor+Vector2i(2,2)),8.4)
 await process_frame
 _stroke_kind("stone",anchor,anchor+Vector2i(4,0))
 _stroke_kind("cobble",anchor+Vector2i(0,4),anchor+Vector2i(4,4))
 _stroke_kind("bluestone",anchor+Vector2i(2,0),anchor+Vector2i(2,4))
 _stroke_kind("bluestone",anchor+Vector2i(0,2),anchor+Vector2i(4,2))
 check(farm.yard.cells.size()==17,"mixed junction via actual G user input")
 var live:Dictionary=farm.yard.cells.duplicate()
 var money:int=farm.coins
 if not baseline:
  var maker=preload("res://scripts/yard_paving.gd")
  var joint:=anchor+Vector2i(2,2)
  check(maker._junction(live,joint),"neutral four-way slate junction")
  check(maker._bed_segments(live,joint).is_empty(),"no shoulder below internal four-way joint")
  var a:=anchor+Vector2i(1,0)
  var b:=a+Vector2i.RIGHT
  var left:Color=maker._bed_tone(live,a,Vector2(Yard.TILE*.5,0.))
  var right:Color=maker._bed_tone(live,b,Vector2(-Yard.TILE*.5,0.))
  check(left.is_equal_approx(right),"mixed substrate has identical shared edge tint")
  var road_root:Node3D=game.decorating.roads
  var beds:=road_root.find_children("ConnectedRoadbed","MeshInstance3D",true,false)
  var fragments:=0
  for bed:MeshInstance3D in beds:fragments+=bed.mesh.get_faces().size()/3
  check(fragments==live.size()*72 and road_root.find_children("*","CollisionObject3D",true,false).is_empty(),"one terrain-fitting union substrate; no new collision")
  check(maker._bed_segments({Vector2i.ZERO:"stone",Vector2i.RIGHT:"bluestone"},Vector2i.ZERO).size()==3,"adjacent mixed paving has only three outer edges")

 await _shot("01-mixed-planner")
 _key(KEY_G)
 await process_frame
 var field:Node3D=game.field_control
 if not field.active:game.toggle_field_mode()
 if not field.first_person.active:field.first_person.toggle()
 check(field.first_person.active,"actual first-person camera")
 var pos:=Yard.center(anchor+Vector2i(2,4))+Vector2(1.9,1.9)
 var objective:=Yard.center(anchor+Vector2i(2,2))
 field.position=Vector3(pos.x,field.floor_height(pos),pos.y)
 field.velocity=Vector2.ZERO;field.airborne=false;field.avatar.reset_feet()
 var d:=pos.direction_to(objective)
 game._camera_yaw=rad_to_deg(atan2(-d.x,-d.y));field.first_person.pitch=20.
 field.first_person.sync_camera()
 await _shot("02-first-person")
 if field.first_person.active:field.first_person.leave()
 _key(KEY_G);await process_frame
 studio.set_process(false)
 studio.find_child("RoadWidth2",true,false).pressed.emit()
 var conflict:=_blocked_square()
 print("J13_ROAD_CONFLICT ",conflict)
 check(conflict.x!=999,"real obstruction overlaps exactly one brush cell")
 if conflict.x==999:quit(5);return
 studio.focus(Yard.center(conflict)+Vector2(.375,.375),6.4);await process_frame
 studio.choose("stone")
 _mouse(_screen(Yard.center(conflict)),true)
 check(studio.painting and studio.patch.size()==4 and is_instance_valid(studio.ghost),"actual wide planner brush")
 if not baseline:
  check(studio.ghost.get_meta("blocked_count",-1)==1 and studio.ghost.get_meta("tile_count",-1)==4,"only actual conflicting preview cell marked; 3 remain valid")
  check(studio.catalog.status.text.contains("1 格") and studio.catalog.status.text.contains("整笔"),"status names atomic conflict")
 await _shot("03-obstacle-preview")
 _mouse(_screen(Yard.center(conflict)),false)
 check(farm.yard.cells==live and farm.coins==money,"blocked brush cannot place or charge any subset")
 if not baseline:
  # A failed smart route must show a blocked origin, not only its clear goal.
  studio.automatic=true
  studio._message_time=0
  # The farm/roads have moved since J13. Pick a genuinely clear destination
  # in the SAME current viewport; a remote offscreen synthetic event is not a
  # player's drag and can never exercise the blocked-origin vs clear-goal path.
  var end:=Vector2i(999,999)
  for goal_offset:Vector2i in [Vector2i(2,0),Vector2i(-2,0),Vector2i(0,2),Vector2i(0,-2),Vector2i(2,2),Vector2i(-2,2),Vector2i(-2,-2),Vector2i(2,-2)]:
   var candidate:=conflict+goal_offset
   if not root.get_visible_rect().grow(-8.).has_point(_screen(Yard.center(candidate))):continue
   var free:=true
   for off:Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
    if not farm.yard.road_error(candidate+off).is_empty():free=false;break
   if free:end=candidate;break
  check(end.x!=999,"real reachable clear 2x2 brush endpoint in same viewport")
  if end.x==999:quit(6);return
  _mouse(_screen(Yard.center(conflict)),true)
  var move:=InputEventMouseMotion.new()
  move.position=_screen(Yard.center(end));move.global_position=move.position
  move.button_mask=MOUSE_BUTTON_MASK_LEFT
  root.push_input(move,true)
  print("J13_SMART_ENDPOINT ",[conflict,end,move.position,studio.painting,studio.route.error,studio.ghost.get_meta("blocked_count",-1) if is_instance_valid(studio.ghost) else -1,studio.ghost.get_meta("tile_count",-1) if is_instance_valid(studio.ghost) else -1])
  check(studio.painting and studio.route.error!="" and studio.ghost.get_meta("blocked_count",-1)==1 and studio.ghost.get_meta("tile_count",-1)>4,"smart error displays blocked origin and clear destination")
  _mouse(move.position,false)
  check(farm.yard.cells==live and farm.coins==money,"failed auto route is atomic")
  studio.automatic=false
  studio.find_child("RoadWidth1",true,false).pressed.emit()
  studio.focus(Yard.center(anchor+Vector2i(2,2)),8.4);await process_frame
  studio.choose("brick")
  studio._message_time=0
  farm.coins=0
  _mouse(_screen(Yard.center(anchor)),true)
  check(studio.ghost.get_meta("blocked_count",-1)==0 and studio.catalog.status.text.contains("金币") and studio.catalog.status.text.contains("整笔"),"insufficient balance is not painted as spatial conflict")
  _mouse(_screen(Yard.center(anchor)),false)
  check(farm.yard.cells==live and farm.coins==0,"unaffordable replacement is rejected atomically")
  farm.coins=money
 check(farm.save_game() and farm.load_game(false) and farm.yard.cells==live and farm.coins==money,"actual save round-trip and exact balance")
 print("J13_PAVING_QUALITY ",total-failed,"/",total)
 quit(int(failed!=0))
