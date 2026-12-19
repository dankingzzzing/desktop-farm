extends "res://tests/farm_pipe_network.gd"
## Production scene integration for optional per-field Lv2 automation.
## Each launch requires a fresh private absolute --save-dir, never a player's farm.

var harvest_events: Array[Dictionary] = []
var harvest_durability: Array[bool] = []
var model_changes := 0

func upgrade(section: int = 0) -> bool:
	return farm.upgrade_automation(section)

func levels(section: int = 0) -> Dictionary:
	return farm.automation_upgrade_status(section)

func receipt(kind: String, section: int = 0) -> Dictionary:
	return farm.automation_receipt(section,kind)

func observe_harvest(item: Dictionary) -> void:
	harvest_events.append(item.duplicate(true))
	var file := saved()
	harvest_durability.append(file.get("plots",[]).size()>2 and file.plots[0].crop=="" and file.plots[2].crop=="")

func reset_fixture() -> bool:
	if not two_fields():return false
	clear_log()
	harvest_events.clear()
	harvest_durability.clear()
	durable_notices.clear()
	return true

func blocks_upgrade(section: int, why_code: String) -> bool:
	var money: int = farm.coins
	var before := previous_bytes()
	var old := model_changes
	var status := levels(section)
	upgrade(section)
	return status.get("code")==why_code and not status.get("can_upgrade",false) and not str(status.get("reason","")).is_empty() and farm.coins==money and previous_bytes()==before and old==model_changes

func changed_targets(kind: String, expected: Array) -> bool:
	var actor := hydraulic(kind)
	if not is_instance_valid(actor):return false
	return Array(actor.get_meta("last_work_indices",PackedInt32Array()))==expected

func points_hit(points: PackedVector3Array, expected: Array) -> bool:
	if points.size()!=expected.size():return false
	for i in points.size():
		var bed: Vector3 = game.world.to_global(game.world.plot_position(expected[i]))
		if Vector2(points[i].x,points[i].z).distance_to(Vector2(bed.x,bed.z))>.13:return false
	return true

func two_frames() -> void:
	await process_frame
	await process_frame

func test_paid_upgrade() -> void:
	if not reset_fixture():return
	farm.coins=119
	if not check(farm.save_game(),"prepare writable private starting slot"):return
	var north := levels()
	var before_settings: Dictionary = farm.automation_settings()
	check(north.get("level")==1 and north.get("cost")==120 and north.get("water_cap")==3
		and north.get("harvest_cap")==1 and north.get("sow_cap")==1 and levels(1).get("level")==1 and levels(2).get("level")==0,
		"open terrain starts Level 1, other phases default unchanged, price visible")
	check(blocks_upgrade(0,"afford"),"119 gold cannot auto-purchase any upgrade")
	check(blocks_upgrade(2,"locked") and blocks_upgrade(-1,"locked"),"locked and invalid fields cannot take money or modify settings")
	farm.coins=120
	farm.paused=true
	check(blocks_upgrade(0,"paused"),"paused state cannot modify upgrade")
	farm.paused=false
	if not check(farm.save_game(),"write exact price before testing failed delivery"):return
	var old := model_changes
	var original := previous_bytes()
	var pending := pending_backup()
	if not check(DirAccess.make_dir_absolute(pending)==OK,"only obstruct disposable backup staging"):return
	var ignored := not upgrade()
	var cleaned := DirAccess.remove_absolute(pending)==OK
	check(ignored and cleaned and previous_bytes()==original and farm.coins==120 and levels().level==1
		and farm.automation_settings()==before_settings and model_changes==old,
		"failed paid upgrade has no debit, level drift or changed-world notification")
	check(levels().can_upgrade and upgrade() and farm.coins==0 and int(saved().coins)==0 and levels().level==2
		and levels(1).level==1 and not net().active and not pipe().installed
		and not status().water and not status().harvest and not status().sow,
		"pay exactly 120 once; neighboring field, valves and switches untouched")
	check(blocks_upgrade(0,"max_level"),"repeated upgrade stays at max and never rewrites or spends")
	check(farm.load_game(false,false) and farm.coins==0 and levels().level==2 and levels(1).level==1
		and farm.automation_settings().get("levels",{})=={"0":2} and receipt("harvest").is_empty(),
		"persist scoped level and restore it without manufacturing work")
	var legacy: Dictionary = farm.save_snapshot()
	var defaults: Dictionary = legacy.get("automation",{})
	defaults.erase("levels")
	legacy["automation"]=defaults
	check(farm._write_save(legacy,"farm.json") and farm.load_game(false,false) and levels().level==1 and levels(1).level==1 and farm.coins==0,
		"legacy payload without levels loads as Level 1 without deducting or granting anything")
	var corrupted: Dictionary = farm.save_snapshot()
	var bad: Dictionary = corrupted.get("automation",{})
	bad["levels"]={"0":"2","1":99,"2":2,"-1":2}
	corrupted["automation"]=bad
	check(farm._write_save(corrupted,"farm.json") and farm.load_game(false,false)
		and levels().level==1 and levels(1).level==1 and levels(2).level==0,
		"malformed tier or tier on locked field cannot sneak into a save")

