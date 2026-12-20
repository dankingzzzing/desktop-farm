extends "res://tests/casino_staff_lift.gd"
## Integration: unmodified paid oracle next to a deterministic, untimed exercise.
## Headless visits the physical machine and drives the same action router as a valid ray.
## Never run against player saves; inherited runner enforces a new, empty fixture.
const SIDE := preload("res://scripts/casino_side.gd")
const ECON := preload("res://scripts/casino_economy.gd")
const ENTRIES := ["left","middle","right"]
const ANSWERS := ["left","right","middle"]
const TARGETS := [3,6,3]

func _initialize() -> void:
	print("K31_PRACTICE_INTEGRITY_PID ",OS.get_process_id())
	create_timer(110.).timeout.connect(func():quit(90))
	call_deferred("_run")

func guard_snapshot() -> Dictionary:
	var files := {}
	for file:String in DirAccess.get_files_at(farm.save_dir):
		files[file] = FileAccess.get_sha256(farm.save_dir.path_join(file))
	return {"coins":farm.coins,"chips":farm.casino_chips,"tier":farm.casino_membership_tier,
		"save_files":files,"rng":visit._rng.state,"history":visit.screen._history.duplicate(true),
		"record":visit.screen._record.duplicate(true)}

func paid_baseline() -> bool:
	# Independent four-draw oracle + enumerated outcome counts for all three inlets.
	var factors := [3,1,1,0,1,1,3]
	if not verify(ECON.FARM_RESERVE==60 and ECON.CHIP_CAP==30_000 and SIDE.rules(1).min_bet==5 and SIDE.rules(1).max_bet==30,
		"farm reserve, exchange cap and existing paid limits are unchanged"):return false
	for inlet:int in 3:
		var covered := {}
		for fixture_seed:int in 256:
			var price := 5+fixture_seed%26
			var expected := RandomNumberGenerator.new()
			expected.seed=fixture_seed
			var actual := RandomNumberGenerator.new()
			actual.state=expected.state
			var path := [inlet]
			var mask := 0
			for step:int in 4:
				var turn := expected.randi_range(0,1)
				mask=mask*2+turn
				path.append(int(path.back())+turn)
			var payout := int(factors[path.back()])*price
			var r:Dictionary = SIDE.settle(1,505,60,price,ENTRIES[inlet],actual)
			if not r.ok or r.values!=path or r.payout!=payout or r.chips!=60-price+payout or actual.state!=expected.state:
				return verify(false,"exact paid samples/price for %s seed %d"%[ENTRIES[inlet],fixture_seed])
			covered[mask]=int(factors[path.back()])
		var odds:=[covered.values().count(3),covered.values().count(1),covered.values().count(0)]
		if not verify(covered.size()==16 and odds==([0,10,6] if inlet==1 else [1,11,4]),
			"256 fixed seeds cover every paid branch at "+str(ENTRIES[inlet])):return false
	return true

func published_routes() -> bool:
	# Check all three entrances for each card, not just where a correct answer lands.
	# A left deflection preserves the running channel; a right deflection increments it.
	var official := [[1,0,1,0],[0,1,1,1],[0,0,1,0]]
	for card:int in 3:
		for inlet:int in 3:
			var atlas:Variant=load("res://scripts/casino_peg_practice.gd").new()
			atlas.start()
			for previous:int in card:
				atlas.select(ANSWERS[previous])
				atlas.launch()
				atlas.advance(8.)
				atlas.next()
			var captions:PackedStringArray=atlas.route().split(" ",false)
			var expected:=[inlet]
			if captions.size()!=4:
				return verify(false,"four legible directions on every physical route")
			for step:int in 4:
				var turn:int=int(official[card][step])
				if captions[step]!=(char(21491) if turn==1 else char(24038)):
					return verify(false,"direction "+str(step+1)+" agrees with the authored card")
				expected.append(int(expected.back())+turn)
			atlas.select(ENTRIES[inlet])
			atlas.launch()
			var live:Array=atlas.values.duplicate()
			atlas.advance(10.)
			if not verify(live==expected and atlas.landed()==int(expected.back())+1 and atlas.matched==(ENTRIES[inlet]==ANSWERS[card]),
				"card %d, %s inlet: every published direction, physical slot and result agree"%[card+1,ENTRIES[inlet]]):return false
	return true

