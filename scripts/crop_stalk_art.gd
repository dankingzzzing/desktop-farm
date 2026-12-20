extends RefCounted

# Original stylized stalk meshes. CC0 Quaternius / Kenney references were
# evaluated first; these forms keep separate paintable parts and matched LODs.
const STEM:=Color("69864c")
const CORN_LEAF:=Color("6b8b4e")
const TOMATO_LEAF:=Color("61844d")

static func _ribbon(c,a:Vector3,b:Vector3,d:Vector3,e:Vector3,wide:float,twist:float,serrated:bool,segments:int,key:String,color:Color) -> void:
 var tool:=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var wing:=(e-a).cross(Vector3.UP).normalized()
 if wing.is_zero_approx():wing=Vector3.RIGHT
 for j in segments:
  for side in [-1.,1.]:
   var vertices:PackedVector3Array=[]
   var uvs:PackedVector2Array=[]
   for sample:Vector2 in [Vector2(j,0.),Vector2(j,side),Vector2(j+1,side),Vector2(j+1,0.)]:
    var t:=sample.x/float(segments)
    var k:=1.-t
    var centre:=a*k*k*k+3.*b*k*k*t+3.*d*k*t*t+e*t*t*t
    var tangent:=(3.*(b-a)*k*k+6.*(d-b)*k*t+3.*(e-d)*t*t).normalized()
    var twist_wing:=wing.rotated(tangent,twist*t+.09*side)
    var shape:=pow(maxf(0.,sin(PI*t)),.77)
    var tooth:=1. if not serrated or int(sample.x)%2==0 else .78
    var asym:float=1.+side*.11*sin(t*PI*1.53)
    vertices.append(centre+twist_wing*sample.y*wide*shape*tooth*asym-Vector3.UP*absf(sample.y)*wide*shape*.32)
    uvs.append(Vector2(.5+sample.y*.5,t))
   for order in [[0,2,1],[0,3,2],[0,1,2],[0,2,3]]:
    var normal:Vector3=(vertices[order[2]]-vertices[order[0]]).cross(vertices[order[1]]-vertices[order[0]])
    if normal.length_squared()<1e-16:continue
    normal=normal.normalized()
    for q in order:
     tool.set_normal(normal)
     tool.set_uv(uvs[q])
     tool.add_vertex(vertices[q])
 c.add(tool.commit(),Transform3D.IDENTITY,key,color)

static func _tomato_at(t:float,height:float) -> Vector3:
 return Vector3(.030*sin(4.5*t),height*t,.039*t*sin(3.4*t)-.013*t)

# Discard per-segment subdivision in the distant meshes. Godot's default
# CylinderMesh includes four intermediate rings, even on 1cm petioles.
static func _tomato_rod(c,detailed:bool,a:Vector3,b:Vector3,width:float,key:String,tint:Color,taper:float,sides:int) -> void:
 if detailed:
  c.rod(a,b,width,key,tint,taper,sides)
  return
 var stem:=b-a
 if stem.length_squared()<1e-7:return
 var tube:=CylinderMesh.new()
 tube.rings=0
 tube.radial_segments=mini(sides,6)
 tube.bottom_radius=width
 tube.top_radius=taper
 tube.height=stem.length()
 c.add(tube,Transform3D(Basis(Quaternion(Vector3.UP,stem.normalized())),(a+b)*.5),key,tint)

static func _tomato_leaf(c,start:Vector3,dir:Vector3,spread:float,detailed:bool) -> void:
 var mid:=start+dir*.105*spread+Vector3.UP*.031
 var end:=start+dir*.178*spread-Vector3.UP*.021
 var n:=6 if detailed else 3
 _tomato_rod(c,detailed,start,mid,.005,"MAT_Tomato_stems",STEM,.004,6)
 _tomato_rod(c,detailed,mid,end,.004,"MAT_Tomato_stems",STEM,.002,6)
 # Petiole with real asymmetric paired serrated leaflets and terminal leaflet.
 for j in (3 if detailed else 1):
  for side in [-1.,1.]:
   var anchor:=start.lerp(mid,(.25+.34*j)+(side*.06)) if j<2 else mid.lerp(end,.38+side*.13)
   var wing:=dir.rotated(Vector3.UP,side*(1.02-j*.17))
   var length:=(.118-j*.018)*spread
   _ribbon(c,anchor,anchor+wing*length*.24+Vector3.UP*.025,anchor+wing*length*.70+Vector3.UP*.033,anchor+wing*length-Vector3.UP*.008,.033*spread*(1.-.12*j),side*.28,detailed,n,"MAT_Tomato_compound_leaves",TOMATO_LEAF)
 _ribbon(c,end-dir*.014,end+dir*.025+Vector3.UP*.019,end+dir*.058+Vector3.UP*.017,end+dir*.089-Vector3.UP*.018,.035*spread,.31,detailed,n,"MAT_Tomato_compound_leaves",TOMATO_LEAF)

