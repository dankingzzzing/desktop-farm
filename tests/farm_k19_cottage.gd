extends SceneTree
## Production entry, explicit empty test slot; optional --cottage-photos.
var farm:Node
var game:Node3D
var field:Node3D
var room_ui:CanvasLayer
var door:Node3D
var photos:=false
var checks:=0
var failed:=0

func _initialize() -> void:
 print("K19_PID ",OS.get_process_id())
 create_timer(105.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,what:String) -> bool:
 checks+=1;failed+=int(not ok)
 print("K19_CHECK ",ok," ",what)
 return ok

func reply(code:Key) -> void:
 var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=true
 game._input(e)

func stand(p:Vector3) -> void:
 field.position=Vector3(p.x,field.floor_height(Vector2(p.x,p.z)),p.z)
 field.avatar.reset_feet();field.velocity=Vector2.ZERO
 field.step(Vector2.ZERO,.02)
 game._update_camera()

func aim_outside(p:Vector3) -> void:
 var camera:Camera3D=game.world.camera
 var dir:=camera.global_position.direction_to(p)
 game._camera_yaw=rad_to_deg(atan2(-dir.x,-dir.z))
 field.first_person.pitch=-rad_to_deg(asin(dir.y))
 game._update_camera()
 field._update_prompt()

func aim_room(p:Vector3) -> void:
 var camera:Camera3D=room_ui.camera
 var dir:=camera.global_position.direction_to(p)
 room_ui.yaw=atan2(-dir.x,-dir.z)
 room_ui.pitch=-asin(dir.y)
 room_ui._update_eye();room_ui._update_hint()

func go(p:Vector2) -> bool:
 for i in 180:
  var drift:Vector2=p-room_ui.pos
  if drift.length()<.012:return true
  var local:Vector2=(drift/(float(room_ui.SPEED)*.033)).limit_length().rotated(room_ui.yaw)
  room_ui.step(Vector2(local.x,-local.y),.033)
 return false

func shoot(which:String) -> void:
 if not photos:return
 for i in 2:await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image.save_jpg(farm.save_dir.path_join("farm-k19-"+which+".jpg"),.94)==OK,"real frame "+which)

func room_tests(grade:int) -> void:
 var bounds: AABB=game.world._geometry_bounds(door.house)
 var total:Dictionary=farm.save_snapshot()
 total.erase("saved_at")
 stand(door.landing())
 aim_outside(door.point())
 check(game.world.homestead.point("farmhouse_entry").is_equal_approx(door.point()),"actual house action tracks the authored door")
 if not check(field.first_person.active and field._interactable.get("kind")=="farmhouse","actual first-person target identifies door tier "+str(grade)):return
 if grade==1:await shoot("01-door-closed")
 reply(KEY_E)
 if not check(room_ui.active and room_ui.stage=="opening","native E starts door movement at tier "+str(grade)):return
 room_ui._process(.30)
 check(absf(door.pivot.rotation.y)>.9 and door.pivot.get_node("CottageSageDoor").is_visible_in_tree() and door.pivot.has_node("CottageBrassHandle"),"hinged original leafy oak door and brass knob")
 check(game.world._geometry_bounds(door.house)==bounds,"swing does not enlarge the outdoor collision footprint")
 if grade==1:await shoot("02-door-opening")
 room_ui._process(.15);room_ui._process(.23)
 if not check(room_ui.stage=="walk" and room_ui.room!=null and room_ui.camera.current and room_ui.viewport.own_world_3d,"native door leads to a distinct walkable 3D room"):return
 check(not game.world.visible and not game.residents.visible,"draw only the room, not the concealed farm scenery")
 var extended:bool=game.world.buildings.house_wing_enabled and grade>=2
 check(room_ui.room.tier==grade and room_ui.room.floors.size()==grade+int(extended) and room_ui.room.can_stand(room_ui.pos),"actual build level determines safe arrival and optional additional living space")
 if extended:
  check(room_ui.room.expanded and game.world.homestead.sites.house.variants.has_node("LivingWing"),"indoor and exterior addition use the same enabled placement")
  check(go(Vector2(0.,.18)) and go(Vector2(2.29,.18)),"actual WASD path through side doorway reaches new living room")
  check(room_ui.room.can_stand(Vector2(2.29,.18)) and not room_ui.room.can_stand(Vector2(1.63,.97)),"new wing is walkable and original wall remains solid outside side portal")
  await shoot("new-living-wing-"+str(grade))
  check(go(Vector2(0.,.18)),"return through side portal without crossing wall")
 check(room_ui.room.root.find_child("QuaterniusSingleBed",true,false)!=null,"actual CC0 bed fits the authored footprint")
 var v:Dictionary=room_ui.room.markers
 if grade==1:
  await shoot("03-cottage-I")
  check(not room_ui.room.can_stand(Vector2(.86,-1.18)) and not room_ui.room.can_stand(Vector2(0.,2.1)),"base hut blocks bed/table interiors and has no future vestibule")
  check(go(Vector2(.43,-.60)),"traditional WASD solver walks to the table edge")
  aim_room(v.lamp);reply(KEY_E)
  check(not room_ui.room.lamp_enabled and is_zero_approx(room_ui.room.lamp.light_energy),"real E changes light and does not invent money")
  await shoot("04-cottage-I-lamp-off")
  reply(KEY_E)
  check(room_ui.room.lamp_enabled and room_ui.room.lamp.light_energy>.5,"existing lamp is reversible")
 elif grade==2:
  await shoot("05-cottage-II-porch")
  check((not extended or go(Vector2(0.,2.36))) and room_ui.pos.y>2.12 and go(Vector2(0.,-.41)),"patio can be crossed through a true doorway opening into the main room")
  check(not room_ui.room.can_stand(Vector2(1.17,2.22)) and not room_ui.room.can_stand(Vector2(-.88,-2.51)),"side bench obstructs walking, grade III wing is not unlocked")
 elif grade==3:
  check(go(Vector2(0.,-.74)) and go(Vector2(-.96,-.91)) and go(Vector2(-.96,-2.48)),"read room can be reached from courtyard through the two physical doorways")
  check(room_ui.pos.y<-2.42 and not room_ui.room.can_stand(Vector2(-.96,-3.13)) and not room_ui.room.can_stand(Vector2(-2.,-2.60)),"rear annex has clear usable floor, solid desk and wall")
  aim_room(v.plans);reply(KEY_E)
  check(room_ui.note.visible and room_ui.note.text.contains("木料") and room_ui.note.text.contains(str(farm.construction.stock("wood"))),"desk E reports live construction supplies without mutation")
  await shoot("06-cottage-III-workroom")
 var after:Dictionary=farm.save_snapshot()
 after.erase("saved_at")
 check(after==total,"visiting, lamp and ledger do not affect saves or balances")
 if grade==2:
  check(go(Vector2(0.,2.36)),"walk back to exit from main room")
  aim_room(v.exit);reply(KEY_E)
 else:reply(KEY_ESCAPE)
 check(room_ui.stage=="closing","room exits are consumed by room rather than outside action")
 room_ui._process(.21)
 check(not room_ui.active and field.first_person.active and game.hud.visible and game.world.visible and game.residents.visible and room_ui.viewport==null,"returns to previous first-person mode and releases room render target")
 var landing:Vector3=door.landing()
 check(Vector2(field.position.x,field.position.z).distance_to(Vector2(landing.x,landing.z))<.022 and is_zero_approx(door.amount)
  and (door.house.global_basis.z.normalized()).dot(-game.world.camera.global_basis.z)>.94,"returns outside current door, facing the farm rather than the wall")
 if grade==3:await shoot("07-cottage-III-moved-door-return")

