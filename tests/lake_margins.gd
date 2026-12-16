extends SceneTree

# --script res://tests/lake_margins.gd -- --test --save-dir=<empty> [--shore-stills]
const Wilds:=preload("res://scripts/wilds_terrain.gd")
var checks:=0
var failed:=0
var farm: Node
var world: Node3D
var margin: MeshInstance3D

func _initialize() -> void:
 create_timer(75.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failed+=1
  push_error(label)

func grade() -> void:
 var ground: Mesh=world.ground_root.get_node("WildsGround").mesh
 var points: PackedVector3Array=ground.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var faces:=ground.get_faces()
 var survey:=preload("res://scripts/lake_margins.gd").new(Wilds._lake_bank,Wilds.LAKE_Y,Wilds.CENTRE,Wilds.rim(),points)
 var worst:=0.
 var hits:=0
 for bed in survey.BEDS:
  var foot:=survey._foot(Wilds._lake_bank(bed.x,.32))
  for i in range(0,faces.size(),3):
   var hit: Variant=Geometry3D.ray_intersects_triangle(foot+Vector3.UP*3.,Vector3.DOWN,faces[i],faces[i+1],faces[i+2])
   if hit!=null:
    hits+=1
    worst=maxf(worst,foot.distance_to(hit))
    break
 print("MARGINS bank anchors=",hits," max_error_m=",worst)
 check(hits==survey.BEDS.size() and worst<.001,"actual hillside at every pocket to within 1 mm")

func audit() -> void:
 var mesh:=margin.mesh
 var v:=mesh.get_faces()
 check(mesh.get_surface_count()==1 and v.size()>0 and v.size()<=3*9000,"one compact bank surface")
 check(margin.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and margin.get_child_count()==0,"no secondary draws or colliders")
 var shore:=INF
 var route:=INF
 var outlet:=INF
 var tiny:=0
 var path:=Wilds.harbor_route()
 path.append(Wilds.shore_point()-Vector2.from_angle(Wilds.LANDING_ANGLE)*6.6)
 for i in v.size():
  var p:=Vector2(v[i].x,v[i].z)
  shore=minf(shore,Wilds.signed_shore(p))
  route=minf(route,Wilds.harbor_route_distance(p,path))
  outlet=minf(outlet,p.distance_to(Wilds.OUTLET))
  if i%3==0 and (v[i+1]-v[i]).cross(v[i+2]-v[i]).length_squared()<1e-16:tiny+=1
 print("MARGINS tris=",v.size()/3," tiny=",tiny," min_shore=",shore," berth=",route," outlet=",outlet)
 check(tiny==0,"no collapsed faces")
 check(shore>-.13,"leaves and stones clear fish and rowing water")
 check(route>3.4 and outlet>4.5,"clear landing and stream mouth")
 world.set_wilds_visible(false)
 check(not margin.is_visible_in_tree(),"hide with desktop lake")
 world.set_wilds_visible(true)
 check(margin.is_visible_in_tree(),"restore with lake")

func frame(label: String,eye: Vector3,target: Vector3) -> void:
 world.camera.look_at_from_position(eye,target,Vector3.UP)
 var calls: Array[int]=[]
 for enabled in [false,true]:
  margin.visible=enabled
  for i in 4:await process_frame
  await RenderingServer.frame_post_draw
  calls.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
  var name:=label+(".png" if enabled else "_before.png")
  check(root.get_texture().get_image().save_png(farm.save_dir.path_join(name))==OK,"saved "+name)
 print("MARGINS ",label," visible draws ",calls)

func run() -> void:
 farm=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 if not farm.test_mode or not Array(args).any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  quit(2)
  return
 print("MARGINS_PID ",OS.get_process_id())
 world=load("res://scripts/world_builder.gd").new()
 root.add_child(world)
 world.build(false)
 margin=world.get_node("WildsLake/LakeMargins")
 audit()
 grade()
 if DisplayServer.get_name()!="headless" and "--shore-stills" in args:
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1280,800)
  world._update_lighting(10.,world.Art.daylight(10.),false,1.)
  world.camera=Camera3D.new()
  world.add_child(world.camera)
  world.camera.current=true
  world.camera.fov=63.
  world.camera.near=.035
  await frame("bank",Vector3(-18.1,3.52,-50.),Vector3(-16.4,3.13,-52.3))
  await frame("jetty",Vector3(-.65,3.52,-30.),Vector3(-3.8,3.03,-26.4))
  await frame("branch",Vector3(-10.,3.52,-48.5),Vector3(-8.2,3.03,-50.9))
  await frame("lake",Vector3(-15.8,5.94,-44.),Vector3(-16.,3.5,-52.6))
 world.free()
 print("MARGINS checks=",checks," failures=",failed)
 quit(0 if failed==0 else 1)
