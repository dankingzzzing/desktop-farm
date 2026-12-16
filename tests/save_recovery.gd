extends SceneTree

var farm
var main: String
var backup: String
var checks:=0
var failures:=0
var events:=0

func _initialize() -> void:
 create_timer(24.).timeout.connect(func():quit(2))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func replace(path: String,content: String) -> void:
 var file:=FileAccess.open(path,FileAccess.WRITE)
 if not file or not file.store_string(content):
  push_error("Could not create local fixture")
  quit(2)
  return
 file.close()

func read(path: String) -> String:
 return FileAccess.get_file_as_string(path)

func generations() -> Array:
 return [read(main),read(backup)]

func run() -> void:
 farm=root.get_node("Farm")
 main=farm.save_dir.path_join("farm.json")
 backup=farm.save_dir.path_join("farm.backup.json")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Pass --test and a new, empty --save-dir.")
  quit(2)
  return
 farm.save_status_changed.connect(func():events+=1)
 check(not farm.save_blocked() and farm.save_status_text()=="尚未保存" and farm.last_saved_at==0.,"empty slot can start")
 farm.coins=415
 check(farm.save_game() and events==1 and farm.last_saved_at>0. and farm.save_status_text()=="已保存","initial write and status")
 var first:=read(main)
 check(not FileAccess.file_exists(backup),"first write does not invent history")
 farm.coins=620
 check(farm.save_game() and read(backup)==first and farm.load_game(false) and farm.coins==620,"last valid generation rotates byte for byte")
 var intact:=generations()
 var stamp: float=farm.last_saved_at

 var lock: String=farm.save_dir.path_join("farm.writing")
 var live:=lock.path_join("777_%d"%int(Time.get_unix_time_from_system()))
 check(DirAccess.make_dir_recursive_absolute(live)==OK and not farm.save_game() and not farm.save_blocked() and generations()==intact and DirAccess.dir_exists_absolute(live),"active writer is not evicted and failed acquisition is retryable")
 var stale:=lock.path_join("777_%d"%(int(Time.get_unix_time_from_system())-120))
 check(DirAccess.rename_absolute(live,stale)==OK and farm.save_game() and not DirAccess.dir_exists_absolute(lock),"interrupted writer's expired lease is reclaimed and released")
 intact=generations()
 stamp=farm.last_saved_at
 var pending: String=farm.save_dir.path_join("farm.%d.pending"%OS.get_process_id())
 var blocked: String=farm.save_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
 check(DirAccess.make_dir_absolute(blocked)==OK,"hold the backup staging path")
 farm.coins=924
 check(not farm.save_game() and farm.last_saved_at==stamp and not farm.save_blocked() and farm.save_status_text()=="未能保存，请重试","rotation failure is visible and retryable")
 check(generations()==intact and not FileAccess.file_exists(pending),"failed rotation does not publish partial progress or damage history")
 check(DirAccess.remove_absolute(blocked)==OK and farm.save_game() and farm.save_status_text()=="已保存" and read(backup)==intact[0],"retry after I/O recovery succeeds")
 intact=generations()
 farm.plots[0].progress="bad"
 check(not farm.save_game() and generations()==intact and farm.load_game(false),"an invalid in-memory candidate cannot rotate")
 replace(main,"{")
 check(not farm.save_game() and farm.save_blocked() and farm.save_status_text().contains("文件已变更") and read(main)=="{" and read(backup)==intact[1],"concurrent damage cannot be rotated into the good backup")
 check(farm.load_game(false) and farm.coins==620 and farm.save_status_text()=="已从上一份恢复" and not farm.save_blocked(),"restart recovers the previous generation")
 check(farm.offline_report.contains("已从上一份") and farm.last_saved_at==stamp,"recovery includes original timestamp and startup notice")
 farm.coins=834
 check(farm.save_game() and read(backup)==intact[1] and farm.save_status_text()=="已保存","first commit after recovery preserves the known-good generation")
 check(farm.load_game(false) and farm.coins==834 and farm.offline_report.is_empty(),"normal reload clears recovery notice")
 check(farm.save_game() and int(JSON.parse_string(read(backup)).coins)==834,"rotation resumes on the next successful save")
 check(DirAccess.remove_absolute(main)==OK and farm.load_game(false) and farm.coins==834 and farm.save_game(),"missing main recovers without treating it as an empty slot")
 var valid:=read(main)
 replace(main,"")
 replace(backup,"not a save")
 # Repeat the exact startup path, including creation of the temporary farm.
 farm._ready()
 check(farm.save_blocked() and farm.coins==100 and farm.offline_report.contains("不会保存") and farm.last_saved_at==0.,"two damaged generations boot in a temporary farm")
 farm.advance(32.)
 check(not farm.save_game() and not farm._write_save(farm.save_snapshot(),"farm.json") and generations()==["","not a save"],"auto, manual, exit and private writes cannot erase damaged files")
 replace(backup,valid)
 var future: Dictionary=JSON.parse_string(valid)
 future.schema=farm.SAVE_SCHEMA+1
 replace(main,JSON.stringify(future))
 intact=generations()
 check(not farm.load_game(false) and farm.save_blocked() and farm.save_status_text().contains("版本较新") and not farm.save_game() and generations()==intact,"a newer primary is never silently downgraded to its older backup")
 replace(backup,read(main))
 replace(main,valid)
 intact=generations()
 check(farm.load_game(false) and farm.save_blocked() and not farm.save_game() and generations()==intact,"an older build will not rotate away a newer backup")
 replace(backup,valid)
 var old: Dictionary=JSON.parse_string(valid)
 old.schema=13
 old.coins=318
 old.plots.resize(6)
 old.erase("saved_at")
 replace(main,JSON.stringify(old))
 var legacy:=read(main)
 check(farm.load_game(false) and not farm.save_blocked() and farm.coins==318 and farm.plots.size()==farm.PLOT_COUNT and farm.last_saved_at==0.,"schema 13 migrates its six plots even without a timestamp")
 check(farm.save_game() and read(backup)==legacy and int(JSON.parse_string(read(main)).schema)==farm.SAVE_SCHEMA,"first migrated write retains the exact legacy generation")
 var broken: Dictionary=JSON.parse_string(valid)
 broken.saved_at=[]
 replace(main,JSON.stringify(broken))
 check(farm.load_game(false) and farm.coins==318 and farm.save_game() and read(backup)==legacy,"invalid metadata recovers without corrupting the backup")
 var incomplete: Dictionary=JSON.parse_string(valid)
 check(not farm._saved_data_valid({"schema":farm.SAVE_SCHEMA,"animals":[],"plots":incomplete.plots}),"a truncated current generation is not a legacy save")
 incomplete.tasks={}
 check(not farm._saved_data_valid(incomplete),"a missing task flag would crash the HUD")
 incomplete=JSON.parse_string(valid)
 incomplete.inventory={"carrot":"??"}
 check(not farm._saved_data_valid(incomplete),"bad stock count is rejected before loading")
 incomplete=JSON.parse_string(valid)
 incomplete.pen_supplies={"rabbits/feed":[]}
 check(not farm._saved_data_valid(incomplete),"bad pen supply is rejected before loading")
 incomplete=JSON.parse_string(valid)
 incomplete.muted="false"
 check(not farm._saved_data_valid(incomplete),"switch values cannot be strings")
 incomplete=JSON.parse_string(valid)
 incomplete.schema=13.5
 check(not farm._saved_data_valid(incomplete),"a fractional schema cannot fall back to an old version")
 var original:=read(main)
 replace(main,"\ufeff"+original)
 check(farm.load_game(false) and farm.save_status_text()=="已保存" and farm.coins==318,"UTF-8 BOM is allowed in an existing primary")
 var bytes:=FileAccess.open(main,FileAccess.WRITE)
 bytes.store_buffer(valid.to_utf8_buffer())
 bytes.store_8(0)
 bytes.store_string("truncated")
 bytes.close()
 check(farm.load_game(false) and farm.save_status_text()=="已从上一份恢复" and farm.coins==318 and farm.save_game(),"a decoder-truncated payload never wins over the valid generation")
 var alternate: String=farm.primary_save_dir.path_join("homestead")
 check(DirAccess.make_dir_absolute(alternate)==OK,"create alternate slot")
 var other:=alternate.path_join("farm.json")
 replace(other,"corrupt")
 farm.offline_report="previous report"
 farm.switch_homestead_slot()
 check(not farm.homestead_slot() and not farm.save_blocked() and farm.coins==318 and farm.offline_report=="previous report" and farm.last_saved_at>0. and farm.save_game(),"failed switch restores original slot, notice, timestamp and write permissions")
 check(read(other)=="corrupt","switch never starts a new farm over a broken destination")
 replace(other,valid)
 replace(alternate.path_join("farm.backup.json"),JSON.stringify(future))
 farm.switch_homestead_slot()
 check(not farm.homestead_slot() and not farm.save_blocked() and farm.coins==318 and farm.save_game(),"even a valid target carrying a future backup stays isolated")
 replace(main,valid)
 intact=generations()
 check(not farm.save_game() and farm.save_blocked() and generations()==intact and farm.load_game(false) and farm.coins==834,"a valid externally updated primary is preserved until reloaded")
 replace(backup,"external")
 intact=generations()
 check(not farm.save_game() and farm.save_blocked() and generations()==intact,"external changes to the other generation are protected too")
 check(DirAccess.get_directories_at(farm.save_dir).size()==1 and DirAccess.get_files_at(farm.save_dir).size()==2 and not FileAccess.file_exists(pending) and not FileAccess.file_exists(blocked),"normal and failed writes leave no additional files")
 old.erase("inventory")
 old.erase("coins")
 old.erase("day")
 old.tasks={"water":true}
 farm.inventory["carrot"]=1234
 farm.coins=1234
 farm.day=55
 farm.tasks.reward=true
 replace(main,JSON.stringify(old))
 check(farm.load_game(false) and farm.coins==260 and farm.day==1 and farm.inventory.get("carrot",0)==0 and farm.tasks.water and not farm.tasks.reward,"sparse historical slots never inherit resources or flags from the previously active farm")
 print("SAVE_RECOVERY ",checks-failures,"/",checks," status signals=",events)
 quit(int(failures>0))
