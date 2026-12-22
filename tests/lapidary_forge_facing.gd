extends "res://tests/lapidary_j5_native_review.gd"
var Plot:GDScript
const Land=preload("res://scripts/ranch_layout.gd")
const PlotFoot=preload("res://scripts/lapidary_workshop_footprint.gd")
var blocked:=false

func _initialize()->void:
 print("J7_FORGE_FACING_PID ",OS.get_process_id())
 create_timer(145.).timeout.connect(func():quit(90))
 call_deferred("run")

func actual_walk(points:Array[Vector2])->bool:
 game._camera_yaw=0.;field.first_person.pitch=0.;game._update_camera()
 for target:Vector2 in points:
  for j in 420:
   var drift:=target-Vector2(field.position.x,field.position.z)
   if drift.length()<.043:break
   field.step(Vector2(drift.x,-drift.y).normalized(),.032)
  for j in 5:field.step(Vector2.ZERO,.027)
  if not checked(target.distance_to(Vector2(field.position.x,field.position.z))<.18,"walks actual route to %s, feet %s"%[str(target),str(field.position)]):return false
 return true

func hinge_range()->void:
 var site:Vector2=Plot.FORGE_FACING_AT
 var r:=PlotFoot.reservation(site,Plot.FORGE_FACING_YAW)
 var forge:Node3D=game.world.forge_workshop
 var ramp_lip:=forge.to_global(Vector3(0,0,forge.RAMP_END))
 var p:Vector3=bench.approach_point()
 var f:=bench.global_basis.z
 checked(is_equal_approx(r.size.x,3.10) and is_equal_approx(r.size.y,4.34) and r.end.x<Land.FORGE_APRON_CENTER.x-Land.FORGE_APRON_HALF.x,"rotated reservation stops before unmodified forge apron")
 checked(absf(p.z-ramp_lip.z)<.0001 and f.dot(-forge.global_basis.z)>.99999 and f.dot(p.direction_to(ramp_lip))>.98,"two actual front axes directly oppose across preserved road")
 for stage in [1,4,5]:
  if stage==4:
   var ledger_before:=ledger()
   for i in [1,2,3]:checked(farm.lapidary.workshop_upgrade(i),"real existing price for upgrade")
   checked(ledger().get("specimen",{})==ledger_before.get("specimen",{}),"placement and upgrades preserved exact specimen")
  if stage==5:checked(farm.lapidary.workshop_upgrade(4),"real existing T5 purchase")
  checked(bench.built_tier==stage,"installs requested actual tier")
  var rects:Array[Rect2]=bench.solid_rects()
  checked(rects.size()==(3 if stage>=4 else 1),"rotated counter and exact post count")
  for rect:Rect2 in rects:checked(r.encloses(rect),"all rotated movement solids in reserved plot")
  var target:Vector3=bench.to_global(Vector3(0,0,.82))
  checked(bench.can_stand_for_tier(stage,target,.245),"rotated protected aisle remains passable")
 print("J7_FORGE_FACING shop=",bench.global_position," shop_yaw=",bench.global_rotation.y," forge_yaw=",forge.global_rotation.y," ramp_end=",ramp_lip," shop_approach=",p," rotated_reservation=",r)

func prove_photo()->void:
 if not pictures:return
 var old:=root.get_camera_3d()
 var cam:=Camera3D.new();cam.fov=51.;cam.near=.08;cam.far=90.;cam.cull_mask=old.cull_mask
 game.add_child(cam)
 cam.look_at_from_position(Vector3(7.78,5.6,23.80),Vector3(8.05,1.04,14.32))
 var was:bool=hud.visible;hud.hide();cam.make_current()
 await settle(25);await record("two-doors")
 old.make_current();hud.visible=was;cam.queue_free();await settle(4)

func run()->void:
 farm=root.get_node("Farm")
 Plot=load("res://scripts/lapidary_workshop.gd")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 blocked=flags.has("--blocked")
 pictures=flags.has("--shots") and not blocked;private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir) or DisplayServer.get_name()=="headless"):quit(3);return
 prefix="j7-opposite-"
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 # Simulate a valid prior-version slot. The preexisting optional player's
 # crate at the proposed site must survive intact if present.
 farm.progress_data["lapidary_site"]=0
 if blocked:farm.progress_data["decor"]=[{"id":1,"key":"crate","x":Plot.FORGE_FACING_AT.x,"z":Plot.FORGE_FACING_AT.y,"yaw":0.}]
 var saved_props:Array=farm.progress_data.get("decor",[]).duplicate(true)
 var before:=ledger()
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 bench=game.world.lapidary_workshop
 await settle(6)
 if not checked(is_instance_valid(bench) and bench.placed and ledger()==before and farm.coins==1000 and farm.progress_data.get("decor",[])==saved_props,"placement does not touch old ledger, wallet or crate"):await finish();return
 if blocked:
  checked(int(farm.progress_data.lapidary_site)==0 and Vector2(bench.position.x,bench.position.z).is_equal_approx(Plot.CANDIDATES[0]) and bench.global_basis.z.dot(Vector3.FORWARD)>.99999,"protected old player prop; falls back to saved old worksite and yaw")
  await finish();return
 if not checked(int(farm.progress_data.lapidary_site)==Plot.FORGE_SITE_ID and Vector2(bench.position.x,bench.position.z).is_equal_approx(Plot.FORGE_FACING_AT),"previous saved site relocates to the actual opposite plot"):await finish();return
 checked(bench.directions().contains("铸剑工坊正对面"),"live guide describes new location, not last legacy row")
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 checked(field.active and field.first_person.active,"native first person")
 if not await actual_walk([Vector2(-.50,10.70),Vector2(-.50,13.70),Vector2(-.50,17.30),Vector2(7.44,17.30),Vector2(7.26,14.45),Vector2(bench.approach_point().x,14.45)]):await finish();return
 hinge_range()
 if pictures:await prove_photo()
 var point:Vector3=bench.intake_entry_point()
 if not await actual_walk([Vector2(bench.approach_point().x,point.z)]):await finish();return
 await aim_world(point)
 checked(field._interactable.get("kind","")=="lapidary_intake","west side entry raw eye ray resolves rotated narrow intake cap")
 if pictures:await record("player-shop")
 key(KEY_E);await settle(6)
 checked(bench.intake.is_open(),"actual E opens rotated 3D raw station")
 if bench.intake.is_open():key(KEY_ESCAPE);await settle(6)
 # Walk directly across the original track and up the original forge ramp.
 if not await actual_walk([Vector2(7.22,14.45),Vector2(8.37,14.45),Vector2(11.26,14.45)]):await finish();return
 var forge:Node3D=game.world.forge_workshop
 await aim_world(forge.interaction_point())
 checked(forge.can_use_from(field.position) and field._interactable.get("kind","")=="forge","after crossing the existing road the true forge interaction still resolves")
 if pictures:await record("player-forge")
 checked(farm.load_game(false,false) and farm.lapidary.workshop_tier()==5 and farm.coins==385 and int(farm.progress_data.lapidary_site)==Plot.FORGE_SITE_ID,"normal save/reload preserves relocated site and real tool tier")
 print("J7_FORGE_FACING_RESULT ",checks-failures,"/",checks," stages=",stages)
 await finish()
