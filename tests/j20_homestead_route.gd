extends "res://tests/farm_native_route.gd"
## Isolated real scene. No teleport: entry, curved street, northwest garden
## circuit, original mailbox E, and the reverse walk onto the garage lane.
const Plan=preload("res://scripts/j19_homestead_plan.gd")
const Roads=preload("res://scripts/road_clearance.gd")

func run()->void:
 farm=root.get_node("Farm");flags=Array(OS.get_cmdline_user_args());var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or not flags.has("--save-dir="+slot) or slot==OS.get_user_data_dir() or not DirAccess.dir_exists_absolute(slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 pictures=flags.has("--shots");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR");prefix="J20-"
 if pictures and (DisplayServer.get_name()=="headless" or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 root.size=Vector2i(1280,800);preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control;hud=game.hud
 game.set_process(false);await settle(6)
 var g:Node3D=game.world.service_roads.orchard.flower_court
 var rim:MeshInstance3D=g.get_node_or_null("GardenRingSetts")
 if not checked(is_instance_valid(rim) and rim.mesh!=null,"new court surface is present in the actual scene"):await finish();return
 check(rim.mesh.get_surface_count()==1 and rim.active_pieces>=12 and rim.get_child_count()==0 and not rim.is_processing(),"many simple flush edges, one opaque draw surface, no new bodies or per-frame callbacks")
 var shared:Material=g.bed_nodes[0].get_node("GroundedGardenSoil").material_override
 for bed in g.bed_nodes:
  check(bed.get_node("GroundedGardenSoil").material_override==shared,"garden beds reuse their baked-soil material")
 for i in range(2,6):
  var border:MeshInstance3D=g.bed_nodes[i].get_node_or_null("FittedPetalRim")
  check(is_instance_valid(border) and border.mesh.get_surface_count()==1,"all traditional coping blocks in each ornament bed use one surface")
 var ownership:Dictionary=farm.yard.cells.duplicate(true)
 var sample:Vector2=rim.footprints[0].get_center()
 var index:=Yard.cell(sample)
 var active:int=rim.active_pieces
 farm.yard.cells[index]="cobble";farm.changed.emit();await settle(2)
 check(rim.active_pieces<active and farm.yard.cells[index]=="cobble","owner paving supersedes overlapping setts and survives")
 farm.yard.cells.assign(ownership);farm.changed.emit();await settle(2)
 check(rim.active_pieces==active,"only suppressed setts return on removal")
 check(g.live_rects.size()==6 and game.world.apiary.hives.size()==2 and g.available(0),"flower plots and hives remain live, not scenic replicas")
 check(is_equal_approx(LAYOUT.MAIN_STREET_WIDTH,3.*Yard.TILE) and is_equal_approx(LAYOUT.RECLAIMED_PATH_WIDTH,2.*Yard.TILE),"two and three cobble standards")
 var rescued:=Vector2(-.75,11.6)
 check(Roads.edge_distance(rescued)>.60,"former dead road tip is no longer occupied asphalt")
 var yard_hash:int=farm.yard.cells.hash();var balance:int=farm.coins
 hud.field_toggle.item_selected.emit(game.PlayView.FIRST);await settle(3);await physics_frame
 var start:=Vector2(field.position.x,field.position.z)
 if not checked(start.distance_to(field.SPAWN)<.25,"ordinary first-person start without teleporting"):await finish();return
 var loop:=Plan.ring_points()
 var circuit:Array[Vector2]=[]
 for i in range(1,LAYOUT.MAIN_ROAD.size()):circuit.append(LAYOUT.MAIN_ROAD[i])
 for i in range(12,25,2):circuit.append(loop[i])
 circuit.append(Plan.MAIL_STANCE)
 if not await path_walk(circuit):await finish();return
 var post:Node3D=field.mailbox
 var actual:=Vector2(post.global_position.x,post.global_position.z)
 var access:float=actual.distance_to(Vector2(field.position.x,field.position.z))
 check(actual.is_equal_approx(Plan.MAIL_POST) and not Rect2(LAYOUT.ZONES.companions.rect).has_point(actual) and access<1.64,"same connected mailbox on public side; actual horizontal E reach %.3fm"%access)
 field.first_person.resume_pointer()
 await aim_world(post.global_position+Vector3.UP*.84)
 if not checked(field._interactable.get("kind")=="mail" and field.prompt.is_visible_in_tree(),"actual first-person sight line resolves mailbox"):await finish();return
 await record("mail-from-public-porch")
 key(KEY_E);await settle(8)
 var paper:Control=hud.town_ui.panel
 if not checked(paper.is_visible_in_tree() and field.first_person.active,"real E opens existing newspaper and retains first person"):await finish();return
 await record("mail-open")
 key(KEY_ESCAPE);await settle(8);field.first_person.resume_pointer()
 check(not paper.is_visible_in_tree() and not hud.modal_open() and field.first_person.active,"close mail without switching to third person")
 var returning:Array[Vector2]=[]
 for i in range(circuit.size()-2,-1,-1):returning.append(circuit[i])
 returning.append(LAYOUT.RECLAIMED_PATH[0])
 for q:Vector2 in LAYOUT.RECLAIMED_PATH.slice(1):returning.append(q)
 if not await path_walk(returning):await finish();return
 check(farm.yard.cells.hash()==yard_hash and farm.coins==balance,"public route and mailbox leave player paving and wallet unchanged")
 await aim_world(game.world.ground_position(Plan.CENTER)+Vector3.UP*.82)
 await record("garden-from-south-lane")
 await finish()
