extends RefCounted
## Quiet idle tooling shares the live wheel/light positions; the working rig
## takes its place whilst occupied. No alternate motor, skill or stock records.
const Craft=preload("res://scripts/mesh_craft.gd")
const Rig=preload("res://scripts/lapidary_finish_rig.gd")
const HONEY=Color("a48762")
const FELT=Color("375a55")
const BRASS=Color("be9e65")
const INK=Color("4a5853")
static func node(host:Node3D,key:String,at:Vector3)->Node3D:
 var obj:=Node3D.new();obj.name=key;host.add_child(obj);obj.position=at;return obj
static func slab(c,p:Vector3,s:Vector3,key:String,t:Color)->void:
 var mesh:=BoxMesh.new();mesh.size=s
 c.add(mesh,Transform3D(Basis.IDENTITY,p),key,t)
# Reuse each station's actual interaction node, not a second fake sign. A
# paper-and-brass inset on the front wooden fascia leaves the tabletop clear.
static func fascia(entry:Node3D,at:Vector3,caption:String)->void:
 entry.position=at
 for child in entry.get_children():
  if child is Label3D:
   var glyph:=child as Label3D
   glyph.text=caption;glyph.outline_size=0;glyph.pixel_size=.00088;glyph.font_size=30
   glyph.font=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
   glyph.modulate=Color("3b453b");glyph.position=Vector3(0,0,.009)
  elif child is MeshInstance3D:
   var body:=child as MeshInstance3D;var plate:=BoxMesh.new()
   plate.size=Vector3(.225,.045,.014);body.mesh=plate;body.position=Vector3.ZERO
   var porcelain:=StandardMaterial3D.new();porcelain.albedo_color=Color("e9dec2");porcelain.roughness=.76
   body.material_override=porcelain
 var rivets=Craft.new()
 for x:float in [-.101,.101]:
  rivets.rod(Vector3(x,0,.007),Vector3(x,0,.009),.0031,"Pins",BRASS,-1.,7)
 rivets.mount(entry)

