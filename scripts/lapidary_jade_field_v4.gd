extends RefCounted
## J9 jade matter, sampled in original workpiece metres. Never a valuation
## function. Versioned stock and newly built study exhibits opt in explicitly.
const SHADER = preload("res://shaders/lapidary_jade_field_v4.gdshader")
const Shape=preload("res://scripts/lapidary_jade_rough_v4.gd")
const OldNoise = preload("res://scripts/lapidary_mineral_field_v1.gd")
const CACHE_LIMIT := 48
const PALETTE := ["504b40","b3a48a","976a4e","b3a88d","9ab9a3","60977b","235f4d","cdd4bf","455345"]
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
	var recipe:=Shape._recipe(seed)
	var u:Vector3=p/(recipe.axes as Vector3)
	var unit:=u.normalized()
	var warp:=.27*(fold-.5)+.105*(fleck-.5)
	# The open window follows the actually gouged surface. Mineral bedding
	# extends into the object rather than pointing inward from a painted spot.
	var shear:float=u.y+.32*(u.x-recipe.skew)-.12+.065*sin(5.*(u.x-recipe.skew)+recipe.phase)
	var d:float=shear+.23*(u.z-.81)+warp
	var chip_edge:=Shape.window(unit,recipe.phase,recipe.skew)+.09*(fleck-.5)+.025*(sand-.5)
	var natural_chip:=smoothstep(.08,.34,chip_edge)
	var lip:=(1.-smoothstep(.0,.23,absf(chip_edge)))*smoothstep(.27,.73,silk)
	var ribbon:=_noise(fibre_axis*Vector3(7.2,18.6,9.1)+Vector3(.77,fold,-.28))
	var fork:=n.y*.57+n.z*.69-n.x*.11+.29*(fold-.5)+.12*sin(n.x*2.1+phase.y)-.16
	var lode:=1.-smoothstep(.024,.29,absf(d))
	var root:=clampf(maxf(lode*(.69+.31*fleck),(1.-smoothstep(.028,.12,absf(fork)))*smoothstep(.32,.69,fold)*.70),0.,1.)
	var thread:=absf(d+.16+.075*sin(5.*u.x+phase.z)+.064*(silk-.5))
	root=maxf(root,(1.-smoothstep(.007,.060,thread))*(.39+.31*fleck))
	var twig:=absf(.72*u.y-.35*u.z+.53*u.x-.13+.16*sin(4.3*u.z+phase.y)+.10*(silk-.5))
	var twig_mask:=smoothstep(.29,.70,silk)*(.29+.49*root)
	root=maxf(root,(1.-smoothstep(.011,.099,twig))*twig_mask)
	var wisp:=smoothstep(.43,.75,.24*fleck+.49*silk+.27*ribbon)*(.67-.29*root)
	var cloud:=smoothstep(.55,.77,.55*silk+.45*ribbon)*smoothstep(.38,.78,fold)
	wisp=clampf(wisp+.29*cloud,0.,.79)
	var seam:=absf(.68*n.x-.22*n.y+.57*n.z+.24*fold+.048*(silk-.5)-.11)
	var trace:=(1.-smoothstep(.0035,.016,seam))*smoothstep(.39,.75,fleck)
	var clarity:=clampf(.57+.36*fold+.10*root-.61*wisp-.36*trace,.04,.94)
	var exposure:=maxf(natural_chip,.66*smoothstep(.69,.88,root)*smoothstep(.36,.72,fold))
	var skin:=lerpf(.004+.005*fold+.001*silk,-.014,exposure)
	var transition:=smoothstep(skin-.0025,skin+.0025,depth_m)
	var core:=smoothstep(skin+.002,skin+.007+(.011*(1.-exposure)),depth_m)
	var weather:=Color(PALETTE[0]).srgb_to_linear().lerp(Color(PALETTE[1]).srgb_to_linear(),clampf(.14+.51*fold+.25*fleck+.10*grain,0.,1.))
	weather=weather.lerp(Color(PALETTE[2]).srgb_to_linear(),.35*smoothstep(.48,.79,fleck)*(1.-root))
	weather=weather*(.91+.18*sand+.09*(grain-.5))
	weather=weather.lerp(Color("5d4c38").srgb_to_linear(),.46*scuff)
	weather=weather.lerp(Color("c5b79b").srgb_to_linear(),.26*smoothstep(.65,.86,sand)*(.35+.65*fleck))
	weather.a=1.
	var inner:=Color(PALETTE[4]).srgb_to_linear().lerp(Color(PALETTE[5]).srgb_to_linear(),.10+.33*fold+.13*fleck)
	inner=inner.lerp(Color(PALETTE[6]).srgb_to_linear(),root*.92).lerp(Color(PALETTE[7]).srgb_to_linear(),wisp*.80)
	# Sparse, small grain aggregates coexist with the broader cotton clouds.
	var inclusion:=smoothstep(.64,.85,grain)*smoothstep(.43,.74,silk)
	var grain_mix:=(grain-.5)*(.030+.065*wisp)
	inner=inner*(1.+grain_mix)
	inner=inner.lerp(Color(PALETTE[8]).srgb_to_linear(),clampf(trace*.65+.40*inclusion,0.,1.))
	inner.a=1.
	# At the weathered surface a mineral window is still stained, not a
	# clean polished face surrounded by a white outline.
	var rind_tooth:=(1.-smoothstep(.05,.78,absf(chip_edge-.14)))*(.40+.60*grain)
	var shallow:=(1.-smoothstep(.001,.019,depth_m))*(.29+.21*fleck)*(1.-.79*natural_chip)
	shallow=maxf(shallow,rind_tooth*(1.-smoothstep(.0005,.007,depth_m))*.49)
	inner=inner.lerp(weather,shallow)
	var clay:=weather.lerp(Color(PALETTE[3]).srgb_to_linear(),.09+.45*smoothstep(.003,.022,depth_m))
	var rim_wear:=lip*(1.-smoothstep(.0007,.009,depth_m))*.38
	clay=clay.lerp(Color("af9571").srgb_to_linear(),rim_wear)
	var edge_rock:=(1.-smoothstep(.12,.88,absf(chip_edge-.19)))*(1.-smoothstep(.001,.009,depth_m))
	var chips:=smoothstep(.46,.73,.64*fleck+.36*silk)*edge_rock
	var silk_patch:=smoothstep(.47,.76,.48*silk+.32*fleck+.20*grain)
	inner=inner.lerp(Color(PALETTE[7]).srgb_to_linear(),silk_patch*.24*(1.-root*.5))
	inner=inner.lerp(Color(PALETTE[3]).srgb_to_linear().lerp(Color(PALETTE[2]).srgb_to_linear(),.38),chips*.46)
	var c:=weather.lerp(clay,transition).lerp(inner,core).lerp(Color(PALETTE[3]).srgb_to_linear(),.34*edge_rock*rind_tooth*(1.-core*.45))
	# Only the outermost surface of the spall carries broken clusters and
	# oxidised ledges; they must not reappear deep in a second sawn piece.
	if depth_m<.00001:
		var dx:float=unit.x-recipe.skew
		var splinter_face:=smoothstep(-.54,-.35,dx)*(1.-smoothstep(.19,.37,dx))
		var shelf:=chip_edge+.19*(silk-.5)+.055*(sand-.5)
		var split:=(1.-smoothstep(0.,.145,absf(shelf-.11)))*splinter_face
		var ledge_wall:=(1.-smoothstep(.03,.19,absf(shelf-.36)))*splinter_face
		var fresh:=(1.-smoothstep(.15,.67,absf(shelf-.72)))*splinter_face
		var angular_grit:=_noise((fibre_axis*Vector3(14.,24.,10.)).floor()*.37+Vector3(.7,1.9,-.21))
		var cut_crystals:=smoothstep(.52,.70,angular_grit)*smoothstep(.37,.67,silk)*fresh
		c=c*(1.-.43*split*(.56+.44*grain))
		c=c.lerp(Color(PALETTE[0]).srgb_to_linear().lerp(Color(PALETTE[3]).srgb_to_linear(),.64),ledge_wall*(.63+.27*grain))
		c=c.lerp(Color(PALETTE[4]).srgb_to_linear().lerp(Color(PALETTE[6]).srgb_to_linear(),.26),cut_crystals*.43)
		c.a=1.
	var rough:=lerpf(.81+.10*grain,.43+.16*wisp+.06*ribbon+.12*(1.-smoothstep(.001,.012,depth_m)),core)
	return {"root":root,"wisp":wisp,"trace":trace,"clarity":clarity,"color":c,"core_mix":core,"weather_mix":1.-transition,"outcrop":exposure,"roughness":rough}

