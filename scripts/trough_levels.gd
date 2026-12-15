extends RefCounted

const Trim:=preload("res://scripts/trough_trim.gd")
var world: Node3D
var contents: Array[Dictionary]=[]

func setup(land: Node3D) -> void:
 world=land
 var trim_meshes: Dictionary={}
 for facility in world.facilities:
  var root: Node3D=facility["node"];root.set_meta("batchable",false)
  var model: String=facility["model"]
  var first:=contents.size()
  var bottom:=INF
  for mesh in root.find_children("*","MeshInstance3D",true,false):
   var source: Material=mesh.mesh.surface_get_material(0)
   var label:=source.resource_name.to_lower()
   var content: bool=("water" in label) if facility["role"]=="water" else ("hay" in label or "fodder" in label or "grain" in label or "feed_chunks" in label)
   if not content:continue
   # Each GLB separates grain, vegetables and leaves by material. Compress
   # the entire serving around one floor, not each garnish around itself.
   var box: AABB=mesh.transform*mesh.mesh.get_aabb()
   bottom=minf(bottom,box.position.y)
   # The wooden trough has a floating surface; ceramic bowls have water
   # starting at their inner base, so a 12 cm fall would bury it entirely.
   var base: Transform3D=mesh.transform
   if model=="trough_feed":
    # The loose hay and garnish shared an offset footprint, clipping out
    # through the boards. Fit them together inside the 1.97 × .68 opening.
    base.basis=base.basis.scaled(Vector3(.92,1.,.70))
    base.origin.z-=.021
   contents.append({"node":mesh,"role":facility["role"],"zone":facility["zone"],"base":base,"floating":model=="trough_water"})
  for i in range(first,contents.size()):contents[i]["floor"]=bottom
  if not trim_meshes.has(model):trim_meshes[model]=Trim.new().make(model)
  if trim_meshes[model]:
   var trim:=MeshInstance3D.new()
   trim.name="VesselTrim"
   trim.mesh=trim_meshes[model]
   trim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   trim.visibility_range_end=18.
   trim.visibility_range_end_margin=1.
   root.add_child(trim)
 tick()

func tick() -> void:
 for row in contents:
  var mesh: MeshInstance3D=row["node"]
  var level:=clampf(Farm.zone_supply(row["zone"],row["role"])/100.,0.,1.)
  mesh.visible=level>.003
  var transform: Transform3D=row["base"]
  if row["floating"]:
   transform.origin.y-=(1.-level)*.12
  else:
   var factor:=maxf(.015,level)
   transform.basis=transform.basis.scaled(Vector3(1,factor,1))
   transform.origin.y=lerpf(row["floor"],transform.origin.y,factor)
  mesh.transform=transform
