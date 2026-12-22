extends "res://tests/lapidary_j1_native_review.gd"
## Native J3 route. All buys, jig changes, clamp/feed, child switches and
## restores are controlled through player input. The receipt and mesh are
## read only for assertions; no fixture injects a result or ledger.
const SawReceipt=preload("res://scripts/lapidary_saw_receipt.gd")
const CutKernel=preload("res://scripts/lapidary_free_cut.gd")
const LOOK_SCALE=.105
var saw:Node3D
var saved_eyes:Camera3D
var shot_eye:Camera3D
var saved_world:Transform3D
var start_wallet:=0
var source_id:Dictionary={}
var seen_events:Array=[]
var saved_mouse:=0
var rig:Node3D

func _initialize()->void:
 print("J3_NATIVE_PID ",OS.get_process_id())
 create_timer(142.).timeout.connect(func():quit(90))
 call_deferred("run")

func aim_world(point:Vector3)->void:
 var lens:=root.get_camera_3d()
 var dir:Vector3=lens.global_position.direction_to(point)
 var yaw:=rad_to_deg(atan2(-dir.x,-dir.z))
 var pitch_:float=-rad_to_deg(asin(dir.y))
 var dys:=wrapf(yaw-float(game._camera_yaw),-180.,180.)
 var dps:=pitch_-float(field.first_person.pitch)
 var ev:=InputEventMouseMotion.new()
 ev.position=root.get_visible_rect().size*.5
 ev.screen_relative=Vector2(-dys,dps)/LOOK_SCALE
 ev.relative=ev.screen_relative
 root.push_input(ev,true)
 await settle(3)
 field._update_prompt()

func rendered_caps()->void:
 var controls:Dictionary=rig.get_meta("controls",{})
 var original:Array[Label3D]=[]
 await settle(18)
 await RenderingServer.frame_post_draw
 var base:=root.get_texture().get_image()
 if not checked(base!=null and not base.is_empty(),"real integrated framebuffer for control lookup"):return
 var scale_:Vector2=Vector2(base.get_size())/root.get_visible_rect().size
 # Compare actual native glyphs against a one-frame hidden-label control.
 # Depth testing and production colors stay unchanged; restore before photos.
 for id:String in controls:
  var anchor:Node3D=controls[id]
  var label:=anchor.get_node_or_null("CapLegend") as Label3D
  if not checked(is_instance_valid(label) and label.is_visible_in_tree() and not label.no_depth_test,"real depth-tested cap legend "+id):continue
  original.append(label);label.hide()
 await settle(21)
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 for label:Label3D in original:label.show()
 if not checked(img!=null and img.get_size()==base.get_size(),"control diagnostic uses same native view"):return
 var lens:=root.get_camera_3d()
 for id:String in controls:
  var anchor:Node3D=controls[id]
  var pos:=Vector2i(lens.unproject_position(anchor.global_position)*scale_)
  var box:=Rect2i(pos-Vector2i(20,15),Vector2i(40,30)).intersection(Rect2i(Vector2i.ZERO,img.get_size()))
  var found:=0
  for y in range(box.position.y,box.end.y):
   for x in range(box.position.x,box.end.x):
    var c:=img.get_pixel(x,y)
    var g:=base.get_pixel(x,y)
    if maxf(absf(c.r-g.r),maxf(absf(c.g-g.g),absf(c.b-g.b)))>.105:found+=1
  print("RESULT J3_VISIBLE_CAP ",id," clipped_marker=",str(pos)," real_depth_pixels=",found)
  check(found>=8,"in-context visible physical legend "+id)
 await settle(21)
