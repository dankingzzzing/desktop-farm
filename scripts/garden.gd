extends Node3D
const Layout = preload("res://scripts/ranch_layout.gd")
const CropArt = preload("res://scripts/crop_meshes.gd")
const SoilArt = preload("res://scripts/farm_soil_art.gd")
const SOIL_SHADER = preload("res://shaders/cultivated_soil.gdshader")
var world: Node3D
var beds: Array[Node3D] = []
var stages: Array[String] = []
var indicators: Array[Label3D] = []
var care_targets: Array = []
var soil_materials: Array[ShaderMaterial] = []
var plant_materials: Dictionary = {}

var _growth_values: Array[float]=[]
var _moisture_values: Array[float]=[]
var _soil_visual_states: Array[int]=[]
var _plant_instances: Array=[]
var _soil_beds: Array[Node3D]=[]
var _drip_roots:Dictionary={} # derived, not serialized; same poses sent to MultiMesh
var _locked_land: Dictionary={}
var _reservoirs: Array[Node3D]=[]
var _field_tier_stations: Array[Node3D]=[]
var field_trim:=preload("res://scripts/field_trim.gd").new()
const Props=preload("res://scripts/boundary_work_props.gd")
const TierLandmark=preload("res://scripts/field_tier_landmark.gd")
var field_fixtures: Dictionary={}
var _sections: Dictionary={}
var automation_world: Node3D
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
  var bed:=MeshInstance3D.new()
  bed.name="SoilBed%d"%i
  bed.mesh=SoilArt.mesh()
  # The 11 cm bevel receives real crop and fence shadows. Its own casting
  # adds a grid-shaped bias artefact along the shallow shoulder, not useful shade.
  bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  group.add_child(bed)
  bed.position=world.ground_position(centre)
  _soil_beds.append(bed)
  var proportions:=Layout.plot_scale(i)
  bed.scale=Vector3(proportions.x,1,proportions.y);bed.rotation.y=Layout.plot_yaw(i)
  var soil:=ShaderMaterial.new()
  soil.shader=SOIL_SHADER
  soil.set_shader_parameter("bed_seed",float(i)*2.399+.7)
  bed.material_override=soil
  soil_materials.append(soil)
  _soil_visual_states.append(-1)
  var plants := Node3D.new();plants.name="Cultivation%d"%i;group.add_child(plants)
  beds.append(plants);stages.append("");_growth_values.append(-1.);_moisture_values.append(-1.);_plant_instances.append([])
  world.plot_nodes.append(plants);world.plot_stage.append("")
  care_targets.append([])
 _build_field_markers()
 automation_world=preload("res://scripts/farm_automation_world.gd").new()
 automation_world.name="FarmAutomationWorld"
 add_child(automation_world)
 automation_world.setup(self,Farm)
 refresh()

func _build_field_markers() -> void:
 for section in Layout.FIELD_SECTIONS.size():
  var spec: Dictionary=Layout.FIELD_SECTIONS[section]
  var group: Node3D=_sections[Layout.field_building(section)]
  var rect:=Layout.field_rect(section)
  # Reservoirs sit at the north-west corner. They don't spill onto the
  # shared drive, row aisle, service valves or custom pump equipment.
  var corner:=Vector2(rect.position.x+.31,rect.position.y+.37)
  var reservoir:=TierLandmark.new()
  reservoir.name="FieldTierStation%d"%section
  group.add_child(reservoir)
  reservoir.position=world.ground_position(corner)
  _field_tier_stations.append(reservoir)
  _reservoirs.append(reservoir.get_node("ReserveVessel"))
  if section<Farm.fields.EXTENSION:continue
  var point: Vector2=spec.fixture
  var base:=Node3D.new()
  base.name="FieldIrrigation%d"%section
  group.add_child(base);base.position=world.ground_position(point)
  var element: String=spec.get("affinity","")
  var tint:=Color("799489") if element.is_empty() else Color(Farm.elements.TYPES[element].color).darkened(.16)
  field_fixtures[section]=Props.irrigation(base,tint)
  var brush:=Node3D.new()
  brush.name="UnclearedField%d"%section
  group.add_child(brush);_locked_land[section]=brush
  _brush_pockets(section,brush)

