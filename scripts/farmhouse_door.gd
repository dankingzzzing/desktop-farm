extends Node3D
## Companion to the authored cottage. Keeping the hinge outside the house
## preserves its solid exterior AABB during the threshold animation.
const OPEN_ANGLE := -1.38
const HINGE := Vector3(-.468,.25,1.653)
const PICK := Vector3(0.,1.13,1.74)
const SAFE_STEP := Vector3(0.,0.,2.90)
const ENTRY := "farmhouse_entry"
const Craft=preload("res://scripts/mesh_craft.gd")

var house: Node3D
var pivot: Node3D
var installed:=false
var _last_basis:=Transform3D()
var amount:=0.

func setup(cottage: Node3D) -> void:
 house=cottage
 name="FarmhouseThreshold"
 var leaf: MeshInstance3D
 var gold: MeshInstance3D
 for node in house.find_children("*","MeshInstance3D",true,false):
  var key:=String(node.name).to_lower()
  if "sage" in key and "paint" in key:leaf=node as MeshInstance3D
  if "sunflower" in key:gold=node as MeshInstance3D
 if not is_instance_valid(leaf):return
 pivot=Node3D.new();pivot.name="CottageDoorHinge";add_child(pivot);pivot.position=HINGE
 var old_local:=house.global_transform.affine_inverse()*leaf.global_transform
 leaf.reparent(pivot,false);leaf.transform=Transform3D(Basis.IDENTITY,-HINGE)*old_local
 leaf.name="CottageSageDoor"
 if gold:_split_handle(gold)
 # The authored facade at z=1.525 stays solid. This narrow, shallow dark
 # reveal provides a genuine visible open threshold before the portal.
 var art:=Craft.new()
 art.box(Vector3(0.,.995,1.553),Vector3(.900,1.478,.028),"ShadowReveal",Color("342c28"))
 art.box(Vector3(0.,.267,1.600),Vector3(.892,.032,.076),"TimberThreshold",Color("b37c47"))
 art.mount(self)
 installed=true
 sync()

func _split_handle(gold: MeshInstance3D) -> void:
 var src:=gold.mesh
 if src==null or src.get_surface_count()!=1:return
 var arrays:=src.surface_get_arrays(0)
 var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var stationary:=PackedInt32Array();var knob_faces:=PackedInt32Array()
 for i in range(0,indices.size(),3):
  var handle:=true
  for j in 3:
   var v:=vertices[indices[i+j]]
   if v.y<.96 or v.y>1.122 or v.z<1.755 or v.x<.235 or v.x>.37:handle=false
  for j in 3:
   if handle:knob_faces.append(indices[i+j])
   else:stationary.append(indices[i+j])
 if knob_faces.is_empty() or stationary.is_empty():return
 var src_material:=gold.get_active_material(0)
 var retained:=ArrayMesh.new()
 arrays[Mesh.ARRAY_INDEX]=stationary
 retained.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 retained.surface_set_material(0,src.surface_get_material(0))
 gold.mesh=retained
 var local:=house.global_transform.affine_inverse()*gold.global_transform
 var draft:=SurfaceTool.new();draft.begin(Mesh.PRIMITIVE_TRIANGLES)
 var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR]!=null else PackedColorArray()
 var uvs: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
 for j in knob_faces:
  if j<normals.size():draft.set_normal(normals[j])
  if j<colors.size():draft.set_color(colors[j])
  if j<uvs.size():draft.set_uv(uvs[j])
  draft.add_vertex(vertices[j])
 draft.index()
 var knob:=MeshInstance3D.new();knob.name="CottageBrassHandle";knob.mesh=draft.commit()
 knob.material_override=src_material
 pivot.add_child(knob)
 knob.transform=Transform3D(Basis.IDENTITY,-HINGE)*local

func sync() -> void:
 if not installed or not is_instance_valid(house):return
 if house.global_transform!=_last_basis:
  _last_basis=house.global_transform
  global_transform=_last_basis
 visible=house.is_visible_in_tree()

func swing(value: float) -> void:
 amount=clampf(value,0.,1.)
 if installed:pivot.rotation.y=OPEN_ANGLE*amount

func point() -> Vector3:
 return house.to_global(PICK) if installed else Vector3.INF

func landing() -> Vector3:
 return house.to_global(SAFE_STEP) if installed else Vector3.INF

func approach(feet: Vector3) -> bool:
 if not installed or not feet.is_finite() or not house.is_visible_in_tree():return false
 var local:=house.to_local(feet)
 return absf(local.x)<.82 and local.z>2.53 and local.z<3.12 and absf(local.y)<.55
