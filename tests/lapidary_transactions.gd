extends SceneTree
## Use -- --test --save-dir=<fresh absolute directory named k33-lapidary-...>.
const Rules:=preload("res://scripts/lapidary_domain.gd")
var farm:Node
var total:=0
var failures:=0
var events:=0
func _initialize() -> void:
 create_timer(45).timeout.connect(func():quit(90))
 call_deferred("run")
func check(ok:bool, message:String) -> void:
 total+=1
 if not ok:
  failures+=1
  printerr("LAPIDARY_FAIL ",message)
func run() -> void:
 farm=root.get_node("Farm")
 var dir:String=farm.save_dir
 var main:=dir.path_join("farm.json")
 if not farm.test_mode or not dir.get_file().begins_with("k33-lapidary-") or not Array(OS.get_cmdline_user_args()).has("--save-dir="+dir) or not DirAccess.get_files_at(dir).is_empty():
  printerr("Refusing to write outside a fresh, named, explicitly passed QA slot.")
  quit(2)
  return
 farm.set_process(false)
 var d=farm.lapidary
 d.updated.connect(func():events+=1)
 var old:Dictionary=farm.save_snapshot()
 old.erase("lapidary")
 check(farm._saved_data_valid(old),"legacy saves have no required new key")
 var f:=FileAccess.open(main,FileAccess.WRITE)
 f.store_string(JSON.stringify(old));f.close()
 check(farm.load_game() and d.snapshot()==Rules.EMPTY,"actual old slot loads empty")
 var issued_ids:Dictionary={}
 var issued_seeds:Dictionary={}
 for key:String in Rules.LOT_ORDER:
  for face:String in Rules.FACES:
   var before:int=farm.coins
   var count:=events
   var prev:Dictionary=d.snapshot()
   var pre_bytes:=FileAccess.get_file_as_bytes(main)
   var proposal:Dictionary=d.preview_specimen(key)
   check(d.preview_specimen(key)==proposal and d.snapshot()==prev and FileAccess.get_file_as_bytes(main)==pre_bytes,"candidate preview cannot reroll or write")
   check(d.buy(key),"one rough per explicit purchase")
   check(farm.coins==before-int(Rules.LOTS[key].cost) and events==count+1,"only after durable purchase")
   check(not d.buy(key) and not d.appraise(),"no double-debit or direct appraisal")
   var rough:Dictionary=d.snapshot()
   var id:String=rough.get("specimen",{}).get("id","")
   var seed:int=rough.get("specimen",{}).get("seed",-1)
   check(not id.is_empty() and seed>0 and not issued_ids.has(id) and not issued_seeds.has(seed) and rough.get("specimen")==proposal,"preview and newly bought independent identity agree")
   issued_ids[id]=true
   issued_seeds[seed]=true
   var disk:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(main))
   check(disk.coins==farm.coins and disk.lapidary==JSON.parse_string(JSON.stringify(rough)),"coins and current stone in one save")
   check(farm.load_game() and rough==d.snapshot(),"reloaded same stone")
   check(not d.cut("bad"),"unknown face refused")
   check(Rules.LOTS[key][face].size()==4 and str(Rules.LOTS[key][face][3]).contains("等"),"finite per-face workshop grade")
   check(d.cut(face),"explicit selected face cut")
   check(not d.cut(face) and not d.buy(key),"cut stone cannot reroll")
   var cut:Dictionary=d.snapshot()
   check(farm.load_game() and cut==d.snapshot(),"cut face survives reload unchanged")
   check(d.appraise() and not d.appraise(),"single certificate")
   check(d.snapshot().album[key][face] and d.snapshot().last=={"lot":key,"face":face},"exact album and certificate")
   check(not d.snapshot().has("specimen") and d.snapshot().specimens[key][face]==rough.specimen,"archive retains paid identity while clearing workpiece")
   check(events==count+3 and farm.coins==before-int(Rules.LOTS[key].cost),"no further costs, no resale proceeds")
  check(not d.buy(key),"both faces filled; refuse wasteful purchase")
 var full:Dictionary=d.snapshot()
 var full_balance:int=farm.coins
 check(farm.load_game() and d.snapshot()==full and farm.coins==full_balance,"complete album survives reload")
 var detached:Dictionary=d.snapshot()
 detached.album.clear()
 check(d.snapshot()==full,"UI projection is isolated")
 var bad:Dictionary=farm.save_snapshot()
 bad.lapidary.phase="rough";bad.lapidary.lot="fake"
 check(not farm._saved_data_valid(bad),"corrupt receipt not silently accepted")
 var fractured:Dictionary=farm.save_snapshot()
 fractured.lapidary.specimens.dew.along.seed=1.5
 check(not farm._saved_data_valid(fractured),"fractional specimen seed rejected by actual slot validator")
 fractured=farm.save_snapshot()
 fractured.lapidary.specimens.dew.along.id=fractured.lapidary.specimens.dew.across.id
 check(not farm._saved_data_valid(fractured),"duplicate specimen identity rejected")
 fractured=farm.save_snapshot()
 fractured.lapidary.specimens.dew.along.version=999
 check(not farm._saved_data_valid(fractured),"unsupported version rejected, not regenerated as an unrelated stone")
 farm.new_farm(false)
 check(d.snapshot()==Rules.EMPTY,"new farm resets album")
 farm.coins=0
 check(not d.buy("dew") and d.snapshot()==Rules.EMPTY,"no debt")
 farm.coins=100
 farm.paused=true
 check(not d.buy("dew"),"pause blocks transactions")
 farm.paused=false
 # Lock owned by a live writer must fail without a changed balance or new receipt.
 var lock_path:=dir.path_join("farm.writing")
 DirAccess.make_dir_absolute(lock_path)
 var lock_stub:=FileAccess.open(lock_path.path_join("writer"),FileAccess.WRITE)
 lock_stub.store_string("protected fixture");lock_stub.close()
 var event_count:=events
 check(not d.buy("dew") and farm.coins==100 and d.snapshot()==Rules.EMPTY and event_count==events,"real disk lock leaves exact live state")
 DirAccess.remove_absolute(lock_path.path_join("writer"));DirAccess.remove_absolute(lock_path)
 check(d.buy("dew"),"retry once lock clears")
 var station:=Node3D.new();root.add_child(station)
 var ui=load("res://scripts/lapidary_desk.gd").new()
 root.add_child(ui)
 var farm_hud:=CanvasLayer.new();root.add_child(farm_hud)
 var walk_hint:=Label.new();walk_hint.text="WASD";farm_hud.add_child(walk_hint)
 ui.open(station,farm_hud)
 check(not farm_hud.visible and not walk_hint.is_visible_in_tree(),"open suppresses existing walk hint without changing its local visibility")
 check(ui.is_open() and ui.find_child("FaceAcross",true,false).is_visible_in_tree(),"actual desk renders current stage")
 ui.find_child("FaceAcross",true,false).pressed.emit()
 var before_ui:Dictionary=d.snapshot()
 check(before_ui.phase=="rough" and before_ui.face=="","preview choice has no side effect")
 # Drive the production focus/input route rather than emitting a synthetic press.
 (ui.find_child("CutStone",true,false) as Button).grab_focus()
 await process_frame
 var stroke:=InputEventKey.new()
 stroke.keycode=KEY_RIGHT;stroke.physical_keycode=KEY_RIGHT;stroke.pressed=true
 root.push_input(stroke,true)
 await create_timer(1.25).timeout
 var release:=InputEventKey.new()
 release.keycode=KEY_RIGHT;release.physical_keycode=KEY_RIGHT;release.pressed=false
 root.push_input(release,true)
 await process_frame
 check(d.snapshot().face=="across" and ui.find_child("AppraiseStone",true,false).is_visible_in_tree(),"real cut button commits chosen face")
 ui.find_child("AppraiseStone",true,false).pressed.emit()
 check(d.snapshot().last=={"lot":"dew","face":"across"} and ui.find_child("DeskReceipt",true,false).text.contains("碧水眼") and ui.find_child("DeskReceipt",true,false).text.contains("二等"),"visible certificate and grade match saved face")
 ui.close();check(not ui.is_open(),"manual close")
 check(farm_hud.visible and walk_hint.is_visible_in_tree(),"open restores existing HUD and its active hint")
 farm_hud.hide();ui.open(station,farm_hud)
 check(ui.is_open() and not farm_hud.visible,"opens with preexisting hidden HUD")
 ui.close();check(not farm_hud.visible,"close never unhides an already hidden HUD")
 ui.queue_free();station.queue_free();farm_hud.queue_free()
 print("LAPIDARY_CHECKS ",total-failures,"/",total)
 quit(1 if failures else 0)