static func _tomato_flower(c,tip:Vector3,heading:Vector3,detailed:bool) -> void:
 var normal:=(Vector3.DOWN*.82+heading*.57).normalized()
 var u:=normal.cross(Vector3.UP).normalized()
 var v:=normal.cross(u)
 # Star silhouette is retained at both LODs; only the inner detail thins out.
 for j in 5:
  var a:=j*TAU/5.
  var ray:=(u*cos(a)+v*sin(a))*.035
  _ribbon(c,tip,tip+ray*.29+normal*.013,tip+ray*.65,tip+ray-normal*.007,.0095,.18,false,5 if detailed else 3,"MAT_Tomato_blossom",Color("f2c958"))
 _tomato_rod(c,detailed,tip,tip+normal*.020,.009,"MAT_Tomato_blossom_heart",Color("deb04c"),.007,8 if detailed else 5)

static func _calyx(c,top:Vector3,radius:float,facing:Vector3,detailed:bool) -> void:
 for j in (5 if detailed else 3):
  var wing:=facing.rotated(Vector3.UP,j*TAU/(5. if detailed else 3.))
  _ribbon(c,top,top+wing*radius*.25+Vector3.UP*.012,top+wing*radius*.70+Vector3.UP*.008,top+wing*radius-Vector3.UP*.011,radius*.20,.22,false,6 if detailed else 3,"MAT_Tomato_calyx",Color("5e7645"))

static func tomato(c,detailed:bool,giant:bool=false,stage:int=3) -> void:
 var height:=.66 if stage==1 else (.72 if stage==2 else .77)
 var pole:=Vector3(-.058,0,.030)
 var tip:=pole+Vector3(-.022,height+.058,.017)
 _tomato_rod(c,detailed,pole-Vector3.UP*.045,tip,.014,"MAT_Tomato_stake",Color("b59a6b"),.010,7)
 for j in 7:
  var t:=float(j)/7.
  var a:=_tomato_at(t,height)
  if j==0:a.y=-.023
  _tomato_rod(c,detailed,a,_tomato_at(float(j+1)/7.,height),lerpf(.018,.005,t),"MAT_Tomato_stems",STEM,lerpf(.018,.005,t+.14),9 if detailed else 7)
 # Two crossed wraps tie the stake to the vine at actual joints.
 for loop in [0.29,0.64]:
  var twig:=_tomato_at(loop,height)
  var wire:=pole.lerp(tip,twig.y/tip.y)
  wire.y=twig.y
  var side:=((twig-wire).normalized()).cross(Vector3.UP)*.013
  var group:=[wire-side,twig+side+Vector3.UP*.007,twig-side+Vector3.UP*.002,wire+side-Vector3.UP*.006,wire-side]
  for k in 4:_tomato_rod(c,detailed,group[k],group[k+1],.0029,"MAT_Tomato_Twine",Color("c4ae83"),.0026,6)
  if detailed:_tomato_rod(c,detailed,twig+side,twig+side*2.1-Vector3.UP*.025,.0028,"MAT_Tomato_Twine",Color("c4ae83"),.0017,6)
 for j in 5:
  var turns: Array[float]=[.14,2.89,1.29,4.60,2.37]
  var forward:=Vector3(cos(turns[j]),0,sin(turns[j]))
  _tomato_leaf(c,_tomato_at(.18+.158*j,height),forward,1.02-.073*j,detailed)
 for truss in 3:
  var dirs: Array[float]=[1.43,4.17,2.07]
  var az:=dirs[truss]
  var forward:=Vector3(cos(az),0,sin(az))
  var beside:=forward.cross(Vector3.UP)
  var at:=_tomato_at(.39+.192*truss,height)
  var fork:=at+forward*(.112-.013*truss)+Vector3.UP*.027
  var end:=fork+forward*.070-Vector3.UP*.030
  _tomato_rod(c,detailed,at,fork,.008,"MAT_Tomato_stems",STEM,.005,7)
  _tomato_rod(c,detailed,fork,end,.005,"MAT_Tomato_stems",STEM,.003,7)
  var count:=1 if giant and stage==3 else (3 if truss==1 else 2)
  for fruit in count:
   var across:=(fruit-(count-1)*.5)*1.0
   var anchor:=fork.lerp(end,.28+.38*fruit)
   var junction:=anchor+beside*(across*.066)+(Vector3.UP*.017)
   var drop:=junction+forward*(.017+(fruit%2)*.012)-Vector3.UP*(.043+.017*fruit)
   if detailed:
    _tomato_rod(c,detailed,anchor,junction,.0047,"MAT_Tomato_stems",STEM,.0035,6)
    _tomato_rod(c,detailed,junction,drop,.0035,"MAT_Tomato_stems",STEM,.0025,6)
   else:_tomato_rod(c,detailed,anchor,drop,.0045,"MAT_Tomato_stems",STEM,.0026,5)
   if stage==1:
    _tomato_flower(c,drop,forward,detailed)
    continue
   if stage==2:
    _tomato_body(c,drop-Vector3.UP*.025,.033*(1.+.11*fruit),az,float(fruit),"MAT_Produce_Tomato_set",Color("88a459"),detailed)
    _calyx(c,drop,.028,forward,detailed)
    continue
   var radius:=(.076-.006*truss-.007*(fruit%2))*(1.52 if giant else 1.)
   var red:=Color("d3634c") if truss%2==1 else Color("ca4c3e")
   var center:=drop-Vector3.UP*(radius*.79)
   var key:="MAT_Produce_Tomato_"+str(truss%2)
   _tomato_body(c,center,radius,az+across*.31,high_seed(truss,fruit),key,red,detailed)
   var shoulder:=drop-Vector3.UP*.014-forward*radius*.21
   if detailed:
    c.egg(shoulder,Vector3(radius*.86,radius*.22,radius*.75),"MAT_Produce_Tomato_shoulder",Color("df7e58"),Basis.IDENTITY,8)
   else:
    _tomato_rod(c,detailed,shoulder-Vector3.UP*radius*.09,shoulder+Vector3.UP*radius*.08,radius*.37,"MAT_Produce_Tomato_shoulder",Color("df7e58"),radius*.26,6)
   _calyx(c,drop+Vector3.UP*.002,radius*.61,forward,detailed)

