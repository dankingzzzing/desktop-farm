extends RefCounted
## Streamfish first three stages. +Y up, broad fish profile faces +Z. Meshes are coloured solids.

class TailMotion extends Node3D:
 var phase := 0.0
 var speed := 1.0
 func _process(dt:float)->void:
  phase=fposmod(phase+dt*speed,TAU)
  rotation=Vector3(.063*sin(phase+.5),.29*sin(phase),.12*sin(phase+.43))

class DropMotion extends Node3D:
 var phase := 0.0
 var origin := Vector3.ZERO
 func _process(dt:float)->void:
  phase=fposmod(phase+dt*2.8,TAU)
  position=origin+Vector3(.018*sin(phase),.038*sin(phase+.32),.009*cos(phase))

static func _surface()->SurfaceTool:
 var tool:=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 return tool
static func _face(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,hint:Vector3,tint:Color)->void:
 var normal:=(c-a).cross(b-a)
 if normal.length_squared()<1e-15:return
 var v:Array[Vector3]=[a,b,c]
 if normal.dot(hint)<0.:
  v=[a,c,b]
  normal=-normal
 normal=normal.normalized()
 for p:Vector3 in v:
  s.set_normal(normal)
  s.set_color(tint)
  s.add_vertex(p)
static func _palette(rough:float,metal:float=0.)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 m.roughness=rough
 m.metallic=metal
 return m
static func _finish(root:Node3D,label:String,s:SurfaceTool,rough:float=.44,metal:float=.05)->MeshInstance3D:
 var mesh:=MeshInstance3D.new()
 mesh.name=label
 mesh.mesh=s.commit()
 mesh.material_override=_palette(rough,metal)
 root.add_child(mesh)
 return mesh

static func _profiles(level:int)->Array[Vector4]:
 match level:
  0:return [Vector4(.000,.054,.023,.017),Vector4(-.005,.106,.027,.022),Vector4(-.016,.167,.043,.031),Vector4(-.028,.219,.062,.043),
    Vector4(-.036,.277,.081,.051),Vector4(-.038,.330,.094,.060),Vector4(-.035,.385,.105,.067),Vector4(-.028,.445,.103,.065),
    Vector4(-.017,.502,.093,.060),Vector4(.000,.554,.080,.052),Vector4(.014,.605,.062,.046),Vector4(.027,.647,.048,.037),
    Vector4(.040,.685,.035,.024),Vector4(.054,.726,.006,.007)]
  3:return [Vector4(.001,.059,.024,.019),Vector4(-.027,.106,.031,.022),Vector4(-.084,.157,.041,.034),Vector4(-.139,.215,.063,.045),
    Vector4(-.199,.285,.085,.058),Vector4(-.247,.361,.109,.070),Vector4(-.273,.451,.126,.083),Vector4(-.282,.537,.139,.091),
    Vector4(-.268,.620,.145,.092),Vector4(-.235,.707,.140,.087),Vector4(-.182,.787,.130,.082),Vector4(-.121,.850,.118,.073),
    Vector4(-.047,.916,.106,.064),Vector4(.017,.958,.101,.063),Vector4(.081,.997,.090,.057)]
  _:return [Vector4(.005,.060,.033,.022),Vector4(-.052,.121,.046,.033),Vector4(-.115,.183,.075,.053),Vector4(-.172,.251,.110,.071),
    Vector4(-.206,.328,.145,.090),Vector4(-.225,.407,.175,.114),Vector4(-.226,.487,.202,.134),Vector4(-.211,.564,.223,.145),
    Vector4(-.193,.636,.236,.154),Vector4(-.159,.714,.238,.157),Vector4(-.118,.783,.232,.151),Vector4(-.064,.846,.221,.144),
    Vector4(-.010,.902,.202,.139),Vector4(.032,.950,.183,.130)]

static func _center(p:Vector4)->Vector3:
 return Vector3(p.x,p.y,0.)
static func _side(profiles:Array[Vector4],k:int)->Vector3:
 var t:=(_center(profiles[mini(k+1,profiles.size()-1)])-_center(profiles[maxi(0,k-1)])).normalized()
 return Vector3(t.y,-t.x,0.)
static func _torso_point(pr:Array[Vector4],idx:int,i:int,n:int)->Vector3:
 var p:=pr[idx]
 var a:=TAU*i/n
 return _center(p)+_side(pr,idx)*p.z*cos(a)+Vector3.BACK*p.w*sin(a)
static func _body_color(level:int,a:float,i:int,j:int)->Color:
 var back:=Color("213649") if level<6 else Color("152638")
 var flank:=Color("8aadc0") if level==0 else (Color("728d9e") if level==3 else Color("33516a"))
 var belly:=Color("d9dfdd") if level==0 else (Color("ebe0d3") if level==3 else Color("b26056"))
 var cross:=cos(a)
 var blend:=back.lerp(flank,smoothstep(-1.,-.21,cross))
 blend=blend.lerp(belly,smoothstep(.04,.96,cross))
 if level==3:
  var strength:=smoothstep(1.,4.,j)*(1.-smoothstep(10.,14.,j))
  blend=blend.lerp(Color("c57b98"),.79*exp(-pow((cross-.10)/.24,2.0))*strength)
 if level==6:
  blend=blend.lerp(Color("7990a0"),.31*exp(-pow((cross+.13)/.29,2.0)))
  blend=blend.lerp(Color("773a47"),.41*smoothstep(.43,.92,cross)*(1.-smoothstep(4.0,13.0,j)))
 var jitter:=sin(float(i)*37.47+float(j)*14.2)
 return blend.lightened(.07*maxf(jitter,0.)).darkened(.11*maxf(-jitter,0.))
