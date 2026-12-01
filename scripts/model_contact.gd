extends RefCounted

static func bounds(model: Node3D) -> AABB:
 var relative:=model.global_transform.affine_inverse()
 var result:=AABB()
 var first:=true
 for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  if not part.mesh:continue
  var extent: AABB=(relative*part.global_transform)*part.get_aabb()
  result=extent if first else result.merge(extent)
  first=false
 return result

static func footprint_fits(offset: Vector2,half: Vector2,interior: Vector2,rectangular: bool) -> bool:
 var edge:=offset.abs()+half
 return (edge.x<=interior.x and edge.y<=interior.y) if rectangular else (edge/interior).length_squared()<=1.
