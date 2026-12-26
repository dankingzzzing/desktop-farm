extends Node3D

const Layout = preload("res://scripts/ranch_layout.gd")
const Stream = preload("res://scripts/valley_stream.gd")
const Wilds = preload("res://scripts/wilds_terrain.gd")
const Art = preload("res://scripts/art_direction.gd")
const RoadContract=preload("res://scripts/road_clearance.gd")
const RoadField=preload("res://scripts/farm_road_field.gd")
const POND := Layout.POND_CENTRE
const VIEW_TARGET = Layout.VIEW_TARGET
const VIEW_SIZE = Layout.VIEW_SIZE
const VIEW_YAW = Layout.VIEW_YAW
const VIEW_PITCH = Layout.VIEW_PITCH
const VIEW_FOV = Layout.VIEW_FOV
var service_roads: Node3D
var grass_material: ShaderMaterial
var forest_grass_material: ShaderMaterial
var forest_grass_contacts: RefCounted
var ground_material: ShaderMaterial
var water_material: ShaderMaterial
var container_water_material: ShaderMaterial
var lake_water_material: ShaderMaterial
var expansion_nodes: Array[Node3D]=[]
var fish_material: ShaderMaterial
var pond_fish: MultiMeshInstance3D
var pond_school: RefCounted
var pond_surface: MeshInstance3D
var _pond_plant_materials: Array[ShaderMaterial] = []
var window_material: ShaderMaterial
var camera: Camera3D
var sun: DirectionalLight3D
var moon_fill: DirectionalLight3D
var environment: Environment
var _sky_material: ShaderMaterial
var rotor: Node3D
var rain: GPUParticles3D
var plot_nodes: Array[Node3D] = []
var plot_stage: Array = []
var windows: Array[OmniLight3D] = []
var grass_chunks: Array[MultiMeshInstance3D] = []
var decoration_nodes: Dictionary = {}
var ground_root: Node3D
var _cache: Dictionary = {}
var _materials: Dictionary = {}
var _clock: float = 0.0
var _lighting_stamp:=Vector3(-1.,-1.,-1.)
var _cloud_cover: float = -1.0
var _land_animals: Array = []
var _wind_key: float = -1.0
var _wind_drift:=Vector2.ZERO
var _wind_force:=Vector2.ZERO
var _published_breeze:=Vector4.INF
var _forest_chunks: Array = []
var _grass_setting=""
var _obstacle_cache: Dictionary={}
var _detail_materials: Dictionary = {}
var _foliage_materials: Array[ShaderMaterial] = []
var _path_mask: Dictionary = {}
var path_material: ShaderMaterial
var background_land: MeshInstance3D
var grass_contacts: RefCounted
var facilities: Array[Dictionary] = []
var trough_levels: RefCounted
var _facility_pad_cells: Dictionary = {}
var ground_wear_texture: ImageTexture
var shelter_nodes: Dictionary = {}
var outpost_view: Node3D
var pet_home_nodes: Dictionary = {}
var path_curves: Array = []
var _public_road_field:Dictionary={}
var _field_road_field:Dictionary={}
var _field_road_signature: String=""
var _public_road_pickup:=true
var _road_fields_ready:=false
var _road_freight_active:=true
var garden: Node3D
var creek_crossing: Node3D
var gates: Node3D
var island_edges: Array[GeometryInstance3D] = []
var rain_shelters: Node3D
var details: Node3D
const GROUND_FIELD_BOUNDS:=Vector4(-22.0,-17.0,44.0,34.0)
# Outlet channel: the wilderness lake spills into the creek head. The groove is
# dug into the live height field, so the authored island mesh and the new wilds
# grid both follow it and the water has a real bed to run through.
const OUTLET_PATH:=[Vector2(-23.6,-27.0),Vector2(-22.8,-25.8),Vector2(-22.0,-24.9),Vector2(-21.3,-24.1)]
const OUTLET_FLOOR:=2.16
const OUTLET_HALF:=1.30
const OUTLET_FEATHER:=2.10
# Baked height delta for the expanded wilderness ring (see wilds_terrain.gd).
# Red/green carry a 16 bit offset height; it is exactly zero over the authored
# island so every existing placement keeps its original ground level.
const WILDS_BOUNDS:=Vector4(-60.0,-58.0,110.0,94.0)
const WILDS_RANGE:=46.0
const WILDS_OFFSET:=6.0
var _wilds_pixels:=PackedByteArray()
var _wilds_loaded:=false
var _wilds_width:=0
var _vegetation_rects: Array[Rect2]=[]
var _duck_water_previous: Dictionary={}
const DuckSlipway=preload("res://scripts/j19_duck_slipway.gd")
var duck_slipway:=DuckSlipway.new()
var duck_waterways: RefCounted
var placements: Array[Dictionary]=[]
var dressing_clearance: Array[Rect2]=[]
var dressing_obstacles: Array[Dictionary]=[]
var field_obstacles: Dictionary={}
var additions: RefCounted
var aquatic_obstacles: Array[Rect2]=[]
var basking_stones: Array[Dictionary]=[]
var kitchen: Node3D
var forge_workshop: Node3D
var lake_harbor: Node3D
var _plot_positions := PackedVector3Array()
var _facilities_by_zone: Dictionary = {}
var _grass_lod_tiles: Array[Dictionary]=[]
var _grass_lod_origin:=Vector3.ZERO
var _grass_lod_view:=Vector3.ZERO
var _grass_lod_scale:=-1.
var _grass_lod_ortho:=false
var _distant_grass := false
var apiary: Node3D
var homestead: Node3D
var pickup_model: Node3D
var pickup_parking := Vector3.ZERO
var pickup_uses_street:=true
var pickup_street_issue:=""
var _miniature:=false
var desktop_pasture_ground:MeshInstance3D
var home_pickup_shelter:Node3D
var _mini_bay_free:=true
var _pickup_sample:=-1.
var _pickup_eta:=0.
var rabbit_enclosure: Node3D
var nests: Node3D
var shrub_obstacles: Array[Rect2]=[]
var shrub_cells: Dictionary={}
var fishing_exclusions: Array[Rect2]=[]
var buildings=preload("res://scripts/ranch_buildings.gd").new()

# An aquatic caller can pass the exact samples already used for clearance.
# Never quantize coordinates: the inlet, pond and stream overlap at the edge.
func height_at(x: float,z: float,channel: Vector2=Vector2.INF,pond_distance: float=INF) -> float:
 var at:=Vector2(x,z)
 if pond_distance==INF:pond_distance=Layout.pond_distance(at)
 var value:=0.
 # Inside the pond, bed weight is exactly 1. In the channel, the bank
 # weight on the original terrain is zero. Keep all later modifiers.
 if pond_distance>0.:
  if channel==Vector2.INF:channel=Stream.sample(at)
  if channel.x>Stream.BANK_BLEND_START:
   value=_unleveled_height(x,z,pond_distance)
   for pad in _facility_pad_cells.get(Vector2i(floori(x/2.0),floori(z/2.0)),[]):
    var point: Vector2 = pad["position"]
    var half: Vector2 = pad["half"]
    var distance := maxf(absf(x-point.x)/half.x,absf(z-point.y)/half.y)
    if distance < 1.5:value = lerpf(pad["height"],value,smoothstep(1.0,1.5,distance))
  value=Stream.ground_level(at,value,channel)
 if pond_distance<.65:
  var bed:=lerpf(-.84,-.205,smoothstep(-1.30,0.0,pond_distance))
  value=lerpf(bed,value,smoothstep(0.0,.65,pond_distance))
 value=Stream.inlet_ground(at,value)
 var mill_distance:=Vector2(x-Layout.MILL.x,z-Layout.MILL.y).length()
 if mill_distance<4.0:
  var distance_to_creek:=channel.x if channel!=Vector2.INF else Stream.sample(at).x
  var hill: float=(1.-smoothstep(.88,4.0,mill_distance))*smoothstep(.10,.75,distance_to_creek)
  value=lerpf(value,maxf(value,5.25),hill)
 var expansion:=wilds_lift(x,z)
 if z<-43.0:
  expansion+=5.5*exp(-pow((x-10.5)/15.0,2.)-pow((z+53.0)/6.0,2.))*(1.-smoothstep(-48.,-43.,z))
 value=_outlet_channel(x,z,value)+expansion
 return Wilds.shape_bed(at,value)

func _outlet_channel(x: float,z: float,current: float) -> float:
 # Cheap bounds first: this runs inside height_at(), which the terrain, grass and
 # prop passes call hundreds of thousands of times while the world is built.
 if x < -26.0 or x > -19.0 or z < -29.5 or z > -22.0:return current
 var best := 1e9
 for i in OUTLET_PATH.size()-1:
  var a: Vector2 = OUTLET_PATH[i];var b: Vector2 = OUTLET_PATH[i+1]
  var span := b-a
  var t := clampf((Vector2(x,z)-a).dot(span)/maxf(span.length_squared(),.0001),0.,1.)
  best = minf(best,Vector2(x,z).distance_to(a+span*t))
 if best > OUTLET_HALF+OUTLET_FEATHER:return current
 var carve := 1.-smoothstep(OUTLET_HALF,OUTLET_HALF+OUTLET_FEATHER,best)
 return lerpf(current,minf(current,OUTLET_FLOOR),carve)

func wilds_lift(x: float,z: float) -> float:
 if not _wilds_loaded:
  _wilds_loaded=true
  var texture: Texture2D=load("res://assets/terrain/wilds_lift.png")
  var image: Image=texture.get_image()
  image.convert(Image.FORMAT_RGB8)
  _wilds_width=image.get_width();_wilds_pixels=image.get_data()
 if x<WILDS_BOUNDS.x or z<WILDS_BOUNDS.y or x>WILDS_BOUNDS.x+WILDS_BOUNDS.z or z>WILDS_BOUNDS.y+WILDS_BOUNDS.w:return 0.
 var uvx: float=(x-WILDS_BOUNDS.x)/WILDS_BOUNDS.z*_wilds_width-.5
 var uvy: float=(z-WILDS_BOUNDS.y)/WILDS_BOUNDS.w*_wilds_width-.5
 var ix:=clampi(floori(uvx),0,_wilds_width-2);var iy:=clampi(floori(uvy),0,_wilds_width-2)
 var fx:=clampf(uvx-ix,0.,1.);var fy:=clampf(uvy-iy,0.,1.)
 var a:=_wilds_texel(ix,iy);var b:=_wilds_texel(ix+1,iy)
 var c:=_wilds_texel(ix,iy+1);var d:=_wilds_texel(ix+1,iy+1)
 return lerpf(lerpf(a,b,fx),lerpf(c,d,fx),fy)

func _wilds_texel(x: int,y: int) -> float:
 var i: int=(y*_wilds_width+x)*3
 return (_wilds_pixels[i]*256.0+_wilds_pixels[i+1])/65535.0*WILDS_RANGE-WILDS_OFFSET

func _prepare_facility_pads() -> void:
 _register_ground_pad(Layout.WAREHOUSE+Vector2(0,1.55),Vector2(2.55,1.90))
 _register_ground_pad(Layout.PICKUP,Layout.PICKUP_HALF-Vector2(.13,.14))
 _register_ground_pad(Layout.FORGE_PAD_CENTER,Layout.FORGE_PAD,_unleveled_height(Layout.FORGE_CENTER.x,Layout.FORGE_CENTER.y))
 _register_ground_pad(Layout.FORGE_GALLERY_BOUNDS.get_center(),Layout.FORGE_GALLERY_BOUNDS.size*.5+Vector2(.08,.08),_unleveled_height(Layout.FORGE_CENTER.x,Layout.FORGE_CENTER.y))
 var homestead_level := _unleveled_height(Layout.HOUSE.x,Layout.HOUSE.y)
 _register_ground_pad(Layout.HOUSE+Vector2(0,.25)*Layout.HOUSE_SCALE,Vector2(2.16,2.30)*Layout.HOUSE_SCALE,homestead_level)
 var kitchen_site:=preload("res://scripts/j19_homestead_plan.gd").KITCHEN
 _register_ground_pad(kitchen_site+Vector2(-.27,0.),Vector2(2.33,2.60),_unleveled_height(kitchen_site.x,kitchen_site.y))
 for facility in Layout.facilities():
  if facility["zone"]=="pond":continue
  var p: Vector2 = facility["position"]
  var half: Vector2 = facility["half"]
  _register_ground_pad(p,half,homestead_level if facility["zone"]=="companions" else INF)
 for zone in Layout.SHELTERS:
  var data: Dictionary = Layout.SHELTERS[zone]
  var anchor: Vector2 = data["position"]
  _register_ground_pad(anchor+Vector2(0,data["depth"]*.5),Vector2(data.get("pad_width",data["width"])*.5+.20,data["depth"]*.5+.25))
 for id in Layout.OUTPOSTS:
  var pad:=Layout.outpost_shelter(id)
  _register_ground_pad(pad.get_center(),pad.size*.5+Vector2(.14,.20))
 for data in Layout.PET_HOMES.values():
  _register_ground_pad(Vector2(data["position"])+Vector2(0,data["depth"]*.5),Vector2(data["width"]*.5+.45,data["depth"]*.5+.40),homestead_level)
 _register_ground_pad(Layout.duck_world(Vector2(0,Layout.DUCK_HOME.depth*.5)),Vector2(Layout.DUCK_HOME.depth*.5+.20,Layout.DUCK_HOME.width*.5+.18))
 for i in Layout.MAX_PLOTS:_register_ground_pad(Layout.plot_center(i),Vector2(.98,1.03))
 # The bank platform takes precedence over the neighbouring barn's terrain falloff.
 for facility in Layout.facilities():
  if facility["zone"]=="pond":_register_ground_pad(facility["position"],facility["half"])

func _register_ground_pad(p: Vector2,half: Vector2,pad_height: float = INF) -> void:
 var pad := {"position":p,"half":half,"height":_unleveled_height(p.x,p.y) if pad_height==INF else pad_height}
 for z in range(floori((p.y-half.y*1.5)/2.0),floori((p.y+half.y*1.5)/2.0)+1):
  for x in range(floori((p.x-half.x*1.5)/2.0),floori((p.x+half.x*1.5)/2.0)+1):
   var cell := Vector2i(x,z)
   if not _facility_pad_cells.has(cell):_facility_pad_cells[cell] = []
   _facility_pad_cells[cell].append(pad)

func _prepare_ground_wear() -> void:
 var areas: Array[Dictionary] = []
 _vegetation_rects.clear()
 _vegetation_rects.append_array(dressing_clearance)
 for facility in Layout.facilities():
  areas.append({"position":facility["position"],"half":Vector2(facility["half"])+Vector2(.22,.18)})
  _vegetation_rects.append(Rect2(Vector2(facility["position"])-Vector2(facility["half"]),Vector2(facility["half"])*2).grow(.06))
 for zone in Layout.SHELTERS:
  var data: Dictionary = Layout.SHELTERS[zone]
  areas.append({"position":Vector2(data["position"])+Vector2(0,data["depth"]*.5),"half":Vector2(data["width"]*.58,data["depth"]*.74)})
  _vegetation_rects.append(Rect2(Vector2(data["position"])-Vector2(data["width"]*.5+.05,.08),Vector2(data["width"]+.10,data["depth"]+.68)))
 var coop: Dictionary=Layout.SHELTERS["poultry"]
 _vegetation_rects.append(Rect2(Vector2(coop["position"])+Vector2(-.95,coop["depth"]-.05),Vector2(1.90,1.35)))
 for home in Layout.PET_HOMES.values():
  _vegetation_rects.append(Rect2(Vector2(home["position"])-Vector2(home["width"]*.5+.08,.08),Vector2(home["width"]+.16,home["depth"]+.48)))
 _vegetation_rects.append(Layout.duck_rect(Rect2(-1.84,-.12,3.68,Layout.DUCK_HOME.ramp_end+.30)))
 _vegetation_rects.append(Rect2(Layout.HOUSE-Vector2(2.18,1.93)*Layout.HOUSE_SCALE,Vector2(4.36,4.55)*Layout.HOUSE_SCALE))
 _vegetation_rects.append(Rect2(Layout.MILL-Vector2(.93,.93),Vector2(1.86,1.86)))
 _vegetation_rects.append(Rect2(Layout.WAREHOUSE-Vector2(2.55,.18),Vector2(5.10,3.98)))
 _vegetation_rects.append(Rect2(POND.x-.95,7.60,1.90,1.65))
 # Mutable field envelopes are rendered from actual F9 positions, not
 # permanently erased from the original landscape.
 _vegetation_rects.append(Rect2(Layout.PICKUP-Vector2(.95,1.70),Vector2(1.90,3.40)))
 for node in get_children():
  if node is Node3D and (String(node.get_meta("source_asset","")).begins_with("rock_") or String(node.get_meta("source_asset","")) in ["ranch_barrel","farm_crate","garden_cart","bench","forest_log","forest_stump"]):
   var box:=_geometry_bounds(node)
   _vegetation_rects.append(Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z)).grow(.14))
 var cache_key="ground_wear/"+var_to_str([areas,_vegetation_rects,GROUND_FIELD_BOUNDS])
 var cached=preload("res://scripts/startup_cache.gd").image(cache_key)
 if cached!=null:
  ground_wear_texture=ImageTexture.create_from_image(cached)
  ground_material.set_shader_parameter("ground_wear",ground_wear_texture)
  return
 var cell_size:=2.0
 var wear_cells: Dictionary={}
 var clearance_cells: Dictionary={}
 for area in areas:
  var extent: Vector2=area["half"]*1.5
  _index_wear(wear_cells,Rect2(area["position"]-extent,extent*2.),area,cell_size)
 for rectangle in _vegetation_rects:
  _index_wear(clearance_cells,rectangle.grow(.28),rectangle,cell_size)
 var resolution:=512
 var pixels := PackedByteArray()
 pixels.resize(resolution*resolution*4)
 for z in resolution:
  for x in resolution:
   var p := Vector2(GROUND_FIELD_BOUNDS.x+(x+.5)/resolution*GROUND_FIELD_BOUNDS.z,GROUND_FIELD_BOUNDS.y+(z+.5)/resolution*GROUND_FIELD_BOUNDS.w)
   var cell:=Vector2i(floori(p.x/cell_size),floori(p.y/cell_size))
   var weight := 0.0
   for area in wear_cells.get(cell,[]):
    var offset: Vector2=p-Vector2(area["position"])
    var half: Vector2=area["half"]
    if absf(offset.x)>half.x*1.5 or absf(offset.y)>half.y*1.5:continue
    var q: Vector2=(p-Vector2(area["position"])).abs()/Vector2(area["half"])
    var distance:=maxf(q.x,q.y)+.065*sin(p.x*7.1+p.y*4.3)+.035*sin(p.y*12.7-p.x*5.6)
    weight = maxf(weight,1.0-smoothstep(.55,1.18,distance))
   var clearance:=1.0
   for rectangle in clearance_cells.get(cell,[]):
    if not rectangle.grow(.28).has_point(p):continue
    var q: Vector2=(p-rectangle.get_center()).abs()-rectangle.size*.5
    var distance:=q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.0)
    clearance=minf(clearance,smoothstep(.025,.22,distance))
   clearance*=smoothstep(.06,.30,Layout.pond_distance(p))
   var index := (z*resolution+x)*4
   pixels[index] = roundi(weight*255)
   pixels[index+1] = roundi(pig_mud_weight(p.x,p.y)*255)
   pixels[index+2] = roundi(chicken_sand_weight(p.x,p.y)*255)
   pixels[index+3] = roundi(clearance*255)
 var image := Image.create_from_data(resolution,resolution,false,Image.FORMAT_RGBA8,pixels)
 preload("res://scripts/startup_cache.gd").store_image(cache_key,image)
 ground_wear_texture = ImageTexture.create_from_image(image)
 ground_material.set_shader_parameter("ground_wear",ground_wear_texture)

