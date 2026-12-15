extends Node3D
const Layout = preload("res://scripts/ranch_layout.gd")
var world: Node3D
var beds: Array[Node3D] = []
var stages: Array[String] = []
var indicators: Array[Label3D] = []
var care_targets: Array = []
var soil_materials: Array[ShaderMaterial] = []
var plant_materials: Dictionary = {}

var _growth_values: Array[float]=[]
var _moisture_values: Array[float]=[]
var _plant_instances: Array=[]
var _soil_beds: Array[Node3D]=[]
var _locked_land: Dictionary={}
var _reservoirs: Array[Node3D]=[]
var field_trim:=preload("res://scripts/field_trim.gd").new()
var field_signs: Dictionary={}
var _sections: Dictionary={}
var _shown_plots:=-1
var detailed=false
var _growing_form:=false
var _color_form:=0.

func setup(land: Node3D) -> void:
 world = land
 name = "KitchenGarden"
 for section in Layout.FIELD_SECTIONS.size():
  var id:=Layout.field_building(section)
  if _sections.has(id):continue
  var group:=Node3D.new()
  group.name=id
  add_child(group)
  _sections[id]=group
  world.buildings.track(id,group)
 for i in Layout.MAX_PLOTS:
  var centre := Layout.plot_center(i)
  var group: Node3D=_sections[Layout.field_building(Layout.field_for_plot(i))]
  var bed: Node3D = world.model("field_bed",world.ground_position(centre),1.0,0,group)
  bed.name = "SoilBed%d"%i
  _soil_beds.append(bed)
  var proportions:=Layout.plot_scale(i)
  bed.scale=Vector3(proportions.x,1,proportions.y);bed.rotation.y=Layout.plot_yaw(i)
  var soil := ShaderMaterial.new();soil.shader=load("res://shaders/cultivated_soil.gdshader")
  soil.set_shader_parameter("bed_seed",float(i)*2.399+.7)
  for mesh in bed.find_children("*","MeshInstance3D",true,false):mesh.material_override=soil;mesh.extra_cull_margin=.10
  soil_materials.append(soil)
  var plants := Node3D.new();plants.name="Cultivation%d"%i;group.add_child(plants)
  beds.append(plants);stages.append("");_growth_values.append(-1.);_moisture_values.append(-1.);_plant_instances.append([])
  world.plot_nodes.append(plants);world.plot_stage.append("")
  care_targets.append([])
 _build_field_markers()
 refresh()

func _build_field_markers() -> void:
 var home_reservoirs:=[Vector2(15.57,-2.68),Vector2(15.57,6.64)]
 for section in Layout.FIELD_SECTIONS.size():
  var spec: Dictionary=Layout.FIELD_SECTIONS[section]
  var group: Node3D=_sections[Layout.field_building(section)]
  var corner: Vector2
  if section<home_reservoirs.size():corner=home_reservoirs[section]
  else:
   var rect: Rect2=spec.rect
   corner=Vector2(rect.end.x-.31,rect.position.y+.57 if section%2==0 else rect.end.y-.74)
  var reservoir: Node3D=world.model("ranch_barrel",world.ground_position(corner),.45,.15,group)
  reservoir.name="FieldReservoir%d"%section
  _reservoirs.append(reservoir)
  if section<Farm.fields.EXTENSION:continue
  var point: Vector2=spec.sign
  var post: Node3D=world.model("crop_sign",world.ground_position(point),.91,0,group)
  post.name="FieldNotice%d"%section
  var label:=Label3D.new()
  label.font=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
  label.font_size=32;label.pixel_size=.006;label.outline_size=11
  var element: String=spec.get("affinity","")
  label.modulate=Color("fff5d7") if element=="" else Color(Farm.elements.TYPES[element].color).lightened(.62)
  label.outline_modulate=Color("364532")
  label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  label.position=post.position+Vector3.UP*.86
  group.add_child(label);field_signs[section]=label
  var brush:=Node3D.new()
  brush.name="UnclearedField%d"%section
  group.add_child(brush);_locked_land[section]=brush
  for index in Layout.field_plots(section):
   var centre:=Layout.plot_center(index)
   world.model("field_weed",world.ground_position(centre+Vector2(-.20,.12)),1.6,index*.61,brush)
   world.model("rock_%d"%(index%3),world.ground_position(centre+Vector2(.32,-.11))-Vector3.UP*.075,.35,index*.39,brush)

func preview_soil(count: int) -> void:
 # Leave crops, access rights, and the number of tilled beds untouched.
 for i in mini(Layout.STARTING_PLOTS,_soil_beds.size()):
  _soil_beds[i].visible=i<count or world.homestead.plot_visible(i)
 world.set_cultivated_count(maxi(count,_shown_plots))