func test_classic_and_fixed_water() -> void:
	if not reset_fixture():return
	for i in range(7):stage_plot(i,"carrot",.02,0.)
	if not check(farm.build_irrigation(0) and valve(true) and mode(0,"water"),"install and enable a genuine legacy fixed pipe"):return
	farm.automation.tick(period())
	check(report==[["water",0],["water",1],["water",2]] and validate_receipt("water",[0,1,2],1,"",0,0)
		and int(farm.plots[3].waters)==0 and int(farm.plots[6].waters)==0,
		"Level 1 still irrigates only its first physical row")
	await two_frames()
	var main := installed_model()
	var flow_a: Node3D = bridge().irrigation_flow(0,0)
	var flow_b: Node3D = bridge().irrigation_flow(0,1)
	if not check(is_instance_valid(main) and is_instance_valid(flow_a) and is_instance_valid(flow_b)
		and flow_a.is_playing() and not flow_b.is_playing(), "legacy model shows only the committed row"):return
	check(not main.has_node("PressureDistribution"),"Level 1 has the original valve without regulator")
	if not check(upgrade(),"buy Level 2 after installing pipe"):return
	var regulator: Node3D = main.get_node_or_null("PressureDistribution/PressureGauge/Needle")
	var open_needle: float = regulator.rotation.z if is_instance_valid(regulator) else 0.
	check(installed_model()==main and is_instance_valid(regulator) and regulator.is_visible_in_tree(),
		"fixed pipe Level 2 adds the visible pressure assembly without replacing the existing pipe")
	check(levels().water_cap==6 and levels().harvest_cap==2 and levels().sow_cap==2,
		"fixed pipe Level 2 exposes its two-row and two-bed caps")
	for i in range(7):stage_plot(i,"carrot",.02,0.)
	report.clear()
	event_receipts.clear()
	durable_notices.clear()
	farm.automation.tick(period())
	check(report==[["water",0],["water",1],["water",2],["water",3],["water",4],["water",5]]
		and validate_receipt("water",[0,1,2,3,4,5],2,"",0,0) and int(farm.plots[6].waters)==0
		and event_receipts.size()==6 and event_receipts.all(func(r:Dictionary):return r==receipt("water"))
		and durable_notices.size()==6 and durable_notices.all(func(ok:bool):return ok),
		"one fixed pipe job commits all six beds before six events; never touches other field")
	await two_frames()
	check(installed_model()==main and flow_a.is_playing() and flow_b.is_playing()
		and points_hit(flow_a.target_points(),[0,1,2]) and points_hit(flow_b.target_points(),[3,4,5]),
		"same pipe stays in scene and sprays both physical rows at exact committed targets")
	check(valve(false) and not flow_a.is_playing() and not flow_b.is_playing()
		and is_instance_valid(regulator) and not is_equal_approx(regulator.rotation.z,open_needle),
		"same physical valve shuts down both row effects and visibly returns the gauge needle")
	for i in range(6):stage_plot(i,"carrot",.02,0.)
	report.clear()
	var closed_disk := previous_bytes()
	farm.automation.tick(period())
	check(report.is_empty() and previous_bytes()==closed_disk and int(farm.plots[0].waters)==0 and int(farm.plots[5].waters)==0,
		"closed Level 2 system does not irrigate or substitute the old cart")
	if not reset_fixture():return
	for i in range(6):stage_plot(i,"carrot",.02,0.)
	if not check(upgrade() and mode(0,"water"),"buy Level 2 with a portable cart, no pipe bought"):return
	farm.automation.tick(period())
	check(report==[["water",0],["water",1],["water",2]] and receipt("water").get("count")==3
		and int(farm.plots[3].waters)==0 and is_instance_valid(hydraulic("water")) and installed_model()==null,
		"portable cart remains strictly one physical row even at Level 2")

