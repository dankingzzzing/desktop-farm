extends "res://tests/farm_native_route.gd"
## Native comparison of the real farm. Requires an empty isolated QA save and a writable image directory.
## Five fixed scene views, then four normal player-view shots with HUD and camera positions logged.
func run()->void:
 farm=root.get_node("Farm");flags=Array(OS.get_cmdline_user_args());var slot:String=farm.save_dir
 if not farm.test_mode or not flags.has("--save-dir="+slot) or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty():quit(2);return
 pictures=true;private_dir=OS.get_environment("FARM_QA_IMAGE_DIR");prefix="A-" if flags.has("--old") else "B-"
 root.size=Vector2i(1280,800);preload("res://tests/established_farm.gd").prepare(farm)
 farm.construction.data().levels.fields=farm.construction.max_level("fields")
 while farm.plots.size()<36:
  var p:Dictionary={"crop":"","progress":0.,"watered":false};farm.cultivation.upgrade(p,farm.plots.size());farm.plots.append(p)
 for id:String in ["field_extension","field_breeding","field_sun","field_dew","farm","field_link"]:farm.gates[id]=true
 farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=760.
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 await settle(8)
 await camera_photo("court",Vector3(2.2,8.1,3.8),Vector3(2.25,0.,-2.15),63.)
 await camera_photo("farm",Vector3(11.2,5.4,4.6),Vector3(9.,0.,.65),65.)
 await camera_photo("pasture",Vector3(-27.,6.,-1.8),Vector3(-29.95,.1,-4.85),63.)
 await camera_photo("bridge",Vector3(-17.9,5.,-4.1),Vector3(-20.55,1.,-7.80),62.)
 await camera_photo("yard-branch",Vector3(-.3,4.7,9.8),Vector3(-.65,.0,5.15),60.)
 hud.field_toggle.item_selected.emit(game.PlayView.FIRST);await settle(4);await physics_frame
 var spots:=[["threshold",Vector2(-.75,2.90),Vector2(-.64,.10)],["farm-eye",Vector2(7.875,1.70),Vector2(9.5,-.50)],["pasture-eye",Vector2(-27.80,-4.90),Vector2(-29.95,-4.75)],["bridge-eye",Vector2(-21.10,-5.10),Vector2(-20.50,-7.70)]]
 for tuple:Array in spots:
  var start:Vector2=tuple[1];var dst:Vector2=tuple[2]
  var on_ground:Vector3=game.world.walk_position(start)
  field.position=on_ground;field.first_person.resume_pointer();game._update_camera();await settle(3)
  await aim_world(game.world.walk_position(dst)+Vector3.UP*.08)
  check(field.first_person.active,"actual first-person mode, "+str(tuple[0]));await record(str(tuple[0]))
 check(stages==9,"same nine actual runtime camera shots");await finish()
