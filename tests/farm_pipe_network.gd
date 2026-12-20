extends "res://tests/farm_irrigation.gd"
## Integration: the player's authored cells, not a preset or row animation, decide water.
## Launch against a new, explicit private --test --save-dir only.

func net(section: int = 0) -> Dictionary:
	return farm.irrigation_network_state(section)

func quote(action: String, cell: String, section: int = 0) -> Dictionary:
	return farm.irrigation_network_quote(section, action, cell)

func put(action: String, cell: String, section: int = 0) -> bool:
	return farm.edit_irrigation_network(section, action, cell)

func add_segment(cell: String, section: int = 0) -> bool:
	var coins: int = farm.coins
	return check(bool(quote("pipe", cell, section).ok) and put("pipe", cell, section)
		and farm.coins == coins - 6 and cell in net(section).pipes, "place paid segment " + str(section) + "/" + cell)

func add_nozzle(cell: String, section: int = 0) -> bool:
	var coins: int = farm.coins
	return check(bool(quote("nozzle", cell, section).ok) and put("nozzle", cell, section)
		and farm.coins == coins - 8 and cell in net(section).nozzles, "mount paid nozzle " + str(section) + "/" + cell)

func rejects(section: int, action: String, cell: String, expectation: String) -> bool:
	var coins: int = farm.coins
	var before := previous_bytes()
	var signals: int = valve_events.size()
	var verdict := quote(action, cell, section)
	var persisted := put(action, cell, section)
	return check(not bool(verdict.get("ok", false)) and not str(verdict.get("reason", "")).strip_edges().is_empty()
		and not persisted and before == previous_bytes() and signals == valve_events.size() and coins == farm.coins, expectation)

func topology(section: int = 0) -> Dictionary:
	var n := net(section)
	return {"active":n.active, "open":n.open, "pipes":n.pipes.duplicate(), "nozzles":n.nozzles.duplicate(),
		"wet":n.wet.duplicate(), "connected":n.connected.duplicate(), "paths":n.paths.duplicate(true)}

func identical_members(left: Array, right: Array) -> bool:
	if left.size() != right.size(): return false
	for v in right:
		if left.count(v) != 1: return false
	return true

func valid_route(n: Dictionary, target: int, endpoint: String) -> bool:
	var path: Array = n.paths.get(target, [])
	if path.is_empty() or path.front() != "6:2" or path.back() != endpoint: return false
	var seen := {}
	for i in path.size():
		var cell: String = path[i]
		if seen.has(cell) or not cell in n.connected: return false
		seen[cell] = true
		if i > 0:
			var a := str(path[i-1]).split(":")
			var b := cell.split(":")
			if absi(int(a[0]) - int(b[0])) + absi(int(a[1]) - int(b[1])) != 1: return false
	return true