func test_partial_and_classic_jobs() -> void:
	restore_fixture()
	clear_log()
	for i in 6:stage_plot(i,"carrot",.02,0.)
	farm.coins=400
	if not check(not farm.construction.plot_open(3) and farm.fields.is_open(0) and upgrade() and farm.build_irrigation(0)
		and valve(true) and mode(0,"water"),"start a Level 2 pipe while only the first physical row is unlocked"):return
	farm.automation.tick(period())
	check(report==[["water",0],["water",1],["water",2]] and not farm.construction.plot_open(3)
		and int(farm.plots[3].waters)==0 and receipt("water").get("plots")==[0,1,2],
		"upgraded two-row capacity never cultivates locked terrain")
	if not reset_fixture():return
	for i in range(3):stage_plot(i,"carrot",1.,100.,"carrot",1)
	stage_plot(3,"",0.,0.,"carrot",1)
	stage_plot(4,"",0.,0.,"carrot",1)
	farm.seeds=10
	if not check(mode(0,"harvest") and mode(0,"sow"),"enable both legacy workers at Level 1"):return
	farm.automation.tick(period())
	check(report==[["harvest",0]] and receipt("harvest").get("plots")==[0] and farm.plots[1].crop=="carrot",
		"Level 1 harvest remains one physical bed even when same-crop beds are queued")
	farm.automation.tick(period())
	check(report==[["harvest",0],["sow",0]] and receipt("sow").get("plots")==[0] and farm.plots[3].crop=="" and farm.plots[4].crop=="",
		"Level 1 sow remains one physical bed even with compatible receipted seeds")

