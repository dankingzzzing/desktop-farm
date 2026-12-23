extends RefCounted
## Egg bodies use Y for height and Z for the illustrated front.
const Craft := preload("res://scripts/mesh_craft.gd")
const Early := preload("res://scripts/forge_egg_early.gd")
const Late := preload("res://scripts/forge_egg_late.gd")
const ANGLE := -1.12

static func dress(parent: Node3D, stage: int, broken: bool) -> void:
 var body := Node3D.new()
 body.name = "EggBody"
 body.position.x = -.39
 body.basis = Basis(Vector3.RIGHT, ANGLE) * Basis(Vector3.FORWARD, PI*.5)
 parent.add_child(body)
 if broken:
  var c := Craft.new()
  for i in 7:
   var a := TAU*float(i)/7.
   var radial := Vector3(cos(a),0,sin(a))
   c.leaf(radial*.07, radial*.14+Vector3.UP*.12, radial*.21+Vector3.UP*(.20 if i%2==0 else .155), .11, "BrokenShell", Color("c39361"), .12)
  c.egg(Vector3(0,.11,0),Vector3(.22,.11,.19),"BrokenYolk",Color("ee971c"),Basis.IDENTITY,10)
  c.mount(body)
 elif stage < 4:
  Early.build(body,stage)
 else:
  Late.build(body,stage)

static func fragment(parent: Node3D) -> void:
 var c := Craft.new()
 c.leaf(Vector3(.02,0,0),Vector3(.12,.028,.06),Vector3(.25,.04,.02),.09,"ShellChip",Color("d4a476"),.72)
 c.mount(parent)

static func fittings(parent: Node3D) -> void:
 var guard := Node3D.new()
 guard.name = "EggFittings"
 guard.rotation.x = ANGLE
 parent.add_child(guard)
 var c := Craft.new()
 c.rod(Vector3(-.789,0,0),Vector3(-.435,0,0),.053,"EggLeather",Color("62331f"),.064,12)
 for i in 42:
  var a := TAU*4.4*float(i)/42.
  var b := TAU*4.4*float(i+1)/42.
  var start := lerpf(-.781,-.445,float(i)/42.)
  var end := lerpf(-.781,-.445,float(i+1)/42.)
  c.rod(Vector3(start,.060*cos(a),.060*sin(a)),Vector3(end,.060*cos(b),.060*sin(b)),.009,"EggBinding",Color("915131"),.009,7)
 c.rod(Vector3(-.452,0,0),Vector3(-.385,0,0),.078,"GoldCollar",Color("ce8a12"),.087,14)
 c.rod(Vector3(-.391,0,0),Vector3(-.344,0,0),.061,"GoldCollar",Color("ce8a12"),.052,12)
 c.rod(Vector3(-.793,0,0),Vector3(-.773,0,0),.070,"GoldCollar",Color("ce8a12"),.068,14)
 for side: float in [-1.,1.]:
  c.leaf(Vector3(-.429,.035*side,.02),Vector3(-.391,.185*side,.03),Vector3(-.277,.328*side,.022),.079,"GiltFlight",Color("e6a02a"),PI*.5)
  c.leaf(Vector3(-.427,.035*side,-.018),Vector3(-.421,.178*side,-.025),Vector3(-.346,.289*side,-.028),.059,"AmberFlight",Color("b46813"),PI*.45)
  for i in 4:
   var x := -.414+.024*i
   var y := (.081+.044*i)*side
   c.leaf(Vector3(x-.004,y*.81,.055),Vector3(x+.013,y,.064),Vector3(x+.041,y+.042*side,.038),.033,"GoldFeathers",Color("e3aa40").darkened(.055*(i%2)),PI*.46)
  c.rod(Vector3(-.418,.035*side,.058),Vector3(-.324,.253*side,.060),.008,"GoldQuill",Color("a96113"),.004,7)
 c.egg(Vector3(-.853,0,0),Vector3(.166,.139,.136),"EggPommel",Color("d9b286"),Basis.IDENTITY,10)
 for i in 8:
  var a := TAU*float(i)/8.
  var dx := .030*sin(2*a)
  c.egg(Vector3(-.853+dx,.065*cos(a),.064*sin(a)),Vector3(.012,.009,.009),"PommelFlecks",Color("a86937"),Basis.IDENTITY,5)
 var gold_parts := {}
 var tones := {"GoldCollar":"ce8a12","GiltFlight":"e6a02a","AmberFlight":"b46813","GoldFeathers":"e3aa40","GoldQuill":"a96113"}
 for key in tones:
  var metal := StandardMaterial3D.new()
  metal.albedo_color = Color(tones[key])
  metal.roughness = .49
  metal.metallic = .24
  gold_parts[key] = metal
 c.mount(guard,gold_parts)
