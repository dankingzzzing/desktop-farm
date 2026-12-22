extends "res://tests/lapidary_j5_baseline_review.gd"
## Resource-balanced established farm fixture starts at a true new-game tier.
## This test never sets the tier or injects a completion. It activates actual
## physics/mouse targets and asserts only after the real save transaction.
const PRICES:=[45,90,180,300]
const CUT_INTERVALS:=[.30,.26,.22,.18,.15]
const FINISH_INTERVALS:=[.32,.28,.24,.20,.17]
const FRONT_STANCE:=Vector2(0.,.94)
var plans:Node3D
var neutral_eye:Camera3D
var footprint:Rect2
var initial_workshop:Transform3D
var initial_site:=-1
var pre_ledger:Dictionary
var tier_signatures:Dictionary={}
var start_coins:=1000
var measure_tier:=5

func _initialize()->void:
 print("J5_NATIVE_PID ",OS.get_process_id())
 create_timer(214.).timeout.connect(func():quit(90))
 call_deferred("run")

func finish()->void:
 print("RESULT J5_NATIVE ",checks-failures,"/",checks," stages=",stages," size=",root.size," backend=",RenderingServer.get_current_rendering_method())
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func tier()->int:return int(farm.lapidary.workshop_tier())

func afoot(local_:Vector2,tolerance:float=.135,max_steps:int=300)->bool:
 game._camera_yaw=0.;field.first_person.pitch=0.;game._update_camera()
 var world_p:=bench.to_global(Vector3(local_.x,0.,local_.y))
 var point:=Vector2(world_p.x,world_p.z)
 for i in max_steps:
  var drift:=point-Vector2(field.position.x,field.position.z)
  if drift.length()<.055:break
  field.step(Vector2(drift.x,-drift.y).normalized(),.023)
 for i in 5:field.step(Vector2.ZERO,.025)
 var v:=bench.to_local(field.position)
 var distance:=Vector2(v.x,v.z).distance_to(local_)
 if distance>tolerance:print("J5_FOOT_MISS goal=",local_," reached=",v," dist=",distance)
 return distance<=tolerance

func launch_world()->bool:
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 await settle(4)
 bench=game.world.find_child("LapidaryWorkshop",true,false) as Node3D
 if not checked(is_instance_valid(bench) and bench.placed,"real fixed-location workshop exists"):return false
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 if not checked(field.active and field.first_person.active,"uses normal F7 and C controls"):return false
 game._camera_yaw=0.;field.first_person.pitch=0.;game._update_camera()
 var p:Vector3=bench.approach_point()
 var route:Array[Vector2]=preload("res://tests/lapidary_walk_route.gd").to_workshop(bench)
 route[route.size()-1]=Vector2(p.x,p.z)
 for point in route:
  for i in 320:
   var drift:=point-Vector2(field.position.x,field.position.z)
   if drift.length()<.065:break
   field.step(Vector2(drift.x,-drift.y).normalized(),.035)
  for i in 5:field.step(Vector2.ZERO,.025)
  if not checked(point.distance_to(Vector2(field.position.x,field.position.z))<.26,"walked actual field waypoint to workshop"):return false
 return true

func stocked()->bool:
 await aim_world(bench.interaction_point())
 key(KEY_E);await settle(5)
 if not checked(field.lapidary_desk.is_open(),"real first-person E opens previously existing working desk"):return false
 if not await click_named(game,"LotDew") or not await click_named(game,"BuyStone"):return false
 source_id=ledger().get("specimen",{})
 if not checked(ledger().phase=="rough" and source_id.has("seed") and farm.coins==start_coins-8,"actually buy the same versioned material once, not inject a specimen"):return false
 key(KEY_ESCAPE);await settle(5)
 return checked(not field.lapidary_desk.is_open(),"physical tool folio closes before actual tier changes")

func outsider_ledger()->Dictionary:
 var r:=ledger()
 r.erase("workshop")
 return r

func open_board()->bool:
 neutral_eye=root.get_camera_3d()
 var point:Vector3=bench.plan_entry_point()
 if not checked(afoot(Vector2(0.,1.39),.23),"walk to actual central plan approach"):return false
 if not checked(point.is_finite(),"real plan board target exists"):return false
 await aim_world(point)
 print("RESULT J5_ENTRY ",field._interactable," body=",field.position," target=",point)
 if not checked(field._interactable.get("kind","")=="lapidary_plans","real raw mouse ray finds plans, not an ambient UI shortcut"):return false
 key(KEY_E);await settle(5)
 plans=bench.get("plans") as Node3D
 return checked(is_instance_valid(plans) and plans.is_open() and plans.get("eye")==root.get_camera_3d(),"press E enters physical plan controls")

