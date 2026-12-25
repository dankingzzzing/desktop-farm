extends RefCounted
## Hand-shaped crop silhouettes for the rows. Positions and maturity gates
## remain the garden's responsibility. All leaves are real double-sided meshes.
const Craft:=preload("res://scripts/mesh_craft.gd")
const ROOT_SCENE:=preload("res://assets/environment/crop_carrot.glb")
const HEART_SCENE:=preload("res://assets/environment/crop_cabbage.glb")
const STEP:=2.39996323
static var _seed_mesh:ArrayMesh

static func build(key:String,detailed:bool,giant:bool,stage:int) -> Array:
 var c:=Craft.new()
 match key:
  "carrot":_carrot(c,detailed,stage)
  "cabbage":_cabbage(c,detailed,stage)
  "pumpkin":_pumpkin(c,detailed,giant,stage)
  "wheat":_wheat(c,detailed,stage)
  "strawberry":_strawberry(c,detailed,giant,stage)
 var parts:=c.surfaces()
 if key=="pumpkin":
  # A taper in the plane of the soil preserves the hump and flower stages
  # while giving the adjacent walk/care lane its spare width back.
  var footprint:=Transform3D(Basis.from_scale(Vector3(.885,1.,.885)),Vector3.ZERO)
  for part:Dictionary in parts:part.transform=footprint
 return parts

static func _ray(i:float) -> Vector3:
 return Vector3(cos(i),0.,sin(i))

static func _grain(c,at:Vector3,size:Vector3,basis:Basis,label:String,color:Color) -> void:
 # The seed occupies only a few pixels even up close. A 24-triangle bevelled
 # kernel keeps the individual grain/achene pattern without sphere density.
 if _seed_mesh==null:
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in 6:
   var a:=_ray(i*TAU/6.)
   var b:=_ray((i+1)*TAU/6.)
   var verts:=[Vector3.DOWN*.50,a*.43-Vector3.UP*.24,b*.43-Vector3.UP*.24,a*.37+Vector3.UP*.22,b*.37+Vector3.UP*.22,Vector3.UP*.50]
   var normals:=[Vector3.DOWN,(a-Vector3.UP*.25).normalized(),(b-Vector3.UP*.25).normalized(),(a+Vector3.UP*.32).normalized(),(b+Vector3.UP*.32).normalized(),Vector3.UP]
   var uv:=[Vector2(.5,0.),Vector2(i/6.,.25),Vector2((i+1)/6.,.25),Vector2(i/6.,.74),Vector2((i+1)/6.,.74),Vector2(.5,1.)]
   for order:Array in [[0,2,1],[1,2,4],[1,4,3],[3,4,5]]:
    for n:int in order:
     st.set_normal(normals[n]);st.set_uv(uv[n]);st.add_vertex(verts[n])
  _seed_mesh=st.commit()
 c.add(_seed_mesh,Transform3D(basis.scaled_local(size),at),label,color)

static func _retained(c,source:PackedScene,material_key:String,color:Color,t:Transform3D=Transform3D.IDENTITY) -> void:
 # Keep the stable root shoulder / inner head of the checked-in crop assets.
 # Their heavy leaves are replaced, not stacked behind the new crown.
 var origin:=source.instantiate()
 for mesh:MeshInstance3D in origin.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh.get_surface_count()!=1:continue
  var m:=mesh.mesh.surface_get_material(0)
  if m and m.resource_name==material_key:
   c.add(mesh.mesh,t*mesh.transform,material_key,color)
 origin.free()

static func _triangle(st:SurfaceTool,verts:Array,uvs:Array,order:Array) -> void:
 var normal:Vector3=(verts[order[2]]-verts[order[0]]).cross(verts[order[1]]-verts[order[0]])
 if normal.length_squared()<1e-15:return
 normal=normal.normalized()
 for i:int in order:
  st.set_normal(normal)
  st.set_uv(uvs[i])
  st.add_vertex(verts[i])

static func _sheet_offset(axis:Vector3,wing:Vector3,length:float,width:float,lift:float,bowl:float,curl:float,teeth:int,t:float,f:float)->Vector3:
 var curve:=pow(maxf(0.,sin(PI*t)),.65)
 var edge:=1.+.12*cos(PI*t*teeth)*f*f if teeth>0 else 1.
 var radial:=axis*(sin(t*1.64)*length)
 var sag:=lift*t + bowl*sin(t*PI*.78) + curl*pow(t,5.)
 var ripple:=curve*pow(absf(f),1.6)*(width*.27 + .012*sin(t*PI*5.))
 return radial+wing*(width*f*curve*edge)+Vector3.UP*(sag+ripple)

