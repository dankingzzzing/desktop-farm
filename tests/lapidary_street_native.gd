extends "res://tests/lapidary_j6_native_review.gd"
## Spatial QA: real Godot player/existing service controllers, no foreground.
const Land=preload("res://scripts/ranch_layout.gd")
const Yard=preload("res://scripts/farm_yard.gd")
const BaselineSite:=Vector2(4.43,14.45)
const OldPickup:=Vector2(2.6,9.90)
var old:=false
var truck:Node3D
var flags:Array
func _initialize()->void:
 print("J8_STREET_PID ",OS.get_process_id())
 create_timer(205.).timeout.connect(func():quit(90))
 call_deferred("run")

func finish()->void:
 print("RESULT J8_STREET ",checks-failures,"/",checks," stages=",stages," old=",old," size=",root.size)
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func path_walk(points:Array[Vector2])->bool:
 game._camera_yaw=0.;field.first_person.pitch=0.;game._update_camera()
 for target:Vector2 in points:
  for j in 520:
   var drift:=target-Vector2(field.position.x,field.position.z)
   if drift.length()<.045:break
   field.step(Vector2(drift.x,-drift.y).normalized(),.029)
  for j in 5:field.step(Vector2.ZERO,.025)
  if not checked(target.distance_to(Vector2(field.position.x,field.position.z))<.20,"walked physically to %s; feet=%s"%[target,field.position]):return false
 return true

func camera_photo(mark:String,eye_at:Vector3,target:Vector3,fov:float)->void:
 if not pictures:return
 var original:=root.get_camera_3d()
 var camera:=Camera3D.new()
 camera.cull_mask=original.cull_mask;camera.near=.06;camera.far=100.;camera.fov=fov
 game.add_child(camera);camera.look_at_from_position(eye_at,target)
 var shown:=hud.visible;hud.hide()
 camera.make_current();await settle(20)
 await record(mark)
 print("J8_CAMERA ",mark," eye=",eye_at," target=",target," fov=",fov," weather=",farm.weather," minute=",farm.minute)
 original.make_current();hud.visible=shown;camera.queue_free();await settle(3)

func road_margin(at:Vector2)->float:
 var best:=-INF
 for row:Array in Land.road_sections():
  var points:Array=row[0]
  for i in points.size()-1:
   var a:Vector2=points[i];var b:Vector2=points[i+1]
   var t:=clampf((at-a).dot(b-a)/a.distance_squared_to(b),0.,1.)
   best=maxf(best,float(row[1])*.5-at.distance_to(a.lerp(b,t)))
 return best

func spatial()->void:
 var forge:Node3D=game.world.forge_workshop
 var at:=Vector2(bench.position.x,bench.position.z)
 var reserve:Rect2=bench.reservation(at)
 var actual:Vector3=bench.approach_point()
 var ramp:Vector3=forge.to_global(Vector3(0,0,forge.RAMP_END))
 var bay:=Vector2(truck.position.x,truck.position.z)
 var midpoint:=Vector2((actual.x+ramp.x)*.5,(actual.z+ramp.z)*.5)
 print("J8_SPATIAL shop=",at," reserve=",reserve," front=",actual," forge=",ramp," pickup=",bay," yaw=",truck.rotation.y," forward=",truck.global_basis.z," midroad=",road_margin(midpoint))
 check(bench.global_basis.z.dot(-forge.global_basis.z)>.999 and absf(actual.z-ramp.z)<.02,"physical doors face over same street")
 check(bench.scale.is_equal_approx(Vector3.ONE),"larger building retains metre-sized station, not wholesale scaling")
 for r:Rect2 in bench.solid_rects():check(reserve.encloses(r),"workshop collision rect remains within reservation")
 if not old:
  check(bay.distance_to(OldPickup)>6. and bay.y>forge.position.z,"truck is now beyond worksite, old bay cleared")
  check(reserve.size.x>=4.8 and reserve.size.y>=6.55,"jewelry reserved shell comparable to 6.60 x 5.42 forge")
  check(road_margin(Vector2(7.62,23.5))>.20 and road_margin(Vector2(7.62,26.5))>.20,"layout actually authors path beyond old forge turn")
  var passed:=0
  for iz in 24:
   var p:=Vector2(7.62,17.+iz*.4)
   if field._clear(p,p):passed+=1
  check(passed>=22,"sampled wide extension contains no ghost barriers %d/24"%passed)

