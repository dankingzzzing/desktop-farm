extends RefCounted
## A locally upright toy-fantasy anglerfish, waking eyes and a mouth-grown octopus.
const INK := Color("191a34")
const SHELL := Color("332e65")
const SKY := Color("4b558b")
const VIOLET := Color("66478e")
const FUCHSIA := Color("934e8e")
const TEAL := Color("57cebd")
const TOOTH := Color("ede4ba")
const RIPPLE := """
shader_type spatial;
uniform float t_now=0.0;
uniform float seed=0.0;
uniform vec4 ink : source_color = vec4(0.24,0.095,0.36,1.);
uniform vec4 mauve : source_color = vec4(0.73,0.37,0.68,1.);
void vertex(){
 float t=UV.y;
 VERTEX+=t*t*vec3(.065*sin(t_now*2.7-t*11.0+seed),.023*sin(t_now*2.1-t*9.0+seed),.041*cos(t_now*2.45-t*8.0+seed));
}
void fragment(){
 float u=6.28318*UV.x;
 float t=UV.y;
 float fold=sin(t*55.0+u*3.0)*cos(u*7.0-t*13.0); float fade=0.32+0.19*cos(u-1.0)+0.22*t+0.105*fold;
 ALBEDO=mix(ink.rgb,mauve.rgb,fade);
 SPECULAR=.26;
 ROUGHNESS=.51;
}
"""

class Motions extends Node:
 var time_s := 0.
 var eyes: Array[Node3D]=[]
 var eye_seeds: Array[float]=[]
 var arms: Array[Node3D]=[]
 var arm_mats: Array[ShaderMaterial]=[]
 var cups: Array[Dictionary]=[]
 var lamp: StandardMaterial3D
 var lamp_pivot: Node3D
 func _process(delta: float) -> void:
  time_s+=delta
  for i in eyes.size():
   var tick:=fposmod(time_s+eye_seeds[i],2.10+.156*float(i%5))
   var center:=absf(tick-1.05)
   var blink:=smoothstep(.033,.130,center)
   eyes[i].scale.y=.025+.975*blink
  if lamp:
   lamp.emission_energy_multiplier=.44+.23*sin(time_s*3.1)
   lamp_pivot.scale=Vector3.ONE*(1.+.075*sin(time_s*3.1))
  for i in arms.size():
   arms[i].rotation.z=.054*sin(time_s*2.23+float(i)*1.29)
   arms[i].rotation.y=.043*cos(time_s*2.17+float(i)*1.04)
   arm_mats[i].set_shader_parameter("t_now",time_s)
  for item: Dictionary in cups:
   var t:=float(item.t)
   var seed:=float(item.phase)
   var shift:=t*t*Vector3(.065*sin(time_s*2.7-t*11.+seed),.023*sin(time_s*2.1-t*9.+seed),.041*cos(time_s*2.45-t*8.+seed))
   item.node.position=Vector3(item.home)+shift

static func _material(glow: Color=Color.BLACK,energy: float=0.) -> StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 m.roughness=.50
 if energy>0.:
  m.emission_enabled=true
  m.emission=glow
  m.emission_energy_multiplier=energy
 return m

static func _single_color(tint:Color,roughness:float=.48) -> StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=tint
 m.roughness=roughness
 return m

static func _tri(st: SurfaceTool,a:Vector3,b:Vector3,c:Vector3,u:Vector2,v:Vector2,w:Vector2,wanted:Vector3,tint:Color) -> void:
 var n:Vector3=(c-a).cross(b-a).normalized()
 if n.dot(wanted)<0.:
  n=-n
  st.set_normal(n)
  st.set_color(tint)
  st.set_uv(u);st.add_vertex(a)
  st.set_uv(w);st.add_vertex(c)
  st.set_uv(v);st.add_vertex(b)
 else:
  st.set_normal(n)
  st.set_color(tint)
  st.set_uv(u);st.add_vertex(a)
  st.set_uv(v);st.add_vertex(b)
  st.set_uv(w);st.add_vertex(c)

static func _mesh(root:Node3D,mark:String,st:SurfaceTool,mat:Material) -> MeshInstance3D:
 var n:=MeshInstance3D.new()
 n.name=mark
 st.index()
 n.mesh=st.commit()
 n.material_override=mat
 root.add_child(n)
 return n

static func _part(root:Node3D,mark:String,obj:Mesh,pos:Vector3,axes:Vector3,mat:Material) -> MeshInstance3D:
 var n:=MeshInstance3D.new()
 n.name=mark
 n.mesh=obj
 n.material_override=mat
 n.position=pos
 n.scale=axes
 root.add_child(n)
 return n

static func _orb(root:Node3D,mark:String,pos:Vector3,axes:Vector3,mat:Material) -> MeshInstance3D:
 var m:=SphereMesh.new()
 m.radial_segments=12
 m.rings=7
 m.radius=1.
 m.height=2.
 return _part(root,mark,m,pos,axes,mat)

static func _skin(root:Node3D,label:String,points:PackedVector2Array,center:Vector2,depth:float,z:float,colors:Array[Color]) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var clipped:=PackedVector2Array()
 for i in points.size():
  clipped.append(center.lerp(points[i],.79))
 var indices:=Geometry2D.triangulate_polygon(clipped)
 for sign_z:float in [1.,-1.]:
  for i in range(0,indices.size(),3):
   var p:=clipped[indices[i]]
   var q:=clipped[indices[i+1]]
   var r:=clipped[indices[i+2]]
   var t:=clampf((p.y+q.y+r.y)/3.,0.,1.)
   var tint:=colors[0].lerp(colors[1],.45+.29*t+.12*sin(float(i)*.69))
   tint=tint.lerp(colors[2],.10+.16*t)
   _tri(st,Vector3(p.x,p.y,z+sign_z*depth),Vector3(q.x,q.y,z+sign_z*depth),Vector3(r.x,r.y,z+sign_z*depth),p,q,r,Vector3.BACK*sign_z,tint)
  for i in points.size():
   var j:=posmod(i+1,points.size())
   var a:=points[i]
   var b:=points[j]
   var c:=clipped[i]
   var d:=clipped[j]
   var out:=Vector3((a+b).x*.5-center.x,(a+b).y*.5-center.y,sign_z*.76)
   var pigment:=colors[0].lerp(colors[1],.32+.20*sin(i*.85)).lerp(colors[2],.46*maxf(0.,sin(i*1.5)))
   _tri(st,Vector3(a.x,a.y,z),Vector3(c.x,c.y,z+sign_z*depth),Vector3(d.x,d.y,z+sign_z*depth),a,c,d,out,pigment)
   _tri(st,Vector3(a.x,a.y,z),Vector3(d.x,d.y,z+sign_z*depth),Vector3(b.x,b.y,z),a,d,b,out,pigment.lightened(.058))
 _mesh(root,label,st,_material())