static func high_seed(level:int,fruit:int) -> float:
 return float(level*3+fruit)*2.31

static func _tomato_body(c,center:Vector3,radius:float,yaw:float,seed:float,key:String,tint:Color,detailed:bool) -> void:
 var tool:=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var sides:=24 if detailed else 8
 var rings:=10 if detailed else 4
 for band in rings:
  for slice in sides:
   var points:PackedVector3Array=[]
   var normals:PackedVector3Array=[]
   var coords:PackedVector2Array=[]
   for p:Vector2i in [Vector2i(slice,band),Vector2i(slice+1,band),Vector2i(slice+1,band+1),Vector2i(slice,band+1)]:
    var theta:=float(p.x)*TAU/sides+yaw
    var phi:=lerpf(.013,PI-.013,float(p.y)/rings)
    var r:float=sin(phi)*(1.+.071*cos(theta*5.+seed)*sin(phi))
    var h:=cos(phi)*.85-.075*pow(maxf(0.,cos(phi)),7.)
    var local:=Vector3(cos(theta)*r,h,sin(theta)*r)
    points.append(center+local*radius)
    normals.append(Vector3(local.x,cos(phi),local.z).normalized())
    coords.append(Vector2(float(p.x)/sides,float(p.y)/rings))
   for q in [0,3,2,0,2,1]:
    tool.set_normal(normals[q])
    tool.set_uv(coords[q])
    tool.add_vertex(points[q])
 c.add(tool.commit(),Transform3D.IDENTITY,key,tint)