static func _body(root:Node3D,level:int,pr:Array[Vector4])->void:
 var s:=_surface()
 var n:=20
 for j in range(pr.size()-1):
  for i in n:
   var k:=(i+1)%n
   var a:=_torso_point(pr,j,i,n)
   var b:=_torso_point(pr,j,k,n)
   var c:=_torso_point(pr,j+1,k,n)
   var d:=_torso_point(pr,j+1,i,n)
   var hint:=(a+b+c+d)*.25-(_center(pr[j])+_center(pr[j+1]))*.5
   var col:=_body_color(level,TAU*(i+.47)/n,i,j)
   if (j+i)%2==0:
    _face(s,a,b,c,hint,col);_face(s,a,c,d,hint,col.darkened(.053))
   else:
    _face(s,a,b,d,hint,col.darkened(.03));_face(s,b,c,d,hint,col.lightened(.032))
 for i in n:
  var c:=_center(pr[0])
  _face(s,c,_torso_point(pr,0,i,n),_torso_point(pr,0,(i+1)%n,n),Vector3.DOWN,Color("4c6171"))
  if level==0:
   var p:=_center(pr[-1])+Vector3(.009,.006,0)
   _face(s,p,_torso_point(pr,pr.size()-1,i,n),_torso_point(pr,pr.size()-1,(i+1)%n,n),Vector3.UP,_body_color(level,TAU*i/n,i,pr.size()))
 _finish(root,"WatertightFishTorso" if level==0 else "ScoredContinuousFishTorso",s,.34,.16)

static func _rod(s:SurfaceTool,points:Array[Vector3],widths:Array[float],col:Color,n:int=7)->void:
 var rows:Array[PackedVector3Array]=[]
 for j in points.size():
  var t:=(points[mini(j+1,points.size()-1)]-points[maxi(0,j-1)]).normalized()
  var side:=Vector3.BACK.cross(t).normalized()
  if side.length_squared()<.01:side=Vector3.RIGHT
  var face:=t.cross(side).normalized()
  var row:=PackedVector3Array()
  for i in n:
   var a:=TAU*i/n
   row.append(points[j]+(side*cos(a)+face*sin(a))*widths[j])
  rows.append(row)
 for j in range(rows.size()-1):
  for i in n:
   var k:=(i+1)%n
   var a:=rows[j][i]
   var b:=rows[j][k]
   var c:=rows[j+1][k]
   var d:=rows[j+1][i]
   var r:=(a+b+c+d)*.25-(points[j]+points[j+1])*.5
   _face(s,a,b,c,r,col.lightened(.028*(i%3)))
   _face(s,a,c,d,r,col.darkened(.056*(i%2)))

static func _fin(s:SurfaceTool,rays:SurfaceTool,base:Vector3,outline:Array[Vector3],tone:Color,spread:float=.011)->void:
 var hub:=base+Vector3.BACK*spread
 var back:=base-Vector3.BACK*spread
 for i in outline.size():
  var a:=outline[i]
  var b:=outline[(i+1)%outline.size()]
  _face(s,hub,a,b,Vector3.BACK,tone.lightened(.072*(i%3)).darkened(.05*(i%2)))
  _face(s,back,a,b,Vector3.FORWARD,tone.darkened(.24))
  if i%2==1:
   var p:=hub.lerp(a,.68)+Vector3.BACK*.002
   _rod(rays,[hub+Vector3.BACK*.001,p,a+Vector3.BACK*.0005],[.0032,.0020,.0005],tone.lightened(.26),5)

static func _tail(root:Node3D,level:int)->void:
 var tail:=TailMotion.new()
 tail.name="StreamTailPivot"
 tail.set_meta("motion_kind",&"stream_tail_sway")
 tail.speed=[2.80,3.45,3.15][floori(level/3.0)]
 tail.position=Vector3(.002,.079,0.)
 root.add_child(tail)
 var filled:=_surface()
 var rays:=_surface()
 var stretch:=1.10 if level==0 else (1.04 if level==3 else 1.20)
 var col:=Color("7e98b3") if level==0 else (Color("51647c") if level==3 else Color("8f2634"))
 var rim:Array[Vector3]=[
  Vector3(-.024,.014,0),Vector3(-.045,-.011,0),Vector3(-.072,-.031,.004)*stretch,Vector3(-.105,-.070,.006)*stretch,
  Vector3(-.080,-.069,.004),Vector3(-.062,-.066,.003),Vector3(-.043,-.056,.002),Vector3(-.019,-.038,0),
  Vector3(-.004,-.047,0),Vector3(.029,-.064,.003),Vector3(.067,-.075,.004)*stretch,
  Vector3(.082,-.074,.001)*stretch,Vector3(.058,-.037,0),Vector3(.035,-.014,0),Vector3(.024,.012,0)]
 _fin(filled,rays,Vector3(.001,-.014,0),rim,col,.013)
 var wet := _finish(tail,"ForkedLiveCaudalFin",filled,.48)
 if level==0:_fin_clear(wet,.72)
 _finish(tail,"LiveCaudalRibs",rays,.56)
static func _fin_clear(mesh:MeshInstance3D,alpha:float)->void:
 var mat:=mesh.material_override as StandardMaterial3D
 mat.albedo_color=Color(1.,1.,1.,alpha)
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA

