extends RefCounted

# The player in both field and expedition is a pear-shaped seedling. Keep the
# coat, the face and its satchel on the same analytic surface, independent of
# the moving head pivot that carries the leaves. Y is in avatar-local metres.
const CENTER:=Vector3(0.,.51,0.)
const SIZE:=Vector3(.659,.696,.558)
const CLOTH:=Color("397465")
const HEM:=Color("255448")
const TRIM:=Color("e8b65e")
const LEATHER:=Color("9a5034")
const SOLE:=Color("543831")

static func _taper(y: float) -> float:
 return lerpf(1.15,.78,smoothstep(-.27,.43,y))

static func _radius(y: float) -> Vector2:
 var v:=(y-CENTER.y)/SIZE.y
 return Vector2(SIZE.x,SIZE.z)*_taper(v)*sqrt(maxf(0.,.25-v*v))

static func _front(x: float,y: float) -> float:
 var r:=_radius(y)
 return r.y*sqrt(maxf(0.,1.-x*x/(r.x*r.x)))

static func face(x: float,y: float) -> Transform3D:
 var z:=_front(x,y)
 var normal:=Vector3(z-_front(x+.001,y),z-_front(x,y+.001),.001).normalized()
 return Transform3D(Basis.looking_at(normal,Vector3.UP,true),Vector3(x,y,z))

static func coat(node: MeshInstance3D) -> void:
 var sphere:=SphereMesh.new()
 sphere.radius=.5;sphere.height=1.;sphere.radial_segments=40;sphere.rings=25
 var arrays:=sphere.surface_get_arrays(0)
 var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 for i in points.size():
  var p:=points[i]
  var width:=_taper(p.y)
  # Correct the normal's vertical component as the coat tapers.
  var slope:=(_taper(p.y+.001)-_taper(p.y-.001))/.002
  normals[i]=Vector3(p.x/width,p.y-slope*(p.x*p.x+p.z*p.z)/width,p.z/width).normalized()
  points[i]=Vector3(p.x*width,p.y,p.z*width)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_NORMAL]=normals
 var body_mesh:=ArrayMesh.new()
 body_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 node.mesh=body_mesh

# One vertex-coloured surface per moving part; no nodes allocated during play.
var _tool:=SurfaceTool.new()
var _fabric:=StandardMaterial3D.new()

func _init() -> void:
 _fabric.vertex_color_use_as_albedo=true
 _fabric.vertex_color_is_srgb=true
 _fabric.roughness=.83
 _tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func _append(mesh: Mesh,tint: Color,pose:=Transform3D.IDENTITY) -> void:
 var a:=mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 var it: PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var normal_basis:=pose.basis.inverse().transposed()
 for i in it:
  _tool.set_color(tint)
  _tool.set_normal((normal_basis*normals[i]).normalized())
  _tool.add_vertex(pose*vertices[i])

func _egg(p: Vector3,size: Vector3,tint: Color,rotation:=Basis.IDENTITY) -> void:
 var egg:=SphereMesh.new()
 egg.radius=.5;egg.height=1.;egg.radial_segments=12;egg.rings=7
 _append(egg,tint,Transform3D(rotation.scaled_local(size),p))

func _mount(parent: Node3D,label: String) -> MeshInstance3D:
 var mesh:=MeshInstance3D.new()
 mesh.name=label
 _tool.index()
 mesh.mesh=_tool.commit()
 mesh.material_override=_fabric
 parent.add_child(mesh)
 _tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 return mesh

func crown(head: Node3D) -> void:
 # Two folded leaves with different reaches. Their stems meet below the coat.
 var origin:=Vector3(-.036,.158,-.016)
 _egg(origin+Vector3(0,.016,0),Vector3(.034,.074,.035),CLOTH)
 for side in [-1.,1.]:
  var d:=float(side)
  var leaf:=SphereMesh.new()
  leaf.radius=.5;leaf.height=1.;leaf.radial_segments=18;leaf.rings=11
  var a:=leaf.surface_get_arrays(0)
  var pts: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  var length:=.145 if d<0. else .199
  var end_height:=.075 if d<0. else .121
  var turn:=Basis(Vector3.RIGHT,.16)*Basis(Vector3.UP,d*.28)
  for i in pts.size():
   var p:=pts[i]
   var t:=p.x*d+.5
   var y:=.035+end_height*t+.034*sin(PI*t)-.062*absf(p.z)+p.y*.056
   pts[i]=origin+turn*Vector3(d*length*t,y,p.z*(.115+.037*t))
  var tri: PackedInt32Array=a[Mesh.ARRAY_INDEX]
  var st:=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in tri:st.add_vertex(pts[i])
  st.generate_normals()
  st.index()
  _append(st.commit(),Color("479665") if d<0. else Color("73ad52"))
 _mount(head,"TwinSprout")