func _brush_pockets(section: int,brush: Node3D) -> void:
 # A stony outcrop, a smaller pair, a grass tuft and one loose stone.
 # Leave two former beds open and keep every pocket clear of the gate path.
 var profiles:=[[2,3,1,5],[4,0,2,3],[3,2,5,0],[1,5,0,4]]
 var order: Array=profiles[(section-Farm.fields.EXTENSION)%profiles.size()]
 var plots:=Layout.field_plots(section)
 var rolls:=RandomNumberGenerator.new()
 rolls.seed=hash(["brush",section])
 for rank in order.size():
  var anchor:=Layout.plot_center(plots[order[rank]])+Vector2(rolls.randf_range(-.40,.40),rolls.randf_range(-.17,.17))
  var along:=Vector2.from_angle(rolls.randf_range(-.64,.64))*(1. if rolls.randf()>.5 else -1.)
  if rank!=2:
   var size:=rolls.randf_range(.38,.45)-rank*.061
   world.model("rock_%d"%rolls.randi_range(0,2),world.ground_position(anchor)-Vector3.UP*size*.21,size,rolls.randf()*TAU,brush)
  if rank<3:
   var tuft:=anchor+along*(.37 if rank!=2 else .10)
   world.model("field_weed",world.ground_position(tuft),rolls.randf_range(1.38,1.94),rolls.randf()*TAU,brush)
   if rank!=1:
    world.model("field_weed",world.ground_position(tuft-along*.11+along.orthogonal()*.21),rolls.randf_range(.78,1.10),rolls.randf()*TAU,brush)
  if rank<2:
   var pebble:=anchor-along*.37+along.orthogonal()*.10
   world.model("rock_%d"%rolls.randi_range(0,2),world.ground_position(pebble)-Vector3.UP*.04,rolls.randf_range(.14,.21),rolls.randf()*TAU,brush)

func preview_soil(count: int) -> void:
 # Leave crops, access rights, and the number of tilled beds untouched.
 for i in mini(Layout.STARTING_PLOTS,_soil_beds.size()):
  _soil_beds[i].visible=i<count or world.homestead.plot_visible(i)
  if i<count and not Farm.construction.plot_open(i):_update_soil(i,false,"",0.)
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
  var tint:=Color("85d1bd")
  var affinity:String=Farm.fields.affinity(section)
  if affinity!="":tint=Color(Farm.elements.TYPES[affinity].color)
  _field_tier_stations[section].sync(level,Farm.fields.specialty(section),int(Farm.fields.status(section).reserve),tint)
  field_trim.refresh(self,section,level,_shown_plots)
 for section in field_fixtures:
  _locked_land[section].visible=not Farm.fields.is_open(section)

func display_reservoir(section:int,own_cistern:bool)->void:
 if section>=0 and section<_reservoirs.size():
  _field_tier_stations[section].set_custom_cistern(own_cistern)

func field_fixture_hit(origin: Vector3,direction: Vector3,from: Vector3=Vector3.INF) -> int:
 var chosen:=-1
 var nearest:=INF
 for section in field_fixtures:
  var point: Vector3=field_fixtures[section].global_position
  if from.is_finite() and Vector2(from.x-point.x,from.z-point.z).length_squared()>2.15*2.15:continue
  var hit: Variant=Props.bounds(point,Props.FIELD_HALF).intersects_ray(origin,direction)
  if hit==null:continue
  var distance:=origin.distance_squared_to(hit)
  if distance<nearest:chosen=section;nearest=distance
 return chosen

func surface_height(x: float,z: float) -> float:
 return SoilArt.surface_height(x,z)

func _template_meshes(node: Node3D,parent_transform := Transform3D.IDENTITY) -> Array:
 var result: Array = [];var t: Transform3D = parent_transform*node.transform
 if node is MeshInstance3D:result.append({"mesh":node.mesh,"transform":t})
 for c in node.get_children():
  if c is Node3D:result.append_array(_template_meshes(c,t))
 return result