static func _body_fins(root:Node3D,level:int)->void:
 var s:=_surface()
 var ribs:=_surface()
 var color:=Color("697b92") if level==0 else (Color("4b6681") if level==3 else Color("9e2d38"))
 if level==0:
  _fin(s,ribs,Vector3(-.130,.420,0),[Vector3(-.093,.482,0),Vector3(-.132,.465,0),Vector3(-.176,.423,-.007),Vector3(-.155,.410,0),Vector3(-.164,.378,.005),Vector3(-.142,.392,0),Vector3(-.095,.412,0)],color)
  for z:float in [-1.0,1.0]:
   _fin(s,ribs,Vector3(.024,.448,z*.057),[Vector3(.014,.497,z*.057),Vector3(.071,.453,z*.074),Vector3(.093,.403,z*.077),Vector3(.105,.365,z*.071),Vector3(.062,.392,z*.070),Vector3(.041,.419,z*.058)],color.lightened(.12))
   _fin(s,ribs,Vector3(-.016,.211,z*.022),[Vector3(-.02,.258,z*.023),Vector3(-.070,.154,z*.049),Vector3(-.036,.169,z*.027),Vector3(-.019,.186,z*.017)],color.lightened(.10))
 elif level==3:
  _fin(s,ribs,Vector3(-.345,.759,0),[Vector3(-.206,.892,0),Vector3(-.303,.900,-.003),Vector3(-.376,.869,-.008),Vector3(-.352,.848,0),Vector3(-.405,.825,.003),Vector3(-.395,.803,0),Vector3(-.442,.756,.002),Vector3(-.417,.738,0),Vector3(-.453,.689,-.007),Vector3(-.435,.668,0),Vector3(-.433,.624,0),Vector3(-.394,.656,0),Vector3(-.360,.675,0),Vector3(-.317,.753,0)],color.darkened(.23),.016)
  for z:float in [-1.,1.]:
   _fin(s,ribs,Vector3(-.044,.749,z*.077),[Vector3(.040,.851,z*.066),Vector3(.014,.804,z*.101),Vector3(-.058,.736,z*.112),Vector3(-.119,.665,z*.100),Vector3(-.056,.684,z*.103),Vector3(.006,.744,z*.083)],color.lightened(.20))
 else:
  _fin(s,ribs,Vector3(-.350,.733,0),[Vector3(-.196,.965,0),Vector3(-.297,.984,0),Vector3(-.356,.968,-.005),
   Vector3(-.321,.936,0),Vector3(-.377,.919,0),Vector3(-.417,.914,.004),Vector3(-.374,.875,0),
   Vector3(-.432,.864,.005),Vector3(-.466,.837,0),Vector3(-.427,.809,0),Vector3(-.468,.773,0),Vector3(-.482,.750,0),
   Vector3(-.453,.716,0),Vector3(-.474,.673,0),Vector3(-.462,.649,0),Vector3(-.425,.646,0),
   Vector3(-.425,.603,0),Vector3(-.404,.560,0),Vector3(-.331,.593,0),Vector3(-.301,.629,0)],color.darkened(.18),.017)
  _fin(s,ribs,Vector3(-.329,.389,0),[Vector3(-.278,.499,0),Vector3(-.387,.490,0),Vector3(-.439,.456,0),Vector3(-.409,.427,0),Vector3(-.449,.387,0),Vector3(-.399,.378,0),Vector3(-.413,.329,0),Vector3(-.366,.340,0),Vector3(-.374,.290,0),Vector3(-.313,.314,0),Vector3(-.275,.391,0)],color.darkened(.17),.018)
  for z:float in [-1.,1.]:
   _fin(s,ribs,Vector3(-.126,.597,z*.124),[Vector3(-.014,.730,z*.118),Vector3(-.106,.693,z*.151),Vector3(-.175,.652,z*.180),
    Vector3(-.232,.591,z*.189),Vector3(-.278,.508,z*.175),Vector3(-.211,.532,z*.189),Vector3(-.230,.495,z*.162),
    Vector3(-.166,.512,z*.172),Vector3(-.132,.499,z*.160),Vector3(-.082,.565,z*.155),Vector3(-.071,.624,z*.140)],Color("b53d3d"),.017)
   _fin(s,ribs,Vector3(-.050,.266,z*.039),[Vector3(-.014,.363,z*.046),Vector3(.030,.290,z*.069),Vector3(.016,.221,z*.082),Vector3(-.038,.227,z*.068),Vector3(-.065,.186,z*.055),Vector3(-.120,.245,z*.035)],color.darkened(.22),.009)
 var mem:=_finish(root,"SculptedPairedFins",s,.48)
 if level==0:_fin_clear(mem,.68)
 _finish(root,"RadiatingFinRays",ribs,.56)

static func _jaw_ring(p:Vector4,side:Vector3,upper:bool,i:int,n:int)->Vector3:
 var a:=PI*i/n
 var r:=sin(a)*( -1. if upper else 1.)
 return Vector3(p.x,p.y,0.)+side*p.z*r+Vector3.BACK*p.w*cos(a)
