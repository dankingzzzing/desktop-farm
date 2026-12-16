extends SceneTree

const Props=preload("res://scripts/boundary_work_props.gd")
var game: Node3D
var farm: Node
var field: Node3D
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(70.).timeout.connect(func():quit(9))
 call_deferred("run")

func check(ok: bool,what: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(what)

func press(code: Key) -> void:
 var event:=InputEventKey.new()
 event.keycode=code;event.pressed=true
 game._input(event)

func aim_at(point: Vector3,kind: String,id: Variant) -> bool:
 for theta in range(0,360,30):
  var here:=Vector2(point.x,point.z)+Vector2.from_angle(deg_to_rad(float(theta)))*1.18
  var height: float=field.floor_height(here)
  if not field._clear(here,here+Vector2(.2,0),height):continue
  field.position=Vector3(here.x,height,here.y)
  field.velocity=Vector2.ZERO
  field.airborne=false
  field.first_person.sync_camera()
  var ray: Vector3=game.world.camera.global_position.direction_to(point)
  game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
  field.first_person.pitch=-rad_to_deg(asin(ray.y))
  game._update_camera()
  field._update_prompt()
  var choice: Dictionary=field._interactable
  if choice.get("kind")==kind and choice.get("id")==id and field.prompt.visible:return true
 return false

func inspect_fittings(home: Node3D) -> void:
 var silhouettes: Dictionary={}
 for id in home.sites:
  var table: Node3D=home.sites[id].marker
  var lid:=table.get_node("PlanBenchLid") as MeshInstance3D
  check(table.find_children("*","MeshInstance3D",true,false).size()==1 and lid.mesh.get_surface_count()==1,"one painted table batch: "+id)
  var box:=lid.get_aabb()
  check(box.position.is_equal_approx(Vector3(-.2835,0,-.1985)) and box.end.x<=.2836 and box.end.z<=.1986 and box.end.y<.523,"planned footprint retained: "+id)
  var item: Dictionary=home.interaction(id)
  if not item.is_empty():
   var paper:=table.global_position+Vector3(0,.497,0)
   check(home.hit(paper+Vector3.UP,Vector3.DOWN).get("id")==id,"blueprint remains selectable: "+id)
  silhouettes[hash(lid.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])]=true
 check(silhouettes.size()==home.sites.size(),"site-specific drawings")
 for id in ["cat","dog"]:
  var hut: Node3D=game.world.pet_home_nodes[id]
  var bed:=hut.get_node("PlushSleepingCushion") as MeshInstance3D
  var detail:=hut.get_node("Craft_"+id) as MeshInstance3D
  var shell:=AABB()
  var first:=true
  for child in hut.find_children("SM_home_*","MeshInstance3D",true,false):
   var box: AABB=(hut.global_transform.affine_inverse()*child.global_transform)*child.get_aabb()
   shell=box if first else shell.merge(box)
   first=false
  check(shell.grow(.0001).encloses(detail.get_aabb()) and shell.encloses(bed.get_aabb()),"pet fittings stay within imported shell: "+id)
  check(is_equal_approx(bed.get_aabb().end.y,hut.get_meta("plush_sleep_surface")),"sleep height retained: "+id)
  check(detail.mesh.get_surface_count()==1 and bed.mesh.get_surface_count()==1 and bed.mesh.surface_get_array_index_len(0)<2100,"single-surface bedding below 700 triangles: "+id)
  var faces:=bed.mesh.get_faces()
  var collapsed:=0
  for j in range(0,faces.size(),3):
   if (faces[j+1]-faces[j]).cross(faces[j+2]-faces[j]).length_squared()<1e-16:collapsed+=1
  check(collapsed==0,"no collapsed faces in seat fan: "+id)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  quit(2)
  return
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 field=game.field_control
 var garden: Node3D=game.world.garden
 var pastures: Node3D=game.world.outpost_view
 var home: Node3D=game.world.homestead
 check(garden.field_fixtures.size()==4 and pastures.sites.size()==3,"all management touchpoints remain")
 for id in garden.field_fixtures:
  var valve: Node3D=garden.field_fixtures[id]
  check(valve is not Label3D and valve.get_child_count()==3 and valve.find_children("*","Label3D",true,false).is_empty(),"visible valve geometry only "+str(id))
  var point:=valve.global_position
  var origin:=point+Vector3(.05,2.1,.3)
  check(garden.field_fixture_hit(origin,origin.direction_to(point))==id,"orbit cursor hits exact valve "+str(id))
  check(Props.bounds(point,Props.FIELD_HALF).has_point(point),"valve has a finite aiming volume")
 for id in pastures.sites:
  var chest: Node3D=pastures.sites[id].fixture
  var point:=chest.global_position
  var origin:=point+Vector3(0,2.1,.30)
  check(chest.get_child_count()==4 and chest.find_children("*","Label3D",true,false).is_empty(),"visible care chest geometry only "+str(id))
  check(pastures.pick(origin,origin.direction_to(point))==id,"orbit cursor hits exact care chest "+str(id))
 check(game.world.find_children("FieldNotice*","",true,false).is_empty() and game.world.find_children("OutpostSign*","",true,false).is_empty(),"no previous standing terrain signs")
 for id in home.sites:
  var table: Node3D=home.sites[id].marker
  check(not table.get_node("Label").visible and table.has_node("PlanBenchLid"),"non-working site keeps a table without a label")
 inspect_fittings(home)
 var construction: Dictionary=home.interaction("house")
 check(not construction.is_empty(),"construction table stays actionable")
 if not construction.is_empty():
  var point: Vector3=construction.point
  var origin:=point+Vector3(0,1.4,.15)
  check(home.hit(origin,origin.direction_to(point)).get("id")=="house","target the actual blueprint table")
 var stock: Dictionary=farm.inventory.duplicate(true)
 var coins: int=farm.coins
 press(KEY_C)
 check(field.first_person.active,"enter real first-person mode")
 var expansion: int=farm.fields.EXTENSION
 var aimed:=aim_at(garden.field_fixtures[expansion].global_position,"field_sign",expansion)
 check(aimed,"first-person aims at functional field valve")
 if aimed:
  press(KEY_E)
  check(game.hud.field_ui.field_panel.visible and not field.first_person.active,"valve opens field management, releasing camera")
 game.hud.close_modals()
 press(KEY_C)
 var pasture_id: String=pastures.sites.keys()[0]
 aimed=aim_at(pastures.service_position(pasture_id),"outpost_sign",pasture_id)
 check(aimed,"first-person aims at functional care chest")
 if aimed:
  press(KEY_E)
  check(game.hud.outpost_ui.panel.visible and not field.first_person.active,"care chest opens pasture management")
 check(farm.coins==coins and farm.inventory==stock,"reviewing fixtures never charges or transfers supplies")
 print("FARM_FIXTURES ",checks-failures,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
