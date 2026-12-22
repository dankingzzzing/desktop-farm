extends "res://tests/pickup_contact.gd"
## Inspect real F8 transitions on the same truck approach/shipping route as the inherited test.
func press(code:Key)->void:
 super.press(code)
 if code!=KEY_F8:return
 var forge:Node3D=game.world.forge_workshop
 var road:Node3D=game.world.service_roads
 var inner:=forge.to_global(Vector3(0,.08,.50))
 var eye:=forge.to_global(Vector3(0,1.42,4.0))
 var dir:=eye.direction_to(forge.to_global(Vector3(0,1.26,.0)))
 if game.desktop_mode:
  var forge_draw:=0;var road_draw:=0
  for n:GeometryInstance3D in forge.find_children("*","GeometryInstance3D",true,false):
   if n.is_visible_in_tree():forge_draw+=1
  for n:GeometryInstance3D in road.find_children("*","GeometryInstance3D",true,false):
   if n.is_visible_in_tree():road_draw+=1
  check(forge_draw==0 and road_draw==0,"F8 renders zero outlying forge or logistics meshes")
  check(not forge.can_use_from(inner) and forge.selection_distance(eye,dir,34.)==34.,"hidden forge cannot be picked or entered through its full-world doorway")
  check(not game.forge_station.enter(true) and not game.forge_station.active,"no panorama route opens the hidden forge")
  if road.installed:check(not road.region.enabled and road.body.collision_layer==0,"compact yard road participates in neither navigation nor collision")
 else:
  check(forge.is_visible_in_tree() and forge.can_use_from(inner),"full world restores real forge doorway")
  if road.installed:check(road.is_visible_in_tree() and road.region.enabled and road.body.collision_layer!=0,"full world restores road and its shared geometry/physics")
