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
const Props=preload("res://scripts/boundary_work_props.gd")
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
 automation_world=preload("res://scripts/farm_automation_world.gd").new()
 automation_world.name="FarmAutomationWorld"
 add_child(automation_world)
 automation_world.setup(self,Farm)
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
 for section in field_fixtures:
  _locked_land[section].visible=not Farm.fields.is_open(section)
 if is_instance_valid(automation_world):automation_world.sync()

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

# Positions and silhouettes belong to the bed and species, not the current
# growth stage, the LOD, a care slot or the farm's simulation RNG.
func _planting(index: int,crop: String,growth: float,giant: bool) -> Array[Transform3D]:
 var poses: Array[Transform3D]=[]
 var centre:=Layout.plot_center(index)
 var count:=9
 if crop=="wheat":count=56
 elif crop in ["pumpkin","moonpumpkin"]:count=1 if giant else 3
 elif crop in ["milk_tea_tree","bread_tree"]:count=1
 var rolls:=RandomNumberGenerator.new()
 rolls.seed=hash([crop,index])
 var heading:=rolls.randf()*TAU
 var drift:=Vector2.from_angle(heading)
 var stagger:=1. if drift.x>0. else -1.
 var factor:=.55 if growth<.25 else (.62 if growth<.5 else (.82 if growth<.75 else 1.0))
 for j in count:
  if count==9 and index in [1,3,7,10] and j==(index*5+1)%9:continue
  var offset: Vector2
  if count==1:
   offset=drift*.073
  elif count==3:
   # Trailing vines spread from a loose triangle, rotated from bed to bed.
   offset=Vector2.from_angle(heading+j*TAU/3.+rolls.randf_range(-.12,.12))*rolls.randf_range(.39,.46)
  elif crop=="wheat":
   var row:=floori(j/7.)
   offset=Vector2((j%7-3)*.222+sin(heading+row*.88)*.042,(row-3.5)*.200)
   offset+=Vector2(rolls.randf_range(-.022,.022),rolls.randf_range(-.044,.044))
  else:
   # Follow the ridges; the middle seedlings bow to one side. Allow
   # carrots and low runners to spread more than broad heads or stakes.
   var col:=j%3-1
   var row:=floori(j/3.)-1
   var room:=1. if crop in ["carrot","strawberry","dew_mint"] else .53
   var bow:=(.093 if row==0 else -.043)*stagger+rolls.randf_range(-.033,.033)
   var skew:=col*drift.y*.103+rolls.randf_range(-.049,.049)
   offset=Vector2(col*.505+bow*room,row*.53+skew*room)
  var pos:=centre+Layout.plot_offset(index,offset)
  # A sheltered high side and shorter edge plants give the whole patch a profile.
  var vigour:=drift.dot(offset)*.145+rolls.randf_range(-.11,.11)
  var width:=rolls.randf_range(.895,1.04)
  var size:=Vector3(width,1.+vigour,width*rolls.randf_range(.93,1.06))*factor
  var aim:=drift*(.10 if crop=="wheat" else .025)+Vector2.from_angle(rolls.randf()*TAU)*.055
  if count<=3 or crop=="cabbage":aim*=.24
  var lean:=Basis(Quaternion(Vector3.UP,Vector3(aim.x,1.,aim.y).normalized()))
  var basis:=lean*Basis(Vector3.UP,rolls.randf()*TAU).scaled_local(size)
  var depth:=.006
  if crop=="carrot":
   # Sample even for sprouts so later roots stay put across the first stage.
   # The GLB shoulder is 20 cm above its origin; bury all but 4–7 cm.
   var shoulder:=rolls.randf_range(.040,.070)*factor
   if growth>=.25:depth=.20*basis.y.y-shoulder
  poses.append(Transform3D(basis,Vector3(pos.x,world.height_at(pos.x,pos.y)+surface_height(offset.x,offset.y)-depth,pos.y)))
 return poses

func _instances(path: String,poses: Array[Transform3D],progress: float,parent: Node3D,fixed_growth: bool=false,detail_mode: int=-1) -> Array[AABB]:
 var scene: Node3D
 var parts: Array
 var crop=path.trim_prefix("crop_")
 if crop in ["wheat","tomato","corn","pumpkin","strawberry","milk_tea_tree","bread_tree","starberry","moonpumpkin","ember_pepper","dew_mint","wind_bell"]:
  if detail_mode<0:
   var bounds: Array[AABB]=[]
   for mode in [0,1]:
    var group=Node3D.new();group.name="CropDetailNear" if mode==1 else "CropDetailFar";group.set_meta("crop_lod",mode==1);group.visible=(mode==1)==detailed;parent.add_child(group)
    var result=_instances(path,poses,progress,group,fixed_growth,mode)
    if mode==1:bounds=result
   return bounds
  var stage:=1 if progress<.50 else (2 if progress<.75 else 3)
  parts=preload("res://scripts/crop_meshes.gd").parts(crop,detail_mode==1,_growing_form,stage)
 else:
  scene=load("res://assets/environment/"+path+".glb").instantiate();parts=_template_meshes(scene)
 var boxes: Array[AABB] = []
 for _pose in poses:boxes.append(AABB())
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
  var mm := MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=mesh;mm.instance_count=poses.size()
  for j in poses.size():
   var plant_transform:=poses[j]
   var p:=plant_transform.origin
   var phase:=.5+.5*sin(p.x*8.3+p.z*4.7+j*1.7)
   if path=="crop_carrot" and not "MAT_Produce_" in key:
    # Both the stems and leaf blades fan from the same root collar.
    var collar:=Vector3.UP*.185
    var fan:=Basis(Vector3.FORWARD,(phase-.5)*.49).scaled_local(Vector3(1.04+phase*.31,1.08-phase*.18,1.19-phase*.17))
    plant_transform*=Transform3D(fan,collar-fan*collar)
   plant_transform*=part["transform"]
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
   var poses:=_planting(i,crop,growth,_growing_form)
   _instances("crop_sprout" if growth<.25 else "crop_"+crop,poses,growth,beds[i])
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
