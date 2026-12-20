extends "res://tests/stream_detail.gd"
## Production first-person dry bank and a fixed review lens; test save only.
const WildsK=preload("res://scripts/wilds_terrain.gd")
const AT_NORTH:=4.43
const T:=26.5
const SIZE:=Vector2i(1360,900)
var dir:=""
var photos:=false
var before:=false
var lens:Camera3D
var measurements:={}
var old_bank_path:=""
var visual_rows:=[113,114,115,116,117]
var ambient_rows:=[109,120,126,181]

func _initialize()->void:
 print("K16_POCKET_PID ",OS.get_process_id())
 create_timer(150.).timeout.connect(func():quit(90))
 call_deferred("_run")

func _stand_bank(at:Vector2)->bool:
 if not field._clear(at,at+Vector2(.07,.03)):return false
 field.position=Vector3(at.x,field.floor_height(at),at.y)
 field.velocity=Vector2.ZERO
 field.avatar.reset_feet()
 field.step(Vector2.ZERO,.02)
 return Vector2(field.position.x,field.position.z).distance_to(at)<.11 and not field.shore.wet() and field.first_person.active

func _eye(target:Vector3)->void:
 var ray:Vector3=world.camera.global_position.direction_to(target)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 field.first_person.sync_camera()
 world.camera.make_current()

func _survey(eye:Vector3,target:Vector3,fov:float)->void:
 lens.fov=fov;lens.look_at_from_position(eye,target,Vector3.UP);lens.make_current()

func _shot(name:String)->void:
 if not photos:return
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image()
 check(im!=null and not im.is_empty() and im.get_size()==SIZE and im.save_jpg(dir.path_join("k16-"+name+".jpg"),.94)==OK,"native fixed view "+name)
 var view:=root.get_camera_3d()
 print("K16_POCKET_VIEW ",name," eye=",view.global_position," basis=",view.global_basis," fov=",view.fov)

func _frame_measure(id:String,cam:Camera3D)->void:
 var list:Array=[]
 var rows:Array=Stream.data().samples
 for row:int in visual_rows+ambient_rows:
  var a:Dictionary=rows[row];var b:Dictionary=rows[row+1]
  var mid:=Vector2(a.x,a.z)
  var tangent:=mid.direction_to(Vector2(b.x,b.z))
  var n:=Vector2(tangent.y,-tangent.x)
  for offset:float in [-.64,-.39,0.,.28,.55,.62,.67,.72,.75,.79,.82,.89,.96,1.12]:
   var at:=mid+n*offset;var surface:=Stream.sample(at)
   var silhouette:=Vector3(at.x,surface.y,at.y)
   var px:=cam.unproject_position(silhouette) if cam.is_position_in_frustum(silhouette) else Vector2.INF
   list.append([row,offset,at.x,at.y,surface.x,surface.y,world.height_at(at.x,at.y,surface),str(px),str(root.get_visible_rect().size)])
 measurements[id]=list

func _water_invariants()->void:
 _channel()
 check(is_equal_approx(WildsK.LAKE_Y,2.72),"exact lake water height")
 var original:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/water_surface.json"))
 check(original.vertices.size()==2426 and original.indices.size()==11694,"same baked continuous creek/pond surface lattice")
 var boat:Vector3=world.lake_harbor.board_point()
 var shore=field.shore
 for at:Vector2 in [Vector2(-5.406,-26.067),Vector2(-10.075,-24.419),Vector2(-14.607,-1.413)]:
  check(field._clear(at,at+Vector2(.07,.03)),"stable walking access "+str(at))
 check(not shore.state_at(Vector2(-10.5705,-27.9144)).is_empty() and shore.state_at(Vector2(boat.x,boat.z)).is_empty(),"float remains physically reserved and dock not open water")
 var margin:MeshInstance3D=world.get_node("WildsLake/LakeMargins")
 var faces:=margin.mesh.get_faces()
 check(margin.get_child_count()==0 and margin.mesh.get_surface_count()==1 and margin.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and faces.size()<=27000,"one terrain-fit no-collision lake bank batch")
 var route:=WildsK.harbor_route()
 route.append(WildsK.shore_point()-Vector2.from_angle(WildsK.LANDING_ANGLE)*6.6)
 var minimum_route:=INF
 var minimum_outlet:=INF
 for p:Vector3 in faces:
  var at:=Vector2(p.x,p.z)
  minimum_route=minf(minimum_route,WildsK.harbor_route_distance(at,route))
  minimum_outlet=minf(minimum_outlet,at.distance_to(WildsK.OUTLET))
 check(minimum_route>3.4 and minimum_outlet>4.5,"lake art stays clear of harbor and outlet")
 print("K16_POCKET_BATCH total_tris=",faces.size()/3," dock_gap=",minimum_route," outlet_gap=",minimum_outlet)
 var bank_hash:=hash(faces)
 print("K16_POCKET_HASH modeled_bank=",bank_hash," within_candidate=",_bank_patch_count(faces)," baked_water=",hash(original))
 if not before:check(_bank_patch_count(faces)>28,"approved pocket has real geometric detail")

func _bank_patch_count(faces:PackedVector3Array)->int:
 var n:=0
 for i in range(0,faces.size(),3):
  var p:Vector3=(faces[i]+faces[i+1]+faces[i+2])/3.
  var v:=Vector2(p.x,p.z)-WildsK.LAKE_CENTRE
  if absf(angle_difference(v.angle(),AT_NORTH))<.046 and WildsK.signed_shore(Vector2(p.x,p.z))<.70:n+=1
 return n

