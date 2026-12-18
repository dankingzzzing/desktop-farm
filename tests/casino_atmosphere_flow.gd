extends SceneTree
## Isolated UI + controller integration. All tenders are synthetic offline game tokens.
## Use --test --save-dir=<empty directory>; --shots also captures actual native viewports.
const ECONOMY := preload("res://scripts/casino_economy.gd")
const VISIT := "res://scripts/casino_visit.gd"
const GAME_IDS := ["dice", "cards", "wheel"]
const CHOICES := ["low", "high", "red"]

var farm: Node
var visit: CanvasLayer
var screen: CanvasLayer
var checks := 0
var failures := 0
var cues: Array[String] = []
var finishes := 0

func _initialize() -> void:
	print("CASINO_ATMOSPHERE_FLOW_PID ", OS.get_process_id())
	create_timer(65.0).timeout.connect(func(): quit(90))
	call_deferred("_run")

func verify(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("ATMOSPHERE_OK ", label)
	return ok

func step_frames(count := 3) -> void:
	for i in count:
		await process_frame

func button(key: String) -> BaseButton:
	return screen.find_child(key, true, false) as BaseButton

func wait_end(board: Control) -> bool:
	var timeout := create_timer(2.0)
	while is_instance_valid(board) and board.busy and timeout.time_left > 0.0:
		await process_frame
	return is_instance_valid(board) and not board.busy

func shot(key: String) -> void:
	if DisplayServer.get_name() == "headless" or not "--shots" in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	verify(img != null and not img.is_empty() and img.get_width() >= 900
		and img.save_png(farm.save_dir.path_join(key+".png")) == OK, "native evidence "+key)

func evidence_path() -> bool:
	return farm.test_mode and Array(OS.get_cmdline_user_args()).any(func(argument):
		return argument.begins_with("--save-dir=")
	) and farm.save_dir != OS.get_user_data_dir() and DirAccess.get_files_at(farm.save_dir).is_empty() 		and DirAccess.get_directories_at(farm.save_dir).is_empty()

func bet(payload: Dictionary) -> void:
	screen.action.emit("bet", payload)

func open_table(floor_no: int, side := false) -> bool:
	if screen.is_open():
		screen.action.emit("close", null)
	visit._switch_room(floor_no)
	visit.body.position = (visit.SECONDARY if side else Vector3.ZERO)+Vector3(0, 0.025, 1.67 if side else 2.43)
	visit.body.velocity = Vector3.ZERO
	visit.body.rotation = Vector3.ZERO
	visit.view.rotation = Vector3.ZERO
	await physics_frame
	var who := "secondary" if side else "table"
	if not verify(visit._target() == who, "F%d reaches production interaction %s" % [floor_no, who]):
		return false
	visit._interact(who)
	if visit._spatial_mode:
		var fallback:=InputEventKey.new()
		fallback.physical_keycode=KEY_TAB
		fallback.pressed=true
		if not verify(visit.handle_input(fallback),"explicit physical station keyboard fallback"):return false
	await step_frames()
	return verify(screen.is_open() and is_instance_valid(screen._tableau), "F%d opens production table panel" % floor_no)

func watch_finished(board: Control) -> void:
	finishes = 0
	board.finished.connect(func(): finishes += 1)

func mid_viewport(board: Control) -> void:
	if DisplayServer.get_name() != "headless":
		verify(screen._world_table_active and not board.visible and screen._veil.color.a==0.,
			"3D view is not covered by a replay surface after resize, %s" % str(root.size))

func test_main(floor_no: int) -> bool:
	var index := floor_no-1
	var id: String = GAME_IDS[index]
	var choice: String = CHOICES[index]
	var start := 180
	if not verify(farm.set_casino_wallet(100_500,start), "initialize isolated F%d fixture" % floor_no):
		return false
	if not await open_table(floor_no):
		return false
	var board: Control = screen._tableau
	watch_finished(board)
	var payload: Dictionary = {"wager": int(ECONOMY.floor_rules(floor_no).min_bet), "choice": choice}
	var expected_rng := RandomNumberGenerator.new()
	expected_rng.seed = 6301+floor_no
	visit._rng.seed = expected_rng.seed
	var expected: Dictionary = ECONOMY.settle(floor_no,100_500,start,payload.wager,choice,expected_rng)
	var history: int = screen._history.size()
	var opening_preview: String = screen._bet_preview.text
	var opening_cap: float = screen._table_wager.max_value
	cues.clear()
	bet(payload)
	var bounded:bool=(board.length >= 1.35 and board.length <= 1.50) if id=="wheel" else (board.length > .10 and board.length <= .91)
	if not verify(board.busy and bounded,
			"%s has brief active animation before result; length %.3f" % [id, board.length]):
		return false
	verify(screen._history.size() == history+1 and farm.casino_chips == int(expected.chips)
		and screen._record.values == expected.values and visit._rng.state == expected_rng.state,
		"%s settles and records the predetermined truth once, before replay" % id)
	verify(not screen._table_result.text.contains(str(expected.outcome)) and button("CasinoPlayOneRound").disabled
		and not screen.can_confirm_round(), "%s withholds outcome text and disables confirmation while busy" % id)
	verify(screen._table_balance.text.contains("回放后显示余额") and not screen._table_balance.text.contains("筹码余额")
		and screen._bet_preview.text == opening_preview and is_equal_approx(screen._table_wager.max_value,opening_cap),
		"%s acknowledges settled wallet without leaking new balance through preview or controls" % id)
	verify(Array(board._recorded_main_values) == expected.values, "%s tableau carries only the exact authoritative faces or pocket" % id)
	var state: int = visit._rng.state
	bet(payload)
	verify(farm.casino_chips == int(expected.chips) and screen._history.size() == history+1
		and visit._rng.state == state, "%s duplicate controller input cannot debit, append, or consume RNG" % id)
	verify(finishes == 0 and not cues.has(id+":reveal") and cues.size() <= 1
		and (cues.is_empty() or cues[0] == id+":start"), "%s only a neutral start cue can precede the reveal" % id)
	if floor_no == 2 and DisplayServer.get_name() != "headless":
		root.size = Vector2i(900,600)
		await step_frames(3)
		mid_viewport(board)
	await shot(id+"_pending")
	var ended := await wait_end(board)
	verify(ended and finishes == 1 and screen._table_result.text.contains(str(expected.outcome))
		and screen._table_result.text.contains("总返还"), "%s reveals authoritative receipt after animation exactly once" % id)
	verify(screen._table_balance.text.contains("筹码余额 %d" % int(expected.chips))
		and not screen._table_balance.text.contains("回放后显示余额"), "%s restores exact visible balance at reveal" % id)
	verify(cues.count(id+":reveal") == 1 and cues.back() == id+":reveal",
		"%s reveal cue follows optional neutral start and fires once" % id)
	var shown: Dictionary = screen._history[0]
	verify(shown.outcome == expected.outcome and int(shown.end) == int(expected.chips)
		and int(shown.net) == int(expected.delta) and int(shown.gross) == int(expected.payout),
		"%s amount, wallet, outcome and history agree" % id)
	board.complete_replay()
	await step_frames()
	verify(finishes == 1 and cues.count(id+":reveal") == 1 and screen._history.size() == history+1
		and visit._rng.state == state, "%s completed replay is inert on a second completion" % id)
	var scroll := screen.find_child("CasinoDialogScroll",true,false) as ScrollContainer
	if scroll != null and scroll.is_ancestor_of(screen._table_result):
		scroll.ensure_control_visible(screen._table_result)
		await step_frames()
	await shot(id+"_receipt")
	if floor_no == 2 and DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280,800)
		await step_frames()
		mid_viewport(board)
	return true

