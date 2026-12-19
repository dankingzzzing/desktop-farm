extends RefCounted
## Four fictional crops. Only geometry; garden.gd owns growth, LOD and planting.
const Craft := preload("res://scripts/mesh_craft.gd")

static func build(key: String,detailed: bool,giant: bool,stage: int) -> Array:
 var c:=Craft.new()
 match key:
  "milk_tea_tree":_tea(c,detailed,stage)
  "bread_tree":_bread(c,detailed,stage)
  "starberry":_berry(c,detailed,stage)
  "moonpumpkin":_moon(c,detailed,giant and stage==3,stage)
 return c.surfaces()

static func _rad(a: float) -> Vector3:
 return Vector3(cos(a),0.,sin(a))

# Two-sided pointed leaf with a central ridge, using just 2–3 segments at far LOD.
# Bread leaf lobes are built on a single connected surface rather than an array
# of intersecting capsules; tea and berry leaves have their own silhouettes.
static func _blade(c,start: Vector3,sweep: Vector3,rise: float,width: float,label: String,color: Color,lobed: bool,detailed: bool) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var lateral:=sweep.cross(Vector3.UP).normalized()
 var slices:=[0.,.24,.43,.66,.82,1.] if not lobed else [0.,.17,.26,.34,.47,.56,.64,.75,.83,.89,1.]
 if not detailed:slices=[0.,.36,.69,1.] if not lobed else [0.,.17,.34,.47,.64,.77,1.]
 var ribs:Array[Vector3]=[]
 for t:float in slices:
  var ridge:=start+sweep*t+Vector3.UP*rise*sin(PI*t*.85)
  var taper:=pow(maxf(0.,sin(PI*t)),.80)
  var shape:=taper
  if lobed and t>.04 and t<.96:shape*=.44+.56*pow(.5+.5*cos((t-.18)*TAU/.28),.62)
  if not lobed and detailed:shape*=.97+.03*cos(t*46.)
  ribs.append_array([ridge-lateral*width*shape-Vector3.UP*width*shape*.16,ridge,ridge+lateral*width*shape-Vector3.UP*width*shape*.16])
 for row in range(slices.size()-1):
  for j in 2:
   var a:=row*3+j
   for tri:Array in [[a,a+3,a+1],[a+1,a+3,a+4]]:
    var n:Vector3=(ribs[tri[2]]-ribs[tri[0]]).cross(ribs[tri[1]]-ribs[tri[0]])
    if n.length_squared()<1e-15:continue
    if n.y<0.:n=-n;tri.reverse()
    for side:int in [1,-1]:
     var order:=tri.duplicate()
     if side<0:order.reverse()
     for index:int in order:
      st.set_normal(n.normalized()*float(side))
      st.set_uv(Vector2(float(index%3)*.5,slices[floori(index/3.)]))
      st.add_vertex(ribs[index])
 c.add(st.commit(),Transform3D.IDENTITY,label,color)

static func _bloom(c,at: Vector3,size: float,label: String,petal: Color,heart: Color,detailed: bool,count: int=5) -> void:
 for j in count:
  var angle:=j*TAU/count
  _blade(c,at,_rad(angle)*size,size*.24,size*.26,label,petal,false,detailed)
 c.egg(at+Vector3.UP*size*.10,Vector3(size*.47,size*.29,size*.47),label+"_eye",heart,Basis.IDENTITY,8 if detailed else 6)

# One continuous solid or cup shell. Explicit expected normal keeps the underside
# front-facing after tilt, and allows a turned-in lip without a second mesh.
static func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,na: Vector3,nb: Vector3,nc: Vector3) -> void:
 var outward:=(c-a).cross(b-a)
 if outward.length_squared()<1e-16:return
 if outward.dot(na+nb+nc)<0.:
  st.set_normal(na);st.add_vertex(a)
  st.set_normal(nc);st.add_vertex(c)
  st.set_normal(nb);st.add_vertex(b)
 else:
  st.set_normal(na);st.add_vertex(a)
  st.set_normal(nb);st.add_vertex(b)
  st.set_normal(nc);st.add_vertex(c)