func test_transactions() -> void:
	if not two_fields(): return
	clear_log()
	var empty := net()
	check(not empty.active and empty.editable and str(empty.source) == "6:2" and empty.pipes.is_empty()
		and empty.nozzles.is_empty() and empty.pipe_cost == 6 and empty.nozzle_cost == 8,
		"unbuilt section exposes real grid source and separate prices; does not install anything")
	var plants_before: Array = farm.plots.duplicate(true)
	farm.coins = 5
	if not check(farm.save_game(), "seed affordable-failure fixture"): return
	rejects(0,"pipe","6:1","five coins cannot buy a pipe")
	farm.coins = 100
	if not check(farm.save_game(),"sufficient private fixture funds"): return
	rejects(0,"pipe","6:2","source cannot be replaced")
	rejects(0,"remove","6:2","source cannot be demolished")
	rejects(0,"pipe","1:1","crop crown cannot be dug up")
	rejects(0,"pipe","-1:2","negative column rejected")
	rejects(0,"pipe","7:4","off-field segment cannot reach neighboring field")
	rejects(0,"pipe","3:5","off-grid row rejected")
	rejects(0,"pipe","00:1","ambiguous coordinates cannot alias an existing cell")
	rejects(2,"pipe","6:1","locked field cannot buy segments")
	rejects(-1,"pipe","6:1","negative field cannot resolve through array wrapping")
	rejects(0,"bogus","6:1","unknown construction item cannot spend")
	rejects(0,"nozzle","1:0","no nozzle can hover without a pipe")
	var untouched_neighbor := topology(1)
	if not add_segment("4:1"): return
	check(net().active and not net().open and net().wet.is_empty() and not net(1).active,
		"first paid part starts closed in its own field; no preset fee, nozzle or reach")
	rejects(0,"pipe","4:1","duplicate tile not charged")
	rejects(0,"nozzle","4:1","non-service-pad cannot carry a nozzle")
	if not add_segment("1:0"): return
	farm.coins=7
	if not check(farm.save_game(),"save fixture below cost of spray head"): return
	rejects(0,"nozzle","1:0","seven coins cannot buy a nozzle")
	farm.coins=75
	if not add_nozzle("1:0"): return
	rejects(0,"nozzle","1:0","duplicate nozzle rejected")
	check(net().wet.is_empty() and net().paths.is_empty() and not "1:0" in net().connected,
		"laid head can exist disconnected without water")
	var cash:int=farm.coins
	check(put("remove","1:0") and farm.coins == cash and not "1:0" in net().nozzles and not "1:0" in net().pipes,
		"demolish nozzle-bearing segment once without a refund")
	rejects(0,"remove","1:0","empty cell cannot pay a second refund")
	check(put("remove","4:1") and net().active and net().pipes.is_empty() and farm.plots == plants_before
		and topology(1) == untouched_neighbor,"empty authored network stays custom; no plot or neighbor changed")
	stage_plot(0,"carrot",.02,0.)
	check(valve(true) and mode(0,"water"), "open empty custom network and opt in")
	farm_tick()
	check(report.is_empty() and int(farm.plots[0].waters)==0, "empty custom network does not fall back to a free cart")
	check(farm.load_game(false,false) and net().active and net().pipes.is_empty(),
		"demolished custom field stays custom after reload")