# Walk through the customer's aisles, never through the island. Works with the
# actual field movement/collision solver, including rotated hall world axes.
func aisle_walk(end:Vector2)->bool:
 var start:Vector3=bench.to_local(field.position)
 var route:Array[Vector2]=[]
 if bench.large_hall and ((start.z>.48 and end.y<-.9) or (start.z<-.9 and end.y>.48)):
  var side:=2.56 if (end.x>0. or (absf(end.x)<.3 and start.x>0.)) else -2.56
  route.append(Vector2(side,1.02 if start.z>.48 else -1.72))
  route.append(Vector2(side,-1.72 if end.y<-.9 else 1.02))
 route.append(end)
 game._camera_yaw=0.;field.first_person.pitch=0.;game._update_camera()
 for loc in route:
  var target:Vector3=bench.to_global(Vector3(loc.x,0,loc.y))
  for i in 350:
   var d:=Vector2(target.x-field.position.x,target.z-field.position.z)
   if d.length()<.055:break
   field.step(Vector2(d.x,-d.y).normalized(),.023)
  for i in 5:field.step(Vector2.ZERO,.025)
  if Vector2(target.x-field.position.x,target.z-field.position.z).length()>.20:
   print("J8_AISLE_MISS ",loc," got ",bench.to_local(field.position));return false
 return true

func enter_saw()->bool:
 if field.lapidary_desk.is_open():
  key(KEY_ESCAPE);await settle(4)
 saved_eyes=root.get_camera_3d()
 if not checked(saved_eyes==game.world.camera and field.first_person.active,"world first-person camera restored before finding free saw"):return false
 var point:Vector3=bench.saw_entry_point()
 if not checked(point.is_finite(),"physical free-saw entry exists"):return false
 # Retain the real F7 path; only walk the final 0.38m using world solver.
 if bench.large_hall and not aisle_walk(Vector2(.20,1.12)):return false
 var at:=bench.to_global(Vector3(.20,0,1.12))
 var target:=Vector2(at.x,at.z)
 game._camera_yaw=0.;field.first_person.pitch=0.;game._update_camera()
 for z in 96:
  var diff:=target-Vector2(field.position.x,field.position.z)
  if diff.length()<.065:break
  field.step(Vector2(diff.x,-diff.y).normalized(),.023)
 for z in 5:field.step(Vector2.ZERO,.025)
 var original:=saved_eyes.global_transform
 await aim_world(point)
 var target_kind:String=str(field._interactable.get("kind",""))
 print("J3_ENTRY hit=",field._interactable," feet=",field.position," point=",point," eye=",saved_eyes.global_position)
 if not checked(not saved_eyes.global_transform.is_equal_approx(original) and target_kind=="lapidary_free_saw","raw captured mouse aims at actual free-saw field target"):return false
 saved_world=saved_eyes.global_transform;saved_mouse=Input.mouse_mode
 key(KEY_E);await settle(5)
 if not Array(OS.get_cmdline_user_args()).has("--j7-light"):
  key(KEY_F2);await settle(2)
 saw=bench.get("free_saw") as Node3D
 if not checked(is_instance_valid(saw),"actual installed die-saw controller exists"):return false
 rig=saw.get("rig") as Node3D
 if not is_instance_valid(rig):rig=bench.find_child("FreeSawRig",true,false) as Node3D
 return checked(saw.get("eye")==root.get_camera_3d() and is_instance_valid(rig) and rig.is_visible_in_tree(),"physical E opens first-person jig view")

func control_xy(action:String)->Vector2:
 var p:Vector3=saw.aim_point(action)
 var lens:=root.get_camera_3d()
 if not p.is_finite() or lens.is_position_behind(p):return Vector2.INF
 var center:=lens.unproject_position(p)
 return center if root.get_visible_rect().has_point(center) else Vector2.INF

func click_part(action:String,shift:bool=false)->bool:
 var p:=control_xy(action)
 if not checked(p.is_finite() and saw._target(p)==action,"physical button is the first ray target: "+action):return false
 for down in [true,false]:
  var e:=InputEventMouseButton.new()
  e.position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;e.shift_pressed=shift
  root.push_input(e,true)
  await settle(2 if down else 4)
 return true