func _outside_north(faces:PackedVector3Array)->PackedVector3Array:
 var out:=PackedVector3Array()
 for i in range(0,faces.size(),3):
  var p:Vector3=(faces[i]+faces[i+1]+faces[i+2])/3.
  var v:=Vector2(p.x,p.z)-WildsK.LAKE_CENTRE
  if absf(angle_difference(v.angle(),AT_NORTH))>.22:
   out.append(faces[i]);out.append(faces[i+1]);out.append(faces[i+2])
 return out

func _reed_profile(faces:PackedVector3Array)->Vector3i:
 var counts:=Vector3i.ZERO
 for i in range(0,faces.size(),3):
  var p:Vector3=(faces[i]+faces[i+1]+faces[i+2])/3.
  var v:=Vector2(p.x,p.z)-WildsK.LAKE_CENTRE
  var at:=angle_difference(v.angle(),AT_NORTH)
  if absf(at)>.205 or p.y<WildsK.LAKE_Y+.55:continue
  if absf(at)<.040:counts.y+=1
  elif at<-.063:counts.x+=1
  elif at>.063:counts.z+=1
 return counts

func _historic_cove()->void:
 if old_bank_path.is_empty():return
 if not old_bank_path.is_absolute_path():
  check(false,"explicit absolute historical shore script");return
 var old:=GDScript.new()
 old.source_code=FileAccess.get_file_as_string(old_bank_path)
 if old.source_code.length()<1200 or old.reload()!=OK:
  check(false,"compile the pinned baseline cove script");return
 var land:Mesh=world.ground_root.get_node("WildsGround").mesh
 var vertices:PackedVector3Array=land.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var current:=load("res://scripts/lake_margins.gd") as Script
 var b:RefCounted=old.new(WildsK._lake_bank,WildsK.LAKE_Y,WildsK.CENTRE,WildsK.rim(),vertices)
 var a:RefCounted=current.new(WildsK._lake_bank,WildsK.LAKE_Y,WildsK.CENTRE,WildsK.rim(),vertices)
 var b_mesh:ArrayMesh=b._tool.commit()
 var a_mesh:ArrayMesh=a._tool.commit()
 var old_faces:=b_mesh.get_faces()
 var new_faces:=a_mesh.get_faces()
 check(_outside_north(old_faces)==_outside_north(new_faces),"all other lake-margin geometry byte-identical")
 var old_profile:=_reed_profile(old_faces)
 var new_profile:=_reed_profile(new_faces)
 check(new_profile.x>20 and new_profile.z>16 and new_profile.y<old_profile.y*.15,"clear centre framed by two genuine reed wings")
 print("K16_POCKET_PROFILE old=",old_profile," final=",new_profile)

func _creek_proof()->void:
 var rows:Array=Stream.data().samples
 var a:Dictionary=rows[114]; var land:=Stream.bank_point(117,.46)
 check(_stand_bank(land),"player stands on actual dry east bank at the measured reach")
 var focus:=Vector2(a.x,a.z)
 var target:=Vector3(focus.x+.42,a.y+.025,focus.y-.23)
 _eye(target)
 _frame_measure("creek-eye",world.camera)
 await _shot("01-creek-eye")
 _survey(target+Vector3(1.0,4.15,1.65),target+Vector3(.10,-.01,0),52.)
 _frame_measure("creek-top",lens)
 await _shot("02-creek-top")

func _lake_proof()->void:
 var p:=WildsK._lake_bank(AT_NORTH,.20)
 var target:=Vector3(p.x,WildsK.LAKE_Y+.11,p.y)
 var bank:=WildsK._lake_bank(AT_NORTH-.085,1.33)
 if not field._clear(bank,bank+Vector2(.07,.03)):bank=WildsK._lake_bank(AT_NORTH,1.56)
 check(_stand_bank(bank),"north gravel stop seen from a real valid walking camera")
 _eye(target)
 await _shot("03-lake-eye")
 _survey(target+Vector3(1.52,4.75,2.32),target+Vector3(.04,-.10,-.08),49.)
 await _shot("04-lake-top")
 var boat:Vector3=world.lake_harbor.board_point()
 if _stand_bank(Vector2(boat.x,boat.z)):
  _eye(Vector3(-10.2,WildsK.LAKE_Y+.20,-29.7))
  await _shot("05-dock-control")
 else:check(false,"player stands at existing dock")

func _run()->void:
 farm=root.get_node("Farm");dir=farm.save_dir
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not dir.is_absolute_path() or dir==OS.get_user_data_dir() or not args.has("--save-dir="+dir) or not DirAccess.get_files_at(dir).is_empty() or not DirAccess.get_directories_at(dir).is_empty():quit(2);return
 photos=args.has("--k16-shots");before=args.has("--k16-baseline")
 for arg:String in args:
  if arg.begins_with("--k16-old-bank="):old_bank_path=arg.trim_prefix("--k16-old-bank=")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 farm.minute=650.;farm.weather="sun";farm.weather_mode="sun"
 root.mode=Window.MODE_WINDOWED
 root.size=SIZE if photos else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;world=game.world
 if not field.active:game.toggle_field_mode()
 _key(KEY_C);game.hud.root.hide()
 world._clock=T;world.tick(0.)
 check(field.first_person.active,"actual C-key walking mode")
 lens=Camera3D.new();lens.cull_mask=world.camera.cull_mask;lens.near=world.camera.near;game.add_child(lens)
 _water_invariants()
 _historic_cove()
 await _creek_proof()
 await _lake_proof()
 var log:=FileAccess.open(dir.path_join("k16-surface-monitor.json"),FileAccess.WRITE)
 check(log!=null,"physical sample proof")
 if log!=null:log.store_string(JSON.stringify(measurements))
 print("K16_POCKET_RESULT ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame
 quit(int(failures>0))
