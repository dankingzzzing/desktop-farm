extends RefCounted

# All dimensions are in the swinging leaf's frame. The hinge handles motion;
# the mesh shear follows the slope between fence posts, including the hardware.
const Craft=preload("res://scripts/mesh_craft.gd")
const Trim=preload("res://scripts/homestead_trim.gd")
const Art=preload("res://scripts/ranch_fence_art.gd")
const IRON:=Color("414a47")
const BRASS:=Color("dbab60")
const CEDAR:=Color("b98a56")
const OAK:=Color("936440")
const BIRCH:=Color("d2ab78")
var _leaves: Dictionary={}

func mount(zone: String,hinge: Node3D,length: float,height: float,slope: float,paired: bool,grade:int=1) -> MeshInstance3D:
 var leaf:=MeshInstance3D.new()
 leaf.name="GateJoinery"
 leaf.mesh=profile(zone,length,height,paired,grade)
 hinge.add_child(leaf)
 leaf.basis=Basis(Vector3(1.,slope,0.),Vector3.UP,Vector3.BACK)
 return leaf

func profile(zone:String,length:float,height:float,paired:bool,grade:int) -> Mesh:
 var kind:="farm" if zone.begins_with("field_") else zone
 var key:=[kind,length,height,paired,grade]
 if not _leaves.has(key):
  var c:=Craft.new()
  _build(c,kind,length,height,paired,grade)
  var temp:=Node3D.new()
  Trim._mount(temp,c,"GateJoinery")
  _leaves[key]=(temp.get_child(0) as MeshInstance3D).mesh
  temp.free()
 return _leaves[key]

func _build(c: Craft,kind: String,length: float,height: float,paired: bool,grade:int) -> void:
 var mesh_pen:=kind in ["rabbits","poultry"]
 var pickets:=kind in ["sheep","pigs"]
 # Leave space for the existing stationary posts and for the opposite leaf.
 var post:=.041 if kind=="rabbits" else .053 if kind=="farm" else .068
 var left:=post+.031
 var right:=length-.031-(.010 if paired else post)
 var low:=height*(.21 if mesh_pen else .36 if kind=="cattle" else .31 if pickets else .39)
 # The rabbit threshold crosses the crown of the slope between both posts.
 if kind=="rabbits":low=.214
 var high:=height*(.82 if mesh_pen else .76 if pickets else .78)
 var width:=.095 if kind=="cattle" else .068
 if kind=="farm" and grade==0:
  # Tied temporary hurdle, visibly lighter than the later mortised frame.
  for x:float in [left,right]:
   Art.timber_span(c,Vector3(x,.026,0),Vector3(x,height*.89,0),.023,.022,false,OAK)
  _plank(c,Vector3(left-.015,height*.49,0),Vector3(right+.015,height*.54,0),.048,.041,CEDAR)
  _plank(c,Vector3(left+.014,height*.29,0),Vector3(right-.014,height*.73,0),.023,.023,OAK)
  for x:float in [left,right]:
   for y:float in [height*.50,height*.53,.60*height]:
    c.rod(Vector3(x,y-.008,-.022),Vector3(x,y+.008,.022),.009,"RopeLash",BIRCH,.007,7)
  return
 for x in [left,right]:
  Art.timber_span(c,Vector3(x,.027,0.),Vector3(x,height-.010,0.),.038,.032,false,OAK)
 if pickets:
  _pickets(c,kind,left+.031,right-.031,height)
 elif mesh_pen:
  if kind=="rabbits":Art.net_diamonds(c,left,right,low,high)
  else:_wire(c,left,right,low,high)
 else:
  # Compression brace seated between both rails; no floating rod on the back.
  _plank(c,Vector3(left+.024,low+.012,0.),Vector3(right-.024,high-.012,0.),width*.82,.039,OAK)
 for y in [low,high]:
  if y==high and not mesh_pen:
   _rounded_crest(c,left,right,y,width,height,kind)
  else:
   Art.timber_span(c,Vector3(left-.008,y,0),Vector3(right+.008,y,0),width*.48,.026,true,CEDAR)
  _strap(c,left,y)
 _pull(c,right,high)
 if grade>=2:
  # These are physically visible fittings on the moving leaf, not a paint
  # switch. Stay inside the original .068 m half-depth pick rectangle.
  for side:float in [-1.,1.]:
   var y:=lerpf(low,high,.29)
   c.box(Vector3(left+.022,y,side*.037),Vector3(.087,.090,.017),"MortisedLatchSeat",IRON)
   for h:float in [-.028,.028]:
    _pin(c,Vector3(left+.022,y+h,side*.047),Vector3(left+.022,y+h,side*.056),.012,.009)
 if grade>=3:
  for side:float in [-1.,1.]:
   var low_attach:=Vector3(left+.104,low+.033,side*.032)
   var high_attach:=Vector3(left+.215,lerpf(low,high,.53),side*.033)
   _plank(c,low_attach,high_attach,.033,.018,BIRCH,.008)

