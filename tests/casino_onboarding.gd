extends SceneTree
## Exercises the shipping hint adapter, including gates, against a synthetic
## wallet. It never launches a window, places a stake or uses a player save.
const MAIN := preload("res://scripts/casino_economy.gd")
const SIDE := preload("res://scripts/casino_side.gd")
const CASES := [
	[1, "table", "low", "roll"], [1, "secondary", "left", "launch"],
	[2, "table", "high", "deal"], [2, "secondary", "left", "reveal"],
	[3, "table", "number:18", "spin"], [3, "secondary", "jade", "start"],
]
var _passed := 0
var _checks := 0

func _initialize() -> void:
	print("CASINO_ONBOARDING_PID ", OS.get_process_id())
	create_timer(20.).timeout.connect(func():quit(90))
	call_deferred("_run")

func expect(ok: bool, name: String) -> void:
	_checks += 1
	if ok: _passed += 1
	else: push_error(name)

func _run() -> void:
	var farm := root.get_node("Farm")
	if not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
		quit(2)
		return
	farm.casino_membership_tier=3
	expect(farm.set_casino_wallet(120000,400),"isolated initial wallet")
	var slot: String = farm.save_dir.path_join("farm.json")
	var before := FileAccess.get_file_as_string(slot)
	var room = load("res://scripts/casino_visit.gd")
	if room==null or not room.can_instantiate():
		quit(3)
		return
	var visit = room.new()
	var rng_before: int = visit._rng.state
	expect(room.ONBOARDING_HINTS.size()==CASES.size(),"all six desks registered")
	for row: Array in CASES:
		visit.floor_index=row[0]
		visit._table_target=row[1]
		visit._spatial_choice=""
		visit._spatial_rules=MAIN.floor_rules(row[0]) if row[1]=="table" else SIDE.rules(row[0])
		visit._spatial_stake=int(visit._spatial_rules.min_bet)
		var meta: Dictionary=visit._station_config(row[1])
		var phase: String="ready" if row[3]=="reveal" else ""
		var initial: String=visit._spatial_next_step(meta,phase,true,true,true)
		expect(meta.commit==row[3] and not initial.is_empty(), "%s first neutral step: %s" % [row[3], initial])
		visit._spatial_choice=row[2]
		var armed:String=visit._spatial_next_step(meta,phase,true,true,true)
		expect(not armed.is_empty() and armed!=initial, "%s changes from selection to independent action: %s" % [row[3],armed])
		expect(visit._spatial_next_step(meta,phase,false,true,true).is_empty(), "%s not during replay" % row[3])
		expect(visit._spatial_next_step(meta,phase,true,false,true).is_empty(), "%s cannot override chips warning" % row[3])
		expect(visit._spatial_next_step(meta,phase,true,true,false).is_empty(), "%s cannot override membership" % row[3])
		if row[3]=="reveal":
			visit._spatial_choice=""
			var free:String=visit._spatial_next_step(meta,"idle",false,false,false)
			expect(not free.is_empty() and ("免费" in free or "不扣" in free),"tea free bell remains useful without chips")
			expect(visit._spatial_next_step(meta,"observing",false,true,true).is_empty(),"no fresh tip during observation")
	expect(visit._rng.state==rng_before and farm.coins==120000 and farm.casino_chips==400 and FileAccess.get_file_as_string(slot)==before,"hints never spend, reroll or write")
	visit.free()
	print("CASINO_ONBOARDING_RESULT %d/%d" % [_passed,_checks])
	quit(0 if _passed==_checks else 1)