# Positions and silhouettes belong to the bed and species, not the current
# growth stage, the LOD, a care slot or the farm's simulation RNG.
# These are display clusters within one planted tile, not additional plants
# to harvest. The 0.53 m planting lines match the modeled soil furrows.
# Every species shares the bed axes, not the same spacing or silhouette.
func _row_plan(crop: String,giant: bool) -> Array[Vector2]:
 var points: Array[Vector2]=[]
 match crop:
  "wheat":
   # Paired seed drills with a little soil showing between the three ribbons.
   for col in 3:
    for side in 2:
     for step in 8:
      points.append(Vector2((col-1)*.53+(side-.5)*.158,(step-3.5)*.174+(side-.5)*.061))
  "pumpkin","moonpumpkin":
   # Keep the same primary crown if a giant sets; two trailing crowns stay
   # inside the bed. The asymmetric spacing gives broad leaves room.
   points.append(Vector2.ZERO)
   if not giant:points.append_array([Vector2(-.45,-.35),Vector2(.45,.38)])
  "milk_tea_tree","bread_tree":
   points.append(Vector2.ZERO)
  "starberry":
   # A wider canopy than the other berry plants: four, with breathing room.
   for x in [-.46,.46]:
    for z in [-.46,.46]:points.append(Vector2(x,z))
  "cabbage":
   # Stagger the middle pair between outer rosettes without random omissions.
   for col in 3:
    var heads:=2 if col==1 else 3
    for row in heads:points.append(Vector2((col-1)*.53,(row-(heads-1)*.5)*.55))
  "corn","tomato","ember_pepper":
   # Face pairs onto a continuous picking aisle; don't fill it with stakes.
   for col in 2:
    for row in 3:points.append(Vector2((col-.5)*1.04,(row-1)*.52+(col-.5)*.09))
  "wind_bell":
   # Short alternating sprays, so the bell heads keep distinct silhouettes.
   for col in 3:
    for row in 2:points.append(Vector2((col-1)*.53,(row-.5)*.72+(.12 if col==1 else -.07)))
  "carrot","strawberry","dew_mint":
   for col in 3:
    for row in 3:
     var stagger:=0.0 if crop=="carrot" else (.115 if col==1 else -.045)
     points.append(Vector2((col-1)*.53,(row-1)*.50+stagger))
  _:
   points.append(Vector2.ZERO)
 return points

func _planting(index: int,crop: String,growth: float,giant: bool) -> Array[Transform3D]:
 var poses: Array[Transform3D]=[]
 var centre:=Layout.plot_center(index)
 var points:=_row_plan(crop,giant)
 var rolls:=RandomNumberGenerator.new()
 rolls.seed=hash([crop,index])
 var heading:=rolls.randf()*TAU
 var drift:=Vector2.from_angle(heading)
 var flip:=1. if index%2==0 else -1.
 var grain:=crop=="wheat"
 var vine:=crop in ["pumpkin","moonpumpkin"]
 var tree:=crop in ["milk_tea_tree","bread_tree"]
 var factor:=.55 if growth<.25 else (.62 if growth<.5 else (.82 if growth<.75 else 1.0))
 for j in points.size():
  var slot:=points[j]
  # Mirror the second end of each neighboring patch, never rotate the rows.
  slot.y*=flip
  var sway:=sin(heading+slot.y*1.9)*.011
  var offset:=slot+Vector2(sway+rolls.randf_range(-.012,.012),rolls.randf_range(-.023,.023))
  var pos:=centre+Layout.plot_offset(index,offset)
  # Height flows gently along the planting band. Variation is mostly in the
  # crowns (not random lean of entire tomato stakes or accidental bare spots).
  var crest:=cos(slot.y*2.3+heading+slot.x*.8)
  var width:=rolls.randf_range(.91,1.025)
  var vigour:=1.+crest*(.09 if grain else .044)+rolls.randf_range(-.047,.047)
  var size:=Vector3(width,vigour,width*rolls.randf_range(.96,1.04))*factor
  var aim:=drift*(.067 if grain else .014)+Vector2.from_angle(rolls.randf()*TAU)*.029
  if vine or tree or crop in ["cabbage","tomato"]:aim*=.24
  var lean:=Basis(Quaternion(Vector3.UP,Vector3(aim.x,1.,aim.y).normalized()))
  var yaw:=heading+slot.x*1.9+slot.y*.42+rolls.randf_range(-.56,.56)
  if crop in ["corn","tomato","ember_pepper"]:
   yaw=(0. if slot.x<0 else PI)+rolls.randf_range(-.36,.36)+slot.y*.38
  var basis:=lean*Basis(Vector3.UP,yaw+Layout.plot_yaw(index)).scaled_local(size)
  var depth:=.006
  if crop=="carrot":
   # Sample for sprouts too; the GLB collar sits 20 cm above the root.
   var shoulder:=rolls.randf_range(.040,.070)*factor
   if growth>=.25:depth=.20*basis.y.y-shoulder
  elif crop=="cabbage" and growth>=.25:
   # The outer rosette in the authored GLB starts 5.6 cm above the
   # narrow spherical heart, so plant it at the leaf collar's height.
   depth+=.052*basis.y.y
  poses.append(Transform3D(basis,Vector3(pos.x,world.height_at(pos.x,pos.y)+surface_height(offset.x,offset.y)-depth,pos.y)))
 return poses