static func _sheet_normal(axis:Vector3,wing:Vector3,length:float,width:float,lift:float,bowl:float,curl:float,teeth:int,t:float,f:float)->Vector3:
 # Evaluate cap normals just inside the degenerate leaf tip. Keep the sharp
 # silhouette and all exact vertices, but share a continuous bending normal.
 var near_t:=clampf(t,.003,.997)
 var a:=_sheet_offset(axis,wing,length,width,lift,bowl,curl,teeth,near_t-.001,f)
 var b:=_sheet_offset(axis,wing,length,width,lift,bowl,curl,teeth,near_t+.001,f)
 var u:=_sheet_offset(axis,wing,length,width,lift,bowl,curl,teeth,near_t,clampf(f-.002,-1.,1.))
 var v:=_sheet_offset(axis,wing,length,width,lift,bowl,curl,teeth,near_t,clampf(f+.002,-1.,1.))
 return (v-u).cross(b-a).normalized()

static func _sheet(c,origin:Vector3,axis:Vector3,length:float,width:float,lift:float,bowl:float,curl:float,teeth:int,detailed:bool,label:String,color:Color) -> void:
 # A leaf wide near its base can cradle a cabbage heart or read as a serrated
 # strawberry leaflet. Running UV.u across it gives the shader a real midrib.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var wing:=axis.cross(Vector3.UP).normalized()
 var segments:=8 if detailed else 4
 var columns:=4 if detailed else 2
 var rounded:=label.begins_with("MAT_Cabbage_") or label.begins_with("MAT_Produce_cabbage_")
 for row in segments:
  for col in columns:
   var vertices:Array[Vector3]=[];var uv:Array[Vector2]=[]
   var normals:Array[Vector3]=[]
   for step:Vector2i in [Vector2i(row,col),Vector2i(row+1,col),Vector2i(row+1,col+1),Vector2i(row,col+1)]:
    var t:=step.x/float(segments)
    var f:=step.y/float(columns)*2.-1.
    var curve:=pow(maxf(0.,sin(PI*t)),.65)
    var edge:=1.+.12*cos(PI*t*teeth)*f*f if teeth>0 else 1.
    var radial:=axis*(sin(t*1.64)*length)
    var sag:=lift*t + bowl*sin(t*PI*.78) + curl*pow(t,5.)
    var ripple:=curve*pow(absf(f),1.6)*(width*.27 + .012*sin(t*PI*5.))
    vertices.append(origin+radial+wing*(width*f*curve*edge)+Vector3.UP*(sag+ripple))
    uv.append(Vector2((f+1.)*.5,t))
    if rounded:normals.append(_sheet_normal(axis,wing,length,width,lift,bowl,curl,teeth,t,f))
   for order:Array in [[0,1,2],[0,2,3],[2,1,0],[3,2,0]]:
    if not rounded:
     _triangle(st,vertices,uv,order)
     continue
    var face:Vector3=(vertices[order[2]]-vertices[order[0]]).cross(vertices[order[1]]-vertices[order[0]])
    if face.length_squared()<1e-15:continue
    face=face.normalized()
    for i:int in order:
     var n:=normals[i]
     if n.is_zero_approx():n=face
     elif n.dot(face)<0.:n=-n
     st.set_normal(n);st.set_uv(uv[i]);st.add_vertex(vertices[i])
 c.add(st.commit(),Transform3D.IDENTITY,label,color)

