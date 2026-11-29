extends RefCounted

static var meshes: Dictionary={}

static func prepare(source: ArrayMesh) -> ArrayMesh:
 var key:=source.get_instance_id()
 if meshes.has(key):return meshes[key]
 var result:=ArrayMesh.new();result.blend_shape_mode=source.blend_shape_mode
 for i in source.get_blend_shape_count():result.add_blend_shape(source.get_blend_shape_name(i))
 var bounds:=source.get_aabb()
 for i in source.get_surface_count():
  var arrays:=source.surface_get_arrays(i)
  var positions: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var coordinates:=PackedFloat32Array();coordinates.resize(positions.size()*3)
  for j in positions.size():
   var p: Vector3=(positions[j]-bounds.position)/bounds.size.max(Vector3.ONE*.00001)
   coordinates[j*3]=p.x;coordinates[j*3+1]=p.y;coordinates[j*3+2]=p.z
  # CUSTOM0 is bind-pose data. VERTEX has already passed through these imported
  # rigs' centimetre/axis conversion by the time the vertex shader runs.
  arrays[Mesh.ARRAY_CUSTOM0]=coordinates
  var flags:=source.surface_get_format(i)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
  flags|=Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
  result.add_surface_from_arrays(source.surface_get_primitive_type(i),arrays,source.surface_get_blend_shape_arrays(i),{},flags)
  result.surface_set_material(i,source.surface_get_material(i))
 result.custom_aabb=bounds
 meshes[key]=result;return result

