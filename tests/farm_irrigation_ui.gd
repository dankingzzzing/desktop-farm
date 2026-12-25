extends "res://tests/farm_ui_layers.gd"
## Production planting dock → field settings → 3D pipe mode. Legacy layouts
## remain usable; simply inspecting a new field never buys the old 80g preset.
func _initialize() -> void:
 print("FARM_IRRIGATION_UI_PID ",OS.get_process_id())
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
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
 var fields:Node=hud.field_ui
 var panel:Control=fields.field_panel
 var plant:=hud.dashboard.find_child("Plant",true,false) as Button
 click(plant)
 await settle(12)
 var disclosure:=panel.find_child("AutomationDisclosure",true,false) as Button
 var support:=panel.find_child("AutomationIrrigation",true,false) as Control
 if support==null or disclosure==null:
  check(false,"irrigation card is present in production field menu")
  quit(1)
  return
 check(panel.is_visible_in_tree() and fields.field_index==0 and not support.is_visible_in_tree(),"real north-field menu: construction is folded into optional automation")
 fields.field_scroll.ensure_control_visible(disclosure)
 await settle()
 click(disclosure)
 await settle(10)
 var entry:=support.find_child("AutomationIrrigationAction",true,false) as Button
 var valve:=support.find_child("AutomationValveAction",true,false) as Button
 var summary:=support.find_child("AutomationIrrigationStatus",true,false) as Label
 var tip:=support.find_child("AutomationIrrigationNote",true,false) as Label
 var water:=panel.find_child("AutomationWater",true,false) as CheckButton
 farm.coins=0
 fields.refresh()
 fields.field_scroll.ensure_control_visible(entry)
 await settle()
 check(support.is_visible_in_tree() and hud.modal_open(),"entry lives in the existing field menu")
 check(root.get_visible_rect().encloses(bounds(entry)) and bounds(fields.field_scroll).intersects(bounds(entry)),"entry fits the 900×600 scroll")
 check(entry.text=="进入铺管模式" and not entry.disabled and not valve.is_visible_in_tree() and "6 金币" in tip.text and "8 金币" in tip.text,"free entry works with zero coins, showing component prices not an 80g prefab")
 click(entry)
 await settle()
 var bar:=game.find_child("PipeConstructionToolbar",true,false) as Control
 if bar==null or not bar.is_visible_in_tree():
  check(false,"field entry opens the live construction toolbar")
  quit(1)
  return
 check(not hud.modal_open() and not panel.is_visible_in_tree(),"field panel releases modal before world editing")
 check(farm.coins==0 and not farm.irrigation_status(0).installed,"opening and viewing the field spends nothing")
 var area:=bar.find_child("PipeFieldTitle",true,false) as Label
 var nav:=bar.find_child("FinishPipeConstruction",true,false) as Button
 var pipes:=bar.find_child("PipeToolPipe",true,false) as Button
 var nozzles:=bar.find_child("PipeToolNozzle",true,false) as Button
 var eraser:=bar.find_child("PipeToolRemove",true,false) as Button
 var preview:=bar.find_child("PipeHoverQuote",true,false) as Label
 var coverage:=bar.find_child("PipeConnectivity",true,false) as Label
 var guide:=bar.find_child("PipeEditorHelp",true,false) as Label
 check("菜园北区" in area.text and pipes.button_pressed and "6 金币" in pipes.text and "8 金币" in nozzles.text and "不退款" in eraser.text,"field-specific toolbar clearly prices all three tools")
 check(root.get_visible_rect().encloses(bounds(bar)) and not bounds(bar).has_point(root.get_visible_rect().get_center()),"left edge toolbar stays fully visible and clear of the central field")
 click(nozzles)
 await settle()
 check(nozzles.button_pressed and not pipes.button_pressed and farm.coins==0,"selecting the nozzle tool is free and changes its visible state")
 game.pipe_editor.set_tool("pipe")
 game.pipe_editor.select_cell(Vector2i(5,2))
 check("余额不足" in preview.text,"hovered placement tells the player the genuine reason they cannot pay")
 check(not game.pipe_editor.apply_cell(Vector2i(5,2)) and "余额不足" in preview.text and farm.coins==0,"denied click keeps reason visible and does not charge")
 click(nav)
 await settle()
 check(not farm.irrigation_status(0).installed and not farm.irrigation_network_state(0).active and farm.coins==0,"Finish leaves without touching the save or balance")
 # Legacy fixture: existing paid infrastructure remains intact until first real edit.
 farm.coins=120
 check(farm.build_irrigation(0) and farm.set_irrigation_valve(0,true),"install historical fixture and turn valve on")
 fields.open_fields(0)
 await settle(10)
 check(valve.is_visible_in_tree() and valve.text=="关闭阀门" and "会被替换" in summary.text,"existing open preset keeps its valve and warns before conversion")
 fields.field_scroll.ensure_control_visible(entry)
 await settle()
 click(entry)
 await settle()
 bar=game.find_child("PipeConstructionToolbar",true,false)
 check(bar!=null and farm.coins==40 and not farm.irrigation_network_state(0).active and farm.irrigation_status(0).open,"inspecting the existing preset preserves money and working valve")
 if bar==null:
  quit(1)
  return
 game.pipe_editor.select_cell(Vector2i(5,0))
 preview=bar.find_child("PipeHoverQuote",true,false)
 check("左键铺管" in preview.text and "6 金币" in preview.text,"world hover shows what will be installed and price before clicking")
 check(game.pipe_editor.apply_cell(Vector2i(5,0)) and "水管已铺设" in preview.text and farm.coins==34,"accepted installation leaves its success receipt visible even when repeated placement is no longer valid")
 game.pipe_editor.set_tool("nozzle")
 check(game.pipe_editor.apply_cell(Vector2i(5,0)) and farm.coins==26,"install disconnected nozzle through the real editor")
 coverage=bar.find_child("PipeConnectivity",true,false)
 guide=bar.find_child("PipeSupplyConditions",true,false)
 check("接水喷头 0/1" in coverage.text and "断开" in coverage.text and "总阀关" in guide.text and "自动浇水关" in guide.text,"unfed nozzle, closed valve and independent auto switch are not confused")
 game.pipe_editor.set_tool("pipe")
 for cell:Vector2i in [Vector2i(5,2),Vector2i(6,1),Vector2i(6,0)]:
  check(game.pipe_editor.apply_cell(cell),"connect network piece "+str(cell))
 check("接水喷头 1/1" in coverage.text and not "断开" in coverage.text,"connected nozzle count reads real graph, independently of whether valve is open")
 key(KEY_ESCAPE)
 await settle()
 fields.open_fields(0)
 await settle(10)
 fields.field_scroll.ensure_control_visible(valve)
 await settle()
 check(valve.is_visible_in_tree() and valve.text=="打开阀门" and "接水喷头 1/1" in summary.text,"current field restores the correct real valve and coverage")
 valve.grab_focus()
 key(KEY_SPACE)
 await settle()
 check(farm.irrigation_status(0).open and valve.text=="关闭阀门" and not water.button_pressed and "请启用" in tip.text,"keyboard opens valve without enabling auto-watering")
 fields.field_scroll.ensure_control_visible(water)
 await settle()
 click(water)
 await settle()
 check(water.button_pressed and farm.automation_status(0).water,"automatic watering remains an independent opt-in")
 fields.field_scroll.ensure_control_visible(valve)
 await settle()
 click(valve)
 await settle()
 check(not farm.irrigation_status(0).open and water.button_pressed and "不改自动浇水勾选" in tip.text,"closing stops irrigation and keeps the chosen automation option")
 click(fields.field_tabs[2])
 await settle()
 check(not support.is_visible_in_tree(),"locked field does not offer construction")
 key(KEY_ESCAPE)
 await settle()
 check(not hud.modal_open() and hud.dashboard.visible,"Esc restores normal dashboard")
 check(farm.load_game(false,false) and farm.irrigation_network_state(0).wet.size()==1 and not farm.irrigation_status(0).open and farm.automation_status(0).water,"custom placement, valve and independent opt-in survive reload of isolated slot")
 print("FARM_IRRIGATION_UI_RESULT ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
