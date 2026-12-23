
extends RefCounted

const Craft=preload("res://scripts/mesh_craft.gd")
const MODULES: Array[String]=[
 "res://scripts/forge_pepper_early.gd",
 "res://scripts/forge_pepper_drake.gd",
 "res://scripts/forge_pepper_emperor.gd"
]

static func _sleeve(st:SurfaceTool,pts:Array[Vector3],color:Color,out:Vector3) -> void:
 var n:=(pts[2]-pts[0]).cross(pts[1]-pts[0]).normalized()
 if n.is_zero_approx():return
 if n.dot(out)<0.:
  var p:=pts[1]
  pts[1]=pts[2]
  pts[2]=p
  n=-n
 for p in pts:
  st.set_normal(n)
  st.set_color(color)
  st.add_vertex(p)

static func _mount(st:SurfaceTool,parent:Node3D,label:String) -> void:
 st.index()
 var art:=MeshInstance3D.new()
 art.name=label
 art.mesh=st.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=.62
 art.material_override=mat
 parent.add_child(art)

static func _sepals(parent:Node3D) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 8:
  var phi:=TAU*float(j)/8.
  var r:=Vector3(0.,cos(phi),sin(phi))
  var crosswise:=Vector3(0.,-sin(phi),cos(phi))
  var span:=.148+.070*absf(sin(phi))
  var root:=Vector3(-.455,0.,0.)+r*.035
  var middle:=Vector3(-.426,0.,0.)+r*(span*.55)
  var tip:=Vector3(-.387 if j%2==0 else -.403,0.,0.)+r*span
  var spine:=middle+Vector3.RIGHT*.050
  var a:=middle+crosswise*.049
  var b:=middle-crosswise*.049
  var behind:=middle-Vector3.RIGHT*.026
  var bright:=Color("b1ba40").darkened(float(j%3)*.06)
  var jade:=Color("6b841f").lightened(float(j%4)*.055)
  _sleeve(st,[root,a,spine],jade,Vector3.RIGHT)
  _sleeve(st,[spine,a,tip],bright,Vector3.RIGHT)
  _sleeve(st,[root,spine,b],jade.darkened(.23),Vector3.RIGHT)
  _sleeve(st,[spine,tip,b],jade,Vector3.RIGHT)
  _sleeve(st,[root,behind,a],jade.darkened(.32),-Vector3.RIGHT)
  _sleeve(st,[behind,tip,a],jade.darkened(.23),-Vector3.RIGHT)
  _sleeve(st,[root,b,behind],jade.darkened(.36),-Vector3.RIGHT)
  _sleeve(st,[behind,b,tip],jade.darkened(.26),-Vector3.RIGHT)
 _mount(st,parent,"PepperCalyxGuard")

static func _pod(st:SurfaceTool,rows:Array,shade:Color) -> void:
 for i in range(rows.size()-1):
  var a: Array=rows[i]
  var b: Array=rows[i+1]
  for j in 12:
   var s:=TAU*float(j)/12.
   var t:=TAU*float(j+1)/12.
   var n:=Vector3(0.,cos((s+t)*.5),sin((s+t)*.5))
   var p:=Vector3(a[0],float(a[1])*cos(s),float(a[2])+float(a[1])*sin(s))
   var q:=Vector3(b[0],float(b[1])*cos(s),float(b[2])+float(b[1])*sin(s))
   var r:=Vector3(b[0],float(b[1])*cos(t),float(b[2])+float(b[1])*sin(t))
   var w:=Vector3(a[0],float(a[1])*cos(t),float(a[2])+float(a[1])*sin(t))
   var c:=shade.lightened(.12+.10*sin(j*3.1+i*1.3)).darkened(.28*maxf(0.,-n.y))
   _sleeve(st,[p,q,r],c,n)
   _sleeve(st,[p,r,w],c.darkened(.06),n)

static func fittings(parent:Node3D,stage:int) -> void:
 var craft:=Craft.new()
 var a:=Vector3(-.758,0.,0.)
 var b:=Vector3(-.456,0.,0.)
 craft.rod(a,b,.046,"PepperLeather",Color("523320"),.055,12)
 for i in 72:
  var t:=float(i)/72.
  var u:=float(i+1)/72.
  var theta:=TAU*5.*t
  var next:=TAU*5.*u
  var x:=a.lerp(b,t)+Vector3(0.,cos(theta),sin(theta))*(.047+.009*t)
  var y:=a.lerp(b,u)+Vector3(0.,cos(next),sin(next))*(.047+.009*u)
  craft.rod(x,y,.008,"SpiralCinnamonWrap",Color("8c5737").lerp(Color("af704a"),.23+.27*sin(t*8.)),.008,5)
 var stem:=Vector3(-.766,0.,0.)
 for j in 6:
  var phi:=TAU*float(j)/6.
  var dir:=Vector3(0.,cos(phi),sin(phi))
  craft.leaf(stem+Vector3.RIGHT*.018,stem+dir*.047,stem-Vector3.RIGHT*.046+dir*.032,.015,"PommelSepals",Color("6b8c2b"))
 craft.rod(Vector3(-.443,0.,0.),Vector3(-.392,0.,0.),.068,"GreenFruitStem",Color("63782c"),.054,12)
 craft.rod(Vector3(-.462,0.,0.),Vector3(-.432,0.,0.),.063,"BronzeCollar",Color("a7702b"),.067,10)
 craft.mount(parent)
 _sepals(parent)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 _pod(st,[[-.779,.022,0.],[-.805,.043,0.],[-.837,.045,0.],[-.869,.032,.003],[-.893,.017,.009],[-.917,.001,.017]],Color("a81923") if stage<4 else Color("bd2125"))
 _mount(st,parent,"PepperPendant")

static func _fracture(parent:Node3D) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 _pod(st,[[-.416,.059,0.],[-.350,.124,0.],[-.195,.140,.017],[-.041,.117,.024],[.085,.086,.031]],Color("a32124"))
 _mount(st,parent,"FracturedPepperRoot")

static func fragment(parent:Node3D) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 _pod(st,[[.133,.076,.033],[.346,.061,.054],[.569,.033,.039],[.737,.019,-.011],[.848,.001,-.037]],Color("a32124"))
 _mount(st,parent,"FracturedPepperTip")

static func dress(parent:Node3D,stage:int,fractured:bool) -> void:
 if fractured:
  _fracture(parent)
  return
 var index:=0 if stage<=3 else (1 if stage<=6 else 2)
 var source:String=MODULES[index]
 if not ResourceLoader.exists(source):
  _fracture(parent)
  return
 var model:Script=load(source)
 if model==null:
  _fracture(parent)
  return
 if stage==7:
  model.dress(parent,false)
 else:
  model.dress(parent,stage,false)
