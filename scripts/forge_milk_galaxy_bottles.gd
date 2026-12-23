extends RefCounted
## Milk->galaxy, first two stages. Y up, +Z front; no cow emblem, no hilt here.

class Drift extends Node3D:
 var elapsed := 0.0
 var anchor := Vector3.ZERO
 var pose := Vector3.ZERO
 var phase := 0.0
 var lid := false
 func _process(dt: float) -> void:
  elapsed = fmod(elapsed + dt, 500.0)
  var t := elapsed * 1.8 + phase
  if lid:
   position = anchor + Vector3(0.007 * sin(t*.72), 0.018 * sin(t), 0)
   rotation = pose + Vector3(.05 * sin(t), .065 * sin(t*.72), .045 * cos(t))
  else:
   position = anchor + Vector3(.006*sin(t), .018*sin(t*1.32), .004*cos(t))

static func _mat(hex: String, rough: float, metal: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 var c := Color(hex)
 c.a = alpha
 m.albedo_color = c
 m.roughness = rough
 m.metallic = metal
 if alpha < 1.0:
  m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
  m.render_priority = 1
 return m

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
 var n := (c - a).cross(b - a).normalized()
 if n.length_squared() < 0.001: return
 for v: Vector3 in [a,b,c]:
  st.set_normal(n)
  st.add_vertex(v)

static func _finish(parent: Node3D, label: String, st: SurfaceTool, mat: Material) -> MeshInstance3D:
 var node := MeshInstance3D.new()
 node.name = label
 node.mesh = st.commit()
 node.material_override = mat
 parent.add_child(node)
 return node

static func _ring_point(p: Vector2, idx: int, sides: int, rib: float) -> Vector3:
 var a := TAU * (idx + .5) / sides
 var r := p.x * (1.0 + (rib if idx % 2 == 0 else 0.0))
 return Vector3(sin(a)*r,p.y,cos(a)*r*.93)

static func _lathe(parent: Node3D, label: String, rings: Array[Vector2], n: int, mat: Material, rib: float = 0.0) -> MeshInstance3D:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(rings.size()-1):
  for i in n:
   var a := _ring_point(rings[j],i,n,rib)
   var b := _ring_point(rings[j],i+1,n,rib)
   var c := _ring_point(rings[j+1],i+1,n,rib)
   var d := _ring_point(rings[j+1],i,n,rib)
   _tri(st,a,d,c)
   _tri(st,a,c,b)
 for i in n:
  _tri(st,Vector3.UP*rings[0].y,_ring_point(rings[0],i,n,rib),_ring_point(rings[0],i+1,n,rib))
  _tri(st,Vector3.UP*rings[-1].y,_ring_point(rings[-1],i+1,n,rib),_ring_point(rings[-1],i,n,rib))
 return _finish(parent,label,st,mat)

static func _pearl(parent: Node3D, label: String, radius: float, mat: Material) -> void:
 var mesh := SphereMesh.new()
 mesh.radius = radius
 mesh.height = 2*radius
 mesh.radial_segments = 9
 mesh.rings = 4
 var n := MeshInstance3D.new()
 n.name=label
 n.mesh=mesh
 n.material_override=mat
 parent.add_child(n)

static func _lid(parent: Node3D) -> void:
 # One stamped cap with crimped skirt, aquarelle-red side and cherry upper surface.
 _lathe(parent,"CrimpedCherryCap",[Vector2(.094,-.029),Vector2(.109,-.020),Vector2(.107,.022),Vector2(.098,.030)],24,_mat("a92a24",.36,.17),.048)
 _lathe(parent,"CapTopDisc",[Vector2(.098,.029),Vector2(.092,.035),Vector2(.079,.036)],12,_mat("da3c32",.34,.15))
 _lathe(parent,"UndersideSeal",[Vector2(.092,-.031),Vector2(.086,-.033)],12,_mat("662a25",.52))

static func _stream(parent: Node3D, label: String, curve: Array[Vector3], radii: PackedFloat32Array, mat: Material) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings: Array[PackedVector3Array] = []
 var radials := 9
 for j in curve.size():
  var tangent := (curve[mini(j+1,curve.size()-1)] - curve[maxi(0,j-1)]).normalized()
  var side := Vector3.BACK.cross(tangent).normalized()
  if side.length_squared() < .1: side = Vector3.RIGHT
  var facing := tangent.cross(side).normalized()
  var ring := PackedVector3Array()
  for i in radials:
   var t := TAU*i/radials
   ring.append(curve[j]+(side*cos(t)+facing*sin(t))*radii[j])
  rings.append(ring)
 for j in range(curve.size()-1):
  for i in radials:
   var k := (i+1)%radials
   _tri(st,rings[j][i],rings[j+1][i],rings[j+1][k])
   _tri(st,rings[j][i],rings[j+1][k],rings[j][k])
 _finish(parent,label,st,mat)

static func _crown(parent: Node3D, milk: Material) -> void:
 # A flared, torn sheet rather than disconnected spheres. Vary height per petal.
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings: Array[PackedVector3Array] = []
 var n := 49
 for j in 5:
  var row := PackedVector3Array()
  var u := float(j)/4
  for i in n:
   var a := TAU*i/n
   var peak := pow(.5+.5*cos(7*a+.7*sin(2*a)), 2.4)
   var r := lerpf(.062,.106+.035*peak,u)+.022*u*u
   var y := .015 + u*(.075 + .087*peak+.022*sin(a+.1))
   row.append(Vector3(r*cos(a),y,r*sin(a)))
  rings.append(row)
 for j in 4:
  for i in n:
   var k := (i+1)%n
   _tri(st,rings[j][i],rings[j][k],rings[j+1][k])
   _tri(st,rings[j][i],rings[j+1][k],rings[j+1][i])
 var shellmat := milk.duplicate() as StandardMaterial3D
 shellmat.cull_mode = BaseMaterial3D.CULL_DISABLED
 _finish(parent,"MilkCorolla",st,shellmat)
 _stream(parent,"RisingMilkPoint",[Vector3(0,0,0),Vector3(-.015,.09,.002),Vector3(-.006,.195,.009),Vector3(.018,.309,.012),Vector3(.033,.437,.004),Vector3(.042,.544,0)],PackedFloat32Array([.065,.057,.041,.025,.013,.0008]),milk)
 for path_id in 4:
  var angle := [.18,2.61,4.01,5.42][path_id] as float
  var axis := Vector3(cos(angle),0,sin(angle))
  var height := [.20,.265,.135,.18][path_id] as float
  var reach := [.165,.152,.159,.148][path_id] as float
  var pts: Array[Vector3] = []
  for j in 6:
   var u := j/5.0
   pts.append(axis*(.06+(reach-.06)*pow(u,1.58))+Vector3.UP*(.046+height*(1.50*u-.50*u*u)))
  _stream(parent,"SplashFinger%d"%path_id,pts,PackedFloat32Array([.029,.023,.018,.015,.018,.003]),milk)
 for i in 5:
  var spots: Array[Vector3] = [Vector3(-.19,.28,.01),Vector3(-.10,.358,-.025),Vector3(.145,.27,.04),Vector3(.195,.22,-.04),Vector3(-.17,.143,.07)]
  var node := Drift.new()
  node.name="SuspendedDroplet%d"%i
  node.anchor=spots[i]
  node.position=node.anchor
  node.phase=i*1.97
  parent.add_child(node)
  _pearl(node,"MilkPearl", [.023,.020,.028,.015,.013][i],milk)

static func build(root: Node3D, level: int) -> void:
 if level != 9 and level != 12: return
 var body := Node3D.new()
 body.name = "CappedDairyFlask" if level == 9 else "RisingMilkFlask"
 root.add_child(body)
 var milk := _mat("e4cba4",.47)
 var cream := _mat("eedab7",.40)
 var glass := _mat("d5d6ce",.17,.04,.112)
 var edge := _mat("cbd0c8",.18,.08,.46)
 var jar := Node3D.new()
 jar.name = "FacetedGlassVessel"
 body.add_child(jar)
 var h := 1.09 if level==9 else .90
 var r := .207 if level==9 else .188
 var profile: Array[Vector2] = [Vector2(r*.74,.004),Vector2(r*.94,.031*h),Vector2(r,.074*h),Vector2(r,.592*h),Vector2(r*.975,.657*h),Vector2(r*.72,.79*h),Vector2(r*.53,.858*h),Vector2(r*.485,.919*h),Vector2(r*.485,.966*h),Vector2(r*.54,.977*h),Vector2(r*.54,.991*h),Vector2(r*.44,.992*h),Vector2(r*.44,.945*h)]
 _lathe(jar,"ClearBottleSilhouette",profile,10,glass)
 _lathe(jar,"PressedGlassFoot",[Vector2(r*.75,.003),Vector2(r*.92,.022*h),Vector2(r*.965,.038*h),Vector2(r*.95,.048*h)],10,edge)
 _lathe(jar,"RolledGlassLip",[Vector2(r*.48,.938*h),Vector2(r*.535,.943*h),Vector2(r*.54,.959*h),Vector2(r*.485,.968*h)],12,edge)
 var fill_y := .635*h if level==9 else .577*h
 _lathe(jar,"OpaqueMilkInside",[Vector2(r*.72,.026*h),Vector2(r*.90,.041*h),Vector2(r*.946,.079*h),Vector2(r*.946,fill_y-.012),Vector2(r*.94,fill_y)],10,milk)
 _lathe(jar,"MilkMeniscus",[Vector2(r*.937,fill_y-.005),Vector2(r*.941,fill_y+.006),Vector2(r*.87,fill_y+.003)],10,cream)
 if level==9:
  var cap := Node3D.new()
  cap.name="SealedRedCap"
  cap.position.y=.989*h+.025
  body.add_child(cap)
  _lid(cap)
 else:
  var burst := Node3D.new()
  burst.name="BurstFromBottleMouth"
  burst.position.y=h*.971
  body.add_child(burst)
  _crown(burst,cream)
  var cap := Drift.new()
  cap.name="AirborneRedCap"
  cap.lid=true
  cap.anchor=Vector3(.249,1.337,-.017)
  cap.pose=Vector3(-.58,-.16,-.53)
  cap.position=cap.anchor
  cap.rotation=cap.pose
  body.add_child(cap)
  _lid(cap)
