extends SceneTree
## Test the world's tea apparatus from an unmodified standing visitor position.
## Fixture uses explicit known challenge data; no player save or wager.
const SIDE := preload("res://scripts/casino_world_side.gd")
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
	require(flower.visible,"Missing teaching reveal")
	world.present(pattern,.8)
	require(not flower.visible,"Leak during swap")
	world.present(pattern,1.)
	station.set_state("left",25,true)
	station.set_phase("ready")
	require(station.find_child("BellLegend",true,false).text=="已观盏","Bell invites duplicate observation")
	require(not flower.visible,"Choice revealed flower early")
	station.press("left")
	require(not flower.visible,"Touching an unpaid cup revealed flower")
	world.present({"ok":true,"values":[0,2]},.67)
	require(not flower.visible,"Receipt revealed before cup lift")
	world.present({"ok":true,"values":[0,2]},1.)
	require(flower.visible and absf(flower.global_position.x-(world.global_position.x+.67))<.001,"Incorrect paid physical reveal")
	world.present({},1.)
	require(not flower.visible,"Prior result leaked on reset")
	world.queue_free()
	await process_frame
	print("CUP_ART_CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
