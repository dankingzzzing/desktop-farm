extends SceneTree
const Cache = preload("res://scripts/startup_cache.gd")
const Policy = preload("res://scripts/startup_cache_retention.gd")

func _initialize() -> void: run.call_deferred()

func run() -> void:
 var run_root := OS.get_environment("DESKTOP_FARM_QA_RUN").replace("\\","/").simplify_path()
 if not run_root.to_lower().begins_with("d:/") or not FileAccess.file_exists(run_root.path_join("qa-owner.txt")) or OS.get_user_data_dir() != run_root.path_join("AppData/Roaming/DesktopFarm"):
  quit(2); return
 var start := Time.get_ticks_msec()
 if change_scene_to_file("res://scenes/main.tscn") != OK: quit(2); return
 await scene_changed
 while not current_scene or not current_scene._world_ready: await process_frame
 await process_frame
 await process_frame
 var signature := Cache.signature()
 var idata: Dictionary = Cache._policy._read(signature) if Cache._policy else {}
 var okay: bool = root.get_node("Farm").test_mode and Cache._pending.is_empty() and int(idata.get("order",0)) >= 1 and idata.get("entries",[]).size() >= 7
 var ready_ms := Time.get_ticks_msec()-start
 var snapshot: Dictionary = {}
 var dir := OS.get_user_data_dir().path_join("startup_cache").path_join(signature)
 for file in DirAccess.get_files_at(dir):
  if file.ends_with(".scn") or file.ends_with(".sha256") or file.ends_with(".bin"):
   var path := dir.path_join(file)
   snapshot[file] = [str(FileAccess.get_modified_time(path)),FileAccess.get_sha256(path)]
 var report := run_root.path_join("reports/first-payload-snapshot.json")
 var reused := false
 if FileAccess.file_exists(report):
  reused = JSON.parse_string(FileAccess.get_file_as_string(report)) == snapshot
  okay = okay and reused
 else:
  var f := FileAccess.open(report,FileAccess.WRITE)
  f.store_string(JSON.stringify(snapshot)); f.close()
 print("CACHE_REAL_BOOT ",JSON.stringify({"ok":okay,"fingerprint":signature,"order":idata.get("order",0),"assets":idata.get("entries",[]).size(),"ready_ms":ready_ms,"payload_files":snapshot.size(),"untouched_since_first":reused,"unresolved":Cache._pending.keys()}))
 quit(0 if okay else 3)