func _instances(path: String,poses: Array[Transform3D],progress: float,parent: Node3D,fixed_growth: bool=false,detail_mode: int=-1) -> Array[AABB]:
 var scene: Node3D
 var parts: Array
 var crop=path.trim_prefix("crop_")
 if path.begins_with("crop_") and CropArt.supports(crop):
  if detail_mode<0:
   var bounds: Array[AABB]=[]
   for mode in [0,1]:
    var group=Node3D.new();group.name="CropDetailNear" if mode==1 else "CropDetailFar";group.set_meta("crop_lod",mode==1);group.visible=(mode==1)==detailed;parent.add_child(group)
    var result=_instances(path,poses,progress,group,fixed_growth,mode)
    if mode==1:bounds=result
   return bounds
  parts=CropArt.parts(crop,detail_mode==1,_growing_form,CropArt.shape_stage(progress))
 else:
  scene=load("res://assets/environment/"+path+".glb").instantiate();parts=_template_meshes(scene)
 var boxes: Array[AABB] = []
 for _pose in poses:boxes.append(AABB())
 var first := true
 for part in parts:
  var mesh: Mesh = part["mesh"]
  var mat:=mesh.surface_get_material(0) as StandardMaterial3D
  var key: String=part.get("key",mat.resource_name if mat else "crop")
  var color: Color=part.get("color",mat.albedo_color if mat else Color.WHITE)
  var style_key:="%s:%08x"%[key,color.to_rgba32()]
  if not plant_materials.has(style_key):
   var shader := ShaderMaterial.new();shader.shader=load("res://shaders/crop_plant.gdshader")
   shader.set_shader_parameter("base_color",color)
   shader.set_shader_parameter("produce","MAT_Produce_" in key)
   plant_materials[style_key]=shader
  var mm := MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=mesh;mm.instance_count=poses.size()
  for j in poses.size():
   var plant_transform:=poses[j]
   var p:=plant_transform.origin
   var phase:=.5+.5*sin(p.x*8.3+p.z*4.7+j*1.7)
   if path=="crop_carrot" and key in ["MAT_Carrot_petiole","MAT_Carrot_pinna","MAT_Carrot_terminal"]:
    # Both the stems and leaf blades fan from the same root collar.
    var collar:=Vector3.UP*.185
    var fan:=Basis(Vector3.FORWARD,(phase-.5)*.49).scaled_local(Vector3(1.04+phase*.31,1.08-phase*.18,1.19-phase*.17))
    plant_transform*=Transform3D(fan,collar-fan*collar)
   plant_transform*=part["transform"]
   mm.set_instance_transform(j,plant_transform);mm.set_instance_custom_data(j,Color(1.0 if fixed_growth else clampf(progress+(phase-.5)*.08,0,1),phase,_color_form,1))
   var box: AABB = plant_transform*mesh.get_aabb()
   boxes[j] = box if first else boxes[j].merge(box)
  var node := MultiMeshInstance3D.new();node.multimesh=mm;node.material_override=plant_materials[style_key];node.extra_cull_margin=.1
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

func _update_soil(index:int,open:bool,crop:String,wetness:float) -> void:
 var state:=2 if not open else (1 if not crop.is_empty() else 0)
 var soil:=soil_materials[index]
 if state!=_soil_visual_states[index]:
  _soil_visual_states[index]=state
  soil.set_shader_parameter("prepared",state==2)
  soil.set_shader_parameter("planted",state==1)
 var moist:=clampf(wetness,0.,1.)
 if absf(moist-_moisture_values[index])>.005:
  _moisture_values[index]=moist
  soil.set_shader_parameter("moisture",moist)

func _soil_contacts(index:int,crop:String,growth:float,poses:Array[Transform3D])->void:
 # Real plant anchors in the local soil frame. Small root pockets are only
 # a tint on the existing mesh, never extra hitboxes, terrain or hydration.
 var material:=soil_materials[index]
 var count:=poses.size() if not crop.is_empty() and poses.size()<=9 else 0
 material.set_shader_parameter("root_contact_count",count)
 if count==0:return
 var samples:=PackedVector4Array()
 var centre:=Layout.plot_center(index)
 var ri:=lerpf(.060,.124,clampf(growth,0.,1.))
 if crop in ["milk_tea_tree","bread_tree"]:ri=lerpf(.065,.167,clampf(growth,0.,1.))
 for pose in poses:
  var uv:Vector2=(Vector2(pose.origin.x,pose.origin.z)-centre).rotated(Layout.plot_yaw(index))/Layout.plot_scale(index)
  samples.append(Vector4(uv.x,uv.y,ri,0.))
 while samples.size()<9:samples.append(Vector4.ZERO)
 material.set_shader_parameter("root_contacts",samples)

