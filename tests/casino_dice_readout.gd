extends "res://tests/casino_fitout_walk.gd"
## Drive shipping presentation and all 36 d6 pairs without touching a wallet.
const WorldDice := preload("res://scripts/casino_world_main.gd")

func _initialize() -> void:
	print("CASINO_DICE_READOUT_PID ",OS.get_process_id())
	call_deferred("_run")

func _run() -> void:
	if not "--test" in OS.get_cmdline_user_args() or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=") and a.length()>11):
		quit(2)
		return
	var world := WorldDice.build("dice")
	root.add_child(world)
	var board: Node3D = world.get_node("RecordedValueTag")
	var panel: Node3D = board.get_node("InstrumentFace")
	var total: Label3D = panel.get_node("ActualValue")
	var cases := ["LowNotch", "PushNotch", "HighNotch"]
	var pip_count := func(i: int) -> int:
		var n := 0
		for dot in panel.get_node("PipWindow%d"%i).get_children():
			if dot.name.begins_with("InsetPip") and dot.visible: n+=1
		return n
	var notches := func(expected: int) -> bool:
		for i in cases.size():
			if panel.get_node(cases[i]).visible!=(i==expected):return false
		return true
	verify(board.visible and total.text=="—" and notches.call(-1), "fixed instrument is blank before the first throw")
	verify(total.billboard==BaseMaterial3D.BILLBOARD_DISABLED and not total.no_depth_test and panel.rotation.x<-.3, "reading is mounted and occluded like actual scenery")
	for a in range(1,7):
		for b in range(1,7):
			var sum_ := a+b
			var band := 0 if sum_<7 else (1 if sum_==7 else 2)
			world.present({"ok":true,"values":[a,b]},.249)
			verify(total.text=="—" and pip_count.call(1)==0 and pip_count.call(2)==0 and notches.call(-1), "hidden before reveal for %d + %d"%[a,b])
			world.present({"ok":true,"values":[a,b]},.25)
			verify(total.text==str(sum_) and pip_count.call(1)==a and pip_count.call(2)==b and notches.call(band), "paired pips, total and rule agree at reveal for %d + %d"%[a,b])
			world.present({"ok":true,"values":[a,b]},1.0)
			verify(total.text==str(sum_) and pip_count.call(1)==a and pip_count.call(2)==b and notches.call(band), "tally stays held on the exact same pair %d + %d"%[a,b])
	for invalid in [{},{"ok":false,"values":[2,4]},{"ok":true,"values":[5,"6"]},{"ok":true,"values":[1,7]}]:
		world.present({"ok":true,"values":[1,6]},1.)
		world.present(invalid,1.)
		verify(total.text=="—" and pip_count.call(1)==0 and pip_count.call(2)==0 and notches.call(-1), "absent/rejected/malformed result erases stale pips and total")
	print("CASINO_DICE_READOUT_RESULT ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)
