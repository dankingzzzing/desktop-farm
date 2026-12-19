extends SceneTree
## Run with the normal project and an empty explicit --test --save-dir.
## All resources, replies, receipts and state transitions are production paths.
var farm
var game
var report: Array[Array] = []
var durable_notices: Array[bool] = []
var checks := 0
var fails := 0
var slot := ""

func _initialize() -> void:
	create_timer(100.).timeout.connect(func():quit(90))
	call_deferred("run")

func check(ok:bool,label:String) -> bool:
	checks+=1
	fails+=int(not ok)
	print("FARM_AUTOMATION_", "OK " if ok else "FAIL ",label)
	return ok

func frame_until(condition:Callable,seconds:float) -> bool:
	var limit:=Time.get_ticks_msec()+int(seconds*1000.)
	while not condition.call() and Time.get_ticks_msec()<limit:
		await process_frame
	return bool(condition.call())

func safe_slot() -> bool:
	var flags:=Array(OS.get_cmdline_user_args())
	var specified:String=flags.filter(func(arg:String):return arg.begins_with("--save-dir="))[0].trim_prefix("--save-dir=") if flags.any(func(arg:String):return arg.begins_with("--save-dir=")) else ""
	return farm.test_mode and not specified.is_empty() and specified.is_absolute_path() and slot==specified and slot!=OS.get_user_data_dir() and DirAccess.get_files_at(slot).is_empty() and DirAccess.get_directories_at(slot).is_empty()

func restore_fixture() -> void:
	farm.new_farm()
	farm.weather="sun"
	farm.weather_mode="sun"
	farm.minute=620.
	report.clear()

func status() -> Dictionary:
	return farm.automation_status(0)

func period() -> float:
	return float(farm.automation.INTERVAL)

func farm_tick(times:float=1.) -> void:
	farm.advance(period()*times,false)

func stage_plot(index:int,crop:String,p:float,moisture:float,old_crop:String="",old_mode:int=0) -> void:
	var row:Dictionary=farm.plots[index]
	row.merge({"crop":crop,"progress":p,"moisture":moisture,"watered":moisture>8.,"waters":0,"reserve":0,
		"weeds":false,"pests":false,"last_crop":old_crop,"last_style":old_mode,"style":old_mode},true)
	row.erase("result")

func amount(crop:String) -> int:
	return int(farm.inventory.get(crop,0))

func record(crop:String) -> int:
	return int(farm.harvest_records.get(crop,0))

func enable(kind:String) -> bool:
	return farm.set_automation_option(0,kind,true)

func saved() -> Dictionary:
	var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(slot.path_join("farm.json")))
	return data if data is Dictionary else {}

func on_action(kind:String,index:int) -> void:
	report.append([kind,index])
	var snapshot:=saved()
	var disk_rows:Variant=snapshot.get("plots")
	if not disk_rows is Array or index<0 or index>=disk_rows.size():
		durable_notices.append(false)
		return
	var row:Dictionary=disk_rows[index]
	match kind:
		"water":durable_notices.append(float(row.get("moisture",0.))>25.)
		"harvest":durable_notices.append(row.get("crop")=="")
		"sow":durable_notices.append(row.get("crop","")!="" and int(snapshot.get("seeds",-1))==int(farm.seeds))
		_:durable_notices.append(false)

func test_defaults_and_controls() -> void:
	restore_fixture()
	var st:=status()
	check(st.open and not st.water and not st.harvest and not st.sow,"new farm opens with all automation switches off")
	check(not farm.set_automation_option(-1,"sow",true) and not farm.set_automation_option(1,"water",true)
		and not farm.set_automation_option(0,"not-a-tool",true),"closed sections and unknown operations cannot be enabled")
	check(enable("water"),"valid section can install irrigation")
	var legacy:Dictionary=farm.save_snapshot()
	legacy.erase("automation")
	legacy.schema=13
	check(farm._write_save(legacy,"farm.json") and farm.load_game(false,false),"load a legacy schema without automation")
	st=status()
	check(not st.water and not st.harvest and not st.sow,"legacy save does not inherit the previous slot's option")
	stage_plot(0,"carrot",1.,0.)
	stage_plot(1,"tomato",.07,0.)
	stage_plot(2,"",0.,0.,"carrot",0)
	var seed_stock:int=farm.seeds
	farm_tick(4.)
	check(report.is_empty() and farm.plots[0].crop=="carrot" and farm.plots[1].moisture==0. and farm.plots[2].crop=="" and farm.seeds==seed_stock,
		"all-off leaves mature, dry and empty beds for manual work")
	check(farm.harvest_field(0)>0 and farm.water_field(0)>0 and farm.plant_plot(2,"carrot"),
		"manual planting, watering and harvest remain available")
	check(report.is_empty(),"manual actions cannot fabricate an automation notice")

