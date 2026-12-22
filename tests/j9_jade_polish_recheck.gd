extends "res://tests/j9_jade_route.gd"
## Reopen a real previous --test run's committed, certified, unsold local piece.
## No fabricated history. This is intentionally impossible to use with a live
## slot: the destination must be a newly empty explicitly supplied QA directory,
## and the source the known geometrical-witness backup file outside user://.
func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not flags.has("--save-dir="+slot) or slot==OS.get_user_data_dir() or not slot.is_absolute_path() or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 var source:=""
 for arg:String in flags:
  if arg.begins_with("--j9-test-snapshot="):source=arg.trim_prefix("--j9-test-snapshot=").replace("\\","/")
 if not source.ends_with("/j9-evidence/jade-route-d/save/farm.backup.json") or not FileAccess.file_exists(source):quit(2);return
 if DirAccess.copy_absolute(source,slot.path_join("farm.json"))!=OK:quit(2);return
 if not checked(farm.load_game(false,false),"loaded real D post-polish transaction in disposable slot"):await finish();return
 var v:Dictionary=finish_view()
 if not checked(v.stage=="complete" and v.specimen.version==4 and v.specimen.id=="j1-1" and v.history.size()==3 and v.pieces.size()==3,"real polished target and both siblings restored"):await finish();return
 prefix="after-";pictures=true;private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if not private_dir.is_absolute_path() or DisplayServer.get_name()=="headless":quit(3);return
 farm.muted=true;farm.minute=670.;farm.weather="sun";farm.weather_mode="sun"
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 if not await launch_world() or not await open_finish():await finish();return
 if not bool(bench_finish.get("lamp")) and not await finish_click("Lamp"):await finish();return
 var aim:Vector3=bench.to_local(bench_finish.rig.to_global(bench_finish.Rig.inspect_local(bench_finish.rig)))
 var light:=bench_finish.rig.get_node("RakingFixture/ShadePivot/RakingLamp") as SpotLight3D
 print("J9_PHOTOMETRY visible=",light.visible," specular=",light.light_specular," radius=",light.light_size," energy=",light.light_energy)
 await camera_witness("j9-06-polish",aim+Vector3(.20,.14,.46),aim,41.,true)
 await camera_witness("j9-arc-06-polish",aim+Vector3(-.06,.19,.46),aim,41.)
 await camera_witness("07-close-lit",aim+Vector3(-.115,.23,.44),aim,37.)
 if not await finish_click("Lamp"):await finish();return
 await camera_witness("07-close-daylight",aim+Vector3(-.115,.23,.44),aim,37.)
 await finish()