static func _round(c,point:Callable,sides:int,bands:int,label:String,color:Color) -> void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row in bands:
  for col in sides:
   var vertices:Array[Vector3]=[];var uv:Array[Vector2]=[]
   for step:Vector2i in [Vector2i(row,col),Vector2i(row,col+1),Vector2i(row+1,col+1),Vector2i(row+1,col)]:
    var p:=Vector2(step.y/float(sides),step.x/float(bands))
    vertices.append(point.call(p.x*TAU,p.y))
    uv.append(p)
   for order:Array in [[0,1,2],[0,2,3]]:
    var n:Vector3=(vertices[order[2]]-vertices[order[0]]).cross(vertices[order[1]]-vertices[order[0]])
    if n.length_squared()<1e-15:continue
    n=n.normalized()
    # Smooth neighboring patches while preserving the continuous ridged profile.
    for i:int in order:
     var a:=uv[i].x*TAU; var t:=uv[i].y
     var h:=clampf(t,.001,.999)
     var tangent:Vector3=point.call(a+.002,h)-point.call(a-.002,h)
     var vertical:Vector3=point.call(a,minf(1.,h+.001))-point.call(a,maxf(0.,h-.001))
     # Godot front faces use clockwise order. The meridian winds from base to tip.
     var smooth:=vertical.cross(tangent).normalized()
     st.set_normal(smooth if smooth.dot(n)>.0 else n)
     st.set_uv(uv[i]);st.add_vertex(vertices[i])
 c.add(st.commit(),Transform3D.IDENTITY,label,color)

static func _carrot(c,near_view:bool,stage:int) -> void:
 var crown:=Vector3.UP*.191
 var rib:=Color("78975a")
 var dark:=Color("48764a")
 var tip:=Color("719752")
 if stage==3:
  _retained(c,ROOT_SCENE,"MAT_Produce_carrot",Color("e78143"))
  if near_view:
   # Shallow shoulder grooves remain part of the tintable root.
   for j in 5:
    var d:=_ray(.4+j*1.17)
    c.rod(crown+d*.047,crown+d*.062-Vector3.UP*.018,.0028,"MAT_Produce_carrot_scores",Color("c36b3b"),.0019,5)
 elif stage==2:
  c.rod(Vector3.UP*.108,crown,.008,"MAT_Carrot_thin_root",Color("c9ad69"),.026,10 if near_view else 6)
 else:
  # The visual shoulder sits above the bed. Continue the petiole into the
  # soil even before any orange root is visible.
  c.rod(Vector3.UP*.098,crown,.008,"MAT_Carrot_basal_collar",rib,.010,7 if near_view else 5)
 var stem_count:=(4 if stage==1 else 5 if stage==2 else 7)-int(stage==3 and not near_view)
 for i in stem_count:
  var axis:=_ray(i*STEP+.32)
  var y:=float([.26,.33,.41][stage-1]) - .024*(i%3)
  var spread:=.082+.028*(i%3)
  var end:=crown+axis*spread+Vector3.UP*y
  var mid:=crown+axis*spread*.32+Vector3.UP*y*.48
  c.rod(crown,mid,.0048,"MAT_Carrot_petiole",rib,.0036,6)
  c.rod(mid,end,.0036,"MAT_Carrot_petiole",rib,.0015,6)
  for band in (4 if near_view else 2):
   var t:=.40+(.49*band/(3. if near_view else 1.))
   var at:=crown.lerp(end,t)-axis*spread*.14*sin(PI*t)
   for side:float in [-1.,1.]:
    var fan:=axis.rotated(Vector3.UP,side*1.12)
    var length:=(.071-.036*t)*(1.+.13*sin(i))*(.86 if stage==1 else 1.)
    var root:=at+fan*length*.18+Vector3.UP*.007
    c.leaf(at,root+fan*length*.43,at+fan*length+Vector3.UP*.046,.010 if near_view else .014,"MAT_Carrot_pinna",dark,.27*side)
    if near_view and 0<band and band<3:
     var tine:=fan.rotated(Vector3.UP,side*.64)
     c.leaf(root,root+tine*.019+Vector3.UP*.02,root+tine*.027+Vector3.UP*.027,.006,"MAT_Carrot_terminal",tip)
  c.leaf(end-Vector3.UP*.026,end+axis*.022+Vector3.UP*.012,end+axis*.053+Vector3.UP*.033,.011,"MAT_Carrot_terminal",tip)