static func _mouth(root:Node3D,level:int,pr:Array[Vector4])->void:
 var large:=level==6
 var collar:=pr[-1]
 var axis:=_side(pr,pr.size()-1)
 var upper:Array[Vector4]=[]
 var lower:Array[Vector4]=[]
 if large:
  upper=[collar,Vector4(.077,1.015,.169,.135),Vector4(.127,1.060,.161,.136),Vector4(.184,1.095,.126,.127),
   Vector4(.234,1.123,.096,.116),Vector4(.276,1.148,.056,.097),Vector4(.308,1.153,.034,.079),Vector4(.332,1.147,.012,.057)]
  lower=[collar,Vector4(.098,.872,.148,.137),Vector4(.169,.833,.126,.143),Vector4(.239,.819,.106,.143),
   Vector4(.304,.833,.087,.132),Vector4(.369,.862,.069,.118),Vector4(.427,.896,.052,.101),Vector4(.469,.914,.026,.069)]
 else:
  upper=[collar,Vector4(.148,1.031,.075,.055),Vector4(.200,1.065,.060,.050),Vector4(.243,1.095,.035,.038),Vector4(.280,1.113,.013,.023)]
  lower=[collar,Vector4(.151,.992,.072,.056),Vector4(.211,1.014,.052,.050),Vector4(.259,1.040,.035,.039),Vector4(.306,1.062,.013,.025)]
 var outer:=_surface()
 var inside:=_surface()
 var lips:=_surface()
 var ivory:=_surface()
 var throat:=_surface()
 var n:=10
 for is_upper:bool in [true,false]:
  var rows:=upper if is_upper else lower
  var front_edge:Array[Vector3]=[]
  var back_edge:Array[Vector3]=[]
  for j in rows.size():
   var r:=rows[j]
   front_edge.append(_jaw_ring(r,axis,is_upper,0,n))
   back_edge.append(_jaw_ring(r,axis,is_upper,n,n))
   if j==0:continue
   var po:=rows[j-1]
   for i in n:
    var a:=_jaw_ring(po,axis,is_upper,i,n)
    var b:=_jaw_ring(po,axis,is_upper,i+1,n)
    var c:=_jaw_ring(r,axis,is_upper,i+1,n)
    var d:=_jaw_ring(r,axis,is_upper,i,n)
    var col:= (Color("1f415c").lerp(Color("7892a4"),.11*(i%5)) if is_upper else Color("a44743").lerp(Color("e09c64"),.17*(i%5)))
    if not large:col=col.lerp(Color("c9adb0"),.35)
    col=col.lightened(.038*((j+2*i)%3))
    var hint:=(a+b+c+d)*.25-Vector3((r.x+po.x)*.5,(r.y+po.y)*.5,0)
    _face(outer,a,b,c,hint,col)
    _face(outer,a,c,d,hint,col.darkened(.075))
   var f:=front_edge[j]
   var b:=back_edge[j]
   var fp:=front_edge[j-1]
   var bp:=back_edge[j-1]
   var interior:=axis*(1. if is_upper else -1.)
   _face(inside,fp,bp,b,interior,Color("471c2a") if large else Color("6c4045"))
   _face(inside,fp,b,f,interior,Color("7c2939") if large else Color("9a555b"))
  for z_sign:float in [-1.,1.]:
   var edge:=front_edge if z_sign>0. else back_edge
   if large:
    _rod(lips,edge,[.012,.014,.018,.018,.019,.016,.014,.009],Color("a54451") if is_upper else Color("d17b5d"),7)
    for j in range(10):
     var fraction:=lerpf(1.12,6.84,j/9.0)
     var ix:=floori(fraction)
     var from:=edge[ix].lerp(edge[ix+1],(fraction-float(ix)))
     from.z-=z_sign*.008
     var len:float=(.056+.012*(j%4))*(1.19 if is_upper else .86)
     if j>=7:len*=1.14
     var cross:=axis*(1. if is_upper else -1.)
     var mid:=from+cross*len*.55+Vector3(.002,.0,-z_sign*.004)
     var to:=from+cross*len+Vector3(-.026,0.,-z_sign*.015)
     _rod(ivory,[from,mid,to],[.014-.0013*(j%3),.0071,.0003],Color("efd6a4").lightened(.065*(j%2)),7)
    for j in range(5):
     var from:=edge[j+2].lerp(edge[j+3],.38)
     from.z-=z_sign*.041
     var len:=.041+.008*(j%2)
     var cross:=axis*(1. if is_upper else -1.)
     _rod(ivory,[from,from+cross*len*.63,from+cross*len+Vector3(-.013,0.,-z_sign*.01)],[.0067,.0040,.0003],Color("d7b891"),5)
   else:
    _rod(lips,edge,[.005,.007,.007,.006,.005],Color("dc9b9d") if is_upper else Color("bf8589"),6)
  var tip:=rows[-1]
  var mid:=Vector3(tip.x+.002,tip.y+.002,0.)
  for j in n:
   _face(outer,mid,_jaw_ring(tip,axis,is_upper,j,n),_jaw_ring(tip,axis,is_upper,j+1,n),Vector3.RIGHT,Color("a8695f"))
 if large:
  _rod(throat,[Vector3(.008,.933,0),Vector3(.055,.969,0),Vector3(.114,.964,0),Vector3(.172,.952,0),Vector3(.203,.946,0)],[.116,.111,.077,.042,.010],Color("591d2d"),10)
  _rod(throat,[Vector3(.087,.891,0),Vector3(.156,.881,0),Vector3(.222,.894,0),Vector3(.282,.910,0),Vector3(.315,.908,0)],[.030,.044,.038,.024,.005],Color("883747"),8)
  _finish(root,"DarkRecessedGulletAndTongue",throat,.68)
 _finish(root,"ConnectedRaisedJawShell" if large else "TroutOpenSnout",outer,.37,.06)
 _finish(root,"RecessedMouthCavity",inside,.62)
 _finish(root,"NaturalGumAndLipEdges",lips,.52)
 if large:_finish(root,"TaperedPredatorTeeth",ivory,.31)

static func _eye_disk(s:SurfaceTool,ctr:Vector3,x:float,y:float,depth:float,sign_z:float,col:Color)->void:
 var peak:=ctr+Vector3.BACK*sign_z*depth
 for i in 14:
  var a:=TAU*i/14.0
  var b:=TAU*(i+1)/14.0
  _face(s,peak,ctr+Vector3(x*cos(a),y*sin(a),0),ctr+Vector3(x*cos(b),y*sin(b),0),Vector3.BACK*sign_z,col.lightened(.022*(i%3)))
