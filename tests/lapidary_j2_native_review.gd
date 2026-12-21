extends "res://tests/lapidary_j1_native_review.gd"
## J2 runtime fixture: no direct call to cycle or toggle. Native field aiming +
## real E drives two physical targets. Close camera is explicitly test-only.
var study:Node3D
var eye:Camera3D
var probe:Camera3D
const LABELS := ["jade","amethyst","agate","quartz","amber","turquoise"]

func _initialize()->void:
 print("J2_NATIVE_PID ",OS.get_process_id())
 create_timer(142.).timeout.connect(func():quit(90))
 call_deferred("run")

func look_at_point(point:Vector3)->void:
 var v:=eye.global_position.direction_to(point)
 game._camera_yaw=rad_to_deg(atan2(-v.x,-v.z))
 field.first_person.pitch=-rad_to_deg(asin(v.y))
 game._update_camera()
 field._update_prompt()

func approach_glass()->bool:
 # Same field walk solver as the normal farm route, never set feet directly.
 var p:=bench.to_global(Vector3(.21,0.,1.10))
 var target:=Vector2(p.x,p.z)
 game._camera_yaw=0.;field.first_person.pitch=0.;game._update_camera()
 for i in 140:
  var drift:=target-Vector2(field.position.x,field.position.z)
  if drift.length()<.055:break
  field.step(Vector2(drift.x,-drift.y).normalized(),.022)
 for i in 5:field.step(Vector2.ZERO,.025)
 return checked(Vector2(field.position.x,field.position.z).distance_to(target)<.18,"actual foot movement reaches glass stand")
func physical_action(id:String)->bool:
 var target:Vector3=study.action_point(id)
 look_at_point(target)
 await settle(3)
 field._update_prompt()
 var hit:Dictionary=field._interactable
 print("J2_RAY ",id," target=",target," hits=",hit," player=",field.position," eye=",eye.global_position)
 if not checked(hit.get("kind","")=="lapidary_optics" and hit.get("id","")==id,"aimed E resolves physical "+id):return false
 var before:=eye.global_transform
 var player:Vector3=field.position
 var mouse:=Input.mouse_mode
 key(KEY_E);await settle(5)
 check(root.get_camera_3d()==eye and eye.global_transform.is_equal_approx(before) and player.is_equal_approx(field.position) and mouse==Input.mouse_mode and field.first_person.active and not field.lapidary_desk.is_open(),"physical "+id+" keeps first-person state and camera")
 return true

func setup_close()->void:
 if is_instance_valid(probe):return
 var anchor:Node3D=study.find_child("SampleSupport",true,false) as Node3D
 if not is_instance_valid(anchor):anchor=study.active_sample
 probe=Camera3D.new()
 probe.name="QAFixedMacro";probe.fov=36.;probe.near=.025;probe.cull_mask=eye.cull_mask
 study.add_child(probe)
 var point:Vector3=anchor.global_position+Vector3.UP*.105
 var basis:Basis=bench.global_basis
 probe.look_at_from_position(point+basis*Vector3(0.,.23,.54),point,Vector3.UP)
 print("RESULT J2_MACRO pose=",probe.global_transform," fov=",probe.fov," size=",root.size)

func active_physical_light()->bool:
 var lamp:=study.find_child("SpecimenBacklight",true,false) as SpotLight3D
 return is_instance_valid(lamp) and lamp.is_visible_in_tree() and lamp.light_energy>0.

func macro_frame(id:String)->Image:
 setup_close();probe.make_current()
 var was_visible:bool=hud.visible
 hud.hide()
 await settle(8)
 await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 if pictures and not checked(frame!=null and not frame.is_empty() and frame.save_webp(private_dir.path_join(prefix+id+".webp"),false,.95)==OK,"native close frame "+id):pass
 hud.visible=was_visible
 eye.make_current()
 await settle(3)
 return frame

