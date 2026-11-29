extends RefCounted

# Broad boxes reject most props cheaply. A click that survives uses actual mesh
# faces, so the empty space under a large warehouse roof cannot steal a hive click.
static var _faces: Dictionary={}
static func distance(prop: Node3D,origin: Vector3,direction: Vector3,nearest: float=INF) -> float:
 for child in prop.get_children():
  if child is Node3D:nearest=minf(nearest,distance(child,origin,direction,nearest))
 if not prop is MeshInstance3D or not prop.mesh or not prop.is_visible_in_tree():return nearest
 var cutaway=prop.get_instance_shader_parameter("roof_cutaway")
 if cutaway!=null and float(cutaway)>.5:return nearest
 var inverse=prop.global_transform.affine_inverse();var start=inverse*origin;var vector=(inverse.basis*direction).normalized()
 var broad=prop.mesh.get_aabb().intersects_ray(start,vector)
 if broad==null:return nearest
 if origin.distance_to(prop.global_transform*broad)>nearest:return nearest
 var id=prop.mesh.get_instance_id()
 if not _faces.has(id):_faces[id]=prop.mesh.get_faces()
 var vertices: PackedVector3Array=_faces[id]
 for i in range(0,vertices.size(),3):
  var point=Geometry3D.ray_intersects_triangle(start,vector,vertices[i],vertices[i+1],vertices[i+2])
  if point!=null:nearest=minf(nearest,origin.distance_to(prop.global_transform*point))
 return nearest
