extends RefCounted
const Layout=preload("res://scripts/ranch_layout.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
var world: Node3D
func setup(land: Node3D,blockers: Array[Vector3]):
 world=land;_cattle_wall();_cattle_plinth();_house_chimney();_pet_cushions();_mill_forecourt(blockers)
 preload("res://scripts/shelter_joinery.gd").apply(world)

func _cattle_plinth():
 var barn: Node3D=world.shelter_nodes["cattle"]
 # The imported stone courses overlap a full wall at the same front plane.
 # Replace that entire material group, not another overlay over its faces.
 for mesh in barn.find_children("*","MeshInstance3D",true,false):
  if "Warm_lime_plaster" in String(mesh.name):barn.remove_child(mesh);mesh.queue_free()
 var c=Craft.new()
 c.box(Vector3(0,.182,-.011),Vector3(5.26,.35,.125),"CattleRecessedMortar",Color("98917c"))
 for row in 2:
  var left=-2.64;var segment=.44
  while left<2.638:
   var width=minf(segment,2.64-left)
   if width>.025:c.box(Vector3(left+width*.5,.092+row*.181,-.01),Vector3(width-.016,.165,.184),"CattleLimestone" if row%2 else "CattleLimestoneLight",Color("b9b29b") if row%2 else Color("c6bda5"))
   left+=segment
 c.mount(barn);barn.set_meta("plinth_replaced",true)

func _house_chimney():
 var house: Node3D=world.get_node("Farmhouse");var cutoff=4.70;var removed=0;var opening=AABB();var found=false
 for mesh in house.find_children("*","MeshInstance3D",true,false):
  if "Warm limestone" not in String(mesh.name):continue
  var replacement=ArrayMesh.new()
  for surface in mesh.mesh.get_surface_count():
   var arrays=mesh.mesh.surface_get_arrays(surface);var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX];var keep=PackedInt32Array()
   for i in range(0,indices.size(),3):
    var cap=true
    for j in 3:
     var p=vertices[indices[i+j]]
     if p.y<cutoff:cap=false
    if cap:
     removed+=1
     for j in 3:
      var p=vertices[indices[i+j]]
      if not found:opening=AABB(p,Vector3.ZERO);found=true
      else:opening=opening.expand(p)
    else:keep.append_array([indices[i],indices[i+1],indices[i+2]])
   arrays[Mesh.ARRAY_INDEX]=keep;replacement.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);replacement.surface_set_material(surface,mesh.mesh.surface_get_material(surface))
  mesh.mesh=replacement
 if found:
  var centre=opening.get_center();var c=Craft.new();var w=maxf(.20,opening.size.x);var d=maxf(.20,opening.size.z)
  for side in [-1.,1.]:
   c.box(centre+Vector3(side*(w*.5-.025),-.10,0),Vector3(.05,.20,d),"OpenCottageChimney",Color("a09b85"))
   c.box(centre+Vector3(0,-.10,side*(d*.5-.025)),Vector3(w-.10,.20,.05),"OpenCottageChimney",Color("a09b85"))
  c.box(centre+Vector3(0,-.19,0),Vector3(w-.10,.02,d-.10),"ChimneySootDepth",Color("384139"));c.mount(house)
 house.set_meta("chimney_cap_removed",removed)

func _cattle_wall():
 var barn: Node3D=world.shelter_nodes["cattle"];var removed=0
 for node in barn.find_children("*","MeshInstance3D",true,false):
  if "Honey_oak" not in String(node.name):continue
  var rebuilt=ArrayMesh.new()
  for surface in node.mesh.get_surface_count():
   var arrays=node.mesh.surface_get_arrays(surface);var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX];var kept=PackedInt32Array()
   for i in range(0,indices.size(),3):
    var is_old_board=true
    for j in 3:
     var p: Vector3=vertices[indices[i+j]]
     if p.y<.324 or p.y>1.856 or p.z<-.066 or p.z>.046:is_old_board=false
    if is_old_board:removed+=1
    else:kept.append_array([indices[i],indices[i+1],indices[i+2]])
   arrays[Mesh.ARRAY_INDEX]=kept;rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);rebuilt.surface_set_material(surface,node.mesh.surface_get_material(surface))
  node.mesh=rebuilt
 var c=Craft.new();var oak=world.material("cattle_weatherboards",Color("987849"));var pale=world.material("cattle_weatherboards_light",Color("a48353"))
 # One solid board per bay. No overlay planes; the stone plinth ends at .38 m.
 for i in 26:c.box(Vector3(-2.64+(i+.5)*5.28/26.,1.13,-.01),Vector3(.196,1.46,.10),"CattleRearBoards" if i%3 else "CattleRearBoardsLight",Color.WHITE)
 c.box(Vector3(0,.403,-.01),Vector3(5.29,.045,.13),"CattleRearBoards",Color.WHITE)
 c.mount(barn,{"CattleRearBoards":oak,"CattleRearBoardsLight":pale});barn.set_meta("rebuilt_rear_triangles",removed)

