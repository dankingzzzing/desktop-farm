
extends RefCounted
## Two concept-faithful mint spirits. +X up, front normal midway between +Y and +Z.
const FACE:=.59
const FRONT:=Vector3(0.,.8309416,.5563610)
const SIDE:=Vector3(0.,-.5563610,.8309416)
const Craft=preload("res://scripts/mesh_craft.gd")
const UPPER:=Color("8fdaaf")
const WAIST:=Color("67be97")
const TAIL:=Color("559d83")
const BLACK:=Color("111e1d")

static func build(parent: Node3D,center: Vector3,size: float,phase: float,holding: bool=false) -> Node3D:
 var g:=Node3D.new()
 g.name="PumpkinGhostA" if holding else ("PumpkinGhostB" if not parent.has_node("PumpkinGhostB") else "PumpkinGhostBSatellite")
 parent.add_child(g)
 g.position=center
 g.scale=Vector3.ONE*size
 _mount(g,"SculptedMintGhost",_body(holding),_mint())
 _face(g,holding,phase)
 for d: float in [-1.,1.]:
  var key:="RaiseArmLeft" if d<0 else "RaiseArmRight"
  if holding:
   _mount(g,key,_arm_a(d),_mint())
  else:
   _mount(g,"FlutterFinLeft" if d<0 else "FlutterFinRight",_arm_b(d),_mint())
 if not g.is_inside_tree():return g
 var base:=.94+fposmod(phase,3.)*.22
 if holding:
  var t:=g.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
  t.tween_property(g,"position",center+Vector3(.018,.034,.009),base).from(center)
  t.tween_property(g,"position",center,base)
 else:
  var direction:=1. if sin(phase*1.91)>.0 else -1.
  var initial:=center+Vector3(.008*sin(phase),.008*cos(phase),.0)
  g.position=initial
  var t:=g.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
  var rise:=initial+Vector3(.019*direction,.044,.015*direction)
  t.tween_property(g,"position",rise,base).from(initial)
  t.parallel().tween_property(g,"rotation:x",direction*.144,base).from(-direction*.095)
  t.parallel().tween_property(g,"rotation:y",direction*.123,base).from(-direction*.110)
  t.tween_property(g,"position",initial,base)
  t.parallel().tween_property(g,"rotation:x",-direction*.095,base)
  t.parallel().tween_property(g,"rotation:y",-direction*.110,base)
 return g

static func _v(x: float,n: float,s: float) -> Vector3:
 return Vector3.RIGHT*x + FRONT*n + SIDE*s

static func _mint() -> StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=Color.WHITE
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 m.roughness=.82
 m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 m.emission_enabled=true
 m.emission=Color("579d7a")
 m.emission_energy_multiplier=.12
 return m

