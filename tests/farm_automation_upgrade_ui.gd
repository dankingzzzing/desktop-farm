extends "res://tests/farm_ui_layers.gd"
## Production field dock and scroll card, with a wholly isolated autosave slot.
func _initialize() -> void:
 print("FARM_AUTOMATION_UPGRADE_UI_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func reveal(scroll: ScrollContainer, control: Control) -> void:
 await settle()
 scroll.scroll_vertical+=roundi(bounds(control).get_center().y-bounds(scroll).get_center().y)
 await settle()

func run() -> void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  push_error("Use --test and a new empty isolated --save-dir")
  quit(2)
  return
 root.size=Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 hud=game.hud
 game.set_process(false)
 await settle()
 var plant:=hud.dashboard.find_child("Plant",true,false) as Button
 if plant==null:
  check(false,"production farm dock is available")
  quit(1)
  return
 click(plant)
 await settle()
 var fields:Node=hud.field_ui
 var panel:Control=fields.field_panel
 var disclosure:=panel.find_child("AutomationDisclosure",true,false) as Button
 var card:=panel.find_child("AutomationWorkbench",true,false) as Control
 if card==null or disclosure==null:
  check(false,"workbench is part of the auto-care section")
  quit(1)
  return
 check(hud.modal_open() and fields.field_index==0 and not card.is_visible_in_tree(),"workbench is per field and inside folded auto-care, not a global widget")
 fields.field_scroll.ensure_control_visible(disclosure)
 await settle()
 click(disclosure)
 await settle()
 var level:=card.find_child("AutomationWorkbenchLevel",true,false) as Label
 var quote:=card.find_child("AutomationWorkbenchPreview",true,false) as Label
 var limits:=card.find_child("AutomationWorkbenchLimits",true,false) as Label
 var status:=card.find_child("AutomationWorkbenchStatus",true,false) as Label
 var error:=card.find_child("AutomationWorkbenchError",true,false) as Label
 var button:=card.find_child("AutomationWorkbenchUpgrade",true,false) as Button
 var pipe:=panel.find_child("AutomationIrrigationAction",true,false) as Button
 var handoff:=panel.find_child("AutomationManualHold",true,false) as Button
 var history:=panel.find_child("AutomationHistoryDisclosure",true,false) as Button
 var receipts:=panel.find_child("AutomationReceipts",true,false) as Label
 await reveal(fields.field_scroll,button)
 check(card.is_visible_in_tree() and root.get_visible_rect().encloses(bounds(button)) and bounds(fields.field_scroll).encloses(bounds(button)),"action remains scroll-reachable at 900×600: %s within %s"%[bounds(button),bounds(fields.field_scroll)])
 check(level.text=="协作工位 I" and button.text=="升级至 II · 120 金币","free/basic level and one-time upgrade price are explicit")
 check("单排 3 畦" in quote.text and "两排 6 畦" in quote.text and "各 1 畦" in quote.text and "各 2 畦" in quote.text,"comparison states honest once-per-job batch sizes")
 check("喷灌车仍是单排最多 3 畦" in limits.text and "同排同作物" in limits.text and "原配方扣种" in limits.text and "作业间隔不变" in limits.text,"cart fallback, matching crop/row, seeds, and unchanged cadence are visible")
 check(pipe.text=="进入铺管模式","upgrade does not restore the old preset purchase")
 farm.coins=119
 fields.refresh()
 await settle()
 check(button.disabled and status.visible and status.text=="还差 1 金币","real insufficient balance disables purchase and shows exact deficit")
 click(button)
 await settle()
 check(farm.coins==119 and farm.automation_upgrade_status(0).level==1,"disabled purchase spends nothing")
 farm.coins=120
 farm.paused=true
 fields.refresh()
 await settle()
 check(button.disabled and "解除暂停" in status.text,"pause reason takes precedence at a sufficient balance")
 farm.paused=false

 # One custom nozzle should be reported as one, not the upgraded cap of six.
 farm.coins=150
 for cell:String in ["5:0","6:0","6:1"]:
  check(farm.edit_irrigation_network(0,"pipe",cell),"isolated custom pipe stage "+cell)
 check(farm.edit_irrigation_network(0,"nozzle","5:0"),"isolated custom nozzle")
 farm.coins=120
 check(farm.set_automation_option(0,"water",true) and farm.automation.set_manual_hold(0,true),"prepare held field with a deliberate watering opt-in")
 fields.refresh()
 await reveal(fields.field_scroll,button)
 check("接通 1 个喷头" in limits.text and not button.disabled,"preview shows exactly one actual connected nozzle and allows upgrade while held")

 var save_path:String=slot.path_join("farm.json")
 var before_slot:=FileAccess.get_file_as_string(save_path)
 var fault:=slot.path_join("farm.backup.%d.pending"%OS.get_process_id())
 if DirAccess.make_dir_absolute(fault)==OK:
  click(button)
  await settle()
  check(error.visible and "金币没有扣除" in error.text and level.text=="协作工位 I" and farm.coins==120 and FileAccess.get_file_as_string(save_path)==before_slot,"failed write shows honest retry feedback, no debit, no optimistic level (%s · %d · %s)"%[level.text,farm.coins,str(error.visible)])
  check(DirAccess.remove_absolute(fault)==OK,"remove exact empty isolated write-fault fixture")
 else:
  check(false,"create isolated pending-write fault")
 button.grab_focus()
 await settle()
 check(root.gui_get_focus_owner()==button,"upgrade is keyboard reachable")
 key(KEY_SPACE)
 await settle()
 var prefs:Dictionary=farm.automation_status(0)
 check(farm.coins==0 and farm.automation_upgrade_status(0).level==2 and level.text=="协作工位 II · 已满级" and not button.visible and not error.visible,"exact-price keyboard purchase writes level II once and removes the spend control (%s · %d · %s)"%[level.text,farm.coins,str(error.visible)])
 check(prefs.manual_hold and prefs.water and not prefs.harvest and not prefs.sow and handoff.text=="恢复自动照料" and not farm.irrigation_status(0).open,"upgrade preserves held state, deliberate opt-in and closed valve")
 check("两排最多 6 畦" in quote.text and "各最多 2 畦" in quote.text and "接通 1 个喷头" in limits.text,"max level distinguishes upper limits from connected coverage")
 button.pressed.emit()
 await settle()
 check(farm.coins==0 and farm.automation_upgrade_status(0).level==2,"repeat signal cannot buy a second upgrade or go above max level")

 # Actual persisted jobs feed the existing completion history.
 check(farm.automation.set_manual_hold(0,false) and farm.set_automation_option(0,"harvest",true) and farm.set_automation_option(0,"sow",true),"enable harvest and sow for the completion receipt fixture")
 farm.automation.tick(farm.automation.INTERVAL)
 var plots:Array[int]=[0,1]
 for index:int in plots:
  var bed:Dictionary=farm.plots[index]
  bed.merge({"crop":"carrot","progress":1.,"moisture":100.,"watered":true,"style":0,"last_crop":"carrot","last_style":0,"pests":false,"weeds":false},true)
  bed.erase("result")
 farm.seeds=20
 check(farm._commit_automation_job("harvest",plots) and farm._commit_automation_job("sow",plots),"real farm successfully commits same-row pair for both workers")
 await reveal(fields.field_scroll,history)
 click(history)
 await settle()
 var picked:Dictionary=farm.automation_receipt(0,"harvest")
 var sown:Dictionary=farm.automation_receipt(0,"sow")
 check(receipts.visible and "收获 2 畦" in receipts.text and "× %d"%int(picked.get("amount",0)) in receipts.text and "补种 2 畦" in receipts.text and "耗种子 %d 颗"%int(sown.get("seeds_spent",0)) in receipts.text,"real receipts show batch size, stored produce units and exact seed deduction")
 click(fields.field_tabs[2])
 await settle()
 check(not card.is_visible_in_tree(),"locked field has no purchase target")
 key(KEY_ESCAPE)
 await settle()
 check(not hud.modal_open() and hud.dashboard.visible,"Esc restores the standard dashboard")
 check(farm.load_game(false,false),"reload the isolated durable save")
 fields.open_fields(0)
 await settle()
 check(level.text=="协作工位 II · 已满级" and farm.automation_upgrade_status(0).level==2 and not farm.automation_status(0).manual_hold,"loaded upgrade persists, temporary handoff does not")
 print("FARM_AUTOMATION_UPGRADE_UI_RESULT ",checks-failures,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(0 if failures==0 else 1)