static func _tube(root:Node3D,label:String,p:Array[Vector3],r:Array[float],mat:Material,tint:Color,sides:int=7) -> MeshInstance3D:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var n:=p.size()-1
 var rings:Array[PackedVector3Array]=[]
 for i in range(n+1):
  var tan:Vector3=(p[mini(n,i+1)]-p[maxi(i-1,0)]).normalized()
  var axis:=tan.cross(Vector3.BACK).normalized()
  if axis.length_squared()<.18:axis=tan.cross(Vector3.UP).normalized()
  var dep:=axis.cross(tan).normalized()
  var rr:=PackedVector3Array()
  for j in sides+1:
   var a:=float(j)/sides*TAU
   rr.append(p[i]+r[i]*(axis*cos(a)+dep*sin(a)))
  rings.append(rr)
 for i in n:
  for j in sides:
   var a:=rings[i][j]
   var b:=rings[i+1][j]
   var c:=rings[i][j+1]
   var d:=rings[i+1][j+1]
   var out:Vector3=(a+c)*.5-p[i]
   var uv0:=Vector2(float(j)/sides,float(i)/n)
   var uv1:=Vector2(float(j)/sides,float(i+1)/n)
   var uv2:=Vector2(float(j+1)/sides,float(i)/n)
   var uv3:=Vector2(float(j+1)/sides,float(i+1)/n)
   var pigment:=tint.lightened(.12*maxf(0.,sin(j*.78+i*.27)))
   _tri(st,a,b,c,uv0,uv1,uv2,out,pigment)
   _tri(st,c,b,d,uv2,uv1,uv3,out,pigment.darkened(.09))
 return _mesh(root,label,st,mat)

static func _fin(root:Node3D,label:String,points:Array[Vector2],center:Vector2,z:float,deep:bool=false) -> void:
 var p:=PackedVector2Array(points)
 var tint:=FUCHSIA if deep else VIOLET
 _skin(root,label,p,center,.032,z,[INK.lerp(tint,.54),tint,tint.lightened(.24)])
 for i in range(1,points.size()-1,2):
  var end:=points[i].lerp(center,.12)
  var a:=Vector3(center.x,center.y,z+.033)
  var b:=Vector3(end.x,end.y,z+.009)
  _tube(root,label+"Ray%d"%i,[a,a.lerp(b,.53)+Vector3(0,0,.009),b],[.013,.010,.0012],_material(),tint.lightened(.16),5)

static func _bezier(p0:Vector3,p1:Vector3,p2:Vector3,p3:Vector3,t:float) -> Vector3:
 var p:=p0.lerp(p1,t)
 var q:=p1.lerp(p2,t)
 var r:=p2.lerp(p3,t)
 return p.lerp(q,t).lerp(q.lerp(r,t),t)


# Wrapped cheek surfaces are bevelled through two rings. Cap nodes get actual relief,
# changing the highlight in three-quarters and giving the black gullet interior real depth.
static func _loft(root:Node3D,label:String,outline:Array[Vector2],pivot:Vector2,thick:float,center_z:float,colors:Array[Color]) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var outlines:=PackedVector2Array(outline)
 var ring:=PackedVector2Array()
 for p:Vector2 in outline:ring.append(pivot.lerp(p,.773))
 var indices:=Geometry2D.triangulate_polygon(ring)
 for sign_z:float in [1.,-1.]:
  for i in outlines.size():
   var j:=posmod(i+1,outlines.size())
   var p:=outlines[i]
   var q:=outlines[j]
   var a:=ring[i]
   var b:=ring[j]
   var r:=p.lerp(a,.57)
   var s:=q.lerp(b,.57)
   var x:=Vector3(p.x,p.y,center_z)
   var y:=Vector3(q.x,q.y,center_z)
   var c:=Vector3(r.x,r.y,center_z+sign_z*thick*.77)
   var d:=Vector3(s.x,s.y,center_z+sign_z*thick*.77)
   var e:=Vector3(a.x,a.y,center_z+sign_z*thick)
   var f:=Vector3(b.x,b.y,center_z+sign_z*thick)
   var out:=Vector3((p+q).x*.50-pivot.x,(p+q).y*.50-pivot.y,sign_z*.68)
   var shade:=.32+.17*sin(float(i)*1.9)
   var ink:=colors[0].lerp(colors[1],shade)
   var lit:=ink.lerp(colors[2],.39+.22*sin(float(i)*2.21))
   _tri(st,x,c,y,p,r,q,out,ink)
   _tri(st,y,c,d,q,r,s,out,ink.lightened(.074))
   _tri(st,c,e,d,r,a,s,out,lit)
   _tri(st,d,e,f,s,a,b,out,lit.lightened(.071))
  for i in range(0,indices.size(),3):
   var ap:=ring[indices[i]]
   var bp:=ring[indices[i+1]]
   var cp:=ring[indices[i+2]]
   var centroid:Vector2=ap*.40+bp*.26+cp*.34
   var a:=Vector3(ap.x,ap.y,center_z+sign_z*thick)
   var b:=Vector3(bp.x,bp.y,center_z+sign_z*thick)
   var c:=Vector3(cp.x,cp.y,center_z+sign_z*thick)
   var o:=Vector3(centroid.x,centroid.y,center_z+sign_z*thick*(1.03+.095*sin(4.72*float(i))))
   var tint:=colors[1].lerp(colors[2],.21+.10*sin(i*.83))
   var out:=Vector3.BACK*sign_z
   if label=="StreamAnglerBody":
    _faceted_cap(st,a,b,c,tint,i,out)
   else:
    _tri(st,a,b,o,ap,bp,centroid,out,tint)
    _tri(st,b,c,o,bp,cp,centroid,out,tint.lightened(.042))
    _tri(st,c,a,o,cp,ap,centroid,out,tint.darkened(.064))
 _mesh(root,label,st,_material())


