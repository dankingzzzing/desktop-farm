extends RefCounted

# x, the two outline edges, and the top half-depth of the game mesh.
const PROFILES: Array=[
 [[-.42,-.123,.113,.048],[-.36,-.128,.113,.050],[-.24,-.129,.108,.049],[-.205,-.129,.104,.048],[-.191,-.124,.075,.047],[-.157,-.128,.096,.048],[-.130,-.136,.129,.051],[.15,-.136,.129,.051],[.233,-.135,.132,.050],[.252,-.105,.133,.049],[.279,-.096,.133,.049],[.309,-.137,.135,.049],[.391,-.133,.135,.048],[.485,-.097,.096,.038],[.659,-.001,.001,.002]],
 [[-.42,-.142,.142,.059],[-.33,-.143,.143,.059],[.605,-.151,.151,.059],[.720,-.151,.151,.059],[.980,-.001,.001,.002]],
 [[-.42,-.173,.173,.064],[-.360,-.157,.157,.064],[.667,-.181,.181,.064],[.771,-.181,.181,.064],[1.078,-.001,.001,.002]]
]
const EDGE_BANDS: Array=[-1.,-.81,-.64,-.52,-.43,-.32,-.23,-.13,0.,.13,.23,.32,.43,.52,.64,.81,1.]
const GUARDS: Array=[
 [[.255,.011,.042,.043],[.233,.012,.055,.061],[.123,0.,.044,.055],[0.,0.,.047,.058]],
 [[.310,.067,.039,.041],[.285,.034,.071,.067],[.200,.011,.045,.066],[.096,.003,.038,.070],[0.,.006,.056,.076]],
 [[.346,.084,.033,.047],[.318,.050,.084,.072],[.238,.024,.061,.066],[.117,.001,.044,.073],[0.,.008,.062,.084]]
]

static func blade(stage: int,part: int=0) -> ArrayMesh:
 var profile: Array=PROFILES[stage]
 var rings: Array=[]
 var widths: int=EDGE_BANDS.size()
 var sides:=widths*2-2
 var end: float=profile[-1][0]
 for i in range(profile.size()-1):
  var divisions:=2 if stage==0 else maxi(2,ceili((float(profile[i+1][0])-float(profile[i][0]))/.041))
  for j in divisions:
   rings.append(_ring(profile[i],profile[i+1],float(j)/divisions,stage,end,sides))
 rings.append(_ring(profile[-1],profile[-1],0.,stage,end,sides))
 var midpoint:=floori(float(rings.size())*.50)
 var first:=midpoint+1 if part==2 else 0
 var last:=midpoint-1 if part==1 else rings.size()-1
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(first,last):
  for j in sides:
   var k: int=(j+1)%sides
   var a: Array=rings[i][j]
   var b: Array=rings[i+1][j]
   var c: Array=rings[i+1][k]
   var d: Array=rings[i][k]
   var n:=Vector3(0.,1. if j<widths-1 else -1.,0.)
   _tri(st,a,b,c,n)
   _tri(st,a,c,d,n)
 for i in [first,last]:
  var center: Vector3=(rings[i][0][0]+rings[i][widths-1][0])*.5
  for j in sides:
   _tri(st,[center,Color("727a7e")],rings[i][j],rings[i][(j+1)%sides],Vector3.LEFT if i==first else Vector3.RIGHT)
 st.index()
 return st.commit()