func test_laid_gates_and_rollback() -> void:
	if not reset_fixture():return
	for cell: String in ["6:1","6:0","5:0","4:0","3:0","2:0","1:0","6:3","6:4","5:4","1:4","3:4"]:
		if not add_segment(cell):return
	for cell: String in ["1:0","3:0","5:0","1:4","3:4","5:4"]:
		if not add_nozzle(cell):return
	if not check(upgrade() and mode(0,"water") and valve(true),"activate upgraded authored pipe with disconnected head islands"):return
	check(net().wet==[0,1,2,5],"two detached row-2 heads excluded from connected topology")
	for i in range(7):stage_plot(i,"carrot",.02,0.)
	var reserve_value: int = farm.cultivation.RESERVE_READY
	farm.plots[1].reserve=reserve_value
	farm.weather="rain"
	farm.weather_mode="rain"
	farm.automation.tick(period())
	check(report.is_empty() and receipt("water").is_empty(),"rain suppresses the entire upgraded custom batch")
	farm.weather="sun"
	farm.weather_mode="sun"
	var before := previous_bytes()
	var plots: Array = farm.plots.duplicate(true)
	var pending := pending_backup()
	if not check(DirAccess.make_dir_absolute(pending)==OK,"obstruct batch write, not the real save"):return
	farm.automation.tick(period())
	var cleaned := DirAccess.remove_absolute(pending)==OK
	await two_frames()
	var forced_model := installed_model()
	check(cleaned and previous_bytes()==before and farm.plots==plots and report.is_empty() and receipt("water").is_empty()
		and is_instance_valid(forced_model) and not forced_model.has_meta("last_work_indices"),
		"failed custom batch leaves all bed/soil state, disk and scene completely untouched")
	farm.automation.tick(period())
	check(report==[["water",0],["water",2],["water",5]] and validate_receipt("water",[0,2,5],1,"",0,0)
		and int(saved().plots[0].waters)==1 and int(saved().plots[2].waters)==1 and int(saved().plots[5].waters)==1
		and int(farm.plots[1].waters)==0 and farm.plots[1].reserve==reserve_value and int(farm.plots[3].waters)==0 and int(farm.plots[4].waters)==0 and int(farm.plots[6].waters)==0,
		"retry commits once; exact three connected dry beds across two rows, not reservoir, detached or peer field")
	await two_frames()
	check(Array(forced_model.get_meta("last_work_indices",PackedInt32Array()))==[0,2,5],
		"authored model publishes only real committed plots")
	for i in 6:
		var flow: Node3D = bridge().irrigation_target_flow(0,i)
		if i in [0,2,5]:
			check(is_instance_valid(flow) and flow.is_playing() and points_hit(flow.target_points(),[i]),"one accurate physical outlet for plot %d"%i)
		else:
			check(not is_instance_valid(flow),"no animation for dry/disconnected/noneligible plot %d"%i)
	check(farm.load_game(false,false) and levels().level==2 and receipt("water").is_empty() and int(farm.plots[0].waters)==1,
		"reload keeps committed soil and level but not a replayable work order")
	report.clear()
	farm.automation.tick(period())
	check(report.is_empty() and int(farm.plots[0].waters)==1,"reloading cannot double water an already committed job")