func keyboard_feed_releases()->void:
 for i in 6:key(KEY_TAB)
 await settle(2)
 var ev:=InputEventKey.new()
 ev.keycode=KEY_ENTER;ev.physical_keycode=KEY_ENTER;ev.pressed=true
 root.push_input(ev,true)
 await create_timer(.08).timeout
 ev=ev.duplicate() as InputEventKey;ev.pressed=false
 root.push_input(ev,true)
 await create_timer(.40).timeout
 check(progress()==0 and work().history.is_empty(),"quick Enter key-up cancels feed before the first durable checkpoint")

func work()->Dictionary:
 return farm.lapidary.saw_view()

func progress()->int:
 return int(work().get("draft",{}).get("progress_q",-1))

func ledger()->Dictionary:
 return farm.lapidary.snapshot()

func active_render()->Array:
 var rendered:Array=[]
 if not is_instance_valid(rig):return rendered
 var ms:Array=rig.find_children("*","MeshInstance3D",true,false)
 var current:=saw.get("piece") as MeshInstance3D
 if is_instance_valid(current) and not ms.has(current):ms.append(current)
 for m:MeshInstance3D in ms:
  if not m.is_visible_in_tree() or m.mesh==null:continue
  for i in m.mesh.get_surface_count():
   if m.mesh.surface_get_name(i)!="SawnSection":continue
   var a:Array=m.mesh.surface_get_arrays(i)
   var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   rendered.append([v.size(),hash(v),hash(a[Mesh.ARRAY_INDEX])])
 return rendered

func plane_caps(p:Dictionary,n:Vector3,d:float)->int:
 var k:=0
 var v:PackedVector3Array=p.vertices
 var ix:PackedInt32Array=p.indices
 var s:PackedInt32Array=p.surfaces
 for i in s.size():
  if s[i]!=1:continue
  if absf(n.dot(v[ix[3*i]])-d)<=.000018 and absf(n.dot(v[ix[3*i+1]])-d)<=.000018 and absf(n.dot(v[ix[3*i+2]])-d)<=.000018:k+=1
 return k

func feed(partial:bool)->bool:
 var p:=control_xy("Feed")
 if not checked(p.is_finite() and saw._target(p)=="Feed","feed ray identifies its actual control"):return false
 var started:=Time.get_ticks_msec()
 var before:Dictionary=work()
 var count:int=before.history.size()
 left_(p,true)
 while Time.get_ticks_msec()-started<6500:
  await process_frame
  if partial and progress()>=180:break
  if not partial and work().history.size()>count:break
 left_(p,false)
 await settle(6)
 if partial:
  return checked(work().history.size()==count and progress()>=180 and progress()<1000,"partial feed advances durable checkpoints without manufacturing a result")
 return checked(work().history.size()==count+1 and work().draft.is_empty(),"continuous held feed completes exactly one geometric cut")

func verify_result(parent:String,source:Dictionary)->bool:
 var w:=work()
 var e:Dictionary=w.history.back()
 var n:=SawReceipt.normal_of(e)
 var off:=SawReceipt.offset_of(e)
 var a:Dictionary=w.pieces[e.negative]
 var b:Dictionary=w.pieces[e.positive]
 var parent_gone:bool=not w.pieces.has(parent)
 var va:int=a.vertices.size();var vb:int=b.vertices.size()
 var ia:int=a.indices.size();var ib:int=b.indices.size()
 var loss:=float(source.volume)-float(a.volume)-float(b.volume)
 var ca:=plane_caps(a,n,off-CutKernel.KERF_M*.5)
 var cb:=plane_caps(b,n,off+CutKernel.KERF_M*.5)
 print("RESULT J3_CUT ",w.history.size()," parent=",parent," outputs=",e.negative,"/",e.positive," n=",n," off_m=",off," v=",va,"/",vb," i=",ia,"/",ib," cap_tris=",ca,"/",cb," kerf_m3=",loss)
 check(e.parent==parent and parent_gone and a.vertices!=b.vertices and a.indices.size()>0 and b.indices.size()>0,"parent replaced by two real child meshes "+parent)
 check(ca>0 and cb>0 and loss>0.,"both children carry true planes with positive removed kerf")
 check(farm.coins==start_wallet-8 and ledger().get("specimen",{})==source_id and same_json(ledger(),disk_state().get("lapidary",{})),"cut preserves specimen and paid wallet value / exact disk receipt")
 seen_events.append(e)
 return true