static func _faceted_cap(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color,t:int,front:Vector3) -> void:
 # More depth near the cheek ridge, without a single radial highlight fan.
 var ab:=a.lerp(b,.52)
 var bc:=b.lerp(c,.54)
 var ca:=c.lerp(a,.52)
 var o:=a*.38+b*.33+c*.29
 o.z+=front.z*(.007*sin(t*2.33)+.010)
 var facets:Array[Vector3]=[a,ab,ca,ab,b,bc,ca,bc,c,ab,bc,o,bc,ca,o,ca,ab,o]
 for i in 6:
  var p:=facets[i*3]
  var q:=facets[i*3+1]
  var r:=facets[i*3+2]
  var surface:=.45+.26*sin((p.y+q.y+r.y)*2.76)+.19*cos((p.x+q.x+r.x)*3.18)
  var pigment:=col.lerp(Color("152343"),.29*(1.-surface)).lightened(.10*surface+.065*sin(t*2.71+i*1.54))
  _tri(st,p,q,r,Vector2(p.x,p.y),Vector2(q.x,q.y),Vector2(r.x,r.y),front,pigment)

static func _flowed_fin(root:Node3D,label:String,base:Vector3,ends:Array[Vector3],tone:Color) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rows:Array[PackedVector3Array]=[]
 for i in ends.size()*2-1:
  var start:=base+Vector3(.037*sin(float(i)*.47),.023*cos(float(i)*.46),.007*sin(float(i)))
  var j:=int(i/2.)
  var tip:=ends[j] if i%2==0 else ends[j].lerp(ends[j+1],.52).lerp(start,.35)
  var arc:=PackedVector3Array()
  var b:=start.lerp(tip,.45)+Vector3(-.047,.046,.034)
  var c:=start.lerp(tip,.78)+Vector3(-.040,.031,.014)
  for k in 10:arc.append(_bezier(start,b,c,tip,float(k)/9.))
  rows.append(arc)
  if i%2==0:
   var route:Array[Vector3]=[]
   var sizes:Array[float]=[]
   for k in arc.size():
    var t:=float(k)/9.
    route.append(arc[k])
    sizes.append(.0009+.018*pow(1.-t,.74))
   _tube(root,label+"BonyRib%d"%i,route,sizes,_material(),tone.lightened(.20),6)
 for i in rows.size()-1:
  for k in 9:
   for zsign:float in [1.,-1.]:
    var ds:=Vector3(0.,0.,zsign*.010)
    var a:=rows[i][k]+ds
    var b:=rows[i+1][k]+ds
    var c:=rows[i][k+1]+ds
    var d:=rows[i+1][k+1]+ds
    var edge:=.27+float(k)/9.*.35+.13*sin(i*1.9)
    var wash:=tone.darkened(.24).lerp(tone.lightened(.23),edge)
    _tri(st,a,c,b,Vector2.ZERO,Vector2.UP,Vector2.RIGHT,Vector3.BACK*zsign,wash)
    _tri(st,b,c,d,Vector2.RIGHT,Vector2.UP,Vector2.ONE,Vector3.BACK*zsign,wash.lightened(.10))
 _mesh(root,label,st,_material())

static func _angler_sails(root:Node3D)->void:
 var sail:Array[Vector3]=[
  Vector3(-.229,1.320,-.004),Vector3(-.356,1.313,-.016),Vector3(-.511,1.220,-.039),
  Vector3(-.576,1.079,-.048),Vector3(-.588,.949,-.015),Vector3(-.562,.850,.022)]
 _flowed_fin(root,"SweptDorsal",Vector3(-.311,.918,.008),sail,Color("4e4e89"))
 var ventral:Array[Vector3]=[Vector3(-.528,.567,.035),Vector3(-.519,.395,.063),
  Vector3(-.433,.294,.088),Vector3(-.326,.260,.098),Vector3(-.256,.309,.083)]
 _flowed_fin(root,"CurvedVentralFins",Vector3(-.285,.590,.119),ventral,Color("52488d"))
 var cheeks:Array[Vector3]=[Vector3(-.333,.856,.177),Vector3(-.426,.754,.139),Vector3(-.399,.646,.157),Vector3(-.298,.636,.178)]
 _flowed_fin(root,"ScallopedCheekFins",Vector3(-.230,.819,.171),cheeks,Color("58559c"))
 var veins:Array[PackedVector3Array]=[
  PackedVector3Array([Vector3(-.275,.842,.162),Vector3(-.289,.817,.176),Vector3(-.314,.787,.172)]),
  PackedVector3Array([Vector3(-.165,.680,.172),Vector3(-.202,.633,.171),Vector3(-.231,.592,.161)]),
  PackedVector3Array([Vector3(-.172,.470,.165),Vector3(-.144,.429,.156),Vector3(-.151,.389,.147)])]
 var mat:=_material(Color("279eaf"),.17)
 for i in veins.size():
  var q:=veins[i]
  _tube(root,"BlueLateralMark%d"%i,[q[0],q[1],q[2]],[.0035,.0054,.001],mat,Color("4caac6"),5)

static func _contour(level:int)->Array[Vector2]:
 if level==12:
  return [Vector2(-.031,.016),Vector2(-.168,.151),Vector2(-.263,.281),Vector2(-.390,.420),
   Vector2(-.368,.577),Vector2(-.284,.741),Vector2(-.307,.929),Vector2(-.257,1.072),
   Vector2(-.163,1.197),Vector2(.026,1.226),Vector2(.195,1.190),Vector2(.279,1.238),Vector2(.327,1.259),
   Vector2(.186,1.008),Vector2(.064,.962),Vector2(.057,.890),Vector2(.173,.874),Vector2(.269,.914),
   Vector2(.239,.798),Vector2(.116,.721),Vector2(-.055,.662),Vector2(-.089,.487),Vector2(-.004,.307),Vector2(.073,.134),Vector2(.042,.012)]
 if level==15:
  return [Vector2(-.047,.010),Vector2(-.171,.154),Vector2(-.298,.307),Vector2(-.393,.470),Vector2(-.449,.658),
   Vector2(-.415,.859),Vector2(-.331,1.012),Vector2(-.191,1.110),Vector2(.038,1.152),Vector2(.246,1.084),
   Vector2(.450,.963),Vector2(.527,.858),Vector2(.464,.802),Vector2(.298,.817),Vector2(.092,.760),
   Vector2(.039,.649),Vector2(.134,.544),Vector2(.364,.472),Vector2(.519,.509),Vector2(.434,.355),
   Vector2(.258,.302),Vector2(.104,.257),Vector2(.077,.103),Vector2(.053,.005)]
 return [Vector2(-.043,.011),Vector2(-.105,.138),Vector2(-.243,.289),Vector2(-.357,.468),
  Vector2(-.434,.682),Vector2(-.444,.842),Vector2(-.384,.989),Vector2(-.237,1.122),
  Vector2(-.029,1.193),Vector2(.169,1.205),Vector2(.302,1.189),Vector2(.405,1.132),
  Vector2(.436,1.064),Vector2(.358,1.038),Vector2(.253,1.013),Vector2(.140,.921),Vector2(.048,.755),
  Vector2(.087,.633),Vector2(.216,.579),Vector2(.411,.631),Vector2(.466,.613),Vector2(.423,.502),
  Vector2(.298,.415),Vector2(.129,.358),Vector2(.038,.243),Vector2(.047,.012)]