func _index_wear(grid: Dictionary,bounds: Rect2,value: Variant,cell_size: float) -> void:
 for z in range(floori(bounds.position.y/cell_size),floori(bounds.end.y/cell_size)+1):
  for x in range(floori(bounds.position.x/cell_size),floori(bounds.end.x/cell_size)+1):
   var cell:=Vector2i(x,z)
   if not grid.has(cell):grid[cell]=[]
   grid[cell].append(value)

func _geometry_bounds(node: Node3D) -> AABB:
 var result:=AABB()
 var first:=true
 if node is MeshInstance3D:
  result=node.global_transform*node.mesh.get_aabb();first=false
 for child in node.get_children():
  if not child is Node3D:continue
  var box:=_geometry_bounds(child)
  if box.size.length_squared()<.00001:continue
  result=box if first else result.merge(box);first=false
 return result

func pig_mud_weight(x: float,z: float) -> float:
 var distance := Vector2((x-1.65)/.79,(z+3.55)/.89).length()
 distance *= 1.0+.035*sin(x*4.1-z*3.0)
 return 1.0-smoothstep(.80,1.12,distance)

func chicken_sand_weight(x: float,z: float) -> float:
 var distance := Vector2((x-2.75)/1.18,(z-3.75)/.85).length()
 distance *= 1.0+.11*sin(x*4.3+z*3.7)+.06*sin(x*8.7-z*6.2)
 return 1.0-smoothstep(.80,1.01,distance)

func _unleveled_height(x: float,z: float,pond_distance: float=INF) -> float:
 # Wide, shallow folds remain readable from the low camera without steep slopes.
 var base := sin(x*.23+z*.12)*.19 + cos(z*.34-x*.09)*.14
 base+=Stream.valley_hills(Vector2(x,z))
 for ledge in [Vector4(-16.4,-18.50,.80,.35),Vector4(-17.0,-19.25,.70,.24),Vector4(-15.5,-18.9,.60,.20)]:
  var ledge_distance: float=Vector2(x-ledge.x,z-ledge.y).length()/ledge.z
  if ledge_distance<1.8:base+=exp(-pow(ledge_distance,4.0))*ledge.w
 base += exp(-pow((x+4.8)/4.4,2)-pow((z-2.5)/3.8,2))*.44
 base += exp(-pow((x-5.0)/4.5,2)-pow((z+3.1)/4.3,2))*.38
 base += exp(-pow((x+10.0)/5.0,2)-pow((z+6.5)/4.4,2))*.65
 base += exp(-pow((x-1.5)/6.0,2)-pow((z-10.0)/3.7,2))*.27
 base += exp(-pow((z+24.0)/10.0,2))*2.8
 var house_pad := Vector2((x-Layout.HOUSE.x)/(2.3*Layout.HOUSE_SCALE/.9),(z-Layout.HOUSE.y)/(2.2*Layout.HOUSE_SCALE/.9)).length()
 base = lerpf(.16,base,smoothstep(.95,1.8,house_pad))
 var mill_pad := Vector2(x-Layout.MILL.x,z-Layout.MILL.y).length()
 base = lerpf(4.46,base,smoothstep(1.12,2.15,mill_pad))
 var r := Layout.pond_distance(Vector2(x,z)) if pond_distance==INF else pond_distance
 base *= smoothstep(-1.0,.90,r)
 base -= (1.0-smoothstep(-.80,.36,r))*.52
 return base

func meadow_normal(x: float,z: float) -> Vector3:
 var e := .05
 return Vector3(height_at(x-e,z)-height_at(x+e,z),2.0*e,height_at(x,z-e)-height_at(x,z+e)).normalized()

var _layout_preflight_ready:=false
var build_completed:=false

# Pure scene-free validation before any mesh/animal/interaction is constructed.
func prepare_layout_preflight()->String:
 if not Farm.layout_migration_error.is_empty():return Farm.layout_migration_error
 if _layout_preflight_ready:return ""
 buildings.setup(self)
 _prepare_facility_pads()
 if Farm.layout_migration_pending:
  var migration=preload("res://scripts/j15_layout_migration.gd")
  var plan:Dictionary=migration.inspect(Farm.progress_data)
  if not plan.ok:
   Farm.reject_layout_migration(plan.reason)
   return plan.reason
  if plan.get("needs_ground",false):
   var target:Vector2=plan.farm_shift
   # Keep the uniform player XZ shift of this surveyed square of beds. Fit
   # EACH parcel to its actual terrain; never transfer the home's old Y.
   for id:String in migration.FIELD_OWNERS:
    var area:Rect2=migration.field_support(id)
    area.position+=target
    var grounded:Dictionary=buildings._check_ground(id,area,target,0)
    if grounded.has("error"):
     var reason:="旧田区位移无法在新地形安全落地（%s）：%s"%[buildings.sites[id].title,grounded.error]
     Farm.reject_layout_migration(reason)
     return reason
    var shift:Vector3=grounded.shift
    plan.offsets[id]=[shift.x,shift.y,shift.z]
  Farm.layout_migration_plan=plan
 _layout_preflight_ready=true
 return ""

