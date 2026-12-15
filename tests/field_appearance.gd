extends SceneTree

# Test the actual shell and attachments, not the equations used to build them.
const Avatar:=preload("res://scripts/field_avatar.gd")
var checks:=0
var failures:=0

func _initialize() -> void:
 call_deferred("_run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func on_skin(body: MeshInstance3D,feature: Node3D) -> bool:
 if not body:return false
 var faces:=body.mesh.get_faces()
 var point:=body.to_local(feature.global_position)
 for i in range(0,faces.size(),3):
  var hit=Geometry3D.segment_intersects_triangle(point+Vector3.BACK*.04,point+Vector3.FORWARD*.04,faces[i],faces[i+1],faces[i+2])
  if hit!=null and body.to_global(hit).distance_to(feature.global_position)<.005:return true
 return false

func _run() -> void:
 var a:=Avatar.new()
 root.add_child(a)
 a.build()
 var triangles:=0
 var surfaces:=0
 var body: MeshInstance3D
 for part: MeshInstance3D in a.find_children("*","MeshInstance3D",true,false):
  if not part.is_visible_in_tree():continue
  triangles+=part.mesh.get_faces().size()/3
  surfaces+=part.mesh.get_surface_count()
  if part.material_override is ShaderMaterial and part.get_parent()==a.trunk:body=part
 check(triangles>0 and triangles<=16000 and surfaces<=26,"visible idle avatar mesh budget")
 var leaves:=a.head.get_node("TwinSprout") as MeshInstance3D
 check(leaves.get_aabb().size.x>.30 and leaves.get_aabb().size.z>.08,"sprout silhouette from front and side")
 var pack:=a.trunk.get_node("SeedSatchel") as MeshInstance3D
 check(pack.get_aabb().position.z<-.35 and pack.get_aabb().end.z>.25,"bag and chest strap")
 for side in 2:
  check(a.hands[side].has_node("FieldGlove"),"hand attachment")
  for j in [1,2]:
   var found:=false
   for joint: BoneAttachment3D in a.skeleton.find_children("*","BoneAttachment3D",true,false):
    if joint.bone_idx==a.leg_bones[side]+j:
     found=joint.has_node("KnitCuff" if j==1 else "AcornBoot")
   check(found,"independent boot and sock joints")
 a.trunk.rotation=Vector3(.37,-.19,.11)
 a.head.rotation=Vector3(-.20,.28,-.14)
 for feature in [a.eyes[0],a.eyes[1],a.mouth,a.effort_mouth]:
  check(on_skin(body,feature),"face stays on the shell when nodding and turning")
 a.free()
 print("FIELD APPEARANCE checks=",checks," failures=",failures," triangles=",triangles," surfaces=",surfaces)
 quit(0 if failures==0 else 1)