func board_xy(id:String)->Vector2:
 var w:Vector3=plans.aim_point(id)
 var camera:=root.get_camera_3d()
 if w.is_finite() and not camera.is_position_behind(w):
  var p:=camera.unproject_position(w)
  if root.get_visible_rect().has_point(p):return p
 return Vector2.INF

func board_action(id:String,hold_time:float=.05)->bool:
 var p:=board_xy(id)
 if not checked(p.is_finite() and plans._target(p)==id,"physical board control first ray in view "+id):return false
 left_(p,true);await create_timer(hold_time).timeout
 left_(p,false);await settle(6)
 return true

func stock_line()->String:
 var packet:Dictionary=farm.lapidary.workshop_tool_profile()
 return str(packet)

func visit_and_capture(k:int)->bool:
 if not checked(bench.global_transform.is_equal_approx(initial_workshop) and int(farm.progress_data.lapidary_site)==initial_site and bench.reservation(Vector2(bench.position.x,bench.position.z))==footprint,"original footprint and site stay fixed at tier "+str(k)):return false
 if not checked(outsider_ledger()==pre_ledger,"other lapidary state including untouched paid specimen survives upgrade"):return false
 await portrait("%02d-facade"%k,false)
 await portrait("%02d-gallery"%k,true)
 return await visit_real(k)

func timed_cut()->bool:
 if not await enter_saw():return false
 if not await configure(0.):return false
 var w:=work()
 if not await click_part("Clamp"):return false
 start_wallet=farm.coins+8 # Capture pre-feed balance after actual paid tier upgrades.
 var t0:=Time.get_ticks_usec()
 var frame_count:=0
 var before_time:=t0
 var delays:Array=[]
 var p:=control_xy("Feed")
 if not checked(p.is_finite() and saw._target(p)=="Feed","standard native saw physical Feed reached at each timing tier"):return false
 left_(p,true)
 while Time.get_ticks_usec()-t0<7_500_000 and work().history.is_empty():
  await process_frame
  var now:=Time.get_ticks_usec()
  delays.append(float(now-before_time)/1000.);before_time=now;frame_count+=1
 left_(p,false)
 var elapsed:=float(Time.get_ticks_usec()-t0)/1000.
 await settle(6)
 if not checked(work().history.size()==1,"actual tool completes one exact cut "+str(tier())):return false
 verify_result(str(w.selected),w.active)
 var e:Dictionary=work().history[0]
 var a:Dictionary=work().pieces[e.negative]
 var b:Dictionary=work().pieces[e.positive]
 delays.sort()
 print("RESULT J5_SAW_TIME tier=",tier()," profile=",stock_line()," measured_ms=",elapsed," frames=",frame_count," frame_p95_ms=",delays[mini(delays.size()-1,ceili(delays.size()*.95)-1)],
  " seed=",source_id.seed," n=",SawReceipt.normal_of(e)," offset=",SawReceipt.offset_of(e)," child_volume_m3=",a.volume,"/",b.volume," child_indices=",a.indices.size(),"/",b.indices.size())
 await record("99-timed-cut")
 key(KEY_ESCAPE);await settle(4)
 return true

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 if DisplayServer.get_name()=="headless":quit(3);return
 audit_size=Vector2i(900,600) if flags.has("--compact") else Vector2i(1280,800)
 measure_tier=1 if flags.has("--j5-only-I") else 5
 prefix="j5-"+str(audit_size.x)+"-"
 pictures=flags.has("--j5-photos");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=start_coins;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 if not checked(tier()==1,"actual new game starts at I without any override to tier"):await finish();return
 root.mode=Window.MODE_WINDOWED;root.size=audit_size
 if not await launch_world():await finish();return
 initial_workshop=bench.global_transform
 initial_site=int(farm.progress_data.lapidary_site)
 footprint=bench.reservation(Vector2(bench.position.x,bench.position.z))
 if not await stocked():await finish();return
 pre_ledger=outsider_ledger()
 await work_through()
 await finish()