static func _cup_point(at: Vector3,b: Basis,p: Vector2,j: int,n: int) -> Vector3:
 var a:=TAU*j/float(n)
 return at+b*Vector3(cos(a)*p.x,p.y,sin(a)*p.x)

static func _cup(c,at: Vector3,b: Basis,ripe: bool,detailed: bool) -> void:
 var profile:Array[Vector2]
 if ripe:
  # Exterior from the rounded base up. The overhanging rim tucks inside
  # and stops just below the raised lip where the cream-colored flesh sits.
  profile=[Vector2(.002,-.082),Vector2(.066,-.078),Vector2(.079,-.058),Vector2(.098,.040),Vector2(.113,.063),Vector2(.111,.074),Vector2(.093,.069),Vector2(.081,.047)]
 else:
  profile=[Vector2(.002,-.055),Vector2(.028,-.050),Vector2(.038,-.023),Vector2(.042,.026),Vector2(.033,.048),Vector2(.004,.052)]
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 if not detailed:
  if ripe:profile.assign([profile[0],profile[2],profile[4],profile[5],profile[-1]])
  else:profile.assign([profile[0],profile[2],profile[3],profile[-1]])
 var sides:=16 if detailed else 7
 for band in range(profile.size()-1):
  var p:=profile[band]
  var q:=profile[band+1]
  var rise:=q.y-p.y
  var flare:=q.x-p.x
  for j in sides:
   var n0:=b*(_rad(TAU*j/sides)*rise-Vector3.UP*flare).normalized()
   var n1:=b*(_rad(TAU*(j+1)/sides)*rise-Vector3.UP*flare).normalized()
   var a:=_cup_point(at,b,p,j,sides)
   var e:=_cup_point(at,b,p,j+1,sides)
   var d:=_cup_point(at,b,q,j,sides)
   var f:=_cup_point(at,b,q,j+1,sides)
   _face(st,a,e,f,n0,n1,n1);_face(st,a,f,d,n0,n1,n0)
 c.add(st.commit(),Transform3D.IDENTITY,"MAT_Produce_MilkTea_cup" if ripe else "MAT_Produce_MilkTea_set",Color("b18452") if ripe else Color("8caa61"))
 if not ripe:return
 if detailed:
  c.egg(at+b*Vector3(0,.045,0),Vector3(.176,.031,.176),"MAT_Produce_MilkTea_flesh",Color("f1dca9"),b,12)
 else:
  # Distant cups retain the lighter mouth as a simple fan, not cylinders with
  # hidden caps and pearl geometry that is smaller than a screen pixel.
  var foam:=SurfaceTool.new();foam.begin(Mesh.PRIMITIVE_TRIANGLES)
  var rim:=Vector2(.087,.058)
  for j in sides:
   _face(foam,at+b.y*.058,_cup_point(at,b,rim,j,sides),_cup_point(at,b,rim,j+1,sides),b.y,b.y,b.y)
  c.add(foam.commit(),Transform3D.IDENTITY,"MAT_Produce_MilkTea_flesh",Color("f1dca9"))
  return
 for j in 6:
  var angle:=j*TAU/6.
  var point:=at+b*(_rad(angle)*lerpf(.059,.045,float(j%2))+Vector3.UP*(.058+.002*sin(j*2.4)))
  c.egg(point,Vector3(.021,.016,.021),"MAT_MilkTea_pearls",Color("775341"),b,7)