static func _features(root:Node3D,level:int)->void:
 var s:=_surface()
 var lines:=_surface()
 var ctr:=Vector3(.031,.648,.038) if level==0 else (Vector3(.128,1.034,.062) if level==3 else Vector3(.087,1.060,.135))
 var r:=.019 if level==0 else (.026 if level==3 else .051)
 for side:float in [-1.,1.]:
  var p:=Vector3(ctr.x,ctr.y,ctr.z*side)
  _eye_disk(s,p,r*1.19,r*1.17,.009,side,Color("293d4e"))
  _eye_disk(s,p+Vector3.BACK*.009*side,r*.91,r*.94,.008,side,Color("d32331") if level==6 else Color("dfb675"))
  _eye_disk(s,p+Vector3.BACK*.015*side+Vector3(r*.09,r*.06,0),r*.57,r*.66,.006,side,Color("141d2c"))
  _eye_disk(s,p+Vector3.BACK*.021*side+Vector3(r*.23,r*.33,0),r*.23,r*.24,.002,side,Color("f8eddc"))
  var g:=p+Vector3(-r*1.80,-r*.48,-side*.011)
  var len:=r*2.20
  _rod(lines,[g+Vector3(0,len*.22,0),g+Vector3(-len*.10,-.009,.013*side),g+Vector3(.002,-len*.55,.014*side),g+Vector3(len*.32,-len*.88,.003*side),g+Vector3(len*.59,-len*.89,-.001*side)],[.0017,.0035,.0039,.0029,.0005],Color("6d605d") if level<6 else Color("93394c"),5)
  if level==0:
   var pr:=_profiles(0)
   var cut:Array[Vector3]=[_skin_at(pr,11,side*7.22,.18),_skin_at(pr,10,side*6.7,.77),_skin_at(pr,10,side*5.5,.14),
    _skin_at(pr,9,side*4.01,.53),_skin_at(pr,9,side*3.1,.56)]
   _rod(lines,cut,[.0018,.0033,.004,.0035,.0011],Color("6b554e"),6)
   _rod(lines,[_skin_at(pr,11,side*7.13,.31),_skin_at(pr,10,side*6.53,.91),_skin_at(pr,10,side*5.32,.28),
    _skin_at(pr,9,side*3.89,.66),_skin_at(pr,9,side*3.03,.69)],[.0014,.0022,.0025,.0020,.0008],Color("b69c8b"),6)
  if level==0:
   _rod(lines,[Vector3(.039,.695,.018*side),Vector3(.046,.688,.022*side),Vector3(.061,.689,.011*side)],[.001,.0018,.0005],Color("5d4b45"),5)
 _finish(root,"PairedInsetEyes",s,.28)
 _finish(root,"GillSlitsAndMouthScoring",lines,.50)

static func _skin_at(pr:Array[Vector4],row:int,angle_cell:float,h:float)->Vector3:
 var i:=floori(angle_cell)
 var u:=angle_cell-i
 var a:=_torso_point(pr,row,i,20)
 var b:=_torso_point(pr,row,i+1,20)
 var c:=_torso_point(pr,row+1,i+1,20)
 var d:=_torso_point(pr,row+1,i,20)
 var point:Vector3
 if (row+i)%2==0:
  point=(a+(b-a)*(u-h)+(c-a)*h) if u>=h else (a+(c-a)*u+(d-a)*(h-u))
 else:
  point=(a+(b-a)*u+(d-a)*h) if u+h<=1.0 else (b+(c-b)*(u+h-1.)+(d-b)*(1.-u))
 return point+(point-_center(pr[row]).lerp(_center(pr[row+1]),h)).normalized()*.0027
static func _scale_lights(root:Node3D,level:int,pr:Array[Vector4])->void:
 var mark:=_surface()
 var rng:=RandomNumberGenerator.new()
 rng.seed=907+level
 for row in range(1,pr.size()-2):
  for half:float in [0.,10.]:
   for i in 7:
    var a:=half+1.5+i*.92+(.21 if row%2==0 else -.13)+rng.randf_range(-.13,.13)
    var h:=rng.randf_range(.34,.66)
    var w:=rng.randf_range(.26,.37) if level!=3 else rng.randf_range(.095,.234)
    var ht:=rng.randf_range(.18,.27) if level!=3 else rng.randf_range(.082,.201)
    var mid:=_skin_at(pr,row,a,h)
    var n:=(mid-_center(pr[row]).lerp(_center(pr[row+1]),h)).normalized()
    var ridge:=mid+n*.0014
    var f1:=_skin_at(pr,row,a-w,h+.06)
    var f2:=_skin_at(pr,row,a-w*.69,h+ht)
    var f3:=_skin_at(pr,row,a+w*.64,h+ht)
    var f4:=_skin_at(pr,row,a+w,h+.055)
    var f5:=_skin_at(pr,row,a+w*.65,h-ht*.87)
    var f6:=_skin_at(pr,row,a,h-ht*1.17)
    var f7:=_skin_at(pr,row,a-w*.69,h-ht*.77)
    var pts:Array[Vector3]=[f1,f2,f3,f4,f5,f6,f7]
    var base:=_body_color(level,TAU*a/20.,i,row)
    var ink:=base.lerp(Color("4a687c") if level<6 else Color("183345"),.30)
    if level==3:
     if i>4 and ((row*3+i)%4!=0):continue
     if rng.randf() < .12:continue
     ink=Color("26384f").lerp(Color("533948"),.25+rng.randf_range(0.,.38))
     if (row+i)%5==0:ink=ink.lerp(Color("897681"),.32)
    elif i%3==0:
     ink=base.lightened(.19 if level==0 else .10)
    for j in pts.size():
     var col:=ink
     if level!=3 and j<3:col=base
     if j%3==1:col=col.lightened(.07)
     _face(mark,ridge,pts[j],pts[(j+1)%pts.size()],n,col)
 _finish(root,"EmbeddedSilverOrRainbowScalePattern",mark,.43,.12)

static func _wave(root:Node3D,label:String,nodes:Array[Vector3],radii:Array[float],thickness:Array[float])->void:
 var surf:=_surface()
 var rows:Array[PackedVector3Array]=[]
 var curved:Array[Vector3]=[]
 var curve_w:Array[float]=[]
 var curve_d:Array[float]=[]
 for j in range(nodes.size()-1):
  for k in 3:
   var f:=k/3.0
   curved.append(nodes[j].cubic_interpolate(nodes[j+1],nodes[maxi(0,j-1)],nodes[mini(nodes.size()-1,j+2)],f))
   curve_w.append(lerpf(radii[j],radii[j+1],f))
   curve_d.append(lerpf(thickness[j],thickness[j+1],f))
 curved.append(nodes[-1]);curve_w.append(radii[-1]);curve_d.append(thickness[-1])
 var n:=10
 for i in curved.size():
  var p:=curved[i]
  var heading:=(curved[mini(i+1,curved.size()-1)]-curved[maxi(0,i-1)]).normalized()
  var cross:=Vector3.BACK.cross(heading).normalized()
  var face:=heading.cross(cross).normalized()
  var ring:=PackedVector3Array()
  for j in n:
   var a:=TAU*j/n
   ring.append(p+cross*cos(a)*curve_w[i]+face*sin(a)*curve_d[i])
  rows.append(ring)
 for i in range(rows.size()-1):
  for j in n:
   var a:=rows[i][j]
   var b:=rows[i][(j+1)%n]
   var c:=rows[i+1][(j+1)%n]
   var d:=rows[i+1][j]
   var out:=(a+b+c+d)*.25-(curved[i]+curved[i+1])*.5
   var crest:=smoothstep(.13,.93,sin(TAU*j/n))
   var tint:=Color("246b9e").lerp(Color("9cd5e6"),crest*.63)
   if i>=rows.size()-7:tint=tint.lerp(Color("c9edf1"),.33*crest+.16)
   _face(surf,a,b,c,out,tint)
   _face(surf,a,c,d,out,tint.lightened(.043))
 var gel:=_finish(root,label,surf,.21,.07)
 _fin_clear(gel,.91)

