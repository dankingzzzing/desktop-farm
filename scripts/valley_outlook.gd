extends RefCounted

# From the end of the garden lane a clear notch between two stands leads the
# eye to the mountains. Two uneven, wind-trained clumps frame that opening.
# Coordinates, height and spread are independent of the wilderness RNG.
const BIRCHES:=[
 Vector4(36.55,-6.03, .74,.72), Vector4(37.85,-4.67,1.09, .94),
 Vector4(36.79,-2.72, .53,.68)]
const OAKS:=[Vector4(37.65,7.14,.89,1.11),Vector4(39.42,10.33,.53,.69)]
# Field-edge daisies follow the light rather than filling the whole perimeter.
# Each entry describes a pocket's centre, spread along the bank and peak height.
const DRIFTS := [
 Vector4(36.23,-5.28,1.14,.78), Vector4(36.98,-3.51,1.35,1.06),
 Vector4(35.98,-2.54, .63,.56), Vector4(37.60, .06, .33,.54),
 Vector4(37.95,3.90, .36,.61), Vector4(37.83, 6.92,1.15,1.01),
 Vector4(36.17, 7.87, .84,.63), Vector4(37.97, 9.06,1.07,.83),
 Vector4(38.26,10.65, .58,.52)]
const FADE:=Vector2(32.,44.)

var rng:=RandomNumberGenerator.new()
var surface:=SurfaceTool.new()
var root: Vector3

func build(world: Node3D,shape: Callable) -> void:
 # Keep the GLB's original wind shader, field collision index and spatial
 # instancing. Never move a random forest tree or change its random sequence.
 for b: Vector4 in BIRCHES+OAKS:
  var p:=Vector2(b.x,b.y)
  var asset:="oak_1" if BIRCHES.has(b) else "oak_0"
  var tree: Node3D=world.model(asset,world.ground_position(p)-Vector3.UP*.055,b.w,p.x*2.1+p.y)
  shape.call(tree,b.z/b.w,1.,Vector2(-.085,.068*sin(p.y))*b.z/b.w)
  for part in tree.find_children("*","MeshInstance3D",true,false):
   part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for bed: Vector4 in DRIFTS:
  var centre:=Vector2(bed.x,bed.y)
  rng.seed=hash(centre)^47821
  var count:=ceili(8.*bed.z)
  for i in count:
   var offset:=Vector2.from_angle(i*2.40)*sqrt(float(i)/count)
   var p:=centre+(offset*Vector2(.47,bed.z)).rotated(.28*cos(centre.y))
   root=world.ground_position(p)-Vector3.UP*.085
   var height: float=bed.w*(1.-.4*offset.length_squared())*rng.randf_range(.78,1.19)
   _flower(height)
   if i%2==0:_rosette(height)
 surface.index()
 var mat:=ShaderMaterial.new()
 mat.shader=preload("res://shaders/meadow_margins.gdshader")
 mat.set_shader_parameter("distance_fade",FADE)
 world._foliage_materials.append(mat)
 var patch:=MeshInstance3D.new()
 patch.name="WindbreakDaisies"
 patch.mesh=surface.commit()
 patch.material_override=mat
 patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 patch.extra_cull_margin=.24
 patch.visibility_range_end=FADE.y+1.+patch.mesh.get_aabb().size.length()*.5
 world.ground_root.add_child(patch)

# A low fringe ties each cluster into the slope, rather than leaving stems
# evenly spaced in bare grass.
func _rosette(h: float) -> void:
 var offset:=rng.randf()*TAU
 var tint:=Color("547449").lerp(Color("a5ad52"),rng.randf())
 for i in 9:
  var ray:=Vector3.LEFT.rotated(Vector3.UP,offset+i*2.4)
  var span:=h*rng.randf_range(.37,.77)
  var side:=ray.cross(Vector3.UP)*span*.13
  var middle:=root+(ray*.39+Vector3.UP*.50)*span
  var fold:=middle+Vector3.UP*span*.09
  var tip:=root+(ray*.84+Vector3.UP*rng.randf_range(.31,.87))*span
  _quad(root,middle-side,tip,fold,tint)
  _quad(root,fold,tip,middle+side,tint.lightened(.09))

# Heads tilt west toward the farm. Fold the leaves and splay the petals.
func _flower(h: float) -> void:
 var yaw:=rng.randf_range(-1.16,1.16)
 var lean:=Vector3.LEFT.rotated(Vector3.UP,yaw)
 var bend:=root+Vector3.UP*h*.56+lean*h*.04
 var head:=root+Vector3.UP*h+lean*h*.16
 var green:=Color("437744").lerp(Color("89aa48"),rng.randf())
 for axis in [Vector3.RIGHT,Vector3.BACK]:
  var w: Vector3=axis*.014*h
  _quad(root-w,root+w,bend+w,bend-w,green.darkened(.12))
  _quad(bend-w,bend+w,head+w,head-w,green)
 for i in 5:
  var axis:=lean.rotated(Vector3.UP,i*2.4)
  var side:=axis.cross(Vector3.UP)*h*.095
  var foot:=root.lerp(bend,.26+.18*i)
  var ridge:=foot+(axis*.14+Vector3.UP*.14)*h
  var tip:=foot+(axis*.36+Vector3.UP*.12)*h
  var mid:=ridge-Vector3.UP*h*.037
  _quad(foot,mid-side,tip,ridge,green)
  _quad(foot,ridge,tip,mid+side,green.lightened(.13))
 var normal:=(lean+Vector3.UP*rng.randf_range(.36,1.6)).normalized()
 var radius:=.09+h*.075
 var start:=normal.cross(Vector3.UP).normalized()*radius
 var gold:=Color("f2a22d").lerp(Color("fff0a2"),rng.randf())
 for i in 9:
  var ray:=start.rotated(normal,TAU*i/9.)
  var tangent:=ray.cross(normal)
  var inner:=head+ray*.39
  var lip:=head+ray+normal*radius*(.20+.12*cos(4.*i))
  _tri(head+normal*radius*.14,inner,head+ray.rotated(normal,TAU/9.)*.39,Color("86451e").lightened(.05+.045*cos(i)))
  var tint:=gold.lightened(.04+.05*sin(i*4.))
  _quad(inner-tangent*.155,inner+tangent*.155,lip+tangent*.232,lip-tangent*.232,tint)
  _tri(lip-tangent*.232,lip+tangent*.232,lip+ray*.116,tint.lightened(.23))
  # The pollen sits just above the shallow cone; scale it with the bloom,
  # not with an absolute offset, even on the smallest ridge flowers.
  if i%2==1:
   var seed:=head+ray*.215+normal*radius*.091
   _tri(seed+ray*.058,seed-ray*.054+tangent*.05,seed-ray*.054-tangent*.05,Color("e79f34"))

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
 _tri(a,b,c,tint)
 _tri(a,c,d,tint)

func _tri(a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
 surface.set_color(tint.srgb_to_linear())
 surface.set_uv2(Vector2(root.x,root.z))
 for p in [a,b,c]:
  surface.set_uv(Vector2(root.y,p.y-root.y))
  surface.add_vertex(p)
