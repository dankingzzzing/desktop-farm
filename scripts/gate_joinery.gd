extends RefCounted

# All dimensions are in the swinging leaf's frame. The hinge handles motion;
# the mesh shear follows the slope between fence posts, including the hardware.
const Craft=preload("res://scripts/mesh_craft.gd")
const Trim=preload("res://scripts/homestead_trim.gd")
const IRON:=Color("414a47")
const BRASS:=Color("dbab60")
const CEDAR:=Color("b98a56")
const OAK:=Color("936440")
const BIRCH:=Color("d2ab78")
var _leaves: Dictionary={}

func mount(zone: String,hinge: Node3D,length: float,height: float,slope: float,paired: bool) -> MeshInstance3D:
 var kind:="farm" if zone.begins_with("field_") else zone
 var key:=[kind,length,height,paired]
 var leaf: MeshInstance3D
 if _leaves.has(key):
  leaf=MeshInstance3D.new()
  leaf.name="GateJoinery"
  leaf.mesh=_leaves[key]
  hinge.add_child(leaf)
 else:
  var c:=Craft.new()
  _build(c,kind,length,height,paired)
  Trim._mount(hinge,c,"GateJoinery")
  leaf=hinge.get_node("GateJoinery")
  _leaves[key]=leaf.mesh
 leaf.basis=Basis(Vector3(1.,slope,0.),Vector3.UP,Vector3.BACK)
 return leaf

func _build(c: Craft,kind: String,length: float,height: float,paired: bool) -> void:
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
 var width:=.075 if kind=="cattle" else .060
 for x in [left,right]:
  _plank(c,Vector3(x,.028,0.),Vector3(x,height-.029,0.),.062,.065,OAK,.022)
 if pickets:
  _pickets(c,kind,left+.031,right-.031,height)
 elif mesh_pen:
  _wire(c,left,right,low,high)
 else:
  # Compression brace seated between both rails; no floating rod on the back.
  _plank(c,Vector3(left+.024,low+.012,0.),Vector3(right-.024,high-.012,0.),width*.82,.039,OAK)
 for y in [low,high]:
  _plank(c,Vector3(left,y,0.),Vector3(right,y,0.),width,.052,CEDAR)
  _strap(c,left,y)
 _pull(c,right,high)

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
  _plank(c,Vector3(x,.041,0.),Vector3(x,height*crown,0.),pitch*(.61 if sheep else .92),.033,tint,.024 if sheep else .009)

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
 # Recessed dark escutcheon, with a raised brass bail visible from above.
 for side: float in [-1.,1.]:
  c.box(Vector3(x,y-.045,side*.033),Vector3(.043,.126,.010),"Strap",IRON)
  for h in [y,y-.09]:
   c.box(Vector3(x,h,side*.047),Vector3(.023,.019,.025),"Pin",BRASS)
  _pin(c,Vector3(x,y-.100,side*.056),Vector3(x,y+.010,side*.056),.011,.011,true)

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