func test_water() -> void:
	restore_fixture()
	stage_plot(0,"carrot",1.,0.)
	stage_plot(1,"tomato",.06,72.)
	stage_plot(2,"",0.,0.)
	check(enable("water"),"activate one section's timed irrigation")
	check(status().water_count==0,"mature, damp and empty beds are not eligible for watering")
	stage_plot(1,"tomato",.06,0.)
	check(status().water_count==1 and not str(status().water_reason).is_empty(),"report one eligible dry bed and useful status")
	farm_tick(.25)
	check(report.is_empty() and farm.plots[1].moisture==0.,"partial interval does not water")
	farm_tick()
	check(report==[["water",1]] and farm.plots[1].moisture>25. and int(farm.plots[1].waters)==1
		and int(saved().plots[1].waters)==1,"only dry growing bed is watered and durable before the report")
	check(status().water_count==0,"successful irrigation removes the bed from eligible count")
	report.clear()
	farm_tick()
	check(report.is_empty() and int(farm.plots[1].waters)==1,"freshly watered crop cannot get duplicate watering")
	stage_plot(1,"tomato",.08,0.)
	farm.weather="rain"
	farm.weather_mode="rain"
	check(status().water_count==0,"rain does not queue irrigation work")
	farm_tick()
	check(report.is_empty() and int(farm.plots[1].waters)==0,"natural rain does not count as a worker action")
	farm.weather="sun"
	farm.weather_mode="sun"
	stage_plot(1,"tomato",.08,0.)
	farm.plots[1].reserve=farm.cultivation.RESERVE_READY
	check(status().water_count==0,"stored reservoir refill is not queued again")
	farm_tick()
	check(report.is_empty(),"reservoir refill never emits an irrigation-worker report")

func test_harvest() -> void:
	restore_fixture()
	stage_plot(0,"carrot",1.,100.)
	stage_plot(1,"tomato",.05,0.)
	var expected:Dictionary=farm.cultivation.result(farm.plots[0])
	check(enable("harvest") and status().harvest_count==1,"only the mature crop is harvestable")
	var before_seed:int=farm.seeds
	var before_serial:int=farm.plant_serial
	farm_tick()
	check(report==[["harvest",0]] and farm.plots[0].crop=="" and farm.plots[1].crop=="tomato"
		and farm.plots[1].progress<1. and farm.seeds==before_seed and farm.plant_serial==before_serial,
		"one ripe bed harvested with no early harvest or implicit planting")
	check(amount("carrot")==expected.amount and record("carrot")==expected.amount
		and int(saved().inventory.carrot)==expected.amount and int(saved().harvest_records.carrot)==expected.amount,
		"ordinary quantity and harvest record committed exactly once")
	check(farm.load_game(false,false) and status().harvest and amount("carrot")==expected.amount
		and farm.plots[0].crop=="","reload recovers enabled setting and finished bed")
	report.clear()
	farm_tick()
	check(report.is_empty() and amount("carrot")==expected.amount and record("carrot")==expected.amount,
		"reload + another advance cannot regrant harvested inventory")

func test_sow() -> void:
	restore_fixture()
	stage_plot(0,"",0.,0.,"carrot",1)
	stage_plot(1,"tomato",.04,0.)
	stage_plot(2,"",0.,0.)
	var price:int=farm.cultivation.seed_cost("carrot",1)
	farm.seeds=price-1
	check(enable("sow") and status().sow_count==0 and not str(status().sow_reason).is_empty(),
		"prior style cost, not default seed cost, governs eligibility")
	farm_tick()
	check(report.is_empty() and farm.seeds==price-1 and farm.plots[0].crop=="","insufficient seeds cannot create one free sow")
	farm.seeds=price
	farm.selected_crop="pumpkin"
	farm.planting_mode=0
	var serial:int=farm.plant_serial
	check(status().sow_count==1,"only one empty plot has affordable valid history")
	farm_tick()
	check(report==[["sow",0]] and farm.seeds==0 and farm.plant_serial==serial+1 and farm.plots[0].crop=="carrot"
		and int(farm.plots[0].style)==1 and farm.plots[1].crop=="tomato" and farm.plots[2].crop=="",
		"bee reuses exact last crop/style, pays cost once, never touches unknown or occupied beds")
	check(farm.load_game(false,false) and status().sow and farm.seeds==0 and farm.plots[0].crop=="carrot"
		and farm.plots[0].style==1,"bee seed debit and newly planted crop survive reload")
	report.clear()
	farm_tick()
	check(report.is_empty() and farm.seeds==0 and farm.plant_serial==serial+1,"reloaded bee never spends again on an occupied bed")
	stage_plot(2,"",0.,0.,"bread_tree",0)
	farm.seeds=99
	check(status().sow_count==0 and str(status().sow_reason).contains("尚未解锁"),"seed budget cannot bypass prior crop unlock")
	farm_tick()
	check(report.is_empty() and farm.plots[2].crop=="" and farm.seeds==99,"bee never sows a locked historical crop")