static func _lips(level:int,upper:bool)->Array[Vector2]:
 if level==12:
  if upper:return [Vector2(.065,.971),Vector2(.137,1.054),Vector2(.205,1.136),Vector2(.258,1.206),Vector2(.297,1.243)]
  return [Vector2(.069,.897),Vector2(.106,.887),Vector2(.156,.883),Vector2(.211,.892),Vector2(.248,.908)]
 if level==15:
  if upper:return [Vector2(.086,.730),Vector2(.177,.769),Vector2(.263,.797),Vector2(.359,.801),Vector2(.446,.800),Vector2(.490,.827)]
  return [Vector2(.074,.611),Vector2(.144,.558),Vector2(.221,.529),Vector2(.320,.500),Vector2(.403,.494),Vector2(.468,.509)]
 if upper:return [Vector2(.061,.758),Vector2(.116,.890),Vector2(.226,.979),Vector2(.285,1.017),Vector2(.372,1.027),Vector2(.417,1.055)]
 return [Vector2(.068,.663),Vector2(.129,.615),Vector2(.213,.586),Vector2(.276,.593),Vector2(.343,.611),Vector2(.429,.628)]

static func _mouth(root:Node3D,level:int)->void:
 var ceiling:=_lips(level,true)
 var floor_:=_lips(level,false)
 var outline:Array[Vector2]=[]
 outline.append_array(ceiling)
 for i in range(floor_.size()-1,-1,-1):outline.append(floor_[i])
 var pivot:=Vector2(.170,.787)
 if level==12:pivot=Vector2(.134,.937)
 if level==15:pivot=Vector2(.188,.665)
 _loft(root,"DeepConcaveGullet",outline,pivot,.073,-.036,[Color("0b0920"),Color("110d24"),Color("211329")])
 for side:float in [1.,-1.]:
  for row in 2:
   var line:=ceiling if row==0 else floor_
   var sign_row:float=-1. if row==0 else 1.
   var ridge:Array[Vector3]=[]
   var widths:Array[float]=[]
   for i in line.size():
    var z:float=side*(.132-.066*pow(float(i)/(line.size()-1),1.48))
    ridge.append(Vector3(line[i].x,line[i].y,z))
    widths.append(.017+.008*sin(float(i)*.75))
   _tube(root,"PurpleJawEdge_%d_%d"%[row,int(side>0.)],ridge,widths,_material(),Color("432a65"),7)
   for i in range(1,line.size()):
    var stem:=ridge[i-1].lerp(ridge[i],.72)+Vector3(.003,sign_row*.010,side*.007)
    var len_:float=.080+.084*sin(float(i)/8.*PI)
    if level==12:len_*=.50
    if row==1:len_*=.82
    if level==15 and row==0:len_*=1.25
    var top:=stem+Vector3(-.029,sign_row*len_,side*.020)
    var p: Array[Vector3]=[]
    var bands: Array[float]=[]
    for k in 8:
     var t:=float(k)/7.
     p.append(_bezier(stem,stem+Vector3(.013,sign_row*len_*.36,0),stem+Vector3(.005,sign_row*len_*.83,side*.02),top,t))
     bands.append(.0006+(.012+.0022*sin(i*2.8))*pow(1.-t,.65))
    _tube(root,"CrescentFang_%d_%d_%d"%[row,int(side>0.),i],p,bands,_material(),TOOTH.lerp(Color("b6bfd6"),.19),6)

static func _long_fins(root:Node3D,level:int)->void:
 var base:Array[Vector2]=[Vector2(.014,.099),Vector2(-.114,.177),Vector2(-.321,.240),Vector2(-.286,.120),Vector2(-.172,.054),Vector2(-.057,.092),Vector2(.011,.021),Vector2(.098,.009),Vector2(.140,.148),Vector2(.255,.238),Vector2(.119,.179)]
 _fin(root,"DoubleSplitVioletTail",base,Vector2(-.032,.126),-.039,level==15)
 if level==9:
  _angler_sails(root)
  return
 if level==12:
  _fin(root,"FlowingSideFin",[Vector2(-.269,.877),Vector2(-.385,.883),Vector2(-.444,.748),Vector2(-.514,.768),Vector2(-.555,.858),
   Vector2(-.490,.804),Vector2(-.456,.899),Vector2(-.465,1.028),Vector2(-.364,1.104),Vector2(-.257,1.101),Vector2(-.216,1.029)],Vector2(-.350,.964),-.051,false)
 else:
  _fin(root,"BackSailMembrane",[Vector2(-.370,.658),Vector2(-.522,.525),Vector2(-.498,.718),Vector2(-.583,.735),
   Vector2(-.489,.841),Vector2(-.559,.910),Vector2(-.458,.957),Vector2(-.466,1.052),Vector2(-.335,1.103),Vector2(-.263,1.039)],Vector2(-.420,.873),-.028,false)
  _fin(root,"VentralSailMembrane",[Vector2(-.261,.307),Vector2(-.440,.215),Vector2(-.396,.326),Vector2(-.492,.346),
   Vector2(-.408,.425),Vector2(-.440,.503),Vector2(-.309,.533),Vector2(-.246,.474)],Vector2(-.340,.365),-.039,true)
 _fin(root,"LayeredPectoral",[Vector2(-.134,.551),Vector2(-.225,.515),Vector2(-.271,.545),Vector2(-.345,.475),Vector2(-.345,.410),
   Vector2(-.295,.432),Vector2(-.328,.342),Vector2(-.243,.382),Vector2(-.222,.339),Vector2(-.179,.407),Vector2(-.139,.482)],Vector2(-.231,.450),.082 if level==12 else .144,level==15)
 var tooth_paint:=_material()
 for i in 5:
  var t:=float(i)/4.
  var a:=Vector3(-.329-.133*sin(t*2.66),1.037-.25*t,.020)
  var b:=a+Vector3(-.052-.071*t,.121-.140*t,.021)
  if level==12:
   a=Vector3(-.313+.058*t,1.08-.598*t,-.012)
   b=a+Vector3(-.094-.047*t,.102-t*.065,.005)
  _tube(root,"FanSpine%d"%i,[a,a.lerp(b,.57)+Vector3(-.023,.016,.013),b],[.019-t*.005,.012,.0005],tooth_paint,VIOLET.lightened(.16),5)

