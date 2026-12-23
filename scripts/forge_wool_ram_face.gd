extends RefCounted
## +30 only. The fleece is sculpted around a real concave opening, not a black disc.
## Local Y up; positive Z is the photographic front.
const LIGHT := Color("#e8cbb2")
const WOOL := Color("#d7b497")
const CREAM := Color("#f3d9b6")
const PLUM := Color("#ad8b98")
const SHADOW := Color("#8a7188")
const EYE := Color("#ffb82d")
const COAL := Color("#322437")
const SECTIONS := 8

class Sculpture:
 var points := PackedVector3Array()
 var normals := PackedVector3Array()
 var colors := PackedColorArray()
 func tri(a:Vector3,b:Vector3,c:Vector3,h:Vector3,col:Color)->void:
  var n:Vector3=(c-a).cross(b-a)
  if n.length_squared()<0.0000000000005:return
  if n.dot(h)<0.0:
   var q:=b
   b=c
   c=q
   n=-n
  n=n.normalized()
  for v:Vector3 in [a,b,c]:
   points.append(v)
   colors.append(col)
   normals.append(n)
 func attach(root:Node3D,label:String,glow:bool=false,matte:bool=false)->void:
  if points.is_empty():return
  var arrays:Array=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=points
  arrays[Mesh.ARRAY_NORMAL]=normals
  arrays[Mesh.ARRAY_COLOR]=colors
  var mesh:=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  var mat:=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
  mat.roughness=.93
  mat.metallic_specular=.13
  if glow:
   mat.emission_enabled=true
   mat.emission=Color("#ffb12c")
   mat.emission_energy_multiplier=.30
  if matte:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mesh.surface_set_material(0,mat)
  var obj:=MeshInstance3D.new()
  obj.name=label
  obj.mesh=mesh
  root.add_child(obj)

# Tapered fleeces have a cross-section as well as a combing direction.
# Vector4 entries carry local x/y/z and width. Curved silhouettes are continuous.
static func _lock(s:Sculpture, anchors:Array, color:Color, sx:float, depth:float=.62)->void:
 var line:Array[Vector3]=[]
 var width:Array[float]=[]
 for i in range(anchors.size()-1):
  var a:Vector4=anchors[maxi(0,i-1)]
  var b:Vector4=anchors[i]
  var c:Vector4=anchors[i+1]
  var d:Vector4=anchors[mini(anchors.size()-1,i+2)]
  var p:=Vector3(b.x*sx,b.y,b.z)
  var q:=Vector3(c.x*sx,c.y,c.z)
  for k in 3:
   var t:=k/3.
   line.append(p.cubic_interpolate(q,Vector3(a.x*sx,a.y,a.z),Vector3(d.x*sx,d.y,d.z),t))
   width.append(lerpf(b.w,c.w,t))
 var last:Vector4=anchors[-1]
 line.append(Vector3(last.x*sx,last.y,last.z))
 width.append(last.w)
 var ring:Array[PackedVector3Array]=[]
 for i in line.size():
  var dir:Vector3=(line[mini(line.size()-1,i+1)]-line[maxi(0,i-1)]).normalized()
  var side:Vector3=Vector3.BACK.cross(dir)
  if side.length_squared()<.001:side=Vector3.RIGHT
  side=side.normalized()
  var normal:Vector3=dir.cross(side).normalized()
  var row:=PackedVector3Array()
  for j in SECTIONS:
   var a:=TAU*j/SECTIONS+.17
   row.append(line[i]+width[i]*(side*cos(a)+normal*sin(a)*depth))
  ring.append(row)
 for i in range(ring.size()-1):
  for j in SECTIONS:
   var k:=(j+1)%SECTIONS
   var a:Vector3=ring[i][j]
   var b:Vector3=ring[i+1][j]
   var c:Vector3=ring[i+1][k]
   var d:Vector3=ring[i][k]
   var h:Vector3=(a+b+c+d)*.25-(line[i]+line[i+1])*.5
   var tint:=color.darkened(.035*(1.+sin(float(j)*1.72+float(i)*.53)))
   s.tri(a,b,c,h,tint)
   s.tri(a,c,d,h,tint)
 for j in SECTIONS:
  var k:=(j+1)%SECTIONS
  s.tri(line[0],ring[0][j],ring[0][k],line[0]-line[1],color)
  s.tri(line[-1],ring[-1][j],ring[-1][k],line[-1]-line[-2],color)

static func _oval(y:float, rx:float, ry:float, z:float)->PackedVector3Array:
 var r:=PackedVector3Array()
 for i in 32:
  var a:=TAU*i/32.
  r.append(Vector3(rx*cos(a)*(1.-.20*maxf(.0,sin(a))),y+ry*sin(a),z+.015*cos(2.*a)))
 return r

