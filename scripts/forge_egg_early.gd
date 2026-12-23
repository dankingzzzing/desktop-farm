extends RefCounted
## Egg body: upright +Y, fronts toward +Z, hilt joins y=0.
const SEG := 24
const BASE := .018
const HEIGHT := 1.265
const WIDTH := .418
const DEPTH := .785
const SHELL := Color("dfb586")
const LIGHT := Color("f3d5a8")
const EDGE := Color("a9693a")
const YOLK := Color("eb8310")
const GOLD := Color("ffbf25")
const FRACTURE := [0.49,0.59,0.53,0.64,0.62,0.68,0.61,0.66,0.55,0.58,0.49,0.51,0.47,0.58,0.53,0.59,0.52,0.61,0.56,0.62,0.54,0.58,0.51,0.56]

class Bob extends Node3D:
 var base := Vector3.ZERO
 var phase := 0.
 var height := .017
 var time := 0.
 func _process(delta:float) -> void:
  time += delta
  position = base + Vector3(0.,height*sin(time*1.85+phase),0.)
  rotation.z = .045*sin(time*1.1+phase)

static func build(parent: Node3D, form: int) -> void:
 var model := Node3D.new()
 model.name = ["SpeckledEgg","CrackedYolk","RaisedShell","ThreeYolkAlbumen"][clampi(form,0,3)]
 parent.add_child(model)
 match form:
  0:
   _shell(model,"WholeSpeckledShell",0.,1.,0,0.)
  1:
   _shell(model,"CrackedBowl",0.,.55,2,0.)
   _shell(model,"RaisedCrackedTop",.55,1.,1,.09)
   _inner_egg(model)
   _drip(model,-.258,.064,.32,.78)
   _drip(model,.190,.089,.61,1.12)
   _drip(model,.331,.047,.24,1.50)
  2:
   _shell(model,"OpenEggBowl",0.,.34,2,0.)
   var cap := Bob.new()
   cap.base = Vector3(0.,.045,0.)
   model.add_child(cap)
   cap.position = cap.base
   _shell(cap,"FloatingEggCap",.72,1.,1,0.)
   var golden := Bob.new()
   golden.base = Vector3(0.,.674,.045)
   golden.height = .026
   model.add_child(golden)
   golden.position = golden.base
   _golden(golden,"SuspendedYolk",Vector3.ZERO,Vector3(.211,.198,.148),0.)
   for i in 8:
    var a := TAU*float(i)/8.
    var dir := Vector3(cos(a),0.,sin(a)*.75)
    var pts: Array[Vector3] = []
    var widths: Array[float] = []
    for j in 21:
     var t := float(j)/20.
     var r := .065 + .218*pow(absf(2.*t-1.),2.0) + .090*exp(-pow((t-.51)*6.,2.))
     r *= 1.+.055*sin(t*11.+a)
     pts.append(dir*r+Vector3(.018*sin(t*PI+a),lerpf(.38,.994,t),.012))
     widths.append(lerpf(.014,.034,pow(absf(2.*t-1.),2.)))
    _tube(model,"ElasticAlbumen",pts,widths,_glass(Color("d5e9df"),.58,.26))
  3:
   _shell(model,"CrystalEggBowl",0.,.278,2,0.)
   _albumen(model)
   _golden(model,"CrownYolk",Vector3(.117,.949,.124),Vector3(.165,.157,.115),1.)
   _golden(model,"LeftYolk",Vector3(-.143,.686,.148),Vector3(.171,.158,.115),1.)
   _golden(model,"LowerYolk",Vector3(.127,.505,.152),Vector3(.169,.155,.115),1.)
   for i in 15:
    var u := float(i)
    var y := .36+fmod(u*.277,.76)
    var xx := (_radius(y/HEIGHT)*.83)*sin(u*3.17)
    var rad := .009+.009*(.5+.5*sin(u*2.13))
    var z := _front(xx,y)*.86
    _ellipsoid(model,"AlbumenBubble",Vector3(xx,y,z),Vector3.ONE*rad,_glass(Color("d8eee7"),.64,.20),8,5)