static func _ring(a: Array,b: Array,t: float,stage: int,tip: float,sides: int) -> Array:
 var x:=lerpf(a[0],b[0],t)
 var u:=clampf(inverse_lerp(-.42,tip,x),0.,1.)
 var neg:=lerpf(a[1],b[1],t)
 var pos:=lerpf(a[2],b[2],t)
 var depth:=lerpf(a[3],b[3],t)
 var r: Array=[]
 var base: Array=[Color("79716c"),Color("a4afbf"),Color("b5c0d1")]
 for j in sides:
  var idx: int=j if j<EDGE_BANDS.size() else sides-j
  var z: float=EDGE_BANDS[idx]
  var skirt:=absf(z)
  var sign_y:=1. if j<EDGE_BANDS.size() else -1.
  var v:=lerpf(neg,pos,.5+.5*z)
  var facet:=lerpf(1.,.68,minf(skirt/.63,1.))
  var unit:=lerpf(facet,.042,clampf((skirt-.63)/.37,0.,1.))
  var carve:=0.
  var mouth:=0.
  if stage==1:
   var round_end:=minf(inverse_lerp(.035,.075,u),inverse_lerp(.808,.768,u))
   var groove:=sqrt(maxf(0.,1.-pow(1.-clampf(round_end,0.,1.),2.)))
   if groove>.001:
    carve=(1.-smoothstep(.068*groove,.18*groove,skirt))*groove
    mouth=(1.-smoothstep(.14*groove,.202*groove,skirt))*groove
   unit-=carve*.41
  if stage==0 and skirt<.95:
   unit*=.98+.064*sin(x*31.+z*5.4)+.031*cos(x*45.-z*4.1)
  var col: Color=base[stage]
  if z>.00:col=col.darkened(.12)
  if stage==0:
   var corrosion:=sin(x*34.+z*3.2)+.63*sin(x*58.-z*8.5)+.36*cos(x*104.+z*12.)
   col=col.lerp(Color("a7582d"),smoothstep(.56,1.29,corrosion)*.82)
   var scar:=absf(z-(x-.08)*3.3+.15)
   col=col.lerp(Color("4a413b"),(1.-smoothstep(.025,.15,scar))*.47)
  col=col.lerp(Color("e0e8ee"),smoothstep(.60,1.,skirt)*(.46 if stage==0 else .74))
  col=col.lerp(Color("26303e"),maxf(mouth*.86,carve*.91))
  r.append([Vector3(x,depth*unit*sign_y,v),col])
 return r

static func _tri(st: SurfaceTool,a: Array,b: Array,c: Array,out: Vector3) -> void:
 var ca: Vector3=c[0]-a[0]
 var ba: Vector3=b[0]-a[0]
 var n:=ca.cross(ba).normalized()
 if n.length_squared()<.01:return
 var seq: Array=[a,b,c]
 if n.dot(out)<0.:
  n=-n
  seq=[a,c,b]
 for p in seq:
  st.set_color(p[1])
  st.set_normal(n)
  st.add_vertex(p[0])

static func _guard(parent: Node3D,stage: int) -> void:
 var positive: Array=GUARDS[stage]
 var shape: Array=[]
 for i in range(positive.size()-1):
  var a: Array=positive[i]
  shape.append([-float(a[0]),a[1],a[2],a[3]])
 for i in range(positive.size()-1,-1,-1):shape.append(positive[i])
 var rings: Array=[]
 var neutral:=Color("796c61") if stage==0 else Color("596574")
 for row in shape:
  var loop: Array=[]
  for j in 8:
   var phi:=TAU*float(j)/8.+PI/8.
   var x: float=-.424+float(row[1])+float(row[2])*cos(phi)
   var y: float=float(row[3])*sin(phi)
   var gold: bool=stage==2 and j in [0,3,4,7]
   var shade:=neutral.lerp(Color("a9b1bd"),.30 if j in [0,3,4,7] else .06)
   if stage==0:shade=shade.lerp(Color("8a5235"),.24+.20*sin(x*44.+float(j)*2.))
   if gold:shade=Color("d8aa58") if j in [0,7] else Color("ab7736")
   loop.append([Vector3(x,y,float(row[0])),shade])
  rings.append(loop)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(rings.size()-1):
  for j in 8:
   var k: int=(j+1)%8
   var phi:=TAU*(float(j)+.5)/8.+PI/8.
   var normal:=Vector3(cos(phi),sin(phi),0.)
   _tri(st,rings[i][j],rings[i+1][j],rings[i+1][k],normal)
   _tri(st,rings[i][j],rings[i+1][k],rings[i][k],normal)
 for i in [0,rings.size()-1]:
  var row: Array=shape[i]
  var center: Array=[Vector3(-.424+float(row[1]),0.,float(row[0])),neutral]
  for j in 8:
   _tri(st,center,rings[i][j],rings[i][(j+1)%8],Vector3.FORWARD if i==0 else Vector3.BACK)
 st.index()
 var mesh:=MeshInstance3D.new()
 mesh.name="ForgedGuard"
 mesh.mesh=st.commit()
 var material:=StandardMaterial3D.new()
 material.vertex_color_use_as_albedo=true
 material.vertex_color_is_srgb=true
 material.metallic=.59
 material.roughness=.43
 mesh.material_override=material
 parent.add_child(mesh)

