extends "res://tests/lapidary_j3_native_review.gd"
## Native J4: purchase and produce two real J3 planes, take one J3 child
## through coarse/fine/polish/inspection with real controls, reconstruct an
## in-progress isolated save. No gameplay mutation through the fixture API.
var bench_finish:Node3D
var finish_rig:Node3D
var finishing_id:=""
var stock_geometry:Dictionary={}
var unchanged_siblings:Dictionary={}
var scope_camera:Transform3D
var scope_fov:=0.
var scope_frame:Image
var scope_roi:=Rect2i()
var photographed_lamp:Light3D
var old_finish_eye:Camera3D
var detail_target:=Vector3.INF

func _initialize()->void:
 print("J4_NATIVE_PID ",OS.get_process_id())
 create_timer(142.).timeout.connect(func():quit(90))
 call_deferred("run")

func finish()->void:
 print("RESULT J4_NATIVE ",checks-failures,"/",checks," captures=",stages," size=",root.size," backend=",RenderingServer.get_current_rendering_method())
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func finish_view()->Dictionary:return farm.lapidary.finish_view()

func open_finish()->bool:
 old_finish_eye=root.get_camera_3d()
 if not checked(old_finish_eye==game.world.camera and field.first_person.active,"first-person walk available before entering finishing"):return false
 if bench.large_hall and not checked(aisle_walk(Vector2(1.36,-1.80)),"walk around real island to lap wheel"):return false
 var point:Vector3=bench.finish_entry_point()
 if not checked(point.is_finite(),"actual placed finishing entry exists"):return false
 await aim_world(point)
 print("RESULT J4_ENTRY ",field._interactable," eye=",old_finish_eye.global_position," body=",field.position," hit=",point)
 if not checked(str(field._interactable.get("kind","")) in ["lapidary_finishing","lapidary_finish"],"raw mouse aims actual finishing entry"):return false
 key(KEY_E);await settle(6)
 bench_finish=bench.get("finishing") as Node3D
 if not checked(is_instance_valid(bench_finish),"installed finishing session exists"):return false
 finish_rig=bench_finish.get("rig") as Node3D
 # J4/J6 explicitly verify the optional advanced workface rather than assuming it is default.
 if bench_finish.has_method("set_simple_mode") and bench_finish.get("simple_mode") and not "--j7-light" in OS.get_cmdline_user_args():
  key(KEY_F2);await settle(2)
 return checked(bench_finish.is_open() and bench_finish.get("eye")==root.get_camera_3d() and is_instance_valid(finish_rig),"actual E anchors the finishing workbench camera")

func finish_xy(action:String)->Vector2:
 var p:Vector3=bench_finish.aim_point(action)
 var lens:=root.get_camera_3d()
 if not p.is_finite() or lens.is_position_behind(p):return Vector2.INF
 var center:=lens.unproject_position(p)
 return center if root.get_visible_rect().has_point(center) else Vector2.INF

func finish_click(action:String)->bool:
 var p:=finish_xy(action)
 if not checked(p.is_finite() and bench_finish._target(p)==action,"native finishing control is first ray target "+action):return false
 left_(p,true);await settle(2)
 left_(p,false);await settle(4)
 return true

func native_caps()->void:
 var controls:Dictionary=finish_rig.get_meta("controls",{})
 if not checked(controls.size()>=9,"all nine finishing controls are in the real rig"):return
 var rows:Dictionary={}
 await settle(18);await RenderingServer.frame_post_draw
 var base:=root.get_texture().get_image()
 if not checked(base!=null and not base.is_empty(),"native finishing viewport snapshot"):return
 var scale_:Vector2=Vector2(base.get_size())/root.get_visible_rect().size
 for id:String in controls:
  var cap:Node3D=controls[id]
  var name_:Label3D=cap.get_node_or_null("CapLegend") as Label3D
  if not is_instance_valid(name_):name_=cap.find_children("*","Label3D",true,false).front() as Label3D if not cap.find_children("*","Label3D",true,false).is_empty() else null
  if not checked(is_instance_valid(name_) and name_.is_visible_in_tree() and not name_.no_depth_test,"physical depth-tested finishing label "+id):continue
  rows[id]=name_;name_.hide()
 await settle(21);await RenderingServer.frame_post_draw
 var hidden:=root.get_texture().get_image()
 for name_:Label3D in rows.values():name_.show()
 if not checked(hidden!=null and hidden.get_size()==base.get_size(),"fixed framebuffer for glyph-only occlusion contrast"):return
 var lens:=root.get_camera_3d()
 for id:String in rows:
  var cap:Node3D=controls[id]
  var xy:=Vector2i(lens.unproject_position(cap.global_position)*scale_)
  var crop:=Rect2i(xy-Vector2i(20,15),Vector2i(40,30)).intersection(Rect2i(Vector2i.ZERO,base.get_size()))
  var count:=0
  for y in range(crop.position.y,crop.end.y):
   for x in range(crop.position.x,crop.end.x):
    var a:=base.get_pixel(x,y);var b:=hidden.get_pixel(x,y)
    count+=int(maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))>.105)
  print("RESULT J4_VISIBLE_CAP ",id," pos=",xy," actual_native_difference=",count)
  check(count>=8,"physical label is actually visible in integrated scene "+id)
 await settle(20)