static func _radius(t:float) -> float:
 var q := clampf(t,0.,1.)
 return WIDTH*pow(maxf(0.,sin(PI*q)),.66)*(1.12-.34*q)
static func _front(x:float,y:float) -> float:
 var r := _radius((y-BASE)/HEIGHT)
 return DEPTH*sqrt(maxf(.0,r*r-x*x))

static func _shell_point(t:float,a:float,shift:float,shrink:float=0.) -> Vector3:
 var r := maxf(.0002,_radius(t)-shrink)
 return Vector3(r*cos(a),BASE+t*HEIGHT+shift,r*sin(a)*DEPTH)

static func _fraction(i:int,row:float,min_t:float,max_t:float,mode:int) -> float:
 var fract:float = FRACTURE[posmod(i,SEG)]
 if mode == 1:
  return lerpf(min_t+(fract-.56)*.78,max_t,row)
 if mode == 2:
  return lerpf(min_t,max_t+(fract-.56)*.78,row)
 return lerpf(min_t,max_t,row)

static func _shell(root:Node3D,label:String,min_t:float,max_t:float,mode:int,shift:float) -> void:
 var st := _start()
 var freckles := _start()
 var rr := RandomNumberGenerator.new()
 rr.seed = 2377+(mode*185)+int(min_t*107.)
 var rows := 11 if mode==0 else 6
 for row in rows:
  for i in SEG:
   var a := TAU*float(i)/SEG
   var b := TAU*float(i+1)/SEG
   var lo := float(row)/rows
   var hi := float(row+1)/rows
   var p := _shell_point(_fraction(i,lo,min_t,max_t,mode),a,shift)
   var q := _shell_point(_fraction(i+1,lo,min_t,max_t,mode),b,shift)
   var t := _shell_point(_fraction(i,hi,min_t,max_t,mode),a,shift)
   var u := _shell_point(_fraction(i+1,hi,min_t,max_t,mode),b,shift)
   var normal := Vector3(cos((a+b)*.5),.6*(lo+hi-.8),sin((a+b)*.5))
   var tone := SHELL.lerp(LIGHT,clampf(((p.y+t.y)*.5-.15)/1.12,.0,1.)*.8)
   tone = tone.lerp(Color("f0c79d"),.32*rr.randf()).darkened(.10*rr.randf())
   if (row+i)%2==0:
    _shell_face(st,freckles,p,t,u,tone,normal,rr)
    _shell_face(st,freckles,p,u,q,tone.lightened(.038),normal,rr)
   else:
    _shell_face(st,freckles,p,t,q,tone,normal,rr)
    _shell_face(st,freckles,t,u,q,tone.lightened(.038),normal,rr)
 if mode!=0:
  for i in SEG:
   var a := TAU*float(i)/SEG
   var b := TAU*float(i+1)/SEG
   var e := 0. if mode==1 else 1.
   var ta := _fraction(i,e,min_t,max_t,mode)
   var tb := _fraction(i+1,e,min_t,max_t,mode)
   var p := _shell_point(ta,a,shift)
   var q := _shell_point(tb,b,shift)
   var r := _shell_point(ta,a,shift,.029)
   var s := _shell_point(tb,b,shift,.029)
   var n := Vector3.DOWN if mode==1 else Vector3.UP
   _tri(st,p,r,s,Color("f4d49f"),n)
   _tri(st,p,s,q,Color("e4b37b"),n)
   var v := lerpf(ta,.99 if mode==1 else .015,.25)
   var w := lerpf(tb,.99 if mode==1 else .015,.25)
   var z := _shell_point(v,a,shift,.026)
   var x := _shell_point(w,b,shift,.026)
   var inside := -Vector3(cos((a+b)*.5),0.,sin((a+b)*.5))
   _tri(st,r,z,x,EDGE,inside)
   _tri(st,r,x,s,EDGE.lightened(.12),inside)
 _mesh(root,label,st,_pigment(.83))
 _mesh(root,label+"SmallSpeckles",freckles,_pigment(.89))