static func _wrap(parent: Node3D,left: float,right: float,stage: int) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings: Array=[]
 var swatch:=Color("b58b63") if stage==0 else Color("78432c")
 var span:=96
 var turns: float=[1.04,4.4,3.45,-3.45][stage]
 var radius: float=[.074,.064,.066,.070][stage]
 var ribbon: float=[.029,.045,.023,.019][stage]
 for i in range(span+1):
  var u:=float(i)/span
  var theta:=TAU*turns*u
  var radial:=Vector3(0.,cos(theta),sin(theta))
  var roll: Array=[]
  for j in 6:
   var phi:=TAU*float(j)/6.
   var vertex:=Vector3(lerpf(left,right,u)+cos(phi)*ribbon,0.,0.)+radial*(radius+sin(phi)*.0055)
   roll.append([vertex,swatch.lightened(.06 if j in [1,2] else 0.)])
  rings.append(roll)
 for i in span:
  for j in 6:
   var k: int=(j+1)%6
   var a: Array=rings[i][j]
   var b: Array=rings[i+1][j]
   var c: Array=rings[i+1][k]
   var d: Array=rings[i][k]
   var th:=TAU*turns*float(i)/span
   var phi:=TAU*(float(j)+.5)/6.
   var n:=Vector3(cos(phi),cos(th)*sin(phi),sin(th)*sin(phi))
   _tri(st,a,b,c,n)
   _tri(st,a,c,d,n)
 for i in [0,span]:
  var th:=TAU*turns*float(i)/span
  var pos:=Vector3(left if i==0 else right,radius*cos(th),radius*sin(th))
  var n:=Vector3(-.02,sin(th),-cos(th))
  for j in 6:
   _tri(st,[pos,swatch],rings[i][j],rings[i][(j+1)%6],n if i==0 else -n)
 st.index()
 var leather:=MeshInstance3D.new()
 leather.name="SpiralLeather"
 leather.mesh=st.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=.69
 leather.material_override=mat
 parent.add_child(leather)

static func _facets(parent: Node3D,label: String,profile: Array,swatch: Color,metal: float, sides: int=8) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(profile.size()-1):
  for j in sides:
   var a:=TAU*(float(j)+.5)/float(sides)
   var b:=TAU*(float(j)+1.5)/float(sides)
   var mid:=(a+b)*.5
   var shade:=swatch.lightened(.06+.12*maxf(0.,sin(mid))).darkened(.15*maxf(0.,-cos(mid)))
   var points: Array=[]
   for item in [[profile[i],a],[profile[i+1],a],[profile[i+1],b],[profile[i],b]]:
    var row: Array=item[0]
    var phi: float=item[1]
    points.append([Vector3(row[0],cos(phi)*float(row[1]),sin(phi)*float(row[1])),shade])
   var n:=Vector3(0.,cos(mid),sin(mid))
   _tri(st,points[0],points[1],points[2],n)
   _tri(st,points[0],points[2],points[3],n)
 st.index()
 _mount(st,parent,label,metal,.39)

static func _mount(st: SurfaceTool,parent: Node3D,label: String,metal: float,rough: float,glow: bool=false) -> void:
 var mesh:=MeshInstance3D.new()
 mesh.name=label
 mesh.mesh=st.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.metallic=metal
 mat.roughness=rough
 if glow:
  mat.emission_enabled=true
  mat.emission=Color("2ac8e6")
  mat.emission_energy_multiplier=.16
 mesh.material_override=mat
 parent.add_child(mesh)

static func _badge(parent: Node3D,stage: int) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var faceted:=stage==2
 var sides:=4 if faceted else 10
 for side in [-1.,1.]:
  var n:=Vector3(0.,side,0.)
  var height:=.091 if faceted else .074
  var loops: Array=[]
  for layer in range(3):
   var ring: Array=[]
   for j in sides:
    var a:=TAU*float(j)/float(sides)
    var r: float=[.095,.071,.047][layer] if faceted else [.037,.031,.024][layer]
    var y: float=[height,height+.011,height+.021][layer]
    ring.append(Vector3(-.416+cos(a)*r,side*y,sin(a)*r*(.82 if faceted else 1.)))
   loops.append(ring)
  for j in sides:
   var k: int=(j+1)%sides
   var gold:=Color("d7a14d").lerp(Color("ffe0a2"),.14 if j%2==0 else .54)
   var fill:=Color("36bbd3").lerp(Color("ccfbff"),float(j%4)*.22) if faceted else gold
   for i in 2:
    var c:=gold if i==0 else fill
    _tri(st,[loops[i][j],c],[loops[i+1][j],c],[loops[i+1][k],c],n)
    _tri(st,[loops[i][j],c],[loops[i+1][k],c],[loops[i][k],c],n)
   _tri(st,[Vector3(-.416,side*(height+.032),0.),fill.lightened(.10)],[loops[2][j],fill],[loops[2][k],fill],n)
 st.index()
 _mount(st,parent,"AquamarineSetting" if faceted else "BrassRivet",.35,.27)

