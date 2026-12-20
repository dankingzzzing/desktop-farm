extends "res://tests/farm_automation_handoff.gd"
## Integration of paid fixed irrigation equipment with real fields, UI and saves.
var valve_events:Array[int] = []
var valve_event_states:Array[Dictionary] = []
var changes_seen:=0

func pipe(section:int=0) -> Dictionary:
	return farm.irrigation_status(section)

func hydraulic(kind:String,section:int=0) -> Node3D:
	var bridge:Node3D=game.world.garden.get_node_or_null("FarmAutomationWorld")
	return bridge.worker(section,kind) if bridge else null

func bridge() -> Node3D:
	return game.world.garden.get_node_or_null("FarmAutomationWorld")

func installed_model(section:int=0) -> Node3D:
	var world:=bridge()
	return world.irrigation_pipe(section) if world!=null and world.has_method("irrigation_pipe") else null

func valve(open:bool,section:int=0) -> bool:
	return farm.set_irrigation_valve(section,open)

func observe_valve(section:int) -> void:
	valve_events.append(section)
	valve_event_states.append(saved().get("irrigation",{}).get("sections",{}).get(str(section),{}).duplicate(true))

func clear_log() -> void:
	report.clear()
	event_receipts.clear()
	valve_events.clear()
	valve_event_states.clear()

func previous_bytes() -> String:
	return FileAccess.get_file_as_string(slot.path_join("farm.json"))

func pending_backup() -> String:
	return slot.path_join("farm.backup.%d.pending"%OS.get_process_id())

func new_fixture() -> void:
	restore_fixture()
	clear_log()
	for i in range(3):stage_plot(i,"",0.,0.)

func test_install_and_legacy() -> void:
	new_fixture()
	farm.coins=79
	if not check(farm.save_game(),"write safe private baseline before exercising purchases"):return
	var disk:=previous_bytes()
	check(pipe().field_open and not pipe().installed and not pipe().can_build and pipe().cost==80
		and pipe().code=="afford" and not str(pipe().reason).is_empty(),"uninstalled field states actual 80-gold requirement")
	check(not farm.build_irrigation(0) and farm.coins==79 and valve_events.is_empty() and previous_bytes()==disk,
		"insufficient balance cannot create a pipeline or debit anything")
	check(not farm.build_irrigation(1) and not valve(true,1) and not valve(true)
		and pipe(1).code=="field_locked","locked or uninstalled field valves cannot be operated")
	farm.coins=80
	if not check(pipe().can_build and farm.build_irrigation(0),"exact affordable cost allows one installation"):return
	check(farm.coins==0 and pipe().installed and not pipe().open and pipe().code=="valve_closed"
		and valve_events==[0] and valve_event_states==[{"installed":true,"open":false}]
		and int(saved().coins)==0 and not farm.automation_status(0).water,
		"one committed installation charges 80, starts closed and does not opt in to watering")
	var close_state:=previous_bytes()
	farm.build_irrigation(0)
	valve(false)
	check(previous_bytes()==close_state and farm.coins==0 and valve_events==[0],
		"repeated build and same-state close neither charge nor emit nor rewrite")
	check(valve(true) and pipe().open and pipe().can_toggle and valve_event_states[-1].open
		and report.is_empty(),"opening durable valve emits only a valve event, not a watering job")
	var open_state:=previous_bytes()
	valve(true)
	check(previous_bytes()==open_state and valve_events==[0,0] and farm.coins==0,
		"same-state open is idempotent and free")
	stage_plot(1,"carrot",.02,0.)
	farm_tick(5.)
	check(report.is_empty() and farm.plots[1].moisture==0. and farm.automation_receipt(0,"water").is_empty(),
		"an open valve without water opt-in does not irrigate, even across multiple intervals")
	check(farm.load_game(false,false) and pipe().installed and pipe().open and farm.coins==0
		and not farm.automation_status(0).water,"reload preserves installed/open state and independent opt-in")
	check(valve(false) and farm.load_game(false,false) and pipe().installed and not pipe().open,
		"explicit close is durable across reload")
	var older:Dictionary=farm.save_snapshot()
	older.erase("irrigation")
	var prior_events:int=valve_events.size()
	check(farm._write_save(older,"farm.json") and farm.load_game(false,false) and not pipe().installed
		and not pipe().open and farm.coins==0 and valve_events.size()==prior_events,
		"pre-feature save loads as uninstalled without migration event or inferred purchase")
	stage_plot(0,"carrot",.04,0.)
	stage_plot(1,"",0.,0.)
	stage_plot(2,"",0.,0.)
	check(mode(0,"water"),"enable pre-existing movable cart mode on an uninstalled field")
	var cart:=hydraulic("water")
	check(cart!=null and str(cart.name)=="RowIrrigator0","uninstalled field keeps the original rolling irrigator model")
	farm_tick()
	check(report==[["water",0]] and farm.plots[0].moisture>25. and not pipe().installed,
		"legacy cart still wets a dry bed without buying new infrastructure")
	var legacy_cart_data:Dictionary=farm.save_snapshot()
	legacy_cart_data["irrigation"]={"sections":{"0":{"installed":true,"open":"true"},"1":{"installed":true,"open":true}}}
	check(farm._write_save(legacy_cart_data,"farm.json") and farm.load_game(false,false) and pipe().installed
		and not pipe().open and not pipe(1).installed and farm.coins==0,
		"malformed opening flag defaults safely closed; locked field cannot inherit installation")