func vehicle_receipt()->bool:
 var world:Node3D=game.world
 var park:=truck.position
 var park_xz:=Vector2(park.x,park.z)
 var old_wallet:int=farm.coins
 var cargo_before:int=farm.inventory.get("tomato",0)
 farm.pickup.data().unlocked=3
 if not checked((farm.pickup.selected()==3 or farm.pickup.select_vehicle(3)) and truck.contact.boxes.size()==2,"actual largest usable cargo truck selected"):return false
 check(not field._clear(park_xz,park_xz+Vector2.RIGHT*2.),"truck hull actually blocks walking")
 var marker:Vector3=truck.to_global(Vector3(0.,.67,0.))
 if not old:
  if not await path_walk([Vector2(8.34,14.45),Vector2(7.55,14.45),Vector2(7.55,17.3),Vector2(7.58,park.z),Vector2(park.x-1.45,park.z)]):return false
  await aim_world(marker)
  if not checked(field._interactable.get("kind","")=="garage","parked freight hit via real first-person ray"):return false
  await record("player-vehicle")
  key(KEY_E);await settle(6)
  if not checked(hud.garage.panel.visible,"E opens actual garage at moved pickup"):return false
  key(KEY_ESCAPE);await settle(8)
 var shipment:Dictionary=farm.pickup.manifest(90,{"tomato":2})
 farm.delivery=shipment
 var duration:float=shipment.duration
 var departed:=Vector3.ZERO
 for sample:float in [0.,.525,2.,duration-.525,duration]:
  farm.delivery.seconds=duration-sample
  world._update_pickup()
  check(truck.visible==(sample!=2.),"delivery departs, is hidden offsite, returns: %.3f"%sample)
  if truck.visible:
   var moving_center:=Vector2(truck.position.x,truck.position.z)
   check(not field._clear(moving_center,moving_center+Vector2.RIGHT*2.),"rendered vehicle and collision hull stay together")
   check(truck.contact.garage(field).is_empty(),"garage unavailable during transit")
  if is_equal_approx(sample,.525):
   departed=truck.position
   await camera_photo("vehicle-moving",Vector3(13.8,4.4,28.8),Vector3(8.6,1.0,22.0),52.)
  if is_equal_approx(sample,2.):check(truck.contact.top_at(park_xz,field.RADIUS)==-INF,"no ghost truck collision while absent")
 check(Vector2(departed.x,departed.z).distance_to(park_xz)>2.,"actual chassis moves along delivery lane")
 check(farm.coins==old_wallet and farm.inventory.get("tomato",0)==cargo_before,"visual departure test leaves wallet and prod untouched")
 farm.delivery={};world._update_pickup()
 return checked(truck.visible and truck.position.is_equal_approx(park),"trip restores exact parked transform")

