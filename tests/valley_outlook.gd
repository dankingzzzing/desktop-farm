extends SceneTree

# --script res://tests/valley_outlook.gd -- --test --save-dir=<empty> [--outlook-stills]
const Outlook:=preload("res://scripts/valley_outlook.gd")
const Wilds:=preload("res://scripts/wilds_terrain.gd")
const Layout:=preload("res://scripts/ranch_layout.gd")

var checks:=0
var failures:=0
var farm: Node
var world: Node3D
var flowers: MeshInstance3D
var layers: Array[Node3D]=[]

func _initialize() -> void:
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func audit() -> void:
 var trees:=Outlook.BIRCHES+Outlook.OAKS
 var nearest:=INF
 for b: Vector4 in trees:
  var p:=Vector2(b.x,b.y)
  var box:=Rect2(p-Vector2.ONE*.32*b.w,Vector2.ONE*.64*b.w)
  check(Wilds.contains(box.position) and Wilds.contains(box.end),"tree on land "+str(p))
  check(not Layout.FIELD_LAND.grow(1.).intersects(box) and not Layout.outpost_reserved(p),"outside expansion "+str(p))
  var records: Array=world.field_obstacles.get(Vector2i((p/2.).floor()),[])
  check(records.any(func(item):return item.tree and item.rect.get_center().distance_to(p)<.001),"physical trunk "+str(p))
  for entry: Vector4 in trees:
   var other:=Vector2(entry.x,entry.y)
   if other!=p:nearest=minf(nearest,p.distance_to(other)-.19*(entry.w+b.w))
 check(nearest>1.25,"walk between the trunks")
 var mesh:=flowers.mesh
 var faces:=mesh.get_faces()
 var data:=mesh.surface_get_arrays(0)
 var roots: PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
 var anchors: Dictionary={}
 for p in roots:anchors[p]=true
 var road:=INF
 var limit:=INF
 var outside:=0
 var tiny:=0
 for i in faces.size():
  var v:=Vector2(faces[i].x,faces[i].z)
  road=minf(road,absf(v.y-1.97))
  limit=minf(limit,v.x-Layout.FIELD_LAND.end.x)
  if not Wilds.contains(v) or Layout.outpost_reserved(v):outside+=1
  if i%3==0 and (faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).length_squared()<1e-16:tiny+=1
 print("OUTLOOK flower_tris=",faces.size()/3," roots=",anchors.size()," tiny=",tiny," off=",outside," clearance_m=",limit," lane_m=",road," trunks_m=",nearest)
 check(tiny==0 and outside==0,"solid triangles stay on the slope")
 check(limit>1. and road>1.,"outside the fields and eastward view corridor")
 check(mesh.get_surface_count()==1 and anchors.size()>50 and faces.size()<21000,"one low-cost surface")
 check(world._foliage_materials.has(flowers.material_override),"shared valley breeze")
 check(flowers.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and flowers.get_child_count()==0,"no extra flower draws")
 layers.append(flowers)
 if DisplayServer.get_name()!="headless":
  var parts:=0
  for node in world.expansion_nodes:
   if not is_instance_valid(node) or not node is MultiMeshInstance3D or not node.get_meta("camera_tree",false):continue
   var mm: MultiMesh=node.multimesh
   var local_count:=0
   for k in mm.instance_count:
    var o:=mm.get_instance_transform(k).origin
    if o.x>=36. and o.z> -12. and o.z<12.:local_count+=1
   if local_count==0:continue
   check(local_count==mm.instance_count,"isolated spatial batch")
   parts+=local_count
   layers.append(node)
  print("OUTLOOK layers=",layers.size()," tree_parts=",parts)
  check(parts==trees.size()*3 and layers.size()<=7,"three tree parts share one draw per stand")
 for enabled in [false,true]:
  world.set_wilds_visible(enabled)
  check(layers.all(func(node):return node.is_visible_in_tree()==enabled),"desktop visibility "+str(enabled))

func photo(label: String,eye: Vector3,target: Vector3) -> void:
 world.camera.look_at_from_position(eye,target,Vector3.UP)
 var calls: Array[int]=[]
 for enabled in [false,true]:
  for layer in layers:layer.visible=enabled
  for i in 8:await process_frame
  await RenderingServer.frame_post_draw
  calls.append(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
  var file:=label+(".png" if enabled else "_before.png")
  check(root.get_texture().get_image().save_png(farm.save_dir.path_join(file))==OK,"saved "+file)
 print("OUTLOOK ",label," visible_draws=",calls)

func run() -> void:
 farm=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 if not farm.test_mode or not Array(args).any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  quit(2)
  return
 print("OUTLOOK_PID ",OS.get_process_id())
 world=load("res://scripts/world_builder.gd").new()
 root.add_child(world)
 await world.build(false)
 flowers=world.ground_root.get_node("WindbreakDaisies")
 audit()
 if DisplayServer.get_name()!="headless" and "--outlook-stills" in args:
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1440,900)
  world._update_lighting(10.,world.Art.daylight(10.),false,1.)
  world.camera=Camera3D.new()
  world.add_child(world.camera)
  world.camera.current=true
  world.camera.fov=63.
  world.camera.near=.035
  await photo("east_walk",world.ground_position(Vector2(16.1,1.97))+Vector3.UP*1.12,Vector3(34.,.35,1.97))
  await photo("east_hills",Vector3(11.,12.,16.),Vector3(26.,.5,-2.))
  await photo("east_daisy",world.ground_position(Vector2(34.65,-1.88))+Vector3.UP*1.12,Vector3(36.46,.63,-4.10))
 world.free()
 print("OUTLOOK checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)
