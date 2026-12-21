extends SceneTree

func _initialize() -> void:
 call_deferred("_verify")

func _verify() -> void:
 var farm:=root.get_node_or_null("Farm")
 var expected:=""
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--save-dir="):expected=arg.trim_prefix("--save-dir=")
 if expected.is_empty() or not is_instance_valid(farm):
  quit(2)
  return
 var single:bool=farm.single_debug_slot and farm.save_dir==expected and not farm.homestead_slot()
 farm.switch_homestead_slot()
 var stayed:bool=farm.save_dir==expected and not DirAccess.dir_exists_absolute(expected.path_join("homestead"))
 print("SINGLE_DEBUG_SLOT ",single," ",stayed)
 quit(0 if single and stayed else 1)
