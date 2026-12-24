extends SceneTree
## Regression for retired optional economy. Use --test --save-dir=<empty directory>.
var checks:=0
var failures:=0
func _initialize()->void:
 print("FARM_WALLET_PID ",OS.get_process_id())
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("_run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
func _run()->void:
 var farm:Node=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  push_error("An explicit empty isolated test save is required.")
  quit(2);return
 var legacy:Dictionary=farm.save_snapshot()
 legacy.coins=321;legacy.casino_chips=47;legacy.casino_membership_tier=3
 legacy.seeds=887
 var invalid:=legacy.duplicate(true);invalid.casino_chips=-1
 check(not farm._saved_data_valid(invalid),"negative retired wallet rejected")
 invalid.casino_chips=0.5
 check(not farm._saved_data_valid(invalid),"fractional retired wallet rejected")
 invalid.casino_chips=9007199254740991
 check(not farm._saved_data_valid(invalid),"inexact combined JSON balance rejected")
 check(farm._write_save(legacy,"farm.json",false),"create valid old-format save in temporary directory")
 check(farm.load_game(false,false) and farm.coins==368 and farm.seeds==887,"retired wallet returns 1:1 to farm coins")
 check(farm.load_game(false,false) and farm.coins==368,"reopening the original old save before committing cannot duplicate coins")
 check(farm.save_game(),"write modern farm save")
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json")))
 check(data.coins==368 and not data.has("casino_chips") and not data.has("casino_membership_tier"),"one wallet only on disk")
 check(farm.load_game(false,false) and farm.coins==368 and farm.seeds==887,"modern disk reload has no second grant")
 check(farm.animals.size()==legacy.animals.size() and farm.plots.size()==legacy.plots.size(),"farmland and livestock survive conversion")
 var scene:Node3D=load("res://scenes/main.tscn").instantiate()
 root.add_child(scene);current_scene=scene
 while not scene._world_ready:await process_frame
 var hud:CanvasLayer=scene.hud
 var garage_entry:Button=hud.root.find_child("OpenPickupGarage",true,false)
 check(is_instance_valid(garage_entry),"farm ledger still provides freight garage")
 if is_instance_valid(garage_entry):garage_entry.pressed.emit()
 check(hud.garage.panel.visible and is_instance_valid(hud.garage.panel.find_child("GarageStock",true,false)),"freight garage opens with warehouse")
 check(not hud.has_signal("casino_requested") and not hud.has_signal("casino_cycle_requested") and hud.garage.panel.find_child("*ToCasino",true,false)==null and not scene.has_method("_visit_casino"),"no casino trip entry or legacy dispatcher")
 check(not farm.save_snapshot().has("lapidary") and ResourceLoader.exists("res://assets/farm_workbench/service_bench.tscn"),"fresh saves omit retired workshop while shared carpentry model retained")
 print("FARM_WALLET_RESULT ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
