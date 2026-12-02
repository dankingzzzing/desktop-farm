extends SceneTree

var failed := false

const Room = preload("res://combat/prototype_room.tscn")

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, label: String) -> void:
	if not value:
		push_error(label)
		failed = true

func _run() -> void:
	var room := Room.instantiate()
	root.add_child(room)
	var p = room.player
	check(p.take_damage(1) and p.take_damage(1) and p.health == p.settings.player_health - 2, "same tick damage")
	check(p.begin_heavy_input() and not p.request_attack(), "heavy blocks light")
	p.release_controls(false)
	check(not p.finish_heavy_input(), "focus cancellation clears pending release")
	check(p.request_attack() and p._swing_left > 0.0, "immediate light")
	p.release_controls(false)
	check(p._swing_left > 0.0, "focus cannot skip an active swing")
	room.reset_room()
	check(p._swing_left == 0.0 and p.health == p.settings.player_health, "reset removes actions")
	print("STAGE086A checks complete")
	quit(1 if failed else 0)