func geometry(a:Dictionary,b:Dictionary)->bool:
 return a.has_all(["vertices","indices","surfaces","volume"]) and b.has_all(["vertices","indices","surfaces","volume"]) and a.vertices==b.vertices and a.indices==b.indices and a.surfaces==b.surfaces and absf(float(a.volume)-float(b.volume))<1e-11

func weight_mm3(piece_:Dictionary)->float:return float(piece_.get("volume",0.))*1e9

func progress_j4()->int:return int(finish_view().get("draft",{}).get("progress_q",-1))

func finish_feed(partial:bool,stage_name:String)->bool:
 var p:=finish_xy("Feed")
 if not checked(p.is_finite() and bench_finish._target(p)=="Feed","native physical feed reachable "+stage_name):return false
 var n0:int=finish_view().history.size()
 var t0:=Time.get_ticks_usec();var previous:=t0
 var frames_:Array=[]
 left_(p,true)
 while Time.get_ticks_usec()-t0<6800000:
  await process_frame
  var now:=Time.get_ticks_usec()
  frames_.append(float(now-previous)/1000.);previous=now
  if partial and progress_j4()>=200:break
  if not partial and finish_view().history.size()>n0:break
 left_(p,false)
 await settle(6)
 frames_.sort()
 if not frames_.is_empty():
  print("RESULT J4_HELD ",stage_name," partial=",partial," wall_ms_including_intended_feed=",float(previous-t0)/1000.," n=",frames_.size()," frame_p95_ms=",frames_[mini(frames_.size()-1,ceili(frames_.size()*.95)-1)]," max_ms=",frames_.back())
 if partial:return checked(finish_view().history.size()==n0 and progress_j4()>=200 and progress_j4()<1000,"released grinder saves a checkpoint without finishing the pass")
 return checked(finish_view().history.size()==n0+1 and finish_view().draft.is_empty(),"continuous real feed completes precisely one pass "+stage_name)

func cut_two()->bool:
 if not await enter_saw():return false
 if not await configure(0.):return false
 var a:=work()
 var first:String=a.selected
 if not await click_part("Clamp") or not await feed(false):return false
 verify_result(first,a.pieces[first])
 if not await configure(45.):return false
 var b:=work()
 var second:String=b.selected
 if not await click_part("Clamp") or not await feed(false):return false
 verify_result(second,b.pieces[second])
 var wanted:String=work().history.back().positive
 for i in 5:
  if work().selected==wanted:break
  if not await click_part("PieceNext"):return false
 var w:=work()
 if not checked(w.selected==wanted and w.pieces.size()==3 and w.history.size()==2,"actual twin cuts and physical control choose the fuller cut child"):return false
 finishing_id=w.selected;stock_geometry=w.pieces[finishing_id].duplicate(true)
 for id:String in w.pieces:
  if id!=finishing_id:unchanged_siblings[id]=w.pieces[id].duplicate(true)
 await record("01-cut-child")
 key(KEY_ESCAPE);await settle(5)
 return checked(not saw.is_open() and field.first_person.active,"real first-person exits J3 before reaching finishing")