static func _phosphor(root:Node3D,level:int)->void:
 var tint:=_single_color(Color("659aaf"),.57)
 tint.emission_enabled=true
 tint.emission=Color("3f819c")
 tint.emission_energy_multiplier=.16
 var pts:Array[Vector3]=[
  Vector3(-.33,.794,.145),Vector3(-.342,.759,.139),Vector3(-.299,.724,.144),
  Vector3(-.329,.664,.145),Vector3(-.29,.617,.152),Vector3(-.245,.576,.144),
  Vector3(-.266,.704,.151),Vector3(-.221,.660,.153),Vector3(-.348,.866,.141),Vector3(-.287,.884,.145)]
 if level==12:
  pts=[Vector3(-.276,.642,.129),Vector3(-.280,.566,.127),Vector3(-.238,.714,.137),Vector3(-.176,.839,.135),Vector3(-.083,.925,.132),Vector3(.079,1.070,.137)]
 for i in pts.size():
  var w:=.0125-.0035*sin(i*1.8)
  _orb(root,"PhosphorPore%d"%i,pts[i],Vector3(w,w*.68,.008),tint)

static func _stalk(root:Node3D,anim:Motions)->void:
 var p:Array[Vector3]=[]
 var sizes:Array[float]=[]
 for j in 25:
  var t:=float(j)/24.
  p.append(_bezier(Vector3(.035,1.132,.053),Vector3(.182,1.511,.061),Vector3(.458,1.358,.076),Vector3(.451,1.163,.111),t))
  sizes.append(.029*lerpf(1.,.45,t))
 _tube(root,"BentFinnedLureStem",p,sizes,_material(),Color("505283"),9)
 var pivot:=Node3D.new()
 pivot.name="StreamLureGlow"
 pivot.position=p[-1]
 root.add_child(pivot)
 var material:=_material(Color("4fcfde"),.41)
 anim.lamp=material
 anim.lamp_pivot=pivot
 var lp:Array[Vector3]=[Vector3(0,.005,0),Vector3(.006,-.015,.003),Vector3(.008,-.056,.006),Vector3(-.007,-.098,.012)]
 _tube(pivot,"FacetedAquamarineLure",lp,[.006,.037,.051,.001],material,Color("559faf"),6)
 for i in 4:
  var n:=p[3+i*3]+Vector3(0,.001,.019)
  _orb(root,"StalkGlowNodes%d"%i,n,Vector3(.012,.015,.011),_single_color(Color("508eaa"),.39))

static func _independent_eye(root:Node3D,where:Vector3,r:float,anim:Motions,index:int,back:bool,level:int)->void:
 var side:float=-1. if back else 1.
 var tall:float=1.21 if level==12 else .78
 var ink:=_single_color(Color("2d284b"))
 var shell:=_orb(root,"EyeSocket",where,Vector3(r*1.11,r*tall,r*.28),ink)
 shell.rotation.z=(.17 if index%2==0 else -.12)*side
 var pivot:=Node3D.new()
 pivot.name="StreamEyeBlink_%02d"%index if not back else "StreamEyeBlinkBack_%02d"%index
 pivot.position=where+Vector3(0.,0.,side*r*.247)
 pivot.rotation.z=shell.rotation.z
 root.add_child(pivot)
 anim.eyes.append(pivot)
 anim.eye_seeds.append(.26+.419*index+(.17 if back else 0.))
 var iris:=_single_color(Color("6fa53f") if level==12 else Color("509aaf"),.48)
 iris.emission_enabled=true
 iris.emission=Color("5c8739") if level==12 else Color("4097ae")
 iris.emission_energy_multiplier=.21
 _orb(pivot,"SlitEyeLens",Vector3.ZERO,Vector3(r*.91,r*tall*.78,r*.25),iris)
 _orb(pivot,"PaperThinVerticalPupil",Vector3(r*.08,0,side*r*.247),Vector3(r*.155,r*tall*.68,r*.070),_single_color(Color("122c38")))
 _orb(pivot,"EyeLightpoint",Vector3(-r*.19,r*.26,side*r*.222),Vector3(r*.142,r*.099,r*.057),_single_color(Color("e4edc4"),.33))
 _orb(root,"UpperEyeRidge",where+Vector3(0,r*tall*.70,side*r*.05),Vector3(r*.98,r*.217,r*.32),_single_color(Color("3c3b72")))

static func _head_eyes(root:Node3D,anim:Motions,level:int)->void:
 var spots:Array[Vector3]=[Vector3(.084,1.053,.071)]
 if level==12:
  # Head eye then three large, clearly aligned eyes down the flowing flank.
  spots=[Vector3(.130,1.130,.065),Vector3(-.035,.985,.068),Vector3(-.123,.817,.072),Vector3(-.197,.648,.065)]
 if level==15:
  spots=[Vector3(.098,.943,.087)]
 for j in 2:
  var direction:float=1. if j==0 else -1.
  var surface:float=.126 if level==12 else .160
  for i in spots.size():
   var p:=spots[i]
   _independent_eye(root,Vector3(p.x,p.y,direction*surface),p.z,anim,i,j==1,level)

static func _tendrils12(root:Node3D)->void:
 var controls:Array[PackedVector3Array]=[
  PackedVector3Array([Vector3(-.278,.767,.057),Vector3(-.542,.713,.103),Vector3(-.591,.604,.102),Vector3(-.476,.607,.093)]),
  PackedVector3Array([Vector3(-.230,.544,.091),Vector3(-.546,.445,.129),Vector3(-.455,.294,.158),Vector3(-.363,.333,.198)]),
  PackedVector3Array([Vector3(-.098,.477,.075),Vector3(.199,.469,.130),Vector3(.182,.646,.155),Vector3(.096,.596,.135)]),
  PackedVector3Array([Vector3(.018,.193,.044),Vector3(.297,.215,.125),Vector3(.362,.354,.146),Vector3(.237,.378,.143)])]
 var material:=_material()
 for i in controls.size():
  var p:Array[Vector3]=[]
  var r:Array[float]=[]
  var c:=controls[i]
  for j in 22:
   var t:=float(j)/21.
   p.append(_bezier(c[0],c[1],c[2],c[3],t))
   r.append(.0007+.038*pow(1.-t,.69))
  _tube(root,"VioletCurlingFin%d"%i,p,r,material,Color("41295e").lightened(.061*i),7)