static func _cabbage(c,near_view:bool,stage:int) -> void:
 # Flat juvenile leaves rise into a bowl; an asymmetric second layer then
 # closes around the reusable heart rather than exposing a green sphere.
 var dark:=Color("668c59")
 var fresh:=Color("8ca762")
 for i in (5 if stage==1 else 6 if near_view else 5):
  var axis:=_ray(i*STEP+.61)
  var reach:=.133 if stage==1 else .206 if stage==2 else .224
  reach*=.91+.09*cos(i*1.57)
  var start:=Vector3.UP*.038+axis*.023
  c.rod(Vector3.UP*.003,start,.011,"MAT_Cabbage_petiole",dark,.007,6)
  var label:="MAT_Cabbage_open_rosette" if stage==1 else "MAT_Cabbage_wrapper"
  _sheet(c,start,axis,reach,.079 if stage==1 else .109,.008,.077,.019,4,near_view,label,dark)
  if near_view or i%2==0:
   var knee:=start+axis*reach*.51+Vector3.UP*.041
   var end:=start+axis*(reach*.88)+Vector3.UP*.069
   c.rod(start,knee,.003,"MAT_Cabbage_vein",Color("a3b47b"),.002,5)
   c.rod(knee,end,.002,"MAT_Cabbage_vein",Color("a3b47b"),.001,5)
 if stage==1:return
 if stage==3:
  _retained(c,HEART_SCENE,"MAT_Produce_cabbage",Color("99af67"),Transform3D(Basis.from_scale(Vector3(.74,.75,.74)),Vector3.UP*.028))
 else:
  c.egg(Vector3.UP*.119,Vector3(.113,.157,.113),"MAT_Cabbage_folding_core",Color("91aa66"),Basis.IDENTITY,8)
 for i in (5 if near_view else 4):
  var axis:=_ray(i*STEP+.28)
  var start:=Vector3.UP*(.081 if stage==2 else .096)+axis*(.033 if stage==2 else .067)
  _sheet(c,start,axis,.074 if stage==2 else .101,.051 if stage==2 else .083,.056 if stage==2 else .088,.029,-.021 if stage==2 else -.051,3,near_view,"MAT_Cabbage_folding_leaf" if stage==2 else "MAT_Produce_cabbage_fold",fresh)
 if stage==3:
  for i in 3:
   var axis:=_ray(i*STEP)
   _sheet(c,axis*.008+Vector3.UP*.171,axis,.049,.044,.059,.043,-.018,3,near_view,"MAT_Produce_cabbage_inner",Color("afbf7b"))

static func _blossom(c,at:Vector3,size:float,label:String,colour:Color,centre:String,near_view:bool) -> void:
 for k in 5:
  var petal:=_ray(k*TAU/5.+.28)
  _sheet(c,at,petal,size,size*.32,.009,.014,-.010,0,false,label,colour)
 c.egg(at+Vector3.UP*.009,Vector3(size*.39,.021,size*.39),centre,Color("d1a251"),Basis.IDENTITY,8 if near_view else 6)