func close_during_replay() -> bool:
	if not await open_table(1): return false
	var payload := {"wager":5,"choice":"low"}
	var before: int = screen._history.size()
	cues.clear()
	bet(payload)
	var record: Dictionary = screen._record.duplicate(true)
	var board: Control = screen._tableau
	var ref: WeakRef = weakref(board)
	verify(board.busy and int(record.chips) == farm.casino_chips, "settled round is still replaying before close")
	screen.action.emit("close",null)
	await step_frames()
	verify(ref.get_ref() == null and not screen.is_open() and screen._history.size() == before+1
		and farm.casino_chips == int(record.chips),"closing mid-replay frees board but preserves committed wallet and history")
	verify(farm.load_game(false) and farm.casino_chips == int(record.chips),"closing replay did not undo the saved synthetic result")
	verify(not cues.has("dice:reveal"),"closing a replay suppresses its later reveal cue")
	visit._receipts()
	await step_frames()
	verify(screen._tableau == null and screen._history[0].outcome == record.outcome,
		"receipt remains readable without replaying or charging again")
	screen.action.emit("close",null)
	return true

func test_direct() -> bool:
	if not await open_table(2): return false
	var shortcut := button("CasinoDirectResults")
	if not verify(shortcut != null, "in-visit direct-results control exists"): return false
	shortcut.button_pressed = true
	await step_frames()
	var board: Control = screen._tableau
	watch_finished(board)
	cues.clear()
	var before: int = screen._history.size()
	bet({"wager":25,"choice":"high"})
	await step_frames()
	var record: Dictionary = screen._record.duplicate(true)
	verify(not board.busy and record.has("outcome") and screen._table_result.text.contains(str(record.get("outcome","missing")))
		and screen._history.size() == before+1 and farm.casino_chips == int(record.get("chips",-1)),
		"direct results skip motion but show one genuine stored outcome")
	verify(cues == ["cards:reveal"] and finishes == 1,"direct mode has one truthful reveal and no synthetic start cue")
	var scroll := screen.find_child("CasinoDialogScroll",true,false) as ScrollContainer
	if scroll != null and scroll.is_ancestor_of(screen._table_result):
		scroll.ensure_control_visible(screen._table_result)
		await step_frames()
	await shot("direct_receipt")
	if not await open_table(2,true): return false
	var coins: int = farm.coins
	var chips: int = farm.casino_chips
	var history: int = screen._history.size()
	cues.clear()
	screen.action.emit("observe",null)
	await step_frames()
	var observation: Control = screen._tableau
	verify(observation.kind == "observe" and observation.busy and observation.length > 3.0
		and not screen.can_confirm_round(), "direct results does not skip the free gameplay observation")
	verify(farm.coins == coins and farm.casino_chips == chips and screen._history.size() == history,
		"free observation never settles or debits")
	screen.action.emit("close",null)
	await step_frames()
	verify(visit._cup.is_empty() and farm.casino_chips == chips and screen._history.size() == history,
		"canceling free observation clears challenge without retriggering any payout")
	return true

