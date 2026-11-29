extends Node3D
const Layout = preload("res://scripts/ranch_layout.gd")
var world: Node3D
var beds: Array[Node3D] = []
var stages: Array[String] = []
var indicators: Array[Label3D] = []
var care_targets: Array = []
var soil_materials: Array[ShaderMaterial] = []
var plant_materials: Dictionary = {}
var _selected := -1
var _growth_values: Array[float]=[]
var _moisture_values: Array[float]=[]
var _plant_instances: Array=[]
var detailed=false
var _growing_form:=false
var _color_form:=0.

func setup(land: Node3D) -> void:
 world = land
 name = "KitchenGarden"
 for i in Farm.PLOT_COUNT:
  var centre := Layout.plot_center(i)
  var bed: Node3D = world.model("field_bed",world.ground_position(centre),1.0,0,self)
  bed.name = "SoilBed%d"%i
  var proportions:=Layout.plot_scale(i)
  bed.scale=Vector3(proportions.x,1,proportions.y);bed.rotation.y=Layout.plot_yaw(i)
  var soil := ShaderMaterial.new();soil.shader=load("res://shaders/cultivated_soil.gdshader")
  soil.set_shader_parameter("bed_seed",float(i)*2.399+.7)
  for mesh in bed.find_children("*","MeshInstance3D",true,false):mesh.material_override=soil;mesh.extra_cull_margin=.10
  soil_materials.append(soil)
  var plants := Node3D.new();plants.name="Cultivation%d"%i;add_child(plants)
  beds.append(plants);stages.append("");_growth_values.append(-1.);_moisture_values.append(-1.);_plant_instances.append([])
  world.plot_nodes.append(plants);world.plot_stage.append("")
  care_targets.append([])
 refresh()

func surface_height(x: float,z: float) -> float:
 var q:=Vector2(absf(x)-.80,absf(z)-.85)
 var distance:=q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.)-.15
 var bank:=smoothstep(0.,.13,-distance)
 var rows:=.5+.5*cos(x*TAU/.53)
 return .006+(.095+.016*rows)*bank

func _template_meshes(node: Node3D,transform := Transform3D.IDENTITY) -> Array:
 var result: Array = [];var t: Transform3D = transform*node.transform
 if node is MeshInstance3D:result.append({"mesh":node.mesh,"transform":t})
 for c in node.get_children():
  if c is Node3D:result.append_array(_template_meshes(c,t))
 return result

func _instances(path: String,points: Array,progress: float,scale_factor: float,parent: Node3D,fixed_growth: bool=false,detail_mode: int=-1) -> Array[AABB]:
 var scene: Node3D
 var parts: Array
 var crop=path.trim_prefix("crop_")
 if crop in ["wheat","tomato","corn","pumpkin","strawberry","milk_tea_tree","bread_tree","starberry","moonpumpkin"]:
  if detail_mode<0:
   var bounds: Array[AABB]=[]
   for mode in [0,1]:
    var group=Node3D.new();group.name="CropDetailNear" if mode==1 else "CropDetailFar";group.set_meta("crop_lod",mode==1);group.visible=(mode==1)==detailed;parent.add_child(group)
    var result=_instances(path,points,progress,scale_factor,group,fixed_growth,mode)
    if mode==1:bounds=result
   return bounds
  parts=preload("res://scripts/crop_meshes.gd").parts(crop,detail_mode==1,_growing_form)
 else:
  scene=load("res://assets/environment/"+path+".glb").instantiate();parts=_template_meshes(scene)
 var boxes: Array[AABB] = []
 for _point in points:boxes.append(AABB())
 var first := true
 for part in parts:
  var mesh: Mesh = part["mesh"]
  var mat: StandardMaterial3D = mesh.surface_get_material(0)
  var key: String=part.get("key",mat.resource_name if mat else "crop")
  var color: Color=part.get("color",mat.albedo_color if mat else Color.WHITE)
  if not plant_materials.has(key):
   var shader := ShaderMaterial.new();shader.shader=load("res://shaders/crop_plant.gdshader")
   shader.set_shader_parameter("base_color",color)
   shader.set_shader_parameter("produce","MAT_Produce_" in key)
   plant_materials[key]=shader
  var mm := MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=mesh;mm.instance_count=points.size()
  for j in points.size():
   var p: Vector3 = points[j]
   var variation:=.86+.24*(.5+.5*sin(p.x*17.3+p.z*11.7+j))
   var phase:=.5+.5*sin(p.x*8.3+p.z*4.7+j*1.7)
   var transform: Transform3D = Transform3D(Basis(Vector3.UP,j*2.39996+p.x*.74+p.z*.47).scaled(Vector3(scale_factor,scale_factor*variation,scale_factor)),p)*part["transform"]
   mm.set_instance_transform(j,transform);mm.set_instance_custom_data(j,Color(1.0 if fixed_growth else clampf(progress+(phase-.5)*.08,0,1),phase,_color_form,1))
   var box: AABB = transform*mesh.get_aabb()
   boxes[j] = box if first else boxes[j].merge(box)
  var node := MultiMeshInstance3D.new();node.multimesh=mm;node.material_override=plant_materials[key];node.extra_cull_margin=.1
  node.set_meta("fixed_growth",fixed_growth)
  parent.add_child(node)
  first = false
 if scene:scene.free()
 return boxes