func _pickets(c: Craft,kind: String,start: float,finish: float,height: float) -> void:
 var sheep:=kind=="sheep"
 var count:=ceili((finish-start)/.115)
 var pitch:=(finish-start)/count
 for i in count:
  var t:=(i+.5)/count
  var x:=lerpf(start,finish,t)
  # Air gaps and a shallow bow on sheep hurdles, a close, low wall for pigs.
  var crown:=.867+.074*sin(PI*t) if sheep else .903+.009*cos(i*2.6)
  var tint:=(BIRCH if sheep else CEDAR).darkened(.028*(i%3))
  Art.timber_span(c,Vector3(x,.041,0.),Vector3(x,height*crown,0.),pitch*(.33 if sheep else .49),.018,false,tint)

func _wire(c: Craft,left: float,right: float,low: float,high: float) -> void:
 var wire:=Color("586960")
 for i in range(1,4):
  var y:=lerpf(low,high,i/4.)
  c.box(Vector3((left+right)*.5,y,-.004),Vector3(right-left,.009,.009),"Wire",wire)
 var count:=ceili((right-left)/.119)
 for i in range(1,count):
  var x:=lerpf(left,right,float(i)/count)
  c.box(Vector3(x,(low+high)*.5,.004),Vector3(.009,high-low,.009),"Wire",wire)

func _strap(c: Craft,x: float,y: float) -> void:
 # Two-sided straps keep both halves readable as the leaves swing open.
 for side: float in [-1.,1.]:
  c.box(Vector3(x+.043,y,.030*side),Vector3(.191,.034,.014),"Strap",IRON)
  var axis:=Vector3(x-.033,y,.036*side)
  _pin(c,axis-Vector3.UP*.032,axis+Vector3.UP*.032,.017,.017,true,IRON)
  _pin(c,axis+Vector3.UP*.031,axis+Vector3.UP*.039,.016,.012)
  var boss:=Vector3(x+.105,y,.036*side)
  _pin(c,boss,boss+Vector3.BACK*side*.007,.010,.007)

# A bolt needs just two rings. Skip the underside when it is let into a strap.
func _pin(c: Craft,a: Vector3,b: Vector3,base: float,tip: float,exposed:=false,metal:=BRASS) -> void:
 var pin:=CylinderMesh.new()
 pin.radial_segments=6
 pin.rings=0
 pin.bottom_radius=base
 pin.top_radius=tip
 pin.cap_bottom=exposed
 pin.height=a.distance_to(b)
 var turn:=Basis(Quaternion(Vector3.UP,a.direction_to(b)))
 c.add(pin,Transform3D(turn,(a+b)*.5),metal.to_html(),metal)

func _pull(c: Craft,x: float,y: float) -> void:
 # A round brass loop with a negative space and visible mounting hub, built
 # for first person but kept inside the historical leaf pick envelope.
 for side:float in [-1.,1.]:
  var at:=Vector3(x-.007,y-.044,side*.038)
  c.rod(at-Vector3.BACK*side*.008,at+Vector3.BACK*side*.011,.041,"HandlePlate",IRON,.037,10)
  c.rod(at+Vector3.UP*.030,at+Vector3.UP*.030+Vector3.BACK*side*.015,.013,"HandleMount",BRASS,.010,8)
  var centre:=at+Vector3.DOWN*.019+Vector3.BACK*side*.020
  for i in 10:
   var a:=TAU*i/10.
   var b:=TAU*(i+1)/10.
   var one:=centre+Vector3(cos(a)*.032,sin(a)*.043,0)
   var two:=centre+Vector3(cos(b)*.032,sin(b)*.043,0)
   c.rod(one,two,.008,"RoundedBail",BRASS,.008,7)

