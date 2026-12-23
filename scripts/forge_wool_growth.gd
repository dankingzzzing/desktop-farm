extends RefCounted
## Fleece bodies are upright in their own space; the standard forge bench mounts them horizontally.
const Craft := preload("res://scripts/mesh_craft.gd")
const Early := preload("res://scripts/forge_wool_early.gd")
const Creature := preload("res://scripts/forge_wool_creature.gd")
const FarmForms := preload("res://scripts/forge_wool_farm.gd")
const Final := preload("res://scripts/forge_wool_final.gd")
const ANGLE := -1.12

static func _profile() -> Basis:
 return Basis(Vector3.RIGHT, ANGLE) * Basis(Vector3.FORWARD, PI*.5)

static func dress(parent: Node3D, stage: int, broken: bool) -> void:
 var body := Node3D.new()
 body.name = "WoolBody"
 body.position.x = -.39
 body.basis = _profile()
 parent.add_child(body)
 if broken:
  var c := Craft.new()
  c.egg(Vector3(0,.08,0),Vector3(.27,.28,.20),"FrayedFleece",Color("b98f83"),Basis.IDENTITY,10)
  c.egg(Vector3(.07,.15,.02),Vector3(.19,.19,.19),"TwistedFiber",Color("d3a893"),Basis(Vector3.FORWARD,.5),8)
  c.mount(body)
 elif stage < 2:
  Early.build(body, stage)
 elif stage < 4:
  Creature.build(body, stage)
 elif stage < 6:
  FarmForms.build(body, stage)
 else:
  Final.build(body, stage)

static func fragment(parent: Node3D) -> void:
 var c := Craft.new()
 c.egg(Vector3(.15,.025,.05),Vector3(.24,.11,.13),"FleeceTear",Color("cda18e"),Basis(Vector3.FORWARD,.55),8)
 c.mount(parent)

static func _swept(root: Node3D, points: PackedVector3Array, sizes: PackedFloat32Array, label: String, colors: Array[Color], sides: int, metal: float=0.) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings: Array[PackedVector3Array] = []
 for i in points.size():
  var t := (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
  var a := t.cross(Vector3.BACK).normalized()
  if a.length_squared()<.01:a=t.cross(Vector3.UP).normalized()
  var b := t.cross(a).normalized()
  var ring := PackedVector3Array()
  for j in sides:
   var theta := TAU*float(j)/sides+.23
   ring.append(points[i]+sizes[i]*(a*cos(theta)+b*sin(theta)))
  rings.append(ring)
 for i in range(rings.size()-1):
  for j in sides:
   var k := (j+1)%sides
   var tone := colors[(j+floori(float(i)/5.))%colors.size()]
   _tri(st,rings[i][j],rings[i][k],rings[i+1][k],tone)
   _tri(st,rings[i][j],rings[i+1][k],rings[i+1][j],tone)
 for j in sides:
  var k := (j+1)%sides
  _tri(st,points[0],rings[0][k],rings[0][j],colors[0])
  _tri(st,points[-1],rings[-1][j],rings[-1][k],colors[0])
 var part := MeshInstance3D.new()
 part.name = label
 part.mesh = st.commit()
 var mat := StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.roughness=.59 if metal>0. else .92
 mat.metallic=metal
 part.material_override=mat
 root.add_child(part)

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
 var n := (c-a).cross(b-a)
 if n.length_squared()<1e-13:return
 n=n.normalized()
 for p in [a,b,c]:
  st.set_normal(n)
  st.set_color(col)
  st.add_vertex(p)

static func fittings(parent: Node3D) -> void:
 var guard := Node3D.new()
 guard.name = "WoolFittings"
 guard.basis = _profile()
 guard.position.x = -.39
 parent.add_child(guard)
 var c := Craft.new()
 c.rod(Vector3(0,-.41,0),Vector3(0,-.065,0),.055,"BurnishedLeather",Color("562b20"),.064,12)
 c.rod(Vector3(0,-.088,0),Vector3(0,.064,0),.084,"AntiqueGoldSeat",Color("a86520"),.055,12)
 c.rod(Vector3(0,-.415,0),Vector3(0,-.390,0),.066,"PommelMount",Color("9e5b22"),.068,12)
 c.egg(Vector3(0,-.467,0),Vector3(.15,.158,.153),"TurquoiseYarnCore",Color("156e69"),Basis.IDENTITY,12)
 c.mount(guard)
 var rope := PackedVector3Array()
 var rope_r := PackedFloat32Array()
 for i in 67:
  var t:=float(i)/66.
  var a:=TAU*4.45*t
  rope.append(Vector3(.058*cos(a),lerpf(-.398,-.085,t),.058*sin(a)))
  rope_r.append(.009)
 _swept(guard,rope,rope_r,"CrossgrainWrap",[Color("8e533c"),Color("6f3928")],7)
 for side: float in [-1.,1.]:
  var curl := PackedVector3Array([Vector3(.025*side,-.045,0)])
  var thick := PackedFloat32Array([.073])
  for i in 22:
   var t:=float(i)/21.
   var a:=2.83-TAU*.99*t
   var radius:=lerpf(.127,.012,t)
   curl.append(Vector3(side*(.203+cos(a)*radius),-.039+sin(a)*radius,.018+sin(PI*t)*.02))
   thick.append(lerpf(.065,.008,t))
  _swept(guard,curl,thick,"GoldenRamScroll",[Color("a85c18"),Color("ca852a"),Color("deb052"),Color("8d4814")],8,.25)
 for band in 8:
  var axis:=Basis(Vector3.RIGHT, .38 + .86*(band%3))*Basis(Vector3.UP,.49*band)
  var path:=PackedVector3Array()
  var width:=PackedFloat32Array()
  for i in 35:
   var a:=TAU*float(i)/34.
   var d:=.019*sin(band*.66)
   path.append(Vector3(0,-.467,0)+axis*Vector3(.079*cos(a),.08*sin(a),d))
   width.append(.009 if band%2==0 else .012)
  _swept(guard,path,width,"TurquoiseWinding",[Color("08756e"),Color("169c91"),Color("44b8a9"),Color("227a75")],6)