func finish()->void:
 print("RESULT J3_NATIVE ",checks-failures,"/",checks," captures=",stages," size=",root.size," backend=",RenderingServer.get_current_rendering_method())
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 if DisplayServer.get_name()=="headless":quit(3);return
 audit_size=Vector2i(900,600) if flags.has("--compact") else Vector2i(1280,800)
 prefix="j3-"+str(audit_size.x)+"-"
 pictures=flags.has("--j3-photos");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 start_wallet=120;farm.coins=start_wallet;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=audit_size
 if not await enter_new_scene():await finish();return
 if not await click_named(game,"LotDew"):await finish();return
 await near_record("01-old-angle-selection")
 if not await click_named(game,"BuyStone"):await finish();return
 source_id=ledger().get("specimen",{})
 if not checked(ledger().phase=="rough" and source_id.has("seed") and farm.coins==112,"native desk bought versioned rough once"):await finish();return
 if not await enter_saw():await finish();return
 await rendered_caps()
 await record("02-free-saw-entered")
 await timing("free-saw-idle")
 await cut_path()
 await finish()

func angle_target(degrees:float)->bool:
 for i in 18:
  var before:float=float(saw.get("angle_deg"))
  var delta:float=wrapf(degrees-before,-180.,180.)
  if absf(delta)<.5:return true
  if not await click_part("AnglePlus" if delta>0. else "AngleMinus"):return false
  var after:float=float(saw.get("angle_deg"))
  if absf(wrapf(after-before,-180.,180.))<.5:return checked(false,"angle dial did not turn")
 return checked(false,"angle cannot reach specified yaw")

func configure(degrees:float,raised:bool=false)->bool:
 if not await angle_target(degrees):return false
 if raised:
  if not await click_part("AnglePlus",true):return false
  if not checked(absf(float(saw.get("tilt_deg"))-15.)<.1,"actual shifted angle button changes blade tilt"):return false
 var tilt:=deg_to_rad(float(saw.get("tilt_deg")))
 var n:=Vector3(cos(deg_to_rad(degrees))*cos(tilt),sin(tilt),sin(deg_to_rad(degrees))*cos(tilt))
 var w:=work()
 var src:Dictionary=w.pieces[w.selected]
 var here:float=float(saw.get("offset_m"))
 var target_step:=100
 # Prefer legal near-centre cuts whose location differs from all prior cuts.
 # Never substitute direct scene or ledger setters for physical +/− operations.
 for step:int in [1,-1,0,2,-2,3,-3,4,-4,5,-5,6,-6]:
  var goal:=here+.010*float(step)
  var unique:=true
  for event:Dictionary in seen_events:
   if absf(SawReceipt.offset_of(event)-goal)<.004:unique=false
  if unique and not CutKernel.split(src,n,goal).is_empty():
   target_step=step
   break
 if not checked(target_step!=100,"selected shape admits another angular cut, distinct offset"):return false
 for i in absi(target_step):
  if not await click_part("OffsetPlus" if target_step>0 else "OffsetMinus"):return false
 var actual:=float(saw.get("offset_m"))
 print("RESULT J3_DIAL yaw=",saw.get("angle_deg")," offset=",actual," step_count=",target_step," piece=",w.selected)
 return checked(not CutKernel.split(src,n,actual).is_empty(),"actual dial positions cut the selected solid")

