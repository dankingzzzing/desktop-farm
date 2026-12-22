extends RefCounted
## J2 optical catalog. Six specimen families, not farm inventory or economic identities.
const SURFACE = preload("res://shaders/lapidary_optics_v2.gdshader")
const WINDOW = preload("res://shaders/lapidary_quartz_window_v2.gdshader")
const MINERAL_NAMES := ["jade","amethyst","agate","quartz","amber","turquoise"]
const PALETTE := [
 ["193b32","6b967c","cdd7bf","526759"],
 ["39224e","7a5794","c7b5d1","8e829e"],
 ["623a31","ad674b","e3d4ba","b4a58e"],
 ["5d6876","a8b4c2","e0e4e6","779494"],
 ["6d3d21","b97b34","e6b758","dbc38d"],
 ["2a3332","4d9897","83bab1","6d7d6c"],
]
# Scene-scaled artistic attenuation (1/m), not laboratory optical constants.
const ABSORPTION := [
 Vector3(41.,23.,36.),Vector3(23.,42.,22.),Vector3(31.,38.,49.),
 Vector3(9.,9.,12.),Vector3(14.,28.,52.),Vector3(90.,96.,82.),
]
const GAIN := [.57,.52,.49,.64,.58,.0]
const FINISH := [.36,.28,.35,.24,.31,.49]
const CACHE_LIMIT := 48
static var _cache:Dictionary = {}

static func _phase(seed:int) -> Vector3:
 # Distinct residues use a combined period far beyond normal inventory IDs.
 return Vector3(float(posmod(seed,65521)*113%65521)/9181.,
  float(posmod(seed,65519)*179%65519)/9541.,
  float(posmod(seed,65497)*281%65497)/7321.)

## Diagnostic reference for the thickness component of the real back-light
## response at unit density and incidence, not a screenshot luminance value.
static func base_transmission(kind:int,thickness_m:float,backlit:bool,skin:bool=false) -> Vector3:
 if not backlit or skin:return Vector3.ZERO
 var k := clampi(kind,0,MINERAL_NAMES.size()-1)
 var path := clampf(thickness_m,.002,.30)
 var a:Vector3 = ABSORPTION[k]
 return Vector3(exp(-a.x*path),exp(-a.y*path),exp(-a.z*path))*float(GAIN[k])

## Geometry should be specified in local physical meters. Any mirrored cut
## uses the same seed and original stone-space vertex positions.
static func material(seed:int,kind:int,thickness_m:float,backlit:bool,skin:bool=false) -> ShaderMaterial:
 var k := clampi(kind,0,MINERAL_NAMES.size()-1)
 var path := clampf(thickness_m,.002,.30)
 var key := [seed,k,path,backlit,skin]
 if _cache.has(key):return _cache[key]
 var m := ShaderMaterial.new()
 m.shader = SURFACE
 m.resource_name = "J2 %s %.3f m" % [MINERAL_NAMES[k],path]
 m.set_shader_parameter("mineral_kind",k)
 m.set_shader_parameter("thickness_m",path)
 m.set_shader_parameter("backlit",backlit)
 m.set_shader_parameter("rind",skin)
 m.set_shader_parameter("phase",_phase(seed))
 m.set_shader_parameter("absorption",ABSORPTION[k])
 m.set_shader_parameter("lamp_gain",GAIN[k])
 m.set_shader_parameter("surface_finish",FINISH[k])
 var names := ["stone_dark","stone_mid","stone_light","accent"]
 for i in names.size():m.set_shader_parameter(names[i],Color(PALETTE[k][i]))
 if _cache.size()>=CACHE_LIMIT:_cache.erase(_cache.keys().front())
 _cache[key] = m
 return m

## Optional controlled see-through quartz only. Keep it to a single convex
## host layer, with opaque inclusions as distinct, deeply placed geometry.
static func quartz_window(seed:int,thickness_m:float,backlit:bool=false,opaque_fallback:bool=false) -> ShaderMaterial:
 if opaque_fallback:return material(seed,3,thickness_m,backlit)
 var path := clampf(thickness_m,.002,.30)
 var key := [seed,path,backlit]
 if _cache.has(key):return _cache[key]
 var m := ShaderMaterial.new()
 m.shader = WINDOW
 m.resource_name = "J2 clear quartz %.3f m" % path
 m.set_shader_parameter("thickness_m",path)
 m.set_shader_parameter("backlit",backlit)
 m.set_shader_parameter("phase",_phase(seed))
 if _cache.size()>=CACHE_LIMIT:_cache.erase(_cache.keys().front())
 _cache[key] = m
 return m