func care_hit(origin: Vector3,direction: Vector3) -> Dictionary:
 var nearest := INF
 var chosen: Dictionary = {}
 for targets in care_targets:
  for item in targets:
   var box: AABB = item["box"]
   var hit: Variant = box.grow(.055).intersects_ray(origin,direction)
   if hit==null:continue
   var distance: float = origin.distance_to(hit)
   if distance>=nearest:continue
   chosen=item.duplicate();chosen["distance"]=distance;nearest=distance
 return chosen

func refresh() -> void:
 for i in mini(beds.size(),Farm.plots.size()):
  var p: Dictionary = Farm.plots[i];var crop: String = p["crop"]
  var growth: float = p["progress"]
  var weed_mask := Farm.plot_care_mask(i,"weed")
  var pest_mask := Farm.plot_care_mask(i,"pest")
  _growing_form=bool(p.get("giant",false));_color_form=float(["plain","gold","ivory","violet"].find(p.get("variant","plain")))/3.
  var stage := "%s_%d_%d_%d_%s_%s"%[crop,int(growth*4),weed_mask,pest_mask,str(_growing_form),p.get("variant","plain")]
  var wetness=float(p.get("moisture",100. if p["watered"] else 0.))/100.
  if absf(wetness-_moisture_values[i])>.005:soil_materials[i].set_shader_parameter("moisture",wetness);_moisture_values[i]=wetness
  if stages[i]==stage:
   if absf(growth-_growth_values[i])<.002:continue
   _growth_values[i]=growth
   for child in _plant_instances[i]:
    if child is MultiMeshInstance3D and not child.get_meta("fixed_growth",false):
     for n in child.multimesh.instance_count:
      var phase: float=child.multimesh.get_instance_custom_data(n).g
      child.multimesh.set_instance_custom_data(n,Color(clampf(growth+(phase-.5)*.08,0,1),phase,_color_form,1))
   continue
  stages[i]=stage;world.plot_stage[i]=stage;_growth_values[i]=growth
  care_targets[i].clear()
  for c in beds[i].get_children():beds[i].remove_child(c);c.queue_free()
  var centre := Layout.plot_center(i)
  if crop!="":
   var points: Array = []
   var count=56 if crop=="wheat" else (1 if _growing_form else 3) if crop in ["pumpkin","moonpumpkin"] else 1 if crop in ["milk_tea_tree","bread_tree"] else 9
   for j in count:
    if count==9 and i in [1,3,7,10] and j==(i*5+1)%9:continue
    var offset := Vector2((j%7-3)*.235,(floori(j/7.0)-3.5)*.215) if crop=="wheat" else Vector2((j%3-1)*.53,(floori(j/3.0)-1)*.60)
    if count==1:offset=Vector2.ZERO
    elif count==3:offset=[Vector2(-.45,-.4),Vector2(.43,-.28),Vector2(.06,.45)][j]
    offset+=Vector2(sin(i*4.7+j*2.1)*.030,cos(i*3.7+j*2.8)*.033)
    var pos := centre+Layout.plot_offset(i,offset)
    points.append(Vector3(pos.x,world.height_at(pos.x,pos.y)+surface_height(offset.x,offset.y)-.006,pos.y))
   _instances("crop_sprout" if growth<.25 else "crop_"+crop,points,growth,.55 if growth<.25 else (.62 if growth<.5 else (.82 if growth<.75 else 1.0)),beds[i])
  for kind in ["weed","pest"]:
   var mask: int = weed_mask if kind=="weed" else pest_mask
   if mask==0:continue
   var points: Array = []
   var slots: Array[int] = []
   # Place pests in row gaps, where their silhouettes remain readable.
   var offsets := [Vector2(-.72,-.55),Vector2(.7,.15),Vector2(-.65,.65)] if kind=="weed" else [Vector2(.28,.32),Vector2(-.29,-.29),Vector2(.73,-.23)]
   for slot in 3:
    if (mask&(1<<slot))==0:continue
    var offset: Vector2 = offsets[slot]
    var point: Vector2 = centre+Layout.plot_offset(i,offset)
    points.append(Vector3(point.x,world.height_at(point.x,point.y)+surface_height(offset.x,offset.y)+.008,point.y))
    slots.append(slot)
   var boxes := _instances("field_weed" if kind=="weed" else "field_beetle",points,1,1.0 if kind=="weed" else 2.0,beds[i],true)
   for j in boxes.size():care_targets[i].append({"plot":i,"kind":kind,"slot":slots[j],"box":boxes[j]})

  _plant_instances[i]=beds[i].find_children("*","MultiMeshInstance3D",true,false).filter(func(n):return not n.get_meta("fixed_growth",false))

func tick(clock: float) -> void:
 var want=detailed
 if world.camera.size<9.:want=true
 elif world.camera.size>10.5:want=false
 if want!=detailed:
  detailed=want
  for bed in beds:
   for group in bed.get_children():
    if group.has_meta("crop_lod"):group.visible=bool(group.get_meta("crop_lod"))==detailed
 for mat in plant_materials.values():mat.set_shader_parameter("breeze_time",clock)