func test_harvest_pair() -> void:
	if not reset_fixture():return
	for i in range(4):stage_plot(i,"tomato" if i==1 else "carrot",1.,100.)
	stage_plot(6,"carrot",1.,100.)
	if not check(mode(0,"harvest") and mode(1,"harvest"),"install harvest workers in both fields"):return
	await two_frames()
	var north := hydraulic("harvest")
	var other := hydraulic("harvest",1)
	if not check(is_instance_valid(north) and is_instance_valid(other),"both physical workers exist before purchase"):return
	var deck: Node3D = north.get_node_or_null("MachineryBody/HarvestPackingDeck")
	var old_deck: Node3D = other.get_node_or_null("MachineryBody/HarvestPackingDeck")
	check(deck==null or not deck.is_visible_in_tree(),"Level 1 harvester has no visible extra crate equipment")
	if not check(upgrade(),"buy harvester efficiency in the first field only"):return
	await two_frames()
	deck=north.get_node_or_null("MachineryBody/HarvestPackingDeck")
	check(hydraulic("harvest")==north and hydraulic("harvest",1)==other and is_instance_valid(deck)
		and deck.is_visible_in_tree() and deck.has_node("CrateL") and deck.has_node("CrateR") and deck.has_node("BeltFlight0")
		and (old_deck==null or not old_deck.is_visible_in_tree())
		and int(north.get_meta("automation_level",1))==2 and int(other.get_meta("automation_level",1))==1,
		"same real machine fits visible deck/crates/belt without respawn or neighbor changes")
	var pair: Array[int] = [0,2]
	var invalid: Array[int] = [0,1]
	check(not farm._commit_automation_job("harvest",invalid),"backend rejects wrong-crop request")
	invalid=[0,3]
	check(not farm._commit_automation_job("harvest",invalid),"backend rejects wrong-row request")
	invalid=[0,6]
	check(not farm._commit_automation_job("harvest",invalid),"backend rejects cross-field request")
	var amount_a: int = farm.cultivation.result(farm.plots[0]).amount
	var amount_b: int = farm.cultivation.result(farm.plots[2]).amount
	var inventory_before: Dictionary=farm.inventory.duplicate(true)
	var lots_before: Dictionary=farm.inventory_lots.duplicate(true)
	var records_before: Dictionary=farm.harvest_records.duplicate(true)
	var flags_before: Dictionary=farm.fields.state().duplicate(true)
	var xp_before: Dictionary=farm.progress_data.duplicate(true)
	var plots_before: Array=farm.plots.duplicate(true)
	var original := previous_bytes()
	var pending := pending_backup()
	if not check(DirAccess.make_dir_absolute(pending)==OK,"block two-bed harvest save"):return
	var rejected: bool = not farm._commit_automation_job("harvest",pair)
	var cleaned := DirAccess.remove_absolute(pending)==OK
	await two_frames()
	check(rejected and cleaned and original==previous_bytes() and farm.plots==plots_before and farm.inventory==inventory_before
		and farm.inventory_lots==lots_before and farm.harvest_records==records_before and farm.fields.state()==flags_before and farm.progress_data==xp_before
		and report.is_empty() and harvest_events.is_empty() and receipt("harvest").is_empty() and not north.has_meta("last_work_indices"),
		"failed pair harvest fully restores inventory, lots, records, awards, farm and scene")
	farm.automation.tick(period())
	var units := amount_a+amount_b
	var records_base: int = records_before.get("carrot",0)
	var inventory_base: int = inventory_before.get("carrot",0)
	check(report==[["harvest",0],["harvest",2]] and validate_receipt("harvest",[0,2],1,"carrot",units,0)
		and event_receipts.size()==2 and event_receipts[0]==event_receipts[1]
		and harvest_events.size()==2 and harvest_events[0].id==0 and harvest_events[1].id==2
		and harvest_events[0].amount==amount_a and harvest_events[1].amount==amount_b
		and harvest_durability==[true,true] and int(saved().inventory.carrot)==inventory_base+units and record("carrot")==records_base+units
		and farm.plots[1].crop=="tomato" and farm.plots[3].crop=="carrot" and farm.plots[6].crop=="carrot",
		"durable harvest posts exact quantities plus one event per original bed; mixed crop, other row/field untouched")
	await two_frames()
	check(changed_targets("harvest",[0,2]) and north.has_method("target_points") and points_hit(north.target_points(),[0,2])
		and not other.has_meta("last_work_indices"),"harvester drives the two actual target strips, no neighbor animation")
	check(not farm._commit_automation_job("harvest",pair) and amount("carrot")==inventory_base+units,
		"no duplicate inventory after replaying already committed coordinates")