static func _arm(root:Node3D,anim:Motions,index:int,ctrl:PackedVector3Array,radius:float,shader:Shader,cup_shell:Mesh,cup_shadow:Mesh) -> void:
 var p:Array[Vector3]=[]
 var radii:Array[float]=[]
 var a:=ctrl[0]
 var phase:=1.47*float(index)+.10
 var pivot:=Node3D.new()
 pivot.position=a
 pivot.name="StreamTentacle_%02d"%index
 root.add_child(pivot)
 anim.arms.append(pivot)
 var mat:=ShaderMaterial.new()
 mat.shader=shader
 mat.set_shader_parameter("seed",phase)
 if index%2==0:mat.set_shader_parameter("ink",Color("44245f"))
 anim.arm_mats.append(mat)
 for j in 32:
  var t:=float(j)/31.
  var pos:=_bezier(a,ctrl[1],ctrl[2],ctrl[3],t)
  if ctrl.size()>=7:
   if t<.69:pos=_bezier(a,ctrl[1],ctrl[2],ctrl[3],t/.69)
   else:pos=_bezier(ctrl[3],ctrl[4],ctrl[5],ctrl[6],(t-.69)/.31)
  p.append(pos-a)
  radii.append(.001+radius*pow(maxf(0.,1.-t),.66)*(.70+.55*sin(PI*t)))
 _tube(pivot,"MuscularTentacle",p,radii,mat,VIOLET,8)
 for i in 6:
  var j:=6+i*3
  var t:=float(j)/31.
  var home:=p[j]+Vector3(0.,0.,radii[j]*1.03)
  var c:=Node3D.new()
  c.name="StreamSucker_%02d"%i
  c.position=home
  c.rotation.x=1.40+.10*sin(float(i))
  c.rotation.z=.19*sin(float(i)*1.2+phase)
  c.scale=Vector3.ONE*(radii[j]*16.)
  pivot.add_child(c)
  var tone:=Color("bd78ae").lerp(Color("e2b8cf"),float(i%3)*.19)
  _part(c,"SuctionCupRim",cup_shell,Vector3.ZERO,Vector3.ONE,_single_color(tone,.65))
  _part(c,"ConcaveCupWell",cup_shadow,Vector3(0,-.002,0),Vector3(.015,.005,.015),_single_color(Color("6a426e"),.75))
  anim.cups.append({"node":c,"phase":phase,"t":t,"home":home})

static func _octopus_rebuilt(root:Node3D,anim:Motions)->void:
 var shader:=Shader.new()
 shader.code=RIPPLE
 var cup:=TorusMesh.new()
 cup.inner_radius=.011
 cup.outer_radius=.024
 cup.rings=12
 cup.ring_segments=7
 var inside:=SphereMesh.new()
 inside.radius=1.
 inside.height=2.
 inside.radial_segments=9
 inside.rings=4
 var params:Array[PackedVector3Array]=[
  PackedVector3Array([Vector3(.286,.725,.017),Vector3(.529,.920,.184),Vector3(.248,1.286,.201),Vector3(.277,1.377,.228),Vector3(.322,1.457,.230),Vector3(.132,1.432,.241),Vector3(.163,1.322,.248)]),
  PackedVector3Array([Vector3(.332,.706,.018),Vector3(.591,.865,.168),Vector3(.582,1.156,.151),Vector3(.553,1.288,.151),Vector3(.524,1.429,.151),Vector3(.369,1.336,.184),Vector3(.478,1.268,.229)]),
  PackedVector3Array([Vector3(.312,.691,.042),Vector3(.608,.767,.232),Vector3(.649,.956,.172),Vector3(.632,1.085,.178),Vector3(.621,1.203,.178),Vector3(.485,1.147,.200),Vector3(.524,1.063,.247)]),
  PackedVector3Array([Vector3(.322,.653,.073),Vector3(.518,.517,.252),Vector3(.716,.764,.229),Vector3(.559,.806,.250)]),
  PackedVector3Array([Vector3(.286,.609,.052),Vector3(.528,.353,.246),Vector3(.513,.165,.259),Vector3(.301,.290,.251)]),
  PackedVector3Array([Vector3(.257,.589,.041),Vector3(.304,.410,.298),Vector3(-.239,.210,.221),Vector3(-.304,.283,.220),Vector3(-.395,.380,.208),Vector3(-.200,.477,.201),Vector3(-.198,.363,.227)]),
  PackedVector3Array([Vector3(.244,.673,.058),Vector3(.106,.500,.285),Vector3(-.420,.569,.213),Vector3(-.465,.726,.190),Vector3(-.526,.854,.188),Vector3(-.352,.889,.188),Vector3(-.370,.779,.223)]),
  PackedVector3Array([Vector3(.236,.719,.101),Vector3(.057,.938,.347),Vector3(-.452,1.117,.254),Vector3(-.404,1.230,.168),Vector3(-.355,1.338,.180),Vector3(-.264,1.214,.188),Vector3(-.334,1.166,.216)])]
 for i in params.size():
  _arm(root,anim,i,params[i],.090-.0031*i,shader,cup,inside)
 _orb(root,"DeepMantleTransition",Vector3(.253,.660,-.054),Vector3(.131,.129,.076),_single_color(Color("47254f"),.63))

static func build(root:Node3D,level:int)->void:
 if level==15:
  _angler_stage15(root)
  return
 if not level in [9,12,15]: return
 var anim:=Motions.new()
 anim.name="StreamAbyssAnimator"
 var palette:Array[Color]=[Color("131a35"),Color("293658"),Color("3a4270")]
 if level==12:palette=[Color("1c163c"),Color("321e58"),Color("593777")]
 if level==15:palette=[Color("111a31"),Color("263357"),Color("3b4072")]
 var pivot:=Vector2(-.130,.730)
 if level==12:pivot=Vector2(-.140,.780)
 _loft(root,"StreamAnglerBody",_contour(level),pivot,.123 if level==12 else .152,0.,palette)
 _mouth(root,level)
 _long_fins(root,level)
 _phosphor(root,level)
 _head_eyes(root,anim,level)
 if level==9:_stalk(root,anim)
 if level==12:_tendrils12(root)
 if level==15:_octopus_rebuilt(root,anim)
 root.add_child(anim)


