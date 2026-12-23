extends RefCounted
## Wool spirits, modeled in local +Y height and +Z portrait view.
## Slivered fleece, polished amber eyes, spun threads: no image cards.
const CREAM := Color("d8b4ad")
const LIGHT := Color("edcdbd")
const MID := Color("c39aa0")
const DEEP := Color("9c7587")
const SHADOW := Color("301c34")
const MASK := Color("231626")
const GOLD := Color("ffaf18")

class Breath extends Node3D:
 var rest := Vector3.ZERO
 var phase := 0.
 var amplitude := 0.
 var clock := 0.
 func _process(delta: float) -> void:
  clock += minf(.10,delta)
  var a := clock*1.65+phase
  position = rest + Vector3(0,amplitude*sin(a),0)
  rotation.z = amplitude*1.8*sin(a-.4)

class TuftMesh:
 var tool := SurfaceTool.new()
 var count := 0
 func _init() -> void:
  tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 func tri(a:Vector3,b:Vector3,c:Vector3, outward:Vector3, col:Color) -> void:
  var normal := (b-a).cross(c-a)
  if normal.length_squared() < 0.0000000001:return
  normal=normal.normalized()
  if normal.dot(outward)<0:
   normal=-normal
  # Godot Front+ uses clockwise triangles. Keep normals and winding coherent.
  if (c-a).cross(b-a).dot(normal)<0.:
   var swap:=b
   b=c
   c=swap
  for p:Vector3 in [a,b,c]:
   tool.set_normal(normal)
   tool.set_color(col)
   tool.add_vertex(p)
  count+=1
 func finish(node:Node3D,title:String, emissive:bool=false) -> void:
  if count==0:return
  var m:=StandardMaterial3D.new()
  m.vertex_color_use_as_albedo=true
  m.vertex_color_is_srgb=true
  m.roughness=.92 if not emissive else .43
  m.metallic_specular=.16
  if emissive:
   m.emission_enabled=true
   m.emission=Color("ffa51a")
   m.emission_energy_multiplier=.42
  var geo:=MeshInstance3D.new()
  geo.name=title
  geo.mesh=tool.commit()
  geo.material_override=m
  node.add_child(geo)

# Sweep an individually tapered, lens-section ribbon with a biased top ridge.
# Rotation-minimizing transverse rim is stable on sideways whiskers and brows.
static func _sweep(m:TuftMesh, points:Array, widths:Array, color:Color, aspect:float=.80, turns:float=.22, steps:int=3, sides:int=7) -> void:
 var last:Array[Vector3]=[]
 var prev:=Vector3.ZERO
 var nseg:=points.size()-1
 for j in range(nseg*steps+1):
  var k:=mini(floori(float(j)/steps),nseg-1)
  var t:=clampf(float(j)/steps-k,0.,1.)
  var a:Vector3=points[maxi(0,k-1)]
  var b:Vector3=points[k]
  var c:Vector3=points[k+1]
  var d:Vector3=points[mini(nseg,k+2)]
  var p:=b.cubic_interpolate(c,a,d,t)
  var tangent:Vector3
  if t>=.997:tangent=p-b.cubic_interpolate(c,a,d,t-.005)
  else:tangent=b.cubic_interpolate(c,a,d,t+.005)-p
  tangent=tangent.normalized()
  var across:=Vector3.BACK.cross(tangent)
  if across.length_squared()<.025:across=Vector3.RIGHT.cross(tangent)
  across=across.normalized()
  var deep:=tangent.cross(across).normalized()
  var w:=lerpf(float(widths[k]),float(widths[k+1]),t)
  var ring:Array[Vector3]=[]
  for i in sides:
   var u:=TAU*float(i)/sides+turns*(float(j)/(steps*nseg)-.5)
   ring.append(p+w*(across*cos(u)+deep*sin(u)*aspect))
  if not last.is_empty():
   for i in sides:
    var h:=(i+1)%sides
    var out:Vector3=(ring[i]+last[i]+ring[h]+last[h])*.25-(p+prev)*.5
    var tone:=color.darkened(.022+.027*(1.+sin(i*2.3+k*.44))*.5)
    m.tri(last[i],ring[i],ring[h],out,tone)
    m.tri(last[i],ring[h],last[h],out,tone.lightened(.009))
  last=ring
  prev=p