static func _splash(root:Node3D)->void:
 var col:=Color("57a6ca")
 _wave(root,"WaterCrestLongRollingLip",[Vector3(.008,.024,.021),Vector3(.036,.075,.056),Vector3(.076,.140,.087),Vector3(.146,.203,.102),Vector3(.221,.254,.095),Vector3(.281,.272,.067),Vector3(.323,.249,.046),Vector3(.326,.220,.036),Vector3(.305,.206,.033),Vector3(.288,.213,.026)],[.044,.043,.038,.032,.025,.022,.018,.013,.008,.002],[.032,.029,.025,.020,.018,.014,.012,.008,.005,.001])
 _wave(root,"WaterCrestLeftTaper",[Vector3(-.009,.031,.019),Vector3(-.064,.073,.043),Vector3(-.141,.110,.074),Vector3(-.213,.152,.083),Vector3(-.281,.207,.060),Vector3(-.332,.263,.040),Vector3(-.336,.299,.031),Vector3(-.316,.310,.028),Vector3(-.289,.295,.038)],[.033,.030,.025,.021,.018,.015,.012,.009,.002],[.023,.022,.020,.016,.014,.012,.009,.006,.002])
 _wave(root,"WaterCrestFarSpiral",[Vector3(.002,.031,-.034),Vector3(.041,.103,-.049),Vector3(.078,.170,-.047),Vector3(.125,.244,-.032),Vector3(.159,.308,-.012),Vector3(.199,.332,.006),Vector3(.223,.325,.010)],[.028,.025,.023,.018,.014,.009,.002],[.018,.016,.015,.012,.010,.007,.002])
 _wave(root,"WaterCrestLowLeftFold",[Vector3(-.037,.042,.033),Vector3(-.084,.069,.059),Vector3(-.150,.088,.075),Vector3(-.206,.116,.090),Vector3(-.230,.140,.092),Vector3(-.255,.139,.082)],[.025,.022,.019,.015,.009,.002],[.017,.016,.014,.011,.008,.002])
 _wave(root,"WaterCrestShearingLeftLip",[Vector3(-.239,.200,.085),Vector3(-.263,.230,.089),Vector3(-.272,.258,.096),Vector3(-.267,.278,.100),Vector3(-.251,.284,.106),Vector3(-.232,.278,.111)],[.012,.013,.013,.009,.007,.002],[.009,.008,.009,.006,.004,.001])
 _wave(root,"WaterCrestShearingRightLip",[Vector3(.123,.175,.054),Vector3(.171,.218,.075),Vector3(.211,.244,.099),Vector3(.244,.245,.107),Vector3(.262,.235,.118)],[.012,.014,.013,.008,.002],[.008,.007,.007,.005,.001])
 var pts:Array[Vector3]=[Vector3(.287,.314,.065),Vector3(.358,.188,.050),Vector3(-.328,.205,.078),Vector3(-.279,.360,.074),Vector3(.225,.465,.064),Vector3(-.379,.594,.053),Vector3(-.349,.870,.056),Vector3(-.224,1.088,.027),Vector3(-.271,1.129,.055),Vector3(.17,.395,-.045)]
 for i in pts.size():
  var pivot:=DropMotion.new()
  pivot.name="StreamSprayDrop%02d"%i
  pivot.origin=pts[i]
  pivot.position=pts[i]
  pivot.phase=TAU*(i/8.0)
  root.add_child(pivot)
  var drop:=_surface()
  var f:=.018-.002*(i%4)
  _rod(drop,[Vector3(-.003,-f,0),Vector3(.001,-f*.27,0),Vector3(.004,f*.46,0),Vector3(.004,f*.82,0)],[.002,f*.76,f*.64,.001],col.lightened(.20),8)
  _finish(pivot,"FacetedStreamDroplet",drop,.24,.07)

## +6 R3 uses an anatomically independent mesh. Other two stages keep the R2 code path verbatim.
static func _p6_torso()->Array[Vector4]:
 return [
  Vector4(.010,.055,.043,.030),Vector4(-.034,.098,.069,.043),Vector4(-.086,.142,.106,.061),
  Vector4(-.134,.195,.150,.079),Vector4(-.171,.247,.191,.102),Vector4(-.193,.307,.236,.121),
  Vector4(-.198,.367,.273,.145),Vector4(-.189,.431,.307,.165),Vector4(-.172,.493,.329,.178),
  Vector4(-.151,.553,.333,.187),Vector4(-.124,.613,.325,.191),Vector4(-.089,.664,.306,.188),
  Vector4(-.052,.704,.286,.178),Vector4(-.013,.743,.260,.167),Vector4(.022,.770,.225,.158)]