func test_rollback() -> void:
	restore_fixture()
	stage_plot(1,"tomato",.06,82.)
	stage_plot(0,"carrot",1.,100.)
	check(enable("harvest"),"prepare a durable harvest policy")
	var before:=FileAccess.get_file_as_string(slot.path_join("farm.json"))
	var coin:int=farm.coins
	var pending:=slot.path_join("farm.backup.%d.pending"%OS.get_process_id())
	if not check(DirAccess.make_dir_absolute(pending)==OK,"obstruct only private backup staging path"):return
	farm_tick()
	var remained:bool=report.is_empty() and farm.plots[0].crop=="carrot" and amount("carrot")==0
	var disk_unchanged:=FileAccess.get_file_as_string(slot.path_join("farm.json"))==before
	check(DirAccess.remove_absolute(pending)==OK and remained and disk_unchanged and record("carrot")==0 and farm.coins==coin,
		"write failure rolls back inventory, records and plot without success report")
	farm_tick()
	check(report==[["harvest",0]] and amount("carrot")>0 and record("carrot")==amount("carrot"),
		"retry after recovery succeeds once")

func test_limit_and_offline() -> void:
	restore_fixture()
	stage_plot(0,"",0.,0.,"carrot",0)
	stage_plot(1,"tomato",.02,0.)
	stage_plot(2,"carrot",1.,100.)
	check(enable("water") and enable("harvest") and enable("sow"),"three modes may be configured independently")
	var seeds_before:int=farm.seeds
	farm.paused=true
	farm_tick(4.)
	check(report.is_empty() and farm.seeds==seeds_before and amount("carrot")==0,"pause does not queue farm work")
	farm.paused=false
	farm_tick(3.)
	check(report.size()==1,"large active delta still processes only one plot")
	farm.advance(.1,false)
	check(report.size()==1,"excess time does not backlog a second operation")
	farm_tick()
	farm_tick()
	check(report.size()==3 and report.has(["harvest",2]) and report.has(["water",1]) and report.has(["sow",0]),
		"each of the three distinct ready operations gets a turn")
	stage_plot(0,"",0.,0.,"carrot",0)
	stage_plot(1,"tomato",.03,0.)
	stage_plot(2,"carrot",1.,100.)
	check(farm.save_game(),"prepare a stale fixture from the active save")
	var stale:Dictionary=farm.save_snapshot()
	stale.saved_at=Time.get_unix_time_from_system()-3600.
	check(farm._write_save(stale,"farm.json"),"write stale stamp only into isolated fixture")
	var old_seeds:int=farm.seeds
	var old_inventory:Dictionary=farm.inventory.duplicate(true)
	report.clear()
	# Production offline progress is skipped by ordinary test mode. Temporarily
	# allow it without changing the explicit, previously verified save directory.
	farm.test_mode=false
	var loaded:bool=farm.load_game(true,false)
	farm.test_mode=true
	check(loaded and farm.plots[1].progress>=1. and not farm.offline_report.is_empty(),
		"real production offline maturation path ran on this reloaded test slot")
	var balances_match:bool=farm.inventory.size()==old_inventory.size()
	for product:String in old_inventory:
		balances_match=balances_match and amount(product)==int(old_inventory[product])
	check(report.is_empty() and farm.seeds==old_seeds and balances_match,
		"offline load emits no worker report, consumes no seeds and grants no inventory")
	check(farm.plots[0].crop=="" and farm.plots[2].crop=="carrot" and status().water and status().harvest and status().sow,
		"offline load leaves empty and mature beds for online work without toggling settings")
	farm.advance(.1,false)
	check(report.is_empty(),"offline time does not arm an immediate operation on reconnect")