func satchel(trunk: Node3D) -> void:
 # A contoured sling continues around the back under the flap.
 const SECTIONS:=48
 const STRIP:=[-.027,-.019,.019,.027]
 for i in SECTIONS:
  for j in 3:
   var tint: Color=[HEM,CLOTH,HEM][j]
   for corner in [0,1,2,0,2,3]:
    var angle:=TAU*(i+int(corner==2 or corner==3))/SECTIONS
    var h: float=.432+.105*sin(angle)+STRIP[j+int(corner==1 or corner==2)]
    var r:=_radius(h)+Vector2.ONE*.0055
    var p:=Vector3(sin(angle)*r.x,h,cos(angle)*r.y)
    _tool.set_normal(Vector3(p.x/r.x,(h-.455)*3.,p.z/r.y).normalized())
    _tool.set_color(tint)
    _tool.add_vertex(p)
 var brooch:=face(.094,.46)
 _egg(brooch*Vector3(0,0,.010),Vector3(.105,.105,.030),HEM,brooch.basis)
 _egg(brooch*Vector3(0,0,.020),Vector3(.083,.083,.030),TRIM,brooch.basis)
 for d in [-1.,1.]:
  _egg(brooch*Vector3(.014*d,0,.035),Vector3(.039,.022,.011),HEM,brooch.basis*Basis(Vector3.BACK,d*.71))
 var pack:=preload("res://scripts/mesh_craft.gd").new()
 pack.rounded_box(Vector3(.012,.439,-.293),Vector3(.345,.240,.148),.052,"Canvas",CLOTH)
 pack.rounded_box(Vector3(.012,.489,-.353),Vector3(.344,.136,.078),.039,"Flap",Color("77a069"))
 pack.rounded_box(Vector3(.012,.420,-.388),Vector3(.070,.115,.036),.018,"Tab",LEATHER)
 for part in pack.surfaces():_append(part.mesh,part.color)
 _egg(Vector3(.012,.420,-.409),Vector3(.039,.039,.014),TRIM)
 _mount(trunk,"SeedSatchel")

func smile(parent: Node3D) -> void:
 var curve:=Curve3D.new()
 curve.add_point(Vector3(-.044,.017,-.007),Vector3.ZERO,Vector3(.019,-.026,.009))
 curve.add_point(Vector3(.044,.017,-.007),Vector3(-.019,-.026,.009),Vector3.ZERO)
 var cocoa:=Color("543338")
 var path:=PackedVector3Array()
 for i in 13:path.append(curve.sample(0,i/12.))
 for i in 12:
  for j in 8:
   for corner in [0,1,2,0,2,3]:
    var k:=i+int(corner==1 or corner==2)
    var tangent:=(path[mini(k+1,12)]-path[maxi(0,k-1)]).normalized()
    var angle:=TAU*(j+int(corner==2 or corner==3))/8.
    var n:=tangent.cross(Vector3.UP).normalized().rotated(tangent,angle)
    _tool.set_color(cocoa)
    _tool.set_normal(n)
    _tool.add_vertex(path[k]+n*.008)
 for x in [-.044,.044]:_egg(Vector3(x,.017,-.007),Vector3.ONE*.016,cocoa)
 _mount(parent,"Smile")

func mitten(hand: Node3D,side: float) -> void:
 _egg(Vector3(0,-.008,0),Vector3(.124,.136,.128),LEATHER)
 _egg(Vector3(-.036*side,.002,.043),Vector3(.062,.073,.067),LEATHER)
 var wrist:=Basis(Vector3.BACK,-side*.33)
 _egg(Vector3(.023*side,.043,0),Vector3(.141,.068,.142),HEM,wrist)
 _egg(Vector3(.028*side,.055,0),Vector3(.141,.066,.143),CLOTH,wrist)
 # Two golden stitches echo the twin sprout on the satchel clasp. Bond them
 # to the curved back of the mitten, away from the thumb and folded cuff.
 for d in [-1.,1.]:
  var x:=.016*side+float(d)*.009
  var y:=-.025
  var z:=.061*sqrt(1.-pow(x/.062,2.)-pow((y+.008)/.068,2.))
  var normal:=Vector3(x/.062,(y+.008)/.068,z/.064).normalized()
  var tangent:=Basis.looking_at(normal,Vector3.UP,true)
  _egg(Vector3(x,y,z),Vector3(.024,.011,.011),TRIM if d<0. else Color("ffda90"),tangent*Basis(Vector3.BACK,-d*.66))
 _mount(hand,"FieldGlove")

func sock(shin: Node3D) -> void:
 # Keep the cuff on the shin; the ankle can pitch independently during a step.
 _egg(Vector3(0,-.053,0),Vector3(.132,.144,.139),CLOTH)
 _egg(Vector3(0,-.020,0),Vector3(.149,.064,.151),HEM)
 _mount(shin,"KnitCuff")

func boot(ankle: Node3D) -> void:
 _egg(Vector3(0,-.036,.043),Vector3(.185,.050,.247),SOLE)
 _egg(Vector3(0,-.011,.044),Vector3(.185,.097,.249),LEATHER)
 _egg(Vector3(0,.020,.001),Vector3(.157,.105,.161),LEATHER)
 _mount(ankle,"AcornBoot")