func architecture_digest()->Array:
 var observed:Array=[]
 var roots_:Array[Node3D]=[]
 var shell:=bench.find_child("WorkshopTierShell",true,false) as Node3D
 var fit:=bench.find_child("WorkshopFitout",true,false) as Node3D
 if is_instance_valid(shell):roots_.append(shell)
 else:
  for old_geometry:Node in bench.get_children():
   if old_geometry is MeshInstance3D and old_geometry.is_visible_in_tree():roots_.append(old_geometry as Node3D)
 if is_instance_valid(fit):roots_.append(fit)
 for root_part in roots_:
  var meshes:Array=root_part.find_children("*","MeshInstance3D",true,false)
  if root_part is MeshInstance3D:meshes.append(root_part)
  for m:MeshInstance3D in meshes:
   if not m.is_visible_in_tree() or m.mesh==null:continue
   var local_:Vector3=bench.to_local(m.global_position)
   var aabb:=m.get_aabb()
   var vertices:PackedVector3Array=m.mesh.get_faces()
   observed.append(["%.4f,%.4f,%.4f"%[local_.x,local_.y,local_.z],hash(vertices),vertices.size(),aabb])
 observed.sort_custom(func(a,b):return str(a)<str(b))
 return observed
func roof_hits(xz:Vector2)->int:
 # A render-mesh witness; movement itself is tested separately by real field
 # stepping. No imaginary collider or shader color counts as overhead cover.
 var low:=bench.to_global(Vector3(xz.x,1.76,xz.y))
 var high:=bench.to_global(Vector3(xz.x,4.57,xz.y))
 var hits:=0
 for m:MeshInstance3D in bench.find_children("*","MeshInstance3D",true,false):
  if not m.is_visible_in_tree() or m.mesh==null:continue
  var vertices:PackedVector3Array=m.mesh.get_faces()
  for i in range(0,vertices.size()-2,3):
   var contact:Variant=Geometry3D.segment_intersects_triangle(low,high,m.to_global(vertices[i]),m.to_global(vertices[i+1]),m.to_global(vertices[i+2]))
   if contact!=null:hits+=1
 return hits

func visit_real(k:int)->bool:
 var fitted:Node3D=bench.find_child("WorkshopFitout",true,false) as Node3D
 var shell:Node3D=bench.find_child("WorkshopTierShell",true,false) as Node3D
 var measured:=architecture_digest()
 if not checked(not measured.is_empty() and not tier_signatures.values().has(measured),"installed structure changes physical sizes/counts, not just paint "+str(k)):return false
 tier_signatures[k]=measured
 if k!=3:
  check(is_instance_valid(shell) and int(shell.get_meta("workshop_tier",0))==k,"actual separate tier shell mounted")
  check(is_instance_valid(fitted) and int(fitted.get_meta("tier",0))==k,"actual tier-specific interior fitout mounted")
 else:
  check(not is_instance_valid(shell),"Tier III keeps the original compatible shell")
 if not checked(afoot(Vector2(0,1.46)) and afoot(FRONT_STANCE),"walk actual center line from approach to front-gallery/counter stance I–V "+str(k)):return false
 var p:=bench.to_local(field.position)
 var hits:=roof_hits(Vector2(p.x,p.z))
 print("RESULT J5_VISIT tier=",k," actual_feet_local=",p," mesh_parts=",measured.size()," overhang_intersections=",hits," collision_shapes=",bench.solid_rects().size())
 if k>=4:
  check(hits>0 and bench.solid_rects().size()>=3,"upper tier walk-under gallery has actual roof geometry and both post collision boxes")
  check(afoot(Vector2(1.12,.94)) and afoot(FRONT_STANCE),"walk to real side of covered gallery without jumping")
 else:
  check(bench.solid_rects().size()==1,"lower tiers retain original single functional collision footprint")
 check(not afoot(Vector2(0.,.22),.135,95),"counter still physically blocks walking into backstage")
 if not checked(afoot(FRONT_STANCE),"stand at intended real working aisle again"):return false
 await aim_world(bench.interaction_point())
 await record("%02d-physical-aisle"%k)
 key(KEY_E);await settle(5)
 if not checked(field.lapidary_desk.is_open(),"sited old desk is genuinely usable at tier "+str(k)):return false
 var n:=node(game,"FaceAcross") as BaseButton
 check(is_instance_valid(n) and n.is_visible_in_tree() and not n.disabled,"real control available from aisle before free-saw mode")
 key(KEY_ESCAPE);await settle(4)
 return checked(not field.lapidary_desk.is_open() and field.first_person.active,"leaving desk restores first-person at same working aisle")

