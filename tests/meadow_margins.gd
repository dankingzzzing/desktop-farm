extends SceneTree

# --headless --script res://tests/meadow_margins.gd -- --test --save-dir=<empty>
# Native mode also captures paired frames with only the two batches toggled.
const Layout=preload("res://scripts/ranch_layout.gd")
const Wilds=preload("res://scripts/wilds_terrain.gd")
class Host extends Node3D:
 var world: Node3D
 var residents: Node3D

var host:=Host.new()
var failed:=0
var checks:=0
var farm: Node
var patches: Array[MeshInstance3D]=[]

func _initialize() -> void:
 print("MARGINS_PID ",OS.get_process_id())
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failed+=1
  push_error(label)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=") and x.length()>11) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Requires --test and empty --save-dir")
  quit(2)
  return
 root.add_child(host)
 host.world=load("res://scripts/world_builder.gd").new()
 var world:=host.world
 host.add_child(world)
 await world.build(false)
 var layer: Node3D=world.details.background_layer
 var material: ShaderMaterial=world.details.margin_material
 check(world._foliage_materials.has(material),"Uses the valley wind clock")
 for id in ["NorthLaneMeadow","EastFieldMeadow"]:
  var patch:=layer.get_node(id) as MeshInstance3D
  patches.append(patch)
  check(patch.mesh.get_surface_count()==1 and patch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and patch.get_child_count()==0 and patch.material_override==material,"One shadowless render-only surface: "+id)
  check(patch.visibility_range_end>25. and patch.visibility_range_end<45.,"Distance bound: "+id)
  verify_anchors(patch,id=="EastFieldMeadow")
 var decorating=load("res://scripts/ranch_decorating.gd").new()
 host.add_child(decorating)
 decorating.game=host
 decorating._update_mask()
 check(material.get_shader_parameter("yard_mask")==world.grass_material.get_shader_parameter("yard_mask") and material.get_shader_parameter("yard_mask")!=null,"Paving and decoration mask shared with grass")
 decorating.free()
 # Godot's dummy headless renderer does not retain instance transforms.
 if DisplayServer.get_name()!="headless":
  var route:=Wilds.harbor_route()
  var clear:=true
  var shoulders:=0
  for chunk in world.grass_chunks:
   if not chunk is MultiMeshInstance3D:continue
   var multi: MultiMesh=chunk.multimesh
   for i in multi.instance_count:
    var v:=multi.get_instance_transform(i).origin
    if v.z> -9. or v.z< -19. or absf(v.x+3.)>4.:continue
    var dist:=Wilds.harbor_route_distance(Vector2(v.x,v.z),route)
    clear=clear and dist>.5
    if dist>.78 and dist<1.12:shoulders+=1
  print("MARGINS shoulder grass=",shoulders)
  check(clear and shoulders>30,"Clear walking line, grassy shoulders")
 world.buildings._offsets["warehouse"]=Vector3(4.,0.,2.)
 world.buildings._update_ground_materials()
 check(material.get_shader_parameter("relocated_ground_count")==1 and material.get_shader_parameter("relocated_ground")==world.grass_material.get_shader_parameter("relocated_ground"),"F9 footprint matches grass")
 world.buildings._offsets.erase("warehouse")
 world.buildings._update_ground_materials()
 check(material.get_shader_parameter("relocated_ground_count")==0,"F9 footprint cleared")
 for visible in [false,true]:
  world.background_land.visible=visible
  world.details.tick(.75,0.,0.)
  check(patches.all(func(p):return p.is_visible_in_tree()==visible),"F8 visibility follows terrain")
 if DisplayServer.get_name()!="headless":
  root.size=Vector2i(1440,900)
  world._update_lighting(9.5,.88,false,1.)
  world.camera.fov=63.
  await view("north",Vector2(-2.33,-11.67),Vector2(-3.45,-15.91))
  await view("east",Vector2(21.74,-4.55),Vector2(26.35,-4.55))
  await view("south",Vector2(18.15,10.26),Vector2(22.75,9.21))
 print("MARGINS checks=",checks," failures=",failed)
 host.free()
 quit(0 if failed==0 else 1)

func verify_anchors(patch: MeshInstance3D,east: bool) -> void:
 var arrays:=patch.mesh.surface_get_arrays(0)
 var anchors: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
 var verts: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var roots: Dictionary={}
 var finite:=true
 for i in range(0,indices.size(),3):
  var a:=verts[indices[i]]
  var area:=(verts[indices[i+1]]-a).cross(verts[indices[i+2]]-a).length_squared()
  finite=finite and area>1e-16
 var outside:=true
 var route:=Wilds.harbor_route()
 for i in verts.size():
  finite=finite and verts[i].is_finite()
  var p:=anchors[i]
  if roots.has(p):continue
  roots[p]=true
  if east:
   outside=outside and not Layout.FIELD_LAND.has_point(p) and not Layout.FARM_RECT.has_point(p)
   for id in Layout.OUTPOSTS:
    outside=outside and not Layout.OUTPOSTS[id].rect.has_point(p) and Layout.outpost_service(id).distance_to(p)>.75
   for path in Layout.OUTPOST_PATHS:
    for j in path.size()-1:
     outside=outside and p.distance_to(Geometry2D.get_closest_point_to_segment(p,path[j],path[j+1]))>.65
  else:
   outside=outside and Wilds.harbor_route_distance(p,route)>1.05 and not Wilds.in_lake_margin(p,1.45)
 print("MARGINS ",patch.name," tufts=",roots.size()," triangles=",indices.size()/3)
 check(roots.size()>65 and indices.size()/3<11000,"Bounded, inhabited bank")
 check(finite and outside,"Field plots, lanes, pasture entrances and shore remain clear")

func view(label: String,start: Vector2,finish: Vector2) -> void:
 var world:=host.world
 world.camera.look_at_from_position(world.walk_position(start)+Vector3.UP*1.12,world.ground_position(finish)+Vector3.UP*.37)
 var base:=0
 for visible in [false,true]:
  for p in patches:p.visible=visible
  for i in 7:await RenderingServer.frame_post_draw
  var calls:=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
  var tris:=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
  var image:=root.get_texture().get_image()
  var key:=label+("_on" if visible else "_off")
  print("MARGINS ",key," calls=",calls," prim=",tris)
  check(image.save_png(farm.save_dir.path_join(key+".png"))==OK,"Saved "+key)
  if not visible:base=calls
  else:check(calls-base<=2,"At most two additional batches: "+label)