func test_scoped_close() -> void:
	if not two_fields():return
	clear_log()
	stage_plot(0,"tomato",.02,0.)
	stage_plot(1,"carrot",1.,100.)
	stage_plot(2,"",0.,0.,"pumpkin",0)
	stage_plot(6,"tomato",.02,0.)
	if not check(farm.build_irrigation(0) and mode(0,"water") and mode(0,"harvest") and mode(0,"sow") and mode(1,"water"),
		"set closed pipeline in first field and leave legacy irrigator in the second"):return
	var conf:Dictionary=farm.automation_settings()
	check(farm.automation_status(0).water and why(0,"water","valve_closed",false)
		and why(1,"water","ready",true),"only first field's irrigation explains its closed valve")
	farm_tick(4.)
	check(report==[["water",6]] and farm.plots[6].moisture>25. and farm.plots[0].moisture==0.
		and farm.automation_receipt(0,"water").is_empty(),"other field still works; closed pipe cannot silently use legacy cart")
	farm_tick()
	farm_tick()
	check(report==[["water",6],["harvest",1],["sow",2]] and farm.plots[0].moisture==0.
		and amount("carrot")>0 and farm.plots[2].crop=="pumpkin",
		"closed valve does not suppress the same field's mature harvest or bee sowing")
	var count:int=report.size()
	check(farm.water_field(0)>0 and farm.plots[0].moisture>25. and report.size()==count
		and farm.automation_receipt(0,"water").is_empty() and farm.automation_settings()==conf,
		"manual irrigation remains possible and does not emit automatic receipts")

func test_exact_row() -> void:
	if not two_fields():return
	clear_log()
	stage_plot(0,"tomato",.02,0.)
	stage_plot(1,"pumpkin",.02,100.)
	stage_plot(2,"carrot",.03,0.)
	stage_plot(3,"tomato",.02,0.)
	stage_plot(4,"carrot",1.,100.)
	stage_plot(5,"",0.,0.)
	if not check(farm.build_irrigation(0) and valve(true) and mode(0,"water"),
		"install, open and explicitly opt in to fixed pipeline work"):return
	farm.weather="rain"
	farm.weather_mode="rain"
	check(why(0,"water","rain",false),"rain blocks even a paid and open pipeline")
	farm_tick()
	check(report.is_empty() and farm.automation_receipt(0,"water").is_empty(),
		"rain may wet via natural cultivation but pipeline does not report a job")
	farm.weather="sun"
	farm.weather_mode="sun"
	stage_plot(0,"tomato",.02,0.)
	stage_plot(2,"carrot",.03,0.)
	stage_plot(3,"tomato",.02,0.)
	farm_tick()
	check(report==[["water",0],["water",2]] and farm.plots[3].moisture==0. and int(farm.plots[1].waters)==0
		and int(farm.plots[4].waters)==0 and farm.plots[5].crop=="",
		"one fixed line waters only dry growing beds on the same physical row")
	check(validate_receipt("water",[0,2],1,"",0,0) and int(saved().plots[0].waters)==1 and int(saved().plots[2].waters)==1,
		"row receipt lists only actual committed work, excluding wet, empty, mature and next-row beds")
	await process_frame
	await process_frame
	var model:=installed_model()
	var late_flow:Node3D=bridge().irrigation_flow(0,1) if bridge()!=null and bridge().has_method("irrigation_flow") else null
	var actual:Array=Array(model.get_meta("last_work_indices",PackedInt32Array())) if model else []
	var active_flow:Node3D=bridge().irrigation_flow(0,0) if bridge()!=null and bridge().has_method("irrigation_flow") else null
	var installed_ok:bool=model!=null and hydraulic("water")==null and active_flow!=null and late_flow!=null
	var play_ok:bool=installed_ok and actual==[0,2] and active_flow.is_playing() and not late_flow.is_playing()
	if not play_ok:
		print("IRRIGATION_RENDER_DIAGNOSTIC installed=",installed_ok," open=",model.get_meta("valve_open",false) if model else false,
			" indices=",actual," first_playing=",active_flow.is_playing() if active_flow else false,
			" second_playing=",late_flow.is_playing() if late_flow else false)
	if not check(play_ok,
		"built line replaces the cart and animates only the actual successful row"):return
	var before_failure:Dictionary=farm.automation_receipt(0,"water")
	var count:=report.size()
	var pending:=pending_backup()
	if not check(DirAccess.make_dir_absolute(pending)==OK,"block private file rotation for a failed watering job"):return
	farm_tick()
	var removed:=DirAccess.remove_absolute(pending)==OK
	await process_frame
	await process_frame
	check(removed and report.size()==count and farm.automation_receipt(0,"water")==before_failure
		and farm.plots[3].moisture==0. and int(farm.plots[3].waters)==0 and not late_flow.is_playing()
		and model.get_meta("last_work_indices",PackedInt32Array())==PackedInt32Array([0,2]),
		"failed next-row save leaves soil, prior receipt and animation-event count unchanged")
	farm_tick()
	check(farm.plots[3].moisture>25. and report.size()==count+1 and report[-1]==["water",3]
		and validate_receipt("water",[3],2,"",0,0),"retry wets that row once, using the next accepted sequence")

