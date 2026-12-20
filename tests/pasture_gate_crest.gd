extends SceneTree
## Use -- --test --save-dir=<new empty absolute directory>.
## Optional --crest-photos captures through the ordinary C view, not an art camera.
const Layout=preload("res://scripts/ranch_layout.gd")
const Art=preload("res://scripts/pasture_gate_crest.gd")
const ZONES:=["poultry","pigs","sheep","cattle"]
const STAND:={"poultry":Vector2(-.55,3.19),"pigs":Vector2(-.55,-2.65),"sheep":Vector2(-.43,-2.70),"cattle":Vector2(-.12,2.69)}
var farm:Node
var game:Node3D
var walk:Node3D
var gates:Node3D
var ok:=0
var bad:=0
var photos:=false
var slot:=""
func _initialize()->void:
 print("CREST_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")
func ck(okay:bool,why:String)->bool:
 if okay:ok+=1
 else:bad+=1;push_error("CREST "+why)
 return okay
func efor(id:String)->Dictionary:
 for e:Dictionary in gates.entries:
  if e.zone==id:return e
 return {}
func snap(name:String)->void:
 if not photos:return
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 ck(img!=null and not img.is_empty() and img.get_width()>=900 and img.save_jpg(slot.path_join("pasture-"+name+".jpg"),.94)==OK,"screenshot "+name)
func aim(at:Vector3)->void:
 var cam:Camera3D=game.world.camera
 var d:=cam.global_position.direction_to(at)
 game._camera_yaw=rad_to_deg(atan2(-d.x,-d.z))
 walk.first_person.pitch=-rad_to_deg(asin(d.y))
 walk.first_person.sync_camera()
 walk._update_prompt()
func run()->void:
 farm=root.get_node("Farm")
 slot=farm.save_dir
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or not args.has("--save-dir="+slot) or not DirAccess.dir_exists_absolute(slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 photos=args.has("--crest-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=645.
 if photos:root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);farm.set_process(false)
 gates=game.world.gates;walk=game.field_control
 if not walk.active:game.toggle_field_mode()
 if not walk.first_person.active:
  var key:=InputEventKey.new()
  key.keycode=KEY_C;key.physical_keycode=KEY_C;key.pressed=true;game._input(key)
 ck(walk.active and walk.first_person.active and root.get_viewport().get_camera_3d()==game.world.camera,"real walk camera")
 var meshes:={}
 var initial:Dictionary=farm.gates.duplicate(true)
 for id:String in ZONES:
  var e:=efor(id)
  var crest:=gates.get_node_or_null("PastureCrest_"+id) as MeshInstance3D
  if not ck(crest!=null and not e.is_empty(),"crest and ordinary field gate "+id):continue
  var mark:=crest.global_position
  ck(crest.get_meta("ranch_building","")==id and crest.get_child_count()==0,"moves with pen, no collision or pick target "+id)
  ck(crest.mesh.get_surface_count()==1 and not meshes.has(crest.mesh),"one distinct solid silhouette "+id)
  meshes[crest.mesh]=true
  var b:=crest.mesh.get_aabb()
  ck(b.size.y>.235 and b.size.y<.31 and b.size.z>.30 and b.size.z<.40 and b.size.x<.12,"jamb-scale piece "+id)
  ck(mark.distance_to(e.terminals.global_position+e.ends[0]+Vector3.UP*(e.height+.004))<.001,"ground-conforming stationary cap "+id)
  var pos:Vector2=STAND[id]
  walk.position=Vector3(pos.x,walk.floor_height(pos),pos.y)
  walk.airborne=false;walk.velocity=Vector2.ZERO;walk.avatar.reset_feet()
  walk.step(Vector2.ZERO,1./60.)
  walk.first_person.sync_camera()
  aim(mark+Vector3.UP*.15)
  var cam:Camera3D=game.world.camera
  ck(cam.is_position_in_frustum(mark+Vector3.UP*.18),"can see gate from yard spine "+id)
  var px:=cam.unproject_position(mark+Vector3.UP*.08).distance_to(cam.unproject_position(mark+Vector3.UP*.25))
  print("CREST scale ",id," vertical_px=",px," height_triangles=",int(crest.mesh.get_faces().size()/3.))
  ck(px>12.,"visible on actual lens "+id)
  if id=="poultry":
   crest.visible=false;await snap("01-chicken-before");crest.visible=true
  await snap({"poultry":"02-chicken","sheep":"03-sheep","pigs":"04-pig","cattle":"05-cow"}[id])
  if not gates._locked(e):
   gates.use(e)
   for i in 50:gates._process(1./60.)
   ck(crest.global_position==mark and float(e.open)>.99,"open leaf does not move crest "+id)
   gates.use(e)
   for i in 50:gates._process(1./60.)
   ck(crest.global_position==mark and float(e.open)<.01,"closed position restored "+id)
 for e:Dictionary in gates.entries:
  if not ZONES.has(e.zone):ck(gates.get_node_or_null("PastureCrest_"+e.zone)==null,"no marker on "+str(e.zone))
 ck(farm.gates==initial or ZONES.all(func(z):return not farm.gates.get(z,false)),"all gates returned to entry state")
 var chicken:=gates.get_node("PastureCrest_poultry") as MeshInstance3D
 var original:=chicken.global_position
 var layout=game.world.buildings
 # The ordinary mover rejects a hoofprint whenever the player stands in its
 # target. Step away from the editorial close-up, then use the same placement
 # validator as a real farm. Do not presume an arbitrary offset is free.
 var away:=Vector2(-.50,11.6)
 walk.position=Vector3(away.x,walk.floor_height(away),away.y)
 var target:=Vector2.INF
 var center:Vector2=layout.footprint("poultry").get_center()
 for site:Vector2 in [Vector2(39,8),Vector2(29,20),Vector2(4,19),Vector2(1,-18)]:
  var t:Vector2=(site-center).snapped(Vector2(.5,.5))
  if layout.check("poultry",t,game.residents).has("shift"):target=t;break
 if not target.is_finite():
  for x in range(36,-28,-2):
   for z in range(21,-25,-2):
    var t:Vector2=(Vector2(x,z)-center).snapped(Vector2(.5,.5))
    if t.length()>4. and layout.check("poultry",t,game.residents).has("shift"):target=t;break
   if target.is_finite():break
 var shifted:Dictionary=layout.commit("poultry",target,game) if target.is_finite() else {}
 print("CREST move ",shifted)
 ck(shifted.has("shift") and chicken.global_position.is_equal_approx(original+layout.displacement("poultry")),"true pen relocation carries stationary crest")
 var restored:Dictionary=layout.commit("poultry",Vector2.ZERO,game)
 ck(restored.has("shift") and chicken.global_position.is_equal_approx(original),"true restoration returns crest without a copy")
 print("CREST_RESULT ok=",ok," failures=",bad)
 quit(0 if bad==0 else 1)