static func _pumpkin(c,near_view:bool,giant:bool,stage:int) -> void:
 var stem:=Color("688147")
 var foliage:=Color("648852")
 var arms:=3 if stage==1 else 4
 for i in arms:
  var direction:=_ray(.95+i*STEP)
  var reach:=(.26 if stage==1 else .40)*(1.+.14*sin(i*2.3))
  var a:=Vector3.UP*.018
  var intervals:=[.20,.40,.60,.80,1.] if near_view else [.40,.77,1.]
  for seg:int in intervals.size():
   var t:float=intervals[seg]
   var jitter:=direction.rotated(Vector3.UP,.22*sin(t*PI*(1.+i*.16)))
   var p:=jitter*reach*t+Vector3.UP*(.022+.033*sin(t*PI))
   c.rod(a,p,.009-.004*t,"MAT_Pumpkin_vine",stem,.005,7 if near_view else 5)
   if (near_view and seg in [1,3,4]) or (not near_view and seg in [0,2]):
    var leaf:=direction.rotated(Vector3.UP,-.69 if (seg+i)%2 else .98)
    var foot:=p+leaf*.035+Vector3.UP*.032
    c.rod(p,foot,.005,"MAT_Pumpkin_vine",stem,.003,6)
    _sheet(c,foot,leaf,.119 if stage==1 else .154,.066 if stage==1 else .092,.025,.074,-.017,6,near_view,"MAT_Pumpkin_heart_leaf",foliage)
   a=p
 if stage<3:
  for j in (2 if stage==1 else 1):
   var start:=Vector3(.052 if j==0 else -.194,.034,.039 if j==0 else .121)
   var flower:=start+Vector3(.063,.086,.065)
   c.rod(start,flower,.007,"MAT_Squash_pumpkin_peduncle",stem,.005,7)
   _blossom(c,flower,.069,"MAT_Squash_pumpkin_blossom",Color("e6bb60"),"MAT_Pumpkin_flower_centre",near_view)
  if stage==1:return
 var is_set:=stage==2
 var r:=.090 if is_set else (.399 if giant else .245)
 var at:=Vector3(.038,r*.71+.006,.022)
 var fruit_key:="MAT_Produce_Pumpkin_set" if is_set else "MAT_Produce_Pumpkin_ribs"
 var fruit:=Color("8da05c") if is_set else Color("e59544")
 _round(c,func(a:float,t:float)->Vector3:
  var phi:=t*PI
  var lobe:=1.+.105*cos(a*10.+.3*cos(phi))+.015*sin(a*3.)
  var slice:=sin(phi)*r*lobe
  var y:=-cos(phi)*r*.73
  y-=r*.08*pow(maxf(0.,-cos(phi)),10.)
  return at+Vector3(cos(a)*slice*(1.+.06*sin(phi)),y+.007*sin(a*2.)*sin(phi),sin(a)*slice),40 if near_view else 20,14 if near_view else 8,fruit_key,fruit)
 var neck:=at+Vector3.UP*r*.655
 var joint:=neck+Vector3(-.025,.055,.018)*(0.62 if is_set else 1.)
 var tip:=neck+Vector3(-.046,.080,.036)*(0.62 if is_set else 1.)
 var collar_r:=.018 if is_set else .033 if giant else .025
 c.rod(neck,joint,collar_r,"MAT_Pumpkin_cork",Color("8c8153"),collar_r*.79,10 if near_view else 6)
 c.rod(joint,tip,collar_r*.79,"MAT_Pumpkin_cork",Color("8c8153"),collar_r*.49,10 if near_view else 6)
 if near_view and not is_set:
  var last:=joint
  for i in 12:
   var t:=i/11.
   var next:=joint+Vector3(-.107*t,.03*t+sin(t*TAU*1.13)*.023,.035*t+cos(t*TAU*1.13)*.027)
   c.rod(last,next,.0025,"MAT_Pumpkin_tendril",stem,.0018,5);last=next

static func _wheat(c,near_view:bool,stage:int) -> void:
 var stem:=Color("89a267") if stage<3 else Color("a6a267")
 var blades:=Color("8ca665") if stage<3 else Color("9aaa6b")
 var each:=[Vector2(.005,.048),Vector2(-.058,-.027),Vector2(.058,-.035)]
 for i in each.size():
  var loc:Vector2=each[i]
  var base:=Vector3(loc.x,0.,loc.y)
  var lean:=_ray(.60+.91*i)*(.062+.01*i)
  var height:=float([.62,.72,.81][stage-1])-.065*i
  var top:=base+Vector3.UP*height+lean
  var joint:=base+Vector3.UP*height*.45+lean*.39
  c.rod(base,joint,.007,"MAT_Wheat_stems",stem,.005,6)
  c.rod(joint,top,.005,"MAT_Wheat_stems",stem,.003,6)
  var blade_count:=(4 if stage==1 else 3)-int(not near_view)
  for k in blade_count:
   var ray:=_ray(STEP*k+.43*i)
   var point:=base.lerp(top,.29+.17*k)
   var raised:=.12+.026*k
   c.leaf(point,point+ray*.105+Vector3.UP*raised,point+ray*(.165-.013*k)+Vector3.UP*.075,.017-.002*k,"MAT_Wheat_flag_leaf",blades)
  if stage==1:continue
  var along:=(Vector3.UP+lean*.91).normalized()
  if stage==2:
   c.rod(top-along*.022,top+along*.107,.016,"MAT_Wheat_green_head",Color("9aac6c"),.007,9 if near_view else 6)
   var flag:=_ray(1.4*i+PI)
   c.leaf(top-along*.13,top+flag*.068-along*.047,top+flag*.113+along*.018,.023,"MAT_Wheat_flag_leaf",blades)
   continue
  var gold:=Color("ddbb65")
  var awns:=Color("ead28d")
  c.rod(top-along*.022,top+along*.169,.014,"MAT_Produce_Wheat_grain",gold,.006,8)
  for tier in (6 if near_view else 4):
   var theta:=tier*1.08+i*.41
   for side in [-1.,1.]:
    var rail:Vector3=_ray(theta)*side
    var h:=.019+tier*(.025 if near_view else .037)
    var swell:=1.-.50*pow(h/.19,1.7)
    var pocket:Vector3=top+along*h+rail*.016*swell
    _grain(c,pocket,Vector3(.030*swell,.046,.027*swell),Basis(Vector3.FORWARD,side*.36),"MAT_Produce_Wheat_grain",gold)
    if near_view or tier%2==1:
     c.rod(pocket+along*.011,pocket+along*(.069-tier*.004)+rail*.025,.0015,"MAT_Produce_Wheat_awns",awns,.0005,5)
  c.rod(top+along*.158,top+along*.230,.0016,"MAT_Produce_Wheat_awns",awns,.0005,5)

