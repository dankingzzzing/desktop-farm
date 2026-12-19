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
	var legacy_targets:Array[Vector3]=[soil,soil+Vector3(2.4,0,0)]
	worker.show_sow_batch(legacy_targets)
	worker.set_process(false)
	verify(worker._route.size()==1 and worker._target==soil,"Lv1 keeps one confirmed bed even when issued a batch")
	worker._process(5.)
	worker.set_automation_level(2)
	var ld:=worker.get_node("SeedWorkerDock/TwinCradleServiceDock") as Node3D
	var bag:=rig.get_node("CanvasSeedPouch/BraidedTwinSeedSatchel") as Node3D
	var left_slot:=bag.get_node("SeedSlotLeft") as Node3D
	var right_slot:=bag.get_node("SeedSlotRight") as Node3D
	verify(ld.is_visible_in_tree() and ld.has_node("CradleLeft") and ld.has_node("CradleRight"),"Lv2 dock has separate physical cradles, not a recolor")
	verify(not rig.get_node("CanvasSeedPouch/SingleLinenBag").visible and left_slot.position.x<right_slot.position.x and bag.is_visible_in_tree(),"Lv2 satchel replaces the single bag with a pair of fitted seed slots")
	verify(ld.get_node("CradleLeft").has_node("BakedGeometry") and bag.has_node("BakedGeometry"),"static detail batched by material")
	verify(not worker.is_processing() and rig.global_position.is_equal_approx(dock+Vector3.UP*BEE.TWIN_PARK_HEIGHT),"upgraded idle lands above the two cradles, no per-frame work")
	verify(worker.find_children("*","CollisionObject3D",true,false).is_empty(),"upgraded equipment remains a non-blocking prop")
	var second:=soil+Vector3(2.4,0,0)
	var third:=soil+Vector3(-2.4,0,0)
	var dirty:Array[Vector3]=[
		Vector3(INF,0.,0.),dock+Vector3(14.,0.,0.),soil,soil+Vector3(.004,.02,0.),
		soil+Vector3(0.,0.,2.65),second,third,
	]
	worker.show_sow_batch(dirty)
	worker.set_process(false)
	verify(worker._route==[soil,second],"route rejects non-finite, out-of-field, duplicate, cross-row and excess entries")
	var snapshot:=worker.target_points()
	snapshot[0]=Vector3.ZERO
	verify(worker.target_points()==PackedVector3Array([soil,second]),"public replay points are world-space snapshots")
	var fitted: Mesh=bag.get_node("BakedGeometry").mesh
	verify(fitted.get_surface_count()>=3 and fitted.surface_get_material(0)!=null and fitted.get_aabb().size.x>.29,"static braid assembly has authentic material surfaces and distinct width")
	var first_takeoff:=worker._flight_time
	worker._process(first_takeoff+BEE.SWITCH_TIME*.5)
	var h0:=left_slot.get_node("HingedHatch") as Node3D
	var h1:=right_slot.get_node("HingedHatch") as Node3D
	verify(worker._leg==0 and rig.global_position.is_equal_approx(soil+Vector3.UP*BEE.DIP_HEIGHT)
		and not is_zero_approx(h0.rotation.x) and is_zero_approx(h1.rotation.x) and glint.visible,"first bed opens its physical slot and drops one seed glint sequence")
	worker.set_automation_level(2)
	worker.set_standby_blocked(true)
	verify(worker.is_sowing() and not wait_flag.visible,"manual hold does not interrupt either already-paid sow")
	worker._process(BEE.SWITCH_TIME*.5+.001)
	verify(worker._leg==1 and not glint.visible and rig.global_position.distance_to(soil+Vector3.UP*.58)<.05,"transition departs previous target directly, never revisits the dock")
	worker._process(worker._flight_time+BEE.SWITCH_TIME*.5-.001)
	verify(worker._leg==1 and rig.global_position.is_equal_approx(second+Vector3.UP*BEE.DIP_HEIGHT)
		and is_zero_approx(h0.rotation.x) and not is_zero_approx(h1.rotation.x) and glint.visible,"the second actual bed activates its own hatch")
	worker._process(5.)
	verify(not worker.is_sowing() and not glint.visible and worker._route.is_empty() and not worker.is_processing()
		and rig.global_position.is_equal_approx(dock+Vector3.UP*BEE.TWIN_PARK_HEIGHT),"returns once after both jobs and clears all transient state")
	verify(wait_flag.visible and worker.standby_blocked(),"manual-hold flag rises only after both jobs are done")
	worker.set_standby_blocked(false)
	worker.show_sow_batch(legacy_targets)
	worker._process(8.)
	verify(not worker.is_sowing() and not worker.is_processing(),"large frame jump cannot restart either leg")
	worker.show_sow_batch(legacy_targets)
	worker.set_automation_level(1)
	verify(worker.is_sowing() and ld.visible and bag.visible and worker.get_meta("automation_level")==1,"a pending downgrade leaves the accepted route and passes through new equipment level")
	worker._process(5.)
	verify(not worker.is_sowing() and not ld.visible and not bag.visible,"equipment refits after returning from both accepted jobs")
	worker.set_automation_level(2)
	var next_berth:=dock+Vector3(1.,0.,0.)
	worker.show_sow_batch(legacy_targets)
	worker.park(next_berth)
	verify(not worker.is_sowing() and rig.global_position.is_equal_approx(next_berth+Vector3.UP*BEE.TWIN_PARK_HEIGHT),"relocating the field cancels stale replay and parks at the new berth")
	holder.queue_free()
	await process_frame
	print("FARM_AUTOMATION_BEE_RESULT ",checks-failed,"/",checks)
	quit(1 if failed else 0)
