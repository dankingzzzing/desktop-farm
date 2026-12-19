extends SceneTree
## Headless: real rendered peg mesh centers and pocket dividers, all 48
## legal paths, no live Visit, wallet, RNG or wager.
const BOARD_ORIGIN := Vector3(0,0,-.05)
const STEP := .243
const MULTIPLIERS := [3,1,1,0,1,1,3]
const MIN_PIN_CLEARANCE := .074
const SAMPLES_PER_ROW := 100

var _checks := 0
var _failures := 0

func _initialize() -> void:
	print("CASINO_PEG_PATH_PID ",OS.get_process_id())
	create_timer(20.).timeout.connect(func():quit(90))
	call_deferred("_run")

func _expect(value: bool, cue: String) -> void:
	_checks+=1
	if not value:
		_failures+=1
		push_error(cue)

# Godot's headless renderer provides an empty MultiMesh buffer. Capture the
# exact transforms passed to the production draw batches while still using
# the ordinary stage builder; no second copy of the pin layout can drift.
class ObservedArt extends "res://scripts/casino_art.gd":
	var pins: Array[Vector3] = []
	var dividers: Array[Vector3] = []

	func _draw(kind: String, color: String, p: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
		if kind=="oct" and color=="gilt" and size.is_equal_approx(Vector3(.043,.105,.043)):
			pins.append(p)
		if kind=="box" and color=="gold" and size.is_equal_approx(Vector3(.028,.09,.28)):
			dividers.append(p)
		super(kind,color,p,size,basis)

func _render_centers(stage: Node3D, machine: Node3D, positions: Array[Vector3]) -> Array[Vector3]:
	var centers: Array[Vector3] = []
	var upright := Basis(Vector3.RIGHT,.46).inverse()
	for point: Vector3 in positions:
		var local := upright*(machine.to_local(stage.to_global(point))-BOARD_ORIGIN)
		if absf(local.x)<1.1 and absf(local.z)<.86:
			centers.append(local)
	return centers

func _register_only(tabs: Array[Node3D], flat_angle: float, landed: int) -> bool:
	for i in tabs.size():
		var rise := tabs[i].rotation.x-flat_angle
		var correct := rise>=.45 if i==landed else absf(rise)<=.001
		if not correct:return false
	return true

func _run() -> void:
	# The repo's Farm autoload is bypassed with an explicitly isolated slot.
	var isolated:=false
	for arg in OS.get_cmdline_user_args():
		isolated=isolated or (arg.begins_with("--save-dir=") and not arg.trim_prefix("--save-dir=").is_empty())
	if not isolated or not "--test" in OS.get_cmdline_user_args():
		push_error("Use -- --test --save-dir=<empty temporary directory>")
		quit(2)
		return
	var art:=ObservedArt.new()
	root.add_child(art)
	var floor_node:=art.build_floor(1)
	art.add_child(floor_node)
	var machine:=floor_node.get_node("CasinoLiveSecondary") as Node3D
	var ball:=machine.get_node("PegMarble") as MeshInstance3D
	var controls:=machine.get_node("PegControls") as Node3D
	var readout:=controls.find_child("RecordedPocket",true,false) as Label3D
	var witness:=controls.find_child("PocketWitness",true,false) as MeshInstance3D
	var pins:=_render_centers(floor_node,machine,art.pins)
	var dividers:=_render_centers(floor_node,machine,art.dividers)
	dividers.sort_custom(func(a:Vector3,b:Vector3)->bool:return a.x<b.x)
	_expect(pins.size()==18 and dividers.size()==8,"production deck has four pin rows and seven pockets")
	if pins.size()!=18 or dividers.size()!=8:
		art.free()
		quit(1)
		return
	var row_z: Array[float] = []
	for row in range(4):
		var z := -.42+.22*row
		var row_size := 0
		for center:Vector3 in pins:
			if absf(center.z-z)<.0001:row_size+=1
		row_z.append(z)
		_expect(row_size==3+row,"physical pin row %d has %d pins"%[row+1,3+row])
	_expect(machine.find_children("PegMarble","MeshInstance3D",true,false).size()==1 and not ball.visible
		and not witness.visible,"uncommitted machine hides the only marble and the receipt")
	var instant_to_board:=Basis(Vector3.RIGHT,.46).inverse()
	var tabs: Array[Node3D] = []
	var register := controls.get_node("PocketRegister")
	for i in 7:
		var tab := register.get_node("PocketTab%d" % (i+1)) as Node3D
		tabs.append(tab)
		var tab_board := instant_to_board*(machine.to_local(tab.global_position)-BOARD_ORIGIN)
		var lip_x := (dividers[i].x+dividers[i+1].x)*.5
		_expect(absf(tab_board.x-lip_x)<.003 and tab_board.z>dividers[i].z+.14 and tab_board.y<.19
			and (tab.get_node("PocketNumber") as Label3D).text==str(i+1),
			"hinged tag %d is stamped and bolted outside the path at its own actual pocket" % (i+1))
	var flat := tabs[0].rotation.x
	_expect(_register_only(tabs,flat,-1),"no raised tab on unplayed cabinet")
	var minima:Array[float]=[INF,INF,INF,INF]
	for entry in 3:
		for turns in 16:
			var path:Array[int]=[entry]
			for i in 4:
				path.append(path[-1]+int((turns>>i)&1))
			var sample:={"values":path}
			machine.call("present",sample,0.)
			var start:=instant_to_board*(ball.position-BOARD_ORIGIN)
			_expect(ball.visible and start.distance_to(Vector3((entry-1)*STEP,.205,-.58))<.0001,
				"entry %d, pattern %02d: starts at actual port"%[entry+1,turns])
			for j in range(SAMPLES_PER_ROW*4+1):
				var travel:=float(j)/float(SAMPLES_PER_ROW)
				var p:=travel*.33/1.5 # Original four .33s beats inside a 1.50s replay.
				machine.call("present",sample,p)
				var pose:=instant_to_board*(ball.position-BOARD_ORIGIN)
				for pin:Vector3 in pins:
					var row:=clampi(roundi((pin.z-row_z[0])/.22),0,3)
					var gap:=Vector2(pin.x,pin.z).distance_to(Vector2(pose.x,pose.z))
					minima[row]=minf(minima[row],gap)
			machine.call("present",sample,.999)
			_expect(not witness.visible and readout.text=="落点  —" and _register_only(tabs,flat,-1),
				"not-yet-complete replay has no visible receipt or raised tab even after the ball reaches the slot")
			machine.call("present",sample,1.)
			var slot:=path[4]
			var end:=instant_to_board*(ball.position-BOARD_ORIGIN)
			var pocket_center:float=(dividers[slot].x+dividers[slot+1].x)*.5
			var witness_board:=instant_to_board*(machine.to_local(witness.global_position)-BOARD_ORIGIN)
			_expect(ball.visible and absf(end.x-pocket_center)<.003 and absf(end.z-dividers[slot].z)<.003
				and absf(end.y-.205)<.0001 and witness.visible and absf(witness_board.x-end.x)<.0001
				and readout.text=="第 %d 格  ·  ×%d"%[slot+1,MULTIPLIERS[slot]] and _register_only(tabs,flat,slot),
				"entry %d, pattern %02d: visual ball, witness and printed multiplier match real pocket %d"
					%[entry+1,turns,slot+1])
	for i in 4:
		_expect(minima[i]>=MIN_PIN_CLEARANCE,"all ball paths clear actual pin row %d by at least %.3fm"%[i+1,MIN_PIN_CLEARANCE])
	for sample:Dictionary in [{},{"values":[0,1,2,4,4]},{"values":[0,1,2,3,"4"]},{"ok":false,"values":[0,1,2,3,4]}]:
		machine.call("present",sample,1.)
		_expect(not ball.visible and not witness.visible and readout.text=="落点  —" and _register_only(tabs,flat,-1),
			"empty/rejected/invalid path clears receipt, tab and ball")
	controls.call("set_landing",3,3)
	_expect(not witness.visible and readout.text=="落点  —" and _register_only(tabs,flat,-1),
		"an invalid slot/multiplier pairing never raises a tag or prints a receipt")
	art.free()
	print("CASINO_PEG_PATH_GEOMETRY ",_checks-_failures,"/",_checks," actual row minima=",minima)
	quit(1 if _failures else 0)
