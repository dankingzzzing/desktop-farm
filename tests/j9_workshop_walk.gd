extends "res://tests/j8_station_contact_review.gd"
## Actual walking lens apart from camera_witness historical matching pose.
## Both frozen J8 and candidate J9 run exactly this harness under --test.
func street_steps(path:Array[Vector2])->bool:
 game._camera_yaw=0.;field.first_person.pitch=0.;game._update_camera()
 for local in path:
  var p:=bench.to_global(Vector3(local.x,0.,local.y))
  var goal:=Vector2(p.x,p.z)
  for j in 420:
   var diff:=goal-Vector2(field.position.x,field.position.z)
   if diff.length()<.047:break
   field.step(Vector2(diff.x,-diff.y).normalized(),.028)
  for k in 5:field.step(Vector2.ZERO,.025)
  if not checked(goal.distance_to(Vector2(field.position.x,field.position.z))<.20,"physical path "+str(local)+" achieved="+str(field.position)):return false
 return true
func snapshot(marker:String,target:Vector3)->void:
 await aim_world(bench.to_global(target))
 var cam:=root.get_camera_3d()
 check(cam==game.world.camera and field.first_person.active,"ordinary playable camera, not witness lens")
 print("J9_HALL_CAPTURE ",marker," eye=",cam.global_position," feet=",field.position," fov=",cam.fov," target=",bench.to_global(target)," clock=",farm.minute)
 await settle(12);await record(marker)
func run()->void:
 if Array(OS.get_cmdline_user_args()).has("--j9-full"):
  await super.run();return
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args());var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty():quit(2);return
 pictures=true;private_dir=OS.get_environment("FARM_QA_IMAGE_DIR");prefix="hall-"
 audit_size=Vector2i(1280,800);root.size=audit_size
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=start_coins;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 if not await launch_world():await finish();return
 pre_ledger=outsider_ledger()
 for k in range(1,5):
  if not await paid_next(k):await finish();return
 await player_views()
 check(same_json(pre_ledger,outsider_ledger()),"walking and watching did not alter unrelated ledger")
 await finish()

func player_views()->bool:
 if not await street_steps([Vector2(0,2.76),Vector2(0,4.12),Vector2(-4.50,4.12),Vector2(-6.75,4.12)]):return false
 await snapshot("public-approach",Vector3(-.18,2.10,-.62))
 if not await street_steps([Vector2(0,4.12),Vector2(0,2.76),Vector2(-.50,1.29)]):return false
 await snapshot("entry",Vector3(-1.35,1.13,.085))
 if not await aisle_walk(Vector2(1.84,-1.78)):return false
 await snapshot("inside",Vector3(-.93,1.03,-.20))
 if not await aisle_walk(Vector2(-.25,1.38)):return false
 await snapshot("plaque-use",bench.to_local(bench.plan_entry_point()))
 if not checked(str(field._interactable.get("kind",""))=="lapidary_plans","crosshair selects the actual lower plaque from the front aisle"):return false
 key(KEY_E);await settle(4)
 if not checked(bench.plans.is_open(),"actual E on quiet plaque opens physical blueprints"):return false
 key(KEY_ESCAPE);await settle(5)
 return checked(not bench.plans.is_open() and root.get_camera_3d()==game.world.camera,"return to actual play from new sign")


func camera_witness(marker:String,p:Vector3,t:Vector3,f:float,performance_:bool=false)->void:
 await super.camera_witness(marker,p,t,f,performance_)
 if marker!="00-workshop":return
 await super.camera_witness("j85-front-door",Vector3(-.25,1.52,4.13),Vector3(0,1.42,.3),83.)
 await super.camera_witness("j85-window",Vector3(2.38,1.40,2.91),Vector3(2.23,1.03,1.87),54.)
 await super.camera_witness("j86-rear-bays",Vector3(.16,1.55,-.79),Vector3(-.03,.98,-3.1),94.)
 await super.camera_witness("j86-intake-overview",Vector3(-2.76,1.68,1.01),Vector3(.16,.98,-1.23),75.)
 var ok:=await player_views()
 check(ok,"physical approach, doorway and interior views reached on foot")

func open_finish()->bool:
 if bench.large_hall:
  if not checked(aisle_walk(Vector2(1.30,-1.73)),"physical walk to real rear passage"):return false
  await aim_world(bench.finish_entry_point());await record("j86-walk-rear-first-person")
 return await super.open_finish()
