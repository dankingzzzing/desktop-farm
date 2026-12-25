extends SceneTree

func _initialize() -> void:
 var root_dir := OS.get_environment("DESKTOP_FARM_QA_RUN").replace("\\","/").simplify_path()
 var data := OS.get_user_data_dir().replace("\\","/").simplify_path()
 var cache := OS.get_cache_dir().replace("\\","/").simplify_path()
 var temp := OS.get_temp_dir().replace("\\","/").simplify_path()
 var save := root_dir.path_join("save")
 var ok := root_dir.to_lower().begins_with("d:/") and FileAccess.file_exists(root_dir.path_join("qa-owner.txt"))
 ok = ok and data == root_dir.path_join("AppData/Roaming/DesktopFarm") and cache == root_dir.path_join("AppData/Local") and temp == root_dir.path_join("Temp")
 ok = ok and ("--test" in OS.get_cmdline_user_args()) and (("--save-dir="+save) in OS.get_cmdline_user_args())
 print("QA_PATHS ",JSON.stringify({"verified":ok,"user":data,"engine_cache":cache,"temp":temp,"save":save,"pid":OS.get_process_id()}))
 quit(0 if ok else 2)
