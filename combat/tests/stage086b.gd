extends SceneTree

const Room = preload("res://combat/prototype_room.tscn")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, description: String) -> void:
	print("CHECK ", description, " ", "PASS" if value else "FAIL")
	if not value:
		failures += 1

func ticks(count: int) -> void:
	for tick in count:
		await physics_frame

func _run() -> void:
	var room := Room.instantiate()
	root.add_child(room)
	var p = room.player
	await ticks(12)
	check(p.request_attack() and p.combo_step == 1, "light stage 1")
	check(p.request_attack() and not p.begin_heavy_input(), "buffer and mutual exclusion")
	await ticks(33)
	check(p.combo_step == 2 and p.request_attack(), "light stage 2")
	await ticks(26)
	check(p.combo_step == 3, "light stage 3")
	await ticks(80)
	check(p.combo_step == 0, "combo expires")
	check(p.begin_heavy_input() and not p.finish_heavy_input(), "uncharged release does not swing")
	check(p.begin_heavy_input(), "heavy can charge")
	await ticks(32)
	check(p.finish_heavy_input() and p._heavy and not p.request_attack(), "release heavy only")
	var recovery: float = p._swing_left
	p.switch_weapon()
	check(p.weapon_slot == 1 and p._swing_weapon == null and p._swing_left == recovery, "weapon switch preserves recovery and attack profile")
	room.reset_room()
	await ticks(12)
	p.begin_shift()
	p.step_shift(p.settings.shift_hold_threshold)
	check(p._sprinting and not p.end_shift(Vector2.LEFT) and p.dodge_charges == 2, "hold at threshold only sprints")
	p.begin_shift()
	p.step_shift(p.settings.shift_hold_threshold - 0.001)
	check(p.end_shift(Vector2.LEFT) and p.dodge_charges == 1 and not p._sprinting, "short press consumes one charge")
	check(not p.take_damage(1), "dodge invulnerability")
	await ticks(19)
	check(p.request_dodge(Vector2.RIGHT) and p.dodge_charges == 0, "second dodge consumes last charge")
	check(not p.request_dodge(Vector2.UP), "no third dodge")
	var input = room.get_children().filter(func(child): return child.has_method("set_paused"))[0]
	input.set_paused(true)
	var frozen: float = p.dodge_recharge_left
	await ticks(10)
	check(p.dodge_recharge_left == frozen, "pause freezes recharge")
	input.set_paused(false)
	p.step_dodge_recharge(frozen + 0.001)
	check(p.dodge_charges == 1, "first charge restores independently")
	p.step_dodge_recharge(p.settings.dodge_recharge)
	check(p.dodge_charges == 2, "second charge restores")
	room.reset_room()
	await ticks(12)
	p.begin_shift()
	input.release_pointer()
	check(not p.end_shift(Vector2.LEFT), "focus cancels pending shift")
	print("STAGE086B errors ", failures)
	quit(failures)