static func fit(host:Node3D,finish:Vector3,exchange:Vector3)->void:
 var group:=node(host,"IdleFinishingTools",finish);var c=Craft.new()
 var wheel:=Vector3(Rig.PROCESS_POINT.x,0,Rig.PROCESS_POINT.z)
 slab(c,wheel+Vector3(0,.035,0),Vector3(.369,.07,.34),"Wood",HONEY)
 c.rod(wheel+Vector3.UP*.064,wheel+Vector3.UP*.103,.157,"Enamel",FELT,-1.,16)
 c.rod(wheel+Vector3.UP*.103,wheel+Vector3.UP*.113,.134,"Lap",Color("a4aa95"),-1.,18)
 var rest:=Vector3(Rig.INSPECT_POINT.x+Rig.HALL_APPRAISAL_OFFSET,0,Rig.INSPECT_POINT.z)
 c.rod(rest,rest+Vector3.UP*.068,.132,"Wood",HONEY,-1.,12)
 c.rod(rest+Vector3.UP*.068,rest+Vector3.UP*.084,.121,"Enamel",FELT,-1.,16)
 var a:=rest+Vector3(.136,0,-.11);var b:=a+Vector3(0,.30,0);var e:=b+Vector3(-.10,.045,.065)
 c.rod(a,b,.011,"Brass",BRASS,-1.,7);c.rod(b,e,.011,"Brass",BRASS,-1.,7)
 c.rod(e,e+Vector3(-.035,-.049,.035),.026,"Enamel",FELT,.068,9)
 # Basin encloses the perimeter, never the real .113 m lap contact face.
 var back:=wheel+Vector3(-.070,.025,-.166)
 slab(c,back,Vector3(.223,.051,.075),"Enamel",FELT)
 c.rod(wheel+Vector3.UP*.057,wheel+Vector3.UP*.080,.190,"Enamel",FELT,.196,24)
 c.rod(wheel+Vector3.UP*.080,wheel+Vector3.UP*.086,.189,"Catch",Color("899888"),-1.,24)
 for i in 22:
  var aa:=lerpf(PI,TAU,float(i)/22.);var bb:=lerpf(PI,TAU,float(i+1)/22.)
  var l:=wheel+Vector3(cos(aa)*.183,.106,sin(aa)*.183)
  var r:=wheel+Vector3(cos(bb)*.183,.106,sin(bb)*.183)
  c.rod(l,r,.008,"Brass",BRASS,-1.,5)
 for i in 5:
  var z:float=-.190+float(i)*.010
  slab(c,wheel+Vector3(-.07,.054,z),Vector3(.092,.003,.0035),"Catch",Color("899888"))
 c.mount(group)
 # A low gemmological scope comes in beside the real light / reading rest,
 # not between the player and their specimen. This fixture stays in both views.
 var instrument:=node(host,"OpticsInstrument",finish+rest);var q=Craft.new()
 var foot:=Vector3(.191,.012,-.150);var top:=foot+Vector3(.013,.255,-.012)
 slab(q,foot,Vector3(.188,.024,.158),"Enamel",FELT)
 q.rod(foot,top,.018,"Brass",BRASS,-1.,12)
 var arm:=top+Vector3(-.080,.018,.045);q.rod(top,arm,.026,"Enamel",FELT,-1.,12)
 var objective:=Vector3(.088,.177,-.062)
 var line:=(arm-objective).normalized();var end:=arm+line*.057
 q.rod(objective,arm,.028,"OpticsBarrel",INK,.035,14)
 q.rod(objective,objective+line*.014,.029,"Brass",BRASS,-1.,12)
 q.rod(arm,end,.024,"OpticsBarrel",INK,-1.,12)
 q.rod(end,end+line*.012,.032,"Eyecup",Color("4f5653"),.034,14)
 q.rod(end+line*.012,end+line*.014,.023,"Lens",Color("94b8a3"),-1.,14)
 q.rod(top-Vector3.RIGHT*.028,top+Vector3.RIGHT*.032,.023,"Brass",BRASS,-1.,12)
 var mat_brass:=StandardMaterial3D.new();mat_brass.albedo_color=Color("cfad71");mat_brass.roughness=.5;mat_brass.metallic=.30
 var mat_barrel:=StandardMaterial3D.new();mat_barrel.albedo_color=Color("75837c");mat_barrel.roughness=.45;mat_barrel.metallic=.21
 var mat_lens:=StandardMaterial3D.new();mat_lens.albedo_color=Color("bed1bc");mat_lens.roughness=.21;mat_lens.metallic=.16
 q.mount(instrument,{"Brass":mat_brass,"OpticsBarrel":mat_barrel,"Lens":mat_lens})
 # Light the actual inspection rest from the existing task-lamp shade.
 var light:=SpotLight3D.new();light.name="InspectionBenchTaskLight";group.add_child(light)
 light.position=e+Vector3(-.036,-.050,.036)
 light.basis=Basis.looking_at(light.position.direction_to(rest+Vector3.UP*.08),Vector3.UP)
 light.spot_range=.62;light.spot_angle=44.;light.light_color=Color("fff0db");light.light_energy=.85
 light.light_specular=.36;light.shadow_enabled=false
 group=node(host,"IdleExchangeTools",exchange);c=Craft.new()
 slab(c,Vector3(0,.021,.075),Vector3(.49,.042,.32),"Felt",FELT)
 slab(c,Vector3(-.085,.058,.073),Vector3(.218,.034,.187),"Pages",Color("d8cab1"))
 slab(c,Vector3(-.085,.082,.073),Vector3(.225,.016,.194),"Cover",HONEY)
 c.rod(Vector3(.077,.067,.012),Vector3(.150,.067,.147),.008,"Brass",BRASS,-1.,6)
 c.mount(group)
