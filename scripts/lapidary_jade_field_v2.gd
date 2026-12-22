extends RefCounted
## J7 jade matter, sampled in original workpiece metres. Never a valuation
## function. Versioned stock and newly built study exhibits opt in explicitly.
const SHADER = preload("res://shaders/lapidary_jade_field_v2.gdshader")
const OldNoise = preload("res://scripts/lapidary_mineral_field_v1.gd")
const CACHE_LIMIT := 48
const PALETTE := ["52453c","ac9773","83624d","c0b69b","879c8a","587f6c","244f41","b5bda8","4b5046"]
const KEYS := ["soil_shadow","sun_bleached","iron_oxide","clay_edge","pale_jade","green_jade","deep_root","cotton_cream","dark_seam"]
static var _cache:Dictionary={}

static func _phase(seed:int)->Vector3:
	return Vector3(float(posmod(seed,65521)*113%65521)/15213.,float(posmod(seed,65519)*179%65519)/15741.,float(posmod(seed,65497)*281%65497)/15111.)

static func _extent(e:Vector3)->Vector3:
	return e.abs().max(Vector3(.020,.020,.020))

static func _noise(p:Vector3)->float:
	return OldNoise._noise3(p)

## CPU counterpart of the shader's intrinsic (unlit) geological field. This
## is stable at a world/camera-independent point. Light response is separate.
static func evaluate(seed:int,_lot:String,p:Vector3,extent_m:Vector3,depth_m:float=0.)->Dictionary:
	var n:=p/_extent(extent_m)
	var phase:=_phase(seed)
	var q:=n+phase
	var fold:=_noise(q*1.88)
	var fleck:=_noise(q*7.65+Vector3(.36,-.18,.57)*fold)
	var fibre_axis:=Vector3(.81*q.x+.48*q.y-.32*q.z,-.47*q.x+.87*q.y+.11*q.z,.34*q.x+.06*q.y+.94*q.z)
	var silk:=_noise(fibre_axis*Vector3(4.7,15.6,7.8)+Vector3(fold,-.46*fold,.31))
	var grain:=_noise(q*37.)
	var sand:=_noise(q*Vector3(90.,112.,98.)+Vector3(1.7,-.8,3.1))
	var splinter:=absf(sin((q.x*.80+q.z*.27-q.y*.50)*16.+2.0*fold+.24*fleck+.055*grain))
	var scuff:=(1.-smoothstep(.015,.1,splinter))*smoothstep(.38,.68,fleck)*(.42+.58*grain)
	var d:=n.y*.65+n.z*.54-n.x*.32+.43*(fold-.5)+.21*sin(n.x*2.9+.9*phase.x)+.095*(fleck-.5)
	var fork:=n.y*.57+n.z*.69-n.x*.11+.29*(fold-.5)+.12*sin(n.x*2.1+phase.y)-.16
	var lode:=1.-smoothstep(.024,.29,absf(d))
	var root:=clampf(maxf(lode*(.61+.39*fleck),(1.-smoothstep(.028,.12,absf(fork)))*smoothstep(.32,.69,fold)*.70),0.,1.)
	var wisp:=smoothstep(.45,.76,.45*fleck+.55*silk)*(.86-.36*root)
	var seam:=absf(.68*n.x-.22*n.y+.57*n.z+.24*fold+.048*(silk-.5)-.11)
	var trace:=(1.-smoothstep(.0035,.016,seam))*smoothstep(.39,.75,fleck)
	var clarity:=clampf(.57+.36*fold+.10*root-.61*wisp-.36*trace,.04,.94)
	var exposure:=smoothstep(.40,.74,root+.15*(grain-.5)+.07*(sand-.5))*smoothstep(.38,.63,.65*fold+.35*fleck)
	var skin:=lerpf(.0055+.007*fold+.0018*silk,-.008,exposure)
	var transition:=smoothstep(skin-.0025,skin+.0025,depth_m)
	var core:=smoothstep(skin+.002,skin+.007+(.011*(1.-exposure)),depth_m)
	var weather:=Color(PALETTE[0]).srgb_to_linear().lerp(Color(PALETTE[1]).srgb_to_linear(),clampf(.14+.51*fold+.25*fleck+.10*grain,0.,1.))
	weather=weather.lerp(Color(PALETTE[2]).srgb_to_linear(),.35*smoothstep(.48,.79,fleck)*(1.-root))
	weather=weather*(.85+.31*sand+.16*(grain-.5))
	weather=weather.lerp(Color("5d4c38").srgb_to_linear(),.46*scuff)
	weather=weather.lerp(Color("c5b79b").srgb_to_linear(),.26*smoothstep(.65,.86,sand)*(.35+.65*fleck))
	weather.a=1.
	var inner:=Color(PALETTE[4]).srgb_to_linear().lerp(Color(PALETTE[5]).srgb_to_linear(),.21+.44*fold+.15*fleck)
	inner=inner.lerp(Color(PALETTE[6]).srgb_to_linear(),root*.92).lerp(Color(PALETTE[7]).srgb_to_linear(),wisp*.80)
	# Sparse, small grain aggregates coexist with the broader cotton clouds.
	var inclusion:=smoothstep(.64,.85,grain)*smoothstep(.43,.74,silk)
	var grain_mix:=(grain-.5)*(.030+.065*wisp)
	inner=inner*(1.+grain_mix)
	inner=inner.lerp(Color(PALETTE[8]).srgb_to_linear(),clampf(trace*.65+.40*inclusion,0.,1.))
	inner.a=1.
	# At the weathered surface a mineral window is still stained, not a
	# clean polished face surrounded by a white outline.
	var shallow:=(1.-smoothstep(.001,.019,depth_m))*(.35+.26*fleck)
	inner=inner.lerp(weather,shallow)
	var clay:=weather.lerp(Color(PALETTE[3]).srgb_to_linear(),.09+.45*smoothstep(.003,.022,depth_m))
	var rough:=lerpf(.79+.10*grain,.52+.08*wisp,core)
	return {"root":root,"wisp":wisp,"trace":trace,"clarity":clarity,"color":weather.lerp(clay,transition).lerp(inner,core),"core_mix":core,"weather_mix":1.-transition,"outcrop":exposure,"roughness":rough}

## mode 0: intact weathering; 1: original surface-to-core depth in UV2.x;
## 2: opened teaching specimen, no invented surface-to-core border. Backlit
## only changes light response, never crop/seed/material bands or geometry.
static func material(seed:int,_lot:String,extent_m:Vector3,mode:int=0,mesh_depth:bool=false,study_lamp:bool=false)->ShaderMaterial:
	var e:=_extent(extent_m)
	var k:=[seed,e,mode,mesh_depth,study_lamp]
	if _cache.has(k):return _cache[k]
	var m:=ShaderMaterial.new()
	m.resource_name="J7 jade / %d / %d"%[seed,mode]
	m.shader=SHADER
	m.set_shader_parameter("extent_m",e)
	m.set_shader_parameter("surface_mode",mode)
	m.set_shader_parameter("use_mesh_depth",mesh_depth)
	m.set_shader_parameter("seed_phase",_phase(seed))
	m.set_shader_parameter("study_lamp",study_lamp)
	for i in KEYS.size():m.set_shader_parameter(KEYS[i],Color(PALETTE[i]))
	if _cache.size()>=CACHE_LIMIT:_cache.erase(_cache.keys().front())
	_cache[k]=m
	return m
