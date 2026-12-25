extends RefCounted

# One continuous loft, not a pair of rigid balls touching at the elbow.
# The existing pivots still own every tool/IK target. A two-bone skin follows
# their transforms after carrying / oar / fishing grips have resolved.
const DEPTH:=[-.019,.002,.029,.060,.096,.125,.146,.162,.180,.201,.232,.257,.278,.297,.318]
const RADIUS:=[.028,.062,.077,.079,.075,.070,.066,.064,.062,.060,.059,.059,.061,.056,.046]
const SIDES:=18
const ELBOW:=.172
const CUFF:=Color("c8ac79")
const LIGHT:=Color("f2dba3")
const GOLD:=Color("dba963")

static func mount(arm:Node3D,side:float)->Skeleton3D:
 var rig:=Skeleton3D.new()
 rig.name="SleeveDeformer"
 arm.add_child(rig)
 rig.add_bone("Shoulder");rig.add_bone("Elbow");rig.set_bone_parent(1,0)
 var joint:=Transform3D(Basis.IDENTITY,Vector3.DOWN*ELBOW)
 rig.set_bone_rest(0,Transform3D.IDENTITY);rig.set_bone_rest(1,joint)
 rig.reset_bone_poses()
 var skin:=Skin.new()
 skin.add_bind(0,Transform3D.IDENTITY);skin.add_bind(1,joint.affine_inverse())
 var s:=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 for k in DEPTH.size():
  var d:float=DEPTH[k];var r:float=RADIUS[k]
  var t:=clampf((d+.019)/.337,0.,1.)
  var bow:=.050*sin(t*PI)+.009*t
  var center:=Vector3(side*bow,-d,.009*sin(t*PI))
  var blend:=smoothstep(.105,.235,d)
  var next:int=mini(k+1,DEPTH.size()-1);var prev:=maxi(k-1,0)
  var slope:float=(RADIUS[next]-RADIUS[prev])/(DEPTH[next]-DEPTH[prev])
  var drift:=PI*.050/.337*cos(t*PI)
  for j in SIDES:
   var a:=TAU*j/SIDES
   var ca:=cos(a);var sa:=sin(a)
   # A light longitudinal tuck, barely visible at rest but readable in profile.
   var fold:=1.+.033*cos(3.*a+.6)*sin(t*PI)
   var p:=center+Vector3(r*ca*fold,0.,r*.89*sa*fold)
   var normal:=Vector3(ca,slope+side*drift*ca,sa/.89).normalized()
   s.set_normal(normal)
   var tint:=LIGHT.lerp(GOLD,.23*t+.065*cos(a+.2))
   if k==12:tint=CUFF
   s.set_color(tint)
   s.set_bones(PackedInt32Array([0,1,0,0]));s.set_weights(PackedFloat32Array([1.-blend,blend,0.,0.]))
   s.add_vertex(p)
 for k in DEPTH.size()-1:
  for j in SIDES:
   var n:=(j+1)%SIDES
   for idx in [k*SIDES+j,(k+1)*SIDES+j,k*SIDES+n,k*SIDES+n,(k+1)*SIDES+j,(k+1)*SIDES+n]:s.add_index(idx)
 var fabric:=StandardMaterial3D.new()
 fabric.vertex_color_use_as_albedo=true;fabric.vertex_color_is_srgb=true;fabric.roughness=.91
 var sleeve:=MeshInstance3D.new()
 sleeve.name="TailoredWorkSleeve";sleeve.mesh=s.commit();sleeve.material_override=fabric
 sleeve.skeleton=NodePath("..");sleeve.skin=skin
 # The local sleeve bounds include rowing/fishing's bent elbow without making
 # the character or camera collider bigger.
 sleeve.custom_aabb=AABB(Vector3(-.30,-.45,-.40),Vector3(.60,.75,.80))
 rig.add_child(sleeve)
 return rig

# Water cameras attach cloth directly between a camera-space shoulder and the
# actual rod/oar grip. Re-loft the same sleeve profile along that straight
# axis; don't copy unbound GPU skin weights or depend on child order.
static func water_copy(source: MeshInstance3D)->MeshInstance3D:
 var a:=source.mesh.surface_get_arrays(0)
 var pts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 for row in DEPTH.size():
  var centre:=Vector3.ZERO
  for j in SIDES:centre+=pts[row*SIDES+j]
  centre/=float(SIDES)
  for j in SIDES:
   var i:=row*SIDES+j
   var p:=pts[i]
   var dir:=Vector2(p.x-centre.x,p.z-centre.z).normalized()
   p=Vector3((p.x-centre.x)/.158,(p.y+.1495)/.337,(p.z-centre.z)/.141)
   var prev:=maxi(row-1,0);var next:=mini(row+1,DEPTH.size()-1)
   var slope:float=(RADIUS[next]-RADIUS[prev])/(DEPTH[next]-DEPTH[prev])
   normals[i]=Vector3(dir.x*.158,slope*.337,dir.y*.141/.89).normalized()
   pts[i]=p
 a[Mesh.ARRAY_VERTEX]=pts;a[Mesh.ARRAY_NORMAL]=normals
 a[Mesh.ARRAY_BONES]=null;a[Mesh.ARRAY_WEIGHTS]=null
 var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 var part:=MeshInstance3D.new()
 part.name="EyeLevelWorkSleeve";part.mesh=m;part.material_override=source.material_override
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return part
