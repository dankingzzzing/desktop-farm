extends RefCounted
## J1 continuous specimen field. A cut samples the same matter as the original
## stone. This is a 3D appearance model, not a transmission or appraisal model.
const SHADER = preload("res://shaders/lapidary_mineral_field_v1.gdshader")
const DEFAULT_EXTENT := Vector3(.20,.13,.15)
const PALETTES := [
 ["4b5247","869178","85927d","203c32","729784","bdcabb","333e32"],
 ["5e4934","bf9c73","a79576","553220","b58c58","d2b98c","564536"],
 ["514a59","a49caa","a29a9d","473955","9077a4","c1b7cb","514857"],
]
const COLOR_PARAMS := ["weather_a","weather_b","transition_color","mineral_a","mineral_b","fog_color","trace_color"]
const CACHE_LIMIT := 32
static var _materials:Dictionary = {}

static func _lithology(lot:String) -> int:
 return 1 if lot=="apricot" else (2 if lot=="violet" else 0)

static func _phase(seed:int) -> Vector3:
 var s := posmod(seed,65521)
 return Vector3(float((s*881+631)%65521)/9100.,
  float((s*1231+533)%65521)/8500.,
  float((s*1597+3253)%65521)/7900.)

static func _extent(value:Vector3) -> Vector3:
 return value.abs().max(Vector3(.025,.025,.025))

static func _lattice(cell:Vector3i) -> float:
 var h := (cell.x*1597334677 ^ cell.y*3812015801 ^ cell.z*958689547) & 0xffffffff
 h = h ^ (h >> 16)
 # The shader uses uint overflow. Split the CPU multiply, so even its
 # intermediate result never exceeds a signed 64-bit integer.
 h = (((h & 0xffff)*2246822519) + ((((h >> 16)*2246822519)&0xffff) << 16)) & 0xffffffff
 h = h ^ (h >> 13)
 return float(h & 65535)/65535.

static func _noise3(p:Vector3) -> float:
 var base := p.floor()
 var i := Vector3i(base)
 var f := p-base
 var t := f*f*(Vector3(3.,3.,3.)-2.*f)
 var front := lerpf(
  lerpf(_lattice(i),_lattice(i+Vector3i(1,0,0)),t.x),
  lerpf(_lattice(i+Vector3i(0,1,0)),_lattice(i+Vector3i(1,1,0)),t.x),t.y)
 var back := lerpf(
  lerpf(_lattice(i+Vector3i(0,0,1)),_lattice(i+Vector3i(1,0,1)),t.x),
  lerpf(_lattice(i+Vector3i(0,1,1)),_lattice(i+Vector3i(1,1,1)),t.x),t.y)
 return lerpf(front,back,t.z)