func _pet_cushions():
 for type in ["cat","dog"]:
  var home: Node3D=world.pet_home_nodes[type]
  for node in home.find_children("*","MeshInstance3D",true,false):
   var label=String(node.name).to_lower()
   if "continuous" in label or "straw" in label:node.hide()
  var dimensions=Vector2(1.56,1.35) if type=="cat" else Vector2(1.75,1.40)
  var top=.23 if type=="cat" else .19;var centre=Vector3(0,0,Layout.PET_HOMES[type]["depth"]*.5)
  var c=Craft.new();var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for ring in 5:
   for segment in 48:
    var points=[];var uvs=[]
    for cell in [[ring,segment],[ring+1,segment],[ring+1,segment+1],[ring,segment+1]]:
     var r=float(cell[0])/5.;var angle=float(cell[1])*TAU/48.;var x=signf(cos(angle))*sqrt(absf(cos(angle)));var z=signf(sin(angle))*sqrt(absf(sin(angle)))
     var p=centre+Vector3(x*dimensions.x*.5*r,top-.045*pow(r,5.),z*dimensions.y*.5*r)
     points.append(p);uvs.append(Vector2(x*r,z*r)*.5+Vector2(.5,.5))
    for i in [0,1,2,0,2,3]:st.set_uv(uvs[i]);st.add_vertex(points[i])
  st.generate_normals();c.add(st.commit(),Transform3D.IDENTITY,"PlushSleepingCushion",Color.WHITE)
  for i in 48:
   var a=i*TAU/48.;var b=(i+1)*TAU/48.
   var p=centre+Vector3(signf(cos(a))*sqrt(absf(cos(a)))*dimensions.x*.5,top-.045,signf(sin(a))*sqrt(absf(sin(a)))*dimensions.y*.5)
   var q=centre+Vector3(signf(cos(b))*sqrt(absf(cos(b)))*dimensions.x*.5,top-.045,signf(sin(b))*sqrt(absf(sin(b)))*dimensions.y*.5)
   c.rod(p,q,.013,"CushionPiping",Color("c0a788") if type=="cat" else Color("b59476"),.013,8)
   c.egg((p+q)*.5+Vector3.UP*.013,Vector3(.026,.021,.023),"CushionSoftTufts",Color("d4c6b0") if type=="cat" else Color("b5c0a5"),Basis.IDENTITY,8)
  var material=ShaderMaterial.new();material.shader=load("res://shaders/plush.gdshader");material.set_shader_parameter("fabric_color",Color("d5c6b0") if type=="cat" else Color("b4c0a3"))
  c.mount(home,{"PlushSleepingCushion":material});home.set_meta("plush_sleep_surface",top)

func _mill_forecourt(blockers: Array[Vector3]):
 var frontage=Rect2(Layout.MILL+Vector2(-1.55,.25),Vector2(3.10,3.20))
 for prop in world.get_children():
  if not prop is Node3D or not String(prop.get_meta("source_asset","")).begins_with("rock_"):continue
  var p=Vector2(prop.position.x,prop.position.z)
  if not frontage.has_point(p):continue
  for i in range(blockers.size()-1,-1,-1):
   if Vector2(blockers[i].x,blockers[i].y).distance_to(p)<.05:blockers.remove_at(i)
  world.placements=world.placements.filter(func(row):return row["point"].distance_to(p)>.04)
  world.remove_child(prop);prop.queue_free()
 for i in 4:
  var p=Layout.MILL+Vector2(sin(i*.9)*.11,1.0+i*.29)
  var step: Node3D=world.model("courtyard_paver",world.ground_position(p),.58,.04*sin(i));step.name="WindmillApproach_%d"%i

static func register_shrubs(land: Node3D,blockers: Array[Vector3]):
 land._obstacle_cache.clear()
 for prop in land.get_children():
  if not prop is Node3D:continue
  var asset: String=prop.get_meta("source_asset","")
  if asset in ["bank_reeds","woodland_fern","waterwheel_support","stream_waterwheel"] or asset.begins_with("rock_"):
   var prop_bounds: AABB=land._geometry_bounds(prop);land.fishing_exclusions.append(Rect2(Vector2(prop_bounds.position.x,prop_bounds.position.z),Vector2(prop_bounds.size.x,prop_bounds.size.z)).grow(.37))
  if asset!="bush" and not asset.begins_with("forest_berry"):continue
  var bounds: AABB=land._geometry_bounds(prop);var rect=Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z)).grow(.03)
  var centre=rect.get_center();land.shrub_obstacles.append(rect)
  for z in range(floori(rect.position.y/2.),floori(rect.end.y/2.)+1):
   for x in range(floori(rect.position.x/2.),floori(rect.end.x/2.)+1):
    var cell=Vector2i(x,z)
    if not land.shrub_cells.has(cell):land.shrub_cells[cell]=[]
    land.shrub_cells[cell].append(rect)
  for i in range(blockers.size()-1,-1,-1):
   if Vector2(blockers[i].x,blockers[i].y).distance_to(Vector2(prop.position.x,prop.position.z))<.04:blockers.remove_at(i)
  blockers.append(Vector3(centre.x,centre.y,maxf(rect.size.x,rect.size.y)*.5))
  var body=StaticBody3D.new();body.name="ShrubSolidCore_%03d"%land.shrub_obstacles.size();var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(rect.size.x,maxf(.24,bounds.size.y*.75),rect.size.y);shape.shape=box;body.add_child(shape);land.add_child(body);body.global_position=Vector3(centre.x,bounds.position.y+box.size.y*.5,centre.y)