func test_sow_pair() -> void:
	if not reset_fixture():return
	for i in [0,2,3,6]:stage_plot(i,"",0.,0.,"carrot",1)
	stage_plot(1,"",0.,0.,"carrot",0)
	var one: int = farm.cultivation.seed_cost("carrot",1)
	farm.seeds=one*2
	if not check(mode(0,"sow") and mode(1,"sow"),"attach bee machinery to both fields"):return
	await two_frames()
	var north := hydraulic("sow")
	var other := hydraulic("sow",1)
	if not check(is_instance_valid(north) and is_instance_valid(other) and upgrade(),"upgrade one physical bee only"):return
	await two_frames()
	var twin_dock: Node3D = north.get_node_or_null("SeedWorkerDock/TwinCradleServiceDock")
	var twin_satchel: Node3D = north.get_node_or_null("WorkerFlightRig/CanvasSeedPouch/BraidedTwinSeedSatchel")
	var old_bag: Node3D = other.get_node_or_null("WorkerFlightRig/CanvasSeedPouch/SingleLinenBag")
	check(hydraulic("sow")==north and hydraulic("sow",1)==other and is_instance_valid(twin_dock) and twin_dock.is_visible_in_tree()
		and twin_dock.has_node("CradleLeft") and twin_dock.has_node("CradleRight") and is_instance_valid(twin_satchel)
		and twin_satchel.is_visible_in_tree() and twin_satchel.has_node("SeedSlotLeft") and twin_satchel.has_node("SeedSlotRight")
		and is_instance_valid(old_bag) and old_bag.is_visible_in_tree() and not other.has_node("SeedWorkerDock/TwinCradleServiceDock"),
		"upgraded and original bees coexist with real twin slots/cradles or old bag on the same stable actors")
	var pair: Array[int]=[0,2]
	var invalid: Array[int]=[0,1]
	check(not farm._commit_automation_job("sow",invalid),"cannot batch unlike planting modes")
	invalid=[0,3]
	check(not farm._commit_automation_job("sow",invalid),"cannot batch distant physical row")
	farm.seeds=one
	check(farm.automation.job_indices("sow",0)==[0] and not farm._commit_automation_job("sow",pair),
		"budget for one bed does not permit even a partial unauthorized pair")
	farm.seeds=one*2
	var before := previous_bytes()
	var before_serial: int = farm.plant_serial
	var before_plots: Array=farm.plots.duplicate(true)
	var before_discovery: Dictionary=farm.discovered_crops.duplicate(true)
	var pending := pending_backup()
	if not check(DirAccess.make_dir_absolute(pending)==OK,"block two-bed sow save"):return
	var rejected: bool = not farm._commit_automation_job("sow",pair)
	var cleaned := DirAccess.remove_absolute(pending)==OK
	await two_frames()
	check(rejected and cleaned and previous_bytes()==before and farm.seeds==one*2 and farm.plant_serial==before_serial
		and farm.plots==before_plots and farm.discovered_crops==before_discovery and receipt("sow").is_empty() and report.is_empty()
		and not north.has_meta("last_work_indices"),"failed seed job restores both plots, exact seeds and serial without animation")
	farm.automation.tick(period())
	check(report==[["sow",0],["sow",2]] and validate_receipt("sow",[0,2],1,"carrot",0,one*2)
		and farm.seeds==0 and int(saved().seeds)==0 and farm.plant_serial==before_serial+2
		and farm.plots[0].crop=="carrot" and int(farm.plots[0].style)==1 and farm.plots[2].crop=="carrot" and int(farm.plots[2].style)==1
		and farm.plots[1].crop=="" and farm.plots[3].crop=="" and farm.plots[6].crop=="" and event_receipts.size()==2
		and event_receipts[0]==event_receipts[1] and durable_notices==[true,true],
		"retry once: seeds exact, compatible crop and style only, one shared receipt already saved for both bed events")
	await two_frames()
	check(changed_targets("sow",[0,2]) and north.has_method("target_points") and points_hit(north.target_points(),[0,2])
		and not other.has_meta("last_work_indices"),"only the upgraded bee gets the two accepted target waypoints")
	check(farm.load_game(false,false) and farm.seeds==0 and farm.plant_serial==before_serial+2 and receipt("sow").is_empty(),
		"reload preserves both plants, exact serial and seed bill without new receipt")
	report.clear()
	farm.automation.tick(period())
	check(report.is_empty() and farm.seeds==0 and farm.plant_serial==before_serial+2,"reload cannot replay the prior seed cost")

func run() -> void:
	farm=root.get_node("Farm")
	slot=farm.save_dir
	print("FARM_AUTOMATION_UPGRADE_PID ",OS.get_process_id())
	if not safe_slot():
		push_error("Pass --test with an empty explicit absolute --save-dir for this integration.")
		quit(2)
		return
	if not farm.has_method("upgrade_automation") or not farm.has_method("automation_upgrade_status"):
		push_error("No production field upgrade API.")
		quit(3)
		return
	farm.automation_action.connect(observe_action)
	farm.harvested.connect(observe_harvest)
	farm.changed.connect(func():model_changes+=1)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	if check(await frame_until(func():return game._world_ready,50.),"desktop farm production scene boots without a window"):
		game.set_process(false)
		test_paid_upgrade()
		await test_classic_and_fixed_water()
		test_partial_and_classic_jobs()
		await test_laid_gates_and_rollback()
		await test_harvest_pair()
		await test_sow_pair()
	game.queue_free()
	await two_frames()
	print("FARM_AUTOMATION_UPGRADE_RESULT ",checks-fails,"/",checks)
	quit(int(fails>0))