func fresh_world_at_entry()->bool:
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 await settle(4)
 bench=game.world.find_child("LapidaryWorkshop",true,false) as Node3D
 if not checked(is_instance_valid(bench) and bench.placed,"new Main re-creates actual workshop instead of moving a mesh from memory"):return false
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 game._camera_yaw=0.;field.first_person.pitch=0.;game._update_camera()
 var p:Vector3=bench.to_global(Vector3(.2,0,1.12))
 var route:Array[Vector2]=preload("res://tests/lapidary_walk_route.gd").to_workshop(bench)
 route[route.size()-1]=Vector2(p.x,p.z)
 for point in route:
  for i in 320:
   var diff:=point-Vector2(field.position.x,field.position.z)
   if diff.length()<.065:break
   field.step(Vector2(diff.x,-diff.y).normalized(),.035)
  for i in 5:field.step(Vector2.ZERO,.025)
  if not checked(point.distance_to(Vector2(field.position.x,field.position.z))<.24,"read file; actually walked through farm again"):return false
 return await open_finish()

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 if DisplayServer.get_name()=="headless":quit(3);return
 audit_size=Vector2i(900,600) if flags.has("--compact") else Vector2i(1280,800)
 prefix="j4-"+str(audit_size.x)+"-"
 pictures=flags.has("--j4-photos");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 start_wallet=120;farm.coins=start_wallet;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=audit_size
 if not await enter_new_scene():await finish();return
 if not await click_named(game,"LotDew") or not await click_named(game,"BuyStone"):await finish();return
 source_id=ledger().get("specimen",{})
 if not checked(ledger().phase=="rough" and source_id.has("seed") and farm.coins==112,"native bought a versioned specimen once"):await finish();return
 if not await cut_two():await finish();return
 if not await open_finish():await finish();return
 await native_caps()
 await record("02-finishing-bench")
 await finishing_path()
 await finish()

func lap_piece()->MeshInstance3D:
 return bench_finish.get("piece") as MeshInstance3D

func find_rake()->Light3D:
 if not is_instance_valid(finish_rig):return null
 for lux:Light3D in finish_rig.find_children("*","Light3D",true,false):
  if lux is SpotLight3D:return lux
 return null

func light_is_on()->bool:
 var lux:=find_rake()
 return is_instance_valid(lux) and lux.is_visible_in_tree() and lux.light_energy>0.

func actual_lamp(wanted:bool)->bool:
 if light_is_on()!=wanted:
  if not await finish_click("Lamp"):return false
 return checked(light_is_on()==wanted,"real raking lamp state "+str(wanted))

func stage_shader()->int:
 var target:=lap_piece()
 if not is_instance_valid(target) or target.mesh==null:return -1
 var shifted:=-1
 for i in target.mesh.get_surface_count():
  var m:=target.mesh.surface_get_material(i) as ShaderMaterial
  if m==null:continue
  var uniform_:Variant=m.get_shader_parameter("finish_stage")
  if target.mesh.surface_get_name(i)=="FinishedFacet":
   shifted=int(uniform_) if uniform_!=null else -1
  elif uniform_!=null:
   check(int(uniform_)==0,"material stage never changes neighboring cap or rind")
 return shifted

func render_identity()->Array:
 var target:=lap_piece()
 var result:Array=[]
 if not is_instance_valid(target) or target.mesh==null:return result
 for i in target.mesh.get_surface_count():
  var a:Array=target.mesh.surface_get_arrays(i)
  var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  result.append([target.mesh.surface_get_name(i),v.size(),hash(v),hash(a[Mesh.ARRAY_INDEX])])
 return result

func actual_detail(stage_name:String)->void:
 # Technical reframe only, not a new gameplay camera. Same eye coordinates,
 # real light, scene and existing MeshInstance; camera aim and FOV fixed for
 # all three snapshots from the first finished-sample pose.
 if not pictures:return
 var target:=lap_piece()
 if not is_instance_valid(target):return
 var old:=root.get_camera_3d()
 if not detail_target.is_finite():detail_target=target.to_global(target.get_aabb().get_center())
 var cam:=Camera3D.new()
 cam.name="QA_Pinned_Raking_Detail"
 cam.cull_mask=old.cull_mask;cam.near=old.near;cam.far=old.far;cam.fov=22.
 bench_finish.add_child(cam)
 cam.look_at_from_position(old.global_position,detail_target)
 var was:bool=hud.visible
 hud.hide()
 cam.make_current()
 await settle(18)
 await record(stage_name)
 old.make_current()
 hud.visible=was
 cam.queue_free()
 await settle(5)
func render_scope()->Image:
 await settle(18);await RenderingServer.frame_post_draw
 return root.get_texture().get_image()

func face_crop(frame:Image)->Rect2i:
 if frame==null or frame.is_empty():return Rect2i()
 var m:=lap_piece()
 var cam:=root.get_camera_3d()
 var scale_:Vector2=Vector2(frame.get_size())/root.get_visible_rect().size
 var lo:=Vector2(INF,INF);var hi:=Vector2(-INF,-INF)
 for i in m.mesh.get_surface_count():
  if m.mesh.surface_get_name(i)!="FinishedFacet":continue
  var a:Array=m.mesh.surface_get_arrays(i)
  for v:Vector3 in a[Mesh.ARRAY_VERTEX]:
   var p:=cam.unproject_position(m.to_global(v))*scale_
   lo=lo.min(p);hi=hi.max(p)
 if not lo.is_finite() or not hi.is_finite():return Rect2i()
 var b:=Rect2i(Vector2i(lo),Vector2i(hi-lo))
 return b.grow(-maxi(0,mini(b.size.x,b.size.y)/7)).intersection(Rect2i(Vector2i.ZERO,frame.get_size()))

