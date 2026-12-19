extends SceneTree
## Renders a production worker in an isolated scene; no real fields or saves.
const BEE := preload("res://scripts/farm_automation_bee.gd")
var checks := 0
var failed := 0

func _initialize() -> void:
	print("FARM_AUTOMATION_BEE_PID ",OS.get_process_id())
	call_deferred("_run")

func verify(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(msg)

func _run() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	holder.position = Vector3(-5.,.4,12.)
	holder.rotation.y = .72
	var worker := BEE.new()
	holder.add_child(worker)
	worker.show_sow(Vector3.ZERO)
	verify(not worker.is_sowing() and not worker.visible, "uninitialized worker ignores deployment")
	var dock := Vector3(5.,.32,-3.)
	var soil := Vector3(8.,.26,-5.)
	worker.park(dock)
	var rig := worker.get_node("WorkerFlightRig") as Node3D
	var left := rig.find_child("WingLeft",true,false) as MeshInstance3D
	var right := rig.find_child("WingRight",true,false) as MeshInstance3D
	verify(worker.visible and not worker.is_processing() and rig.global_position.is_equal_approx(dock+Vector3.UP*BEE.PARK_HEIGHT), "park is world-space and rests with zero per-frame work")
	verify(left!=null and right!=null and left.mesh!=null and right.mesh!=null and left.position.x<right.position.x, "two distinct imported CC0 wing meshes and pivots")
	verify(worker.find_children("*","CollisionObject3D",true,false).is_empty(), "worker and its fitted dock never block the field")
	verify(rig.find_child("CanvasSeedPouch",true,false)!=null, "worker wears a modelled seed bag")
	var wait_flag := worker.get_node("SeedWorkerDock/BlockedFlag") as Node3D
	verify(not wait_flag.visible,"a ready parked worker does not show the amber marker")
	worker.set_standby_blocked(true)
	verify(worker.standby_blocked() and wait_flag.visible and not worker.is_processing(),"waiting is a physical dock marker and no animation")
	worker.show_sow(Vector3(INF,0.,0.))
	verify(not worker.is_sowing(), "non-finite visual target cannot start animation")
	worker.show_sow(soil)
	worker.set_process(false)
	verify(not wait_flag.visible and worker.is_sowing(),"waiting flag hides during playback but cannot cancel a durable sow")
	var duration := worker._flight_time
	worker._process(duration*.50)
	verify(worker.is_sowing() and rig.global_position.y>dock.y+BEE.PARK_HEIGHT+.35, "the bee takes a compact arc from the dock")
	if left!=null and right!=null:
		verify(is_equal_approx(left.rotation.z,-right.rotation.z), "wing flicks are independent mirror rotations")
	var in_flight := rig.global_position
	worker.park(dock)
	verify(worker.is_sowing() and rig.global_position.is_equal_approx(in_flight), "identical dock updates do not interrupt a visible flight")
	worker._process(duration*.50+BEE.SWITCH_TIME*.50)
	verify(is_equal_approx(rig.global_position.y,soil.y+BEE.DIP_HEIGHT) and is_equal_approx(rig.global_position.x,soil.x) and is_equal_approx(rig.global_position.z,soil.z), "the hover dips at the actual planted soil target")
	var glint := worker.get_node("VisualSeed0") as MeshInstance3D
	verify(glint.visible and glint.global_position.distance_to(soil)<.55, "a cosmetic grain falls over this target only")
	worker._process(BEE.SWITCH_TIME*.5 + duration + .02)
	verify(not worker.is_sowing() and not worker.is_processing() and not glint.visible and rig.global_position.is_equal_approx(dock+Vector3.UP*BEE.PARK_HEIGHT), "worker returns, hides grain and stops processing")
	verify(wait_flag.visible,"dock restores current waiting state after a completed flight")
	worker.set_standby_blocked(false)
	verify(not wait_flag.visible,"restoring runnable state dismisses standstill marker")
	worker.show_sow(dock)
	worker.set_process(false)
	worker._process(4.)
	verify(not worker.is_sowing() and rig.global_position.is_finite(), "same-point jobs and frame jumps still complete without invalid rotation")
	holder.queue_free()
	await process_frame
	print("FARM_AUTOMATION_BEE_RESULT ",checks-failed,"/",checks)
	quit(1 if failed else 0)