static func _shell_face(st:SurfaceTool, fleck:SurfaceTool,p:Vector3,q:Vector3,r:Vector3,c:Color,n:Vector3,rr:RandomNumberGenerator) -> void:
 _tri(st,p,q,r,c,n)
 var size := (q-p).cross(r-p).length()
 if size < .0008 or rr.randf()>.42:return
 var fn := (r-p).cross(q-p).normalized()
 if n.dot(fn)<0.:fn=-fn
 var u := rr.randf_range(.24,.39)
 var v := rr.randf_range(.24,.39)
 var center := p*u+q*v+r*(1.-u-v)+fn*.0013
 var axis := (q-p).normalized()
 var bit := fn.cross(axis).normalized()
 var rad := minf(.021,sqrt(size)*.21)*rr.randf_range(.50,.94)
 var shade := Color("c37c45").lerp(c,rr.randf_range(.08,.52))
 for i in 6:
  var aa := TAU*float(i)/6.
  var bb := TAU*float(i+1)/6.
  var a := axis*cos(aa)+bit*.74*sin(aa)
  var b := axis*cos(bb)+bit*.74*sin(bb)
  _tri(fleck,center,center+a*rad,center+b*rad,shade,fn)

static func _inner_egg(root:Node3D) -> void:
 var st := _start()
 for i in SEG:
  var a := TAU*float(i)/SEG
  var b := TAU*float(i+1)/SEG
  var a1 := _fraction(i,1.,0.,.55,2)-.01
  var b1 := _fraction(i+1,1.,0.,.55,2)-.01
  var a2 := _fraction(i,0.,.55,1.,1)+.019
  var b2 := _fraction(i+1,0.,.55,1.,1)+.019
  var p := _shell_point(a1,a,0.,.011)
  var q := _shell_point(b1,b,0.,.011)
  var r := _shell_point(a2,a,.09,.012)
  var s := _shell_point(b2,b,.09,.012)
  var n := Vector3(cos((a+b)*.5),.0,sin((a+b)*.5))
  _tri(st,p,r,s,GOLD.lerp(YOLK,.36+.18*sin(i*2.4)),n)
  _tri(st,p,s,q,YOLK.lerp(GOLD,.51),n)
 _mesh(root,"YolkVisibleAlongFracture",st,_pigment(.32))

static func _drip(root:Node3D,x:float,w:float,length:float,phase:float) -> void:
 var start := .790+.089*sin(phase*4.6)
 var points: Array[Vector3] = []
 var radii: Array[float] = []
 for i in 25:
  var t := float(i)/24.
  var yy := start-t*length
  var xx := x+(cos(t*PI)-1.)*.018*sin(phase*3.)
  var zz := _front(xx,yy)+.012+.019*sin(t*2.4)
  var rr := w*(.34 + .66*pow(1.-t,2.)+.53*exp(-pow((t-.90)*10.,2.)))
  if i==24:rr*=.14
  points.append(Vector3(xx,yy,zz))
  radii.append(rr)
 _tube(root,"YolkRunningDownShell",points,radii,_plain(Color("ed9814"),.24))
 _ellipsoid(root,"DropCatchlight",Vector3(points[21].x-w*.12,points[21].y+.020,points[21].z+w*.62),Vector3(w*.11,w*.31,w*.045),_plain(Color("ffdb78"),.34),7,5)

static func _albumen(root:Node3D) -> void:
 var st := _start()
 for row in 11:
  for i in SEG:
   var a := TAU*float(i)/SEG
   var b := TAU*float(i+1)/SEG
   var lo := lerpf(.25,1.,float(row)/11.)
   var hi := lerpf(.25,1.,float(row+1)/11.)
   var p := _shell_point(lo,a,0.)
   var q := _shell_point(lo,b,0.)
   var r := _shell_point(hi,a,0.)
   var s := _shell_point(hi,b,0.)
   var n := Vector3(cos((a+b)*.5),.30,sin((a+b)*.5))
   var tint := Color("c7efe2").lerp(Color("8cc9c5"),.44+.36*sin(i*5.33+row*4.82))
   _tri(st,p,r,s,tint,n)
   _tri(st,p,s,q,tint.lightened(.12),n)
 var mat := _glass(Color(.62,.86,.82,1.),.22,.32)
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 _mesh(root,"WholeFacetedClearAlbumen",st,mat)

