extends SceneTree
## Test the world's tea apparatus from an unmodified standing visitor position.
## Fixture uses explicit known challenge data; no player save or wager.
const SIDE := preload("res://scripts/casino_world_side.gd")
const SIDE_RULES := preload("res://scripts/casino_side.gd")
const GUIDE := preload("res://scripts/casino_hint_cup.gd")
const LANES := ["left","middle","right"]
const TAG := &"casino_cup_action"
var failures := 0
var checks := 0
var world: Node3D

func _initialize() -> void:
	print("CUP_ART_PID ",OS.get_process_id())
	call_deferred("_run")

func require(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func target_from(eye: Vector3, at: Vector3) -> String:
	var ray := PhysicsRayQueryParameters3D.create(eye,at+(at-eye).normalized()*.09,1|1<<6)
	var h := world.get_world_3d().direct_space_state.intersect_ray(ray)
	return str(h.collider.get_meta(TAG,"")) if h.has("collider") else ""

func verifies_seats(station: Node3D, selected: int, found: int) -> bool:
	for i in LANES.size():
		var tile := station.get_node("CupReceipt_"+LANES[i]) as Node3D
		var pick := tile.get_node("ChosenToken") as Node3D
		var flower := tile.get_node("FoundBlossom") as Node3D
		if pick.visible!=(i==selected) or flower.visible!=(i==found):return false
		if pick.position.x>=0. or flower.position.x<=0. or absf(tile.position.x-float(i-1)*.67)>.0001:return false
	return true

func verify_onboarding(station: Node3D, eye: Vector3) -> void:
	var state := {"choice":"","stake":25,"qualified":true,"enough":true,"can_commit":false,"phase":"idle"}
	var bell := station.find_child("BellLegend",true,false) as Label3D
	var guide := station.find_child("SelectCupLegend",true,false) as Label3D
	var spoon := station.find_child("SpoonLegend",true,false) as Label3D
	require(bell.text.begins_with("1 ") and bell.text.contains("免费") and GUIDE.next(state).contains("左侧观盏铃"),
		"left bell directly teaches the free first step")
	require(guide.text=="2 选一盏" and spoon.text=="3 揭盏" and target_from(eye,guide.global_position)=="",
		"choice plaque and separate spoon are numbered; plaque is not another control")
	var neutral := guide.modulate
	station.set_phase("ready")
	state.phase = "ready"
	require(guide.modulate!=neutral and GUIDE.next(state).contains("杯盖或碟沿") and GUIDE.next(state).contains("不扣筹码"),
		"step two offers both real pick surfaces and no paid action")
	for i in 3:
		state.choice = LANES[i]
		state.can_commit = true
		var copy := GUIDE.next(state)
		require(copy.contains(["左盏","中盏","右盏"][i]) and copy.contains("揭盏匙") and copy.contains("25 筹码"),
			"step three names the current selection, distinct physical reveal, and exact stake")
	state.can_commit = false
	require(GUIDE.next(state).contains("可用筹码档位"),"an unaffordable draft cannot be advertised as a valid confirm")
	state.enough = false
	require(GUIDE.next(state).contains("前台兑换"),"low chips directs the player to the cashier")
	state.qualified = false
	require(GUIDE.next(state).contains("资格"),"invalid floor eligibility does not invite a commitment")
	state.phase = "settled"
	require(GUIDE.next(state).contains("免费") and not GUIDE.next(state).contains("确认"),"only the free action is suggested after settlement")
	state.phase = "observing"
	require(GUIDE.next(state).contains("正在免费观察") and not GUIDE.next(state).contains("确认"),"busy observing cannot suggest a paid action")
	state.phase = "revealing"
	require(GUIDE.next(state).contains("正在揭盏") and not GUIDE.next(state).contains("确认"),"busy reveal cannot suggest a second paid action")
	station.set_phase("idle")

func _run() -> void:
	world = SIDE.build("cup")
	root.add_child(world)
	world.position = Vector3(6.5,1.24,-3.)
	await physics_frame
	await physics_frame
	var station: Node3D = world.get_node("CupControls")
	var eye := Vector3(6.459,1.651,-1.198)
	for a: String in ["left","middle","right","observe","stake","reveal"]:
		require(target_from(eye,station.control_target(a))==a,"Blocked physical control " + a)
	verify_onboarding(station,eye)
	# Read the built station, not an isolated mesh. Parent transforms are
	# tilted with the front shelf, so compare in the local mechanism frame.
	var button := station.find_child("SpringButton",true,false) as Node3D
	var dome := station.find_child("BrassBellDome",true,false) as MeshInstance3D
	var hammer := station.find_child("RimHammer",true,false) as Node3D
	var spoon := station.find_child("ServingRocker",true,false) as Node3D
	var spoon_bowl := station.find_child("DessertSpoon",true,false) as MeshInstance3D
	var anchor := station.find_child("ServingFulcrum",true,false) as Node3D
	var depot := station.control_target("observe") as Vector3
	var rest := button.position.y
	var dome_pose := dome.global_transform
	var base_pose := anchor.global_transform
	var top := button.get_node("PorcelainBellStud") as MeshInstance3D
	require(top.position.y+rest > dome.position.y+dome.get_aabb().end.y, "bell button stands proud of the dome")
	station.press("observe")
	require(button.position.y<rest-.012 and hammer.rotation.x<-.3, "free bell plunger travels into stationary housing and swings the hammer")
	require(dome.global_transform.is_equal_approx(dome_pose) and station.control_target("observe").is_equal_approx(depot), "bell housing and pick never travel")
	require(spoon.rotation.is_zero_approx(), "free bell does not move paid reveal spoon")
	await create_timer(.42).timeout
	require(is_equal_approx(button.position.y,rest) and hammer.rotation.is_zero_approx(), "bell rebounds to rest")
	var bowl_height := spoon_bowl.global_position.y
	station.press("reveal")
	require(spoon.rotation.z<-.15 and spoon_bowl.global_position.y>bowl_height+.008, "reveal lever raises physical spoon bowl")
	require(anchor.global_transform.is_equal_approx(base_pose) and is_equal_approx(button.position.y,rest), "spoon keeps a stationary pivot and cannot ring the free bell")
	await create_timer(.36).timeout
	require(spoon.rotation.is_zero_approx(), "reveal lever returns to rest")
	var pattern := {"start":0,"swaps":[[0,1],[1,2],[0,1]]}
	var flower: Node3D = world.get_node("ObservationFlower")
	for i in 3:
		var cup: MeshInstance3D = world.get_node("CeramicCup%d"%i)
		var a: String = ["left","middle","right"][i]
		require(target_from(eye,cup.global_position+Vector3.UP*.14)==a,"Blocked cup body " + a)
		require(target_from(eye,cup.global_position+Vector3(0,.333,.013))==a,"Lid knob unpickable " + a)
		require(target_from(eye,cup.global_position+Vector3(.185,.040,.110))==a,"Flared ceramic foot unpickable " + a)
		require(cup.mesh==world.get_node("CeramicCup0").mesh,"Cup not identical")
	world.present(pattern,.01)
	require(flower.visible and verifies_seats(station,-1,-1),"Teaching flower appears without receipt reliefs")
	world.present(pattern,.8)
	require(not flower.visible and verifies_seats(station,-1,-1),"No flower or receipt leak during swap")
	world.present(pattern,1.)
	station.set_state("left",25,true)
	station.set_phase("ready")
	require(station.find_child("BellLegend",true,false).text=="已观盏","Bell invites duplicate observation")
	require(not flower.visible,"Choice revealed flower early")
	station.press("left")
	require(not flower.visible,"Touching an unpaid cup revealed flower")
	var local_rng := RandomNumberGenerator.new()
	local_rng.seed = 92149
	var wrong := SIDE_RULES.settle(2,10500,200,25,"left",local_rng,pattern)
	require(wrong.ok and wrong.values==[0,2] and wrong.selected==0 and wrong.choice=="left","Actual cup rules provide a paid mismatch sample")
	world.present(wrong,.15)
	require(not flower.visible and verifies_seats(station,-1,-1),"No flower or receipt before a paid lift begins")
	world.present(wrong,.16)
	require(flower.visible and verifies_seats(station,-1,-1),"The moving rim, not a timer, occludes a committed flower")
	world.present(wrong,.72)
	require(flower.visible and verifies_seats(station,-1,-1),"The real flower emerges first; reliefs still blank")
	world.present(wrong,1.)
	require(flower.visible and absf(flower.global_position.x-(world.global_position.x+.67))<.001,"Incorrect paid physical reveal")
	require(verifies_seats(station,0,2),"Different seats show only the right blossoming seal and the left chosen token")
	world.present(pattern,.01)
	require(flower.visible and verifies_seats(station,-1,-1),"New free observation clears both markers immediately")
	for selected in 3:
		# Swap seats 0 and 1 once net; start 2 stays in place. This matrix
		# covers every recorded actual/selected pair through the real rules.
		for start in 3:
			var sequence := {"start":start,"swaps":[[0,1],[0,1],[0,1]]}
			var receipt := SIDE_RULES.settle(2,10500,200,25,LANES[selected],local_rng,sequence)
			var outcome := SIDE_RULES.cup_end(sequence)
			world.present(receipt,1.)
			require(receipt.ok and verifies_seats(station,selected,outcome),
				"Physical match row %d / %d; both distinct symbols remain visible if both seats coincide"%[selected,outcome])
	world.present({"ok":true,"values":[0,2]},1.)
	require(flower.visible and verifies_seats(station,-1,-1),"Minimal replay still lifts a cup without making a paid receipt")
	# Invalid/failure inputs are not an authoritative reveal.
	for rejected: Dictionary in [
		{}, {"ok":false,"id":"cup","selected":0,"choice":"left","values":[0,2]},
		{"ok":true,"id":"race","selected":0,"choice":"left","values":[0,2]},
		{"ok":true,"id":"cup","selected":0,"choice":"right","values":[0,2]},
		{"ok":true,"id":"cup","selected":0,"choice":"left","values":[0,3]},
		{"ok":true,"id":"cup","selected":0,"choice":"left","values":[2.0,2]},
		{"ok":true,"id":"cup","selected":0,"choice":"left","values":[0,2],"start":0,"swaps":"bad"},
	]:
		world.present(wrong,1.)
		world.present(rejected,1.)
		require(not flower.visible and verifies_seats(station,-1,-1),"Rejected or reset frame clears flower and prior markers: "+str(rejected))
	world.queue_free()
	await process_frame
	print("CUP_ART_CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