func compare_polish(a:Image,b:Image,area:Rect2i)->void:
 if a==null or b==null or a.get_size()!=b.get_size() or area.get_area()<=0:return
 var old_lum:Array=[];var new_lum:Array=[]
 var delta:=0.;var n:=0;var delta_pixels:=0
 for y in range(area.position.y,area.end.y,2):
  for x in range(area.position.x,area.end.x,2):
   var p:=a.get_pixel(x,y);var q:=b.get_pixel(x,y)
   var old:=p.get_luminance();var newer:=q.get_luminance()
   old_lum.append(old);new_lum.append(newer)
   delta+=absf(old-newer);delta_pixels+=int(absf(old-newer)>.026);n+=1
 if n==0:return
 old_lum.sort();new_lum.sort()
 print("RESULT J4_POLISH_ROI ",area," samples=",n," mean_abs_luma=",delta/float(n)," pixels_changed=",delta_pixels," luma_p90=",old_lum[mini(n-1,ceili(n*.90)-1)],"/",new_lum[mini(n-1,ceili(n*.90)-1)])
 check(delta>.0001,"same production facet pixels respond to actual polish material")

func sibling_geometry()->void:
 var w:=finish_view()
 for id:String in unchanged_siblings:
  check(w.pieces.has(id) and geometry(w.pieces[id],unchanged_siblings[id]),"untouched J3 sibling solid remains equal "+id)

func trimming(before:Dictionary,after:Dictionary,depth_um:int)->void:
 check(weight_mm3(after.active)<weight_mm3(before.active) and not geometry(before.active,after.active),"abrasive changes indexed geometry and removes weight "+str(depth_um)+"um")
 var receipt:Dictionary=after.history.back()
 check(int(receipt.depth_um)==depth_um,"durable stage records requested real geometric removal")
 if not before.facet.is_empty() and not after.facet.is_empty():
  check(absf(float(before.facet.offset_m)-float(after.facet.offset_m)-float(depth_um)*.000001)<.00002,"finished facet advances inward by requested physical depth")
 print("RESULT J4_TRIM depth_um=",depth_um," volume_mm3 ",weight_mm3(before.active),"/",weight_mm3(after.active)," dust_m3=",after.dust_m3," vertices=",before.active.vertices.size(),"/",after.active.vertices.size()," indices=",before.active.indices.size(),"/",after.active.indices.size())

