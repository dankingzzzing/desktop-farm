extends SceneTree
# Actual file-storage guard using ONLY the helper's disposable test slot.
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 print("J15_STORAGE ",ok," ",label)

func fixture(main:String,backup:String,data:Dictionary)->bool:
 for path:String in [main,backup]:
  var file:=FileAccess.open(path,FileAccess.WRITE)
  if file==null:return false
  file.store_string(JSON.stringify(data));file.close()
 return true

func same(main:String,backup:String,a:PackedByteArray,b:PackedByteArray)->bool:
 return FileAccess.get_file_as_bytes(main)==a and FileAccess.get_file_as_bytes(backup)==b

func deny_all(farm:Node,data:Dictionary,label:String)->void:
 check(not farm.save_game(),label+" public save denied")
 check(not farm._write_save(data,"farm.json",true),label+" direct API save denied")
 check(not farm._save_slot.write(farm.save_dir,data,"farm.json",true,farm._saved_data_valid),label+" bottom storage write denied")

func run()->void:
 var farm:=root.get_node_or_null("Farm")
 if farm==null or not farm.test_mode or not str(farm.save_dir).replace("\\","/").contains("/tmp/qa/"):
  push_error("refusing non-isolated storage test");quit(90);return
 farm.new_farm(false,true)
 var current:Dictionary=farm.save_snapshot()
 var legacy:Dictionary=current.duplicate(true)
 legacy.progress_data.erase("pasture_layout_version")
 legacy.progress_data.erase("building_offsets")
 legacy.progress_data.erase("building_turns")
 var main:String=farm.save_dir.path_join("farm.json")
 var backup:String=farm.save_dir.path_join("farm.backup.json")
 var conflict:Dictionary=legacy.duplicate(true)
 conflict.progress_data["building_offsets"]={"pigs":[1.,0.,0.]}
 if not fixture(main,backup,conflict):push_error("cannot write isolated conflict fixture");quit(91);return
 var a:=FileAccess.get_file_as_bytes(main);var b:=FileAccess.get_file_as_bytes(backup)
 check(farm.load_game(false,false),"raw conflicting fixture read")
 check(farm.save_blocked() and not str(farm.layout_migration_error).is_empty(),"conflict loader locked")
 deny_all(farm,conflict,"conflict")
 check(same(main,backup,a,b),"conflicting primary and backup byte-identical")

 # No offsets: an earlier implementation released the write lock on load.
 # Exercise the same cancellation hook that Main's early close invokes.
 if not fixture(main,backup,legacy):push_error("cannot write isolated pending fixture");quit(92);return
 a=FileAccess.get_file_as_bytes(main);b=FileAccess.get_file_as_bytes(backup)
 check(farm.load_game(false,false),"raw default legacy fixture admitted")
 check(farm.layout_migration_pending and farm.save_blocked() and str(farm.layout_migration_error).is_empty(),"default legacy waits for live scene")
 check(not farm.progress_data.has("pasture_layout_version"),"no premature epoch on zero offset")
 check(same(main,backup,a,b),"loading before scene build does not touch either file")
 deny_all(farm,legacy,"pending default")
 farm.complete_layout_migration(null)
 check(farm.layout_migration_pending and farm.save_blocked(),"null scene cannot release migration hold")
 farm.new_farm(false,true)
 check(farm.layout_migration_pending and not farm.progress_data.has("pasture_layout_version"),"new-farm helper does not release pending old slot")
 farm.cancel_layout_migration()
 check(farm.save_blocked() and not farm.layout_migration_pending and not str(farm.layout_migration_error).is_empty(),"early close cancellation locks slot")
 deny_all(farm,legacy,"cancelled default")
 check(same(main,backup,a,b),"cancelled default primary and backup byte-identical")

 var moved:Dictionary=legacy.duplicate(true)
 moved.progress_data["building_offsets"]={"farm":[.5,.0625002086,0.]}
 if not fixture(main,backup,moved):push_error("cannot write isolated re-ground fixture");quit(93);return
 a=FileAccess.get_file_as_bytes(main);b=FileAccess.get_file_as_bytes(backup)
 check(farm.load_game(false,false) and farm.layout_migration_pending and farm.save_blocked(),"supported shifted legacy remains held")
 deny_all(farm,moved,"pending shifted scene")
 farm.cancel_layout_migration()
 check(same(main,backup,a,b),"cancelled shifted primary and backup byte-identical")

 # The previous J15 epoch used different pen origins. Both refusal and
 # admitted zero-offset migration still hold both files without rewriting.
 var prior:Dictionary=legacy.duplicate(true)
 prior.progress_data["pasture_layout_version"]=15
 prior.progress_data["building_offsets"]={"cattle":[1.,0.,0.]}
 if not fixture(main,backup,prior):push_error("cannot write isolated epoch15 conflict");quit(95);return
 a=FileAccess.get_file_as_bytes(main);b=FileAccess.get_file_as_bytes(backup)
 check(farm.load_game(false,false) and farm.save_blocked(),"epoch15 moved pen locked, not interpreted against new origin")
 deny_all(farm,prior,"epoch15 conflict")
 check(same(main,backup,a,b),"epoch15 conflict primary and backup byte-identical")
 prior.progress_data.erase("building_offsets")
 if not fixture(main,backup,prior):push_error("cannot write epoch15 default");quit(96);return
 a=FileAccess.get_file_as_bytes(main);b=FileAccess.get_file_as_bytes(backup)
 check(farm.load_game(false,false) and farm.layout_migration_pending and farm.save_blocked(),"epoch15 default awaits real scene")
 check(farm.progress_data["pasture_layout_version"]==15,"prior epoch unchanged while waiting")
 farm.cancel_layout_migration()
 deny_all(farm,prior,"epoch15 canceled")
 check(same(main,backup,a,b),"epoch15 canceled primary and backup byte-identical")

 # Current production epoch before J17: unsafe field placement must protect
 # the full on-disk primary/backup byte sequences, as well as all save paths.
 var old16:Dictionary=legacy.duplicate(true)
 old16.progress_data["pasture_layout_version"]=16
 old16.progress_data["building_offsets"]={"field_sun":[.25,.031,0.]}
 if not fixture(main,backup,old16):push_error("cannot create isolated epoch16 fixture");quit(97);return
 a=FileAccess.get_file_as_bytes(main);b=FileAccess.get_file_as_bytes(backup)
 check(farm.load_game(false,false) and farm.save_blocked() and not farm.layout_migration_error.is_empty(),"epoch16 custom field refuses lossy migration with visible cause")
 deny_all(farm,old16,"epoch16 conflicting custom field")
 check(same(main,backup,a,b),"both epoch16 files unchanged on rejected upgrade")
 old16.progress_data["building_offsets"]={"farm":[.5,.020153496,0.]}
 if not fixture(main,backup,old16):push_error("cannot create isolated supported epoch16 fixture");quit(98);return
 a=FileAccess.get_file_as_bytes(main);b=FileAccess.get_file_as_bytes(backup)
 check(farm.load_game(false,false) and farm.layout_migration_pending and farm.save_blocked(),"epoch16 supported property waits for fully assembled scene")
 farm.cancel_layout_migration()
 deny_all(farm,old16,"epoch16 canceled before scene")
 check(same(main,backup,a,b),"both epoch16 files unchanged on interruption")

 # Already-current files are not affected by a previous canceled attempt.
 if not fixture(main,backup,current):push_error("cannot write isolated current fixture");quit(94);return
 check(farm.load_game(false,false) and not farm.save_blocked() and not farm.layout_migration_pending,"already current valid save reads normally")
 check(farm.save_game(),"current save publishes normally")
 print("J15_MIGRATION_STORAGE_RESULT ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
