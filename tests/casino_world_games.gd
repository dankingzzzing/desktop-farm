extends "res://tests/casino_fitout_walk.gd"
## End-to-end native first-person table tests. Only synthetic offline chips in an empty fixture.
const ECONOMY := preload("res://scripts/casino_economy.gd")
const SIDE := preload("res://scripts/casino_side.gd")
const MAIN_GAMES := ["dice", "cards", "wheel"]
const SIDE_GAMES := ["peg", "cup", "race"]

var cues: Array[String] = []
var evidence_count := 0

func _initialize() -> void:
	print("CASINO_WORLD_GAMES_PID ", OS.get_process_id())
	create_timer(155.).timeout.connect(func(): quit(90))
	call_deferred("_run")

func frames(count := 3) -> void:
	for i in count:
		await process_frame

func issue(kind: String, payload: Variant = null) -> void:
	visit.screen.action.emit(kind,payload)

func press_e() -> void:
	if DisplayServer.get_name() == "headless":
		visit._interact(visit._target())
		return
	visit._capture(true)
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = KEY_E
	visit.handle_input(event)

func actor(side: bool) -> Node3D:
	return visit.set_piece.get_node_or_null("CasinoLiveSecondary" if side else "CasinoLiveTable") as Node3D

func mesh_poses(world_actor: Node3D, include_hidden := false) -> Dictionary:
	var found := {}
	for mesh: MeshInstance3D in world_actor.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh != null and mesh.mesh.get_surface_count() > 0 and (include_hidden or mesh.is_visible_in_tree()):
			found[mesh.get_instance_id()] = mesh.global_transform
	return found

func some_mesh_changed(first: Dictionary, future: Dictionary) -> bool:
	for key in first:
		if future.has(key):
			var before: Transform3D = first[key]
			var after: Transform3D = future[key]
			if not before.is_equal_approx(after):
				return true
	if first.size() != future.size():
		return true
	for key in future:
		if not first.has(key):
			return true
	return false

func projected_meshes(world_actor: Node3D, dock: Control, include_hidden := false) -> int:
	var count := 0
	var view: Camera3D = visit.view
	var room_size := Vector2(visit.room.size)
	var logical := root.get_visible_rect().size
	if room_size.x <= 0.0 or room_size.y <= 0.0:
		return 0
	# The subviewport stretches to the root logical size. Convert both projections
	# to root coordinates rather than comparing physical pixels with CanvasLayer units.
	var dock_xform := dock.get_global_transform_with_canvas()
	var dock_rect := dock_xform * Rect2(Vector2.ZERO, dock.size)
	for mesh: MeshInstance3D in world_actor.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh == null or (not include_hidden and not mesh.is_visible_in_tree()):
			continue
		var position := mesh.to_global(mesh.get_aabb().get_center())
		if view.is_position_behind(position):
			continue
		var screen_pos := view.unproject_position(position)*logical/room_size
		if Rect2(Vector2.ZERO, logical).grow(-10.0).has_point(screen_pos) and not dock_rect.has_point(screen_pos):
			count += 1
	return count

func proof_frame(id: String) -> void:
	if DisplayServer.get_name() == "headless" or not "--shots" in OS.get_cmdline_user_args():
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if verify(img != null and not img.is_empty() and img.get_width() >= 900
			and img.save_png(farm.save_dir.path_join(id+".png")) == OK, "native first-person proof "+id):
		evidence_count += 1

func wait_idle(max_seconds := 9.0) -> bool:
	var clock := create_timer(max_seconds)
	while clock.time_left > 0.0 and is_instance_valid(visit.screen._tableau) and visit.screen._tableau.busy:
		await process_frame
	return is_instance_valid(visit.screen._tableau) and not visit.screen._tableau.busy

func overlay_is_compact(world_actor: Node3D, kind: String) -> bool:
	var panel: Control = visit.screen._card
	var board: Control = visit.screen._tableau
	var local := panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,panel.size)
	var screen_rect := root.get_visible_rect()
	var actual_ratio := local.get_area()/maxf(1.,screen_rect.get_area())
	print("CASINO_WORLD_DOCK ",kind," area=",snappedf(actual_ratio,.001),
		" projected_meshes=",projected_meshes(world_actor,panel))
	return verify(visit.screen._world_table_active and not board.is_visible_in_tree()
		and visit.screen._veil.color.a <= 0.01 and local.has_area()
		and (DisplayServer.get_name()=="headless" or actual_ratio <= .32),
		kind+" compact controls, transparent backdrop, no 2D lookalike") 		and verify(DisplayServer.get_name()=="headless" or projected_meshes(world_actor,panel,kind=="wheel") > 0,
			kind+" native physical table projection clears the overlay")

