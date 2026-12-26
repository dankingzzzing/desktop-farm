extends "res://tests/farm_ui_layers.gd"
const Layout=preload("res://scripts/ranch_layout.gd")
## Headless, window-sized real gameplay widget and save reload test.
func _initialize() -> void:
 print("FARM_AUTOMATION_UI_PID ",OS.get_process_id())
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Use --test and a new isolated --save-dir")
  quit(2)
  return
 root.size=Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 hud=game.hud
 await settle()
 var fields: Node=hud.field_ui
 var panel: Control=fields.field_panel
 var plant:=hud.dashboard.find_child("Plant",true,false) as Button
 check(plant!=null and plant.is_visible_in_tree(),"production dock entry is available")
 if plant==null:
  quit(1)
  return
 click(plant)
 await settle(12)
 check(panel.visible and hud.modal_open(),"mouse click from production dock opens field management")
 var automation:=panel.find_child("FieldAutomation",true,false) as Control
 if automation==null:
  check(false,"farm automation is missing")
  quit(1)
  return
 var disclosure:=automation.find_child("AutomationDisclosure",true,false) as Button
 var options:=automation.find_child("AutomationOptions",true,false) as Control
 var status0: Dictionary=farm.automation_status(0)
 check(fields.field_index==0 and status0.open,"fresh field starts at the open north field")
 check(disclosure.is_visible_in_tree() and not options.visible and "默认关闭" in disclosure.text,"new save keeps the automation card collapsed and disabled")
 var covers:=root.get_visible_rect().grow(-1.)
 check(covers.encloses(bounds(panel)),"the 900×600 farm modal fits within the window")
 fields.field_scroll.ensure_control_visible(disclosure)
 await settle()
 click(disclosure)
 await settle(10)
 check(options.is_visible_in_tree(),"mouse opens automation inside field scroll")
 var coverage:=automation.find_child("AutomationCoverage",true,false) as Label
 var sow_plan:=automation.find_child("AutomationSeedPlan",true,false) as Label
 var count:=0
 for index: int in Layout.field_plots(0):
  if farm.construction.plot_open(index):count+=1
 check(coverage.text.contains("覆盖 %d 畦"%count) and coverage.text.contains("%d 颗种子"%farm.seeds),"shows actual plottable coverage and seed balance")
 check(sow_plan.text.contains("上次种的品种") and sow_plan.text.contains("先手种"),"explains that changing the crop requires manual planting")
 var plan_button:=options.find_child("RotationPlan",true,false) as Button
 fields.field_scroll.ensure_control_visible(plan_button)
 await settle()
 click(plan_button)
 await settle()
 var plan:Dictionary=farm.automation_status(0)
 check(plan.harvest and plan.water and plan.sow and not plan.care,"one transaction enables available equipment only")
 click(plan_button)
 await settle()
 plan=farm.automation_status(0)
 check(not plan.harvest and not plan.water and not plan.sow,"second click disarms complete rotation")
 var initial_seeds: int=farm.seeds
 var initial_coins: int=farm.coins
 for pair: Array in [["water","AutomationWater"],["harvest","AutomationHarvest"],["sow","AutomationSow"]]:
  var toggle:=options.find_child(pair[1],true,false) as CheckButton
  var reason:=options.find_child(pair[1]+"Status",true,false) as Label
  check(not toggle.button_pressed and reason.text==farm.automation_status(0)[pair[0]+"_reason"],"%s reflects the dormant domain state"%pair[0])
  fields.field_scroll.ensure_control_visible(toggle)
  await settle()
  check(covers.encloses(bounds(toggle)) and bounds(fields.field_scroll).intersects(bounds(toggle)),"%s reachable in narrow panel scroll"%pair[0])
  click(toggle)
  await settle()
  check(toggle.button_pressed and farm.automation_status(0)[pair[0]],"%s toggles through live field widget"%pair[0])
  check(reason.text==farm.automation_status(0)[pair[0]+"_reason"],"%s reports genuine domain status"%pair[0])
 check(farm.seeds==initial_seeds and farm.coins==initial_coins,"configuring automation does not spend or buy resources")
 check("已启用 3 项" in disclosure.text,"disclosure shows enabled task count")
 var handoff:=options.find_child("AutomationManualHold",true,false) as Button
 var hold_note:=options.find_child("AutomationHoldNote",true,false) as Label
 var history:=options.find_child("AutomationHistoryDisclosure",true,false) as Button
 var receipts:=options.find_child("AutomationReceipts",true,false) as Label
 var sow_hint:=options.find_child("AutomationSowHint",true,false) as Label
 check(sow_hint.text==farm.automation_status(0).sow_hint and not sow_hint.text.is_empty(),"actionable sow hint is the current domain instruction")
 check("最近完成 · 本次游玩" in history.text and not receipts.visible,"completed history starts folded and is explicitly not pending")
 fields.field_scroll.ensure_control_visible(history)
 await settle()
 click(history)
 await settle()
 check(receipts.is_visible_in_tree() and receipts.text=="本区还没有自动作业完成。","no optimistic history appears on an unworked field")
 fields.field_scroll.ensure_control_visible(handoff)
 await settle()
 handoff.grab_focus()
 check(root.gui_get_focus_owner()==handoff and covers.encloses(bounds(handoff)),"manual handoff is keyboard reachable inside the narrow modal")
 var save_path: String=farm.save_dir.path_join("farm.json")
 var disk_before_hold:=FileAccess.get_file_as_string(save_path)
 key(KEY_SPACE)
 await settle()
 var held: Dictionary=farm.automation_status(0)
 check(held.manual_hold and held.water and held.harvest and held.sow,"keyboard handoff pauses this field and retains all three switches")
 check(handoff.text=="恢复自动照料" and hold_note.visible and "本次游玩" in hold_note.text and "手动接手中" in disclosure.text,"manual session duration and restore action are explicit")
 check(FileAccess.get_file_as_string(save_path)==disk_before_hold,"handoff does not rewrite the slot")
 farm.weather="sun"
 farm.weather_mode="sun"
 check(farm.plots[2].crop=="" and farm.plant_plot(2,"carrot") and farm.plots[2].crop=="carrot","manual sowing remains available during handoff")
 var dry: float=float(farm.plots[2].moisture)
 farm.automation.tick(farm.automation.INTERVAL)
 fields.refresh()
 check(is_equal_approx(float(farm.plots[2].moisture),dry) and farm.automation_receipt(0,"water").is_empty(),"held bed remains dry and generates no automatic receipt")
 click(handoff)
 await settle()
 check(not farm.automation_status(0).manual_hold and handoff.text=="手动接手" and not hold_note.visible,"mouse restores normal automation without replacing the switches")
 farm.automation.tick(farm.automation.INTERVAL)
 fields.refresh()
 await settle()
 var receipt: Dictionary=farm.automation_receipt(0,"water")
 var water_reason:=options.find_child("AutomationWaterStatus",true,false) as Label
 check(not receipt.is_empty() and receipt.plots==[2] and "已浇水 1 畦" in receipts.text and "第" in receipts.text,"one committed job creates completed history, not a pending announcement")
 check("已浇水" not in water_reason.text and water_reason.text==farm.automation_status(0).water_reason,"completed receipt and current pending reason remain separate")
 var locked: Button=fields.field_tabs[2]
 click(locked)
 await settle()
 check(not automation.is_visible_in_tree(),"locked section has no applicable settings")
 click(fields.field_tabs[0])
 await settle()
 check(automation.is_visible_in_tree() and "已启用 3 项" in disclosure.text,"return to field retains its own configured coverage")
 fields.field_scroll.ensure_control_visible(handoff)
 await settle()
 click(handoff)
 await settle()
 check(farm.automation_status(0).manual_hold,"session handoff active before reload")
 key(KEY_ESCAPE)
 await settle()
 check(not hud.modal_open() and hud.dashboard.visible,"Esc closes field modal and restores normal farm HUD")
 check(farm.load_game(false,false),"settings were already committed to the isolated slot")
 click(plant)
 await settle(10)
 check(automation.is_visible_in_tree() and "已启用 3 项" in disclosure.text and farm.automation_status(0).sow,"reopening after disk reload shows retained settings")
 check(not farm.automation_status(0).manual_hold and farm.automation_receipt(0,"water").is_empty(),"slot reload clears temporary handoff and completed-session history only")
 check(receipts.text=="本区还没有自动作业完成。","reopened widget shows no leftover receipts from loaded session")
 print("FARM_AUTOMATION_UI_RESULT ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