# Each row reuses a rounded outward-facing cap. Its rim sits inside the
# tapered cob; the buried back of a sphere would never be visible.
static func _corn_kernel(row: int) -> ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var height:=.012+row*.0196
 var radius:=lerpf(.054,.042,height/.24)
 for band in 2:
  var width:=1.0 if band==0 else .72
  for corner in 8:
   var angle:=corner*TAU/8.
   var uv:=Vector2(cos(angle),sin(angle))
   var point:=uv*width
   var arc:=point.x*.272
   var radial:=radius+(-.0045 if band==0 else .006)
   st.set_normal(Vector3(uv.x*.85,uv.y+.05,.20 if band==0 else .96).normalized())
   st.set_uv(point*.5+Vector2(.5,.5))
   st.add_vertex(Vector3(sin(arc)*radial,height+point.y*.0105,cos(arc)*radial))
 st.set_normal(Vector3(0,.05,1).normalized())
 st.set_uv(Vector2(.5,.5))
 st.add_vertex(Vector3(0,height,radius+.009))
 for corner in 8:
  var next:=(corner+1)%8
  for index in [corner,8+corner,next,next,8+corner,8+next,16,8+next,8+corner]:
   st.add_index(index)
 return st.commit()

static func _corn_at(h:float) -> Vector3:
 return Vector3(.030*h*h,h,.018*sin(h*2.9)*h)

static func _corn_leaf(c,j:int,detailed:bool,stage:int) -> void:
 var angle:float=[.26,3.36,.82,4.04,-.77,2.48,-.15][j]
 var a:=_corn_at(.12+float(j)*.121)
 var outward:=Vector3(cos(angle),0.,sin(angle))
 var length:float=[.255,.33,.31,.32,.29,.25,.19][j]
 var lift:float=[.114,.108,.203,.193,.175,.217,.190][j]
 var curl:float=[-.016,-.042,-.005,.019,.043,.069,.103][j]
 if stage==1:lift+=.025
 var far_end:=a+outward*length+Vector3.UP*curl
 var slight_twist:=.45 if j%2==0 else -.44
 _ribbon(c,a,a+outward*.023+Vector3.UP*(lift*.56),a+outward*(length*.66)+Vector3.UP*lift,far_end,(.054 if j<4 else .040),slight_twist,false,11 if detailed else 4,"MAT_Corn_blade",CORN_LEAF)
 # Leaf sheath hugs the stalk; a short cuff makes the blades read as attached.
 var collar_top:=a+outward*.016+Vector3.UP*.028
 c.rod(a-Vector3.UP*.056,collar_top,.019-j*.0015,"MAT_Corn_stem",STEM,.016-j*.001,8 if detailed else 6)

static func _silk(c,root:Vector3,axis:Basis,index:int,young:bool,detailed:bool) -> void:
 var head:=root+axis*Vector3(0,.222 if young else .234,0.)
 var threads:=6 if detailed else 3
 var name:="MAT_Corn_fresh_silk" if young else "MAT_Corn_silk"
 var tone:=Color("dfc184") if young else Color("aa8b61")
 for j in threads:
  var a:=j*2.39996+float(index)*.8
  var drift:=Vector3(cos(a),0.,sin(a))
  var tuft:=root+axis*(Vector3.UP*.256+drift*.015)
  var falling:=root+axis*(Vector3.UP*(.270+.006*(j%3))+drift*(.024+.003*(j%4)))
  var feather:=falling+axis*(Vector3.DOWN*(.012+.012*(j%2))+drift*.015)
  c.rod(head,tuft,.0019,name,tone,.0012,5)
  c.rod(tuft,falling,.0012,name,tone,.00075,5)
  if detailed:c.rod(falling,feather,.0009,name,tone,.0005,5)

static func _tassel(c,detailed:bool,young:bool) -> void:
 var label:="MAT_Corn_tassel"
 var shade:=Color("bcab74") if young else Color("b59b62")
 var base:=_corn_at(.96)
 var top:=_corn_at(1.085)
 c.rod(base,top,.0046,label,shade,.0024,6)
 for j in (7 if detailed else 4):
  var a:=j*2.39996
  var direction:=Vector3(cos(a),0.,sin(a))
  var place:=base.lerp(top,.10+j*.091)
  var split:=place+direction*(.026+j%3*.009)+Vector3.UP*.036
  var plume:=split+direction*(.025-j%2*.008)+Vector3.UP*(.051-j%3*.009)
  c.rod(place,split,.00285,label,shade,.0015,5)
  c.rod(split,plume,.0017,label,shade,.00085,5)
  if detailed:
   for grain in (1 if j%2 else 2):
    var point:=split.lerp(plume,.39+float(grain)*.38)
    c.rod(point,point+direction*.011+Vector3.UP*.018,.0018,label,shade,.0009,5)

