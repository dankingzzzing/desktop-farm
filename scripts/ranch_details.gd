extends Node3D

const Layout=preload("res://scripts/ranch_layout.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Wilds=preload("res://scripts/wilds_terrain.gd")
var world: Node3D
var lanterns: Array[Dictionary]=[]
var stream_material: ShaderMaterial
var glass: ShaderMaterial
var background_props: Array[Node3D]=[]
var stream_mesh: MeshInstance3D
var background_layer: Node3D
var margin_material: ShaderMaterial
var stream_fish: MultiMeshInstance3D
var stream_school: RefCounted
var wildlife: Node3D
var woodland: Node3D
var polish: Node3D
var valley_garden: Node3D
var background_dynamic: Array[Node3D]=[]
var turtles: RefCounted

func setup(land: Node3D,paced: bool=false) -> void:
 var stamp:=Time.get_ticks_msec()
 var profile: bool="--profile-startup" in OS.get_cmdline_user_args()
 world=land;name="RanchEveningAndValley"
 stream_material=world.water_material;stream_mesh=world.pond_surface
 _landscape()
 if profile:print("STARTUP stream dressing ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 woodland=load("res://scripts/forest_garden.gd").new();add_child(woodland);woodland.setup(world)
 background_props.append_array(woodland.background_props)
 polish=load("res://scripts/ranch_polish.gd").new();add_child(polish);polish.setup(world)
 background_props.append_array(polish.background_props)
 woodland.blockers.append_array(polish.blockers)
 if profile:print("STARTUP woodland dressing ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 valley_garden=preload("res://scripts/valley_garden.gd").new();add_child(valley_garden);valley_garden.setup(world)
 background_props.append_array(valley_garden.background_props)
 woodland.blockers.append_array(valley_garden.blockers)
 world.additions=preload("res://scripts/ranch_additions.gd").new();await world.additions.setup(world,woodland.blockers,paced)
 _move_trail_plants()
 preload("res://scripts/lake_harbor.gd").clear_profile(world)
 preload("res://scripts/scene_refinement.gd").register_shrubs(world,woodland.blockers)
 if profile:print("STARTUP ranch additions ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 # No decorative bridge: land navigation respects the actual river banks.
 wildlife=load("res://scripts/forest_wildlife.gd").new();add_child(wildlife);wildlife.setup(world,woodland.blockers)
 if profile:print("STARTUP wildlife navigation ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 _batch_background();_night_lanterns();_stream_fish()
 margin_material=preload("res://scripts/meadow_margins.gd").new().build(world,background_layer)
 turtles=preload("res://scripts/river_turtles.gd").new();turtles.setup(world)
 if profile:print("STARTUP batch and aquatics ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()

func _move_trail_plants() -> void:
 var wild:=preload("res://scripts/wilds_terrain.gd")
 var route:=wild.harbor_route()
 for prop in world.get_children():
  if not prop is Node3D or not prop.has_meta("source_asset"):continue
  var asset: String=prop.get_meta("source_asset")
  var shrub:=asset=="bush" or asset.begins_with("forest_berry_")
  if not shrub and asset not in ["woodland_fern","woodland_flowers","leaf_litter","forest_mushrooms","kitchen_herbs"]:continue
  var old:=Vector2(prop.position.x,prop.position.z)
  if old.y>-9. or old.y<-29. or old.x<-16. or old.x>1.:continue
  var distance:=INF
  var closest:=Vector2.ZERO
  var edge:=Vector2.ZERO
  for i in route.size()-1:
   var nearest:=Geometry2D.get_closest_point_to_segment(old,route[i],route[i+1])
   if old.distance_squared_to(nearest)>=distance:continue
   distance=old.distance_squared_to(nearest)
   closest=nearest
   edge=(route[i+1]-route[i]).normalized().orthogonal()
  var limit:=1.32 if shrub else .89
  if distance>=limit*limit:continue
  var side:=1. if (old-closest).dot(edge)>=0. else -1.
  var width:=1.71 if shrub else 1.26
  var moved:=closest+edge*side*width
  if wild.in_lake_margin(moved,1.0) or Stream.sample(moved).x<.42:
   moved=closest-edge*side*width
  if wild.harbor_route_distance(moved,route)<limit:
   moved+=edge*(1. if (moved-closest).dot(edge)>0. else -1.)*.62
  if wild.in_lake_margin(moved,1.0) or Stream.sample(moved).x<.42:continue
  var above: float=prop.position.y-world.height_at(old.x,old.y)
  prop.position=world.ground_position(moved)+Vector3.UP*above
  for i in woodland.blockers.size():
   var blocker: Vector3=woodland.blockers[i]
   if Vector2(blocker.x,blocker.y).distance_squared_to(old)<.002:
    woodland.blockers[i]=Vector3(moved.x,moved.y,blocker.z)
  for row in world.placements:
   if row["asset"]==asset and row["point"].distance_squared_to(old)<.002:row["point"]=moved

# Lenticels stay on the imported trunk facets, even on a leaning birch.
# Build one small shared mesh; the thin tapered marks never wrap the whole stem.
func _birch_marks(bark: Mesh) -> ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var faces:=bark.get_faces()
 var count:=0
 for i in range(0,faces.size(),3):
  var a:=faces[i]
  var b:=faces[i+1]
  var c:=faces[i+2]
  # The straight lower bole is the band between the 0.6 and 1.8 m rings.
  var low:=minf(a.y,minf(b.y,c.y))
  var high:=maxf(a.y,maxf(b.y,c.y))
  if low<.55 or high>1.86 or high-low<1.08:continue
  if absf(a.y-b.y)>.1:
   if absf(a.y-c.y)<.1:
    var swap:=b;b=c;c=swap
   else:
    var swap:=a;a=c;c=swap
  var normal:=(b-a).cross(c-a).normalized()
  if normal.dot(a)<0.:normal=-normal
  var edge:=(a+b)*.5
  var level:=.26+.16*sin(count*2.17)
  var mid:=edge.lerp(c,level)+normal*.0025
  var span:=(b-a)*(.19+.11*cos(count*1.73))
  var lip:=(c-edge)*(.008 if count%4 else .018)
  for v: Vector3 in [mid-span,mid+lip,mid+span,mid+span,mid-lip*.7-span*.3,mid-span]:
   st.set_normal(normal)
   st.add_vertex(v)
  count+=1
 return st.commit() if count else null

func _batch_background() -> void:
 var kept: Array[Node3D]=[]
 for prop in background_props:
  if not is_instance_valid(prop) or not prop.is_inside_tree() or prop.has_meta("cleared_harbor") or prop.has_meta("ranch_building") or prop.has_meta("live_habitat"):continue
  var asset: String=prop.get_meta("source_asset","")
  if not asset.begins_with("shelter_") and asset not in ["windmill","stream_waterwheel","waterwheel_support"]:kept.append(prop)
 background_props=kept
 for node in world.get_children():
  if not node is Node3D or not node.has_meta("source_asset") or node.has_meta("cleared_harbor"):continue
  # F9 owns these props (e.g. the logs and hay north of the warehouse).
  # A static background batch would both hide them in F8 and free the originals.
  if node.has_meta("ranch_building") or node.has_meta("live_habitat") or String(node.get_meta("source_asset","")).begins_with("shelter_"):continue
  if String(node.get_meta("source_asset","")) in ["windmill","stream_waterwheel","waterwheel_support"]:
   background_dynamic.append(node);continue
  if (node.position.x< -16.5 or node.position.x>16.5 or node.position.z< -13.2 or node.position.z>13.2) and not background_props.has(node):background_props.append(node)
 background_layer=Node3D.new();background_layer.name="ValleyBackgroundLandscape";add_child(background_layer)
 var groups: Dictionary={}
 var marks: ArrayMesh
 for prop in background_props:
  var asset: String=prop.get_meta("source_asset","")
  var tree_group: String="ValleyTree_" if asset.begins_with("oak_") else ""
  if asset=="oak_1":
   var bark:=prop.find_child("*Birch_bark*",true,false) as MeshInstance3D
   if bark:
    if not marks:marks=_birch_marks(bark.mesh)
    if marks:
     var scar:=MeshInstance3D.new()
     scar.mesh=marks
     var pigment: StandardMaterial3D=world.material("BirchLenticels",Color("745c45"))
     pigment.cull_mode=BaseMaterial3D.CULL_DISABLED
     scar.material_override=pigment
     scar.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
     bark.add_child(scar)
  prop.set_meta("batchable",false)
  world._collect_static(prop,groups,tree_group)
 for key in groups:
  var tree_group := String(key).begins_with("ValleyTree_")
  for batch in world.static_mesh_batches(groups[key],tree_group):
   batch.reparent(background_layer,true)
   batch.name="ValleyLandscapeInstances"
   if tree_group:batch.set_meta("camera_tree",true)
 for prop in background_props:prop.get_parent().remove_child(prop);prop.queue_free()
 background_props.clear()

func _stream_fish() -> void:
 var source: Node3D=load("res://assets/environment/river_minnow.glb").instantiate()
 var mesh: Mesh=world._bake_mesh(source);source.free()
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=mesh;mm.instance_count=18
 stream_fish=MultiMeshInstance3D.new();stream_fish.name="StreamSwimmingFish";stream_fish.multimesh=mm
 stream_fish.material_override=world.fish_material;stream_fish.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(stream_fish)
 stream_school=preload("res://scripts/fish_school.gd").new()
 stream_school.setup(world,stream_fish,true)

func _update_stream_fish(time: float) -> void:
 if stream_school:stream_school.advance_to(time)

func _landscape() -> void:
 var rng:=RandomNumberGenerator.new();rng.seed=6192
 var rows: Array=Stream.data()["samples"]
 for i in range(5,rows.size()-12,9):
  var index:=clampi(i+rng.randi_range(-3,3),2,rows.size()-14)
  if [36,62,77,91,103].any(func(k):return absi(index-k)<5):continue
  var r: Dictionary=rows[index];var next: Dictionary=rows[index+1]
  var forward:=Vector2(next["x"]-r["x"],next["z"]-r["z"]).normalized()
  var bank:=Vector2(forward.y,-forward.x)
  for side in [-1,1]:
   if rng.randf()<.48:continue
   var p: Vector2=Vector2(r["x"],r["z"])+bank*(r["width"]+rng.randf_range(.20,.55))*side+forward*rng.randf_range(-.32,.32)
   if p.distance_to(Layout.MILL)<1.25:continue
   # The wilderness lake now covers the stream's upstream reach: keep its mouth
   # clear so the water reads as one continuous body.
   if preload("res://scripts/wilds_terrain.gd").in_lake(p):continue
   var rock: Node3D=world.model("rock_%d"%(i%3),world.ground_position(p)-Vector3(0,.065,0),rng.randf_range(.23,.47),rng.randf()*TAU)
   rock.scale*=Vector3(1.0,.64,1.0)
   if p.x< -16.5 or p.y< -13.2:background_props.append(rock)
   if rng.randf()<.48:
    for j in 2:
     var q: Vector2=p+forward*_rngless(i,j)*.35+bank*.16*side
     if not preload("res://scripts/compact_land.gd").contains(q):continue
     if preload("res://scripts/wilds_terrain.gd").in_lake(q):continue
     var pebble: Node3D=world.model("rock_%d"%(j%3),world.ground_position(q)-Vector3(0,.045,0),rng.randf_range(.10,.22),rng.randf()*TAU)
     pebble.scale.y*=.46
     if q.x< -16.5 or q.y< -13.2:background_props.append(pebble)
   if rng.randf()<.47:
    p+=bank*side*rng.randf_range(.34,.70)
    var shrub: Node3D=world.model("bush",world.ground_position(p)-Vector3(0,.035,0),rng.randf_range(.46,.90),rng.randf()*TAU)
    if p.x< -16.5 or p.y< -13.2:background_props.append(shrub)
 # Birch at the stream, a low window through the meadow, then a forked
 # coppice by the rabbit yard. Keep this order for the shared bank seed.
 # Root, original footprint, species, height, spread, direction of growth.
 var grove: Array=[
  [Vector2(-25.2,-21.8),.47,1,1.20,.94,Vector2(.10,.02)],
  [Vector2(-13.7,-21.6),.48,1,.90,.82,Vector2(-.09,-.03)],
  [Vector2(-22.0,-11.0),.69,2,1.18,.86,Vector2(.035,-.04)],
  [Vector2(-14.5,-13.5),.71,1,1.17,1.06,Vector2(-.09,.015)],
  [Vector2(-12.2,-17.8),.72,1,.88,.83,Vector2(.09,.02)],
  [Vector2(-8.6,-19.2),.83,1,1.04,.89,Vector2(.065,-.03)],
  [Vector2(4.3,-18.6),.75,1,.78,.76,Vector2(.125,.025)],
  [Vector2(9.5,-18.0),.83,2,.76,.81,Vector2(-.07,.045)],
  [Vector2(13.2,-15.25),.74,1,1.22,.91,Vector2(-.135,-.05)]]
 for row in grove:
  var tree: Node3D=world.model("oak_%d"%row[2],world.ground_position(row[0]),row[1],rng.randf()*TAU)
  Wilds.tree_habit(tree,row[3],row[4],row[5])
  background_props.append(tree)
 for p in [Vector2(-16.0,1.05),Vector2(-15.65,3.15),Vector2(-16.7,-.9),Vector2(-15.6,-2.8)]:
  p=_dry_bank(p)
  var tuft: Node3D=world.model("bush",world.ground_position(p),rng.randf_range(.34,.55),rng.randf()*TAU)
  if p.x< -16.5:background_props.append(tuft)
  var q:=_dry_bank(p+Vector2(.32,.14))
  var flowers: Node3D=world.model("flowers",world.ground_position(q),.30,rng.randf()*TAU)
  if q.x< -16.5 or q.y< -13.2:background_props.append(flowers)

func _rngless(i: int,j: int) -> float:return sin(i*1.7+j*2.3)

func _lamp(p: Vector3,role: String,energy: float,reach: float,scale_value: float=1.0,building: String="") -> void:
 var model: Node3D=world.model("night_lantern",p,scale_value)
 model.name="NightLantern_"+role
 var light:=OmniLight3D.new();light.name="WarmPool_"+role
 light.position=p+Vector3(0,.16*scale_value,0);light.light_color=Color("ffd596")
 light.omni_range=reach*(1.22 if "house" in role or "home" in role else 1.14)
 light.omni_attenuation=1.25;light.light_energy=0
 light.shadow_enabled=false;light.distance_fade_enabled=true;light.distance_fade_begin=54;light.distance_fade_length=20
 add_child(light);lanterns.append({"node":model,"light":light,"energy":energy,"role":role})
 world.buildings.track(building,model)
 world.buildings.track(building,light)

func _night_lanterns() -> void:
 for zone in Layout.ZONES:
  var d: Dictionary=Layout.ZONES[zone]
  if d["fence_height"]<=0:continue
  var r: Rect2=d["rect"]
  for corner in [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]:
   _lamp(world.ground_position(corner)+Vector3(0,d["fence_height"]-.008,0),zone+"_corner",.62,2.10,.75,zone)
 var field: Rect2=Layout.FARM_RECT
 for corner in [field.position,Vector2(field.end.x,field.position.y),field.end,Vector2(field.position.x,field.end.y)]:
  _lamp(world.ground_position(corner)+Vector3(0,.58,0),"field_corner",.52,1.95,.72,"farm")
 var stake_transforms: Array[Transform3D]=[]
 for p in [Vector2(-15.65,3.8),Vector2(-14.7,6.7),Vector2(-10.4,6.9),Vector2(-10.25,1.75),Vector2(-16.0,-.10)]:
  var bank:=_dry_bank(p)
  var base: Vector3=world.ground_position(bank)
  stake_transforms.append(Transform3D(Basis.from_scale(Vector3(.048,.73,.048)),base-Vector3(0,.03,0)))
  _lamp(base+Vector3(0,.70,0),"pond",.88,2.65,.86)
 world._instances(stake_transforms,world._timber_mesh(true),world._fence_material()).name="PondLanternStakes"
 for zone in Layout.SHELTERS:
  if zone=="mountain":continue
  var d: Dictionary=Layout.SHELTERS[zone];var p: Vector2=d["position"]+Vector2(d["width"]*.5-.13,d["depth"]+.10)
  var base: Vector3=world.shelter_nodes[zone].position
  var eave: float={"cattle":2.13,"sheep":2.18,"pigs":1.40,"poultry":1.62,"meadow":2.45,"rabbits":1.57}[zone]
  _lamp(Vector3(p.x,base.y+eave-.43,p.y),zone+"_house",.95,2.75,.80,zone)
 for type in ["cat","dog","duck"]:
  var d: Dictionary=Layout.DUCK_HOME if type=="duck" else Layout.PET_HOMES[type]
  var eave: float={"cat":1.18,"dog":1.37,"duck":1.35}[type]
  var p: Vector2=Layout.duck_world(Vector2(d.width*.5-.05,d.depth+.08)) if type=="duck" else d["position"]+Vector2(d["width"]*.5-.05,d["depth"]+.08)
  _lamp(Vector3(p.x,world.pet_home_nodes[type].position.y+eave-.30,p.y),type+"_home",.63,2.1,.58)
 glass=world._detail_materials["MAT_Lantern_glass"]

func _dry_bank(p: Vector2) -> Vector2:
 for i in 30:
  if _water_distance(p)>.28:break
  var e:=.045
  var gradient:=Vector2(_water_distance(p+Vector2(e,0))-_water_distance(p-Vector2(e,0)),_water_distance(p+Vector2(0,e))-_water_distance(p-Vector2(0,e)))
  p+=gradient.normalized()*.055
 return p

func _water_distance(p: Vector2) -> float:return minf(minf(Layout.pond_distance(p),Stream.sample(p).x),Stream.inlet_distance(p))

func tick(daylight: float,time: float,delta: float=0.0) -> void:
 for node in background_dynamic:
  node.visible=world.background_land.visible and (node.name!="Windmill" or world.homestead.visual_level("mill")>0)
 var residents: Node=world.get_parent().get("residents")
 if residents:
  for actor in residents.get_children():
   if actor.data["type"]=="goata":actor.visible=world.background_land.visible
 var night:=smoothstep(.05,.83,1.0-daylight)
 glass.set_shader_parameter("night_amount",night)
 for lamp in lanterns:lamp["light"].light_energy=lamp["energy"]*night
 stream_material.set_shader_parameter("breeze_time",time);stream_material.set_shader_parameter("daylight",daylight)
 stream_material.set_shader_parameter("island_mode",not world.background_land.visible)
 if turtles:turtles.advance_to(time)
 _update_stream_fish(time)
 valley_garden.tick(time)
 if valley_garden.wheel:valley_garden.wheel.visible=world.background_land.visible
 if valley_garden.wheel_support:valley_garden.wheel_support.visible=world.background_land.visible
 background_layer.visible=world.background_land.visible
 woodland.tick(daylight,time)
 wildlife.tick(delta)