static func _bulb(m:TuftMesh,p:Vector3,size:Vector3,col:Color,tilt:float=0.,segments:int=12,rings:int=8) -> void:
 var last:Array[Vector3]=[]
 var spin:=Basis(Vector3.BACK,tilt)
 for j in range(rings+1):
  var b:=PI*float(j)/rings-PI*.5
  var rad:=maxf(.0005,cos(b))
  var ring:Array[Vector3]=[]
  for i in segments:
   var a:=TAU*(float(i)+.23*(j%2))/segments
   ring.append(p+spin*(Vector3(cos(a)*rad,sin(b),sin(a)*rad)*size))
  if not last.is_empty():
   for i in segments:
    var h:=(i+1)%segments
    var norm:Vector3=(last[i]+ring[i]+ring[h]+last[h])*.25-p
    var tone:=col.lightened(.013*(1.+sin(j*.8+i*2.1)))
    m.tri(last[i],ring[i],ring[h],norm,tone)
    m.tri(last[i],ring[h],last[h],norm,tone)
  last=ring

static func _stroke(m:TuftMesh, pts:Array, ws:Array, color:Color, depth:float=.82) -> void:
 _sweep(m,pts,ws,color,depth,.27,3,7)

static func _eye(m:TuftMesh,s:float,y:float,scale:float) -> void:
 # Pointed inner corners and raised outer corners, not spherical light bulbs.
 var shape: Array[Vector2]=[Vector2(.038,-.024),Vector2(.093,.015),Vector2(.208,.074),Vector2(.179,.011),Vector2(.120,-.032),Vector2(.075,-.043)]
 var peak:=Vector3(.119*s*scale,y+.003,.245)
 for i in shape.size():
  var a:=shape[i]*scale
  var b:=shape[(i+1)%shape.size()]*scale
  var pa:=Vector3(a.x*s,y+a.y,.232)
  var pb:=Vector3(b.x*s,y+b.y,.232)
  m.tri(pa,pb,peak,Vector3.BACK,GOLD.lightened(.09*(i%3)))
 
