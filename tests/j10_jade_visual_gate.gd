extends "res://tests/j9_jade_route.gd"
## Extra low-angle contact evidence; ordinary gameplay recording uses a
## separate, witness-free runner. Do not alter the archived J9 route.
func camera_witness(marker:String,p:Vector3,t:Vector3,f:float,performance_:bool=false)->void:
 await super.camera_witness(marker,p,t,f,performance_)
 if marker!="05-close-face":return
 var left:=saw.get("piece") as MeshInstance3D
 var right:=saw.rig.get_node_or_null("CompanionCut") as MeshInstance3D
 if not is_instance_valid(left) or not is_instance_valid(right):return
 var inv:=bench.global_transform.affine_inverse()
 var extent:AABB=(inv*left.global_transform)*left.get_aabb()
 extent=extent.merge((inv*right.global_transform)*right.get_aabb())
 var center:=extent.get_center()
 await super.camera_witness("j9-j10-contact-side",center+Vector3(-.41,.12,.72),center-Vector3.UP*.018,38.)