static func _tea(c,detailed: bool,stage: int) -> void:
 var branch:="MAT_Fantasy_milk_tea_tree_trunk"
 var leaf:="MAT_Fantasy_milk_tea_tree_leaf"
 var wood:=Color("866b49")
 var green:=Color("547e4e")
 var edge:=Color("719656")
 var h:float=[.79,1.0,1.22][stage-1]
 var tiers:=2 if stage==1 else 3
 var stem:=Vector3.ZERO
 for i in 4:
  var tip:=Vector3(.068*sin((i+1)*.9),h*(i+1)/4.,-.054*sin((i+1)*1.04))
  c.rod(stem,tip,.041-i*.008,branch,wood,.033-i*.008,10 if detailed else 6)
  stem=tip
 for ring in tiers:
  var tier:=float(ring)/float(tiers-1)
  var y:=h*(.49+tier*.38)
  var k:=Vector3(.053*sin(y*2.),y,-.034*sin(y*3.))
  for j in 3:
   var angle:=.28+TAU*j/3.+ring*.94
   var ray:=_rad(angle)
   var tip:=k+ray*(.222-.048*tier)+Vector3.UP*.104
   var elbow:=k.lerp(tip,.62)+Vector3.UP*.054
   c.rod(k,elbow,.018,branch,wood,.012,8 if detailed else 5);c.rod(elbow,tip,.012,branch,wood,.005,8 if detailed else 5)
   for index in (4 if detailed else 3):
    var fan:=_rad(angle+(index-1.3)*.73)
    var shoot:=elbow.lerp(tip,minf(.91,.24+index*.24))
    _blade(c,shoot,fan*(.176-.025*tier),.063 if index%2 else .087,.049,leaf+("_edge" if index==0 else ""),edge if index==0 else green,false,detailed)
   if (j+ring)%2==1 or (not detailed and j==2 and ring==1):continue
   var hook:=tip+ray*.069-Vector3.UP*(.037 if stage==1 else .083)
   c.rod(tip,hook,.006,branch,wood,.004,7 if detailed else 5)
   if stage==1:
    _bloom(c,hook,.046,"MAT_Flower_milk_tea_tree",Color("f7efce"),Color("d8b860"),detailed)
   else:
    var lean:=Basis(Vector3(ray.z,0.,-ray.x),.25)
    var mouth:=hook-Vector3.UP*(.036 if stage==3 else .027)
    # Two leaf bracts, by the attachment, not a straw through a plant crown.
    for side:float in ([-1.,1.] if detailed else [1.]):
     _blade(c,hook,_rad(angle+side*1.1)*.067,-.025,.022,leaf+"_edge",edge,false,detailed)
    _cup(c,mouth,lean,stage==3,detailed)
 for j in 4:_blade(c,stem,_rad(j*TAU/4.)*.13,.105,.040,leaf+"_edge",edge,false,detailed)

static func _loaf(c,center: Vector3,axis: Vector3,scale: float,ripe: bool,detailed: bool) -> void:
 # Wide, rounded shoulder and tapered rounded ends. Ripe scoring is pushed
 # into the actual upper crust profile, so it never floats over the bread.
 var side:=axis.cross(Vector3.UP)
 var around:=16 if detailed else 10
 var ribs:=16 if detailed else 8
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var seams:=SurfaceTool.new();seams.begin(Mesh.PRIMITIVE_TRIANGLES)
 var seam_faces:=false
 for i in ribs:
  for j in around:
   var corners:Array[Vector3]=[]
   var normals:Array[Vector3]=[]
   for sample:Vector2i in [Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j+1),Vector2i(i+1,j)]:
    var x:float=sample.x/float(ribs)*2.-1.
    var angle:=TAU*(sample.y/float(around)-.25)
    var shell:=pow(maxf(.004,1.-pow(absf(x),2.75)),.43)
    var score_f:=cos(angle)
    var ring:=cos((x+.55+.14*sin(angle))*TAU/.55)
    var cut:=maxf(0.,(score_f-.62)/.38)*pow(maxf(0.,ring),7.)*.018 if ripe else 0.
    var p:=axis*(x*.157)+Vector3.UP*(score_f*.080*shell-cut)+side*(sin(angle)*.082*shell)
    corners.append(center+p*scale)
    normals.append((axis*x*.47+Vector3.UP*score_f+side*sin(angle)).normalized())
   var middle_x:float=(float(i)+.5)/ribs*2.-1.
   var middle_a:=TAU*((j+.5)/around-.25)
   var strip:=ripe and cos(middle_a)>.73 and cos((middle_x+.55+.14*sin(middle_a))*TAU/.55)>.72
   seam_faces=seam_faces or strip
   var surface:=seams if strip else st
   _face(surface,corners[0],corners[1],corners[2],normals[0],normals[1],normals[2])
   _face(surface,corners[0],corners[2],corners[3],normals[0],normals[2],normals[3])
 c.add(st.commit(),Transform3D.IDENTITY,"MAT_Produce_Bread_roll" if ripe else "MAT_Produce_Bread_set",Color("d4a25d") if ripe else Color("aeb979"))
 if seam_faces:c.add(seams.commit(),Transform3D.IDENTITY,"MAT_Produce_Bread_scores",Color("f0d298"))

