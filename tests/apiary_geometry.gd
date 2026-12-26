extends SceneTree

# --headless --script res://tests/apiary_geometry.gd -- --test --save-dir=<empty-dir>
# Run the production orchard placement without requiring licensed animal assets.
const Contact=preload("res://scripts/model_contact.gd")
const Pick=preload("res://scripts/prop_picker.gd")
const Plan=preload("res://scripts/j19_homestead_plan.gd")
var failures:=0
var checks:=0

func check(ok: bool,message: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(message)

func _initialize() -> void:
 create_timer(30.).timeout.connect(func():quit(3))
 call_deferred("_run")

func _run() -> void:
 var farm:=root.get_node("Farm")
 if not farm.test_mode:
  push_error("Use --test --save-dir=<empty-dir>")
  quit(2)
  return
 var world=load("res://scripts/world_builder.gd").new()
 root.add_child(world)
 world.buildings.setup(world)
 world._prepare_facility_pads()
 var orchard=load("res://scripts/valley_garden.gd").new()
 world.add_child(orchard)
 orchard.world=world
 orchard._orchard()
 var apiary=load("res://scripts/apiary_scene.gd").new()
 world.add_child(apiary)
 apiary.setup(world)
 check(apiary.hives.size()==2 and apiary.jars.size()==2,"Both hives must be present")
 for i in apiary.hives.size():
  var hive: Node3D=apiary.hives[i]
  var rack: Node3D=apiary.jars[i]
  check(Vector2(hive.position.x,hive.position.z).is_equal_approx(Plan.HIVE_POSITIONS[i]),"real working hive at new garden point")
  check(hive.name=="WorkingBeehive_%d"%i and hive.get_meta("apiary_index")==i,"Hive selection identity")
  var box:=Contact.bounds(hive)
  check(box.position.distance_to(Vector3(-.405,0,-.325))<.001 and box.end.distance_to(Vector3(.405,.79,.658))<.001,"Original hive envelope")
  var triangles:=0;var surfaces:=0
  for part in hive.find_children("*","MeshInstance3D",true,false):
   triangles+=part.mesh.get_faces().size()/3
   surfaces+=part.mesh.get_surface_count()
  check(triangles<=2076 and surfaces<=8,"Full hive mesh budget")
  print("hive ",i,": triangles=",triangles," surfaces=",surfaces)
  var shelf:=hive.get_node_or_null("HoneyShelf") as MeshInstance3D
  check(shelf!=null and hive.has_node("HiveBindings"),"Missing fittings")
  if not shelf:continue
  check(rack.get_child_count()==3,"Honey capacity")
  for jar in rack.get_children():
   check(jar.mesh==apiary.jars[0].get_child(0).mesh,"All jars must instance one mesh")
   var foot: Vector3=jar.to_global(Vector3.UP*jar.get_aabb().position.y)
   check(absf(Pick.distance(shelf,foot+Vector3.UP,Vector3.DOWN)-1.)<.0001,"Jar must rest on the tray")
  for count in [0,1,2,3,0]:
   farm.apiary.state(farm,i)["ready"]=count
   apiary.tick(0.)
   for j in rack.get_child_count():
    var jar: Node3D=rack.get_child(j)
    var distance:=Pick.distance(jar,jar.to_global(Vector3(0,.1,.2)),-jar.global_basis.z.normalized())
    check(jar.visible==(j<count) and is_finite(distance)==jar.visible,"Visible jars alone must be pickable")
 print("apiary: checks=",checks," failures=",failures)
 world.queue_free()
 await process_frame
 quit(1 if failures else 0)
