extends SceneTree

const Yard=preload("res://scripts/farm_yard.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const TEST_TIMEOUT:=125.
const DESIGN:="porch"
const TROUGH:="porch_trough"
var farm: Node
var game: Node3D
var studio: PanelContainer
var total:=0
var failed:=0
var photos:=false

func _initialize() -> void:
 create_timer(TEST_TIMEOUT).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 total+=1
 if not ok:
  printerr("K15_FAIL ",label)
  failed+=1

func _key(code: Key,ctrl: bool=false) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.physical_keycode=code
 event.pressed=true
 event.ctrl_pressed=ctrl
 root.push_input(event,true)
 event.pressed=false
 root.push_input(event,true)

func _click(screen: Vector2) -> void:
 var event:=InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_LEFT
 event.position=screen
 event.global_position=screen
 event.button_mask=MOUSE_BUTTON_MASK_LEFT
 event.pressed=true
 root.push_input(event,true)
 event.pressed=false
 event.button_mask=0
 root.push_input(event,true)

func _place_view(at:Vector2i) -> void:
 studio.focus(Yard.center(at),8.5)
 await process_frame
 var camera:Camera3D=game.world.camera
 _click(camera.unproject_position(game.world.walk_position(Yard.center(at))))
 await process_frame

func _shot(id: String) -> void:
 if not photos:return
 for i in 6:await process_frame
 await RenderingServer.frame_post_draw
 var picture:=root.get_texture().get_image()
 check(picture!=null and picture.save_jpg(farm.save_dir.path_join("yard-porch-"+id+".jpg"),.94)==OK,"native "+id)

func _world_view(at:Vector2i,id:String) -> void:
 if not photos:return
 var aim:Vector3=game.world.walk_position(Yard.center(at))
 var camera:=Camera3D.new()
 camera.cull_mask=game.world.camera.cull_mask
 camera.fov=50.
 camera.near=.05
 game.world.add_child(camera)
 camera.look_at_from_position(aim+Vector3(4.7,3.6,4.8),aim+Vector3(0,.18,0),Vector3.UP)
 camera.make_current()
 await _shot(id)
 game.world.camera.make_current()
 camera.queue_free()
 await process_frame

func _candidate(used: Vector2i,turn: int) -> Vector2i:
 # Different regions are sampled because the existing suggestions can
 # legitimately be occupied. The rest bench test uses (0, 16.5).
 var hints:Array[Vector2i]=[Vector2i(4,-18),Vector2i(-6,-16),Vector2i(11,-17),Vector2i(-7,17),Vector2i(5,23),Vector2i(-8,24),Vector2i(12,12),Vector2i(-10,25)]
 for around in hints:
  for dz in [0,-1,1,-2,2,-3,3]:
   for dx in [0,-1,1,-2,2,-3,3]:
    var at:=around+Vector2i(dx,dz)
    if at.distance_to(used)<8. or at.distance_to(Vector2i(0,22))<5.:continue
    if Yard.Plans.reason(farm.yard,Yard.Plans.layout(farm.yard,DESIGN,at,turn))=="":return at
 return Vector2i(999,999)

func _verify_local_geometry() -> void:
 for turn in 4:
  var plot:Dictionary=Yard.Plans.layout(farm.yard,DESIGN,Vector2i.ZERO,turn)
  var local:Dictionary={"items":[],"tiles":[]}
  for at in plot.paths:local.tiles.append([at.x,at.y,plot.paths[at]])
  for row in plot.items:local.items.append([row.key,row.x/Yard.TILE,row.z/Yard.TILE,row.yaw])
  check(plot.paths.size()==6 and plot.items.size()==3 and plot.cost==90,"three items and six connected stones, 90 coins t"+str(turn))
  check(Yard.Plans._valid(farm.yard,local),"no internally overlapping furnishing or path t"+str(turn))
  var row:Dictionary=plot.items[0]
  var facing:=Vector2(sin(row.yaw),cos(row.yaw))
  var to_path:Vector2=-Vector2(row.x,row.z)
  check(row.key==TROUGH and facing.dot(to_path.normalized())>.90,"box faces the path t"+str(turn))
 var old:Dictionary=Yard.Plans.layout(farm.yard,"walk",Vector2i.ZERO,0)
 check(old.cost==40 and old.paths.size()==5 and old.items[0].key=="flowers","original day-one plan unchanged")

func _capture_layout(at:Vector2i) -> void:
 studio.find_child("NewPlan",true,false).pressed.emit()
 studio.focus(Yard.center(at),9.5)
 await process_frame
 var camera:Camera3D=game.world.camera
 for where in [at+Vector2i(-3,-3),at+Vector2i(3,3)]:
  _click(camera.unproject_position(game.world.walk_position(Yard.center(where))))
  await process_frame
 check(studio.sketch.ready and not studio.sketch.draft.has("error"),"physical two-corner capture of existing placement")
 if not studio.sketch.ready or studio.sketch.draft.has("error"):return
 check(studio.sketch.draft.tiles.size()==6 and studio.sketch.draft.items.size()==3,"capture keeps all six slabs and three designs")
 studio.find_child("SaveGardenPlan",true,false).pressed.emit()
 await process_frame
 check(studio.stamp.design=="garden1" and farm.yard.state().plans.has("garden1"),"real four-slot library saves same layout")

func _walk(at:Vector2i) -> void:
 var p:=Yard.center(at)
 var field:Node3D=game.field_control
 if not field.active:field.set_active(true)
 var from:=p+Vector2(0,-1.37)
 field.position=game.world.walk_position(from)
 field.velocity=Vector2.ZERO
 field.avatar.reset_feet()
 field.step(Vector2.ZERO,.016)
 _key(KEY_C)
 check(field.first_person.active,"C enters actual first-person view")
 game._camera_yaw=180.
 game._update_camera()
 for i in 47:field.step(Vector2(0,1),1./60.)
 check(field.position.z>p.y+.40 and absf(field.position.x-p.x)<.05,"actual playable straight path beside the trough")
 # Verify the ordinary solid furnishing cannot be stepped through.
 var row:Dictionary=farm.progress_data.decor.filter(func(r):return r.key==TROUGH)[0]
 var box:=Vector2(row.x,row.z)
 check(not field._clear(box,box+Vector2(1.,0),field.position.y),"furnishing collision tracks only paid box")
 var kept:Vector3=field.position
 if photos:
  field.position=game.world.walk_position(p+Vector2(.08,1.25))
  field.velocity=Vector2.ZERO
  field.avatar.reset_feet()
  var target:Vector3=game.world.walk_position(box)+Vector3.UP*.33
  var ray:Vector3=(target-(field.global_position+Vector3.UP*field.first_person.EYE_HEIGHT)).normalized()
  game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
  field.first_person.pitch=-rad_to_deg(asin(ray.y))
  game._update_camera()
  await _shot("03-near")
  field.position=kept
 _key(KEY_C)
 check(not field.first_person.active,"C leaves existing first-person mode")

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2)
  return
 photos=args.has("--yard-porch-photos") and DisplayServer.get_name()!="headless"
 farm.new_farm(false)
 farm.minute=635.
 var nursery:Dictionary=farm.yard.nursery.state().duplicate(true)
 var seeds:int=farm.seeds
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 studio=game.building_editor.yard
 if photos:
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1600,1000)
  for i in 4:await process_frame
 print("K15_PID ",OS.get_process_id())
 check(farm.coins==100 and farm.progress_data.decor.is_empty(),"new save starts with no outdoor purchase")
 _verify_local_geometry()
 _key(KEY_G)
 studio.switch(5)
 var card:Button=studio.find_child("Plan_porch",true,false)
 check(card!=null and card.text.contains("门廊花角"),"actual G plan card")
 if card==null:quit(4);return
 card.pressed.emit()
 await studio.stamp.suggest(studio)
 check(studio.stamp.pinned and studio.stamp.problem=="" and farm.coins==100,"ordinary find-site preview does not buy")
 var suggested:Vector2i=studio.stamp.anchor
 var at:=_candidate(Vector2i(999,999),0)
 if at.x==999:at=suggested
 print("K15_FIRST_CELL ",at," suggested=",suggested)
 game.building_editor.close()
 await _world_view(at,"01-before")
 _key(KEY_G)
 studio.switch(5)
 studio.find_child("Plan_porch",true,false).pressed.emit()
 await _place_view(Yard.cell(Layout.FARM_RECT.get_center()))
 check(studio.stamp.pinned and studio.stamp.problem!="" and studio.find_child("BuildGardenPlan",true,false).disabled,"physical preview rejects cultivated field")
 studio.confirm_plan()
 check(farm.coins==100 and farm.yard.cells.is_empty() and farm.progress_data.decor.is_empty(),"place failure leaves save state untouched")
 await _place_view(at)
 if not studio.stamp.pinned or studio.stamp.problem!="":
  printerr("K15_BAD_PIN wanted=",at," got=",studio.stamp.anchor," ",studio.stamp.problem)
  quit(5)
  return
 check(studio.stamp.anchor==at and studio.stamp._parts.size()==3,"valid preview shows actual models at picked cell")
 studio.find_child("BuildGardenPlan",true,false).pressed.emit()
 check(farm.coins==10 and farm.yard.cells.size()==6 and farm.progress_data.decor.size()==3,"real confirm pays 90 once and updates world")
 var trough:Node3D
 for node:Node3D in game.decorating.nodes.values():
  if node.get_meta("kind","")==TROUGH:trough=node
 check(is_instance_valid(trough) and trough.find_children("*","MeshInstance3D",true,false).size()==4,"import produced pine/paint/leaves/blooms")
 if not is_instance_valid(trough):quit(6);return
 var bbox:AABB=game.world._geometry_bounds(trough)
 check(bbox.size.x>.25 and bbox.size.x<.32 and bbox.size.z>1.10 and bbox.size.z<1.17 and bbox.size.y>.55 and bbox.size.y<.62,"mounted CC0 box is .30 by 1.15 and under eye height")
 _key(KEY_Z,true)
 check(farm.coins==100 and farm.yard.cells.is_empty() and farm.progress_data.decor.is_empty(),"whole template undo refunds once")
 _key(KEY_Y,true)
 check(farm.coins==10 and farm.yard.cells.size()==6 and farm.progress_data.decor.size()==3,"whole template redo pays once")
 game.building_editor.close()
 await _world_view(at,"02-after")
 await _walk(at)
 _key(KEY_G)
 studio.switch(5)
 await _capture_layout(at)
 check(farm.coins==10 and farm.progress_data.decor.size()==3,"capturing is free and leaves original untouched")
 var funds_before_copy:=250
 farm.coins=funds_before_copy
 var second:=_candidate(at,1)
 print("K15_SECOND_CELL ",second)
 if second.x==999:quit(7);return
 await _place_view(second)
 _key(KEY_R)
 check(studio.stamp.design=="garden1" and studio.stamp.turn==1 and studio.stamp.anchor==second and studio.stamp.problem=="","R rotates saved flower angle and walk on second legal site")
 check(farm.coins==funds_before_copy and farm.progress_data.decor.size()==3,"rotation preview has no fees")
 await _shot("04-rotating")
 studio.find_child("BuildGardenPlan",true,false).pressed.emit()
 check(farm.coins==160 and farm.progress_data.decor.size()==6 and farm.yard.cells.size()==12,"second placement uses same fair pricing")
 var positions:Array=farm.progress_data.decor.filter(func(r):return r.key==TROUGH)
 check(positions.size()==2 and is_equal_approx(angle_difference(positions[0].yaw,positions[1].yaw),PI*.5),"recorded trough rotates with the saved path")
 game.building_editor.close()
 await _world_view(second,"05-copy")
 var held:Dictionary=farm.progress_data.duplicate(true)
 check(farm.save_game() and farm.load_game(false),"existing save and reload")
 var stored:Array=farm.progress_data.decor
 check(stored.size()==held.decor.size(),"save restores every outdoor furnishing")
 for i in mini(stored.size(),held.decor.size()):
  var a:Dictionary=stored[i]
  var b:Dictionary=held.decor[i]
  check(int(a.id)==int(b.id) and a.key==b.key,"same furnishing key and id after reloading "+str(i))
  check(is_equal_approx(float(a.x),float(b.x)) and is_equal_approx(float(a.z),float(b.z)) and is_equal_approx(float(a.yaw),float(b.yaw)),"same furnishing coordinates and yaw after reloading "+str(i))
 var loaded:Dictionary=farm.yard.state().plans.get("garden1",{})
 var original:Dictionary=held.yard.plans.get("garden1",{})
 check(loaded.get("tiles",[]).size()==6 and loaded.get("items",[]).size()==3,"reloaded plan retains six slabs and three furnishings")
 for i in mini(loaded.get("tiles",[]).size(),original.get("tiles",[]).size()):
  var a:Array=loaded.tiles[i]
  var b:Array=original.tiles[i]
  check(Vector2i(int(a[0]),int(a[1]))==Vector2i(int(b[0]),int(b[1])) and a[2]==b[2],"same plan slabs after reload "+str(i))
 for i in mini(loaded.get("items",[]).size(),original.get("items",[]).size()):
  var a:Array=loaded.items[i]
  var b:Array=original.items[i]
  check(a[0]==b[0] and is_equal_approx(float(a[1]),float(b[1])) and is_equal_approx(float(a[2]),float(b[2])) and is_equal_approx(float(a[3]),float(b[3])),"same plan relative furnishing pose after reload "+str(i))
 check(farm.yard.nursery.state()==nursery and farm.seeds==seeds,"house output and seeds unaffected")
 print("YARD_PORCH ",total-failed,"/",total)
 quit(int(failed>0))