static func _golden(root:Node3D,label:String,p:Vector3,size:Vector3,coat:float) -> void:
 _ellipsoid(root,label,p,size,_plain(Color("e9940a"),.27),17,10)
 if coat>.1:
  _ellipsoid(root,"TranslucentYolkMembrane",p,size*Vector3(1.125,1.125,1.109),_glass(Color("ffc26c"),.18,.31),18,10)
 _ellipsoid(root,"YolkWarmCatchlight",p+Vector3(-size.x*.27,size.y*.47,size.z*.84),Vector3(size.x*.25,size.y*.092,size.z*.047),_plain(Color("ffe691"),.33),9,5)

static func _ellipsoid(root:Node3D,label:String,p:Vector3,size:Vector3,mat:Material,seg:int,rings:int) -> void:
 var st := _start()
 for j in rings:
  var low := -PI*.5+PI*float(j)/rings
  var high := -PI*.5+PI*float(j+1)/rings
  for i in seg:
   var a := TAU*(float(i)+.5*float(j%2))/seg
   var b := a+TAU/seg
   var c := a+(TAU/seg)*(.5 if j%2==0 else -.5)
   var d := c+TAU/seg
   var v := _orbit(low,a)
   var w := _orbit(low,b)
   var x := _orbit(high,c)
   var y := _orbit(high,d)
   _tri(st,p+v*size,p+x*size,p+y*size,Color.WHITE,v+x+y)
   _tri(st,p+v*size,p+y*size,p+w*size,Color.WHITE,v+y+w)
 _mesh(root,label,st,mat)

static func _orbit(phi:float,theta:float) -> Vector3:
 return Vector3(cos(theta)*cos(phi),sin(phi),sin(theta)*cos(phi))

static func _tube(root:Node3D,label:String,pts:Array[Vector3],radii:Array[float],mat:Material) -> void:
 var st := _start()
 for j in range(pts.size()-1):
  for i in 10:
   var a := TAU*float(i)/10.
   var b := TAU*float(i+1)/10.
   var u := Vector3(cos(a),0.,sin(a))
   var v := Vector3(cos(b),0.,sin(b))
   var pp := pts[j]
   var qq := pts[j+1]
   var r := radii[j]
   var s := radii[j+1]
   _tri(st,pp+r*u,qq+s*u,qq+s*v,Color.WHITE,u+v)
   _tri(st,pp+r*u,qq+s*v,pp+r*v,Color.WHITE,u+v)
 _mesh(root,label,st,mat)

static func _start() -> SurfaceTool:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 return st

static func _tri(st:SurfaceTool,p:Vector3,q:Vector3,r:Vector3,col:Color,direction:Vector3) -> void:
 var fn := (r-p).cross(q-p)
 if fn.length_squared()<1e-13:return
 fn = fn.normalized()
 var verts := [p,q,r]
 if fn.dot(direction)<0.:
  fn = -fn
  verts = [p,r,q]
 for v:Vector3 in verts:
  st.set_color(col)
  st.set_normal(fn)
  st.add_vertex(v)

static func _mesh(root:Node3D,label:String,st:SurfaceTool,mat:Material) -> MeshInstance3D:
 var m := MeshInstance3D.new()
 m.name = label
 m.mesh = st.commit()
 m.material_override = mat
 root.add_child(m)
 return m

static func _pigment(rough:float) -> StandardMaterial3D:
 var m := _plain(Color("ccb3a2"),rough)
 m.vertex_color_use_as_albedo = true
 m.vertex_color_is_srgb = true
 m.cull_mode = BaseMaterial3D.CULL_DISABLED
 return m

static func _plain(col:Color,rough:float) -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 m.albedo_color = col
 m.roughness = rough
 m.metallic_specular = .28
 return m

static func _glass(col:Color,alpha:float,rough:float) -> StandardMaterial3D:
 var m := _plain(Color(col.r,col.g,col.b,alpha),rough)
 m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 m.cull_mode = BaseMaterial3D.CULL_BACK
 m.metallic_specular = .27
 return m