func refresh() -> void:
 _refresh_fields()
 for i in mini(beds.size(),Farm.plots.size()):
  var open: bool=Farm.construction.plot_open(i)
  _soil_beds[i].visible=world.homestead.plot_visible(i)
  beds[i].visible=open
  if not open:
   _drip_roots.erase(i)
   soil_materials[i].set_shader_parameter("root_contact_count",0)
   if _soil_beds[i].visible:_update_soil(i,false,"",0.)
   continue
  var p: Dictionary = Farm.plots[i];var crop: String = p["crop"]
  var growth: float = p["progress"]
  var weed_mask := Farm.plot_care_mask(i,"weed")
  var pest_mask := Farm.plot_care_mask(i,"pest")
  _growing_form=bool(p.get("giant",false));_color_form=float(["plain","gold","ivory","violet"].find(p.get("variant","plain")))/3.
  var stage := "%s_%d_%d_%d_%s_%s"%[crop,int(growth*4),weed_mask,pest_mask,str(_growing_form),p.get("variant","plain")]
  var wetness=float(p.get("moisture",100. if p["watered"] else 0.))/100.
  _update_soil(i,true,crop,wetness)
  if stages[i]==stage and (crop.is_empty() or _drip_roots.has(i)):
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
  _drip_roots.erase(i)
  if crop.is_empty():_soil_contacts(i,"",growth,[])
  if crop!="":
   var poses:=_planting(i,crop,growth,_growing_form)
   _soil_contacts(i,crop,growth,poses)
   var closest:=INF
   for pt in poses:
    var pos:=Vector2(pt.origin.x,pt.origin.z)
    var dist:=centre.distance_squared_to(pos)
    if dist>=closest:continue
    closest=dist
    var uv:Vector2=(pos-centre).rotated(Layout.plot_yaw(i))/Layout.plot_scale(i)
    # Use the surface, not the buried GLB pivot or a guessed bed midpoint.
    _drip_roots[i]=Vector3(pos.x,world.height_at(pos.x,pos.y)+surface_height(uv.x,uv.y),pos.y)
   _instances("crop_"+crop,poses,growth,beds[i])
  for kind in ["weed","pest"]:
   var mask: int = weed_mask if kind=="weed" else pest_mask
   if mask==0:continue
   var hazards: Array[Transform3D]=[]
   var slots: Array[int] = []
   # Place pests in row gaps, where their silhouettes remain readable.
   var offsets := [Vector2(-.72,-.55),Vector2(.7,.15),Vector2(-.65,.65)] if kind=="weed" else [Vector2(.28,.32),Vector2(-.29,-.29),Vector2(.73,-.23)]
   for slot in 3:
    if (mask&(1<<slot))==0:continue
    var offset: Vector2 = offsets[slot]
    var point: Vector2 = centre+Layout.plot_offset(i,offset)
    var at:=Vector3(point.x,world.height_at(point.x,point.y)+surface_height(offset.x,offset.y)+.008,point.y)
    var j:=hazards.size()
    var variation:=.86+.24*(.5+.5*sin(at.x*17.3+at.z*11.7+j))
    var size:=1.0 if kind=="weed" else 2.0
    var basis:=Basis(Vector3.UP,j*2.39996+at.x*.74+at.z*.47).scaled(Vector3(size,size*variation,size))
    hazards.append(Transform3D(basis,at))
    slots.append(slot)
   var boxes:=_instances("field_weed" if kind=="weed" else "field_beetle",hazards,1,beds[i],true)
   for j in boxes.size():care_targets[i].append({"plot":i,"kind":kind,"slot":slots[j],"box":boxes[j]})

  _plant_instances[i]=beds[i].find_children("*","MultiMeshInstance3D",true,false).filter(func(n):return not n.get_meta("fixed_growth",false))

 # Update removable laterals only after current crop geometry exists.
 if is_instance_valid(automation_world):automation_world.sync()

func drip_root(index:int)->Vector3:
 if not _drip_roots.has(index) or index>=beds.size():return Vector3.INF
 return beds[index].to_global(_drip_roots[index])

func tick(flow: Vector4) -> void:
 var want=detailed
 if world.camera.size<9.:want=true
 elif world.camera.size>10.5:want=false
 if want!=detailed:
  detailed=want
  for bed in beds:
   for group in bed.get_children():
    if group.has_meta("crop_lod"):group.visible=bool(group.get_meta("crop_lod"))==detailed
 for mat in plant_materials.values():mat.set_shader_parameter("valley_flow",flow)