func observation(world_actor: Node3D, seed_rng: RandomNumberGenerator) -> Dictionary:
	var opening_chips: int = farm.casino_chips
	var opening_coins: int = farm.coins
	var opening_history: int = visit.screen._history.size()
	var expected: Dictionary = SIDE.cup_challenge(seed_rng)
	var original_motions := mesh_poses(world_actor)
	issue("observe")
	await frames()
	if not verify(visit.screen._tableau.busy and visit._cup==expected
			and visit._rng.state == seed_rng.state, "free observation starts real deterministic world sequence"):
		return {}
	var rng_state: int = visit._rng.state
	issue("observe")
	issue("bet",{"wager":25,"choice":"left"})
	verify(not visit.screen.can_confirm_round() and visit._rng.state == rng_state
		and farm.casino_chips == opening_chips and farm.coins == opening_coins
		and visit.screen._history.size() == opening_history, "mid-observation requests neither reroll nor charge")
	var moved := false
	var clock := create_timer(5.0)
	while clock.time_left > 0.0 and visit.screen._tableau.busy:
		await process_frame
		if some_mesh_changed(original_motions,mesh_poses(world_actor)):
			moved = true
			break
	verify(moved, "flower/cup mesh moves during observation in the world")
	await proof_frame("observe")
	verify(await wait_idle() and visit.screen.can_confirm_round() and visit._cup==expected
		and farm.casino_chips == opening_chips and visit.screen._history.size() == opening_history,
		"real observation completes at zero cost before a single confirmation")
	return expected

func exercise_view_controls(world_actor: Node3D) -> bool:
	var panel: Control = visit.screen._card
	var dock_toggle: Button = visit.screen.find_child("CasinoWorldDockToggle",true,false) as Button
	if not verify(dock_toggle != null and dock_toggle.is_visible_in_tree(),"right-side controls can be hidden and reopened"):
		return false
	var before: Transform3D = visit.view.transform
	var xform := panel.get_global_transform_with_canvas()
	var inside := xform * (panel.size*.5)
	var outside := root.get_visible_rect().size*Vector2(.22,.42)
	verify(not visit.screen.world_pointer_available(inside) and visit.screen.world_pointer_available(outside),
		"dock excludes its controls from first-person pointer control")
	dock_toggle.pressed.emit()
	await frames()
	verify(not panel.is_visible_in_tree() and visit.screen.world_pointer_available(inside)
		and visit.view.transform.is_equal_approx(before) and actor(false)==world_actor,
		"hiding dock changes only controls, not camera/actor or table stage")
	var reopen := InputEventKey.new()
	reopen.pressed = true
	reopen.physical_keycode = KEY_TAB
	verify(visit.handle_input(reopen),"Tab explicitly reopens the keyboard fallback")
	await frames()
	verify(panel.is_visible_in_tree() and not visit.screen.world_pointer_available(inside)
		and visit.view.transform.is_equal_approx(before),"reopening side controls preserves standing view")
	if DisplayServer.get_name()=="headless":
		return true
	var push := InputEventMouseButton.new()
	push.button_index = MOUSE_BUTTON_RIGHT
	push.pressed = true
	push.position = outside
	push.global_position = outside
	Input.parse_input_event(push)
	Input.flush_buffered_events()
	var move := InputEventMouseMotion.new()
	move.position = inside
	move.global_position = inside
	move.screen_relative = Vector2(25.,-12.)
	var person: Transform3D = visit.body.transform
	verify(not visit.handle_input(move) and visit.view.transform.is_equal_approx(before),
		"right drag over control strip never rotates the 3D view")
	move.position = outside
	move.global_position = outside
	verify(visit.handle_input(move) and not visit.view.transform.is_equal_approx(before)
		and visit.body.transform.is_equal_approx(person),"right drag in world adjusts only the existing camera")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_RIGHT
	release.pressed = false
	release.position = outside
	release.global_position = outside
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	# Restore the naturally composed frame before evidence capture.
	visit.view.transform = before
	return true