static func _bowl(s:Sculpture)->void:
 var rows:Array[PackedVector3Array]=[_oval(.595,.475,.548,.104),_oval(.586,.431,.508,.038),_oval(.591,.361,.438,-.076),_oval(.607,.212,.295,-.146)]
 var palette:Array[Color]=[Color("#4d334d"),Color("#312338"),Color("#251c31"),Color("#1b1829")]
 for i in range(rows.size()-1):
  for j in 32:
   var k:=(j+1)%32
   var a:Vector3=rows[i][j]
   var b:Vector3=rows[i+1][j]
   var c:Vector3=rows[i+1][k]
   var d:Vector3=rows[i][k]
   var tint:Color=palette[i].lerp(palette[i+1],.37+.13*cos(j*.4))
   s.tri(a,b,c,Vector3.BACK,tint)
   s.tri(a,c,d,Vector3.BACK,tint)
 for i in 32:s.tri(Vector3(0,.61,-.167),rows[-1][i],rows[-1][(i+1)%32],Vector3.BACK,palette[-1])

# Angular patches wrap over a shallow convex bridge; no floating eyes or pupils.
static func _pane(s:Sculpture, xy:Array, sx:float, z:float, bulge:float, color:Color)->void:
 var pts:=PackedVector3Array()
 var center:=Vector3.ZERO
 for p:Vector2 in xy:
  var v:=Vector3(p.x*sx,p.y,z-.068*absf(p.x))
  pts.append(v)
  center+=v
 center/=pts.size()
 center.z+=bulge
 for i in pts.size():
  s.tri(center,pts[i],pts[(i+1)%pts.size()],Vector3.BACK,color.darkened(.031*(1.+sin(i*1.4))))

