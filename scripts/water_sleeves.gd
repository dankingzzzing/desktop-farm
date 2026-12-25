extends RefCounted

# One pair per active camera, using the farmer's original glove and coat
# meshes. Track the actual grip targets even if full-body IK is out of reach.
var gloves: Array[MeshInstance3D]=[]
var sleeves: Array[MeshInstance3D]=[]

func pose(avatar: Node3D,grips: Array,frame: Transform3D) -> void:
 if gloves.is_empty():
  for i in 2:
   gloves.append(_part(avatar.hands[i].get_node("FieldGlove"),avatar.get_parent()))
   var sleeve:MeshInstance3D=avatar.make_water_sleeve(i)
   avatar.get_parent().add_child(sleeve)
   sleeves.append(sleeve)
 for i in 2:
  var wrist: Vector3=grips[i].global_position
  var shoulder:=frame*Vector3(float(i*2-1)*.36,.215,-.18)
  var back:=shoulder-wrist
  var length:=maxf(.09,back.length())
  var axis:=back.normalized()
  var turn:=frame.basis*Basis(Quaternion(Vector3.UP,frame.basis.inverse()*axis))
  gloves[i].global_transform=Transform3D(turn,wrist)
  # Extend into the cuff; leave the grip itself unobscured.
  var scale:=Vector3(.132,length+.015,.132)
  sleeves[i].global_transform=Transform3D(turn*Basis.from_scale(scale),wrist+axis*(length*.5+.037))
  gloves[i].show()
  sleeves[i].show()

func _part(source: MeshInstance3D,parent: Node3D) -> MeshInstance3D:
 var part:=MeshInstance3D.new()
 part.mesh=source.mesh
 part.material_override=source.material_override
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(part)
 return part

func hide() -> void:
 for part in gloves:part.hide()
 for part in sleeves:part.hide()