static func _body(big: bool) -> ArrayMesh:
 # Each ring gives axial height, frontal depth, lateral width and lateral sweep.
 # The middle has shoulders and belly, not a taper straight down from the eyes.
 var table:Array=[
  [-.360,.018,.020,.123],[-.345,.045,.060,.092],[-.310,.063,.099,.059],
  [-.263,.083,.114,.030],[-.217,.103,.139,.012],[-.169,.119,.158,-.007],
  [-.108,.134,.177,-.013],[-.052,.152,.197,-.012],[.009,.163,.204,-.008],
  [.070,.173,.201,-.003],[.115,.169,.184,.002],[.158,.144,.154,.004],
  [.188,.108,.117,.003],[.209,.062,.063,.002],[.219,.003,.003,.0]
 ] if big else [
  [-.188,.003,.003,.204],[-.203,.011,.012,.189],[-.217,.018,.019,.168],[-.224,.023,.025,.145],[-.219,.032,.034,.120],[-.202,.044,.047,.098],[-.181,.056,.064,.078],
  [-.150,.059,.081,.056],[-.110,.075,.100,.030],[-.058,.089,.121,.001],
  [-.004,.112,.141,-.011],[.052,.131,.160,-.006],[.100,.124,.149,.000],
  [.140,.101,.127,.005],[.172,.070,.092,.006],[.193,.036,.043,.005],[.200,.003,.003,.005]
 ]
 var rings:Array[PackedVector3Array]=[]
 var colors:Array[PackedColorArray]=[]
 var sides:=18
 for ring_index in table.size():
  var row: Array=table[ring_index]
  var ring:=PackedVector3Array()
  var swatches:=PackedColorArray()
  var x:float=row[0]
  var n:float=row[1]
  var lateral:float=row[2]
  var curl:float=row[3]
  var radial_side:=SIDE
  var radial_front:=FRONT
  if not big and ring_index<8:
   var ahead: Array=table[mini(table.size()-1,ring_index+1)]
   var behind: Array=table[maxi(0,ring_index-1)]
   var tangent:=(_v(float(ahead[0]),.0,float(ahead[3]))-_v(float(behind[0]),.0,float(behind[3]))).normalized()
   var local_side:=tangent.cross(FRONT).normalized()
   radial_side=SIDE.lerp(local_side,1.-smoothstep(3.,8.,float(ring_index))).normalized()
   radial_front=FRONT
  for j in sides:
   var a:=TAU*float(j)/sides
   var taper:=1.-smoothstep(-.29 if big else -.19,.045,x)
   var depth_shift:=.061*taper-.010
   var fine:=1.+.021*cos(a*3.+x*24.)
   ring.append(_v(x,depth_shift,curl)+radial_front*cos(a)*n*fine+radial_side*sin(a)*lateral*fine)
   var up:=smoothstep(-.28,.18,x)
   var tone:=TAIL.lerp(WAIST,smoothstep(.02,.58,up)).lerp(UPPER,smoothstep(.35,1.,up)*(.69+.18*cos(a)))
   tone=tone.lerp(tone.darkened(.15),smoothstep(.02,.88,-cos(a)))
   swatches.append(tone)
  rings.append(ring)
  colors.append(swatches)
 return _loft(rings,colors,sides)

static func _arm_a(side: float) -> ArrayMesh:
 # Round, lifted shoulders following a C-shaped sweep. Tips tuck under the lid.
 var points:Array[Vector3]=[
  _v(.064,.005,side*.134),_v(.077,.012,side*.170),_v(.101,.022,side*.195),
  _v(.128,.025,side*.211),_v(.156,.018,side*.217),_v(.190,.012,side*.213),
  _v(.222,.010,side*.197),_v(.244,.021,side*.176),_v(.254,.027,side*.164)
 ]
 var radii:Array[float]=[.045,.058,.062,.060,.055,.051,.047,.035,.004]
 return _curved(points,radii)

static func _arm_b(side: float) -> ArrayMesh:
 var points:Array[Vector3]=[
  _v(.016,.005,side*.106),_v(.010,.010,side*.141),_v(-.005,.018,side*.175),
  _v(-.013,.029,side*.198),_v(-.008,.038,side*.214),_v(.002,.043,side*.226),_v(.014,.046,side*.232),_v(.023,.046,side*.234),_v(.029,.046,side*.233)
 ]
 var radii:Array[float]=[.035,.047,.044,.036,.030,.025,.019,.012,.002]
 return _curved(points,radii)

static func _curved(points: Array[Vector3],radii: Array[float]) -> ArrayMesh:
 var rings:Array[PackedVector3Array]=[]
 var colors:Array[PackedColorArray]=[]
 var sides:=12
 for j in points.size():
  var ring:=PackedVector3Array()
  var palette:=PackedColorArray()
  var axis:=(points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]).normalized()
  var across:=axis.cross(FRONT).normalized()
  var face:=across.cross(axis).normalized()
  for i in sides:
   var t:=TAU*float(i)/sides
   ring.append(points[j]+(face*cos(t)+across*sin(t))*radii[j])
   palette.append(WAIST.lerp(UPPER,.41+.36*cos(t)))
  rings.append(ring)
  colors.append(palette)
 return _loft(rings,colors,sides)