static func _bread(c,detailed: bool,stage: int) -> void:
 var wood:=Color("9b7951")
 var green:=Color("78934e")
 var sun:=Color("8fa854")
 var branch:="MAT_Fantasy_bread_tree_trunk"
 var leaf:="MAT_Fantasy_bread_tree_leaf"
 var h:float=[.58,.76,.91][stage-1]
 var fork:=Vector3(.042,h*.46,0)
 c.rod(Vector3.ZERO,Vector3(-.035,h*.20,0),.073,branch,wood,.048,10 if detailed else 7)
 c.rod(Vector3(-.035,h*.20,0),fork,.048,branch,wood,.030,9 if detailed else 6)
 for i in 4:
  var a:float=[.16,2.35,3.83,5.50][i]
  var ray:=_rad(a)
  var length:float=[.39,.35,.36,.41][i]*[.73,.90,1.][stage-1]
  var knee:=fork+ray*length*.42+Vector3.UP*(h*.40+.030*sin(i*2.))
  var tip:=fork+ray*length+Vector3.UP*(h*.37+.040*sin(i*2.+.5))
  c.rod(fork,knee,.034,branch,wood,.022,8 if detailed else 6)
  c.rod(knee,tip,.022,branch,wood,.007,8 if detailed else 6)
  for j in (4 if detailed else 3):
   var dir:=_rad(a+(j-1.4)*.88)
   var p:=knee.lerp(tip,minf(.95,.31+j*.19))
   _blade(c,p,dir*(.195+.015*cos(i*3.+j)),(.052 if j%2==0 else -.044),.105,leaf+("_sun" if j==1 else ""),sun if j==1 else green,true,detailed)
  var stalk:=tip+ray*.033-Vector3.UP*(.022 if stage==1 else .109)
  c.rod(tip,stalk,.007,branch,wood,.004,7 if detailed else 5)
  if stage==1:
   _bloom(c,stalk,.041,"MAT_Flower_bread_tree",Color("ddbd85"),Color("a78453"),detailed,4)
  else:
   _loaf(c,stalk,ray.rotated(Vector3.UP,.84),(.84+.10*cos(i*2.)) if stage==3 else .51,stage==3,detailed)

static func _lamp(c,at: Vector3,axis: Vector3,detailed: bool) -> void:
 # True five-point cross-section: plump petals meet in creases, with a
 # rounded front and gold star crowning a dark berry from any direction.
 var x:=axis.cross(Vector3.UP).normalized()
 var y:=axis.cross(x).normalized()
 var around:=20 if detailed else 10
 var rings:=[Vector2(.012,-.039),Vector2(.075,-.018),Vector2(.081,.012),Vector2(.055,.048),Vector2(.008,.056)]
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for r in range(rings.size()-1):
  for i in around:
   var pts:Array[Vector3]=[]
   var normals:Array[Vector3]=[]
   for corner:Vector2i in [Vector2i(r,i),Vector2i(r,i+1),Vector2i(r+1,i+1),Vector2i(r+1,i)]:
    var a:=corner.y*TAU/around
    var v:=x*cos(a)+y*sin(a)
    var ring:Vector2=rings[corner.x]
    var radius:=ring.x*(.72+.28*cos(5.*a))
    pts.append(at+v*radius+axis*ring.y)
    normals.append((v*.84+axis*ring.y*14.).normalized())
   _face(st,pts[0],pts[1],pts[2],normals[0],normals[1],normals[2])
   _face(st,pts[0],pts[2],pts[3],normals[0],normals[2],normals[3])
 c.add(st.commit(),Transform3D.IDENTITY,"MAT_Produce_StarBerry",Color("787dab"))
 var star:=at+axis*.056
 for i in 5:
  var a:=i*TAU/5.
  var ray:=x*cos(a)+y*sin(a)
  var cross:=axis.cross(ray)
  var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  var tip:=star+ray*.041-axis*.010
  _face(tool,star-cross*.007,tip,star+cross*.007,axis,axis,axis)
  c.add(tool.commit(),Transform3D.IDENTITY,"MAT_Produce_StarBerry_seed",Color("e6d69e"))