func test_live_network() -> void:
	if not two_fields(): return
	clear_log()
	if not check(farm.build_irrigation(0) and valve(true), "prepare open historical preset before custom build"): return
	if not add_segment("1:0") or not add_nozzle("1:0"): return
	check(not net().open and net().active, "first authored segment closes formerly open prefab")
	for cell: String in ["6:1","6:0","5:0","4:0","3:0","2:0","4:1","4:2","5:2","6:3","6:4","5:4"]:
		if not add_segment(cell): return
	if not add_nozzle("5:0") or not add_nozzle("5:4"): return
	var layout := net()
	check(identical_members(layout.wet,[0,2,5]) and layout.connected.size()==layout.pipes.size()+1
		and valid_route(layout,0,"1:0") and valid_route(layout,2,"5:0") and valid_route(layout,5,"5:4"),
		"elbows, tee and loop reach only three actual nozzle beds; each route is contiguous and cycle-free")
	var old := topology()
	var balance: int = farm.coins
	check(farm.load_game(false,false) and farm.coins == balance and old == topology(), "reload restores exact authored graph and routing")
	var peer := topology(1)
	check(add_segment("1:0",1) and add_nozzle("1:0",1) and net(1).wet.is_empty() and topology() == old
		and peer != topology(1),"identically numbered neighbor segment has its own source; cannot borrow main network")
	# Sow controlled dry crops: two connected on row 0, one on row 1, and three never supplied.
	for index in range(6): stage_plot(index,"carrot",.02,0.)
	stage_plot(6,"tomato",.02,0.)
	check(mode(0,"water") and mode(1,"water") and valve(true,1), "enable two fields with independent valves")
	farm_tick()
	check(report.is_empty() and int(farm.plots[0].waters)==0, "closed connected field cannot irrigate; disconnected open peer cannot irrigate")
	check(valve(true) and farm.set_automation_option(0,"water",false),"open valve independently of timer opt-in")
	farm_tick()
	check(report.is_empty() and int(farm.plots[0].waters)==0, "open pipe without water mode has no side effects")
	check(mode(0,"water"),"opt in to active custom network")
	farm.weather="rain"
	farm.weather_mode="rain"
	farm_tick()
	check(report.is_empty() and farm.automation_receipt(0,"water").is_empty(), "rain is never attributed to a pipe")
	farm.weather="sun"
	farm.weather_mode="sun"
	for index in range(7): stage_plot(index,"carrot",.02,0.)
	farm_tick()
	check(report == [["water",0],["water",2]] and validate_receipt("water",[0,2],1,"",0,0)
		and int(saved().plots[0].waters)==1 and int(saved().plots[2].waters)==1 and int(farm.plots[1].waters)==0
		and int(farm.plots[5].waters)==0 and int(farm.plots[6].waters)==0,
		"first job wets only plumbed eligible beds of one row; receipt and saved crops agree; nearby row/peer untouched")
	await process_frame
	await process_frame
	await inspect_live_flow([0,2])
	farm_tick()
	check(validate_receipt("water",[5],2,"",0,0) and int(farm.plots[5].waters)==1 and int(farm.plots[3].waters)==0,
		"other row waits for next job, then only its nozzle can work")
	# First break one side of a ring: path reroutes without teleporting. Then cut the spur.
	check(put("remove","6:1") and identical_members(net().wet,[0,2,5]) and valid_route(net(),0,"1:0")
		and not "6:1" in net().paths[0], "single cut in loop reroutes the physical water path")
	check(put("remove","2:0") and identical_members(net().wet,[2,5]) and not net().paths.has(0)
		and "1:0" in net().nozzles and net().open, "cutting branch strands mounted head immediately while trunk stays open")
	stage_plot(0,"carrot",.02,0.)
	stage_plot(2,"carrot",.02,0.)
	report.clear()
	farm_tick()
	check(report == [["water",2]] and int(farm.plots[0].waters)==0 and int(farm.plots[0].moisture)==0
		and validate_receipt("water",[2],3,"",0,0), "first real job after cut cannot water detached head or pretend to irrigate whole row")
	await process_frame
	await process_frame
	await inspect_live_flow([2])
	if not add_segment("2:0"):return
	farm_tick()
	check(report==[["water",2],["water",0]] and validate_receipt("water",[0],4,"",0,0)
		and int(saved().plots[0].waters)==1, "reconnecting cut resumes only freshly eligible bed, exactly once")
	# A reachable head above an empty, mature, or charged bed still must not emit a job.
	stage_plot(0,"",0.,0.)
	stage_plot(2,"carrot",1.,100.)
	stage_plot(5,"carrot",.02,0.)
	farm.plots[5].reserve=farm.cultivation.RESERVE_READY
	report.clear()
	farm_tick()
	check(report.is_empty() and int(farm.plots[5].waters)==1 and farm.plots[5].reserve==farm.cultivation.RESERVE_USED
		and farm.automation_receipt(0,"water").sequence==4,
		"connected pipe cannot bypass empty/mature/reservoir eligibility")
	check(valve(false) and not net().open and not net().pipes.is_empty(),"can shut down an authored line without demolishing it")
	var before := topology()
	var money: int = farm.coins
	check(farm.load_game(false,false) and topology()==before and farm.coins==money and not net(1).nozzles.is_empty()
		and not net(1).wet.has(6) and farm.automation_receipt(0,"water").is_empty(),
		"reload saves each field exact layout and closed valve; never replays journal as a new job")

func inspect_live_flow(indices: Array) -> void:
	var actor: Node3D = installed_model()
	var w := bridge()
	if not check(is_instance_valid(actor) and actor.has_method("route_for") and w.has_method("irrigation_target_flow"),
		"actual main scene hosts an authored pipe actor and per-head flows, not the old prefab"): return
	var actual := Array(actor.get_meta("last_work_indices", PackedInt32Array()))
	check(identical_members(actual,indices) and hydraulic("water")==null, "3D actor shows just the committed beds, with no cart substitute")
	for index: int in range(3):
		var flow = w.irrigation_target_flow(0,index)
		if not index in indices:
			check(not is_instance_valid(flow) or not flow.is_playing(),"no spray for unserved head %d"%index)
			continue
		var path: Array = net().paths[index]
		var route: Array = actor.route_for(path)
		var nozzle: Vector3 = actor.nozzle_tip(path.back())
		check(not route.is_empty() and nozzle.is_finite() and route.back().distance_to(nozzle)<.025
			and is_instance_valid(flow) and flow.is_playing(), "rendered route ends at the exact spraying nozzle for plot %d"%index)
		if is_instance_valid(flow):
			var points = flow.target_points()
			var bed := HandoffLayout.plot_center(index)
			check(points.size()==1 and Vector2(points[0].x,points[0].z).distance_to(bed)<.12,
				"visible jet lands at the actual bed of plot %d"%index)

