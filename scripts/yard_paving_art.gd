extends RefCounted
## Terrain-facing patterns for player tiles; render only, never a walk surface.
## Warm slabs reuse the existing KernelCAD CC0 adaptation (the other profiles
## are original) and keep a single shader-compatible batch per style/template.
const Courtyard:=preload("res://scripts/ranch_courtyard_pavers.gd")
const STONE_COL:=Color("bca782")
const SLATE:=Color("83979b")
const CINDER:=Color("a38f79")
const BASE_STONE:=Color("947b5d")
const BASE_SLATE:=Color("666b64")
const BASE_COBBLE:=Color("918269")
const GRIT:=[Color("9ca399"),Color("b4a28b"),Color("aea793"),Color("a38674"),Color("858b88")]

var _courtyard:=Courtyard.new()

func build(tool:SurfaceTool,kind:String,pattern:int,side:float) -> void:
 # The separate connected roadbed supplies the substrate. No square duplicate
 # under each slab group, and no extra per-tile sidewall.
 match kind:
  "stone":_ashlar(tool,pattern,side)
  "bluestone":
   if pattern>=3:_slate_junction(tool,pattern-3,side)
   else:_slate(tool,pattern,side)
  "cobble":_cobble(tool,pattern,side)

func _tri(tool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color) -> void:
 var normal:=(c-a).cross(b-a)
 if normal.length_squared()<1e-13:return
 tool.set_normal(normal.normalized())
 tool.set_color(color)
 for v in [a,b,c]:tool.add_vertex(v)

func _quad(tool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color) -> void:
 _tri(tool,a,b,c,tone)
 _tri(tool,a,c,d,tone)