func reload_world()->bool:
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 await settle(4)
 bench=game.world.find_child("LapidaryWorkshop",true,false) as Node3D
 if not checked(is_instance_valid(bench) and bench.placed,"fresh Main builds physical workshop again"):return false
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 game._camera_yaw=0.;field.first_person.pitch=0.;game._update_camera()
 var p:Vector3=bench.approach_point()
 var route:Array[Vector2]=preload("res://tests/lapidary_walk_route.gd").to_workshop(bench)
 route[route.size()-1]=Vector2(p.x,p.z)
 for point in route:
  for i in 320:
   var diff:=point-Vector2(field.position.x,field.position.z)
   if diff.length()<.07:break
   field.step(Vector2(diff.x,-diff.y).normalized(),.035)
  for i in 5:field.step(Vector2.ZERO,.025)
  if not checked(point.distance_to(Vector2(field.position.x,field.position.z))<.24,"reloaded farm walks through real waypoint"):return false
 return await enter_saw()

func assert_new_section(stage:String)->void:
 await create_timer(.22).timeout
 check(not active_render().is_empty(),"a live rendered SawnSection is present "+stage)
 await record(stage)

func cut_path()->void:
 if not await configure(0.):return
 var pre:=work()
 var p1:String=pre.selected
 var first_mesh:Dictionary=pre.pieces[p1]
 await record("03-cut1-set-dials")
 if not await click_part("Clamp"):return
 if not checked(progress()==0,"actual physical clamp seals dial settings and arms stroke"):return
 await keyboard_feed_releases()
 if not await feed(true):return
 var saved:=ledger()
 var q:=progress()
 var partial:Dictionary=work().draft
 var before_bytes:=save_bytes()
 await create_timer(.36).timeout
 check(progress()==q and save_bytes()==before_bytes and work().history.is_empty(),"released feed stays paused; disk and ledger unchanged")
 await record("04-cut1-released")
 key(KEY_ESCAPE);await settle(4)
 if not checked(not saw.is_open() and root.get_camera_3d()==saved_eyes and saved_eyes.global_transform.is_equal_approx(saved_world) and (not root.has_focus() or Input.mouse_mode==saved_mouse),"Esc restores first-person camera and respects focus-gated mouse recapture"):return
 if not checked(farm.load_game(false,false) and same_json(ledger(),saved),"reads active stroke from real disk before rebuilding farm"):return
 if not await reload_world():return
 check(work().selected==p1 and work().draft==partial and progress()==q,"fresh Main restores exact checkpoint, clamp and child")
 await record("05-cut1-resumed")
 if not await feed(false):return
 verify_result(p1,first_mesh)
 await assert_new_section("06-cut1-real-section")
 await timing("free-saw-after-first")
 var after_first:=work()
 var second:String=after_first.selected
 var second_src:Dictionary=after_first.pieces[second]
 var first_children:Array=[after_first.history[0].negative,after_first.history[0].positive]
 if not checked(second in first_children,"next physical cut targets an actual child of the first"):return
 if not await configure(45.):return
 if not await click_part("Clamp"):return
 if not await feed(false):return
 verify_result(second,second_src)
 await assert_new_section("07-cut2-angular-section")
 var before_switch:=work()
 var switched:String=first_children[0] if second==first_children[1] else first_children[1]
 for i in 6:
  if work().selected==switched:break
  if not await click_part("PieceNext"):return
 var after_switch:=work()
 if not checked(after_switch.selected==switched and after_switch.pieces.has(switched) and before_switch.history==after_switch.history,"physical piece buttons select saved sibling, without recutting"):return
 await record("08-selected-other-child")
 if not await configure(-45.,true):return
 var third_src:Dictionary=after_switch.pieces[switched]
 if not await click_part("Clamp"):return
 if not await feed(false):return
 verify_result(switched,third_src)
 check(absf(SawReceipt.normal_of(seen_events[2]).y)>.20,"actual cut plane has nonzero vertical tilt")
 await assert_new_section("09-cut3-continued")
 var done:=work()
 check(done.history.size()==3 and done.pieces.size()==4,"three real cuts leave four independently selectable pieces")
 for i in seen_events.size():
  for j in range(i):
   check(absf(SawReceipt.normal_of(seen_events[i]).dot(SawReceipt.normal_of(seen_events[j])))<.995 and absf(SawReceipt.offset_of(seen_events[i])-SawReceipt.offset_of(seen_events[j]))>=.004,"events retain distinct plane angle and position")
 var final:=ledger();var final_bytes:=save_bytes()
 if not await click_part("Feed"):return
 await create_timer(.45).timeout
 check(ledger()==final and save_bytes()==final_bytes,"stale feed without clamping cannot duplicate last cut")
 var view_before:=root.get_camera_3d().global_transform
 var roi_ledger:=ledger()
 key(KEY_Q);await settle(5)
 check(not root.get_camera_3d().global_transform.is_equal_approx(view_before) and ledger()==roi_ledger,"Q rotates actual inspection view, not the ledger")
 await record("10-inspect-left")
 key(KEY_R);await settle(4)
 check(root.get_camera_3d().global_transform.is_equal_approx(view_before),"R restores the same physical view from left")
 key(KEY_R);await settle(5)
 await record("11-inspect-right")
 key(KEY_Q);await settle(4)
 await close_mesh()
 key(KEY_ESCAPE);await settle(4)
 check(not saw.is_open() and root.get_camera_3d()==saved_eyes,"physical jig closes after geometry acceptance")
 await aim_world(bench.interaction_point())
 key(KEY_E);await settle(5)
 var old_cut:=node(game,"CutStone") as BaseButton
 var old_buy:=node(game,"BuyStone") as BaseButton
 var old_appraise:=node(game,"AppraiseStone") as BaseButton
 check(field.lapidary_desk.is_open() and ledger()==roi_ledger and (old_cut==null or not old_cut.is_visible_in_tree() or old_cut.disabled) and (old_buy==null or not old_buy.is_visible_in_tree() or old_buy.disabled) and (old_appraise==null or not old_appraise.is_visible_in_tree() or old_appraise.disabled),"old folio is read-only after genuine J3 work starts")