static func _berry(c,detailed: bool,stage: int) -> void:
 var branch:="MAT_Fantasy_starberry_trunk"
 var leaf:="MAT_Fantasy_starberry_leaf"
 var green:=Color("527c72")
 var silver:=Color("849d8e")
 var stem:=Color("706d55")
 var height:float=[.32,.40,.51][stage-1]
 for i in 5:
  var ray:=_rad(TAU*i/5.+.2)
  _blade(c,Vector3(0,.023,0),ray*.164,.087,.053,leaf,green,false,detailed)
 for i in 3:
  var ray:=_rad(i*TAU/3.+.38)
  var arch:=ray*(.075+i*.025)+Vector3.UP*(height+.023*sin(i*2.4))
  var middle:=arch*.59+Vector3.UP*.015
  var kh:=arch+ray*.113-Vector3.UP*.073
  c.rod(Vector3(0,.023,0),middle,.013,branch,stem,.009,7 if detailed else 5)
  c.rod(middle,arch,.009,branch,stem,.006,7 if detailed else 5)
  c.rod(arch,kh,.006,branch,stem,.003,7 if detailed else 5)
  for j in [-1,1]:
   var dir:=ray.rotated(Vector3.UP,j*1.0)
   _blade(c,middle.lerp(arch,.60),dir*.151,.055,.035,leaf+"_silver",silver,false,detailed)
  if stage==1:
   _bloom(c,kh,.043,"MAT_Flower_starberry",Color("c5cde3"),Color("e6d69e"),detailed,5)
  else:
   var pod:=kh-Vector3.UP*(.051 if stage==3 else .029)
   for j in 3:
    var fin:=ray.rotated(Vector3.UP,j*TAU/3.)
    _blade(c,kh,fin*(.051 if stage==3 else .043),-.027,.022,leaf+"_silver",silver,false,detailed)
   if stage==2:
    c.egg(pod,Vector3(.073,.088,.072),"MAT_Produce_StarBerry_set",Color("9eacbb"),Basis.IDENTITY,10 if detailed else 7)
   else:
    _lamp(c,pod,(ray*.85+Vector3.UP*.44).normalized(),detailed)

static func _crescent_position(t: float,a: float,size: float) -> Vector3:
 var theta:=lerpf(-1.92,1.96,t)
 var center:=Vector3(.022+sin(theta)*.206,.275-cos(theta)*.150,.025)
 var out:=Vector3(sin(theta)*.150,-cos(theta)*.206,0).normalized()
 var profile:=maxf(.010,pow(maxf(0.,sin(PI*t)),.56))*(.93+.08*sin(2.7*t))
 var ribs:=1.+.024*cos(a*5.+t*3.2)*sin(PI*t)
 return (center+(out*cos(a)*.114+Vector3.FORWARD*sin(a)*.090)*profile*ribs)*size

static func _crescent_normal(t: float,a: float,size: float) -> Vector3:
 var travel:=_crescent_position(minf(1.,t+.002),a,size)-_crescent_position(maxf(0.,t-.002),a,size)
 var arc:=_crescent_position(t,a+.01,size)-_crescent_position(t,a-.01,size)
 return arc.cross(travel).normalized()