static func _p6_rows(pr:Array[Vector4],upper:bool)->Array[Vector4]:
 if upper:
  return [pr[-1],Vector4(.047,.811,.184,.172),Vector4(.078,.846,.152,.175),Vector4(.105,.875,.121,.166),
   Vector4(.136,.909,.086,.151),Vector4(.163,.931,.058,.128),Vector4(.187,.954,.025,.104),Vector4(.215,.949,.009,.067)]
 return [pr[-1],Vector4(.073,.697,.165,.168),Vector4(.131,.651,.152,.171),Vector4(.206,.614,.142,.165),
  Vector4(.285,.613,.130,.158),Vector4(.370,.636,.103,.143),Vector4(.451,.672,.068,.113),Vector4(.511,.701,.033,.081)]

static func _p6_armor_color(upper:bool,row:int,arc:int)->Color:
 var a:=sin(PI*float(arc)/10.0)
 var col:=Color("35536a").lerp(Color("17334c"),a*.64) if upper else Color("a25454").lerp(Color("d78b56"),a*.43)
 var noise:=sin(row*15.282+arc*9.531)*(1.0 if upper else .7)
 if upper and row<4:col=col.lerp(Color("68889d"),.13*(1.0-a))
 return col.lightened(maxf(noise,0.)*.13).darkened(maxf(-noise,0.)*.1)

static func _p6_jaws(root:Node3D,pr:Array[Vector4])->void:
 var skull:=_surface()
 var interior:=_surface()
 var lip:=_surface()
 var tooth:=_surface()
 var tongue:=_surface()
 var axis:=_side(pr,pr.size()-1)
 var reach:=10
 for upper:bool in [true,false]:
  var rows:=_p6_rows(pr,upper)
  var edges:Array[PackedVector3Array]=[]
  for j in rows.size():
   var row:=PackedVector3Array()
   for k in reach+1:row.append(_jaw_ring(rows[j],axis,upper,k,reach))
   edges.append(row)
  for i in range(rows.size()-1):
   for j in reach:
    var a:=edges[i][j]
    var b:=edges[i][j+1]
    var c:=edges[i+1][j+1]
    var d:=edges[i+1][j]
    var center:=(_center(rows[i])+_center(rows[i+1]))*.5
    var outward:=(a+b+c+d)*.25-center
    var col:=_p6_armor_color(upper,i,j)
    _face(skull,a,b,c,outward,col)
    _face(skull,a,c,d,outward,col.darkened(.085 if (i+j)%2==0 else .028))
   var p0:=edges[i][0]
   var p1:=edges[i][reach]
   var p2:=edges[i+1][reach]
   var p3:=edges[i+1][0]
   var inwards:=axis*(1. if upper else -1.)
   # Curved palate: a deep medial trough with dark side folds, not a flat painted occluder.
   var c0:=p0.lerp(p1,.5)-inwards*(.042-.004*i)
   var c1:=p3.lerp(p2,.5)-inwards*(.042-.004*i)
   var tone:=Color("431728").lerp(Color("79343b"),i/8.)
   _face(interior,p0,c0,c1,inwards,tone)
   _face(interior,p0,c1,p3,inwards,tone.lightened(.055))
   _face(interior,p1,p2,c1,inwards,tone.darkened(.078))
   _face(interior,p1,c1,c0,inwards,tone.darkened(.12))
  var tip:=rows[-1]
  var cap:=Vector3(tip.x+.005,tip.y+.002,0)
  for i in reach:
   _face(skull,cap,edges[-1][i],edges[-1][i+1],Vector3.RIGHT,Color("b26756") if not upper else Color("7e4555"))
  for side:float in [1.,-1.]:
   var edge:Array[Vector3]=[]
   for row in edges:edge.append(row[0 if side>0. else reach])
   var liptone:=Color("b44a50") if upper else Color("cc7953")
   _rod(lip,edge,[.014,.015,.016,.019,.019,.017,.014,.012],liptone,8)
   for rank:int in [0,1]:
    var slots:=11 if rank==0 else 7
    for i in slots:
     var u:=lerpf(1.21+.24*rank,6.92-.42*rank,i/float(slots-1))
     var j:=floori(u)
     var z:=.010+.061*rank
     var origin:=edge[j].lerp(edge[j+1],u-float(j))-Vector3.BACK*(side*z)
     var kat:float=(.090+.016*float((i+2)%4))*(1. if upper else .81)
     if rank==1:kat*=.49
     kat*=.70+.30*sin(minf(u/7.,1.)*PI*.86)
     var aim:=axis*(1. if upper else -1.)
     var curl:=Vector3(-.035,(-.01 if upper else .012),-.026*side)
     var mid1:=origin+aim*kat*.36+curl*.12
     var mid2:=origin+aim*kat*.72+curl*.52
     var end:=origin+aim*kat+curl
     var base_size:=.0195-.0018*float(i%3)
     if rank==1:base_size*=.55
     _rod(tooth,[origin+aim*.001,mid1,mid2,end],[base_size,base_size*.72,base_size*.36,.0005],Color("eed7aa").lightened(.055*(i%2)).darkened(.22*rank),6)
 _rod(tongue,[Vector3(-.015,.760,0),Vector3(.053,.778,0),Vector3(.108,.759,0),Vector3(.162,.735,0),Vector3(.194,.716,0)],[.126,.117,.088,.055,.006],Color("5b2030"),12)
 _rod(tongue,[Vector3(.035,.656,.004),Vector3(.108,.657,.003),Vector3(.187,.663,.005),Vector3(.259,.669,.012),
  Vector3(.307,.676,.013),Vector3(.326,.665,.007)],[.027,.051,.062,.046,.028,.004],Color("922e41"),10)
 _finish(root,"R3ConnectedPredatorSkullAndDeepJaw",skull,.41,.04)
 _finish(root,"R3CarvedInnerPalate",interior,.63)
 _finish(root,"R3FleshyLipRidges",lip,.44)
 _finish(root,"R3HeavyCurvedIvoryFangs",tooth,.39)
 _finish(root,"R3ThroatAndTongueVolume",tongue,.62)