static func _strawberry(c,near_view:bool,giant:bool,stage:int) -> void:
 var stem:=Color("74894d")
 var foliage:=Color("53814b")
 var crown:=Vector3.UP*.043
 for i in (3 if stage==1 else 4):
  var ray:=_ray(i*STEP+.21)
  var tripod:=ray*(.073 if stage==1 else .106)+Vector3.UP*(.139+.022*sin(i))
  c.rod(crown,tripod,.0047,"MAT_Strawberry_petiole",stem,.0032,6)
  for k in [-1,0,1]:
   var blade:=ray.rotated(Vector3.UP,.73*k)
   _sheet(c,tripod,blade,(.106 if k==0 else .090)*(1. if stage==3 else .87),(.046 if k==0 else .038),.003,.033,-.014,7,near_view,"MAT_Strawberry_trifoliate",foliage)
   if near_view:
    c.rod(tripod,tripod+blade*.053+Vector3.UP*.023,.0014,"MAT_Strawberry_leaf_veins",Color("8ba466"),.0008,5)
 for i in (2 if stage==1 else 3):
  var d:=_ray(i*STEP+1.25)
  var arch:=d*.081+Vector3.UP*(.135+.017*i)
  var tip:=d*(.144+.012*i)* (1.12 if giant else 1.)+Vector3.UP*(.137-.013*i+(.031 if giant else 0.))
  c.rod(crown,arch,.004,"MAT_Strawberry_petiole",stem,.003,6)
  c.rod(arch,tip,.003,"MAT_Strawberry_petiole",stem,.002,6)
  if stage==1:
   _blossom(c,tip,.033,"MAT_Strawberry_flower",Color("fff2d8"),"MAT_Strawberry_flower_centre",near_view)
   continue
  var size:=.051 if stage==2 else ((.113 if giant else .074) * (1.-.11*i))
  var at:=tip-Vector3.UP*size*.67
  var angle:=(-.20+.21*i)
  var rot:=Basis(d.cross(Vector3.UP),angle)
  var label:="MAT_Produce_Strawberry_set" if stage==2 else "MAT_Produce_Strawberry_flesh"
  var skin:=Color("b4bd79") if stage==2 else Color("d45361")
  var profile:=func(a:float,t:float)->Vector3:
   var ripple:=1.+.036*cos(a*5.+t*7.)
   var radius:=pow(maxf(0.,sin(PI*t)),.71)*(.55+.61*t)*size*ripple
   return at+rot*Vector3(cos(a)*radius,(t-.49)*size*1.66,sin(a)*radius)
  _round(c,profile,24 if near_view else 12,11 if near_view else 7,label,skin)
  var cap:=profile.call(0.,.94) as Vector3
  for k in 5:
   var leaf:=_ray(k*TAU/5.)
   var radius:=size*.75
   c.leaf(cap,cap+leaf*radius*.61+Vector3.UP*.011,cap+leaf*radius-Vector3.UP*.015,.012 if giant else .009,"MAT_Strawberry_calyx",Color("648c4c"))
  if stage==3 and near_view:
   for row in 4:
    for k in 7:
     var theta:=(k+float(row%2)*.5)*TAU/7.
     var seed:=profile.call(theta,.23+.16*row) as Vector3
     seed+=rot*_ray(theta)*.0017
     _grain(c,seed,Vector3(.0048,.0085,.0036)*(1.3 if giant else 1.),rot*Basis(Vector3.UP,-theta),"MAT_Strawberry_achenes",Color("f0ca94"))