static func _body(parent:Node3D,strong:bool) -> void:
 var m:=TuftMesh.new()
 var face:=TuftMesh.new()
 var eyes:=TuftMesh.new()
 var body:=Breath.new()
 body.name="FleeceHeart"
 body.amplitude=.006
 body.phase=.4
 parent.add_child(body)
 # Dense, rose-shadowed fleece backing makes the back and profile complete.
 _bulb(m,Vector3(0,.395,-.058),Vector3(.307,.355,.227),MID,-.11)
 _bulb(m,Vector3(0,.855,-.065),Vector3(.343,.351,.25),CREAM,.08)
 _bulb(face,Vector3(0,.775,.080),Vector3(.279,.218,.146),MASK)
 _eye(eyes,-1.,.784,1.);_eye(eyes,1.,.784,1.)
 # Cloak is a single overlapping mass of long, tapered curls; drape from cowl down toward pommel.
 for s:float in [-1.,1.]:
  _stroke(m,[Vector3(.14*s,1.04,-.03),Vector3(.295*s,.91,-.029),Vector3(.316*s,.71,.007),Vector3(.274*s,.50,.012),Vector3(.33*s,.41,.044)],[.08,.11,.102,.067,.004],MID,.92)
  _stroke(m,[Vector3(.25*s,.69,-.010),Vector3(.26*s,.57,.032),Vector3(.27*s,.39,.048),Vector3(.195*s,.23,.066),Vector3(.193*s,.15,.108)],[.071,.103,.094,.063,.002],CREAM if s<0 else MID)
  _stroke(m,[Vector3(.091*s,.58,-.201),Vector3(.22*s,.48,-.195),Vector3(.184*s,.31,-.138),Vector3(.09*s,.15,-.068),Vector3(.012*s,.068,-.038)],[.070,.125,.119,.068,.004],MID)
  _stroke(m,[Vector3(.16*s,1.14,-.16),Vector3(.27*s,1.016,-.235),Vector3(.225*s,.865,-.245),Vector3(.125*s,.70,-.237)],[.043,.11,.085,.004],CREAM)
 _stroke(m,[Vector3(-.232,.610,.092),Vector3(-.255,.487,.139),Vector3(-.148,.314,.171),Vector3(-.069,.207,.133),Vector3(-.092,.115,.11)],[.062,.125,.121,.078,.002],CREAM,1.)
 _stroke(m,[Vector3(.250,.660,.069),Vector3(.254,.540,.143),Vector3(.188,.434,.20),Vector3(.068,.348,.227),Vector3(-.028,.216,.209),Vector3(-.038,.137,.173)],[.037,.103,.128,.103,.052,.002],LIGHT,.83)
 _stroke(m,[Vector3(.166,.386,.113),Vector3(.143,.279,.179),Vector3(.074,.201,.191),Vector3(.025,.110,.176),Vector3(.013,.021,.097)],[.03,.083,.079,.043,.0015],CREAM)
 # Bottom of the hood sweeps across the face without covering the eyes.
 _stroke(m,[Vector3(.287,.750,.055),Vector3(.255,.693,.145),Vector3(.167,.644,.197),Vector3(.015,.610,.217),Vector3(-.143,.552,.219),Vector3(-.23,.477,.163)],[.033,.065,.089,.090,.060,.003],LIGHT)
 _stroke(m,[Vector3(-.282,.766,.064),Vector3(-.25,.680,.149),Vector3(-.159,.61,.188),Vector3(-.103,.551,.175)],[.041,.074,.060,.004],MID)
 # Hood crown, overlapping locks and pointed fringe above the amber eye sockets.
 _stroke(m,[Vector3(-.30,.934,.001),Vector3(-.225,1.064,.038),Vector3(-.058,1.142,.063),Vector3(.132,1.134,.086),Vector3(.258,1.029,.079),Vector3(.274,.968,.057)],[.049,.104,.114,.096,.060,.006],CREAM)
 _stroke(m,[Vector3(.274,1.041,.034),Vector3(.174,1.061,.111),Vector3(.048,1.046,.169),Vector3(-.11,.990,.181),Vector3(-.227,.909,.169),Vector3(-.278,.831,.122)],[.037,.093,.106,.117,.074,.002],LIGHT,.96)
 _stroke(m,[Vector3(.041,1.039,.145),Vector3(.128,1.019,.188),Vector3(.227,.983,.162),Vector3(.282,.9,.126),Vector3(.298,.831,.097)],[.04,.088,.081,.062,.002],CREAM,1.)
 _stroke(m,[Vector3(.046,1.051,.205),Vector3(-.025,.997,.218),Vector3(-.083,.950,.230),Vector3(-.107,.885,.2)],[.032,.067,.059,.002],LIGHT)
 _stroke(m,[Vector3(-.12,.993,.163),Vector3(-.219,.959,.169),Vector3(-.274,.878,.149),Vector3(-.304,.813,.098),Vector3(-.292,.760,.063)],[.022,.061,.073,.039,.002],CREAM)
 _stroke(m,[Vector3(.178,1.087,-.02),Vector3(.187,1.171,.003),Vector3(.115,1.225,.013),Vector3(.037,1.185,.031),Vector3(.066,1.149,.040)],[.055,.062,.05,.025,.002],LIGHT)
 if not strong:
  for s:float in [-1.,1.]:
   # A loose strand leaves the cloak, traces a free spiral and tapers into air.
   _stroke(m,[Vector3(.276*s,.69,-.035),Vector3(.342*s,.615,-.019),Vector3(.444*s,.583,.02),Vector3(.498*s,.654,.041),Vector3(.478*s,.717,.043),Vector3(.418*s,.718,.041),Vector3(.402*s,.677,.04)],[.058,.047,.041,.035,.028,.018,.002],CREAM,.80)
 m.finish(body,"TwistedFleeceCowl")
 face.finish(body,"RecessedPlumFace")
 eyes.finish(body,"SlantedAmberEyes",true)

