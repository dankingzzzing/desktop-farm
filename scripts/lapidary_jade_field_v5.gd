extends RefCounted
## Light-independent mineral bedding in original specimen coordinates. All
## faces sample the same inclusion field; rough/polish do not change its seed.
const Shape=preload("res://scripts/lapidary_jade_rough_v5.gd")
const MineralNoise=preload("res://scripts/lapidary_mineral_field_v1.gd")
const Phases=preload("res://scripts/lapidary_jade_field_v4.gd")
const SHADER=preload("res://shaders/lapidary_jade_field_v5.gdshader")
const POLISHED=preload("res://shaders/lapidary_jade_polished_v5.gdshader")
const PALETTE:=["3e382e","b0a28a","825739","b2a187","a3ad95","577d55","234d36","d7d7bb","494b3f"]
static var _materials:Dictionary={}
static func evaluate(seed:int,_lot:String,p:Vector3,extent:Vector3,depth_m:float)->Dictionary:
 var t:=Shape.recipe(seed);var u:Vector3=p/t.axes;var q:=p/extent+Phases._phase(seed)
 var macro:=MineralNoise._noise3(q*1.63);var fog:=MineralNoise._noise3(q*3.85)
 var axis:=Vector3(u.x+.29*u.z,u.y-.30*u.x+.58*u.z,u.z-.2*u.y)
 var ph:=Phases._phase(seed)
 var silk:=MineralNoise._noise3(axis*Vector3(4.,14.,7.)+ph*1.52+Vector3(macro,-fog,.3*macro))
 var grit:=MineralNoise._noise3(q*34.);var pepper:=MineralNoise._noise3(q*13.7)
 var line:float=axis.y+.19*sin(3.4*axis.x+t.phase)+.26*(macro-.5)+t.fold*.62
 var lens:=(1.-smoothstep(.015,.19,absf(line)))*smoothstep(.17,.72,fog+.12*sin(4.3*axis.x+t.phase))
 var fork:=axis.y*.36+axis.z*.67+axis.x*.27+.19*sin(3.8*axis.x+ph.z)+.25*(fog-.5)-.12
 var lace:float=line+.128+.066*sin(axis.x*8.2+t.phase)+.10*(silk-.5)
 var thread:=(1.-smoothstep(.004,.039,absf(lace)))*(.36+.38*pepper)
 var joint:=absf(fork+.11*sin(axis.z*11.+t.phase)+.07*(silk-.5))
 var twig:=(1.-smoothstep(.005,.043,joint))*(.29+.55*smoothstep(.32,.68,silk))
 var roots:=clampf(maxf(lens*(.68+.32*silk),(1.-smoothstep(.010,.082,absf(fork)))*smoothstep(.29,.77,macro)*.77)+.16*smoothstep(.62,.82,pepper),0.,1.)
 roots=maxf(roots,maxf(thread,twig))
 var cotton:=smoothstep(.48,.69,.21*fog+.55*silk+.24*pepper)*(.88-.53*roots)
 var fissure:=(1.-smoothstep(.006,.025,absf(.73*u.x-.30*u.y+.52*u.z+.16*(fog-.5)-.28)))*smoothstep(.45,.72,pepper)
 var sand:=MineralNoise._noise3(q*97.)
 var fracture:=absf(.68*u.x+.74*u.y-.34*u.z+.16*sin(4.9*u.z+t.phase)+.062*(pepper-.5)-.32)
 var radial:=absf(u.y-.31*u.x+.52*u.z-.72+.164*(fog-.5)+.052*(pepper-.5))
 var crack:=maxf((1.-smoothstep(.002,.017,fracture))*smoothstep(.24,.58,silk),(1.-smoothstep(.002,.010,radial))*smoothstep(.29,.67,fog))
 var skin:=.005+.006*fog+.0024*grit+.0016*(sand-.5)
 var core:=smoothstep(skin,skin+.00165,depth_m)
 var ironfront:=smoothstep(skin-.0050,skin-.0027,depth_m)*(1.-smoothstep(skin-.0028,skin-.0008,depth_m))
 var chalk:=smoothstep(skin-.0022,skin-.0002,depth_m)*(1.-smoothstep(skin+.0006,skin+.0020,depth_m))
 var clarity:=clampf(.49+.39*macro-.51*cotton-.25*fissure,.04,.90)
 var weather:=Color(PALETTE[0]).srgb_to_linear().lerp(Color(PALETTE[1]).srgb_to_linear(),.15+.44*macro+.23*pepper+.15*grit)
 weather=weather.lerp(Color(PALETTE[2]).srgb_to_linear(),.43*smoothstep(.44,.74,fog))
 var eroded:=clampf(.50+1.6*(sand-.5)+.54*(grit-.5),0.,1.)
 var speck:=smoothstep(.60,.82,pepper+.39*(sand-.5))
 weather*=.72+.55*eroded
 weather=weather.lerp(Color(PALETTE[0]).srgb_to_linear(),.52*crack+.27*speck)
 weather=weather.lerp(Color(PALETTE[1]).srgb_to_linear(),.32*smoothstep(.64,.83,grit)*(.35+.65*sand))
 var inner:=Color(PALETTE[4]).srgb_to_linear().lerp(Color(PALETTE[5]).srgb_to_linear(),.12+.47*fog)
 inner=inner.lerp(Color(PALETTE[6]).srgb_to_linear(),roots*.94).lerp(Color(PALETTE[7]).srgb_to_linear(),cotton*.77)
 inner=inner.lerp(Color(PALETTE[8]).srgb_to_linear(),minf(.70,fissure*.58+.27*smoothstep(.72,.89,grit)*smoothstep(.44,.67,pepper)))
 var grainpack:=clampf(.5+1.8*(grit-.5)+.9*(sand-.5),0.,1.)
 inner*=.94+.11*grainpack
 inner=inner.lerp(Color(PALETTE[7]).srgb_to_linear(),.28*smoothstep(.58,.83,silk+.45*(grit-.5))*(.30+.70*pepper))
 var rind:=weather.lerp(Color(PALETTE[2]).srgb_to_linear(),.73*ironfront).lerp(Color(PALETTE[3]).srgb_to_linear(),.81*chalk)
 var c:=rind.lerp(inner,core);c.a=1.
 return {"root":roots,"wisp":cotton,"trace":fissure,"clarity":clarity,"color":c,"core_mix":core,"weather_mix":1.-core,"outcrop":core,"roughness":lerpf(.84+.08*grit,.57+.12*cotton,core)}
static func material(seed:int,_lot:String,extent:Vector3,mode:int=0,mesh_depth:bool=false)->ShaderMaterial:
 var k:=[seed,extent,mode,mesh_depth]
 if _materials.has(k):return _materials[k]
 var t:=Shape.recipe(seed)
 var m:=ShaderMaterial.new();m.shader=SHADER;m.resource_name="Jointed creek jade %s/%s"%[seed,mode]
 for pair in [["extent_m",extent],["stone_axes",t.axes],["stone_phase",t.phase],["stone_skew",t.skew],["heel",t.heel],["fold_offset",t.fold],["seed_phase",Phases._phase(seed)],["surface_mode",mode]]:
  m.set_shader_parameter(pair[0],pair[1])
 for i in Phases.KEYS.size():m.set_shader_parameter(Phases.KEYS[i],Color(PALETTE[i]))
 if _materials.size()>=48:_materials.erase(_materials.keys().front())
 _materials[k]=m
 return m