static func _rune_stroke(st: SurfaceTool,a: Vector2,b: Vector2,w0: float,w1: float,side: float,color: Color,lift: float) -> void:
 var perpendicular:=(b-a).orthogonal().normalized()
 var arr: Array=[]
 for p in [a+perpendicular*w0,b+perpendicular*w1,b-perpendicular*w1,a-perpendicular*w0]:
  var height:=.064*(1.-.32*absf(p.y)/(.158*.63))+lift
  arr.append([Vector3(p.x,side*height,p.y),color])
 var n:=Vector3(0.,side,0.)
 _tri(st,arr[0],arr[1],arr[2],n)
 _tri(st,arr[0],arr[2],arr[3],n)

static func inlay(parent: Node3D) -> void:
 # Make the inlay from narrow ribbons that follow the blade's actual facets.
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side in [-1.,1.]:
  var strokes: Array=[
   [Vector2(-.318,0),Vector2(-.215,0),.010,.010],
   [Vector2(-.219,0),Vector2(-.137,-.055),.011,.010],
   [Vector2(-.137,-.055),Vector2(-.042,0),.010,.011],
   [Vector2(-.042,0),Vector2(-.137,.055),.011,.010],
   [Vector2(-.137,.055),Vector2(-.219,0),.010,.011],
   [Vector2(-.045,0),Vector2(.135,0),.011,.008],
   [Vector2(.135,0),Vector2(.370,0),.008,.001]]
  for z in [-1.,1.]:
   strokes.append([Vector2(-.293,z*.063),Vector2(-.224,z*.063),.005,.007])
   strokes.append([Vector2(-.224,z*.063),Vector2(-.196,z*.075),.007,.003])
   strokes.append([Vector2(-.083,z*.077),Vector2(-.026,z*.052),.006,.002])
  for seg in strokes:
   _rune_stroke(st,seg[0],seg[1],seg[2]*1.50,seg[3]*1.50,side,Color("133f50"),.0056)
   _rune_stroke(st,seg[0],seg[1],seg[2]*.66,seg[3]*.66,side,Color("50cfdf"),.0064)
 st.index()
 _mount(st,parent,"CyanInlay",.23,.31,true)

static func fittings(parent: Node3D,stage: int) -> void:
 var first_grip_part:=parent.get_child_count()
 var gb:=preload("res://scripts/mesh_craft.gd").new()
 var left:=-.950
 var wood:=Color("77502e")
 if stage==0:
  gb.rod(Vector3(left,0.,0.),Vector3(-.440,0.,0.),.071,"Wood",wood,.064,10)
  for i in 16:
   var a:=TAU*float(i)/16.
   var v:=Vector3(0.,cos(a),sin(a))
   var grain:=Color("664427") if i%3==0 else Color("97653c")
   gb.rod(Vector3(left+.014+float(i%4)*.021,0.,0.)+v*.070,Vector3(-.445-float(i%5)*.024,0.,0.)+v*.064,.0035,"Grain%d"%(i%3),grain,.0013,4)
  _wrap(parent,-.744,-.575,0)
 else:
  gb.rod(Vector3(left,0.,0.),Vector3(-.444,0.,0.),.061,"LeatherCore",Color("4b291e"),.064,12)
  _wrap(parent,left+.021,-.491,stage)
  if stage==2:
   _wrap(parent,left+.043,-.512,3)
   _facets(parent,"BrassFerrule",[[left-.016,0.],[left-.013,.069],[left+.006,.074],[left+.025,.071],[left+.029,0.]],Color("bd8745"),.65,12)
 gb.mount(parent)
 _facets(parent,"FacetedPommel",[[left-.183,0.],[left-.181,.061],[left-.139,.092],[left-.070,.111],[left-.027,.074],[left,0.]],Color("6c625a") if stage==0 else Color("8b96a8"),.55)
 # Match the former grip/blade ratio without moving the guard, gem, or blade.
 var axial_scale: float=[.69,.59,.60][stage]
 var grip_root:=-.444
 for part in range(first_grip_part,parent.get_child_count()):
  var grip_mesh:=parent.get_child(part) as MeshInstance3D
  grip_mesh.scale.x*=axial_scale
  grip_mesh.position.x=grip_root+(grip_mesh.position.x-grip_root)*axial_scale
 _guard(parent,stage)
 if stage>0:_badge(parent,stage)