## mode 0: intact weathering; 1: original surface-to-core depth in UV2.x;
## 2: opened teaching specimen, no invented surface-to-core border. Backlit
## only changes light response, never crop/seed/material bands or geometry.
static func material(seed:int,_lot:String,extent_m:Vector3,mode:int=0,mesh_depth:bool=false,study_lamp:bool=false)->ShaderMaterial:
	var e:=_extent(extent_m)
	var k:=[seed,e,mode,mesh_depth,study_lamp]
	if _cache.has(k):return _cache[k]
	var m:=ShaderMaterial.new()
	m.resource_name="J9 weathered jade / %d / %d"%[seed,mode]
	m.shader=SHADER
	m.set_shader_parameter("extent_m",e)
	var recipe:=Shape._recipe(seed)
	m.set_shader_parameter("stone_axes",recipe.axes)
	m.set_shader_parameter("stone_skew",recipe.skew)
	m.set_shader_parameter("stone_phase",recipe.phase)
	m.set_shader_parameter("surface_mode",mode)
	m.set_shader_parameter("use_mesh_depth",mesh_depth)
	m.set_shader_parameter("seed_phase",_phase(seed))
	m.set_shader_parameter("study_lamp",study_lamp)
	for i in KEYS.size():m.set_shader_parameter(KEYS[i],Color(PALETTE[i]))
	if _cache.size()>=CACHE_LIMIT:_cache.erase(_cache.keys().front())
	_cache[k]=m
	return m