static func corn(c,detailed:bool,giant:bool=false,stage:int=3) -> void:
 var scale:=1.40 if giant and stage==3 else 1.
 var corn_shell:=Color("d0ac56")
 var kernel_palette:=[Color("d8b65d"),Color("e4c774"),Color("d0aa53")]
 var kernels:Array[ArrayMesh]=[]
 if detailed and stage==3:
  for j in 12:kernels.append(_corn_kernel(j))
 var stalk_height:=.76 if stage==1 else .998
 var steps:=5 if detailed else 3
 for j in steps:
  var a:=_corn_at(stalk_height*j/float(steps))
  if j==0:a.y=-.018
  var b:=_corn_at(stalk_height*(j+1)/float(steps))
  c.rod(a,b,lerpf(.025,.009,j/float(steps)),"MAT_Corn_stem",STEM,lerpf(.025,.009,(j+1)/float(steps)),10 if detailed else 6)
 # Modest brace roots, hidden ends below the visible furrow.
 for j in (4 if detailed else 2):
  var angle:=j*TAU/4.+.18
  var dir:=Vector3(cos(angle),0,sin(angle))
  var joint:=dir*.034+Vector3.UP*.023
  c.rod(_corn_at(.055),joint,.007,"MAT_Corn_stem",STEM,.004,6)
  c.rod(joint,dir*.066-Vector3.UP*.016,.004,"MAT_Corn_stem",STEM,.0019,6)
 for j in (5 if stage==1 else 7):_corn_leaf(c,j,detailed,stage)
 if stage==1:return
 for ear_index in 2:
  var side:=-1. if ear_index==0 else 1.
  var h:=.415+ear_index*.24
  var shank:=_corn_at(h-.028)
  var origin:=Vector3(side*(.081+.014*(scale-1.)),h,(.025 if ear_index==0 else -.029))
  var out:=Vector3.FORWARD.rotated(Vector3.UP,side*.106)
  var axis:=Basis(Vector3.UP,side*.106)*Basis(Vector3.FORWARD,side*.29).scaled_local(Vector3.ONE*scale)
  c.rod(shank,origin,.014,"MAT_Corn_stem",STEM,.011,8)
  if stage==2:
   c.rod(origin,origin+axis*Vector3.UP*.232,.043,"MAT_Corn_closed_ear",Color("74864d"),.011,10)
   for face in [-1.,1.]:
    var root:=origin+axis*Vector3(0,.008,face*.017)
    var bulge:=origin+axis*Vector3(.023*side,.077,face*.054)
    var fold:=origin+axis*Vector3(.009*side,.165,face*.048)
    var point:=origin+axis*Vector3(0,.239,face*.009)
    _ribbon(c,root,bulge,fold,point,.025,.29*face,false,9 if detailed else 4,"MAT_Corn_young_husk",Color("91a263"))
  else:
   var shell:=0. if detailed else .007
   c.rod(origin,origin+axis*Vector3.UP*.24,(.054+shell)*scale,"MAT_Produce_Corn_cob",corn_shell,(.042+shell)*scale,12 if detailed else 8)
   for row in kernels.size():
    for column in 12:
     # Only the front slit exposes rows; do not render hidden back grains.
     var a:=column*TAU/12.+float(row%2)*.039
     if cos(a)<(.08 if row%2==1 else -.19):continue
     var shade:=(column+row)%3
     c.add(kernels[row],Transform3D(axis*Basis(Vector3.UP,a),origin),"MAT_Produce_Corn_kernels_"+str(shade),kernel_palette[shade])
   # Three pliant wrapper leaves hold the bottom and sides of each ear,
   # leaving a narrow forward window to see kernels from the picking aisle.
   for wrap:float in [-1.19,1.19,PI]:
    var ring:=out.rotated(Vector3.UP,wrap)
    var at:=origin+axis*(Vector3.UP*.005+ring*.031)
    var bulge:=origin+axis*(Vector3.UP*.058+ring*.072)
    var roll:=origin+axis*(Vector3.UP*.131+ring*.067)
    var end:=origin+axis*(Vector3.UP*(.206 if wrap<PI else .247)+ring*.039)+Vector3(side*.032,.003,0.)
    _ribbon(c,at,bulge,roll,end,.033,.24*side,false,9 if detailed else 4,"MAT_Corn_husk",Color("9aa265"))
  _silk(c,origin,axis,ear_index,stage==2,detailed)
 _tassel(c,detailed,stage==2)