func compare_native(a:Image,b:Image,kind:String)->void:
 if a==null or b==null or a.get_size()!=b.get_size():return
 var w:=a.get_width(); var h:=a.get_height()
 var bounds_:=Rect2i(int(w*.42),int(h*.40),int(w*.16),int(h*.20))
 var changes:=0;var count:=0;var delta:=0.
 for y in range(bounds_.position.y,bounds_.end.y,2):
  for x in range(bounds_.position.x,bounds_.end.x,2):
   var v:=a.get_pixel(x,y)
   var q0:=b.get_pixel(x,y)
   var d:float=(absf(v.r-q0.r)+absf(v.g-q0.g)+absf(v.b-q0.b))/3.
   delta+=d
   changes+=int(d>.018)
   count+=1
 print("RESULT J2_LIGHT ",kind," roi=",str(bounds_)," mad=",delta/float(count)," changed=",changes,"/",count)

func finish()->void:
 print("RESULT J2_NATIVE ",checks-failures,"/",checks," backend=",RenderingServer.get_current_rendering_method()," size=",root.size," renderer=",RenderingServer.get_video_adapter_name())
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
 prefix="j2-"+str(audit_size.x)+"-"
 pictures=flags.has("--j2-photos")
 private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=120;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=audit_size
 if not await enter_new_scene():await finish();return
 key(KEY_ESCAPE);await settle(6)
 eye=root.get_camera_3d()
 if not checked(field.first_person.active and eye==game.world.camera and not field.lapidary_desk.is_open(),"first-person returns to physical space"):await finish();return
 study=bench.get("mineral_study") as Node3D
 if not checked(is_instance_valid(study),"real integrated optical bench exists"):await finish();return
 if not approach_glass():await finish();return
 var ledger:Dictionary=farm.lapidary.snapshot()
 var disk:=save_bytes()
 var seen:Dictionary={}
 check(study.find_child("SpecimenBacklight",true,false) is SpotLight3D,"physical rear spotlight exists on stand, not color toggle alone")
 look_at_point(study.action_point("sample"))
 await record("first-person-workshop")
 look_at_point(study.action_point("light"))
 await timing("optical-stand-before")
 for index in 6:
  var kind:=str(study.current_kind)
  var sample:Node3D=study.active_sample
  if not checked(is_instance_valid(sample) and not seen.has(kind),"unique visible specimen "+kind):await finish();return
  var digest:=mesh_digest(sample)
  seen[kind]=digest
  check(not digest.is_empty(),"actual 3D mesh "+kind)
  check(study.get_children().filter(func(n):return n is Node3D and str(n.name).begins_with("StudySample") and n.is_visible_in_tree()).size()==1,"only one active physical reference specimen "+kind)
  if study.backlit:
   if not await physical_action("light"):await finish();return
  check(not study.backlit and not active_physical_light(),"real spotlight off "+kind)
  var dark:=await macro_frame("%02d-%s-off"%[index+1,LABELS[index]])
  if not await physical_action("light"):await finish();return
  check(study.backlit and active_physical_light() and study.active_sample==sample and mesh_digest(sample)==digest,"real spotlight changes while geometry stays fixed "+kind)
  var bright:=await macro_frame("%02d-%s-on"%[index+1,LABELS[index]])
  compare_native(dark,bright,kind)
  if index==0:await record("first-person-backlit")
  if not await physical_action("sample"):await finish();return
 check(seen.size()==6 and seen.has(str(study.current_kind)),"all six are accessible and cycling wraps")
 check(farm.lapidary.snapshot()==ledger and farm.coins==120 and save_bytes()==disk,"both physical actions leave wallet and save immutable")
 await timing("optical-stand-after")
 if flags.has("--j2-controlled"):await controlled_optics()
 await finish()
# Isolated lab only: same production shading, fixed frontal capture, true
# geometric depth, film area and distance held constant. Not gameplay shots.
func panel_frame(v:SubViewport)->Image:
 await settle(7)
 await RenderingServer.frame_post_draw
 return v.get_texture().get_image()

func central_rgb(img:Image)->Vector3:
 var sum:=Vector3.ZERO
 var n:=0
 for y in range(img.get_height()/2-24,img.get_height()/2+24,2):
  for x in range(img.get_width()/2-34,img.get_width()/2+34,2):
   var c:=img.get_pixel(x,y)
   sum+=Vector3(c.r,c.g,c.b);n+=1
 return sum/float(n)