static func _loft(rings: Array[PackedVector3Array], colors: Array[PackedColorArray],sides: int) -> ArrayMesh:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(0)
 for i in range(rings.size()-1):
  var center:=Vector3.ZERO
  for p in rings[i]:center+=p
  center/=sides
  for j in sides:
   var k:=(j+1)%sides
   var a:=rings[i][j]
   var b:=rings[i+1][j]
   var c:=rings[i+1][k]
   var d:=rings[i][k]
   var outward:=(a+d)*.5-center
   _emit(st,a,b,c,colors[i][j],colors[i+1][j],colors[i+1][k],outward)
   _emit(st,a,c,d,colors[i][j],colors[i+1][k],colors[i][k],outward)
 for edge in [0,rings.size()-1]:
  var rim:=rings[edge]
  var center:=Vector3.ZERO
  for p in rim:center+=p
  center/=sides
  var compare:=rings[1] if edge==0 else rings[rings.size()-2]
  var toward:=(rim[0]-compare[0]).normalized()
  for j in sides:
   var k:=(j+1)%sides
   _emit(st,center,rim[j],rim[k],colors[edge][j],colors[edge][j],colors[edge][k],toward)
 st.index()
 st.generate_normals()
 return st.commit()

static func _emit(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,ca: Color,cb: Color,cc: Color,outward: Vector3) -> void:
 if (c-a).cross(b-a).dot(outward)>0.:
  st.set_color(ca);st.add_vertex(a)
  st.set_color(cb);st.add_vertex(b)
  st.set_color(cc);st.add_vertex(c)
 else:
  st.set_color(ca);st.add_vertex(a)
  st.set_color(cc);st.add_vertex(c)
  st.set_color(cb);st.add_vertex(b)

static func _face(g: Node3D,big: bool,phase: float) -> void:
 var c:=Craft.new()
 var orient:=Basis(Vector3.RIGHT,FACE)
 if big:
  for d: float in [-1.,1.]:
   c.egg(_v(.108,.153,d*.071),Vector3(.088,.026,.059),"LongBlackOvalEyes",BLACK,orient,13)
  c.egg(_v(.011,.166,-.005),Vector3(.072,.033,.080),"OpenBlackOMouth",BLACK,orient,14)
 else:
  for d: float in [-1.,1.]:
   var tilt:=Basis(FRONT,d*.14)
   c.egg(_v(.083,.111,d*.056),Vector3(.054,.023,.046),"MischiefOvalEyes",BLACK,tilt*orient,11)
  _smile(g,.005*sin(phase*1.38))
 for part in c.mount(g):
  var m:=part.material_override as StandardMaterial3D
  m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
  m.roughness=1.

static func _smile(g: Node3D,tilt: float) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rows: Array[PackedVector3Array]=[]
 for i in range(13):
  var t:=float(i)/6.-1.
  var side:=.007+t*.046
  var lip:=.016+.019*t*t+tilt*t
  var depth:=.121-.011*t*t
  var width:=pow(1.-t*t,.64)*.026
  rows.append(PackedVector3Array([_v(lip,depth,side),_v(lip-width,depth+.001,side)]))
 for i in range(rows.size()-1):
  var a:=rows[i][0]
  var b:=rows[i+1][0]
  var c:=rows[i+1][1]
  var d:=rows[i][1]
  _emit(st,a,b,c,BLACK,BLACK,BLACK,FRONT)
  _emit(st,a,c,d,BLACK,BLACK,BLACK,FRONT)
 st.generate_normals()
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=BLACK
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 mat.roughness=1.
 _mount(g,"PlayfulCrescentSmile",st.commit(),mat)

static func _mount(p: Node3D,id: String,mesh: Mesh,mat: Material) -> MeshInstance3D:
 var n:=MeshInstance3D.new()
 n.name=id
 n.mesh=mesh
 n.material_override=mat
 p.add_child(n)
 return n