## depth_m is a hull-relative depth in meters. Negative 1 requests the
## explicit ellipsoid fallback used by material previews without UV2.
## RGB is returned in linear space. Concentration is a visual field and
## must never be used as an economic receipt in J1.
static func evaluate(seed:int,lot:String,p:Vector3,range_m:Vector3=DEFAULT_EXTENT,depth_m:float=-1.) -> Dictionary:
 var e := _extent(range_m)
 var n := p/e
 var phase := _phase(seed)
 var q := n+phase
 var depth := minf(e.x,minf(e.y,e.z))*(.94-n.length()) if depth_m==-1. else depth_m
 var warp := _noise3(q*2.4)
 var grain := _noise3(q*12.)
 var dust := _noise3(q*27.)
 var skin := .0045+.007*warp
 var blend_skin := smoothstep(skin-.002,skin+.003,depth)
 var blend_core := smoothstep(skin+.004,skin+.021,depth)
 var body := _noise3(q*4.8+Vector3(.25,1.3,-.43)*warp)
 var mist := _noise3(q*Vector3(7.6,12.,7.1)+Vector3(3.7,-1.2,.6))
 var root:float
 var wisp:float
 var trace:float
 var lith := _lithology(lot)
 match lith:
  0:
   var seam_a := absf(.72*n.y+.45*n.z-.33*n.x+.50*(warp-.5)+.044*phase.x)
   var seam_b := absf(.60*n.y-.31*n.z+.29*n.x-.145+.62*(body-.5))
   root = maxf((1.-smoothstep(.034,.23,seam_a))*(.48+.52*body),
    (1.-smoothstep(.017,.105,seam_b))*smoothstep(.36,.76,warp)*.72)
   wisp = smoothstep(.42,.79,.69*mist+.31*grain)*(.68-.27*root)
   trace = (1.-smoothstep(.003,.023,seam_b))*smoothstep(.58,.81,mist)*.52
  1:
   var flow := 7.2*(n.y+.27*n.z-.18*n.x+.53*(warp-.5))+1.66*body+.38*phase.y
   root = smoothstep(.19,.89,.51+.30*sin(flow)+.15*sin(1.73*flow+.84))
   wisp = smoothstep(.44,.78,mist)*(.26+.39*root)
   trace = smoothstep(.76,.91,grain)*smoothstep(.63,.79,mist)*.60
  _:
   var a := absf(.58*n.x+.39*n.y-.51*n.z+.37*(warp-.5))
   var b := absf(.46*n.x-.61*n.y+.49*n.z-.15+.34*(body-.5))
   var fold := maxf(.82*a,b)
   root = clampf(.38+.49*(1.-smoothstep(.12,.53,fold))+.22*(body-.5),0.,1.)
   wisp = (1.-smoothstep(.038,.18,absf(fold-.27)))*(.29+.35*mist)
   trace = smoothstep(.75,.90,grain)*smoothstep(.52,.80,body)*.49
 var concentration := clampf(.24+.40*body+.48*root-.28*wisp,0.,1.)
 var palette:Array = PALETTES[lith]
 var weather := Color(palette[0]).srgb_to_linear().lerp(Color(palette[1]).srgb_to_linear(),.18+.39*warp+.22*grain+.14*dust)
 var cue:float
 match lith:
  0:
   cue = 1.-smoothstep(.020,.069,absf(n.z-.24*n.x+.09*n.y+.19*(warp-.5)-.02))
  1:
   var bed := n.z+.24*n.x-.14*n.y+.23*(warp-.5)
   var edge := minf(absf(bed+.40),minf(absf(bed+.05),absf(bed-.31)))
   cue = 1.-smoothstep(.014,.062,edge)
  _:
   var offset := n.z-.29*n.x+.11*n.y+.17*(warp-.5)
   var opened := .13*maxf(0.,1.-absf(n.x+.06))
   cue = 1.-smoothstep(.012,.045,minf(absf(offset-opened),absf(offset+opened)))
 cue *= smoothstep(.18,.64,.56*grain+.44*warp)
 var tint := Color(palette[1]).srgb_to_linear()
 var mark := tint.lerp(Color(palette[4]).srgb_to_linear(),.45)*Color(1.18,1.18,1.18)
 if lith==1:
  mark = tint.lerp(Color(palette[5]).srgb_to_linear(),.54)*Color(1.20,1.20,1.20)
 elif lith==2:
  mark = Color(palette[6]).srgb_to_linear()*Color(.66,.66,.66)
 weather = weather.lerp(mark,cue*(.54 if lith==2 else .46))
 var middle := Color(palette[2]).srgb_to_linear()*Color(.82+.26*grain,.82+.26*grain,.82+.26*grain)
 var core := Color(palette[3]).srgb_to_linear().lerp(Color(palette[4]).srgb_to_linear(),concentration)
 core = core.lerp(Color(palette[5]).srgb_to_linear(),.76*wisp).lerp(Color(palette[6]).srgb_to_linear(),trace)
 return {
  "zone":0 if depth<skin else (1 if depth<skin+.017 else 2),
  "root":root,"wisp":wisp,"trace":trace,"concentration":concentration,"depth_m":depth,
  "color":weather.lerp(middle,blend_skin).lerp(core,blend_core),
  "roughness":lerpf(lerpf(.78+.12*grain,.59+.08*dust,blend_skin),.40+.14*grain+.08*wisp,blend_core),
 }

## mode 0: weathered surface. mode 1: real cut mesh in original coordinates;
## mesh_depth true expects shape-aware depth in UV2.x, in meters.
static func material(seed:int,lot:String,range_m:Vector3,mode:int=0,mesh_depth:bool=false) -> ShaderMaterial:
 var e := _extent(range_m)
 var lith := _lithology(lot)
 var key := [seed,lith,e,mode,mesh_depth]
 if _materials.has(key):
  return _materials[key]
 var pigment := ShaderMaterial.new()
 pigment.shader = SHADER
 pigment.resource_name = "J1 mineral field %d:%d:%d" % [seed,lith,mode]
 pigment.set_shader_parameter("surface_mode",mode)
 pigment.set_shader_parameter("use_mesh_depth",mesh_depth)
 pigment.set_shader_parameter("lithology",lith)
 pigment.set_shader_parameter("extent_m",e)
 pigment.set_shader_parameter("seed_phase",_phase(seed))
 for idx in COLOR_PARAMS.size():
  pigment.set_shader_parameter(COLOR_PARAMS[idx],Color(PALETTES[lith][idx]))
 if _materials.size()>=CACHE_LIMIT:
  _materials.erase(_materials.keys().front())
 _materials[key]=pigment
 return pigment
