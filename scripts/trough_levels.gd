extends RefCounted

var world: Node3D
var contents: Array[Dictionary]=[]

func setup(land: Node3D) -> void:
 world=land
 for facility in world.facilities:
  var root: Node3D=facility["node"];root.set_meta("batchable",false)
  for mesh in root.find_children("*","MeshInstance3D",true,false):
   var source: Material=mesh.mesh.surface_get_material(0)
   var label:=source.resource_name.to_lower()
   var content: bool=("water" in label) if facility["role"]=="water" else ("hay" in label or "fodder" in label or "grain" in label or "feed_chunks" in label)
   if not content:continue
   # Exported meshes are separated by material, with applied transforms. Their
   # own content AABB provides the bottom, not the wooden trough's origin.
   var box: AABB=mesh.mesh.get_aabb()
   contents.append({"node":mesh,"role":facility["role"],"zone":facility["zone"],"base":mesh.transform,"floor":box.position.y,"depth":box.size.y})
 tick()

func tick() -> void:
 for row in contents:
  var mesh: MeshInstance3D=row["node"]
  var level:=clampf(Farm.zone_supply(row["zone"],row["role"])/100.,0.,1.)
  mesh.visible=level>.003
  var transform: Transform3D=row["base"]
  if row["role"]=="water":
   transform.origin.y-=(1.-level)*.12
  else:
   var factor:=maxf(.015,level)
   transform.basis=transform.basis.scaled(Vector3(1,factor,1))
   transform.origin.y+=float(row["floor"])*(1.-factor)
  mesh.transform=transform
