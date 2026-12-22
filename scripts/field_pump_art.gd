extends Node3D
## Mechanical replay, never drives watering.
const Craft=preload("res://scripts/mesh_craft.gd")
const TEAL:=Color("4f8176")
const BRASS:=Color("bd965a")
const IRON:=Color("40524c")
const AQUA:=Color("8ac7bf")
var _water:MeshInstance3D
var _escape:Node3D
var _tween:Tween

func build(tier:int)->void:
 var k:=Craft.new()
 k.box(Vector3(.34,-.028,.27),Vector3(.62,.073,.55),"Foundation",Color("9e9983"))
 var intake:=Vector3(.17,.13,.31)
 k.rod(Vector3(.17,-.05,.31),intake,.054,"WellCast",IRON)
 k.rod(intake,Vector3(.29,.13,.31),.065,"WellCast",IRON)
 k.rod(Vector3(.27,.13,.31),Vector3(.45,.13,.31),.13,"PumpEnamel",TEAL,.12,16)
 for j in 3+tier:
  var x:=.275+j*.029
  k.rod(Vector3(x,.13,.31),Vector3(x+.012,.13,.31),.135,"PumpFins",IRON,.135,12)
 k.rod(Vector3(.33,.13,.29),Vector3(.33,.13,.10),.044,"Piping",BRASS)
 k.rod(Vector3(.33,.13,.10),Vector3(.16,.13,.10),.075,"FilterBowl",Color("c5b497"),.064,12)
 k.rod(Vector3(.16,.13,.10),Vector3(.07,.02,0),.04,"Piping",BRASS)
 k.rod(Vector3(.07,.02,0),Vector3.ZERO,.04,"Piping",BRASS)
 for x in [.175,.28,.32]:
  k.rod(Vector3(x,.13,.10),Vector3(x+.014,.13,.10),.077,"Rings",IRON,.077,12)
 if tier>=2:k.rod(Vector3(.44,.11,.31),Vector3(.50,.11,.31),.105,"PumpEnamel",TEAL,.092,16)
 if tier>=3:k.box(Vector3(.405,.265,.31),Vector3(.13,.066,.13),"ControlCap",BRASS)
 # Reuse the farm's own 0.596 × 0.590 m hollow oak barrel, original aspect.
 # Its cavity starts 0.09 m above its base; the liquid stays inside the staves.
 var c:=Vector3(.54,-.014,.03)
 var barrel:=preload("res://assets/environment/ranch_barrel.glb").instantiate() as Node3D
 barrel.name="RainCollector";barrel.position=c;barrel.scale=Vector3.ONE*.61
 add_child(barrel)
 k.rod(c+Vector3.UP*.058,Vector3(.39,.059,.17),.022,"RainFeed",BRASS)
 k.rod(Vector3(.39,.059,.17),intake,.022,"RainFeed",BRASS)
 for m in k.mount(self):m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var liquid:=CylinderMesh.new();liquid.bottom_radius=.127;liquid.top_radius=.127;liquid.height=.005;liquid.radial_segments=16;liquid.rings=0
 _water=MeshInstance3D.new();_water.name="StoredRainSurface";_water.mesh=liquid;_water.position=c
 var mat:=StandardMaterial3D.new();mat.albedo_color=AQUA;mat.roughness=.24;_water.material_override=mat
 add_child(_water)
 _escape=Node3D.new();_escape.name="LeakingSeal";add_child(_escape)
 var drops:=Craft.new()
 for i in 3:drops.egg(Vector3(.105,.10-i*.027,.045+i*.011),Vector3(.013,.024,.013),"SealDrops",AQUA)
 drops.mount(_escape);_escape.hide()

func sync(volume:float)->void:
 var fill:=clampf(volume/160.,0.,1.)
 _water.visible=fill>.0001
 _water.position.y=.047+.284*fill
 _water.scale=Vector3.ONE*lerpf(.95,1.,fill)

func leak_receipt()->void:
 if _tween and _tween.is_valid():_tween.kill()
 _escape.show();_escape.position.y=.008
 _tween=create_tween()
 _tween.tween_property(_escape,"position:y",-.04,.14)
 _tween.tween_callback(_escape.hide)
