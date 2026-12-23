extends RefCounted
## Procedural toy-like milk tea profiles, centered in their own frontal plane.
const Craft := preload("res://scripts/mesh_craft.gd")
const Early := preload("res://scripts/forge_milk_tea_early.gd")
const Late := preload("res://scripts/forge_milk_tea_late.gd")
const ANGLE := -1.12

static func dress(parent: Node3D, stage: int, broken: bool) -> void:
 var body := Node3D.new()
 body.name = "MilkTeaBody"
 body.position.x = -.39
 body.rotation.x = ANGLE
 parent.add_child(body)
 if broken:
  var c := Craft.new()
  c.rod(Vector3.ZERO,Vector3(.18,.02,0),.14,"CrackedTeaCupFoot",Color("ab693b"),.18,10)
  c.egg(Vector3(.14,-.08,.115),Vector3(.11,.095,.082),"StrayPearl",Color("402019"),Basis.IDENTITY,8)
  c.mount(body)
 elif stage < 4:
  Early.build(body,9+stage*3)
 else:
  Late.build(body,9+stage*3)

static func fragment(parent: Node3D) -> void:
 var c := Craft.new()
 c.rod(Vector3(.02,0,0),Vector3(.23,.04,.06),.061,"TeaCeramicFragment",Color("dc9151"),.028,6)
 c.mount(parent)

static func fittings(parent: Node3D) -> void:
 var guard := Node3D.new()
 guard.name = "MilkTeaFittings"
 guard.rotation.x = ANGLE
 parent.add_child(guard)
 var c := Craft.new()
 c.rod(Vector3(-.787,0,0),Vector3(-.434,0,0),.053,"TeaChestnut",Color("63301b"),.065,12)
 c.rod(Vector3(-.459,0,0),Vector3(-.365,0,0),.063,"TeaStem",Color("765018"),.053,10)
 for i in 48:
  var a := TAU*4.6*float(i)/48.
  var b := TAU*4.6*float(i+1)/48.
  var x := lerpf(-.777,-.452,float(i)/48.)
  var y := lerpf(-.777,-.452,float(i+1)/48.)
  c.rod(Vector3(x,.061*cos(a),.061*sin(a)),Vector3(y,.061*cos(b),.061*sin(b)),.008,"TeaLeatherWrap",Color("874b31"),.008,7)
 for side: float in [-1.,1.]:
  c.leaf(Vector3(-.444,0,.009),Vector3(-.37,.158*side,.045),Vector3(-.34,.257*side,.032),.073,"TeaLeafFace",Color("4d8029"),PI*.48)
  c.leaf(Vector3(-.449,0,-.019),Vector3(-.412,.13*side,-.068),Vector3(-.36,.208*side,-.089),.048,"TeaLeafBack",Color("396020"),PI*.48)
  c.rod(Vector3(-.437,0,.026),Vector3(-.362,.184*side,.048),.007,"TeaLeafVein",Color("819b40"),.002,5)
 c.egg(Vector3(-.844,0,0),Vector3(.167,.158,.156),"TeaPearlPommel",Color("422018"),Basis(Vector3.RIGHT,.3),9)
 var pearl := StandardMaterial3D.new()
 pearl.albedo_color = Color("431f19")
 pearl.roughness = .24
 pearl.metallic_specular = .58
 c.mount(guard,{"TeaPearlPommel":pearl})