func controlled_optics()->void:
 const Optics=preload("res://scripts/lapidary_optics_v2.gd")
 var viewport:=SubViewport.new()
 viewport.name="QLabPinnedThickness"
 viewport.size=Vector2i(512,384)
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(viewport)
 var sky:=WorldEnvironment.new()
 sky.environment=Environment.new()
 sky.environment.background_mode=Environment.BG_COLOR
 sky.environment.background_color=Color("1d2426")
 sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 sky.environment.ambient_light_color=Color("9da5a5")
 sky.environment.ambient_light_energy=.32
 viewport.add_child(sky)
 var camera:=Camera3D.new()
 viewport.add_child(camera)
 camera.position=Vector3(0,0,.35)
 camera.fov=36.;camera.near=.025
 camera.make_current()
 var lamp:=OmniLight3D.new()
 lamp.position=Vector3(0,.025,-.22);lamp.light_energy=2.6;lamp.omni_range=1.05
 lamp.shadow_enabled=false
 viewport.add_child(lamp)
 var slab:=MeshInstance3D.new();var block:=BoxMesh.new()
 slab.mesh=block
 viewport.add_child(slab)
 var luminance:=Vector3(.2126,.7152,.0722)
 var paired:Dictionary={}
 for kind:int in [0,4,5]:
  var measured:Array=[]
  for thick:float in [.012,.060]:
   block.size=Vector3(.195,.165,thick);slab.position.z=-thick/2.
   var frames:Array=[]
   for on:bool in [false,true]:
    lamp.visible=on
    slab.material_override=Optics.material(395281,kind,thick,true)
    var frame:=await panel_frame(viewport)
    if not checked(frame!=null and not frame.is_empty(),"native controlled slab frame"):continue
    frames.append(central_rgb(frame).dot(luminance))
    if pictures:
     var tag:String="lab-"+LABELS[kind]+"-"+str(roundi(thick*1000.))+"mm-"+("on" if on else "off")
     frame.save_webp(private_dir.path_join(prefix+tag+".webp"),false,.94)
   if frames.size()==2:measured.append(float(frames[1])-float(frames[0]))
  if measured.size()==2:
   print("RESULT J2_THICKNESS ",LABELS[kind]," delta12mm/60mm=",measured[0],"/",measured[1]," real_geometry=12/60mm light=behind")
   paired[kind]=measured
   if kind in [0,4]:check(float(measured[0])>float(measured[1]),"thin stronger than thick under same physical light "+LABELS[kind])
 if paired.size()==3:
  check(absf(paired[5][0]) < .25*minf(absf(paired[0][0]),absf(paired[4][0])) and absf(paired[5][1])<.045,"turquoise stays much less transmissive than jade and amber")
 # Explicit unshaded inclusion: its signal is read natively through quartz,
 # then removed by changing only fallback material, not its visibility/mesh.
 block.size=Vector3(.195,.165,.048);slab.position.z=-.024
 var needle:=MeshInstance3D.new()
 var pin:=BoxMesh.new();pin.size=Vector3(.06,.05,.008);needle.mesh=pin
 var pick:=StandardMaterial3D.new();pick.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;pick.albedo_color=Color(1.,.03,.78)
 needle.material_override=pick;needle.position.z=-.029
 viewport.add_child(needle)
 lamp.visible=false
 var rgb:Array=[]
 for fallback:bool in [false,true]:
  slab.material_override=Optics.quartz_window(509167,.048,false,fallback)
  var frm:=await panel_frame(viewport)
  if not checked(frm!=null and not frm.is_empty(),"native quartz reveal frame"):continue
  rgb.append(central_rgb(frm))
  if pictures:frm.save_webp(private_dir.path_join(prefix+"lab-quartz-"+("matte" if fallback else "clear")+".webp"),false,.94)
 if rgb.size()==2:
  print("RESULT J2_QUARTZ independent-pin-clear/matte ",rgb[0],"/",rgb[1])
  check(needle.visible and (rgb[0] as Vector3).x-(rgb[0] as Vector3).y>(rgb[1] as Vector3).x-(rgb[1] as Vector3).y+.035,"physical marker reads through clear but not matte")
 viewport.queue_free()