func _refresh_fields() -> void:
 var accessible: int=Farm.construction.field_count()+Farm.plots.size()-Layout.STARTING_PLOTS
 if _shown_plots!=accessible:
  _shown_plots=accessible
  world.set_cultivated_count(_shown_plots)
  for i in _soil_beds.size():
   _soil_beds[i].visible=i<_shown_plots
   beds[i].visible=i<_shown_plots
 for section in _reservoirs.size():
  var level: int=Farm.fields.level(section)
  _reservoirs[section].visible=level>=2
  field_trim.refresh(self,section,level,_shown_plots)
 for section in field_signs:
  var unlocked: bool=Farm.fields.is_open(section)
  _locked_land[section].visible=not unlocked
  var hint: String="Lv.%d · 可耕种"%Farm.fields.level(section) if unlocked else Farm.fields.unlock_hint(section,true)
  var label: Label3D=field_signs[section]
  var label_text: String=Layout.FIELD_SECTIONS[section].name+"\n"+hint
  if label.text!=label_text:label.text=label_text

func field_sign_hit(origin: Vector3,direction: Vector3,from: Vector3=Vector3.INF) -> int:
 var chosen:=-1
 var nearest:=INF
 for section in field_signs:
  var point: Vector3=field_signs[section].global_position
  if from.is_finite() and Vector2(from.x-point.x,from.z-point.z).length_squared()>2.15*2.15:continue
  var hit: Variant=AABB(point-Vector3(.47,.70,.40),Vector3(.94,.86,.80)).intersects_ray(origin,direction)
  if hit==null:continue
  var distance:=origin.distance_squared_to(hit)
  if distance<nearest:chosen=section;nearest=distance
 return chosen

func surface_height(x: float,z: float) -> float:
 var q:=Vector2(absf(x)-.80,absf(z)-.85)
 var distance:=q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.)-.15
 var bank:=smoothstep(0.,.13,-distance)
 var rows:=.5+.5*cos(x*TAU/.53)
 return .006+(.095+.016*rows)*bank

func _template_meshes(node: Node3D,parent_transform := Transform3D.IDENTITY) -> Array:
 var result: Array = [];var t: Transform3D = parent_transform*node.transform
 if node is MeshInstance3D:result.append({"mesh":node.mesh,"transform":t})
 for c in node.get_children():
  if c is Node3D:result.append_array(_template_meshes(c,t))
 return result

func _instances(path: String,points: Array,progress: float,scale_factor: float,parent: Node3D,fixed_growth: bool=false,detail_mode: int=-1) -> Array[AABB]:
 var scene: Node3D
 var parts: Array
 var crop=path.trim_prefix("crop_")
 if crop in ["wheat","tomato","corn","pumpkin","strawberry","milk_tea_tree","bread_tree","starberry","moonpumpkin","ember_pepper","dew_mint","wind_bell"]:
  if detail_mode<0:
   var bounds: Array[AABB]=[]
   for mode in [0,1]:
    var group=Node3D.new();group.name="CropDetailNear" if mode==1 else "CropDetailFar";group.set_meta("crop_lod",mode==1);group.visible=(mode==1)==detailed;parent.add_child(group)
    var result=_instances(path,points,progress,scale_factor,group,fixed_growth,mode)
    if mode==1:bounds=result
   return bounds
  var stage:=1 if progress<.50 else (2 if progress<.75 else 3)
  parts=preload("res://scripts/crop_meshes.gd").parts(crop,detail_mode==1,_growing_form,stage)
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
   var plant_transform: Transform3D = Transform3D(Basis(Vector3.UP,j*2.39996+p.x*.74+p.z*.47).scaled(Vector3(scale_factor,scale_factor*variation,scale_factor)),p)*part["transform"]
   mm.set_instance_transform(j,plant_transform);mm.set_instance_custom_data(j,Color(1.0 if fixed_growth else clampf(progress+(phase-.5)*.08,0,1),phase,_color_form,1))
   var box: AABB = plant_transform*mesh.get_aabb()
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
 for index in mini(care_targets.size(),Farm.plots.size()):
  var targets: Array=care_targets[index]
  var shift: Vector3=world.buildings.displacement(Layout.field_building(Layout.field_for_plot(index)))
  for item in targets:
   var box: AABB = item["box"]
   box.position+=shift
   var hit: Variant = box.grow(.055).intersects_ray(origin,direction)
   if hit==null:continue
   var distance: float = origin.distance_to(hit)
   if distance>=nearest:continue
   chosen=item.duplicate();chosen["distance"]=distance;nearest=distance
 return chosen

func refresh() -> void:
 _refresh_fields()
 for i in mini(beds.size(),Farm.plots.size()):
  var open: bool=Farm.construction.plot_open(i)
  _soil_beds[i].visible=world.homestead.plot_visible(i)
  beds[i].visible=open
  if not open:continue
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