func close_mesh()->void:
 if not pictures:return
 var part:=saw.get("piece") as MeshInstance3D
 if not checked(is_instance_valid(part) and part.mesh.get_surface_count()>1,"diagnostic macro uses exact live workpiece mesh"):return
 # Test-only, separate 3D world. Share the production Mesh resource exactly.
 # Avoid changing the live mesh's render layer inside the player's light setup.
 var panel:=SubViewport.new()
 panel.own_world_3d=true;panel.size=root.size
 panel.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(panel)
 var sky:=WorldEnvironment.new()
 sky.environment=Environment.new()
 sky.environment.background_mode=Environment.BG_COLOR
 sky.environment.background_color=Color("192d2a")
 sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 sky.environment.ambient_light_color=Color("b9c8b6")
 sky.environment.ambient_light_energy=.36
 panel.add_child(sky)
 var duplicate:=MeshInstance3D.new()
 duplicate.mesh=part.mesh
 panel.add_child(duplicate)
 duplicate.global_transform=part.global_transform
 var aim:Vector3=duplicate.to_global(duplicate.get_aabb().get_center())
 var n:Vector3=(duplicate.global_basis*SawReceipt.normal_of(seen_events.back())).normalized()
 var direction:Vector3=(n+Vector3.UP*.29).normalized()
 var cam:=Camera3D.new();cam.fov=28.;cam.near=.025
 panel.add_child(cam);cam.look_at_from_position(aim+direction*.57,aim);cam.make_current()
 var lamp:=OmniLight3D.new();lamp.light_energy=.90;lamp.omni_range=1.2
 panel.add_child(lamp);lamp.global_position=cam.global_position+Vector3.UP*.14
 await settle(9)
 await RenderingServer.frame_post_draw
 var shot_:=panel.get_texture().get_image()
 check(shot_!=null and not shot_.is_empty() and shot_.save_webp(private_dir.path_join(prefix+"12-diagnostic-same-mesh.webp"),false,.95)==OK,"native close diagnostic framebuffer from same mesh resource")
 stages+=1
 panel.queue_free()
 await settle(2)