func test_neighbor_indices() -> void:
	if not two_fields(): return
	clear_log()
	for cell: String in ["6:1","6:0","5:0","4:0","3:0","2:0","1:0"]:
		if not add_segment(cell,1): return
	if not add_nozzle("1:0",1): return
	check(net(1).wet == [6] and valid_route(net(1),6,"1:0") and not net().active,
		"second field nozzle resolves to global plot 6, never first field's plot 0")
	stage_plot(6,"carrot",.02,0.)
	stage_plot(0,"carrot",.02,0.)
	check(mode(1,"water") and valve(true,1),"enable watered neighbor only")
	farm_tick()
	check(report == [["water",6]] and int(farm.plots[0].waters)==0 and int(saved().plots[6].waters)==1
		and farm.automation_receipt(1,"water").get("plots")==[6] and farm.automation_receipt(0,"water").is_empty(),
		"isolated neighbor waters only its own absolute plot with its own receipt")
	check(mode(0,"water") and not net().active, "enable movable cart only in untouched field")
	farm_tick()
	check(report==[["water",6],["water",0]] and int(farm.plots[0].waters)==1 and not net().active,
		"untouched field keeps movable legacy waterer beside a real authored neighbor")

func test_broken_write() -> void:
	if not two_fields(): return
	clear_log()
	farm.coins=300
	if not check(farm.save_game(),"seed rollback fixture"):return
	var before := topology()
	var bytes := previous_bytes()
	var signals: int = valve_events.size()
	var pending := pending_backup()
	if not check(DirAccess.make_dir_absolute(pending)==OK,"obstruct only disposable backup staging"):return
	var refused := not put("pipe","6:1")
	var unlocked := DirAccess.remove_absolute(pending)==OK
	check(unlocked and refused and before == topology() and bytes == previous_bytes() and farm.coins == 300
		and signals == valve_events.size(),"unsaved first pipe cannot consume money, switch modes or publish a change")
	if not add_segment("6:1"):return
	bytes=previous_bytes()
	before=topology()
	signals=valve_events.size()
	if not check(DirAccess.make_dir_absolute(pending)==OK,"obstruct only synthetic removable section"):return
	refused=not put("remove","6:1")
	unlocked=DirAccess.remove_absolute(pending)==OK
	check(unlocked and refused and before==topology() and bytes==previous_bytes() and farm.coins==294
		and signals==valve_events.size(),"failed cut doesn't disconnect model, change save, or publish a removal")
	check(put("remove","6:1") and net().pipes.is_empty() and farm.coins==294,
		"same cut succeeds exactly once after write recovery")

func run() -> void:
	farm=root.get_node("Farm")
	slot=farm.save_dir
	print("FARM_PIPE_NETWORK_PID ",OS.get_process_id())
	if not safe_slot():
		push_error("Pass --test and a fresh absolute --save-dir for pipe-network integration.")
		quit(2)
		return
	if not farm.has_method("irrigation_network_state") or not farm.has_method("edit_irrigation_network") or not farm.has_method("irrigation_network_quote"):
		push_error("Production authored pipe APIs unavailable.")
		quit(3)
		return
	farm.automation_action.connect(observe_action)
	farm.irrigation_changed.connect(observe_valve)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	if check(await frame_until(func():return game._world_ready,50.),"original farm world boots headlessly"):
		game.set_process(false)
		test_transactions()
		await test_live_network()
		test_neighbor_indices()
		test_broken_write()
	game.queue_free()
	await process_frame
	await process_frame
	print("FARM_PIPE_NETWORK_RESULT ", checks-fails, "/", checks)
	quit(int(fails>0))