func _rounded_crest(c:Craft,left:float,right:float,y:float,width:float,height:float,kind:String) -> void:
 # Connected rounded beam with gentle arch; not a series of disconnected
 # planks, and never above the established gate span.
 var tool:=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var samples:=8
 var sides:=10
 var arch:=height*(.112 if kind=="farm" else .080 if kind=="cattle" else .067)
 var shape:Array[PackedVector3Array]=[]
 for i in samples+1:
  var t:=float(i)/samples
  var centre:=Vector3(lerpf(left,right,t),y+sin(t*PI)*arch,0)
  var ring:=PackedVector3Array()
  var taper:=.75 if i==0 or i==samples else .92+.08*sin(t*PI)
  for j in sides:
   var angle:=TAU*j/sides
   var a:=cos(angle)
   var b:=sin(angle)
   ring.append(centre+Vector3(0,signf(a)*pow(absf(a),.76)*width*.50*taper,signf(b)*pow(absf(b),.76)*.029*taper))
  shape.append(ring)
 for i in samples:
  for j in sides:
   var k:=(j+1)%sides
   _face(tool,shape[i][j],shape[i+1][j],shape[i+1][k],shape[i][k])
 for j in range(1,sides-1):
  _face(tool,shape[0][0],shape[0][j],shape[0][j+1])
  _face(tool,shape[-1][0],shape[-1][j+1],shape[-1][j])
 tool.index()
 c.add(tool.commit(),Transform3D.IDENTITY,"CarvedCrest",BIRCH)

# A chamfered section catches light on the edge. Picket ends are shouldered
# rather than fully rounded to keep the silhouette at isometric distance.
func _plank(c: Craft,a: Vector3,b: Vector3,width: float,depth: float,wood: Color,cap:=0.) -> void:
 var axis:=a.direction_to(b)
 var across:=axis.cross(Vector3.BACK)
 var w:=width*.5
 var d:=depth*.5
 var bevel:=.006
 var rim:=[Vector2(-w+bevel,-d),Vector2(w-bevel,-d),Vector2(w,-d+bevel),Vector2(w,d-bevel),
           Vector2(w-bevel,d),Vector2(-w+bevel,d),Vector2(-w,d-bevel),Vector2(-w,-d+bevel)]
 var tool:=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var bottom:=PackedVector3Array()
 var top:=PackedVector3Array()
 var shoulder:=PackedVector3Array()
 for p: Vector2 in rim:
  var section:=across*p.x+Vector3.BACK*p.y
  bottom.append(a+section)
  shoulder.append(b-axis*cap+section)
  top.append(b+section*(.67 if cap>0. else 1.))
 for i in rim.size():
  var j:=(i+1)%rim.size()
  _face(tool,bottom[i],bottom[j],shoulder[j],shoulder[i])
  if cap>0.:_face(tool,shoulder[i],shoulder[j],top[j],top[i])
 for i in range(1,rim.size()-1):
  _face(tool,bottom[0],bottom[i+1],bottom[i])
  _face(tool,top[0],top[i],top[i+1])
 tool.index()
 c.add(tool.commit(),Transform3D.IDENTITY,wood.to_html(),wood)
 # Short tapered grain strokes, not a repeated texture over the entire gate.
 for side: float in [-1.,1.]:
  var centre:=a.lerp(b,.45+side*.066+.077*sin(a.x*27.))+Vector3.BACK*(d+.001)*side+across*w*.34
  var run:=(b-a)*.17
  Trim._quad(c,centre-run,centre+across*.004,centre+run,centre-across*.002,wood.darkened(.14))

func _face(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d:=Vector3.INF) -> void:
 tool.set_normal((c-a).cross(b-a).normalized())
 for p in [a,b,c]:tool.add_vertex(p)
 if d.is_finite():
  for p in [a,c,d]:tool.add_vertex(p)