func test_failed_controls() -> void:
	new_fixture()
	farm.coins=250
	if not check(farm.save_game(),"prepare a readable slot for transactional control tests"):return
	var previous:=previous_bytes()
	var pending:=pending_backup()
	if not check(DirAccess.make_dir_absolute(pending)==OK,"permission failure affects only synthetic backup path"):return
	var n:=changes_seen
	var did_not_build:bool=not farm.build_irrigation(0)
	var removed:=DirAccess.remove_absolute(pending)==OK
	check(did_not_build and removed and farm.coins==250 and not pipe().installed and valve_events.is_empty()
		and previous==previous_bytes() and changes_seen==n and installed_model()==null,"failed install leaves balance, saved primary and presentation signal untouched")
	if not check(farm.build_irrigation(0) and farm.coins==170 and pipe().installed and not pipe().open,
		"same affordable install succeeds once after writer recovery"):return
	previous=previous_bytes()
	if not check(DirAccess.make_dir_absolute(pending)==OK,"hold backup stage only for open command"):return
	n=changes_seen
	var old_model:=installed_model()
	var did_not_open:=not valve(true)
	removed=DirAccess.remove_absolute(pending)==OK
	check(did_not_open and removed and not pipe().open and farm.coins==170 and valve_events==[0]
		and previous==previous_bytes() and changes_seen==n and old_model!=null and installed_model()==old_model
		and not bool(old_model.get_meta("valve_open",true)),"failed toggle cannot move the physical valve, debit or alter the save")
	check(valve(true) and pipe().open and old_model.get_meta("valve_open",false),
		"opening succeeds and moves the real valve after the write path is available")
	previous=previous_bytes()
	if not check(DirAccess.make_dir_absolute(pending)==OK,"hold backup stage only for close command"):return
	n=changes_seen
	var did_not_close:=not valve(false)
	removed=DirAccess.remove_absolute(pending)==OK
	check(did_not_close and removed and pipe().open and farm.coins==170 and valve_events==[0,0]
		and previous==previous_bytes() and report.is_empty() and changes_seen==n and installed_model()==old_model and old_model.get_meta("valve_open",false),"failed close keeps prior open presentation and cannot create an automation event")

func run() -> void:
	farm=root.get_node("Farm")
	slot=farm.save_dir
	print("FARM_IRRIGATION_PID ",OS.get_process_id())
	if not safe_slot():
		push_error("Pass --test with a fresh absolute --save-dir for this suite.")
		quit(2)
		return
	if not farm.has_method("build_irrigation") or not farm.has_signal("irrigation_changed"):
		push_error("Production irrigation API unavailable.")
		quit(3)
		return
	farm.automation_action.connect(observe_action)
	farm.irrigation_changed.connect(observe_valve)
	farm.changed.connect(func():changes_seen+=1)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	if check(await frame_until(func():return game._world_ready,50.),"original world boots headlessly"):
		game.set_process(false)
		test_install_and_legacy()
		test_scoped_close()
		await test_exact_row()
		test_failed_controls()
	game.queue_free()
	await process_frame
	await process_frame
	print("FARM_IRRIGATION_RESULT ",checks-fails,"/",checks)
	quit(int(fails>0))
