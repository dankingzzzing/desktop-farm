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
  # The same seeded chip perturbation follows each tier, so edges stay joined.
  var nudge:=Vector2(sin(float(i)*2.33+tuck),cos(float(i)*1.41+tuck))*.0028
  points.append(Vector3(at.x+p.x+nudge.x,y+sin(float(i)*1.71+tuck)*.0017,at.y+p.y+nudge.y))
 return points

# One buried stone with a shallow chipped bevel, rather than several stacked
# sheets. Keep the existing local tile footprint and a readable 42–47 mm crown.
func _slate_block(tool:SurfaceTool,at:Vector2,half:Vector2,tint:Color,phase:float,top_y:float)->void:
 var chip:=.014+.013*(.5+.5*sin(phase*1.17))
 var low:=_sheet_ring(at,half*.974,-.018,chip,phase)
 var shoulder:=_sheet_ring(at,half,.012,chip+.007,phase)
 var top:=_sheet_ring(at+Vector2(.004,-.002),half*.95,top_y,chip+.01,phase)
 for k in 8:
  var j:=(k+1)%8
  var side:=tint.darkened(.18+.018*cos(phase+float(k)*1.7))
  _quad(tool,low[k],low[j],shoulder[j],shoulder[k],side)
  _quad(tool,shoulder[k],shoulder[j],top[j],top[k],tint.darkened(.045))
  var center:=Vector3(at.x+.004,top_y+.0008,at.y-.002)
  _tri(tool,center,top[k],top[j],tint.lightened(.008*float(k%3)))

func _slate(tool:SurfaceTool,pattern:int,size:float) -> void:
 # Vary coursing and chipped corners; branches use the same stone construction
 # at a different aspect ratio. Their visible top emerges ~3cm from the bed.
 var weights:=PackedFloat32Array([.30,.34,.36])
 match pattern:
  1:weights=PackedFloat32Array([.35,.29,.36])
  2:weights=PackedFloat32Array([.38,.32,.30])
 var lo:=-size*.5
 for i in weights.size():
  var span:=weights[i]*size
  var phase:=float(pattern*5+i*3)+.3
  var at:=Vector2((float(posmod(i+pattern,3))-1.)*.011,lo+span*.5)
  var half:=Vector2(size*.472-.010*float((i+pattern)%2),span*.5-.009)
  var tone:=SLATE.lightened(.035*float(posmod(i*3+pattern,4)))
  var height:=.043+.003*float(posmod(i+pattern,2))
  _slate_block(tool,at,half,tone,phase,height)
  lo+=span

func _slate_junction(tool:SurfaceTool,pattern:int,size:float)->void:
 # Four subtly different footprint setts meeting perpendicular courses.
 # No directional privilege, identical buried slab structure to the straight.
 for row in 2:
  for col in 2:
   var i:=row*2+col
   var phase:=float(i*3+pattern*7)+.5
   var at:=Vector2((float(col)-.5)*size*.48,(float(row)-.5)*size*.48)
   var half:=Vector2(size*.234-.003*cos(phase),size*.234-.003*sin(phase))
   var tint:=SLATE.lightened(.034*float(posmod(i*3+pattern,4)))
   _slate_block(tool,at,half,tint,phase,.042+.004*float(posmod(i+pattern,2)))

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