func paid_next(k:int)->bool:
 var quote:Dictionary=farm.lapidary.workshop_upgrades()
 var wallet:int=farm.coins
 var state:=ledger();var bytes:=save_bytes()
 if not checked(quote.tier==k and quote.next_tier==k+1 and quote.price==PRICES[k-1] and quote.can_upgrade,"published real quote matches stage and price"):return false
 if not await open_board():return false
 if k==1:
  if not await board_action("Next"):return false
  check(int(plans.get("preview_tier"))!=k and tier()==k and farm.coins==wallet and save_bytes()==bytes,"physical maquette preview never builds nor charges")
  await record("00-free-model-preview")
 if k==1:
  var build:=board_xy("Build")
  left_(build,true);await create_timer(.09).timeout
  left_(build,true);await create_timer(.82).timeout
  check(tier()==k and farm.coins==wallet and save_bytes()==bytes,"last input was never released: duplicate down event cannot authorize upgrade")
  left_(build,false);await settle(6)
 elif not await board_action("Build"):return false
 if not checked(int(plans.get("quoted_tier"))==k and tier()==k and farm.coins==wallet and save_bytes()==bytes,"first Build action quotes only"):return false
 if not await board_action("Build",.19):return false
 check(tier()==k and ledger()==state and farm.coins==wallet and save_bytes()==bytes,"early release withdraws confirmation, no charge")
 if not await board_action("Build",.93):return false
 if not checked(tier()==k+1 and farm.coins==wallet-PRICES[k-1] and same_json(ledger(),disk_state().get("lapidary",{})),"deliberate hold pays once and persists physical upgrade"):return false
 var upgraded:=ledger();var committed:=save_bytes()
 if not await board_action("Build",.10):return false
 check(tier()==k+1 and ledger()==upgraded and farm.coins==wallet-PRICES[k-1] and save_bytes()==committed,"a repeated tap cannot advance another tier or charge")
 print("RESULT J5_PAID ",k," -> ",tier()," price=",PRICES[k-1]," balance=",farm.coins," persisted=",ledger().get("workshop",{})," same_specimen=",outsider_ledger()==pre_ledger)
 if not await board_action("Exit"):return false
 return checked(not plans.is_open() and root.get_camera_3d()==neutral_eye,"physical Exit restores same first-person view")

func work_through()->void:
 for k in range(1,measure_tier+1):
  var p:Dictionary=farm.lapidary.workshop_tool_profile()
  if not checked(tier()==k and is_equal_approx(float(p.cut_checkpoint_s),CUT_INTERVALS[k-1]) and is_equal_approx(float(p.finish_checkpoint_s),FINISH_INTERVALS[k-1]),"actual workshop selects effective checkpoint timing profile "+str(k)):return
  if not await visit_and_capture(k):return
  if k<measure_tier:
   if not await paid_next(k):return
 if measure_tier==5:
  if not await open_board():return
  var before:=ledger();var wallet:int=farm.coins;var raw:=save_bytes()
  if not await board_action("Build"):return
  if not await board_action("Build",.96):return
  check(tier()==5 and ledger()==before and farm.coins==wallet and save_bytes()==raw,"maximum-tier board cannot create extra receipts or debit")
  if not await board_action("Exit"):return
  var saved:=ledger()
  if not checked(farm.load_game(false,false) and tier()==5 and same_json(ledger(),saved) and farm.coins==wallet,"ordinary save reload preserves five tiers and previously purchased stone"):return
  if not await launch_world():return
  check(tier()==5 and bench.global_transform.is_equal_approx(initial_workshop) and int(farm.progress_data.lapidary_site)==initial_site,"rebuilt Main installs V at original site transform")
  var rebuilt:=architecture_digest()
  check(rebuilt==tier_signatures[5],"new scene restores same shell-and-fitout static meshes, positions and topology")
  print("RESULT J5_REPLAY count_before/after=",tier_signatures[5].size(),"/",rebuilt.size()," exact=",rebuilt==tier_signatures[5])
 if not await timed_cut():return