func try_game(floor_no: int, side: bool) -> bool:
	var station := "secondary" if side else "table"
	var kind: String = SIDE_GAMES[floor_no-1] if side else MAIN_GAMES[floor_no-1]
	var world_actor := actor(side)
	var other_actor := actor(not side)
	if not verify(world_actor != null and other_actor != null and world_actor != other_actor
			and world_actor.get_meta("game_kind", "")==kind
			and visit.set_piece.get_node_or_null(NodePath(str(world_actor.name)))==world_actor,
			kind+" owned by distinct physical table on F%d" % floor_no):
		return false
	var world_meshes := mesh_poses(world_actor,true)
	if not verify(not world_meshes.is_empty() and world_actor.get_world_3d() == visit.view.get_world_3d()
			and world_actor.get_world_3d() != root.world_3d,
			kind+" owns actual mesh surfaces in the active first-person world"):
		return false
	var spot: Vector3 = visit.SECONDARY if side else Vector3.ZERO
	var at := Vector2(spot.x,spot.z)
	var close_mesh := false
	for transform: Transform3D in world_meshes.values():
		if Vector2(transform.origin.x,transform.origin.z).distance_to(at) < 3.2:
			close_mesh = true
	verify(close_mesh, kind+" physical 3D model belongs beside the interaction point")
	if not verify(visit._target()==station, kind+" approached with the capsule"):
		return false
	# Test restoration by starting from a different natural look direction.
	visit.view.look_at(Vector3(spot.x-.48,1.46,spot.z-.20),Vector3.UP)
	var view_start: Transform3D = visit.view.transform
	var camera_ref: Camera3D = visit.view
	var body_start: Vector3 = visit.body.position
	var other_pose := mesh_poses(other_actor)
	press_e()
	await frames()
	if not verify(visit.screen.is_open() and visit._table_target==station and visit.view.current
			and visit.view == camera_ref and visit.body.position.distance_to(body_start) < .04,
			kind+" E opens at the real desk without relocating the player"):
		return false
	if kind in ["dice","peg"]:
		verify(not visit.screen._card.is_visible_in_tree(),kind+" starts with physical controls, not the side dock")
		var fallback := InputEventKey.new()
		fallback.pressed = true
		fallback.physical_keycode = KEY_TAB
		verify(visit.handle_input(fallback),kind+" exposes the explicit keyboard fallback")
		await frames()
	if not overlay_is_compact(world_actor,kind):
		return false
	if kind=="dice" and not await exercise_view_controls(world_actor):
		return false
	var seed_rng := RandomNumberGenerator.new()
	seed_rng.seed = 50189+floor_no*100+(1 if side else 0)
	visit._rng.seed = seed_rng.seed
	var challenge: Dictionary = {}
	if kind=="cup":
		challenge=await observation(world_actor,seed_rng)
		if challenge.is_empty():
			return false
	var rules: Dictionary = SIDE.rules(floor_no) if side else ECONOMY.floor_rules(floor_no)
	var choice: String = rules.choices[SIDE.cup_end(challenge)] if kind=="cup" else rules.choices[0]
	var wager := int(rules.min_bet)
	var opening_chips: int = farm.casino_chips
	var opening_coins: int = farm.coins
	var before: int = visit.screen._history.size()
	var packet := {"wager":wager,"choice":choice}
	var expected: Dictionary = SIDE.settle(floor_no,opening_coins,opening_chips,wager,choice,seed_rng,challenge) 		if side else ECONOMY.settle(floor_no,opening_coins,opening_chips,wager,choice,seed_rng)
	var posed := mesh_poses(world_actor)
	cues.clear()
	issue("bet",packet)
	if not verify(visit.screen._record.get("values",[])==expected.values
			and visit.screen._history.size()==before+1 and farm.casino_chips==int(expected.chips)
			and visit._rng.state==seed_rng.state, kind+" saved wallet and recorded result exactly once"):
		return false
	var rng_state:int=visit._rng.state
	issue("bet",packet)
	verify(visit.screen._history.size()==before+1 and farm.casino_chips==int(expected.chips)
		and visit._rng.state==rng_state, kind+" duplicate input cannot start a second settlement")
	var last_progress := -1.0
	var clock := create_timer(4.5)
	var moving := false
	var matched := false
	var visible_during := false
	var stable_inactive := true
	var shot_done := false
	while clock.time_left > 0.0 and is_instance_valid(visit.screen._tableau) and visit.screen._tableau.busy:
		await process_frame
		var progress := float(world_actor.get_meta("replay_progress",0.0))
		matched = matched or (bool(world_actor.get_meta("recorded_play",false)) and progress > .08)
		moving = moving or some_mesh_changed(posed,mesh_poses(world_actor))
		visible_during = visible_during or projected_meshes(world_actor,visit.screen._card) > 0
		stable_inactive = stable_inactive and not some_mesh_changed(other_pose,mesh_poses(other_actor))
		if progress < last_progress-.001:
			return verify(false, kind+" world replay never runs backwards")
		last_progress=progress
		if moving and not shot_done and progress > (.16 if kind=="dice" else .30) and progress < .92:
			await proof_frame(kind+"_active")
			shot_done = true
	verify(moving and matched and stable_inactive and (DisplayServer.get_name()=="headless" or visible_during), kind+" recorded playback moves only the selected desk meshes in view")
	var ended := await wait_idle()
	verify(ended and visit.screen._table_result.text.contains(str(expected.outcome)) and cues.count(kind+":reveal") == 1
		and farm.casino_chips == int(expected.chips), kind+" lobby-facing receipt and one cue agree with the real payout")
	if not shot_done:
		await proof_frame(kind+"_active")
	var pinned := visit.screen.find_child("CasinoWorldReceipt",true,false) as Control
	var receipt: Label = visit.screen._table_result
	var confirm: Button = visit.screen._table_button
	verify(pinned != null and pinned.is_visible_in_tree() and pinned.is_ancestor_of(receipt)
		and pinned.is_ancestor_of(confirm) and visit.screen._card.get_global_rect().encloses(receipt.get_global_rect())
		and visit.screen._card.get_global_rect().encloses(confirm.get_global_rect()),
		kind+" receipt and confirmation remain visible inside the side dock without scrolling")
	await proof_frame(kind+"_final")
	verify(actor(side) == world_actor and actor(not side) == other_actor, kind+" changes instances in place, not duplicated boards")
	issue("close")
	await frames()
	verify(not visit.screen.is_open() and visit.view == camera_ref and visit.body.position.distance_to(body_start) < .04
		and visit.view.transform.is_equal_approx(view_start) and farm.casino_chips==int(expected.chips),
		kind+" close restores standing view with no second settlement")
	return true