func build(paced:bool=false)->void:
 build_completed=false
 var layout_error:=prepare_layout_preflight()
 if not layout_error.is_empty():
  push_error(layout_error)
  return
 duck_waterways=preload("res://scripts/duck_waterways.gd").new();duck_waterways.setup(self)
 var stamp:=Time.get_ticks_msec()
 var profile:bool="--profile-startup" in OS.get_cmdline_user_args() or bool(get_tree().get_meta("j15_phase_smoke",false))
 var rng := RandomNumberGenerator.new()
 rng.seed = 20261020
 water_material = ShaderMaterial.new()
 water_material.shader = load("res://shaders/water.gdshader")
 water_material.set_shader_parameter("water_flow",load("res://assets/terrain/water_flow.png"))
 water_material.set_shader_parameter("pond_distance",load("res://assets/terrain/pond_distance.png"))
 water_material.set_shader_parameter("stream_field",load("res://assets/terrain/stream_field.png"))
 water_material.set_shader_parameter("inlet_field",load("res://assets/terrain/inlet_field.png"))
 container_water_material = water_material.duplicate()
 container_water_material.set_shader_parameter("container_mode",1.0)
 # The wilderness lake shares the water shader but reads clearer and bluer so
 # the shallow bed stays visible, like the alpine lakes it is modelled on.
 lake_water_material = ShaderMaterial.new()
 lake_water_material.shader=preload("res://shaders/lake_water.gdshader")
 lake_water_material.set_shader_parameter("water_flow",water_material.get_shader_parameter("water_flow"))
 ground_root = Node3D.new()
 ground_root.name = "Meadow"
 add_child(ground_root)
 _lighting()
 _refresh_road_layout(true)
 _terrain()
 if profile:print("STARTUP _terrain() ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 _paths()
 _road_verges()
 _structures()
 homestead=preload("res://scripts/homestead_sites.gd").new()
 add_child(homestead)
 homestead.reserve(self)
 var field_landmarks=preload("res://scripts/field_service_landmarks.gd").new()
 add_child(field_landmarks)
 field_landmarks.setup(self)
 if profile:print("STARTUP _structures() ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 rain_shelters = load("res://scripts/rain_shelters.gd").new()
 add_child(rain_shelters)
 rain_shelters.setup(self)
 _warm_windows()
 _fences()
 gates = load("res://scripts/ranch_gates.gd").new()
 add_child(gates)
 gates.setup(self)
 _vegetation(rng)
 if profile:print("STARTUP _vegetation(rng) ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 _pond(rng)
 _plots()
 if profile:print("STARTUP _plots() ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 details=load("res://scripts/ranch_details.gd").new();add_child(details)
 await details.setup(self,paced)
 if profile:print("STARTUP ranch_details ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 trough_levels=preload("res://scripts/trough_levels.gd").new();trough_levels.setup(self)
 _prepare_ground_wear()
 if profile:print("STARTUP _prepare_ground_wear() ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 _grass(rng)
 if profile:print("STARTUP _grass(rng) ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 var previous_children:=get_children()
 var previous_ground:=ground_root.get_children()
 Wilds.build(self)
 if profile:print("STARTUP Wilds.build(self) ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 Wilds.dress(self,rng)
 lake_harbor=preload("res://scripts/lake_harbor.gd").new()
 add_child(lake_harbor)
 lake_harbor.setup(self)
 homestead.setup()
 expansion_nodes.append(lake_harbor.boat)
 _index_field_obstacles()
 for node in get_children():
  if node is Node3D and node not in previous_children and not node.has_meta("cleared_harbor"):expansion_nodes.append(node)
 for node in ground_root.get_children():
  if node is Node3D and node not in previous_ground and node!=desktop_pasture_ground and node!=creek_crossing:expansion_nodes.append(node)
 var plinth:=get_node_or_null("WindmillStoneFooting") as Node3D
 if plinth:expansion_nodes.append(plinth)
 if profile:print("STARTUP Wilds.dress(self,rng) ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 if paced:await get_tree().process_frame
 _rain()
 _decorations()
 update_state()
 buildings.prepare_obstacles()
 buildings.restore()
 creek_crossing.refresh_after_layout()
 _resolve_pickup_site()
 var living_courts=preload("res://scripts/homestead_living_courts.gd").new();add_child(living_courts);living_courts.build(self)
 service_roads=preload("res://scripts/farm_service_roads.gd").new();add_child(service_roads);service_roads.build(self)
 _refresh_road_layout()
 home_pickup_shelter=preload("res://scripts/home_pickup_shelter.gd").new();add_child(home_pickup_shelter);home_pickup_shelter.build(self)
 if home_pickup_shelter.installed:expansion_nodes.append(home_pickup_shelter)
 batch_static()
 if profile:print("STARTUP batch_static() ",Time.get_ticks_msec()-stamp," ms")
 stamp=Time.get_ticks_msec()
 # Every required owning subsystem must exist before the caller may create
 # residents, interaction controls or commit the in-memory migration marker.
 build_completed=is_instance_valid(kitchen) and is_instance_valid(homestead) and is_instance_valid(forge_workshop) and is_instance_valid(gates) and is_instance_valid(service_roads) and is_instance_valid(home_pickup_shelter) and is_instance_valid(creek_crossing) and is_instance_valid(desktop_pasture_ground)
 # A migrated world must preserve the actual continuous crossing before
 # the write hold can release. Existing current-version property conflicts
 # still preserve their property and remain recoverable through F9.
 if Farm.layout_migration_pending and not creek_crossing.owner_clear:build_completed=false
 if not build_completed:push_error("J17 world assembly or protected bridge incomplete")

func material(key: String,color: Color,roughness: float = 0.9) -> StandardMaterial3D:
 if _materials.has(key):return _materials[key]
 var m := StandardMaterial3D.new()
 m.albedo_color = color
 m.roughness = roughness
 _materials[key] = m
 return m

func model(path: String,pos: Vector3,scale_value: float = 1.0,yaw: float = 0.0,parent: Node = null) -> Node3D:
 var full := "res://assets/environment/%s.glb" % path
 if not _cache.has(full):_cache[full] = load(full)
 var node: Node3D = _cache[full].instantiate()
 (self if parent == null else parent).add_child(node)
 node.position = pos
 node.scale = Vector3.ONE * scale_value
 node.rotation.y = yaw
 # Screen native, static bank dressing against the oriented deck, before mesh
 # batching. Never move planted beds, trees, wildlife, or player-owned items.
 var xz:=Vector2(pos.x,pos.z)
 if parent==null and preload("res://scripts/j10_creek_verge.gd").nearby(xz) and path in ["bank_reeds","woodland_fern","woodland_flowers","flowers","field_weed","leaf_litter","woodland_grass","forest_mushrooms"]:
  var landing:Vector2=preload("res://scripts/j10_creek_verge.gd").bank_landing(xz,_geometry_bounds(node))
  if landing!=xz:
   pos=Vector3(landing.x,height_at(landing.x,landing.y)+(pos.y-height_at(xz.x,xz.y)),landing.y);node.position=pos
 node.set_meta("source_asset",path)
 placements.append({"asset":path,"point":Vector2(pos.x,pos.z)})
 _adapt_materials(node,path in ["lotus_cluster","stream_starwort","stream_ribbon_grass"])
 node.set_meta("batchable",path in ["oak_0","oak_1","oak_2","flowers","bush","rock_0","rock_1","rock_2","pen_wall_pigs","pen_hurdle_sheep","pen_mesh_poultry","lotus_cluster","feeder_poultry","drinker_poultry","bowl_feed","bowl_water","night_lantern","forest_log","forest_stump","forest_mushrooms","woodland_fern","woodland_flowers","leaf_litter","flowerbed_edge"] and parent == null)
 return node

func _adapt_materials(node: Node,pond_plant: bool = false) -> void:
 if node is MeshInstance3D:
  for surface in node.mesh.get_surface_count():
   var source: Material = node.mesh.surface_get_material(surface)
   if not source is StandardMaterial3D:continue
   var label: String = source.resource_name
   if label=="MAT_Lantern_glass":
    if not _detail_materials.has(label):
     var lamp_glass:=ShaderMaterial.new();lamp_glass.shader=load("res://shaders/lantern_glass.gdshader")
     _detail_materials[label]=lamp_glass
    node.set_surface_override_material(surface,_detail_materials[label]);continue
   if pond_plant:
    var key := "pond_plant_"+label
    if not _detail_materials.has(key):
     var plant := ShaderMaterial.new()
     plant.shader = load("res://shaders/pond_plant.gdshader")
     plant.set_shader_parameter("base_color",source.albedo_color)
     _detail_materials[key] = plant
     _pond_plant_materials.append(plant)
    node.set_surface_override_material(surface,_detail_materials[key])
    continue
   if "water" in label.to_lower():
    node.set_surface_override_material(surface,container_water_material)
    continue
   if "MAT_Wire_iron" in label:node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   if "Window" in label:continue
   var cache_key: String=label+"_"+source.albedo_color.to_html() if label.begins_with("MAT_Ripe_wild_berries") else label
   if not _detail_materials.has(cache_key):
    var shader := ShaderMaterial.new()
    var lower := label.to_lower()
    var foliage := "green" in lower or "leaf" in lower
    shader.shader = load("res://shaders/foliage.gdshader" if foliage else ("res://shaders/roof_cutaway.gdshader" if "terracotta" in lower or "sage_roof" in lower or "thatch" in lower else "res://shaders/surface_detail.gdshader"))
    shader.resource_name = label
    var albedo: Color = source.albedo_color
    if not foliage:
     # Shared, restrained material families connect the cottage and farm buildings.
     if "oak" in lower or "wood" in lower:albedo=Art.family_color("oak",2) if "fresh" in lower else Art.family_color("oak",1)
     if "endgrain" in lower:albedo=Art.family_color("end_grain",1)
     if "terracotta" in lower:albedo=Color("b36e4e") if "light" in lower else (Color("95543b") if "old" in lower else Color("a85f43"))
     if "sage_roof" in lower:albedo=Color("74866a")
     if "plaster" in lower:albedo=Color("ded4b4")
     if "limestone" in lower:albedo=Art.family_color("stone",2)
     if "bark" in lower:albedo=Art.BARK_LIGHT if "birch" in lower else Art.BARK
    if foliage:
     albedo = Art.leaves(lower) if "crown" in lower else (Color("6a8a58") if "sunlit" in lower else Color("608154"))
    shader.set_shader_parameter("base_color",albedo)
    if foliage:
     var leaf_mesh := "mat_leaf" in lower
     shader.set_shader_parameter("normal_softness",.40 if "crown" in lower else (.38 if leaf_mesh else .42))
     shader.set_shader_parameter("individual_leaves",leaf_mesh)
     shader.set_shader_parameter("landscape_edge",load("res://assets/terrain/compact_land_field.png"))
     shader.set_shader_parameter("clip_ground_scatter","fallen" in lower or "litter" in lower)
     _foliage_materials.append(shader)
    else:
     var kind := 0
     if "oak" in lower or "wood" in lower or "grain" in lower:kind = 1
     if "terracotta" in lower or "sage_roof" in lower:kind = 2
     if "bark" in lower:kind = 3
     if "plaster" in lower or "limestone" in lower:kind = 4
     if "stored_hay" in lower or "thatch" in lower:kind = 5
     if "wet_mud" in lower:kind = 6
     shader.set_shader_parameter("surface_kind",kind)
     shader.set_shader_parameter("has_painted_uv","_painted" in lower)
     shader.set_shader_parameter("roughness_value",Art.roughness(kind,source.roughness))
     shader.set_shader_parameter("detail_strength",.0045 if kind==3 else (.0022 if kind==1 else .0018))
    _detail_materials[cache_key] = shader
   node.set_surface_override_material(surface,_detail_materials[cache_key])
 for child in node.get_children():_adapt_materials(child,pond_plant)

func adapt_animal_materials(node: Node,type: String,variant: String="") -> void:
 if node is MeshInstance3D:
  if variant in ["honey","slate","pied","moon"] or type in ["sheep","alpaca"]:node.mesh=preload("res://scripts/coat_geometry.gd").prepare(node.mesh)
  for surface in node.mesh.get_surface_count():
   var source: Material = node.mesh.surface_get_material(surface)
   if not source is StandardMaterial3D:continue
   var key := "coat_"+type+"_"+variant+"_"+str(surface)
   if not _detail_materials.has(key):
    var shader := ShaderMaterial.new()
    shader.shader = load("res://shaders/animal_coat.gdshader")
    var texture: Texture2D=source.albedo_texture
    var alternate: String="res://assets/animals/coats/%s_%s.png"%[type,variant]
    if variant!="" and variant not in ["honey","slate","pied","moon"] and ResourceLoader.exists(alternate):texture=load(alternate)
    shader.set_shader_parameter("coat_texture",texture)
    shader.set_shader_parameter("has_coat_texture",texture != null)
    shader.set_shader_parameter("coat_color",source.albedo_color)
    shader.set_shader_parameter("patterned_coat",variant in ["honey","slate","pied","moon"])
    shader.set_shader_parameter("bird_coat",type in ["chicken","chick","duck"])
    shader.set_shader_parameter("chicken_coat",type=="chicken")
    shader.set_shader_parameter("coat_roughness",.97 if type in ["sheep","alpaca","goata"] else (.92 if type == "pig" else .95))
    var eyes: Array=preload("res://scripts/rest_presentation.gd").EYES.get(type,[])
    if eyes.size()==2:
     shader.set_shader_parameter("eye_left",eyes[0]);shader.set_shader_parameter("eye_right",eyes[1])
     shader.set_shader_parameter("sideways_eyes",type=="dog")
     shader.set_shader_parameter("turned_eyes",type=="duck")
    _detail_materials[key] = shader
   node.set_surface_override_material(surface,_detail_materials[key])
 for child in node.get_children():adapt_animal_materials(child,type,variant)

func _index_field_obstacles() -> void:
 for prop in get_children():
  if not (prop is Node3D and prop.visible) or prop.has_meta("ranch_building"):continue
  var asset:=String(prop.get_meta("source_asset",""))
  var tree:=asset.begins_with("oak_")
  if not tree and not asset.begins_with("rock_") and asset not in ["forest_log","forest_stump","ranch_barrel","farm_crate","garden_cart","bench"]:continue
  var bounds:=_geometry_bounds(prop)
  if bounds.size.length_squared()<.002:continue
  var center:=Vector2(prop.position.x,prop.position.z)
  var top:=bounds.end.y-height_at(center.x,center.y)
  var half: Vector2=Vector2(.19,.19)*prop.scale.x
  if not tree:
   center=Vector2(bounds.get_center().x,bounds.get_center().z)
   half=Vector2(bounds.size.x,bounds.size.z)*.40
  var footprint:=Rect2(center-half,half*2.)
  _index_wear(field_obstacles,footprint.grow(.35),{"rect":footprint,"height":top,"top_y":bounds.end.y,"tree":tree},2.)

func batch_static() -> Dictionary:
 var groups: Dictionary = {}
 for c in get_children():
  if c is Node3D and c.get_meta("batchable",false):
   var bucket=""
   if c in expansion_nodes:
    bucket="wilds"
   if String(c.get_meta("source_asset","")).begins_with("oak_"):bucket+="_camera_tree_"
   _collect_static(c,groups,bucket)
 var before := 0
 var after := 0
 for key in groups:
  var nodes: Array = groups[key]
  if nodes.size() < 3:continue
  var wilds_group := String(key).begins_with("wilds")
  var tree_group := String(key).contains("_camera_tree_")
  for batch in static_mesh_batches(nodes,tree_group):
   batch.name = "WildsNature" if wilds_group else "SharedNature"
   if tree_group:batch.set_meta("camera_tree",true)
   if wilds_group:expansion_nodes.append(batch)
   after += 1
  before += nodes.size()
  for n in nodes:n.get_parent().remove_child(n);n.queue_free()
 return {"mesh_nodes_before":before,"draw_groups_after":after}

func static_mesh_batches(members: Array,spatial: bool) -> Array[MultiMeshInstance3D]:
 var first: MeshInstance3D=members[0]
 var mesh: Mesh=first.mesh
 if first.get_surface_override_material_count()>0:
  mesh=mesh.duplicate()
  for i in first.get_surface_override_material_count():
   var override:=first.get_surface_override_material(i)
   if override:mesh.surface_set_material(i,override)
 var cells: Dictionary={}
 for member in members:
  var at: Transform3D=member.global_transform
  var cell:=Vector2i.ZERO
  if spatial and members.size()>=12:
   # Local bounds let the main view and shadow cascades cull distant trees.
   cell=Vector2i(floori(at.origin.x/12.),floori(at.origin.z/12.))
  if not cells.has(cell):
   var transforms: Array[Transform3D]=[]
   cells[cell]=transforms
  cells[cell].append(at)
 var batches: Array[MultiMeshInstance3D]=[]
 for transforms in cells.values():
  var batch:=_instances(transforms,mesh,first.material_override)
  batch.cast_shadow=first.cast_shadow
  batches.append(batch)
 return batches

func _collect_static(node: Node3D,groups: Dictionary,bucket: String="") -> void:
 if node is MeshInstance3D:
  var key := bucket+str(node.mesh.get_instance_id())+"_"+str(node.material_override.get_instance_id() if node.material_override else 0)
  for i in node.get_surface_override_material_count():
   var override: Material = node.get_surface_override_material(i)
   key += "_"+str(override.get_instance_id() if override else 0)
  key += "_" + str(node.cast_shadow)
  if not groups.has(key):groups[key] = []
  groups[key].append(node)
 for child in node.get_children():
  if child is Node3D:_collect_static(child,groups,bucket)

func cube(pos: Vector3,size: Vector3,mat: Material,parent: Node = null) -> MeshInstance3D:
 var m := MeshInstance3D.new()
 var mesh := BoxMesh.new()
 mesh.size = size
 m.mesh = mesh
 m.material_override = mat
 (self if parent == null else parent).add_child(m)
 m.position = pos
 return m

func _lighting() -> void:
 var env_node := WorldEnvironment.new()
 environment = Environment.new()
 # The sky is decoration, not a second light source. Keep the farm's ambient
 # palette and shadow rig independent of its stars, cloud banks and sun.
 _sky_material=ShaderMaterial.new()
 _sky_material.shader=preload("res://shaders/valley_sky.gdshader")
 var backdrop:=Sky.new()
 # Only a solid fallback enters the radiance pass. Incremental mode allows
 # a small cubemap; the full-resolution, visible sky still updates directly.
 backdrop.process_mode=Sky.PROCESS_MODE_INCREMENTAL
 backdrop.radiance_size=Sky.RADIANCE_SIZE_32
 backdrop.sky_material=_sky_material
 environment.sky=backdrop
 environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 environment.background_mode=Environment.BG_SKY
 environment.background_color = Color("b4c5aa")
 environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color = Color("cbdcdb")
 environment.ambient_light_energy = 0.44
 environment.tonemap_mode = Environment.TONE_MAPPER_ACES
 environment.tonemap_exposure = 0.94
 environment.ssao_enabled = true
 environment.ssao_radius = .24
 environment.ssao_intensity = .91
 environment.ssao_detail = .36
 environment.ssao_light_affect = .09
 environment.ssil_enabled = true
 environment.ssil_radius = 2.0
 environment.ssil_intensity = .24
 environment.glow_enabled = true
 environment.glow_intensity = .20
 environment.glow_bloom = .024
 environment.glow_hdr_threshold = 1.25
 environment.fog_enabled = true
 environment.fog_density = .0011
 environment.fog_light_color = Color("9db6a4")
 environment.fog_light_energy = .70
 environment.adjustment_enabled = true
 environment.adjustment_saturation = .95
 env_node.environment = environment
 add_child(env_node)
 sun = DirectionalLight3D.new()
 # Light travels from the upper left towards the lower right in the farm view.
 sun.rotation_degrees = Vector3(-48,-142,0)
 sun.light_color = Color("fff1cd")
 sun.light_energy = 1.25
 sun.shadow_enabled = true
 # Cover the complete 100 m camera frustum, including the high-angle forest
 # view. The old 52 m / two-split atlas ended across the farm when orbiting.
 sun.directional_shadow_max_distance = 100.0
 sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 sun.directional_shadow_split_1 = .10
 sun.directional_shadow_split_2 = .30
 sun.directional_shadow_split_3 = .60
 sun.directional_shadow_blend_splits = true
 sun.directional_shadow_fade_start = .88
 sun.shadow_blur = 1.0
 sun.light_angular_distance = 1.15
 sun.shadow_bias = .035
 sun.shadow_normal_bias = .32
 add_child(sun)
 moon_fill=DirectionalLight3D.new();moon_fill.name="NightSkyFill"
 moon_fill.rotation_degrees=Vector3(-62,38,0);moon_fill.light_color=Color("95aed3")
 moon_fill.light_energy=0.;moon_fill.light_specular=0.;moon_fill.shadow_enabled=false
 add_child(moon_fill)
 camera = Camera3D.new()
 camera.name = "FarmCamera"
 camera.projection = Camera3D.PROJECTION_PERSPECTIVE
 camera.fov = VIEW_FOV
 camera.size = VIEW_SIZE
 var yaw := deg_to_rad(VIEW_YAW)
 var pitch := deg_to_rad(VIEW_PITCH)
 var distance := VIEW_SIZE*.5/tan(deg_to_rad(VIEW_FOV*.5))
 var offset := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
 camera.look_at_from_position(VIEW_TARGET+offset,VIEW_TARGET)
 camera.near = 0.1
 camera.far = 260.0
 add_child(camera)
 camera.current = true

func _terrain() -> void:
 ground_material=ShaderMaterial.new();ground_material.shader=load("res://shaders/ground.gdshader")
 _configure_meadow(ground_material)
 preload("res://scripts/compact_land.gd").build(self)
 for node in background_land.get_children():
  if String(node.name).begins_with("LandscapeCutEarthEdge_"):node.hide()

func _ribbon(points: Array,width: float,_mat: Material,_y_offset: float = .025) -> void:
 var curve := Curve3D.new()
 for i in points.size():
  var p: Vector2 = points[i]
  var tangent := Vector2.ZERO
  # Author all circulation as straight segments with square junctions.
  curve.add_point(Vector3(p.x,0,p.y),Vector3(-tangent.x,0,-tangent.y),Vector3(tangent.x,0,tangent.y))
 curve.bake_interval = .18
 var baked := curve.get_baked_points()
 path_curves.append({"curve":curve,"width":width})
 for point in baked:
  var cell := Vector2i(floori(point.x/.16),floori(point.z/.16))
  var reach := ceili(width/.32)
  for dz in range(-reach,reach+1):
   for dx in range(-reach,reach+1):
    var sample := Vector2(cell.x+dx+.5,cell.y+dz+.5)*.16
    if sample.distance_to(Vector2(point.x,point.z)) < width*.56:
     _path_mask[cell+Vector2i(dx,dz)] = true
 # The road lives on the same terrain triangles as the meadow. Its shared
 # distance field also trims grass and joins intersections without overlapping ribbons.

func _paths() -> void:
 path_material = ground_material
 _path_mask.clear();path_curves.clear()
 for section in Layout.road_sections(true,pickup_uses_street):_ribbon(section[0],section[1],path_material)

func _road_offsets(use_saved:bool=false)->Dictionary:
 var result:Dictionary={}
 var raw:Variant=Farm.layout_migration_plan.get("offsets",{}) if Farm.layout_migration_pending else Farm.progress_data.get("building_offsets",{})
 for section in Layout.FIELD_SECTIONS.size():
  var id:String=Layout.field_building(section)
  if use_saved and raw is Dictionary:
   var shift:Vector3=buildings._valid_saved_offset(raw.get(id))
   result[id]=Vector2(shift.x,shift.z)
  else:result[id]=buildings.horizontal(id)
 return result

func _active_field_sections()->Array:
 var opened:Array=[]
 for section in Layout.FIELD_SECTIONS.size():
  if Farm.fields.is_open(section):opened.append(section)
 return opened

func _field_envelopes(offsets:Dictionary)->PackedVector4Array:
 var result:=PackedVector4Array()
 for section in Layout.FIELD_SECTIONS.size():
  var rect:=Layout.field_rect(section)
  rect.position+=Vector2(offsets.get(Layout.field_building(section),Vector2.ZERO))
  var c:=rect.get_center();result.append(Vector4(c.x,c.y,rect.size.x*.5,rect.size.y*.5))
 return result

func _bind_road_fields(mat:ShaderMaterial,offsets:Dictionary)->void:
 if mat==null:return
 mat.set_shader_parameter("compact_public_road",_public_road_field.get("texture"))
 mat.set_shader_parameter("compact_public_bounds",_public_road_field.get("bounds",Vector4.ZERO))
 mat.set_shader_parameter("compact_field_road",_field_road_field.get("texture"))
 mat.set_shader_parameter("compact_field_bounds",_field_road_field.get("bounds",Vector4.ZERO))
 mat.set_shader_parameter("field_envelopes",_field_envelopes(offsets))
 var court:Rect2=preload("res://scripts/j19_homestead_plan.gd").STONE_COURT
 mat.set_shader_parameter("home_court_limits",Vector4(court.position.x,court.position.y,court.end.x,court.end.y))

func _refresh_road_layout(use_saved:bool=false)->void:
 var offsets:=_road_offsets(use_saved)
 var opened:=_active_field_sections()
 var signature:=var_to_str([offsets,opened])
 var changed:bool=signature!=_field_road_signature
 var public_changed:=not _road_fields_ready or _public_road_pickup!=pickup_uses_street
 if public_changed:
  _public_road_pickup=pickup_uses_street
  _public_road_field=RoadField.raster(Layout.road_sections(true,pickup_uses_street),Layout.road_rectangles(pickup_uses_street))
 if changed or public_changed:
  _field_road_signature=signature
  _field_road_field=RoadField.raster(RoadContract.field_sections(offsets,opened),[],Layout.road_sections(true,pickup_uses_street))
 # Freight circuit is physical only once its owner actually installs it.
 # While assembling, reserve the proposed path against dressing; a withheld
 # installation later clears the query and its separate meadow mask.
 var freight:bool=service_roads==null or (bool(service_roads.installed) and not _miniature)
 if changed or public_changed or not _road_fields_ready or freight!=_road_freight_active:
  _road_freight_active=freight
  RoadContract.configure(offsets,opened,pickup_uses_street,freight)
 _road_fields_ready=true
 if changed or public_changed:
  for mat in [ground_material,grass_material,forest_grass_material]:
   if mat is ShaderMaterial:_bind_road_fields(mat,offsets)

func authored_road_edge(p:Vector2)->float:
 return RoadContract.all_edge(p)

# Loose gravel settles in short runs by gates, bends and the doorstep. It
# should not read as a perfectly maintained border tracing both road edges.
const VERGE_POCKETS: Array[Vector3]=[
 Vector3(-1.42,10.68,1.03),Vector3(.31,4.43,1.29),
 Vector3(-.95,1.51,.84),Vector3(-4.68,1.46,.93),
 Vector3(-.13,-5.73,1.11),Vector3(2.36,-7.02,1.23),
 Vector3(4.68,-.51,.90),Vector3(8.43,-1.23,.77),
 Vector3(9.18,-1.52,.54),Vector3(18.95,10.15,.66),
 Vector3(20.15,3.35,.47),
 Vector3(-30.73,-1.3,.87),Vector3(-29.15,6.0,.88),Vector3(-30.73,9.6,.87),Vector3(-29.15,13.65,.87),Vector3(-21.25,-4.10,.85)
]

static func _verge_pocket(point: Vector2) -> float:
 var cluster:=0.
 for pocket in VERGE_POCKETS:
  var d:=point.distance_to(Vector2(pocket.x,pocket.y))/pocket.z
  cluster=maxf(cluster,1.-smoothstep(.18,1.,d))
 return cluster

func _road_verge_instances(_obsolete_texture:Image=null) -> Array:
 var groups: Array = [[],[],[]]
 var garden_groups: Array = [[],[],[]]
 var seen := {}
 var rng := RandomNumberGenerator.new()
 rng.seed = 48116
 var style_rng:=RandomNumberGenerator.new()
 # Only follow the exposed perimeter of the union of roads. Junctions remain open.
 var verge_roads:=Layout.road_sections(false,false)
 var verge_junctions:=RoadContract.prepared_junctions(verge_roads)
 for section in verge_roads:
  var points: Array = section[0]
  var half: float = section[1]*.5+.075
  for i in points.size()-1:
   var a: Vector2 = points[i]
   var b: Vector2 = points[i+1]
   var lo := Vector2(minf(a.x,b.x),minf(a.y,b.y))-Vector2.ONE*half
   var hi := Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+Vector2.ONE*half
   var corners := [lo,Vector2(hi.x,lo.y),hi,Vector2(lo.x,hi.y)]
   for side in 4:
    var start: Vector2 = corners[side]
    var finish: Vector2 = corners[(side+1)%4]
    var length:=start.distance_to(finish)
    var samples: Array[float]=[];var cursor:=rng.randf_range(.06,.24)
    while cursor<length:
     samples.append(cursor/length)
     cursor+=rng.randf_range(.22,.40)+(.40 if rng.randf()<.32 else .0)
    for fraction in samples:
     var p := start.lerp(finish,fraction)
     # Pebbles follow the soil's exposed edge, including the small eroded shoulder.
     var outward: Vector2=(p-(a+b)*.5).normalized()
     if side in [0,2]:outward=Vector2(0,-1 if side==0 else 1)
     else:outward=Vector2(1 if side==1 else -1,0)
     for adjustment in 3:
      var sample_distance:float=RoadContract.edge_for(p,verge_roads,verge_junctions)
      p+=outward*clampf(.075-sample_distance,-.045,.045)
     var distance:float=RoadContract.edge_for(p,verge_roads,verge_junctions)
     if RoadContract.all_edge(p)<.05:continue
     if distance<.033 or distance>.14:continue
     var cell := Vector2i(roundi(p.x/.18),roundi(p.y/.18))
     if seen.has(cell):continue
     seen[cell] = true
     var farm_edge:=false
     var pocket:=_verge_pocket(p)
     # Stable at each site: styling one pocket cannot resample the next road.
     style_rng.seed=hash(cell)^425091
     if style_rng.randf()>lerpf(.035 if farm_edge else .045,.92,pocket):continue
     p+=outward*style_rng.randf_range(-.016,.074)
     if RoadContract.all_edge(p)<.025:continue
     var scale_value:=lerpf(.37,.92,pow(style_rng.randf(),1.46))*lerpf(.79,1.12,pocket)
     if farm_edge:scale_value*=.80
     var tilt:=style_rng.randf_range(-.12,.12)
     var rock_basis:=Basis(Vector3.UP,style_rng.randf_range(-PI,PI))*Basis(Vector3.RIGHT,tilt)*Basis.from_scale(Vector3(scale_value,scale_value*style_rng.randf_range(.72,1.04),scale_value*style_rng.randf_range(.77,1.09)))
     var group: Array=garden_groups if farm_edge else groups
     group[style_rng.randi_range(0,2)].append(Transform3D(rock_basis,ground_position(p)-Vector3(0,.015,0)))
 return [groups,garden_groups]

func _road_verges() -> void:
 var batches:=_road_verge_instances()
 var groups: Array=batches[0]
 var garden_groups: Array=batches[1]
 var mark_art=preload("res://scripts/farm_path_verge_art.gd")
 for i in 3:
  var chip: Mesh=mark_art.shape(i)
  _add_road_verge(groups[i],chip,mark_art.material(i,false),i)
  _add_road_verge(garden_groups[i],chip,mark_art.material(i,true),i,"farm")

func _add_road_verge(group: Array,chip: Mesh,mat: Material,index: int,building: String="") -> void:
 var transforms:Array[Transform3D]=[]
 transforms.assign(group)
 var stones:=_instances(transforms,chip,mat,false)
 stones.name="RoadEdgePebbles_%d"%index
 stones.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 buildings.track(building,stones)

func _configure_meadow(mat: ShaderMaterial) -> void:
 mat.set_shader_parameter("inlet_field",load("res://assets/terrain/inlet_field.png"))
 mat.set_shader_parameter("ground_habitat",load("res://assets/terrain/ground_habitat.png"))
 mat.set_shader_parameter("ground_craft",load("res://assets/terrain/ground_craft.png"))
 mat.set_shader_parameter("stream_field",load("res://assets/terrain/stream_field.png"))
 mat.set_shader_parameter("meadow_dark",Art.MEADOW_DARK)
 mat.set_shader_parameter("meadow_light",Art.MEADOW_LIGHT)
 mat.set_shader_parameter("painter_field",load("res://assets/grass/meadow_field.png"))
 mat.set_shader_parameter("ground_wear",ground_wear_texture)
 mat.set_shader_parameter("wear_bounds",GROUND_FIELD_BOUNDS)
 _bind_road_fields(mat,_road_offsets(not is_instance_valid(service_roads) and buildings._offsets.is_empty()))
 if mat==ground_material:
  mat.set_shader_parameter("cart_lane",Vector4(Layout.MAIN_ROAD[0].x,Layout.ROAD_WIDTH*.5,Layout.MAIN_ROAD[-1].y,Layout.MAIN_ROAD[0].y))
  mat.set_shader_parameter("cross_lane",Vector4(Layout.CROSS_ROAD[0].y,Layout.CROSS_ROAD_WIDTH*.5,Layout.CROSS_ROAD[0].x,Layout.CROSS_ROAD[-1].x))
 mat.set_shader_parameter("pond_centre",POND)
 mat.set_shader_parameter("pond_radii",Layout.POND_RADII)
 mat.set_shader_parameter("pond_distance",load("res://assets/terrain/pond_distance.png"))
 mat.set_shader_parameter("lake_centre",Vector2(-12.0,-38.0))
 mat.set_shader_parameter("lake_axes",Vector3(34.0,13.5,-0.10))
 var trails:=PackedVector4Array()
 for route in [Wilds.harbor_route(),
  [Vector2(-22.5,-15.),Vector2(-26.0,-13.9),Vector2(-27.9,-15.0),Vector2(-26.5,-16.1),Layout.MILL]]:
  for i in route.size()-1:trails.append(Vector4(route[i].x,route[i].y,route[i+1].x,route[i+1].y))
 mat.set_shader_parameter("wilds_trails",trails)
 _cultivated_positions(mat)
 mat.set_shader_parameter("cultivated_count",Farm.construction.field_count()+Farm.plots.size()-Layout.STARTING_PLOTS)
func _cultivated_positions(mat: ShaderMaterial) -> void:
 var beds:=PackedVector4Array();var yaws:=PackedFloat32Array();var regions:=PackedVector4Array()
 for i in Layout.MAX_PLOTS:
  var p:=Layout.plot_center(i)+buildings.horizontal(Layout.field_building(Layout.field_for_plot(i)))
  var scale_value:=Layout.plot_scale(i)
  beds.append(Vector4(p.x,p.y,scale_value.x,scale_value.y));yaws.append(Layout.plot_yaw(i))
 for section in Layout.FIELD_SECTIONS.size():
  var first:=section*Layout.PLOTS_PER_FIELD
  var start:=Vector2(beds[first].x,beds[first].y)-Vector2(1.12,1.16)
  var finish:=Vector2(beds[first+5].x,beds[first+5].y)+Vector2(1.12,1.16)
  regions.append(Vector4(start.x,start.y,finish.x,finish.y))
 mat.set_shader_parameter("cultivated_beds",beds);mat.set_shader_parameter("cultivated_yaws",yaws)
 mat.set_shader_parameter("cultivated_regions",regions)

func update_cultivated_positions() -> void:
 if _road_fields_ready:_refresh_road_layout()
 for mat in [ground_material,grass_material,forest_grass_material]:
  if mat is ShaderMaterial:_cultivated_positions(mat)

func set_cultivated_count(count: int) -> void:
 if _road_fields_ready and service_roads!=null:_refresh_road_layout()
 for mat in [ground_material,grass_material,forest_grass_material]:
  if mat:mat.set_shader_parameter("cultivated_count",count)

func _structures() -> void:
 var house := model("cottage",ground_position(Layout.HOUSE),Layout.HOUSE_SCALE)
 house.name = "Farmhouse"
 buildings.track("farmhouse",house)
 var mill_floor:=ground_position(Layout.MILL)
 var footing:=CylinderMesh.new()
 footing.top_radius=1.04
 footing.bottom_radius=1.17
 footing.radial_segments=11
 footing.height=1.40
 var plinth:=MeshInstance3D.new()
 plinth.name="WindmillStoneFooting"
 plinth.mesh=footing
 plinth.material_override=material("mill_limestone",Color("ada284"))
 add_child(plinth)
 var highest:=mill_floor.y
 for i in 12:
  var edge:=Layout.MILL+Vector2.from_angle(TAU*i/12.)*1.03
  highest=maxf(highest,height_at(edge.x,edge.y))
 var top:=highest+.10
 plinth.position=Vector3(mill_floor.x,top-footing.height*.5,mill_floor.z)
 var windmill:=model("windmill",Vector3(mill_floor.x,top,mill_floor.z),Layout.MILL_SCALE)
 windmill.name="Windmill"
 windmill.position.y+=top-_geometry_bounds(windmill).position.y-.018
 rotor=windmill.find_child("Rotor",true,false)
 var store:=model("farm_warehouse",ground_position(Layout.WAREHOUSE))
 store.name="FarmWarehouse"
 buildings.track("warehouse",store)
 forge_workshop=preload("res://scripts/forge_workshop.gd").new()
 add_child(forge_workshop)
 forge_workshop.build(self)
 # The smithy now lies on the homestead island.
 dressing_clearance.append(Rect2(Layout.FORGE_PAD_CENTER-Layout.FORGE_PAD,Layout.FORGE_PAD*2.))
 dressing_clearance.append(Layout.FORGE_GALLERY_BOUNDS.grow(.11))
 dressing_clearance.append(Rect2(Layout.FORGE_APRON_CENTER-Layout.FORGE_APRON_HALF,Layout.FORGE_APRON_HALF*2.))
 for i in Layout.FORGE_TRAIL.size()-1:
  var start: Vector2=Layout.FORGE_TRAIL[i]
  var end: Vector2=Layout.FORGE_TRAIL[i+1]
  dressing_clearance.append(Rect2(start.min(end),(end-start).abs()).grow(Layout.FORGE_PATH_WIDTH*.55))
 pickup_model=preload("res://scripts/pickup_visual.gd").new()
 pickup_model.name="DeliveryPickup"
 add_child(pickup_model)
 pickup_parking=ground_position(Layout.PICKUP)-Vector3.UP*.075
 pickup_model.position=pickup_parking
 pickup_model.rotation.y=Layout.PICKUP_YAW
 _update_pickup()
 dressing_clearance.append(Rect2(Layout.PICKUP-Layout.PICKUP_HALF,Layout.PICKUP_HALF*2.))
 for zone in Layout.SHELTERS:
  var shelter := model("shelter_"+zone,ground_position(Layout.SHELTERS[zone]["position"]))
  shelter.name = "Shelter_"+zone
  shelter.set_meta("live_habitat",true)
  shelter_nodes[zone] = shelter
  buildings.track(zone,shelter)
 outpost_view=preload("res://scripts/outpost_view.gd").new()
 add_child(outpost_view);outpost_view.setup(self)
 # West pastures are visible in both game views.
 for type in Layout.PET_HOMES:
  var home := model("home_"+type,ground_position(Layout.PET_HOMES[type]["position"]))
  home.name = "Home_"+type
  home.set_meta("live_habitat",true)
  pet_home_nodes[type] = home
 var duck_home:=model("home_duck",ground_position(Layout.DUCK_HOME["position"]),1.,Layout.DUCK_YAW)
 duck_home.name="Home_duck";duck_home.set_meta("live_habitat",true);pet_home_nodes["duck"]=duck_home
 _duck_walkway()
 nests=preload("res://scripts/nest_harvest.gd").new();add_child(nests);nests.setup(self)
 model("garden_cart",ground_position(Vector2(9.35,-7.75)),.65,-.28)
 # The authored east-wall rock occupied the new living-wing footprint.
 # Reuse it as a natural orchard-shoulder boulder, clear of the house and roads.
 for p in [Vector2(-6.0,-9.5),Vector2(7.40,-13.20)]:model("rock_1",ground_position(p)-Vector3(0,.10,0),1.05)
 facilities = Layout.facilities()
 for facility in facilities:
  var zone: String = facility["zone"]
  if not _facilities_by_zone.has(zone):
   var zone_facilities: Array[Dictionary] = []
   _facilities_by_zone[zone] = zone_facilities
  _facilities_by_zone[zone].append(facility)
  var parent: Node3D=outpost_view.developed_root(zone) if Layout.OUTPOSTS.has(zone) else self
  var prop := model(facility["model"],ground_position(facility["position"]),facility["model_scale"],facility["yaw"],parent)
  prop.name = "%s_%s" % [facility["zone"],facility["role"]]
  prop.set_meta("live_habitat",true)
  prop.set_meta("batchable",false)
  if not Layout.OUTPOSTS.has(zone):buildings.track(zone,prop)
  facility["node"] = prop
  # Save the height while the mesh is still attached to this node.
  facility["top_y"] = _geometry_bounds(prop).end.y
 model("bench",ground_position(Vector2(-10.3,8.8)),.85,-.35)
 for entry in [
  ["FarmhouseWindowsLight",house.position+Vector3(.47,2.22,1.95)*Layout.HOUSE_SCALE],
  ["WindmillWindowsLight",windmill.position+Vector3(0,3.7,.86)*Layout.MILL_SCALE]
 ]:
  var light := OmniLight3D.new()
  light.name = entry[0]
  light.position = entry[1]
  light.light_color = Color("ffd18a")
  light.omni_range = 4.4
  light.light_energy = 0.0
  light.shadow_enabled = false
  add_child(light)
  if windows.is_empty():buildings.track("farmhouse",light)
  windows.append(light)

func walk_height_at(x: float,z: float) -> float:
 var p:=Vector2(x,z);var y:=height_at(x,z)
 if service_roads and service_roads.installed and service_roads.visible and service_roads.edge(p)<=0.:y+=service_roads.LIFT
 return buildings.walk_height(p,y)

func walk_position(point: Vector2) -> Vector3:
 return Vector3(point.x,walk_height_at(point.x,point.y),point.y)

func ground_position(point: Vector2) -> Vector3:
 return Vector3(point.x,height_at(point.x,point.y),point.y)

func _duck_walkway() -> void:
 duck_slipway.install(self)

func animal_zone(type: String) -> String:return Layout.zone_for(type)

func animal_bounds(type: String,radius: float) -> Rect2:
 if type=="duck":return duck_waterways.BOUNDS
 return buildings.translated_rect(animal_zone(type),Layout.movement_rect(type,radius))

func animal_floor_height(type: String,x: float,z: float,life_scale: float=1.0) -> float:
 var shift: Vector3=buildings.displacement(animal_zone(type))
 return _animal_floor_at_home(type,x-shift.x,z-shift.z,life_scale)+shift.y

func _animal_floor_at_home(type: String,x: float,z: float,life_scale: float) -> float:
 if type=="duck":
  var home: Dictionary=Layout.DUCK_HOME
  var a: Vector2=home["position"]
  var local:=Layout.duck_local(Vector2(x,z))
  # Duck feet follow the *same* graded surface as the visible boards.
  if DuckSlipway.contains(local):
   if duck_slipway.levels.is_empty():duck_slipway.fit(self)
   return duck_slipway.surface(local.y)
  if Rect2(-home.width*.5,0,home.width,home.depth).has_point(local):
   return height_at(a.x,a.y)+home.floor+.07
  var p:=Vector2(x,z);var shore:=minf(Layout.pond_distance(p),minf(Stream.sample(p).x,Stream.inlet_distance(p)))
  var weight:=smoothstep(-.28,.18,shore)
  var floating:float=duck_waterways.surface_height(p)-.17*Layout.ANIMAL_SCALE*life_scale
  var natural:=lerpf(floating,height_at(x,z),weight)+sin(_clock*1.8+x)*.008*(1.-weight)
  var past:=local.y-DuckSlipway.end_z()
  if past>=0. and past<DuckSlipway.TOE_BLEND and absf(local.x)<DuckSlipway.half_width(DuckSlipway.end_z()):
   if duck_slipway.levels.is_empty():duck_slipway.fit(self)
   return lerpf(duck_slipway.surface(DuckSlipway.end_z()),natural,smoothstep(0.,DuckSlipway.TOE_BLEND,past))
  return natural
 var zone:=animal_zone(type)
 if Layout.OUTPOSTS.has(zone):
  var rect:=Layout.outpost_shelter(zone)
  var anchor: Vector2=Layout.OUTPOSTS[zone].shelter
  var floor_y:=height_at(anchor.x,anchor.y)+.12
  if rect.has_point(Vector2(x,z)):return floor_y
  if x>rect.position.x+.18 and x<rect.end.x-.18 and z>=rect.end.y and z<rect.end.y+.55:
   return lerpf(floor_y,height_at(x,z),smoothstep(0.,.55,z-rect.end.y))
 if Layout.SHELTERS.has(zone):
  var data: Dictionary=Layout.SHELTERS[zone]
  var a: Vector2=data["position"]
  var front: float=a.y+data["depth"]
  if zone=="poultry" and absf(x-a.x)<.845 and z>=front and z<=front+data["ramp"]:
   return height_at(a.x,a.y)+lerpf(.34,.025,inverse_lerp(front,front+data["ramp"],z))+.02
  if zone!="poultry" and absf(x-a.x)<data["width"]*.5-.17 and z>=front and z<=front+.55:
   var lift: float=.078 if zone=="rabbits" else .12 if zone=="meadow" else .06 if zone in ["cattle","sheep"] else .055
   return lerpf(height_at(a.x,a.y)+lift,height_at(x,z),smoothstep(0.,.55,z-front))
  if Rect2(a-Vector2(data["width"]*.5,0),Vector2(data["width"],data["depth"])).has_point(Vector2(x,z)):
   if zone=="poultry":
    # Feet follow the same short branches that are allocated to adult hens.
    # Chicks and rabbits keep the continuous straw floor in their own spaces.
    var roost:=0.
    if rain_shelters:
     for perch in rain_shelters.roost_points:
      var width: float=1.-smoothstep(.28,.40,absf(x-perch.x))
      var depth: float=1.-smoothstep(.045,.23,absf(z-perch.y))
      roost=maxf(roost,.14*width*depth)
    return height_at(a.x,a.y)+.40+roost
   return height_at(a.x,a.y)+(.078 if zone=="rabbits" else (.12 if zone=="meadow" else (.06 if zone in ["cattle","sheep"] else .055)))
 if type in ["cat","dog"]:
  for key in Layout.PET_HOMES:
   var data: Dictionary = Layout.PET_HOMES[key]
   var anchor: Vector2 = data["position"]
   if absf(x-anchor.x)<data["width"]*.41 and z>anchor.y+.05 and z<anchor.y+data["depth"]+.25:
    var rise: float = .23 if key=="cat" else .19
    return height_at(x,z)+rise*(1.0-smoothstep(anchor.y+data["depth"]-.10,anchor.y+data["depth"]+.25,z))
 return height_at(x,z)

func animal_spawn(type: String,ordinal: int,radius: float,rng: RandomNumberGenerator) -> Vector3:
 var data: Dictionary = Layout.zone_data(animal_zone(type))
 var p: Vector2
 if ordinal < data["spawn"].size():p = data["spawn"][ordinal]+buildings.horizontal(animal_zone(type))
 else:
  var sample:=animal_roam_target(type,radius,rng)
  p=Vector2(sample.x,sample.z)
 return walk_position(animal_free_point(type,p,radius))

func animal_care_slots(type: String,radius: float,role: String) -> Array[Vector3]:
 var zone := animal_zone(type)
 var data: Dictionary = Layout.zone_data(zone)
 var center: Vector2 = data[role]+buildings.horizontal(zone)
 var half := Vector2(.35,.35)
 for facility in facilities:
  if facility["zone"]==zone and facility["role"]==role:half=facility["half"]
 var result: Array[Vector3] = []
 var count := 2 if zone in ["cattle","sheep","pigs","meadow"] or Layout.OUTPOSTS.has(zone) else 1
 for i in count:
  var along := (i-.5)*(.96 if zone=="cattle" else 1.12) if count==2 else .0
  var p := center
  if zone in ["cattle","meadow","pigs","mountain"] or Layout.OUTPOSTS.has(zone):
   p+=Vector2(along,-half.y-radius-.13)
  else:
   p+=Vector2((1.0 if role=="feed" else -1.0)*(half.x+radius+.13),along)
  p=animal_free_point(type,p,radius)
  result.append(walk_position(p))
 return result

func animal_care_target(type: String,radius: float,role: String,rng: RandomNumberGenerator,requester: Node3D=null) -> Vector3:
 var data: Dictionary = Layout.zone_data(animal_zone(type))
 if type=="duck":
  var point := POND+Vector2(Layout.POND_SWIM_RADII.x-.06,rng.randf_range(-.12,.12)) if role=="feed" else Vector2(data["water"])+Vector2(0,rng.randf_range(-.20,.20))
  return ground_position(animal_free_point(type,point,radius))
 if requester and animal_zone(type)=="pigs":
  # The pigsty shares one approach corridor for its two low troughs. Admit
  # the next walker after the previous one reaches its place; eating animals
  # can still use both ports without opposing traffic at the doorway.
  for other in requester.get_parent().get_children():
   if other!=requester and other.data["type"]=="pig" and other.state in ["feed_walk","water_walk","eat","drink"]:return Vector3(INF,0,INF)
 var slots := animal_care_slots(type,radius,role)
 var first := rng.randi_range(0,slots.size()-1)
 for offset in slots.size():
  var point: Vector3 = slots[(first+offset)%slots.size()]
  var reserved := false
  if requester:
   for other in requester.get_parent().get_children():
    if other==requester or animal_zone(other.habitat_key)!=animal_zone(type):continue
    if other.state not in (["feed_walk","eat"] if role=="feed" else ["water_walk","drink"]):continue
    var goal: Vector3 = other._goal if other.state.ends_with("walk") else other.position
    if Vector2(goal.x,goal.z).distance_to(Vector2(point.x,point.z))<.82:
     reserved=true;break
  if not reserved:return point
 return Vector3(INF,0,INF)

func animal_care_facing(type: String,role: String,point: Vector3) -> float:
 if type=="duck":return PI*.5
 var center: Vector2 = Layout.zone_data(animal_zone(type))[role]+buildings.horizontal(animal_zone(type))
 return atan2(center.x-point.x,center.y-point.z)

func animal_sleep_target(type: String,ordinal: int,radius: float) -> Vector3:
 return rain_shelters.target(type,ordinal,radius)

func structure_obstacles(type: String,radius: float) -> Array[Rect2]:
 var rectangles: Array[Rect2] = _obstacle_profile(type,radius)["rectangles"]
 return rectangles.duplicate()

func _obstacle_profile(type: String,radius: float) -> Dictionary:
 if not _obstacle_cache.has(type):_obstacle_cache[type] = {}
 var profiles: Dictionary = _obstacle_cache[type]
 if not profiles.has(radius):
  var rectangles := _build_structure_obstacles(type,radius)
  var boxes: Array[AABB] = []
  for rectangle in rectangles:
   boxes.append(_route_box(rectangle))
  profiles[radius] = {"rectangles":rectangles,"boxes":boxes}
 return profiles[radius]

func _build_structure_obstacles(type: String,radius: float) -> Array[Rect2]:
 var result: Array[Rect2] = []
 if type!="duck":
  var pasture=animal_bounds(type,radius)
  for shrub in shrub_obstacles:
   if pasture.intersects(shrub.grow(radius+.04)):result.append(shrub.grow(radius+.04))
 if rain_shelters:result.append_array(rain_shelters.obstacles(type,radius))
 for facility in facility_footprints(type):
  var half: Vector2=facility["half"]+Vector2.ONE*(radius+.035)
  result.append(Rect2(Vector2(facility["position"])-half,half*2))
 var zone := animal_zone(type)
 for obstacle in dressing_obstacles:
  if obstacle["zone"]==zone:result.append(buildings.translated_rect(zone,obstacle.rect).grow(radius+.035))
 if zone=="companions":
  for home in Layout.PET_HOMES.values():
   var anchor: Vector2 = home["position"]
   var half: float = home["width"]*.5
   var depth: float = home["depth"]
   var entry: float = home["entry"]*.5
   var pieces := [Rect2(anchor+Vector2(-half,-.04),Vector2(home["width"],.08)),Rect2(anchor+Vector2(-half,0),Vector2(.08,depth)),Rect2(anchor+Vector2(half-.08,0),Vector2(.08,depth)),Rect2(anchor+Vector2(-half,depth-.045),Vector2(half-entry,.09)),Rect2(anchor+Vector2(entry,depth-.045),Vector2(half-entry,.09))]
   for footprint in pieces:result.append(footprint.grow(radius+.015))
 elif Layout.SHELTERS.has(zone):
  var data: Dictionary = Layout.SHELTERS[zone]
  var anchor: Vector2 = data["position"]+buildings.horizontal(zone)
  var clearance := radius+.035
  for local in data["blocked"]:
   var footprint: Rect2 = local
   footprint.position += anchor
   result.append(footprint.grow(clearance))
 elif Layout.OUTPOSTS.has(zone):
  var anchor: Vector2=Layout.OUTPOSTS[zone].shelter+buildings.horizontal(zone)
  for local in Layout.SHELTERS["meadow"].blocked:
   var wall:=Rect2(local)
   wall.position+=anchor
   result.append(wall.grow(radius+.035))
 return result

func animal_point_clear(type: String,point: Vector2,radius: float) -> bool:
 if not vegetation_clear(point,radius):return false
 if type=="goata" and not preload("res://scripts/compact_land.gd").contains(point):return false
 if type=="duck" and not duck_waterways.allowed(point,radius):return false
 for rectangle in _obstacle_profile(type,radius)["rectangles"]:
  if rectangle.has_point(point):return false
 return true

func vegetation_clear(point: Vector2,radius: float) -> bool:
 for z in range(floori((point.y-radius)/2.),floori((point.y+radius)/2.)+1):
  for x in range(floori((point.x-radius)/2.),floori((point.x+radius)/2.)+1):
   for rectangle in shrub_cells.get(Vector2i(x,z),[]):
    if rectangle.grow(radius+.035).has_point(point):return false
 return true

func animal_free_point(type: String,point: Vector2,radius: float) -> Vector2:
 var pasture := animal_bounds(type,radius)
 var p := Layout.clamp_point(point,pasture.grow(-.06))
 if animal_point_clear(type,p,radius):return p
 if type=="duck":return duck_waterways.nearest(p,radius)
 var candidates: Array[Vector2] = []
 for rectangle in _obstacle_profile(type,radius)["rectangles"]:
  candidates.append(Vector2(rectangle.position.x-.01,p.y))
  candidates.append(Vector2(rectangle.end.x+.01,p.y))
  candidates.append(Vector2(p.x,rectangle.position.y-.01))
  candidates.append(Vector2(p.x,rectangle.end.y+.01))
 var best := p
 var distance := INF
 for candidate in candidates:
  candidate = Layout.clamp_point(candidate,pasture)
  if animal_point_clear(type,candidate,radius) and candidate.distance_squared_to(p)<distance:
   best = candidate
   distance = candidate.distance_squared_to(p)
 if distance<INF:return best
 for z in 15:
  for x in 15:
   var candidate := pasture.position+pasture.size*Vector2((x+.5)/15.0,(z+.5)/15.0)
   if animal_point_clear(type,candidate,radius) and candidate.distance_squared_to(p)<distance:
    best = candidate
    distance = candidate.distance_squared_to(p)
 return best

func animal_roam_target(type: String,radius: float,rng: RandomNumberGenerator) -> Vector3:
 if type=="duck":
  return duck_waterways.roam(radius,rng)
 var pasture := animal_bounds(type,radius)
 var point := pasture.get_center()
 for attempt in 64:
  point = Vector2(rng.randf_range(pasture.position.x,pasture.end.x),rng.randf_range(pasture.position.y,pasture.end.y))
  var zone:=animal_zone(type)
  if zone in ["cattle","sheep","pigs","poultry","rabbits"]:
   var home: Dictionary=Layout.SHELTERS[zone]
   var area:=Rect2(Vector2(home["position"])-Vector2(home["width"]*.5,0),Vector2(home["width"],home["depth"]))
   if buildings.translated_rect(zone,area.grow(.16)).has_point(point):continue
  if animal_point_clear(type,point,radius):return walk_position(point)
 return walk_position(animal_free_point(type,point,radius))

func animal_segment_clear(type: String,a: Vector2,b: Vector2,radius: float) -> bool:
 return animal_point_clear(type,a,radius) and _segment_from_clear_point(type,a,b,radius)

func _segment_from_clear_point(type: String,a: Vector2,b: Vector2,radius: float) -> bool:
 if not animal_point_clear(type,b,radius):return false
 if type=="duck":
  var steps := ceili(a.distance_to(b)/.20)
  for i in range(1,steps):
   if not animal_point_clear(type,a.lerp(b,float(i)/steps),radius):return false
 return _route_segment(a,b,_obstacle_profile(type,radius)["boxes"])

func animal_route(type: String,start: Vector3,goal: Vector3,radius: float,body_obstacles: Array[Rect2]=[]) -> Array[Vector3]:
 var a := Vector2(start.x,start.z)
 var b := animal_free_point(type,Vector2(goal.x,goal.z),radius)
 var result: Array[Vector3] = []
 if type=="duck":
  return duck_waterways.route(a,b,radius)
 var profile := _obstacle_profile(type,radius)
 var rectangles: Array[Rect2] = profile["rectangles"]
 var boxes: Array[AABB] = profile["boxes"]
 if not body_obstacles.is_empty():
  rectangles = rectangles.duplicate()
  rectangles.append_array(body_obstacles)
  boxes = boxes.duplicate()
  for rectangle in body_obstacles:
   boxes.append(_route_box(rectangle))
 if not animal_point_clear(type,a,radius):
  a=animal_free_point(type,a,radius)
  result.append(ground_position(a))
 if _route_segment(a,b,boxes):result.append(ground_position(b));return result
 # Visibility graph around real obstacle corners. Routes can pass between
 # troughs, door jambs and shelter posts instead of detouring to one fixed line.
 var points: Array[Vector2]=[a,b]
 var seen: Dictionary={a:true,b:true}
 var pasture:=animal_bounds(type,radius)
 for rectangle in rectangles:
  var r:=rectangle.grow(.055)
  for corner in [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]:
   if seen.has(corner) or not pasture.has_point(corner) or not animal_point_clear(type,corner,radius):continue
   seen[corner]=true;points.append(corner)
 var to_goal := PackedFloat64Array()
 to_goal.resize(points.size())
 for i in points.size():
  to_goal[i] = points[i].distance_to(b)
 var cost:=PackedFloat32Array();cost.resize(points.size());cost.fill(INF);cost[0]=0
 var previous:=PackedInt32Array();previous.resize(points.size());previous.fill(-1)
 var visited:=PackedByteArray();visited.resize(points.size())
 for attempt in points.size():
  var current: int=-1;var best:=INF
  for i in points.size():
   if visited[i]!=0:continue
   var score: float=cost[i]+to_goal[i]
   if score<best:current=i;best=score
  if current<0:break
  if current==1:break
  visited[current]=1
  for i in points.size():
   if visited[i]!=0 or i==current or not _route_segment(points[current],points[i],boxes):continue
   var distance: float=cost[current]+points[current].distance_to(points[i])
   if distance<cost[i]:cost[i]=distance;previous[i]=current
 if previous[1]>=0:
  var chain: Array[Vector2]=[];var index:=1
  while index>0:chain.push_front(points[index]);index=previous[index]
  for point in chain:result.append(ground_position(point))
 elif not body_obstacles.is_empty():return animal_route(type,start,goal,radius)
 else:result.append(ground_position(b))
 return result

func _route_box(rectangle: Rect2) -> AABB:
 return AABB(Vector3(rectangle.position.x,-2,rectangle.position.y),Vector3(rectangle.size.x,4,rectangle.size.y))

func _route_segment(a: Vector2,b: Vector2,boxes: Array[AABB]) -> bool:
 var start := Vector3(a.x,0,a.y)
 var finish := Vector3(b.x,0,b.y)
 for box in boxes:
  if box.intersects_segment(start,finish)!=null:return false
 return true

func animal_step(type: String,start: Vector3,next: Vector3,radius: float) -> Vector3:
 var from := Vector2(start.x,start.z)
 var destination := Vector2(next.x,next.z)
 if not animal_point_clear(type,from,radius):
  var rectangles: Array[Rect2] = _obstacle_profile(type,radius)["rectangles"]
  if _obstacle_penetration(destination,rectangles)<_obstacle_penetration(from,rectangles):return next
  return start
 if _segment_from_clear_point(type,from,destination,radius):return next
 var slide_z := Vector3(start.x,next.y,next.z)
 if _segment_from_clear_point(type,from,Vector2(slide_z.x,slide_z.z),radius):return slide_z
 var slide_x := Vector3(next.x,next.y,start.z)
 if _segment_from_clear_point(type,from,Vector2(slide_x.x,slide_x.z),radius):return slide_x
 return start

func _obstacle_penetration(p: Vector2,rectangles: Array[Rect2]) -> float:
 var depth:=0.0
 for r in rectangles:
  if r.has_point(p):depth+=minf(minf(p.x-r.position.x,r.end.x-p.x),minf(p.y-r.position.y,r.end.y-p.y))+.001
 return depth

func facility_footprints(type: String) -> Array[Dictionary]:
 var result: Array[Dictionary] = []
 if type=="duck":return result # The feeder is on the bank, outside the swim area.
 return _facilities_by_zone.get(animal_zone(type),result)

func care_at(point: Vector3) -> String:
 for facility in facilities:
  if not facility["node"].is_visible_in_tree():continue
  var half: Vector2 = facility["half"]+Vector2(.10,.10)
  var delta := Vector2(point.x,point.z)-Vector2(facility["position"])
  if absf(delta.x)<half.x and absf(delta.y)<half.y:return facility["role"]
 return ""

func _warm_windows() -> void:
 window_material = ShaderMaterial.new()
 window_material.shader = load("res://shaders/window.gdshader")
 _replace_window_materials(self)

func _replace_window_materials(node: Node) -> void:
 if node is MeshInstance3D:
  for i in node.mesh.get_surface_count():
   var source: Material = node.mesh.surface_get_material(i)
   if source and "Window" in source.resource_name:
    node.set_surface_override_material(i,window_material)
 for child in node.get_children():_replace_window_materials(child)

func _fences() -> void:
 var art:=preload("res://scripts/ranch_fence_art.gd")
 var post_mesh:=art.timber(true)
 var rail_mesh:=art.timber(false)
 for zone in Layout.ZONES:
  if zone=="rabbits":continue
  var data: Dictionary = Layout.ZONES[zone]
  if data["fence_height"] <= 0:continue
  var posts: Array[Transform3D] = []
  var rails: Array[Transform3D] = []
  var panels: Array[Transform3D] = []
  var seen: Dictionary = {}
  var r: Rect2 = data["rect"]
  var inner_x: float = Layout.gate_x(zone,r)
  var outer_x: float = r.position.x if Layout.gate_east(zone) else r.end.x
  var centre_z: float = data["gate_z"]
  var gate_half: float = data["gate_width"]*.5
  var segments := [[Vector2(r.position.x,r.end.y),Vector2(r.end.x,r.end.y)],[Vector2(outer_x,r.position.y),Vector2(outer_x,r.end.y)],[Vector2(inner_x,r.position.y),Vector2(inner_x,centre_z-gate_half)],[Vector2(inner_x,centre_z+gate_half),Vector2(inner_x,r.end.y)]]
  var shelter_posts: Array[Vector2] = []
  if Layout.SHELTERS.has(zone) and zone!="rabbits":
   var shelter: Dictionary = Layout.SHELTERS[zone]
   var anchor: Vector2 = shelter["position"]
   shelter_posts = [Vector2(anchor.x-shelter["width"]*.5+.12,r.position.y),Vector2(anchor.x+shelter["width"]*.5-.12,r.position.y)]
   segments.append([r.position,shelter_posts[0]])
   segments.append([shelter_posts[1],Vector2(r.end.x,r.position.y)])
  else:segments.append([r.position,Vector2(r.end.x,r.position.y)])
  # The cowshed already has side rails at x=-8.33. The old outer fence
  # overlapped them by 7 mm, producing alternating depth/shadow stripes.
  if zone=="cattle":segments[1][0]=Vector2(outer_x,r.position.y+Layout.SHELTERS[zone]["depth"]+.12)
  var height: float = data["fence_height"]
  for segment in segments:
   var a: Vector2 = segment[0]
   var b: Vector2 = segment[1]
   if a.distance_to(b)<.20:continue
   var count := maxi(1,ceili(a.distance_to(b)/1.65))
   for i in count+1:
    var p := a.lerp(b,float(i)/count)
    var key := "%s_%.3f_%.3f" % [zone,p.x,p.y]
    var shared_post := shelter_posts.any(func(s):return s.distance_to(p)<.01)
    if not seen.has(key) and not shared_post:
     seen[key] = true
     posts.append(Transform3D(Basis.from_scale(Vector3(.067,height,.067)),ground_position(p)-Vector3(0,.02,0)))
    if i < count:
     var end := a.lerp(b,float(i+1)/count)
     var forward := (end-p).normalized()
     if zone in ["sheep","pigs","poultry","rabbits"]:
      var start:=ground_position(p)
      var delta:=ground_position(end)-start
      var side:=Vector3(-delta.z,0,delta.x).normalized()
      panels.append(Transform3D(Basis(delta,Vector3.UP,side),start+delta*.5))
      continue
     for fraction in [.36,.78]:
      var start := ground_position(p+forward*.027)+Vector3(0,height*fraction,0)
      var finish := ground_position(end-forward*.027)+Vector3(0,height*fraction,0)
      var direction := finish-start
      rails.append(Transform3D(Basis(Quaternion(Vector3.UP,direction.normalized()))*Basis.from_scale(Vector3(.035,direction.length(),.038)),start))
  var post_node:=_instances(posts,post_mesh,_fence_material())
  post_node.name=zone+"_TimberPosts"
  buildings.track(zone,post_node)
  if not rails.is_empty():
   var rail_node:=_instances(rails,rail_mesh,_fence_material())
   rail_node.name=zone+"_TimberRails"
   buildings.track(zone,rail_node)
  if not panels.is_empty():
   var panel_node:=_instances(panels,art.panel(zone,height),null)
   panel_node.name=zone+"_RoundedPanels"
   buildings.track(zone,panel_node)

func _fence_material() -> ShaderMaterial:
 if not _detail_materials.has("ranch_fence"):
  var timber := ShaderMaterial.new()
  timber.shader = load("res://shaders/fence_wood.gdshader")
  _detail_materials["ranch_fence"] = timber
 return _detail_materials["ranch_fence"]

func _timber_mesh(upright: bool) -> ArrayMesh:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings := 12
 var sides := 16
 for ring in rings:
  for side in sides:
   for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
    var t := float(ring+corner.y)/rings
    var u := float(side+corner.x)/sides
    var angle := u*TAU
    var taper := lerpf(1.0,.86,t) if upright else .94
    var end_round := smoothstep(0.0,.075,t)*(1.0-smoothstep(.925,1.0,t))
    var radius := taper*lerpf(.75,1.0,end_round)
    radius *= 1.0+sin(angle*3.0+t*5.0)*.026+sin(angle*7.0-t*3.0)*.012
    var bend := sin(t*PI)*(.13 if upright else .10)
    st.set_normal(Vector3(cos(angle),0,sin(angle)))
    st.set_uv(Vector2(u,t))
    var px := signf(cos(angle))*pow(absf(cos(angle)),.52)
    var pz := signf(sin(angle))*pow(absf(sin(angle)),.52)
    st.add_vertex(Vector3(px*radius+bend,t,pz*radius))
 for end in 2:
  var y := float(end)
  for side in sides:
   var aa := side*TAU/sides
   var ab := (side+1)*TAU/sides
   var radius := .75*(.86 if upright and end == 1 else (.94 if not upright else 1.0))
   var a := Vector3(signf(cos(aa))*pow(absf(cos(aa)),.52)*radius,y,signf(sin(aa))*pow(absf(sin(aa)),.52)*radius)
   var b := Vector3(signf(cos(ab))*pow(absf(cos(ab)),.52)*radius,y,signf(sin(ab))*pow(absf(sin(ab)),.52)*radius)
   for p in [Vector3(0,y,0),a if end == 1 else b,b if end == 1 else a]:
    st.set_normal(Vector3.UP if end == 1 else Vector3.DOWN)
    st.set_uv(Vector2(p.x,p.z)*.5+Vector2(.5,.5))
    st.add_vertex(p)
 st.index()
 return st.commit()

func _instances(transforms: Array[Transform3D],mesh: Mesh,mat: Material,shadows: bool = true) -> MultiMeshInstance3D:
 var node := MultiMeshInstance3D.new()
 var mm := MultiMesh.new()
 mm.transform_format = MultiMesh.TRANSFORM_3D
 mm.mesh = mesh
 var surface: Material=mat if mat else mesh.surface_get_material(0)
 var crown: bool=surface!=null and "crown" in surface.resource_name.to_lower()
 mm.use_colors=crown
 mm.instance_count = transforms.size()
 for i in transforms.size():
  mm.set_instance_transform(i,transforms[i])
  if crown:
   var p: Vector3=transforms[i].origin
   var hue:=.5+.5*sin(p.x*3.71+p.z*7.13)
   mm.set_instance_color(i,Color(lerpf(.93,1.0,hue),lerpf(.98,1.0,hue),lerpf(1.0,.91,hue),1))
 node.multimesh = mm
 node.material_override = mat
 if crown:node.extra_cull_margin=.12
 if not shadows:node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(node)
 return node

func _vegetation(rng: RandomNumberGenerator) -> void:
 # Three branch-and-leaf silhouettes retain the accepted layered tree positions.
 var trees := [
  [Vector2(-16.25,8.9),Vector3(.50,.62,.58)], [Vector2(16.65,9.0),Vector3(.42,.53,.48)],
  [Vector2(-12.5,-2.7),Vector3(.74,.95,.70)], [Vector2(16.85,-6.7),Vector3(.63,.82,.69)],
  [Vector2(-12.3,-10.3),Vector3(.82,.93,.82)], [Vector2(-9.3,-18.0),Vector3(.86,.90,.96)],
  [Vector2(-4.0,-20.4),Vector3(1.08,.85,.90)], [Vector2(2.65,-18.1),Vector3(.82,.98,.82)],
  [Vector2(10.9,-17.15),Vector3(.90,.88,.90)], [Vector2(15.45,-11.7),Vector3(.72,.88,.78)],
  [Vector2(-12.7,-20.6),Vector3(.55,.55,.58)], [Vector2(-10.0,-21.7),Vector3(.86,.83,.95)],
  [Vector2(-.7,-20.65),Vector3(1.1,.75,.92)], [Vector2(7.3,-22.1),Vector3(.82,.90,1.10)], [Vector2(14.3,-19.9),Vector3(.93,.79,.95)]]
 var species := [0,0,0,2,0,0,2,0,0,1,2,0,0,2,0]
 for i in trees.size():
  var p: Vector2 = trees[i][0]
  if Layout.FIELD_LAND.grow(.70).has_point(p):continue
  if not preload("res://scripts/compact_land.gd").contains(p):continue
  var tree := model("oak_%d" % species[i],ground_position(p),1.0,rng.randf()*TAU)
  tree.scale = trees[i][1]
  tree.name = "ForestLayer%d" % i
  if i < 10:
   for j in 2:
    var q := p+Vector2(rng.randf_range(-1.2,1.2),rng.randf_range(-.8,.8))
    if Layout.FIELD_LAND.grow(.70).has_point(q) or not preload("res://scripts/compact_land.gd").contains(q):continue
    model("bush",ground_position(q),rng.randf_range(.55,.85),rng.randf()*TAU)
 for p in [Layout.HOUSE+Vector2(-1.65,2.35)*Layout.HOUSE_SCALE,Layout.HOUSE+Vector2(1.62,2.35)*Layout.HOUSE_SCALE,Vector2(6.8,6.8),Vector2(-8.8,1.2)]:
  model("flowers",ground_position(p),.65,rng.randf()*TAU)

func _pond(rng: RandomNumberGenerator) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var outline:=Layout.pond_outline()
 var surface: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/water_surface.json"))
 for face in range(0,surface["indices"].size(),3):
  var centre:=Vector2.ZERO
  var triangle: Array=[]
  for i in 3:
   var v: Array=surface["vertices"][int(surface["indices"][face+i])]
   triangle.append(v)
   centre+=Vector2(v[0],v[2])/3.
  if Wilds.signed_shore(centre)<-.13:continue
  for v in triangle:
   var column:=clampf(float(v[1])-height_at(v[0],v[2]),.0,1.0)
   st.set_uv(Vector2(v[3],v[4]));st.set_color(Color(v[5],column,v[5]));st.set_normal(Vector3.UP)
   st.add_vertex(Vector3(v[0],v[1],v[2]))
 st.generate_normals()
 var node := MeshInstance3D.new()
 node.mesh = st.commit()
 node.material_override = water_material
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(node)
 node.name = "PondSurface"
 pond_surface=node
 _make_pond_fish()
 for data in [[Vector2(-10.25,4.8),.80,.4],[Vector2(-13.7,3.4),.85,-.5],[Vector2(-12.8,6.5),.70,1.3]]:
  model("lotus_cluster",Vector3(data[0].x,Layout.POND_WATER_Y+.015,data[0].y),data[1],data[2])
 for i in 15:
  var index:=int(i*outline.size()/15.0)
  var tangent: Vector2=(outline[(index+1)%outline.size()]-outline[posmod(index-1,outline.size())]).normalized()
  var p: Vector2=outline[index]+Vector2(tangent.y,-tangent.x)*rng.randf_range(.18,.30)
  if i in [2,3,7,8,12]:continue
  if absf(p.x-POND.x)<1.65 and p.y<1.85:continue # Keep the duck-house landing and ramp free of shore rocks.
  if absf(p.x-POND.x)<1.05 and p.y>7.50 and p.y<9.2:continue
  var near_lotus:=false
  for plant in [Vector2(-10.25,4.8),Vector2(-13.7,3.4),Vector2(-12.8,6.5)]:
   if p.distance_to(plant)<1.55:near_lotus=true
  if near_lotus:continue
  var rock := model("rock_%d" % (i%3),Vector3(p.x,height_at(p.x,p.y)-.06,p.y),rng.randf_range(.38,.72),rng.randf()*TAU)
  rock.scale.y *= .6
 # A short timber fishing deck, safely outside the animal enclosure.
 _fishing_deck()

func _fishing_deck() -> void:
 var level:=maxf(height_at(POND.x,7.72),height_at(POND.x,8.98))+.055
 # The fence shader reads local Y as the grain axis. Tip the finished planks
 # across the bank, retaining the original 1.55 m span and 20 mm board gaps.
 var rim:=PackedVector3Array([
  Vector3(.039,.775,-.095),Vector3(.050,.764,-.084),Vector3(.050,.764,.084),Vector3(.039,.775,.095),
  Vector3(-.039,.775,.095),Vector3(-.050,.764,.084),Vector3(-.050,.764,-.084),Vector3(-.039,.775,-.095)])
 var grain:=[.0,.04,.53,.57,.79,.83,1.32,1.36,1.58]
 var cap:=[0,1,2,0,2,3,0,3,4,0,4,7,4,5,6,4,6,7]
 var boards:=SurfaceTool.new()
 boards.begin(Mesh.PRIMITIVE_TRIANGLES)
 boards.set_smooth_group(-1)
 var pins: Array[Transform3D]=[]
 for i in 7:
  var offset:=Vector3(0,0,i*.21)
  # Offset grain rather than repeating one knot seven times. No scene RNG.
  var uv_offset:=Vector2(i*.317,i*.137)
  for j in rim.size():
   for corner in [0,1,2,0,2,3]:
    var side:=j+(1 if corner==1 or corner==2 else 0)
    var v:=rim[side%rim.size()]
    if corner<2:v.y=-v.y
    boards.set_uv(uv_offset+Vector2(grain[side],.5+v.y/1.55))
    boards.add_vertex(offset+v)
  for sign_y in [-1.,1.]:
   for k in cap.size():
    var v:=rim[cap[k if sign_y>0 else cap.size()-1-k]]
    v.y*=sign_y
    boards.set_uv(Vector2(.5+v.x*4.,.5+v.z*4.))
    boards.add_vertex(offset+v)
   pins.append(Transform3D(Basis.IDENTITY,Vector3(POND.x+sign_y*.64,level+.0505,7.72+offset.z)))
 boards.generate_normals()
 boards.index()
 var deck:=MeshInstance3D.new()
 deck.name="PondDeckPlanks"
 deck.mesh=boards.commit()
 deck.material_override=_fence_material()
 deck.rotation.z=PI*.5
 deck.position=Vector3(POND.x,level,7.72)
 add_child(deck)
 # Seat both longitudinal bearers into the piles and the underside of the planks.
 var frame: Array[Transform3D]=[]
 for x in [POND.x-.64,POND.x+.64]:
  frame.append(Transform3D(Basis.from_scale(Vector3(.105,.08,1.39)),Vector3(x,level-.088,8.35)))
  for z in [7.72,8.98]:
   frame.append(Transform3D(Basis.from_scale(Vector3(.12,.65,.12)),Vector3(x,level-.45,z)))
 _instances(frame,BoxMesh.new(),material("deckpost",Color("806343"))).name="PondDeckSupport"
 var pin:=CylinderMesh.new()
 pin.radial_segments=6
 pin.rings=0
 pin.cap_bottom=false
 pin.top_radius=.013
 pin.bottom_radius=.017
 pin.height=.005
 _instances(pins,pin,material("deck_pin",Color("634d39"),.65)).name="PondDeckPins"

func _make_pond_fish() -> void:
 var source: Node3D = load("res://assets/environment/river_minnow.glb").instantiate()
 var mesh := _bake_mesh(source)
 source.free()
 var mm := MultiMesh.new()
 mm.transform_format = MultiMesh.TRANSFORM_3D
 mm.use_custom_data = true
 mm.mesh = mesh
 mm.instance_count = 6
 fish_material = ShaderMaterial.new()
 fish_material.shader = load("res://shaders/pond_fish.gdshader")
 pond_fish = MultiMeshInstance3D.new()
 pond_fish.name = "SwimmingFishShadows"
 pond_fish.multimesh = mm
 pond_fish.material_override = fish_material
 pond_fish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(pond_fish)
 pond_school=preload("res://scripts/fish_school.gd").new()
 pond_school.setup(self,pond_fish,false)

func _update_pond_fish() -> void:
 if pond_school:pond_school.advance_to(_clock)

func _plots() -> void:
 garden = preload("res://scripts/garden.gd").new()
 add_child(garden);garden.setup(self)

func plot_position(i: int) -> Vector3:
 while _plot_positions.size() <= i:
  _plot_positions.append(ground_position(Layout.plot_center(_plot_positions.size())))
 return _plot_positions[i]+buildings.displacement(Layout.field_building(Layout.field_for_plot(i)))

func _bake_mesh(node: Node3D,parent_transform: Transform3D = Transform3D.IDENTITY) -> Mesh:
 var acc := parent_transform*node.transform
 if node is MeshInstance3D:
  var st := SurfaceTool.new()
  st.append_from(node.mesh,0,acc)
  return st.commit()
 for child in node.get_children():
  if child is Node3D:
   var found := _bake_mesh(child,acc)
   if found:return found
 return null

## The border GLB runs U=1 at each blade foot to U=0 at its own tip, while
## V crosses the blade. Fix the bend axis on just the exported render copy,
## leaving its source, topology, transforms and the procedural LODs untouched.
static func _rooted_grass_blade(source:Mesh)->ArrayMesh:
 var channels:=source.surface_get_arrays(0)
 var uv:PackedVector2Array=channels[Mesh.ARRAY_TEX_UV]
 for i in uv.size():
  uv[i]=Vector2(uv[i].x,clampf(1.-uv[i].x,0.,1.))
 channels[Mesh.ARRAY_TEX_UV]=uv
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,channels)
 return mesh

func _grass(rng: RandomNumberGenerator) -> void:
 # Follow the same centreline that paints the trail. Trim only after all RNG
 # draws for a clump, leaving every off-trail blade and wilds seed unchanged.
 var trail:=Wilds.harbor_route()
 var blade_scene: Node3D = load("res://assets/grass_blade.glb").instantiate()
 var border_blade := _rooted_grass_blade(_bake_mesh(blade_scene))
 blade_scene.free()
 var blade := _short_grass_mesh()
 var pasture_tiers:Array[Mesh]=[blade,_short_grass_mesh(12,2),_short_grass_mesh(12,1)]
 grass_material = ShaderMaterial.new()
 grass_material.shader = load("res://shaders/grass.gdshader")
 _configure_meadow(grass_material)
 grass_material.set_shader_parameter("landscape_edge",load("res://assets/terrain/compact_land_field.png"))
 grass_contacts = preload("res://scripts/grass_interaction.gd").new()
 grass_material.set_shader_parameter("contact_field",grass_contacts.texture)
 grass_material.set_shader_parameter("contact_bounds",grass_contacts.BOUNDS)
 for cz in 6:
  for cx in 8:
   var transforms: Array[Transform3D] = []
   for j in 1250:
    var x := -16.2+cx*4.05+rng.randf()*4.05
    var z := -12.4+cz*4.13+rng.randf()*4.13
    if not grass_allowed(x,z):continue
    var patch := sin(x*.58+z*.31)*cos(z*.51-x*.18)
    if rng.randf() < .07-patch*.06:continue
    var lawn_blend := smoothstep(.5,3.3,maxf(absf(x+.45)-6.1,absf(z-1.2)-2.5))
    var s := rng.randf_range(.72,1.14)*lerpf(1.0,1.28,lawn_blend)
    var b := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(s,s*rng.randf_range(.75,1.05),s))
    if z < -6. and x > -10. and x < 1. and Wilds.harbor_route_distance(Vector2(x,z),trail)<.58:continue
    # Consume all ordinary scene RNG first; clipping one clump must not reroll
    # distant trees, rocks or every subsequent grass patch.
    if preload("res://scripts/j10_creek_verge.gd").clears_grass(Vector2(x,z)):continue
    transforms.append(Transform3D(b,Vector3(x,height_at(x,z)-.006,z)))
   var chunk := _instances(transforms,blade,grass_material,false)
   chunk.name = "Grass_%d_%d" % [cx,cz]
   chunk.extra_cull_margin = .50
   grass_chunks.append(chunk)
   _register_grass_lod(chunk,pasture_tiers)
 # Keep the tutorial's long blades as accents at the woodland edge.
 var edge_grass: Array[Transform3D] = []
 for i in 3400:
  var x := rng.randf_range(-16.1,16.1)
  var z := rng.randf_range(-12.4,12.0)
  if absf(x)<11.8 and z > -8.7:continue
  if not grass_allowed(x,z):continue
  var s := rng.randf_range(.18,.30)
  var blade_turn:=Basis(Vector3.UP,rng.randf()*TAU)
  if z < -6. and x > -10. and x < 1. and Wilds.harbor_route_distance(Vector2(x,z),trail)<.63:continue
  if preload("res://scripts/j10_creek_verge.gd").clears_grass(Vector2(x,z)):continue
  edge_grass.append(Transform3D(blade_turn.scaled(Vector3(s,s*.82,s)),Vector3(x,height_at(x,z)-.01,z)))
 var edge_chunk := _instances(edge_grass,border_blade,grass_material,false)
 edge_chunk.name = "WoodlandGrass"
 edge_chunk.extra_cull_margin = .50
 grass_chunks.append(edge_chunk)
 # Patchy undergrowth extends through the rear woodland, without a second ground plane.
 forest_grass_material=grass_material.duplicate();forest_grass_material.set_shader_parameter("woodland_sward",true)
 forest_grass_contacts=preload("res://scripts/grass_interaction.gd").new(Vector4(-25.,-27.,43.,19.))
 forest_grass_material.set_shader_parameter("contact_field",forest_grass_contacts.texture)
 forest_grass_material.set_shader_parameter("contact_bounds",forest_grass_contacts.bounds)
 var forest_blade:=_short_grass_mesh(8)
 var forest_tiers:Array[Mesh]=[forest_blade,_short_grass_mesh(8,2),_short_grass_mesh(8,1)]
 for cz in 8:
  for cx in 7:
   var transforms: Array[Transform3D]=[]
   for j in 1100:
    var p:=Vector2(-24.8+cx*6.05+rng.randf()*6.05,-25.8+cz*4.45+rng.randf()*4.45)
    if Rect2(-14.6,-10.75,29.2,21.5).has_point(p):continue
    if not grass_allowed(p.x,p.y):continue
    var margin:float=minf(minf(p.x+16.2,16.2-p.x),minf(p.y+12.4,12.38-p.y))
    var transition:float=1.0-smoothstep(1.45,3.8,absf(margin))
    var habitat:float=.5+.5*sin(p.x*.83+p.y*.46)*cos(p.y*.77-p.x*.29)
    if rng.randf()>lerpf(.27+.28*habitat,.95,transition):continue
    var s:=rng.randf_range(.92,1.42)
    var blade_turn:=Basis(Vector3.UP,rng.randf()*TAU)
    if p.y < -6. and p.x > -10. and p.x < 1. and Wilds.harbor_route_distance(p,trail)<.58:continue
    if preload("res://scripts/j10_creek_verge.gd").clears_grass(p):continue
    transforms.append(Transform3D(blade_turn.scaled(Vector3(s,s*.84,s)),Vector3(p.x,height_at(p.x,p.y)-.006,p.y)))
   if transforms.is_empty():continue
   var chunk:=_instances(transforms,forest_blade,forest_grass_material,false);chunk.name="ForestSward_%d_%d"%[cx,cz];chunk.extra_cull_margin=.5
   grass_chunks.append(chunk)
   _register_grass_lod(chunk,forest_tiers)
 _grass_verge_groups(rng)

func _grass_verge_groups(rng: RandomNumberGenerator) -> void:
 var transforms: Array[Transform3D]=[]
 # Small readable patches at lived-in boundaries. Their centres stay outside
 # road shoulders, gateways, ramps, feeders and the raised soil beds.
 for centre in [Vector2(-1.55,9.5),Vector2(.55,9.5),Vector2(-8.7,8.0),Vector2(-8.8,4.7),Vector2(-1.75,5.7),Vector2(.45,5.8),Vector2(7.2,6.7),Vector2(8.6,4.8),Vector2(-7.4,-5.0),Vector2(5.6,-8.5),Vector2(-10.5,-10.9),Vector2(6.7,-11.7),Vector2(-5.1,-13.5),Vector2(16.5,2.9)]:
  for j in 28:
   var p: Vector2=centre+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*.55
   if not grass_allowed(p.x,p.y):continue
   var size:=rng.randf_range(.90,1.40)
   transforms.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size,size*.9,size)),ground_position(p)-Vector3(0,.006,0)))
 var group:=_instances(transforms,_short_grass_mesh(9),grass_material,false)
 group.name="LivedInVergeGrass";group.extra_cull_margin=.5;grass_chunks.append(group)

func _register_grass_lod(chunk: MultiMeshInstance3D, meshes: Array) -> void:
 if chunk.multimesh.instance_count==0:return
 # These terrain tiles never move, even when a user moves a building. The
 # building/path masks still use the same instance roots in every tier.
 var box:=chunk.global_transform*chunk.get_aabb()
 _grass_lod_tiles.append({"chunk":chunk,"center":box.get_center(),"half":box.size*.5+Vector3.ONE*.5,"meshes":meshes,"tier":0})

func _update_grass_mesh_detail() -> void:
 var distant:=camera.size>=(20. if _distant_grass else 22.)
 var ortho:=camera.projection==Camera3D.PROJECTION_ORTHOGONAL
 var viewport:=camera.get_viewport()
 # Stretch reports canvas coordinates, and ViewportTexture.size can be
 # smaller than the exported frame on Windows. Use the live window size.
 var viewport_size:=Vector2(viewport.size) if viewport is Window else viewport.get_texture().get_size()
 if viewport_size.y<=0.:viewport_size=viewport.get_visible_rect().size
 var pixels:=viewport_size.y if camera.keep_aspect==Camera3D.KEEP_HEIGHT else viewport_size.x
 var camera_scale:=pixels/(2.*tan(deg_to_rad(camera.fov)*.5))
 var cam:=camera.global_transform
 var view:=-cam.basis.z.normalized()
 # Do not revisit all tiles for tiny follow-camera changes. Hysteresis below
 # is larger than this gate to keep the silhouette stable while walking.
 if (ortho==_grass_lod_ortho and distant==_distant_grass and is_equal_approx(camera_scale,_grass_lod_scale)
  and (ortho or (_grass_lod_origin.distance_squared_to(cam.origin)<.20 and _grass_lod_view.dot(view)>.9994))):return
 _distant_grass=distant
 _grass_lod_ortho=ortho
 _grass_lod_origin=cam.origin
 _grass_lod_view=view
 _grass_lod_scale=camera_scale
 var weights:=view.abs()
 # Root and tip positions match exactly between tiers. Only the curve
 # between them changes, so compare that error in screen space rather than
 # dropping instances. Use the nearest corner of the whole wind-expanded
 # tile to keep nearby tips detailed, not merely the tile's center.
 var middle:=maxf(13.,camera_scale*.007/.62)
 var shallow:=maxf(24.,camera_scale*.019/.62)
 for tile in _grass_lod_tiles:
  var tier:int=tile.tier
  var aim:int=1 if distant else 0
  if not ortho:
   var depth:float=(Vector3(tile.center)-cam.origin).dot(view)-Vector3(tile.half).dot(weights)
   if depth>shallow+(0. if tier==2 else 3.):aim=2
   elif depth>middle+(0. if tier>=1 else 2.):aim=1
   else:aim=0
  if tier==aim:continue
  tile.tier=aim
  tile.chunk.multimesh.mesh=tile.meshes[aim]

func _short_grass_mesh(leaf_count: int=12,segments: int=3) -> ArrayMesh:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Each resolution keeps the same grass tuft, leaf roots and tips.
 for leaf in leaf_count:
  var angle := leaf*2.39996
  var forward := Vector3(sin(angle),0,cos(angle))
  var side := Vector3(cos(angle),0,-sin(angle))
  var root := forward*(.026+sqrt(leaf/11.0)*.115)
  var length := .065+(leaf%5)*.012
  for segment in segments:
   var a := float(segment)/segments
   var b := float(segment+1)/segments
   var ca := root+Vector3.UP*(length*a)+forward*(a*a*.049)
   var cb := root+Vector3.UP*(length*b)+forward*(b*b*.049)
   var wa := .007*(1.0-a*.91)
   var wb := .007*(1.0-b*.91)
   for p in [ca-side*wa,cb+side*wb,ca+side*wa,ca-side*wa,cb-side*wb,cb+side*wb]:
    st.set_normal(Vector3.UP)
    st.set_uv(Vector2(0,p.y/.14))
    st.add_vertex(p)
 st.index()
 return st.commit()

func grass_allowed(x: float,z: float) -> bool:
 if homestead and homestead.clears_grass(Vector2(x,z)):return false
 for cap in [Vector4(-16.4,-18.5,.68,.49),Vector4(-17.0,-19.25,.57,.42),Vector4(-15.5,-18.9,.49,.36)]:
  if Vector2((x-cap.x)/cap.z,(z-cap.y)/cap.w).length()<.87:return false
 if Rect2(Layout.WAREHOUSE-Vector2(2.55,.18),Vector2(5.10,3.98)).has_point(Vector2(x,z)):return false
 if not preload("res://scripts/compact_land.gd").contains(Vector2(x,z)):return false
 if Stream.sample(Vector2(x,z)).x<.22 or Stream.inlet_distance(Vector2(x,z))<.18:return false
 if x< -13.5 and z< -3.0 and Stream.sample(Vector2(x,z)).x<2.0 and meadow_normal(x,z).y<.60:return false
 if chicken_sand_weight(x,z)>.32:return false
 if _path_mask.has(Vector2i(floori(x/.16),floori(z/.16))):return false
 if Layout.pond_distance(Vector2(x,z))<.18:return false
 if Layout.duck_rect(Rect2(-1.95,-.2,3.90,Layout.DUCK_HOME.ramp_end+.30)).has_point(Vector2(x,z)):return false
 if Rect2(POND.x-.95,7.60,1.90,1.65).has_point(Vector2(x,z)):return false
 var p := Vector2(x,z)
 for rectangle in _vegetation_rects:
  if rectangle.grow(.14).has_point(p):return false
 if pig_mud_weight(x,z)>.58:return false
 if Rect2(Layout.HOUSE-Vector2(2.18,1.93)*Layout.HOUSE_SCALE,Vector2(4.36,4.55)*Layout.HOUSE_SCALE).has_point(p):return false
 if p.distance_to(Layout.MILL)<.93:return false
 for zone in Layout.SHELTERS:
  var data: Dictionary = Layout.SHELTERS[zone]
  var anchor: Vector2 = data["position"]
  var width: float = data.get("pad_width",data["width"])
  if Rect2(anchor-Vector2(width*.5+.28,.30),Vector2(width+.56,data["depth"]+.58)).has_point(p):return false
 for data in Layout.PET_HOMES.values():
  var anchor: Vector2 = data["position"]
  if Rect2(anchor-Vector2(data["width"]*.5+.35,.35),Vector2(data["width"]+.70,data["depth"]+.95)).has_point(p):return false
 for facility in facilities:
  var half: Vector2 = facility["half"]+Vector2(.17,.17)
  var offset := p-Vector2(facility["position"])
  if absf(offset.x)<half.x and absf(offset.y)<half.y:return false
 return true

func update_grass_contacts(delta: float,animals: Array) -> void:
 if Farm.paused:return
 _land_animals.clear()
 for animal in animals:
  if animal.data["type"] != "duck":_land_animals.append(animal)
 grass_contacts.update(delta,_land_animals)
 if forest_grass_contacts and details and details.wildlife.visible:forest_grass_contacts.update(delta,details.wildlife.contact_records())
 var wakes:=PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO]);var index:=0
 for animal in animals:
  if animal.data["type"]!="duck" or index>=3:continue
  var point:=Vector2(animal.position.x,animal.position.z)
  var previous: Vector2=_duck_water_previous.get(animal.animal_id,point)
  var velocity: Vector2=(point-previous)/maxf(delta,.0001)
  if not duck_waterways.swimming(point):velocity=Vector2.ZERO
  wakes[index]=Vector4(point.x,point.y,velocity.x,velocity.y)
  _duck_water_previous[animal.animal_id]=point;index+=1
 water_material.set_shader_parameter("duck_wakes",wakes)

func _rain() -> void:
 pass

func _decorations() -> void:
 var lamps := Node3D.new()
 lamps.name = "EveningLanterns"
 add_child(lamps)
 for p in Layout.COURTYARD_LAMPS:
  var h=height_at(p.x,p.y)
  cube(Vector3(p.x,h+.45,p.y),Vector3(.065,.90,.065),material("lampwood",Color("7c6244")),lamps)
  model("night_lantern",Vector3(p.x,h+.89,p.y),.75,0.,lamps)
  var light=OmniLight3D.new();lamps.add_child(light);light.position=Vector3(p.x,h+1.06,p.y);light.omni_range=2.9;light.light_color=Color("ffca78");windows.append(light)
 decoration_nodes["lanterns"] = lamps
 var garden_root := Node3D.new()
 add_child(garden_root)
 for i in 11:
  var p := Vector2(-4.8+i*.9,8.8+sin(i)*.45)
  if RoadContract.all_edge(p)>.35 and not Rect2(Layout.PICKUP-Vector2(1.5,2.05),Vector2(3.,4.1)).has_point(p) and not _path_mask.has(Vector2i(floori(p.x/.16),floori(p.y/.16))):model("flowers",Vector3(p.x,height_at(p.x,p.y),p.y),1.05,i*.7,garden_root)
 decoration_nodes["garden"] = garden_root

func set_wilds_visible(enabled: bool) -> void:
 _miniature=not enabled
 if _miniature:_mini_bay_free=_compact_bay_clear()
 if service_roads:service_roads.set_full_view(enabled)
 _refresh_road_layout()
 _drive_pickup()
 for node in expansion_nodes:
  if is_instance_valid(node):node.visible=enabled
 if is_instance_valid(desktop_pasture_ground):desktop_pasture_ground.visible=not enabled
 if is_instance_valid(creek_crossing):creek_crossing.visible=true
 if homestead:homestead.refresh()

func _pickup_reject(message:String)->bool:
 pickup_street_issue=message
 return false

func _pickup_street_safe()->bool:
 pickup_street_issue=""
 # Inspect the final restored scene. Existing custom roads can remain on the
 # public lane. Never place a parked truck over a user's structure/decor/tile.
 var park:=Rect2(Layout.PICKUP-Layout.PICKUP_HALF,Layout.PICKUP_HALF*2.)
 if Farm.yard.overlaps(park):return _pickup_reject("owned paving in garage")
 for i in 97:
  var pos:=pickup_street_pose(i/96.)
  var center:=Vector2(pos.x,pos.y)
  # A maximum service envelope (all upgraded vehicle classes fit) plus
  # the currently assembled actor's actual rotated contact pieces.
  var polygons:Array=[Rect2(Vector2(-1.18,-2.05),Vector2(2.36,4.10))]
  for hull:AABB in pickup_model.contact.boxes:
   polygons.append(Rect2(Vector2(hull.position.x,hull.position.z),Vector2(hull.size.x,hull.size.z)))
  for local:Rect2 in polygons:
   var corners:=[local.position,Vector2(local.end.x,local.position.y),local.end,Vector2(local.position.x,local.end.y)]
   var points:=PackedVector2Array()
   for corner:Vector2 in corners:points.append(center+corner.rotated(-pos.z))
   var r:=Rect2(points[0],Vector2.ZERO)
   for point:Vector2 in points:r=r.expand(point)
   for id in buildings.sites:
    for part:Rect2 in buildings.sites[id].parts:
     if buildings.translated_rect(id,part).intersects(r):return _pickup_reject("sample %d site %s %s"%[i,id,buildings.translated_rect(id,part)])
   for decor:Dictionary in Farm.progress_data.get("decor",[]):
    var p:=Vector2(decor.x,decor.z)
    var radius:float=Farm.journey.DECOR.get(decor.get("key",""),{}).get("radius",.4)
    if r.grow(radius).has_point(p):return _pickup_reject("sample %d owned furniture at %s"%[i,p])
   for prop:Rect2 in buildings._obstacles:
    if prop.is_equal_approx(park):continue # ONLY the actual authored vehicle reservation
    if r.intersects(prop):return _pickup_reject("sample %d fixed %s vehicle %s"%[i,prop,r])
 return true

func _resolve_pickup_site()->void:
 pickup_uses_street=_pickup_street_safe()
 var pos:=Layout.PICKUP if pickup_uses_street else Layout.LEGACY_PICKUP
 pickup_parking=ground_position(pos)-Vector3.UP*.075
 if not pickup_uses_street:
  _paths()
  # Preserve the longstanding visual delivery run when a player-owned bay
  # forces the vehicle back. The expanded hall must not cut across that run.
  buildings.reserve_fixed(Rect2(pos-Layout.PICKUP_HALF,Layout.PICKUP_HALF*2.+Vector2(0,6.)))
 _drive_pickup()

func pickup_street_pose(travel:float)->Vector3:
 return Layout.pickup_pose(travel)

func _update_pickup() -> void:
 if not pickup_model:return
 var transport=Farm.pickup
 var spec: Dictionary=transport.data()
 pickup_model.configure(transport.appearance(),spec["engine"],spec["rack"],transport.selected())
 var count:=int(Farm.delivery.get("live_transfer",false))
 for quantity in Farm.delivery.get("cargo",{}).values():count+=int(quantity)
 pickup_model.show_load(count)
 _drive_pickup()

func _compact_bay_clear()->bool:
 # Full-world building placements and saves are never altered by a display toggle.
 var bay:=Rect2(Layout.LEGACY_PICKUP-Vector2(1.12,2.03),Vector2(2.24,4.06))
 if Farm.yard.overlaps(bay):return false
 for d:Dictionary in Farm.progress_data.get("decor",[]):
  var r:float=Farm.journey.DECOR.get(d.get("key",""),{}).get("radius",.4)
  if bay.grow(r).has_point(Vector2(d.x,d.z)):return false
 for id:String in buildings.sites:
  if buildings.footprint(id).intersects(bay):return false
 return true

func _compact_vehicle_grounded(p:Vector2)->bool:
 # Use the chosen vehicle's actual bumpers and cargo bed, not the largest tier's garage.
 for hull:AABB in pickup_model.contact.boxes:
  for x:float in [hull.position.x,hull.end.x]:
   for z:float in [hull.position.z,hull.end.z]:
    if not preload("res://scripts/compact_land.gd").contains(p+Vector2(x,z).rotated(.12)):return false
 return true

func _drive_pickup(delta: float=0.) -> void:
 if not pickup_model:return
 var street:=pickup_uses_street and not _miniature
 var base:=ground_position(Layout.LEGACY_PICKUP)-Vector3.UP*.075 if _miniature else pickup_parking
 if street:base=walk_position(Layout.PICKUP)-Vector3.UP*.075
 if _miniature and not _mini_bay_free:
  pickup_model.hide();return
 if Farm.delivery.is_empty():
  _pickup_sample=-1.
  pickup_model.visible=true
  pickup_model.position=base
  pickup_model.rotation.y=Layout.PICKUP_YAW if street else -.12
  return
 var duration: float=Farm.pickup.duration(Farm.delivery)
 var sample:=clampf(float(Farm.delivery.get("seconds",0.)),0.,duration)
 var entry:=minf(1.05,duration*.16)
 # Farm settles shipments at half-second ticks. Move the visible model
 # and its hull together between ticks instead of jumping several metres.
 # Re-anchor under cover offscreen, or immediately on a load/time jump.
 if sample!=_pickup_sample:
  if sample>_pickup_sample or _pickup_sample-sample>.65 or _pickup_eta==_pickup_sample or duration-sample>entry+.65:
   _pickup_eta=sample
  _pickup_sample=sample
 if not Farm.paused:_pickup_eta=maxf(_pickup_eta-delta,maxf(0.,sample-.65))
 var remaining:=_pickup_eta
 var elapsed:=duration-remaining
 pickup_model.visible=elapsed<entry or remaining<entry
 if not pickup_model.visible:return
 var travel:=elapsed/entry if elapsed<entry else remaining/entry
 var offset:=6.*smoothstep(0.,1.,travel)
 var destination:=Vector2(base.x,base.z+offset)
 if street:
  var pose:=pickup_street_pose(smoothstep(0.,1.,travel))
  destination=Vector2(pose.x,pose.y)
  pickup_model.rotation.y=pose.z
 if not street:pickup_model.rotation.y=-.12
 if _miniature and not _compact_vehicle_grounded(destination):
  pickup_model.hide();return
 pickup_model.position=(walk_position(destination) if street else ground_position(destination))-Vector3.UP*.075

func update_state() -> void:
 if homestead:homestead.refresh()
 if additions:additions.tick()
 if kitchen:kitchen.tick()
 if apiary:apiary.tick(0.)
 if trough_levels:trough_levels.tick()
 _update_pickup()
 if garden:garden.refresh()
 if outpost_view:outpost_view.refresh()
 for key in decoration_nodes:decoration_nodes[key].visible = Farm.decorations.get(key,false)
 if _grass_setting!=str(Farm.quality):
  _grass_setting=str(Farm.quality)
  for c in grass_chunks:c.multimesh.visible_instance_count = -1 if Farm.quality == 1 else int(c.multimesh.instance_count*.60)

# Advect a single patch of wind past every plant. Integrating the direction
# instead of multiplying it by uptime avoids a jump on weather/slider changes.
func _valley_flow(delta: float,raining: bool) -> Vector4:
 var angle:=deg_to_rad(clampf(Farm.rain_direction,-55.,55.))
 var target:=Vector2(sin(angle)*2.85,.67).limit_length(1.58) if raining else Vector2(-.92,.36)
 if _wind_force==Vector2.ZERO:_wind_force=target
 if not Farm.paused and delta>0.:
  var before:=_wind_force
  _wind_force=target+(before-target)*exp(-delta*2.)
  # Exact integral of this exponential; the shader's frequencies are n/32.
  _wind_drift=(_wind_drift+(target*delta+(before-_wind_force)*.5)*2.35).posmod(TAU*32.)
 return Vector4(_wind_drift.x,_wind_drift.y,_wind_force.x,_wind_force.y)

func tick(delta: float) -> void:
 _update_grass_mesh_detail()
 if homestead:homestead.workstations.animate(delta)
 _drive_pickup(delta)
 if apiary:apiary.tick(delta)
 if kitchen:kitchen.tick(delta)
 if _forest_chunks.is_empty():
  for chunk in grass_chunks:
   if String(chunk.name).begins_with("ForestSward"):_forest_chunks.append(chunk)
 if not _forest_chunks.is_empty():
  var forest_visible: bool = background_land.visible
  for chunk in _forest_chunks:chunk.visible=forest_visible
 if not Farm.paused:
  _clock += delta
  if rotor:rotor.rotate_z(delta * (.22 if Farm.weather == "rain" else .12))
 if rain_shelters:rain_shelters.tick(delta)
 var raining: bool = Farm.weather == "rain"
 var flow:=_valley_flow(delta,raining)
 if garden:garden.tick(flow)
 var wind_key: float = 1.0 if raining else 0.0
 var wind_changed: bool = wind_key != _wind_key
 _wind_key = wind_key
 if flow!=_published_breeze:
  _published_breeze=flow
  RenderingServer.global_shader_parameter_set(&"valley_flow",flow)
 ground_material.set_shader_parameter("breeze_time",_clock)
 path_material.set_shader_parameter("breeze_time",_clock)
 for m in [water_material,container_water_material,lake_water_material]:
  if m==null:continue
  m.set_shader_parameter("breeze_time",_clock)
  if wind_changed:m.set_shader_parameter("wind_strength",1.4 if raining else 1.0)
 if fish_material:fish_material.set_shader_parameter("breeze_time",_clock)
 _update_pond_fish()
 if rain:rain.speed_scale = 0.0 if Farm.paused else 1.0
 if rain:rain.emitting = Farm.weather == "rain"
 var hour := Farm.minute / 60.0
 var daylight := Art.daylight(hour)
 if has_meta("cut_earth_material"):get_meta("cut_earth_material").set_shader_parameter("daylight",daylight)
 if details:details.tick(daylight,_clock,delta)
 water_material.set_shader_parameter("daylight",daylight)
 container_water_material.set_shader_parameter("daylight",daylight)
 if lake_water_material:lake_water_material.set_shader_parameter("daylight",daylight)
 _update_lighting(hour,daylight,raining,delta)

func _update_lighting(hour: float,daylight: float,raining: bool,delta: float) -> void:
 # A loaded rainy farm starts under cloud. Live showers roll in ahead of
 # puddles and clear while the road is still wet, without changing the save.
 var target:=1.0 if raining else 0.0
 if _cloud_cover<0.0:_cloud_cover=target
 elif not Farm.paused:_cloud_cover=move_toward(_cloud_cover,target,delta*(.25 if raining else .125))
 var stamp:=Vector3(Farm.minute,roundf(_cloud_cover*64.),Farm.quality)
 if stamp==_lighting_stamp:return
 if stamp.z!=_lighting_stamp.z:
  sun.shadow_enabled=Farm.quality==1
  environment.ssao_enabled=Farm.quality==1
 _lighting_stamp=stamp
 _apply_sky(hour,daylight,smoothstep(0.,64.,stamp.y))

func _apply_sky(hour: float,daylight: float,cloud: float) -> void:
 # Keep the original noon key. A shallow, periodic arc stays above the tree
 # line, with no shadow flip at midnight or new light / post-process pass.
 var arc:=sin((hour-12.5)*TAU/24.)
 var angle:=Vector3(-48.+15.*arc*arc,-142.+28.*arc,0.)
 if not sun.rotation_degrees.is_equal_approx(angle):sun.rotation_degrees=angle
 var dawn:=smoothstep(5.5,6.85,hour)*(1.-smoothstep(6.85,9.,hour))
 var honey:=smoothstep(15.8,18.25,hour)*(1.-smoothstep(18.25,19.85,hour))
 var blue:=smoothstep(18.6,19.8,hour)*(1.-smoothstep(19.8,21.7,hour))
 var direct:=Color("b4c6f7").lerp(Art.DAY_KEY,daylight)
 direct=direct.lerp(Art.DAWN_KEY,dawn).lerp(Color("ffbf7b"),honey)
 sun.light_color=direct.lerp(Color("b2bdfa"),blue).lerp(Color("ceddee"),cloud*daylight)
 sun.light_energy=(lerpf(.27,1.38,daylight)+.10*dawn+.19*honey)*lerpf(1.,.63,cloud)
 sun.shadow_opacity=lerpf(1.,.69,cloud)
 var fill:=Color("96a9c9").lerp(Art.DAY_FILL,daylight)
 fill=fill.lerp(Art.DAWN_FILL,dawn).lerp(Color("babbda"),honey).lerp(Color("a2b4de"),blue)
 environment.ambient_light_color=fill.lerp(Color("c2d7e7"),cloud*daylight)
 environment.ambient_light_energy=lerpf(.375,.38,daylight)+.07*dawn+.06*honey+.08*cloud
 moon_fill.light_energy=.075*(1.-daylight)
 var mist:=Color("2f506e").lerp(Art.HOUR_HAZE,daylight)
 mist=mist.lerp(Art.DAWN_HAZE,dawn).lerp(Color("e79463"),honey).lerp(Color("747eb6"),blue)
 var sky:=mist.lerp(Color("344e6e").lerp(Color("829cb8"),daylight),cloud)
 environment.fog_light_color=sky
 environment.fog_density=lerpf(.0011+.0012*dawn+.00055*honey+.0007*blue,.00255,cloud)
 var sky_weight:=maxf(maxf(cloud,dawn),maxf(honey,blue))
 environment.background_color=Color("283e54").lerp(Color("b4c5aa"),daylight).lerp(sky,sky_weight)
 # Ease the visible sun down to the hills without flattening gameplay shadows.
 # The moon follows the northern trail. Both paths are periodic across midnight.
 var solar_height:=.84*cos((hour-12.5)*TAU/24.)
 var azimuth:=deg_to_rad(angle.y)
 var cycle:=hour*TAU/24.
 var moon_height:=.36*cos(cycle)+.07
 var bearing:=.28+sin(cycle)*.48
 _sky_material.set_shader_parameter("phase",Vector4(daylight,cloud,maxf(dawn,honey),blue))
 _sky_material.set_shader_parameter("breeze",_clock)
 _sky_material.set_shader_parameter("valley",environment.background_color)
 _sky_material.set_shader_parameter("sun_dir",Vector3(sin(azimuth)*cos(solar_height),sin(solar_height),cos(azimuth)*cos(solar_height)))
 _sky_material.set_shader_parameter("moon_dir",Vector3(sin(bearing)*cos(moon_height),sin(moon_height),-cos(bearing)*cos(moon_height)))
 _sky_material.set_shader_parameter("moon_radius",.044)
 # Warm windows precede the road lanterns on the way into blue hour.
 var windows_on:=clampf(1.-daylight+.18*honey+.10*cloud*daylight,0.,1.)
 for light in windows:light.light_energy=windows_on*1.6
 window_material.set_shader_parameter("night_amount",windows_on)