func run() -> void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2);return
 photos=OS.get_cmdline_user_args().has("--cottage-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true;farm.minute=700.;farm.weather="sun";farm.weather_mode="sun"
 if not farm.save_game():quit(4);return
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,820)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);room_ui=game.farmhouse_visit
 room_ui.set_process(false);field=game.field_control;door=room_ui.door
 if not check(is_instance_valid(door) and door.installed,"production farmhouse has independently mounted working door"):
  quit(5);return
 farm.construction.data().levels.house=0;farm.changed.emit();room_ui._process(0.)
 check(not game.world.homestead.point("farmhouse_entry").is_finite() and not room_ui.can_enter(),"camp/incomplete building cannot enter")
 farm.construction.data().levels.house=1;farm.changed.emit();room_ui._process(0.)
 game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 check(field.first_person.active,"C enters authentic exterior first person")
 stand(door.house.to_global(Vector3(1.7,0.,3.28)));aim_outside(door.point());reply(KEY_E)
 check(not room_ui.active,"a remote or side-facing click cannot open the house")
 print("HOUSE_WING_AUTHORED ",game.world.buildings.house_wing_blockers)
 check(game.world.buildings.house_wing_enabled,"authored compact layout reserves an unobstructed living wing")
 var layout:RefCounted=game.world.buildings
 # A legacy property can already occupy the expansion land. Resolve must
 # retain the original cottage and exact road map rather than moving either.
 var reserve:Rect2=preload("res://scripts/farmhouse_wing.gd").reserve_rect()
 var legacy:Vector2i=farm.yard.cell(reserve.get_center())
 var prior:Dictionary=farm.yard.cells.duplicate()
 var coins:int=farm.coins
 farm.yard.cells[legacy]="cobble"
 var original:Dictionary=farm.yard.cells.duplicate()
 layout._resolve_house_wing()
 check(not layout.house_wing_enabled and farm.yard.cells==original and farm.coins==coins,"legacy paved tile safely withholds expansion without deleting property or charging coins")
 farm.yard.cells=prior
 layout._resolve_house_wing()
 game.world.homestead.sync_layout()
 check(layout.house_wing_enabled,"original expansion recovers when legal land is available")
 for i in [1,2,3,3]:
  farm.construction.data().levels.house=i
  if i==3 and game.world.buildings.horizontal("farmhouse")==Vector2.ZERO and not get_meta("tested_tier3",false):
   set_meta("tested_tier3",true)
   farm.changed.emit();room_ui._process(0.)
   await room_tests(i)
   if room_ui.active:room_ui._restore()
   continue
  if i==3:
   farm.progress_data["building_offsets"]={"farmhouse":[.48,.07,.33]}
   check(farm.save_game() and farm.load_game(false,false),"existing save offset and construction grade survive same durable storage")
   game.world.buildings.restore()
   check(game.world.buildings.displacement("farmhouse").distance_to(Vector3(.48,.07,.33))<.001,"relocation is read from the production building record")
  farm.changed.emit();room_ui._process(0.)
  await room_tests(i)
  if room_ui.active:room_ui._restore()
 if field.first_person.active:game.hud.field_toggle.item_selected.emit(game.PlayView.THIRD)
 check(not room_ui.active and not field.first_person.active,"outside perspective can be changed after returning")
 game.queue_free()
 await process_frame;await process_frame
 print("K19_RESULT ",checks-failed,"/",checks)
 quit(int(failed>0))