static func _crescent(c,size: float,detailed: bool,ripe: bool) -> void:
 var row:=24 if detailed else 12
 var sides:=14 if detailed else 8
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in row:
  for j in sides:
   var t0:=i/float(row)
   var t1:=(i+1)/float(row)
   var a0:=j*TAU/sides
   var a1:=(j+1)*TAU/sides
   var p:=_crescent_position(t0,a0,size)
   var q:=_crescent_position(t0,a1,size)
   var r:=_crescent_position(t1,a1,size)
   var s:=_crescent_position(t1,a0,size)
   var np:=_crescent_normal(t0,a0,size)
   var nq:=_crescent_normal(t0,a1,size)
   var nr:=_crescent_normal(t1,a1,size)
   var ns:=_crescent_normal(t1,a0,size)
   _face(st,p,q,r,np,nq,nr);_face(st,p,r,s,np,nr,ns)
 c.add(st.commit(),Transform3D.IDENTITY,"MAT_Produce_MoonPumpkin" if ripe else "MAT_Produce_MoonPumpkin_set",Color("cfb6d2") if ripe else Color("a2ab89"))
 if not detailed or not ripe:return
 # Small pale natural freckles embedded along the sloping exterior.
 for i in 13:
  var t:=.17+.66*i/12.
  var a:=.84+sin(i*4.03)*.61
  var p:=_crescent_position(t,a,size)
  var normal:=_crescent_normal(t,a,size)
  c.egg(p,Vector3(.009,.004,.009)*size,"MAT_Produce_MoonPumpkin_freckle",Color("eee0e4"),Basis(Quaternion(Vector3.UP,normal)),6)

static func _moon(c,detailed: bool,giant: bool,stage: int) -> void:
 var vine:=Color("657e64")
 var leaf:=Color("739074")
 var tip:=Color("90a68d")
 for i in (3 if stage==1 else 4):
  var angle:=TAU*i/4.+.38
  var ray:=_rad(angle)
  var start:=Vector3.ZERO
  var length:=.273 if stage==1 else .366
  for j in 4:
   var t:float=(j+1)/4.
   var p:=ray*(length*t)+Vector3.UP*(.026+.038*sin(t*PI))+ray.rotated(Vector3.UP,1.57)*(.059*sin(t*PI))
   c.rod(start,p,.011-.001*j,"MAT_Pumpkin_vine",vine,.009-.001*j,7 if detailed else 5)
   start=p
   if j in [1,3]:
    var crown:=p+Vector3.UP*(.088-.039*float(j==3))
    c.rod(p,crown,.007,"MAT_Pumpkin_vine",vine,.004,7 if detailed else 5)
    var angle_f:float=angle+.32 if j==1 else angle-.66
    for lobe in 3:
     var sweep:=_rad(angle_f+(lobe-1)*.86)*(.165 if lobe==1 else .12)
     _blade(c,crown,sweep,.027 if lobe==1 else .013,.054,"MAT_Pumpkin_heart_leaf"+("_tip" if lobe==1 else ""),tip if lobe==1 else leaf,true,detailed)
 if stage==1:
  var flower:=Vector3(.068,.151,.026)
  c.rod(Vector3.ZERO,flower,.010,"MAT_Pumpkin_vine",vine,.006,7 if detailed else 5)
  _bloom(c,flower,.086,"MAT_Squash_moonpumpkin_blossom",Color("e5d2e5"),Color("e4ce8c"),detailed,6)
  return
 var size:=1.55 if giant else (1.0 if stage==3 else .54)
 _crescent(c,size,detailed,stage==3)
 var crown:=_crescent_position(.04,PI,size)
 var leaf_base:=crown+Vector3(-.062,.042,-.043)*size
 c.rod(crown,leaf_base,.018*size,"MAT_Pumpkin_cork",Color("8b865f"),.012*size,8 if detailed else 6)
 c.rod(leaf_base,Vector3(-.34,.055,-.14),.009,"MAT_Pumpkin_vine",vine,.006,8 if detailed else 6)
 if detailed:
  var end:=leaf_base
  for j in 10:
   var t:=j/9.
   var p:=leaf_base+Vector3(-.019-.066*t,.023*sin(t*TAU*1.1),-.040+.023*cos(t*TAU*1.1))
   c.rod(end,p,.0027,"MAT_Pumpkin_tendril",vine,.0019,5)
   end=p
