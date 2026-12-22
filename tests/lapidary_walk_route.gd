extends RefCounted
## Route from the existing F7 spawn around the established farm obstacles.
## The actual workbench target is taken from its live scene transform.
static func to_workshop(shop:Node3D)->Array[Vector2]:
 var entrance:Vector3=shop.approach_point()
 var goal:=Vector2(entrance.x,entrance.z)
 if shop.get("large_hall")==true:
  return [Vector2(-.50,10.70),Vector2(-.50,13.70),Vector2(-.50,18.65),Vector2(7.44,18.65),Vector2(7.26,14.45),goal]
 if shop.global_basis.z.dot(Vector3.RIGHT)>.999:
  return [Vector2(-.50,10.70),Vector2(-.50,13.70),Vector2(-.50,17.30),Vector2(7.44,17.30),Vector2(7.26,14.45),goal]
 return [Vector2(-.50,10.70),Vector2(-.50,13.70),Vector2(-2.90,15.80),goal]
