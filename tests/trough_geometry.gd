extends SceneTree

# --headless --script res://tests/trough_geometry.gd -- --test --save-dir=<isolated>
# With a display, append --shelf after -- to capture the same GLBs before/after.
const Layout:=preload("res://scripts/ranch_layout.gd")
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(40.).timeout.connect(func():quit(3))
 call_deferred("_run")

func check(ok: bool,message: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(message)

func _run() -> void:
 var farm:=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")):
  push_error("Use --test --save-dir=<isolated>");quit(2);return
 var world=load("res://scripts/world_builder.gd").new()
 root.add_child(world)
 var render: bool="--shelf" in OS.get_cmdline_user_args()
 if render:_studio(world)
 world.facilities=Layout.facilities()
 var first: Dictionary={}
 for item in world.facilities:
  var key: String=item.model
  var node: Node3D=world.model(key,Vector3.ZERO,item.model_scale,item.yaw)
  item.node=node
  node.visible=not first.has(key)
  if node.visible:first[key]=node
 if render:
  var order:=["trough_feed","trough_water","feeder_poultry","drinker_poultry","pond_feeder","bowl_feed","trough_pig_feed","bowl_water"]
  var positions: Array[Vector2]=[Vector2(-1.06,-1.34),Vector2(1.06,-1.34),Vector2(-1.06,.12),Vector2(0,.12),Vector2(1.06,.12),Vector2(-1.24,1.35),Vector2(0,1.35),Vector2(1.24,1.35)]
  for i in order.size():
   var node: Node3D=first[order[i]]
   node.position=Vector3(positions[i].x,0,positions[i].y)
   node.rotation.y=(PI*.5 if order[i]=="trough_pig_feed" else 0.)-.19
  await _capture(farm.save_dir,"before")
 var levels=load("res://scripts/trough_levels.gd").new()
 levels.setup(world)
 check(first.size()==8,"All eight GLB types are exercised")
 var triangles:=0
 for item in world.facilities:
  var mesh:=item.node.get_node_or_null("VesselTrim") as MeshInstance3D
  check(mesh!=null,"Missing trim: "+item.model)
  if not mesh:continue
  check(mesh.mesh==first[item.model].get_node("VesselTrim").mesh,"Identical vessels must share a single mesh")
  var count:=mesh.mesh.get_faces().size()/3
  triangles+=count
  check(count>0 and count<=380 and mesh.mesh.get_surface_count()==1,"Single-surface budget: "+item.model)
  check(mesh.visibility_range_end<=18. and mesh.visibility_range_end>0. and mesh.cast_shadow==0,"Do not submit distant fittings or shadow passes")
  var placed:=Transform3D(Basis(Vector3.UP,item.yaw).scaled(Vector3.ONE*float(item.model_scale)),Vector3.ZERO)
  var bounds: AABB=placed*mesh.transform*mesh.mesh.get_aabb()
  var half: Vector2=item.half
  check(maxf(absf(bounds.position.x),absf(bounds.end.x))<=half.x+.001 and maxf(absf(bounds.position.z),absf(bounds.end.z))<=half.y+.001,"Footprint: "+item.model)
  var parts:=0
  var min_y:=INF
  for row in levels.contents:
   if not item.node.is_ancestor_of(row.node):continue
   parts+=1
   var fill_box: AABB=row.base*row.node.mesh.get_aabb()
   min_y=minf(min_y,fill_box.position.y)
  for row in levels.contents:
   if item.node.is_ancestor_of(row.node):
    check(is_equal_approx(row.floor,min_y),"All ingredients rest on the same fill plane")
  var expected: int={"trough_feed":2,"trough_pig_feed":3}.get(item.model,1)
  check(parts==expected,"Visible fill groups: "+item.model+" got "+str(parts))
 for value in [100.,50.,25.,0.,100.]:
  for item in world.facilities:
   farm.pen_supplies[item.zone+"/"+item.role]=value
  var supplies: Dictionary=farm.pen_supplies.duplicate()
  levels.tick()
  check(farm.pen_supplies==supplies,"Geometry cannot mutate supplies")
  for row in levels.contents:
   var node: MeshInstance3D=row.node
   check(node.visible==(value>0.),"Empty servings must disappear")
   if value==0.:continue
   var full: AABB=row.base*node.mesh.get_aabb()
   var now:=node.transform*node.mesh.get_aabb()
   var floor_y: float=row.floor
   if row.role=="water":floor_y=full.end.y-.12 if full.size.x>1. else full.position.y
   check(absf(now.end.y-lerpf(floor_y,full.end.y,value*.01))<.0001,"Incorrect fill height: "+row.zone+"/"+row.role)
   if value==100.:check(node.transform.is_equal_approx(row.base),"Refill drift")
   if node.get_parent().get_meta("source_asset")=="trough_feed":
    check(now.position.x>=-.985 and now.end.x<=.985 and now.position.z>=-.34 and now.end.z<=.34,"No hay outside the boards")
   if row.role=="water" and full.size.x<1.:check(absf(now.position.y-full.position.y)<.0001,"Ceramic water must stay above its inner base")
  if render and value==50.:await _capture(farm.save_dir,"half")
 if render:await _capture(farm.save_dir,"after")
 print("vessels=",world.facilities.size()," types=",first.size()," trim triangles=",triangles," checks=",checks," failures=",failures)
 world.queue_free()
 await process_frame
 quit(1 if failures else 0)

func _studio(world: Node3D) -> void:
 world.container_water_material=ShaderMaterial.new()
 world.container_water_material.shader=load("res://shaders/water.gdshader")
 for key in ["water_flow","pond_distance","stream_field","inlet_field"]:
  world.container_water_material.set_shader_parameter(key,load("res://assets/terrain/"+key+".png"))
 world.container_water_material.set_shader_parameter("container_mode",1.)
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("ece0bd")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("ebf0ff")
 env.ambient_light_energy=.49
 var studio:=WorldEnvironment.new()
 studio.environment=env
 world.add_child(studio)
 var ground:=MeshInstance3D.new()
 var plane:=PlaneMesh.new();plane.size=Vector2(22.,22.)
 var paint:=StandardMaterial3D.new();paint.albedo_color=Color("849776")
 ground.mesh=plane;ground.material_override=paint
 world.add_child(ground)
 var light:=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-55,-42,0)
 light.shadow_enabled=true
 light.light_energy=1.12
 world.add_child(light)
 var camera:=Camera3D.new()
 camera.far=14.
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=3.11
 world.add_child(camera)
 camera.position=Vector3(0,4.35,5.5)
 camera.look_at(Vector3(0,.21,0))

func _capture(folder: String,label: String) -> void:
 for i in 4:await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image.save_png(folder.path_join(label+".png"))==OK,"Capture "+label)
