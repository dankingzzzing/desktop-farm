extends RefCounted
## CC0 stone outline adapted from KernelCAD Stone Slab, lower course only.
## Eight shoulder/top landmarks from that mesh, normalized to the existing
## .34 × .30 m paving envelope; open code keeps it usable on a cold launch.
## https://kernelcad.com/catalog/nature/stone-slab/
const SHOULDER := [
 Vector2(595.234,177.519),Vector2(481.082,-143.475),Vector2(213.480,-371.078),Vector2(-228.916,-397.910),
 Vector2(-586.299,-174.854),Vector2(-610.381,182.036),Vector2(-257.080,446.865),Vector2(254.858,443.003)]
const CROWN := [
 Vector2(389.744,116.235),Vector2(518.359,-154.592),Vector2(204.631,-355.696),Vector2(-191.889,-333.548),
 Vector2(-431.510,-128.691),Vector2(-404.376,120.599),Vector2(-160.157,278.390),Vector2(158.010,274.659)]
const MIN := Vector2(-610.381,-397.910)
const SPAN := Vector2(1205.615,844.775)
const WIDTH := .34
const DEPTH := .30
const STEP_Y := .048

var _variants: Array[ArrayMesh]=[]

func mesh_for(row: int,col: int) -> ArrayMesh:
 if _variants.is_empty():
  for style in 5:_variants.append(_make(style))
 if row==1 and col in [2,3,4,5]:return _variants[posmod(col,2)]
 return _variants[2+posmod(col*2+row+(1 if row==2 and col>4 else 0),3)]

func _section(working: Array,style:int,y:float,is_crown:=false) -> PackedVector3Array:
 var points:=PackedVector3Array()
 var perimeter:=PackedVector2Array()
 for i in working.size():
  var p:Vector2=(working[i]-MIN)/SPAN-Vector2(.5,.5)
  # Pull neither section outside the former tile. Wear breaks at the ends
  # of a patterned court, while shaped treads align across the centre.
  if style%2==1:p.x=-p.x
  if style<2:
   p=p.lerp(Vector2(signf(p.x)*(.40 if is_crown else .47),signf(p.y)*(.35 if is_crown else .44)),.20)
  if style==3 and i==4:p.x+= .09 if p.x<0. else -.09
  if style==4 and i==2:p.y+=.06 if p.y<0. else -.06
  perimeter.append(p*Vector2(WIDTH,DEPTH))
 # Two points near each old corner round the silhouette, not just normals.
 for i in perimeter.size():
  var p:=perimeter[i]
  var step:=.14 if style<2 else .20
  for neighbor in [perimeter[posmod(i-1,perimeter.size())],perimeter[(i+1)%perimeter.size()]]:
   var q:=p.lerp(neighbor,step)
   var h:=y+(cos(float(i)*1.47+float(style))* .0024 if is_crown else 0.)
   points.append(Vector3(q.x,h,q.y))
 if style%2==1:points.reverse()
 return points

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ink:Color) -> void:
 var normal:=(c-a).cross(b-a).normalized()
 if normal.is_zero_approx():return
 for v in [a,b,c]:
  st.set_normal(normal)
  st.set_color(ink)
  st.add_vertex(v)

func _make(style: int) -> ArrayMesh:
 var stone:Color=[Color("aca078"),Color("b4a27e"),Color("a49b7d"),Color("aba27d"),Color("a39472")][style]
 var base:=_section(SHOULDER,style,.014)
 var shoulder:=_section(SHOULDER,style,.029)
 var crown:=_section(CROWN,style,STEP_Y,true)
 # Do not shrink the bottom below grade; the placed stone must meet soil,
 # even at the crown's chamfer. Cap and socket are the same volume.
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var centre:=Vector3(0.,STEP_Y+.001,0.)
 for i in crown.size():
  var j:=(i+1)%crown.size()
  var foot_a:=Vector3(base[i].x*.90,-.027,base[i].z*.90)
  var foot_b:=Vector3(base[j].x*.90,-.027,base[j].z*.90)
  var shade:=.12+.045*float(i%3)
  var side:=stone.darkened(shade+.08)
  _tri(st,foot_a,shoulder[i],shoulder[j],side)
  _tri(st,foot_a,shoulder[j],foot_b,side)
  var bevel:=stone.lerp(Color("dfcfa7"),.15+.05*float(i%4))
  _tri(st,shoulder[i],crown[i],crown[j],bevel)
  _tri(st,shoulder[i],crown[j],shoulder[j],bevel)
  var cap:=stone.lerp(Color("d0be92"),.09+.018*float(i%6))
  _tri(st,centre,crown[j],crown[i],cap)
 # One material total, with subtle grain confined to the cap. Short veins
 # use the cap's real plane so they do not float on the weathered bevel.
 for i:int in [1+style,4+style,9+style]:
  var next:int=(i+1)%crown.size()
  var a:=centre.lerp(crown[i],.56)+Vector3.UP*.00075
  var b:=centre.lerp(crown[i],.72)+Vector3.UP*.00075
  var c:=centre.lerp(crown[i].lerp(crown[next],.29),.70)+Vector3.UP*.00075
  _tri(st,a,c,b,stone.lerp(Color("dbc599"),.28))
 var matte:=StandardMaterial3D.new()
 matte.vertex_color_use_as_albedo=true
 matte.vertex_color_is_srgb=true
 matte.roughness=.94
 st.set_material(matte)
 var mesh:=st.commit()
 mesh.resource_name="CourtyardPaving_%d"%style
 return mesh
