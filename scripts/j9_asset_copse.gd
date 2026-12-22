extends RefCounted
## Batch authored assets by surface. Actual hierarchy, material, pivot and LOD are preserved.
static func place(parent:Node3D,asset:String,transforms:Array[Transform3D],distance:float=0.)->void:
 if transforms.is_empty():return
 var packed:PackedScene=load("res://assets/environment/%s.glb"%asset)
 var sample:Node3D=packed.instantiate()
 for n:MeshInstance3D in sample.find_children("*","MeshInstance3D",true,false):
  if n.mesh==null:continue
  var local:=n.transform
  var cursor:=n.get_parent() as Node3D
  while cursor!=null and cursor!=sample:local=cursor.transform*local;cursor=cursor.get_parent() as Node3D
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=n.mesh;mm.instance_count=transforms.size()
  for i in transforms.size():mm.set_instance_transform(i,transforms[i]*sample.transform*local)
  var cluster:=MultiMeshInstance3D.new();cluster.name=asset;cluster.multimesh=mm;cluster.visibility_range_end=distance;cluster.visibility_range_end_margin=minf(14.,distance*.10)
  parent.add_child(cluster)
 sample.free()
static func at(p:Vector3,scale_:Vector3,yaw:float)->Transform3D:
 return Transform3D(Basis(Vector3.UP,yaw).scaled(scale_),p)