# R3 is intentionally isolated to +15. The angler narrows at the haft and
# the upturned jaws stand on either side of a deep, unobstructed throat.
const R3_MANTLE := """
shader_type spatial;
uniform float t_now = 0.0;
uniform float seed = 0.0;
uniform vec4 deep : source_color = vec4(0.22,0.115,0.32,1.);
uniform vec4 inside : source_color = vec4(0.56,0.28,0.51,1.);
void vertex(){
 float t=UV.y;
 VERTEX+=t*t*vec3(.065*sin(t_now*2.7-t*11.0+seed),.023*sin(t_now*2.1-t*9.0+seed),.041*cos(t_now*2.45-t*8.0+seed));
}
void fragment(){
 float t=UV.y;
 float around=6.28318*UV.x;
 float exposed=pow(max(sin(around),0.0),1.1);
 float corrugation=sin(t*52.0+around*2.1)*cos(around*6.0-t*21.0);
 ALBEDO=mix(deep.rgb,inside.rgb,.29+.47*exposed+.07*corrugation+.09*t);
 ROUGHNESS=.54;
 SPECULAR=.31;
}
"""

static func _r3_head(root:Node3D,anim:Motions)->void:
 var outline:Array[Vector2]=[
  Vector2(-.039,.006),Vector2(-.135,.141),Vector2(-.223,.311),Vector2(-.300,.522),
  Vector2(-.365,.735),Vector2(-.358,.909),Vector2(-.313,1.075),Vector2(-.221,1.221),
  Vector2(-.107,1.319),Vector2(.027,1.396),Vector2(.179,1.438),Vector2(.312,1.438),
  Vector2(.386,1.400),Vector2(.379,1.344),Vector2(.306,1.319),Vector2(.205,1.263),
  Vector2(.141,1.191),Vector2(.090,1.103),Vector2(.034,.990),Vector2(.052,.920),
  Vector2(.134,.877),Vector2(.238,.880),Vector2(.334,.918),Vector2(.395,.902),
  Vector2(.347,.831),Vector2(.226,.786),Vector2(.075,.737),Vector2(.003,.615),
  Vector2(-.007,.434),Vector2(.050,.249),Vector2(.063,.095),Vector2(.044,.008)]
 var blue:Array[Color]=[Color("13152c"),Color("283957"),Color("464872")]
 _loft(root,"StreamAnglerBody",outline,Vector2(-.131,.817),.146,0.,blue)
 var upper:Array[Vector2]=[Vector2(.049,1.015),Vector2(.078,1.106),Vector2(.131,1.198),
  Vector2(.187,1.254),Vector2(.247,1.295),Vector2(.298,1.333),Vector2(.348,1.349),Vector2(.378,1.379)]
 var lower:Array[Vector2]=[Vector2(.050,.940),Vector2(.104,.903),Vector2(.155,.884),
  Vector2(.213,.885),Vector2(.265,.893),Vector2(.321,.908),Vector2(.369,.920)]
 var cavity:Array[Vector2]=[]
 cavity.append_array(upper)
 cavity.append(Vector2(.382,1.18))
 cavity.append(Vector2(.384,1.016))
 for i in range(lower.size()-1,-1,-1):cavity.append(lower[i])
 _loft(root,"RecessedTriangularAbyssGullet",cavity,Vector2(.242,1.070),.057,-.070,
  [Color("080511"),Color("12091a"),Color("291028")])
 for back in 2:
  var side:float=1. if back==0 else -1.
  var teeth_paint:=_material()
  for row in 2:
   var edge:=upper if row==0 else lower
   var ridge:Array[Vector3]=[]
   var r:Array[float]=[]
   var ysign:float=-1. if row==0 else 1.
   for i in edge.size():
    var t:=float(i)/float(edge.size()-1)
    ridge.append(Vector3(edge[i].x,edge[i].y,side*(lerpf(.125,.085,t)+(.017 if row==1 else 0.))))
    r.append(.018+.007*sin(t*PI))
   _tube(root,"AbyssGum%d%d"%[back,row],ridge,r,_material(),Color("58405f") if row==0 else Color("754668"),8)
   for j in edge.size():
    var t:=float(j)/float(edge.size()-1)
    var a:=ridge[j]+Vector3(.002,ysign*.010,side*.014)
    var len_:=.094+.060*sin(t*PI*.81)
    if row==1:len_*=.66
    var toward:=Vector3(.032 if row==0 else .027,ysign*len_,side*.015)
    var p:Array[Vector3]=[]
    var widths:Array[float]=[]
    for k in 9:
     var s:=float(k)/8.
     p.append(_bezier(a,a+toward*.42+Vector3(.008,0,0),a+toward*.75,a+toward-Vector3(.038*s,0,0),s))
     widths.append(.0007+(.010+.004*sin(float(j)*1.32))*pow(1.-s,.74))
    _tube(root,"R3CrescentFang%d_%d_%02d"%[back,row,j],p,widths,teeth_paint,Color("ddc2a7").lerp(TOOTH,t*.85),6)
  _r3_round_eye(root,anim,side,back)

static func _r3_round_eye(root:Node3D,anim:Motions,side:float,index:int)->void:
 var at:=Vector3(.020,1.278,side*.148)
 var pigment:=_single_color(Color("222240"),.63)
 _orb(root,"AbyssTaperedEyeSocket%d"%index,at,Vector3(.069,.063,.030),pigment)
 var lid:=Node3D.new()
 lid.name="StreamEyeBlink_00" if index==0 else "StreamEyeBlinkBack_00"
 lid.position=at+Vector3(0,0,side*.019)
 root.add_child(lid)
 anim.eyes.append(lid)
 anim.eye_seeds.append(.47+float(index)*.59)
 var iris:=_single_color(Color("4c9fb7"),.30)
 iris.emission_enabled=true
 iris.emission=Color("2c789f")
 iris.emission_energy_multiplier=.22
 _orb(lid,"AnglerBlueIris",Vector3.ZERO,Vector3(.048,.047,.022),iris)
 _orb(lid,"AnglerDuskyPupil",Vector3(.008,-.002,side*.020),Vector3(.030,.034,.009),_single_color(Color("131527"),.43))
 _orb(lid,"EyeSpecularDot",Vector3(-.010,.013,side*.029),Vector3(.009,.009,.004),_single_color(Color("ccedee"),.40))
 _orb(root,"CurvedCobaltBrow%d"%index,at+Vector3(-.010,.045,side*.016),Vector3(.062,.019,.025),_single_color(Color("3d4a6c"),.54))

