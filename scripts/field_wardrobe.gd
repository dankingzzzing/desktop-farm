extends RefCounted

# The player is a pear-shaped seedling. Keep the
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

# Both leaflets grow from the same socket, but curl and roll in different
# directions. The folded midrib is part of the volume, not a line texture.
func _leaf_v(side:float,t:float,a:float)->Vector3:
 var broad:=pow(maxf(.0005,sin(PI*t)),.76)*(.82+.27*t)
 var span:=.152 if side<0. else .205
 var rise:=.086 if side<0. else .130
 var center:=Vector3(side*(.009+span*t),.023+rise*t+.033*sin(PI*t)-.015*t*t*t,side*.021*sin(t*1.7))
 var roll:=lerpf(.91,.49,t)+(side*.19)
 var crosswise:=Vector3(0,sin(roll),cos(roll))
 var upward:=Vector3(0,cos(roll),-sin(roll))
 var across:=sin(a)
 var width:float=(.050 if side<0. else .056)*broad
 var height:=.013*broad*cos(a)-.010*broad*across*across
 return center+crosswise*(width*across)+upward*height

func crown(head: Node3D) -> void:
 var origin:=Vector3(-.036,.158,-.016)
 _egg(origin+Vector3(0,.016,0),Vector3(.035,.073,.035),Color("699153"))
 const LONG:=17
 const AROUND:=16
 for side:float in [-1.,1.]:
  var leafcolor:=Color("478658") if side<0. else Color("78a65c")
  var edge:=Color("87b36b") if side<0. else Color("a5c372")
  for k in LONG:
   for j in AROUND:
    # Reverse the winding across the two mirrored leaf axes.
    var order:=[0,1,2,0,2,3] if side<0. else [0,2,1,0,3,2]
    for c:int in order:
     var t:float=(k+int(c==2 or c==3))/float(LONG)
     var a:float=TAU*(j+int(c==1 or c==2))/float(AROUND)
     var p:=_leaf_v(side,t,a)
     var dt:=_leaf_v(side,minf(1.,t+.002),a)-_leaf_v(side,maxf(0.,t-.002),a)
     var da:=_leaf_v(side,t,a+.002)-_leaf_v(side,t,a-.002)
     var normal:=dt.cross(da).normalized()*-side
     var rib:=pow(absf(cos(a)),12.)*sin(PI*t)
     _tool.set_normal(normal);_tool.set_color(leafcolor.lerp(edge,.18*t+.63*rib));_tool.add_vertex(origin+p)
 _mount(head,"TwinSprout")

func brow(anchor:Node3D,side:float)->void:
 # Warm, short strokes belong to the shell rather than to the moving leaves.
 var base:=Color("956c42")
 const COUNT:=10
 for i in COUNT:
  for j in 8:
   for c:int in [0,2,1,0,3,2]:
    var t:float=(i+int(c==2 or c==3))/float(COUNT)
    var a:=TAU*(j+int(c==1 or c==2))/8.
    var radius:=.001+.0042*sin(t*PI)
    var tangent:=Vector3(1.,.25*cos(t*PI)*PI-side*.12,0.).normalized()
    var normal:=tangent.cross(Vector3.UP).normalized().rotated(tangent,a)
    var p:=Vector3((t-.5)*.050,.0048*sin(t*PI)-side*(t-.5)*.006,.002)
    _tool.set_color(base);_tool.set_normal(normal);_tool.add_vertex(p+normal*radius)
 _mount(anchor,"LinenBrow")

# A shaped waist apron shares the satchel draw call. Its contoured top
# disappears under the sling and the raised seed pocket sits on fabric,
# never painted onto the yellow coat or the player's face.
func _cloth_point(angle:float,y:float,lift:float)->Vector3:
 var r:=_radius(y)+Vector2.ONE*lift
 return Vector3(sin(angle)*r.x,y,cos(angle)*r.y)

func _apron_vertex(angle:float,y:float,lift:float,tint:Color)->void:
 var p:=_cloth_point(angle,y,lift)
 var u:=_cloth_point(angle+.002,y,lift)-p
 var v:=_cloth_point(angle,y+.001,lift)-p
 _tool.set_normal(u.cross(v).normalized());_tool.set_color(tint);_tool.add_vertex(p)

func _work_apron()->void:
 const RIBS:=30
 const ROWS:=[0.,.08,.30,.62,.93,1.]
 var canvas:=Color("70907d");var bound:=Color("526f61")
 for rib in RIBS:
  for row in ROWS.size()-1:
   for c in [0,2,1,0,3,2]:
    var u:float=(rib+int(c==2 or c==3))/float(RIBS)
    var v:float=ROWS[row+int(c==1 or c==2)]
    var angle:=lerpf(-1.57,1.42,u)
    var top:=.422+.105*sin(angle)
    var side_rise:=pow(absf(u*2.-1.),3.0)
    var hem:=.252+.076*side_rise+.010*sin(angle*2.4+.3)
    var h:=lerpf(top,hem,v)
    var lift:=.008+.012*v+.004*v*cos(angle*7.1+.4)
    # The rolled lower binding subtly ruffles outward; no hovering outline.
    if row==ROWS.size()-2:lift+=.002
    var tint:=bound if row==ROWS.size()-2 or rib in [0,RIBS-1] else canvas
    _apron_vertex(angle,h,lift,tint)
 # A small lopsided seed pocket, with its lips and lower corners fitted to
 # the pear; the gold top stitch remains visible at playing distance.
 for u_step in 10:
  for row in 4:
   for c in [0,2,1,0,3,2]:
    var u:float=(u_step+int(c==2 or c==3))*.1
    var v:float=[0.,.13,.43,.83,1.][row+int(c==1 or c==2)]
    var a:=lerpf(-.65,-.09,u)+.035*v*(1.-2.*u)
    var top:=.376+.014*(u-.5)
    var bottom:=.297+.021*pow(absf(u*2.-1.),2.)
    var tint:=Color("ddbc79") if row==0 else Color("587a69")
    var relief:=.026+.011*sin(u*PI)*(1.-v*.52)
    _apron_vertex(a,lerpf(top,bottom,v),relief,tint)

# Seed-shaped, raised embroidery follows the same drape. Low tessellation
# and a single material keep it inexpensive and readable from playing range.
func _seed_stitch(a0:float,y0:float,a1:float,y1:float,half_angle:float,tint:Color)->void:
 for i in 8:
  for c in [0,1,2,0,2,3]:
   var t:float=(i+int(c==1 or c==2))/8.
   var w:=.003+half_angle*sin(t*PI)
   var sign_x:=1. if c in [2,3] else -1.
   _apron_vertex(lerpf(a0,a1,t)+sign_x*w,lerpf(y0,y1,t),.031,tint)

func satchel(trunk: Node3D) -> void:
 _work_apron()
 _seed_stitch(.47,.340,.41,.391,.016,Color("c7b88a"))
 _seed_stitch(.438,.361,.568,.383,.036,Color("b9bb85"))
 _seed_stitch(.423,.373,.326,.398,.033,Color("e2c98f"))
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