func test_tour() -> bool:
	if not paid_baseline() or not published_routes():return false
	farm.set_process(false)
	if not verify(farm.set_casino_wallet(60,0),"fixture starts at exact farm reserve with zero chips"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	visit._rng.seed=7604
	if not verify(visit.has_method("_toggle_peg_practice") and visit.has_method("_practice_action"),"production visit exposes the peg drill's guarded input router"):return false
	visit._toggle_peg_practice()
	var p:Variant=visit._peg_practice
	if not verify(p.phase=="off","practice cannot start from the car park"):return false
	if not verify(await leg(Vector2(0,7.60)) and visit._target()=="entrance","walk to entrance"):return false
	await invoke_world()
	if not verify(visit.floor_index==1 and await leg(Vector2(0.,5.50)) and await leg(Vector2(6.50,-1.25)) and visit._target()=="secondary",
		"physical first-floor route reaches the peg cabinet"):return false
	await invoke_world()
	if not verify(visit._spatial_mode and visit._table_target=="secondary" and p.phase=="off","entering an ordinary table never opts into practice or paid play"):return false
	var before := guard_snapshot()
	visit._toggle_peg_practice()
	if not verify(p.phase=="choose" and p.index==0 and p.selected=="" and visit.screen._history.is_empty(),"zero chips and reserve-only balance can enter empty exercise"):return false
	visit._practice_action("launch")
	visit._practice_action("stake")
	if not verify(p.phase=="choose" and guard_snapshot()==before,"unselected release and stake do nothing"):return false
	# A wrong entrance is allowed: same route, honest mismatch; no automated retry.
	visit._practice_action("right")
	visit._practice_action("launch")
	if not verify(p.phase=="rolling","an explicit wrong choice starts just one observed track"):return false
	p.advance(30.)
	var wrong:Array=p.values.duplicate()
	if not verify(p.phase=="result" and not p.matched and int(wrong.back())+1!=p.target(),"wrong result is not silently corrected"):return false
	p.advance(30.)
	if not verify(p.phase=="result" and p.index==0 and guard_snapshot()==before,"waiting never restarts a failed exercise"):return false
	visit._practice_action("right")
	visit._practice_action("launch")
	p.advance(30.)
	if not verify(p.phase=="result" and p.values==wrong,"repeating the same choice gives the identical public route"):return false
	for i:int in 3:
		if not verify(p.index==i and p.target()==TARGETS[i],"announced target "+str(i+1)):return false
		visit._practice_action(ANSWERS[i])
		visit._practice_action("launch")
		if not verify(p.phase=="rolling" and p.selected==ANSWERS[i],"manual release begins passing drill "+str(i+1)):return false
		var locked:Array=p.values.duplicate()
		var stake_before:int=visit._spatial_stake
		for _press:int in 3:
			for cmd:String in ["left","middle","right","stake","launch"]:
				visit._practice_action(cmd)
			visit._action("bet",{"wager":5,"choice":"left"})
		if not verify(p.phase=="rolling" and p.values==locked and p.selected==ANSWERS[i] and visit._spatial_stake==stake_before and guard_snapshot()==before,
			"repeated inputs cannot alter an active track, wallet, stake or RNG"):return false
		p.advance(30.)
		if not verify(p.matched and int(locked.back())+1==TARGETS[i] and p.phase in ["result","complete"] and guard_snapshot()==before,
			"announced pocket reached without altering any save byte or receipt"):return false
		p.advance(30.)
		if i<2:
			if not verify(p.phase=="result" and p.index==i,"successful exercise waits indefinitely for a manual advance"):return false
			visit._practice_action("launch")
			if not verify(p.phase=="choose" and p.index==i+1 and p.selected=="","next chart is explicitly requested and disarmed"):return false
		else:
			if p.phase=="result":visit._practice_action("launch")
			if not verify(p.phase=="complete","finite practice ends without a paid handoff"):return false
			visit._practice_action("launch")
			p.advance(30.)
			if not verify(p.phase=="complete" and guard_snapshot()==before,"no repetition, deposit or result on completion"):return false
	visit._toggle_peg_practice()
	if not verify(p.phase=="off" and visit._spatial_choice=="" and guard_snapshot()==before,"exit disarms the paid launch without changing anything"):return false
	if not verify(farm.set_casino_wallet(505,60),"fund separate synthetic paid-comparison fixture"):return false
	before=guard_snapshot()
	visit._toggle_peg_practice()
	visit._practice_action("left")
	visit._practice_action("launch")
	if not verify(not visit._settle_bet({"wager":10,"choice":"left"}) and p.phase=="rolling" and guard_snapshot()==before,
		"paid settlement is rejected even with money during free animation"):return false
	visit.handle_input(key_down(KEY_ESCAPE))
	if not verify(p.phase=="off" and not visit.screen.is_open() and guard_snapshot()==before,"Escape during motion cancels and leaves no saved state"):return false
	await invoke_world()
	if not verify(p.phase=="off" and visit._spatial_choice=="","re-open is disarmed and off"):return false
	visit._toggle_peg_practice()
	visit._practice_action("middle")
	visit.handle_input(key_down(KEY_TAB))
	var draft:Dictionary=visit.screen.dice_values()
	if not verify(p.phase=="off" and not visit._spatial_mode and str(draft.get("choice",""))=="" and guard_snapshot()==before,
		"switching to accessible paid controls clears practice selection"):return false
	var pending:String=farm.save_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
	if not verify(DirAccess.make_dir_absolute(pending)==OK,"block only this fixture's next atomic save"):return false
	var refused:bool=not visit._settle_bet({"wager":10,"choice":"right"})
	var released:bool=DirAccess.remove_absolute(pending)==OK
	if not verify(refused and released and before==guard_snapshot(),"paid save failure rolls back the RNG, wallet and receipt after practice"):return false
	var oracle:=RandomNumberGenerator.new()
	oracle.state=int(before.rng)
	var receipt:Dictionary=SIDE.settle(1,505,60,10,"right",oracle)
	visit._action("bet",{"wager":10,"choice":"right"})
	if not verify(visit.screen._history.size()==1 and visit.screen._record.values==receipt.values and visit._rng.state==oracle.state and farm.casino_chips==receipt.chips,
		"one new explicit paid action writes exactly the original four draws and amount"):return false
	var paid:=guard_snapshot()
	for _duplicate:int in 5:
		visit._action("bet",{"wager":10,"choice":"right"})
		visit._toggle_peg_practice()
	if not verify(p.phase=="off" and guard_snapshot()==paid,"duplicate paid inputs and late practice toggles cannot resettle"):return false
	visit.screen._set_direct_results(true)
	visit.handle_input(key_down(KEY_F1))
	if not verify(visit._toggle_peg_practice() and p.phase=="choose" and guard_snapshot()==paid,
		"completed paid receipt and its history survive entering practice"):return false
	visit._practice_action("right")
	visit._practice_action("launch")
	p.advance(30.)
	visit._toggle_peg_practice()
	if not verify(p.phase=="off" and visit._spatial_choice=="" and guard_snapshot()==paid,
		"returning from practice saves no receipt and cannot alter an earlier real payout"):return false
	if not verify(farm.load_game(false) and farm.coins==505 and farm.casino_chips==receipt.chips,"reload sees only the real paid transaction"):return false
	return true