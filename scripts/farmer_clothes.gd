extends RefCounted

const RING:=16
const DENIM:=Color("537366")
const DARK:=Color("466254")
const LIGHT:=Color("678675")
const SHIRT:=Color("dfc48c")

var points:=PackedVector3Array()
var bones:=PackedInt32Array()
var weights:=PackedFloat32Array()
var colors:=PackedColorArray()
var indices:=PackedInt32Array()

func build(rig: Skeleton3D,hips: Array[int]) -> MeshInstance3D:
 var last:=PackedInt32Array()
 for row in [Vector4(.754,.098,.098,0),Vector4(.716,.171,.111,0),Vector4(.670,.211,.121,0),Vector4(.596,.216,.138,.008),Vector4(.514,.223,.151,.008),Vector4(.454,.238,.151,.006),Vector4(.390,.232,.139,.003)]:
  var loop:=PackedInt32Array()
  for i in RING:
   var a:=float(i)*TAU/RING
   var front:=sin(a)
   var shade:=DENIM.lerp(LIGHT,maxf(0.,front)*.46).lerp(DARK,maxf(0.,-front)*.40)
   var bib:=front>.42 and absf(cos(a))<.85
   if row.x>.64:
    shade=shade.lerp(SHIRT,smoothstep(.635,.721,row.x+(.0 if not bib else -.043)))
   var blend:=smoothstep(.515,.388,row.x)*.76
   loop.append(_vertex(Vector3(cos(a)*row.y,row.x,row.w+front*row.z),0,hips[0 if cos(a)<0. else 1],blend,shade))
  if not last.is_empty():_bridge(last,loop)
  last=loop
 var seam:=PackedInt32Array()
 for i in range(1,8):
  var ratio:=float(i)/8.
  seam.append(_vertex(Vector3(0.,.39-.071*sin(ratio*PI),lerpf(.142,-.136,ratio)),0,0,0.,DARK))
 for side in 2:
  var start:=4 if side==0 else 12
  var angle:=PI*.5 if side==0 else -PI*.5
  var loop:=PackedInt32Array()
  for j in 9:loop.append(last[(start+j)%RING])
  for j in 7:loop.append(seam[6-j if side==0 else j])
  var x: float=-.115 if side==0 else .115
  var hip:=hips[side]
  for row in [Vector4(.325,.104,.118,.18),Vector4(.282,.095,.111,.39),Vector4(.238,.087,.098,.65),Vector4(.195,.081,.091,.89),Vector4(.144,.073,.084,1),Vector4(.087,.065,.075,1),Vector4(.067,.065,.075,1)]:
   var next:=PackedInt32Array()
   for i in RING:
    var a:=angle+float(i)*TAU/RING
    var shade:=DARK if row.x<.093 else DENIM.lerp(LIGHT,maxf(0.,sin(a))*.42)
    next.append(_vertex(Vector3(x+cos(a)*row.y,row.x,sin(a)*row.z),hip,hip+1,row.w,shade))
   _bridge(loop,next)
   loop=next
 var builder:=SurfaceTool.new()
 builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in points.size():
  builder.set_smooth_group(0)
  builder.set_color(colors[i])
  builder.set_bones(bones.slice(i*4,i*4+4))
  builder.set_weights(weights.slice(i*4,i*4+4))
  builder.add_vertex(points[i])
 for i in indices:builder.add_index(i)
 builder.generate_normals()
 var body:=MeshInstance3D.new()
 body.name="TailoredOveralls"
 body.mesh=builder.commit()
 body.custom_aabb=AABB(Vector3(-.6,-.2,-.62),Vector3(1.2,1.4,1.24))
 var cloth:=StandardMaterial3D.new()
 cloth.vertex_color_use_as_albedo=true
 cloth.vertex_color_is_srgb=true
 cloth.roughness=.93
 body.material_override=cloth
 rig.get_parent().add_child(body)
 body.skeleton=body.get_path_to(rig)
 var skin:=Skin.new()
 for i in rig.get_bone_count():skin.add_bind(i,rig.get_bone_global_rest(i).affine_inverse())
 body.skin=skin
 return body

func _vertex(point: Vector3,a: int,b: int,mix_amount: float,shade: Color) -> int:
 var index:=points.size()
 points.append(point)
 colors.append(shade)
 bones.append_array(PackedInt32Array([a,b,0,0]))
 weights.append_array(PackedFloat32Array([1.-mix_amount,mix_amount,0,0]))
 return index

func _bridge(upper: PackedInt32Array,lower: PackedInt32Array) -> void:
 for i in RING:
  var j:=(i+1)%RING
  indices.append_array(PackedInt32Array([upper[i],lower[i],lower[j],upper[i],lower[j],upper[j]]))

static func boot(material: Material) -> MeshInstance3D:
 var builder:=SurfaceTool.new()
 builder.begin(Mesh.PRIMITIVE_TRIANGLES)
 var profiles: Array[Vector4]=[Vector4(-.088,.025,.036,.055),Vector4(-.073,.063,.049,.075),Vector4(-.038,.071,.060,.087),Vector4(.032,.073,.058,.083),Vector4(.104,.069,.046,.074),Vector4(.155,.059,.031,.065),Vector4(.174,.029,.018,.052),Vector4(.178,.006,.004,.037)]
 const N:=12
 for z in profiles.size():
  var row:=profiles[z]
  for i in N:
   var a:=i*TAU/N
   var position:=Vector3(cos(a)*row.y,maxf(-.060,sin(a)*row.z-.019),row.x)
   builder.set_smooth_group(0)
   builder.set_color(Color("514032") if position.y<-.045 else Color("866447"))
   builder.add_vertex(position)
 for z in profiles.size()-1:
  for i in N:
   var a:=z*N+i
   var b:=z*N+(i+1)%N
   builder.add_index(a);builder.add_index(a+N);builder.add_index(b+N)
   builder.add_index(a);builder.add_index(b+N);builder.add_index(b)
 builder.generate_normals()
 var node:=MeshInstance3D.new()
 node.mesh=builder.commit()
 var leather:=material.duplicate() as StandardMaterial3D
 leather.vertex_color_use_as_albedo=true;leather.vertex_color_is_srgb=true
 leather.albedo_color=Color.WHITE
 leather.cull_mode=BaseMaterial3D.CULL_DISABLED
 node.material_override=leather
 return node