func test_rejected_write() -> bool:
	if not await open_table(3): return false
	var original: String = farm.save_dir
	var invalid: String = original.path_join("test_not_a_directory")
	var marker := FileAccess.open(invalid,FileAccess.WRITE)
	if not verify(marker != null, "create disposable blocked directory marker"): return false
	marker.store_line("This deliberately is not a directory.")
	marker.close()
	var balance: int = farm.casino_chips
	var history: int = screen._history.size()
	farm.save_dir = invalid
	cues.clear()
	bet({"wager":60,"choice":"red"})
	farm.save_dir = original
	await step_frames()
	verify(not screen._tableau.busy and screen._record.is_empty() and cues.is_empty()
		and screen._history.size() == history and farm.casino_chips == balance,
		"failed save cannot publish animation, sound cues, receipt or spend")
	return true

func _run() -> void:
	farm = root.get_node("Farm")
	if not evidence_path():
		push_error("An explicitly empty isolated save directory is required.")
		quit(2)
		return
	if DisplayServer.get_name() != "headless":
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1280,800)
		await step_frames()
	var script: Script = load(VISIT)
	if not verify(script != null and script.can_instantiate(), "production Visit script loads"):
		quit(1)
		return
	farm.casino_membership_tier=3
	visit = script.new()
	root.add_child(visit)
	screen = visit.screen
	if not verify(screen.has_signal("table_cue") and screen.has_method("can_confirm_round"),
			"production cue and confirmation contracts available"):
		quit(1)
		return
	screen.table_cue.connect(func(game_kind: String, phase: String):
		cues.append(game_kind+":"+phase)
		print("ATMOSPHERE_CUE ", game_kind, " ", phase)
	)
	screen.action.emit("skip",null)
	visit.set_physics_process(false)
	var ok := true
	for floor_no in range(1,4):
		if not await test_main(floor_no):
			ok = false
			break
	if ok: ok = await close_during_replay()
	if ok: ok = await test_direct()
	if ok: ok = await test_rejected_write()
	if is_instance_valid(visit):
		farm.muted = true
		visit._leave()
		await step_frames()
		var until := Time.get_ticks_msec()+325
		while Time.get_ticks_msec() < until:
			await process_frame
			OS.delay_msec(4)
	print("CASINO_ATMOSPHERE_FLOW_RESULT ",checks-failures,"/",checks)
	quit(0 if ok and failures == 0 else 1)