static func _arm(parent:Node3D,s:float) -> void:
 # Working yarn arms are a three-ply braid, transitioning into mitten palms and curled fingers.
 var pivot:=Breath.new()
 pivot.name="RaisedBraidLeft" if s<0 else "RaisedBraidRight"
 pivot.amplitude=.009
 pivot.phase=.15 if s<0 else 2.6
 parent.add_child(pivot)
 var braid:=TuftMesh.new()
 var paws:=TuftMesh.new()
 var control:Array[Vector3]=[Vector3(.213*s,.506,-.066),Vector3(.33*s,.532,-.059),Vector3(.475*s,.596,-.047),Vector3(.571*s,.71,-.031),Vector3(.591*s,.876,-.020),Vector3(.597*s,.983,-.006)]
 var path:Array[Vector3]=[]
 for j in range(31):
  var k:=mini(4,j/6)
  var t:=float(j-6*k)/6.
  path.append(control[k].cubic_interpolate(control[k+1],control[maxi(0,k-1)],control[mini(5,k+2)],t))
 for lane in 3:
  var line:Array=[]
  var widths:Array=[]
  var swatch:Color=[MID,CREAM,LIGHT][lane]
  for j in path.size():
   var u:=float(j)/(path.size()-1)
   var tang:Vector3=(path[mini(path.size()-1,j+1)]-path[maxi(j-1,0)]).normalized()
   var across:=Vector3.BACK.cross(tang).normalized()
   var depth:=tang.cross(across).normalized()
   var phase:=u*TAU*1.85+lane*TAU/3.
   line.append(path[j]+(across*cos(phase)+depth*sin(phase))*.032)
   widths.append(.038+.007*sin(u*PI))
  _sweep(braid,line,widths,swatch,.93,.1,1,7)
 var pad:=Vector3(.603*s,1.012,-.003)
 _bulb(paws,pad,Vector3(.116,.12,.091),CREAM,.12*s,10,7)
 for i in 3:
  var off:=float(i-1)
  var x:=.607+off*.079
  var y:=1.073+(.066 if i==1 else (.029 if i==0 else .010))
  var p:=Vector3(x*s,y,.012)
  _bulb(paws,p,Vector3(.074,.092 if i==1 else .080,.073),LIGHT if i!=1 else CREAM,-.20*off*s,9,6)
 _bulb(paws,Vector3(.500*s,1.007,.058),Vector3(.064,.078,.068),CREAM,-.56*s,9,6)
 _stroke(paws,[Vector3(.678*s,.995,.018),Vector3(.652*s,.956,.05),Vector3(.601*s,.952,.085),Vector3(.562*s,.976,.067)],[.026,.043,.04,.002],MID)
 braid.finish(pivot,"ThreePlyWoolArm")
 paws.finish(pivot,"WoolMitten")

static func build(parent:Node3D,form:int) -> void:
 if form!=2 and form!=3:return
 var p:=Node3D.new()
 p.name="RousedFleeceGolem" if form==3 else "FleeceWisp"
 parent.add_child(p)
 if form==3:
  # The artwork trades the tall cowl for the breadth and height of two hands.
  var torso:=Node3D.new()
  torso.scale=Vector3(.80,.85,.86)
  p.add_child(torso)
  _body(torso,true)
  _arm(p,-1.)
  _arm(p,1.)
 else:
  _body(p,false)