static func build(root:Node3D)->void:
 var cavity:=Sculpture.new()
 var fleece:=Sculpture.new()
 var detail:=Sculpture.new()
 var eyes:=Sculpture.new()
 _bowl(cavity)
 for x:float in [-1.,1.]:
  # Layered wool mantle. Short counter-sweeps interrupt the outline instead of tracing the mouth.
  _lock(fleece,[Vector4(.208,1.326,-.033,.060),Vector4(.333,1.227,-.047,.109),Vector4(.430,1.072,-.052,.091),Vector4(.487,.997,-.075,.035),Vector4(.514,.988,-.068,.004)],PLUM,x,1.04)
  _lock(fleece,[Vector4(.290,1.145,.016,.053),Vector4(.354,1.088,.019,.109),Vector4(.442,.994,.031,.107),Vector4(.514,.928,.068,.065),Vector4(.561,.943,.073,.037),Vector4(.568,.980,.056,.008)],WOOL,x,.82)
  _lock(fleece,[Vector4(.335,1.070,.098,.043),Vector4(.374,.993,.127,.077),Vector4(.423,.927,.157,.079),Vector4(.483,.913,.177,.042),Vector4(.504,.944,.176,.008)],LIGHT,x,.81)
  _lock(fleece,[Vector4(.366,.990,-.039,.062),Vector4(.417,.887,-.052,.095),Vector4(.489,.789,-.035,.087),Vector4(.557,.763,-.027,.038),Vector4(.572,.802,-.041,.009)],PLUM,x,1.03)
  _lock(fleece,[Vector4(.350,.954,.079,.037),Vector4(.391,.857,.111,.078),Vector4(.451,.776,.129,.092),Vector4(.528,.718,.107,.065),Vector4(.574,.737,.089,.032),Vector4(.586,.779,.072,.005)],LIGHT,x,.84)
  _lock(fleece,[Vector4(.404,.805,.134,.041),Vector4(.436,.743,.164,.063),Vector4(.463,.665,.163,.070),Vector4(.511,.646,.160,.039),Vector4(.524,.686,.168,.010)],WOOL,x,.75)
  _lock(fleece,[Vector4(.440,.757,-.032,.055),Vector4(.480,.654,-.050,.088),Vector4(.508,.546,-.040,.075),Vector4(.475,.473,-.007,.037),Vector4(.433,.467,.014,.009)],PLUM,x,1.00)
  _lock(fleece,[Vector4(.445,.678,.061,.041),Vector4(.500,.576,.083,.083),Vector4(.507,.479,.094,.079),Vector4(.444,.407,.124,.071),Vector4(.367,.427,.156,.057),Vector4(.344,.486,.179,.037),Vector4(.382,.514,.188,.032),Vector4(.405,.485,.194,.008)],WOOL,x,.87)
  _lock(fleece,[Vector4(.483,.457,.008,.051),Vector4(.423,.356,.004,.092),Vector4(.346,.260,.025,.091),Vector4(.284,.233,.059,.053),Vector4(.246,.255,.070,.009)],PLUM,x,.92)
  _lock(fleece,[Vector4(.440,.407,.070,.040),Vector4(.403,.328,.108,.076),Vector4(.324,.239,.124,.092),Vector4(.255,.198,.139,.070),Vector4(.199,.225,.156,.041),Vector4(.185,.272,.164,.025),Vector4(.210,.280,.170,.005)],LIGHT,x,.75)
  _lock(fleece,[Vector4(.294,.213,.018,.044),Vector4(.193,.151,.015,.067),Vector4(.103,.091,.012,.053),Vector4(.015,.071,.027,.024)],WOOL,x,.83)
  # Temple and crown with a coherent forelock sweep; horn throat stays visible.
  _lock(fleece,[Vector4(.004,1.353,.005,.059),Vector4(.118,1.390,.004,.096),Vector4(.222,1.348,.020,.097),Vector4(.312,1.268,.045,.070),Vector4(.37,1.277,.055,.015)],LIGHT,x,1.06)
  _lock(fleece,[Vector4(.014,1.322,.092,.056),Vector4(.136,1.344,.101,.080),Vector4(.226,1.297,.110,.073),Vector4(.293,1.223,.126,.042),Vector4(.355,1.23,.134,.005)],WOOL,x,1.00)
  _lock(fleece,[Vector4(.206,1.216,.102,.052),Vector4(.280,1.183,.110,.08),Vector4(.328,1.114,.119,.088),Vector4(.405,1.077,.103,.050),Vector4(.454,1.107,.072,.009)],LIGHT,x,.94)
  # Distinct swept shadow socket and golden eyes, sharp at the inner corner.
  _pane(detail,[Vector2(.065,1.207),Vector2(.139,1.257),Vector2(.266,1.284),Vector2(.270,1.223),Vector2(.205,1.164),Vector2(.126,1.170)],x,.260,.012,COAL)
  _pane(eyes,[Vector2(.095,1.202),Vector2(.141,1.214),Vector2(.245,1.250),Vector2(.215,1.203),Vector2(.173,1.181),Vector2(.132,1.182)],x,.284,.007,EYE)
  _lock(fleece,[Vector4(.312,1.292,.141,.022),Vector4(.259,1.291,.174,.048),Vector4(.189,1.269,.203,.043),Vector4(.121,1.241,.241,.034),Vector4(.070,1.209,.262,.010)],CREAM,x,.81)
  # Two pale fang-like moustache locks fall from one shared nasal bridge.
  _lock(fleece,[Vector4(.009,1.126,.192,.051),Vector4(.071,1.138,.205,.062),Vector4(.133,1.108,.203,.060),Vector4(.188,1.048,.190,.051),Vector4(.218,.963,.162,.014),Vector4(.220,.933,.154,.002)],CREAM,x,1.28)
  _lock(fleece,[Vector4(.142,1.142,.146,.038),Vector4(.216,1.119,.151,.067),Vector4(.277,1.061,.143,.058),Vector4(.313,.969,.141,.008)],LIGHT,x,1.02)
 # An asymmetrical swept tuft and a bridge make a face, not a ring of clumps.
 _lock(fleece,[Vector4(-.153,1.379,.051,.025),Vector4(-.072,1.406,.066,.074),Vector4(.025,1.395,.086,.077),Vector4(.106,1.342,.115,.054),Vector4(.142,1.293,.138,.010)],CREAM,1.,.90)
 _lock(fleece,[Vector4(.054,1.342,.126,.044),Vector4(.004,1.319,.158,.071),Vector4(-.058,1.263,.201,.054),Vector4(-.096,1.236,.234,.010)],LIGHT,1.,.91)
 _lock(fleece,[Vector4(.004,1.303,.142,.047),Vector4(.002,1.230,.181,.059),Vector4(-.002,1.172,.220,.051),Vector4(.0,1.129,.248,.060)],WOOL,1.,1.05)
 _pane(detail,[Vector2(-.068,1.133),Vector2(-.015,1.147),Vector2(.030,1.145),Vector2(.067,1.131),Vector2(.045,1.103),Vector2(.001,1.080),Vector2(-.044,1.103)],1.,.292,.019,Color("#644550"))
 cavity.attach(root,"ShadowInsideGullet",false,true)
 fleece.attach(root,"SculptedFleeceMantle")
 detail.attach(root,"RamMaskAndNostrils")
 eyes.attach(root,"AmberRamEyes",true)
