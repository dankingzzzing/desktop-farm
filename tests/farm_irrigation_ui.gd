extends "res://tests/farm_ui_layers.gd"
## Real field-menu controls in a deliberately empty fixture, no rendering needed.
func _initialize() -> void:
 print("FARM_IRRIGATION_UI_PID ",OS.get_process_id())
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(arg):return arg.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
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
 if plant==null:
  check(false,"production planting entry unavailable")
  quit(1)
  return
 click(plant)
 await settle(12)
 var disclosure:=panel.find_child("AutomationDisclosure",true,false) as Button
 var support:=panel.find_child("AutomationIrrigation",true,false) as Control
 if support==null or disclosure==null:
  check(false,"irrigation is part of the field automation panel")
  quit(1)
  return
 check(panel.is_visible_in_tree() and fields.field_index==0 and not support.is_visible_in_tree(),"live planting dock enters north field with irrigation kept inside folded automation")
 fields.field_scroll.ensure_control_visible(disclosure)
 await settle()
 click(disclosure)
 await settle(10)
 check(support.is_visible_in_tree() and hud.modal_open(),"irrigation is visible after expanding the existing panel, not a new dialog")
 var action:=support.find_child("AutomationIrrigationAction",true,false) as Button
 var title:=support.find_child("AutomationIrrigationHeading",true,false) as Label
 var reason:=support.find_child("AutomationIrrigationStatus",true,false) as Label
 var tip:=support.find_child("AutomationIrrigationNote",true,false) as Label
 var water:=panel.find_child("AutomationWater",true,false) as CheckButton
 var viewport:=root.get_visible_rect().grow(-1.)
 fields.field_scroll.ensure_control_visible(action)
 await settle()
 check(viewport.encloses(bounds(panel)) and viewport.encloses(bounds(action)) and bounds(fields.field_scroll).intersects(bounds(action)),"paid construction fits the narrow 900×600 panel scroll")
 var state: Dictionary=farm.irrigation_status(0)
 check(not state.installed and not state.open and state.cost==80 and action.text=="建造喷灌支管 · 80 金币","new save offers optional branch at the explicit domain price")
 check("仍可用喷灌车" in tip.text and "默认关闭" in tip.text and reason.text==state.reason,"real unbuilt reason explains old cart and default shut valve")
 farm.coins=79
 fields.refresh()
 await settle()
 check(action.disabled and reason.text==farm.irrigation_status(0).reason and "还差 1 金币" in tip.text,"insufficient coins disable build with genuine reason and remaining price")
 click(action)
 await settle()
 check(farm.coins==79 and not farm.irrigation_status(0).installed,"clicking disabled build charges nothing and builds nothing")
 farm.coins=80
 fields.refresh()
 await settle()
 check(not action.disabled,"exact balance is sufficient to build")
 click(action)
 await settle()
 state=farm.irrigation_status(0)
 check(state.installed and not state.open and farm.coins==0 and action.text=="开阀" and "关闭" in title.text,"single construction charges exactly 80 and starts with the valve shut")
 check(not water.button_pressed and not farm.automation_status(0).water,"building never switches automation on")
 var save_path: String=farm.save_dir.path_join("farm.json")
 check(FileAccess.file_exists(save_path),"construction is durably saved without an extra save button")
 fields.field_scroll.ensure_control_visible(action)
 await settle()
 action.grab_focus()
 check(root.gui_get_focus_owner()==action,"new valve remains keyboard reachable")
 key(KEY_SPACE)
 await settle()
 state=farm.irrigation_status(0)
 check(state.open and action.text=="关阀" and "打开" in title.text and reason.text==state.reason,"keyboard opens the actual valve, no optimistic state")
 check(not water.button_pressed and "请启用" in tip.text and farm.coins==0,"opening is free and still requires automatic watering to be enabled")
 fields.field_scroll.ensure_control_visible(water)
 await settle()
 click(water)
 await settle()
 check(water.button_pressed and farm.automation_status(0).water,"automatic watering remains an independent switch")
 fields.field_scroll.ensure_control_visible(action)
 await settle()
 click(action)
 await settle()
 check(not farm.irrigation_status(0).open and water.button_pressed and farm.automation_status(0).water and "不改自动浇水勾选" in tip.text,"closing stops the branch without resetting the existing checkbox")
 click(fields.field_tabs[2])
 await settle()
 check(not support.is_visible_in_tree(),"closed field does not offer construction")
 click(fields.field_tabs[0])
 await settle()
 check(support.is_visible_in_tree() and action.text=="开阀","returning to the field displays its own shut valve")
 key(KEY_ESCAPE)
 await settle()
 check(not hud.modal_open() and hud.dashboard.visible,"Esc closes the original panel without a stray overlay")
 check(farm.load_game(false,false),"isolated slot reload succeeds without offline time")
 click(plant)
 await settle()
 check(farm.irrigation_status(0).installed and not farm.irrigation_status(0).open and farm.automation_status(0).water and action.text=="开阀","paid branch, shut valve and independent automation setting persists through load")
 print("FARM_IRRIGATION_UI_RESULT ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