func test_row_and_world() -> void:
	restore_fixture()
	var build=farm.construction
	build.operations.grant_materials(500,500)
	farm.coins=9000
	if not check(build.start("fields"),"buy original farm expansion to a second row"):return
	build.tick(100.)
	if not check(build.plot_open(5) and not build.plot_open(6),"fixture has precisely two owned rows"):return
	for i in range(7):stage_plot(i,"carrot",.03,0.)
	var world_actor:Node3D=game.world.garden.get_node_or_null("FarmAutomationWorld")
	if not check(world_actor!=null,"main garden instantiates the actual worker bridge"):return
	check(world_actor.get_child_count()==0,"default off creates no worker models")
	var field_ui=game.hud.field_ui
	field_ui.open_fields(0)
	var drawer:Control=field_ui.field_panel.find_child("FieldAutomation",true,false)
	if not check(drawer!=null and drawer.visible,"real field management exposes its optional controls"):return
	var disclosure:=drawer.find_child("AutomationDisclosure",true,false) as Button
	var options:=drawer.find_child("AutomationOptions",true,false) as Control
	var water_toggle:=drawer.find_child("AutomationWater",true,false) as CheckButton
	var harvest_toggle:=drawer.find_child("AutomationHarvest",true,false) as CheckButton
	var sow_toggle:=drawer.find_child("AutomationSow",true,false) as CheckButton
	check(not options.visible and not water_toggle.button_pressed and not harvest_toggle.button_pressed
		and not sow_toggle.button_pressed,"three independent options are collapsed and off by default")
	disclosure.button_pressed=true
	water_toggle.button_pressed=true
	check(options.visible and status().water and not status().harvest and not status().sow
		and saved().get("automation",{}).get("rows",{}).get("0",{}).get("water",false),
		"real toggle persists just the specified option")
	var actor:Node3D=world_actor.worker(0,"water")
	if not check(actor!=null and world_actor.get_child_count()==1 and actor.find_children("*","CollisionObject3D",true,false).is_empty(),
		"installed sprinkler spawns one cosmetic model and no new collider"):return
	check(status().water_count==6,"exactly six owned plots eligible, not the locked next section")
	farm_tick(3.)
	var indices:Array[int]=[]
	for event:Array in report:
		if event[0]=="water":indices.append(int(event[1]))
	indices.sort()
	check(indices==[0,1,2] or indices==[3,4,5],"one job irrigates exactly one physical row, never both rows")
	await process_frame
	await process_frame
	check(actor.get_meta("last_work_indices",PackedInt32Array())==PackedInt32Array(indices),
		"world sprinkler receives only the physically committed beds")
	check(farm.plots[6].moisture==0. and status().water_count==3,"second owned row and locked plot remain dry")
	farm_tick()
	check(report.size()==6 and farm.plots[6].moisture==0.,"next cadence reaches other owned row but not locked plot")
	water_toggle.button_pressed=false
	var pending:=slot.path_join("farm.backup.%d.pending"%OS.get_process_id())
	if check(DirAccess.make_dir_absolute(pending)==OK,"block only isolated settings write"):
		sow_toggle.button_pressed=true
		var msg:Label=drawer.find_child("AutomationSaveError",true,false)
		check(not sow_toggle.button_pressed and not status().sow and msg.visible,
			"failed settings write visibly reverts the real checkbox")
		check(DirAccess.remove_absolute(pending)==OK,"release isolated settings write fixture")
	harvest_toggle.button_pressed=true
	sow_toggle.button_pressed=true
	check(not status().water and status().harvest and status().sow and world_actor.worker(0,"water")==null
		and world_actor.worker(0,"harvest")!=null and world_actor.worker(0,"sow")!=null and world_actor.get_child_count()==2,
		"other toggles swap worker models without remnant or duplicate")
	field_ui._select_field(1)
	check(not drawer.visible,"unowned section has no visible worker settings")
	game.hud.close_modals()

func run() -> void:
	farm=root.get_node("Farm")
	slot=farm.save_dir
	print("FARM_AUTOMATION_PID ",OS.get_process_id())
	if not safe_slot():
		push_error("Pass --test with a fresh absolute --save-dir for this suite.")
		quit(2)
		return
	if not farm.has_method("automation_status") or not farm.has_signal("automation_action"):
		push_error("Production automation API is missing.")
		quit(3)
		return
	farm.automation_action.connect(on_action)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	if check(await frame_until(func():return game._world_ready,50.),"normal game entry booted headlessly"):
		game.set_process(false)
		test_defaults_and_controls()
		test_water()
		test_harvest()
		test_sow()
		test_rollback()
		test_limit_and_offline()
		await test_row_and_world()
		check(not durable_notices.is_empty() and durable_notices.all(func(ok:bool):return ok),
			"every emitted worker action corresponds to already durable state at delivery")
	game.queue_free()
	await process_frame
	await process_frame
	print("FARM_AUTOMATION_RESULT ",checks-fails,"/",checks)
	quit(int(fails>0))