func finishing_path()->void:
 var initial:=finish_view()
 if not checked(initial.enabled and initial.selected==finishing_id and initial.faces.size()>=2 and geometry(initial.active,stock_geometry),"actual two-plane J3 descendant reaches finishing with both real faces"):return
 var faced:int=int(bench_finish.get("face_index"))
 if not await finish_click("FaceNext"):return
 var next_face:=int(bench_finish.get("face_index"))
 if not checked(next_face!=faced and next_face in range(initial.faces.size()),"physical face selector moves to another actual sawn plane"):return
 var face_key:String=initial.faces[next_face].key
 if not await actual_lamp(true):return
 await record("03-original-raking")
 await actual_detail("03a-detail-original")
 if not await actual_lamp(false):return
 if not await finish_click("Prepare"):return
 if not checked(finish_view().draft.face_key==face_key and progress_j4()==0,"prepared coarse tool locks exact physically selected face"):return
 var coarse_begin:=finish_view()
 if not await finish_feed(true,"coarse-released"):return
 var before:=ledger()
 var partial:Dictionary=finish_view().draft
 var bytes:=save_bytes()
 await create_timer(.35).timeout
 check(finish_view().draft==partial and save_bytes()==bytes and geometry(finish_view().active,stock_geometry),"release leaves exact checkpoint and unchanged solid until pass is complete")
 await record("04-coarse-release")
 key(KEY_ESCAPE);await settle(5)
 if not checked(not bench_finish.is_open() and root.get_camera_3d()==old_finish_eye,"leaving returns to actual first-person camera"):return
 if not checked(farm.load_game(false,false) and same_json(ledger(),before),"real persisted pause is read from isolated save"):return
 if not await fresh_world_at_entry():return
 if not checked(finish_view().draft==partial and geometry(finish_view().active,stock_geometry),"new Main restores exact face, token, tool/phase, checkpoint and untrimmed mesh"):return
 await record("05-coarse-resume")
 if not await finish_feed(false,"coarse-resumed"):return
 var coarse:=finish_view()
 trimming(coarse_begin,coarse,2000)
 check(stage_shader()==1 and coarse.certificate.is_empty(),"coarse actual facet material stage only; not yet appraised")
 sibling_geometry()
 await record("06-coarse-real")
 if not await finish_click("Prepare"):return
 if not await finish_feed(false,"fine"):return
 var fine:=finish_view()
 trimming(coarse,fine,500)
 check(stage_shader()==2 and fine.certificate.is_empty(),"mesh uses only fine-ground material before polish")
 var fine_render:=render_identity()
 if not await actual_lamp(true):return
 var light:=find_rake()
 var same_light:Transform3D=light.global_transform
 var light_energy:=light.light_energy
 scope_camera=root.get_camera_3d().global_transform
 scope_fov=root.get_camera_3d().fov
 await record("07-fine-raking")
 await actual_detail("07a-detail-fine")
 scope_frame=await render_scope()
 scope_roi=face_crop(scope_frame)
 await timing("finishing-fine-raking")
 if not await actual_lamp(false):return
 if not await finish_click("Prepare"):return
 if not await finish_feed(false,"polish"):return
 var polished:=finish_view()
 check(polished.stage=="inspect" and polished.certificate.is_empty(),"polished results exist without premature appraisal")
 check(geometry(fine.active,polished.active) and fine.dust_m3==polished.dust_m3 and render_identity()==fine_render,"polish preserves volume, vertices, indices, and physical dust")
 check(stage_shader()==3 and int(polished.history.back().depth_um)==0,"only selected facet roughness stage advances without additional cut")
 sibling_geometry()
 if not await actual_lamp(true):return
 light=find_rake()
 check(root.get_camera_3d().global_transform.is_equal_approx(scope_camera) and is_equal_approx(root.get_camera_3d().fov,scope_fov) and light.global_transform.is_equal_approx(same_light) and is_equal_approx(light.light_energy,light_energy),"fine/polish A/B identical installed light, energy, camera pose and FOV")
 print("RESULT J4_MATCH pose=",scope_camera," fov=",scope_fov," lamp=",same_light," energy=",light_energy," weather=",farm.weather," time=",farm.minute)
 await record("08-polished-raking")
 await actual_detail("08a-detail-polished")
 var after:=await render_scope()
 compare_polish(scope_frame,after,scope_roi)
 await timing("finishing-polished-raking")
 if not await finish_click("Inspect"):return
 var w:=finish_view()
 var cert:Dictionary=w.certificate
 if not checked(w.stage=="complete" and not cert.is_empty() and cert.piece_id==finishing_id and cert.specimen_id==source_id.id,"actual observe button issues certificate for same piece once"):return
 var expected_mass:=roundi(float(w.active.volume)*float(cert.density_kg_m3)*1e6)
 check(absi(int(cert.mass_mg)-expected_mass)<=1 and absi(int(cert.volume_mm3)-roundi(weight_mm3(w.active)))<=1 and cert.dust_mm3>0,"appraisal mass/volume/dust are derived from actually finished geometry")
 var paper:=finish_rig.find_child("PhysicalFinishingCertificate",true,false) as Node3D
 var card_lines:=""
 if is_instance_valid(paper):
  for line:Label3D in paper.find_children("*","Label3D",true,false):card_lines+=" "+line.text
 check(is_instance_valid(paper) and paper.is_visible_in_tree() and root.get_visible_rect().has_point(root.get_camera_3d().unproject_position(paper.global_position)) and ("%.2f"%(float(cert.volume_mm3)*.001)) in card_lines,"certificate is an in-world readable physical card with persisted volume")
 print("RESULT J4_CERT ",cert)
 var final:=ledger()
 check(same_json(final,disk_state().get("lapidary",{})) and farm.coins==112 and final.specimen==source_id,"certificate persisted with actual specimen identity and no added payout")
 await record("09-physical-inspection-card")
 if not await finish_click("Inspect"):return
 check(ledger()==final and farm.coins==112 and finish_view().certificate==cert,"duplicate inspection is idempotent")
 key(KEY_ESCAPE);await settle(4)
 check(not bench_finish.is_open() and root.get_camera_3d()==old_finish_eye,"inspection closes back to genuine world view")
 check(farm.load_game(false,false) and same_json(ledger(),final) and finish_view().certificate==cert and geometry(finish_view().active,w.active),"saved final grade and exact polished geometry restore from an ordinary reload")