func tour() -> bool:
	farm.casino_membership_tier=3
	if not verify(farm.set_casino_wallet(100_500,400), "isolated above-gate wallet for all floors"):
		return false
	var script: Script = load(VISIT_RESOURCE)
	if not verify(script != null and script.can_instantiate(),"production Visit loads"):
		return false
	visit=script.new()
	root.add_child(visit)
	visit.screen.table_cue.connect(func(kind: String, phase: String): cues.append(kind+":"+phase))
	issue("skip")
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0.,7.60)) and visit._target()=="entrance","real capsule reaches entrance"):
		return false
	press_e()
	for n in [1,2,3]:
		await physics_frame
		if not verify(visit.floor_index==n,"entered physical floor %d"%n):
			return false
		if n > 1 and not await from_lift_through_foyer():
			return false
		if not await leg(Vector2(0.,6.9)) or not await leg(Vector2(0.,2.50)) or not await try_game(n,false):
			return false
		if not await leg(Vector2(0.,5.50)) or not await leg(Vector2(6.5,-1.25)) or not await try_game(n,true):
			return false
		if n < 3:
			if not await leg(Vector2(0.,5.50)) or not await leg(Vector2(0.,12.0)) or not await leg(Vector2(8.0,9.45)):
				return false
			if not verify(visit._target()=="lift","physical lift remains reachable F%d"%n):
				return false
			visit._interact(visit._target())
			issue("floor", n+1)
			if not verify(await await_floor(n+1),"approved bow transitions before entering next table room"):return false
	return verify(walked>80. and visit.screen._history.size()==6, "one ledger record per physically visited game")

func _run() -> void:
	farm=root.get_node("Farm")
	if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) 		or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty() 		or not DirAccess.get_directories_at(farm.save_dir).is_empty():
		push_error("Use an explicitly empty --test --save-dir fixture.")
		quit(2)
		return
	if DisplayServer.get_name() != "headless":
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1280,800)
		await frames()
	var ok := await tour()
	if is_instance_valid(visit):
		farm.muted=true
		if visit.screen.is_open(): issue("close")
		visit._leave()
		visit=null
		var until:=Time.get_ticks_msec()+300
		while Time.get_ticks_msec()<until:
			await process_frame
			OS.delay_msec(4)
	print("CASINO_WORLD_GAMES_RESULT ",checks-failures,"/",checks,
		" walked_metres=",snappedf(walked,.1)," evidence=",evidence_count)
	quit(0 if ok and failures==0 else 1)