static func _r3_sails(root:Node3D)->void:
 var back:Array[Vector3]=[Vector3(-.307,1.268,-.018),Vector3(-.404,1.232,-.040),Vector3(-.504,1.163,-.037),
  Vector3(-.545,1.043,-.018),Vector3(-.519,.957,.011),Vector3(-.470,.855,.014)]
 _flowed_fin(root,"R3DorsalDrapedViolet",Vector3(-.291,1.014,-.012),back,Color("412c62"))
 var foot:Array[Vector3]=[Vector3(.196,.307,.003),Vector3(.198,.196,.017),Vector3(.172,.116,.043),
  Vector3(.104,.057,.064),Vector3(-.121,.060,.052),Vector3(-.175,.135,.041)]
 _flowed_fin(root,"R3FinTuckedAtHaft",Vector3(-.012,.220,-.006),foot,Color("443263"))
 var side:Array[Vector3]=[Vector3(-.409,.807,.158),Vector3(-.381,.735,.151),Vector3(-.348,.699,.153)]
 _flowed_fin(root,"R3ShortLowerCheekFin",Vector3(-.268,.898,.130),side,Color("3d4770"))
 var dots:=_single_color(Color("458cac"),.49)
 dots.emission_enabled=true
 dots.emission=Color("356381")
 dots.emission_energy_multiplier=.15
 for i in 6:
  var t:=float(i)/5.
  var v:=Vector3(lerpf(-.157,-.287,t)+.014*sin(i*1.45),lerpf(1.179,.968,t),.147)
  _orb(root,"R3SeaScatter%d"%i,v,Vector3(.010,.013,.00825),dots)

static func _r3_curve(c:PackedVector3Array,t:float)->Vector3:
 var n:=int((c.size()-1)/3.)
 var f:=t*n
 var k:=mini(n-1,int(floorf(f)))
 var i:=k*3
 return _bezier(c[i],c[i+1],c[i+2],c[i+3],f-k)

static func _r3_arm(root:Node3D,anim:Motions,index:int,c:PackedVector3Array,w:float,shader:Shader,torus:TorusMesh,dish:SphereMesh)->void:
 var pivot:=Node3D.new()
 pivot.position=c[0]
 pivot.name="StreamTentacle_%02d"%index
 root.add_child(pivot)
 anim.arms.append(pivot)
 var phase:=1.47*float(index)+.10
 var mat:=ShaderMaterial.new()
 mat.shader=shader
 mat.set_shader_parameter("seed",phase)
 mat.set_shader_parameter("deep",Color("381d52").lightened(.03 if index==1 else 0.))
 mat.set_shader_parameter("inside",Color("a2558f").darkened(.12 if index==2 else 0.))
 anim.arm_mats.append(mat)
 var p:Array[Vector3]=[]
 var r:Array[float]=[]
 for i in 40:
  var t:=float(i)/39.
  var f:=.49+.55*smoothstep(0.,.27,t)
  p.append(_r3_curve(c,t)-c[0])
  r.append(.0007+w*f*pow(1.-t,.64))
 _tube(pivot,"MuscularTentacle",p,r,mat,VIOLET,10)
 var well:=_single_color(Color("6e4165"),.74)
 for j in 9:
  var k:=7+j*3
  var t:=float(k)/39.
  var tan:Vector3=(p[k+1]-p[k-1]).normalized()
  var axis:=tan.cross(Vector3.BACK).normalized()
  if axis.length_squared()<.30:axis=tan.cross(Vector3.UP).normalized()
  var front:=axis.cross(tan).normalized()
  if front.z<0.:front=-front
  var bend:=.24*sin(float(j)*1.41+index)
  var normal:Vector3=(front+axis*bend).normalized()
  var home:=p[k]+normal*r[k]*.97
  var pos:=Node3D.new()
  pos.name="StreamSucker_%02d"%j
  pos.position=home
  pos.basis=Basis(Quaternion(Vector3.UP,normal))
  pos.scale=Vector3.ONE*(r[k]*16.)
  pivot.add_child(pos)
  var pink:=_single_color(Color("cb8baa").lerp(Color("e5adc2"),.13+.14*sin(j*2.1)),.58)
  _part(pos,"RecessedSuctionRim",torus,Vector3.ZERO,Vector3.ONE,pink)
  _part(pos,"SuctionWell",dish,Vector3(0,-.002,0),Vector3(.016,.006,.016),well)
  anim.cups.append({"node":pos,"phase":phase,"home":home,"t":t})

static func _angler_stage15(root:Node3D)->void:
 var anim:=Motions.new()
 anim.name="StreamAbyssAnimator"
 _r3_head(root,anim)
 _r3_sails(root)
 var shader:=Shader.new()
 shader.code=R3_MANTLE
 var torus:=TorusMesh.new()
 torus.inner_radius=.012
 torus.outer_radius=.024
 torus.rings=12
 torus.ring_segments=7
 var dish:=SphereMesh.new()
 dish.radius=1.
 dish.height=2.
 dish.radial_segments=9
 dish.rings=4
 var arms:Array[PackedVector3Array]=[
  PackedVector3Array([Vector3(.184,.999,.025),Vector3(.321,1.101,.070),Vector3(.475,1.125,.139),Vector3(.571,1.182,.152),
   Vector3(.700,1.274,.168),Vector3(.551,1.395,.133),Vector3(.523,1.277,.197)]),
  PackedVector3Array([Vector3(.188,.949,.053),Vector3(.359,1.026,.198),Vector3(.522,.996,.231),Vector3(.471,.810,.263),
   Vector3(.422,.655,.286),Vector3(.064,.786,.264),Vector3(.064,.572,.246),
   Vector3(.064,.429,.240),Vector3(.222,.474,.250),Vector3(.127,.537,.279)]),
  PackedVector3Array([Vector3(.214,.930,-.064),Vector3(.403,.989,-.037),Vector3(.582,1.017,-.008),Vector3(.610,.889,.054),
   Vector3(.639,.756,.131),Vector3(.501,.732,.196),Vector3(.513,.828,.211)]),
  PackedVector3Array([Vector3(.184,.884,-.043),Vector3(.356,.913,.006),Vector3(.434,.756,.100),Vector3(.288,.632,.124),
   Vector3(.156,.467,.132),Vector3(.132,.334,.139),Vector3(.265,.326,.168),
   Vector3(.560,.301,.169),Vector3(.495,.162,.192),Vector3(.393,.231,.221)]),
  PackedVector3Array([Vector3(.151,.882,-.050),Vector3(.338,.919,-.026),Vector3(.321,.699,.213),Vector3(.144,.688,.237),
   Vector3(-.058,.652,.267),Vector3(-.345,.620,.239),Vector3(-.344,.451,.180),
   Vector3(-.350,.364,.178),Vector3(-.247,.353,.204),Vector3(-.261,.428,.214)])]
 var radii:Array[float]=[.079,.117,.074,.075,.090]
 for i in arms.size():_r3_arm(root,anim,i,arms[i],radii[i],shader,torus,dish)
 root.add_child(anim)