func _append_ashlar(tool:SurfaceTool,style:Vector2i,at:Vector2,span:Vector2,variation:float) -> void:
 var mesh:=_courtyard.mesh_for(style.y,style.x)
 var raw:Array=mesh.surface_get_arrays(0)
 var vertices:PackedVector3Array=raw[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=raw[Mesh.ARRAY_NORMAL]
 var paint:PackedColorArray=raw[Mesh.ARRAY_COLOR]
 var indexed:Variant=raw[Mesh.ARRAY_INDEX]
 var count:int=indexed.size() if indexed is PackedInt32Array and not indexed.is_empty() else vertices.size()
 var scale:=Vector3(span.x/Courtyard.WIDTH,1.,span.y/Courtyard.DEPTH)
 for i in count:
  var ix:int=indexed[i] if indexed is PackedInt32Array and not indexed.is_empty() else i
  tool.set_normal((normals[ix]/scale).normalized())
  tool.set_color(paint[ix].lerp(STONE_COL,variation))
  tool.add_vertex(vertices[ix]*scale+Vector3(at.x,.006,at.y))

func _ashlar(tool:SurfaceTool,pattern:int,size:float) -> void:
 # Deliberately stagger the end joins between the two courses. Four broad
 # outlines are large enough to read at a distance; each has its own bevel.
 for row in 2:
  var split:=size*(.42+float(posmod(pattern+row*2,5))*.052)
  if row==1:split=size-split
  var edge:=-size*.5
  for j in 2:
   var width:=split if j==0 else size-split
   var centre:=Vector2(edge+width*.5,(float(row)-.5)*size*.493)
   var span:=Vector2(width-.024,size*.466)
   _append_ashlar(tool,Vector2i(pattern+j+row*3,row),centre,span,.16+.065*float((pattern+j)%3))
   edge+=width

func _sheet_ring(at:Vector2,half:Vector2,y:float,chamfer:float,tuck:float) -> PackedVector3Array:
 var points:=PackedVector3Array()
 # Offset chipped ends rather than a perfect pill or slab rectangle.
 var profile:Array[Vector2]=[Vector2(-half.x+chamfer,-half.y),Vector2(half.x-chamfer,-half.y),
  Vector2(half.x,-half.y+chamfer*.65),Vector2(half.x,half.y-chamfer*.43),
  Vector2(half.x-chamfer*.81,half.y),Vector2(-half.x+chamfer*.94,half.y),
  Vector2(-half.x,half.y-chamfer*.78),Vector2(-half.x,-half.y+chamfer*.46)]
 for i in profile.size():
  var p:=profile[i]
  points.append(Vector3(at.x+p.x,y+sin(float(i)*1.71+tuck)*.0017,at.y+p.y))
 return points

func _slate(tool:SurfaceTool,pattern:int,size:float) -> void:
 # Long thin split-stone strips, stepped ledge and a lightly uneven face.
 # A 30 mm layer is visible even without its cool pigment.
 var weights:=PackedFloat32Array([.31,.38,.31])
 match pattern:
  1:weights=PackedFloat32Array([.33,.29,.38])
  2:weights=PackedFloat32Array([.38,.33,.29])
 var lo:=-size*.5
 for i in weights.size():
  var span:=weights[i]*size
  var at:=Vector2((float(posmod(i+pattern,3))-1.)*.014,lo+span*.5)
  var half:=Vector2(size*.46-.007*float((i+pattern)%2),span*.5-.012)
  var tone:=SLATE.lightened(.055*float(posmod(i*3+pattern,4)))
  var low:=_sheet_ring(at,half*.975,-.018,.051,float(pattern))
  var lip:=_sheet_ring(at,half,.014,.065,float(pattern))
  var ledge:=_sheet_ring(at+Vector2(.006,-.004),half*.979,.030,.055,float(pattern))
  var top:=_sheet_ring(at+Vector2(.006,-.004),half*.926,.052,.059,float(pattern))
  for k in 8:
   var j:=(k+1)%8
   _quad(tool,low[k],low[j],lip[j],lip[k],tone.darkened(.28))
   _quad(tool,lip[k],lip[j],ledge[j],ledge[k],tone.darkened(.17+.035*float(k%3)))
   _quad(tool,ledge[k],ledge[j],top[j],top[k],tone.lightened(.13))
   var center:=Vector3(at.x+.006,.053,at.y-.004)
   _tri(tool,center,top[k],top[j],tone.lightened(.024*float(k%3)))
  lo+=span

func _slate_junction(tool:SurfaceTool,pattern:int,size:float)->void:
 # Four independently chipped, square-ish setts create a neutral meeting
 # face for perpendicular lanes instead of privileging one strip axis.
 for row in 2:
  for col in 2:
   var i:=row*2+col
   var at:=Vector2((float(col)-.5)*size*.48,(float(row)-.5)*size*.48)
   var half:=Vector2.ONE*(size*.235-.006)
   var tint:=SLATE.lightened(.042*float(posmod(i*3+pattern,4)))
   var low:=_sheet_ring(at,half,-.015,.035,float(i+pattern))
   var lip:=_sheet_ring(at,half,.018,.041,float(i+pattern))
   var top:=_sheet_ring(at,half*.94,.048,.040,float(i+pattern))
   for k in 8:
    var j:=(k+1)%8
    _quad(tool,low[k],low[j],lip[j],lip[k],tint.darkened(.20))
    _quad(tool,lip[k],lip[j],top[j],top[k],tint.darkened(.07))
    _tri(tool,Vector3(at.x,.049,at.y),top[k],top[j],tint.lightened(.065))

func _river_ring(at:Vector2,span:Vector2,y:float,scale:float,phase:float,points:int) -> PackedVector3Array:
 var ring:=PackedVector3Array()
 for k in points:
  var a:=TAU*float(k)/points
  var p:=Vector2.from_angle(a)
  p*=scale*(1.+cos(float(k)*2.24+phase)*.084)
  p=(p*span).rotated(phase*.33)
  ring.append(Vector3(at.x+p.x,y+sin(float(k)*.83+phase)*.002,at.y+p.y))
 return ring

func _pebble(tool:SurfaceTool,at:Vector2,span:Vector2,rise:float,index:int) -> void:
 var n:=9
 var phase:=float(index)*1.47
 var soil:=_river_ring(at,span,-.027,.63,phase,n)
 var waist:=_river_ring(at,span,.012,.99,phase,n)
 var shoulder:=_river_ring(at,span,rise*.69,.86,phase,n)
 var crown:=_river_ring(at,span,rise,.51,phase,n)
 var color:Color=GRIT[posmod(index,GRIT.size())].lerp(CINDER,.17)
 for i in n:
  var j:=(i+1)%n
  _quad(tool,soil[i],soil[j],waist[j],waist[i],color.darkened(.25))
  _quad(tool,waist[i],waist[j],shoulder[j],shoulder[i],color.darkened(.12))
  _quad(tool,shoulder[i],shoulder[j],crown[j],crown[i],color.lightened(.087))
  _tri(tool,Vector3(at.x+.008,rise+.003,at.y-.009),crown[i],crown[j],color.lightened(.08))

func _cobble(tool:SurfaceTool,pattern:int,size:float) -> void:
 # Different bands ripple through the same square tile; reading as a
 # trail of river stones matters more than showing the .75 m grid.
 var scale:=size/.75
 var counts:Vector3i=[Vector3i(3,2,3),Vector3i(3,4,3),Vector3i(2,3,3)][pattern]
 for row in 3:
  var count:=counts[row]
  var stride:=.253 if count==2 else (.213 if count==3 else .155)
  var wander:=sin(float(pattern*3+row)*2.21)*.036
  for col in count:
   var index:=pattern*13+row*4+col
   var wiggle_x:=sin(float(index)*4.07)*.012
   var wiggle_z:=cos(float(index)*2.38)*.020
   var x:=(float(col)-.5*float(count-1))*stride+wiggle_x+wander
   var z:=(float(row)-1.)*.217+wiggle_z
   var span_x:=.060 if count==4 else (.104 if count==2 else .082)
   var span:=Vector2(span_x+.010*float(index%3),.074+.010*float(posmod(index+2,3)))
   _pebble(tool,Vector2(x,z)*scale,span*scale,.041+.0065*float(posmod(index,4)),index)