static func _p6_fan(s:SurfaceTool,ribs:SurfaceTool,heel:Vector3,rays:Array[Vector3],c:Color,front:float,thick:float)->void:
 var cam:=Vector3.BACK*front
 for i in rays.size():
  var a:=rays[i]
  var base:=heel.lerp(a,.10)+cam*thick
  var joint1:=heel.lerp(a,.41)+Vector3(.009,.013,0)+cam*thick*.75
  var joint2:=heel.lerp(a,.72)+Vector3(.002,.010,0)+cam*thick*.51
  var ending:=a+cam*thick*.20
  var lead:float=(.013 if i%3==0 else .0094)
  _rod(ribs,[base,joint1,joint2,ending],[lead,lead*.79,lead*.54,.0013],c.lerp(Color("d17a59"),.30+.071*(i%3)),7)
  if i==rays.size()-1:continue
  var b:=rays[i+1]
  var edge:=heel.lerp(a.lerp(b,.5),.865)+cam*thick*.14
  var vol1:=heel.lerp(a,.40)+cam*thick
  var vol2:=heel.lerp(b,.40)+cam*thick
  var vol3:=edge.lerp(heel,.24)+cam*thick*.64
  var back:=heel-cam*thick*.45
  var tone:=c.darkened(.06*(i%4)).lerp(Color("ef8c64"),.13*(i%3))
  _face(s,heel,vol1,vol2,cam,tone.darkened(.24))
  _face(s,vol1,a,vol3,cam,tone)
  _face(s,a,edge,vol3,cam,tone.lightened(.15))
  _face(s,vol1,vol3,vol2,cam,tone.darkened(.04))
  _face(s,vol3,edge,b,cam,tone.lightened(.11))
  _face(s,vol3,b,vol2,cam,tone)
  _face(s,a,back,edge,-cam,tone.darkened(.17))
  _face(s,b,edge,back,-cam,tone.darkened(.19))
static func _p6_fins(root:Node3D)->void:
 var fin:=_surface()
 var bones:=_surface()
 _p6_fan(fin,bones,Vector3(-.364,.670,0.),[
  Vector3(-.265,.916,-.006),Vector3(-.389,.884,.012),Vector3(-.504,.818,.014),Vector3(-.584,.739,.014),
  Vector3(-.618,.659,.008),Vector3(-.603,.579,.008),Vector3(-.531,.512,0.)],Color("98232d"),1.,.031)
 _p6_fan(fin,bones,Vector3(-.415,.359,.002),[
  Vector3(-.529,.477,0),Vector3(-.563,.439,.01),Vector3(-.573,.384,.011),Vector3(-.533,.325,.014),
  Vector3(-.483,.274,.006),Vector3(-.414,.266,0)],Color("85283a"),1.,.020)
 for side:float in [-1.,1.]:
  _p6_fan(fin,bones,Vector3(-.023,.519,side*.173),[
   Vector3(-.026,.571,side*.178),Vector3(-.097,.501,side*.215),Vector3(-.199,.468,side*.229),Vector3(-.242,.420,side*.228),
   Vector3(-.231,.363,side*.206),Vector3(-.181,.321,side*.194),Vector3(-.108,.337,side*.176),Vector3(-.073,.382,side*.145)
  ],Color("ac302d"),side,.022)
  _p6_fan(fin,bones,Vector3(-.079,.302,side*.041),[
   Vector3(-.013,.286,side*.067),Vector3(.063,.243,side*.099),Vector3(.088,.194,side*.105),Vector3(.046,.166,side*.096),
   Vector3(-.031,.166,side*.085)
  ],Color("963744"),side,.012)
 _finish(root,"R3BroadRedFanMembranes",fin,.53)
 _finish(root,"R3RaisedAndTaperedFanFinBones",bones,.50)

static func _p6_face(root:Node3D)->void:
 var eye:=_surface()
 var gill:=_surface()
 for side:float in [1.,-1.]:
  var p:=Vector3(.060,.856,side*.171)
  _eye_disk(eye,p,.059,.053,.009,side,Color("192633"))
  _eye_disk(eye,p+Vector3.BACK*.009*side,.048,.046,.009,side,Color("b41627"))
  _eye_disk(eye,p+Vector3.BACK*.017*side+Vector3(.003,.001,0),.029,.034,.006,side,Color("190e16"))
  _eye_disk(eye,p+Vector3.BACK*.024*side+Vector3(.010,.014,0),.009,.009,.003,side,Color("f7d4b4"))
  _rod(gill,[Vector3(.005,.860,side*.166),Vector3(-.027,.826,side*.180),Vector3(-.040,.779,side*.181),
   Vector3(-.017,.728,side*.178),Vector3(.033,.686,side*.171),Vector3(.074,.672,side*.154)],[.004,.007,.008,.007,.006,.0014],Color("5c3440"),7)
  _rod(gill,[Vector3(.008,.902,side*.153),Vector3(.034,.919,side*.164),Vector3(.067,.915,side*.158),
   Vector3(.100,.902,side*.149)],[.002,.006,.007,.001],Color("617788"),6)
 _finish(root,"R3InsetScarletPredatorEyes",eye,.33)
 _finish(root,"R3OperculumIncisionsAndBrow",gill,.54)

static func _p6_build(root:Node3D)->void:
 var pr:=_p6_torso()
 _body(root,6,pr)
 _tail(root,6)
 _p6_jaws(root,pr)
 _p6_fins(root)
 _p6_face(root)
 _scale_lights(root,6,pr)

static func build(root:Node3D,level:int)->void:
 if level not in [0,3,6]:return
 var shaft:=Node3D.new()
 shaft.name=["SilverCreekFish","ArcingRainbowTrout","RedfinCreekPredator"][floori(level/3.0)]
 root.add_child(shaft)
 if level==6:
  _p6_build(shaft)
  return
 var pr:=_profiles(level)
 _body(shaft,level,pr)
 _tail(shaft,level)
 _body_fins(shaft,level)
 if level>0:_mouth(shaft,level,pr)
 _features(shaft,level)
 _scale_lights(shaft,level,pr)
 if level==3:_splash(shaft)