func run()->void:
 farm=root.get_node("Farm")
 flags=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 old=flags.has("--j8-before")
 var blocked:=flags.has("--j8-blocked")
 var truck_blocked:=flags.has("--j8-blocked-pickup")
 pictures=flags.has("--shots") and not blocked and not truck_blocked
 private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir) or DisplayServer.get_name()=="headless"):quit(3);return
 prefix="street-before-" if old else "street-after-"
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 farm.progress_data.lapidary_site=7
 var homeowner_obstacle:=Land.PICKUP if truck_blocked else BaselineSite
 var fixture:=Yard.cell(homeowner_obstacle)
 if blocked or truck_blocked:
  farm.progress_data.yard.roads=[[fixture.x,fixture.y,"stone"]]
  farm.progress_data.decor=[{"id":1,"key":"crate","x":homeowner_obstacle.x,"z":homeowner_obstacle.y,"yaw":.20}]
  farm.yard.setup(farm)
 var roads:Dictionary=farm.yard.cells.duplicate(true)
 var decor:Array=farm.progress_data.decor.duplicate(true)
 # Progress legitimately through existing transactions on disposable save.
 for i in [1,2,3,4]:
  if not checked(farm.lapidary.workshop_upgrade(i),"real existing tier transaction %d"%i):await finish();return
 var ledger_before:=ledger()
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud;bench=game.world.lapidary_workshop;truck=game.world.pickup_model
 await settle(6)
 if not checked(bench.placed and ledger_before==ledger() and farm.coins==385 and farm.yard.cells==roads and farm.progress_data.decor==decor,"loading world retains estate, paid tier, lapidary ledger and coins"):await finish();return
 if blocked or truck_blocked:
  if truck_blocked:
   check(game.world.get("pickup_uses_street")==false and Vector2(truck.position.x,truck.position.z).is_equal_approx(OldPickup),"protected player-built truck bay switches to physical legacy parking")
  else:
   check(int(farm.progress_data.lapidary_site)!=7 and farm.yard.cells.has(fixture),"protected custom paving stays, conflict resolved with whole legacy fallback")
  check(farm.save_game() and farm.load_game(false,false),"separate real snapshot/restore succeeds for protected legacy tiles")
  check(farm.yard.cells==roads,"protected custom paving is identical after JSON save/load")
  var entry:Dictionary=farm.progress_data.decor.front()
  var fixture_save:Dictionary=decor.front()
  check(int(entry.id)==int(fixture_save.id) and entry.key==fixture_save.key and is_equal_approx(float(entry.x),float(fixture_save.x)) and is_equal_approx(float(entry.z),float(fixture_save.z)) and is_equal_approx(float(entry.yaw),float(fixture_save.yaw)),"protected crate retains identity, pose and facing despite JSON number round-off")
  check(same_json(ledger_before,ledger()) and farm.coins==385,"protected lot retains the tier receipt and wallet")
  await finish();return
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 check(field.active and field.first_person.active,"first-person entered through real controls")
 spatial()
 # Keep exact local sunrise, camera and shipping configuration both versions.
 farm.pickup.data().unlocked=3;farm.pickup.select_vehicle(3)
 await camera_photo("whole-street",Vector3(8.1,6.6,25.4),Vector3(8.,1.,15.6),61.)
 await camera_photo("overhead",Vector3(17.5,12.4,32.2),Vector3(6.8,.45,16.6),58.)
 await camera_photo("two-fronts",Vector3(8.35,2.95,19.3),Vector3(8.1,1.06,13.8),74.)
 var route:=preload("res://tests/lapidary_walk_route.gd").to_workshop(bench)
 if not old and bench.get("large_hall")==true:
  var door:Vector3=bench.approach_point()
  route=[Vector2(-.50,10.70),Vector2(-.50,13.70),Vector2(-.50,18.64),Vector2(7.48,18.64),Vector2(7.45,14.45),Vector2(door.x,door.z)]
 if not await path_walk(route):await finish();return
 if not await service_access("intake"):await finish();return
 await record("player-intake")
 if not await service_click("Confirm"):await finish();return
 if station_session.is_open() and not await leave_service():await finish();return
 check(root.get_camera_3d()==station_eye and field.first_person.active,"buy exits to real previous camera")
 check(farm.coins==377 and not ledger().get("specimen",{}).is_empty(),"physical table purchase still charges exact old price")
 if not await enter_saw():await finish();return
 await record("player-saw")
 key(KEY_ESCAPE);await settle(5)
 var forge:Node3D=game.world.forge_workshop
 var z:float=forge.global_position.z
 if not await path_walk([Vector2(7.46,z),Vector2(8.34,z),Vector2(11.24,z)]):await finish();return
 await aim_world(forge.interaction_point())
 if not checked(forge.can_use_from(field.position) and field._interactable.get("kind","")=="forge","actual first-person forge resolved after crossing road"):await finish();return
 await record("player-forge")
 var at_shop:=Vector2(bench.position.x,bench.position.z)
 if not await vehicle_receipt():await finish();return
 check(farm.save_game() and farm.load_game(false,false) and farm.coins==377 and farm.lapidary.workshop_tier()==5 and int(farm.progress_data.lapidary_site)==7 and bench.position.x==at_shop.x,"clean reload keeps purchases, placement, and route tier")
 await finish()
