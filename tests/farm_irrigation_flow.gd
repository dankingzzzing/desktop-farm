extends SceneTree
## Exact-point regression for a real-time irrigation replay. No crops, save,
## money or rendering window needed to inspect the playback phases.
const Flow := preload("res://scripts/farm_irrigation_flow.gd")
var checks := 0
var fails := 0
var signals: Array[bool] = []

func _initialize() -> void:
	print("FARM_IRRIGATION_FLOW_PID ",OS.get_process_id())
	call_deferred("_run")

func verify(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		push_error(description)

func _run() -> void:
	var parent := Node3D.new()
	root.add_child(parent)
	parent.position = Vector3(10.,.35,-6.)
	parent.rotation.y = .61
	var fx := Flow.new()
	parent.add_child(fx)
	fx.active_changed.connect(func(active: bool):signals.append(active))
	var pipe: Array[Vector3] = []
	for v: Vector3 in [Vector3(5.,.28,-1.2),Vector3(5.,.32,.63),Vector3(2.4,.32,.63),Vector3(0.,.34,.63),Vector3(-2.4,.35,.63),Vector3(-2.4,.49,.63)]:
		pipe.append(fx.to_global(v))
	var mouths: Array[Vector3] = [Vector3(2.4,.46,.63),Vector3(-2.4,.49,.63)]
	var beds: Array[Vector3] = [Vector3(2.4,.06,0.),Vector3(-2.4,.12,0.)]
	var authorized: Array[Dictionary] = []
	for i in mouths.size():
		authorized.append({"nozzle":fx.to_global(mouths[i]),"plot":fx.to_global(beds[i])})
	var mixed: Array[Dictionary] = [authorized[0],{"nozzle":fx.to_global(mouths[1]+Vector3.BACK*2.1),"plot":fx.to_global(beds[1]+Vector3.BACK*2.1)}]
	var empty: Array[Dictionary] = []
	verify(not fx.present_water(pipe,empty) and not fx.present_water(pipe,mixed) and signals.is_empty()
		and not fx.is_processing(),"no event and other-row mouths stay completely dry")
	var duplicate: Array[Dictionary] = [authorized[0],authorized[0]]
	verify(not fx.present_water(pipe,duplicate) and not fx.is_playing(),"duplicate physical centers cannot replay")
	verify(fx.present_water(pipe,authorized) and signals==[true] and fx.is_playing(),"accepted event opens phase once")
	fx.set_process(false)
	verify(fx.find_children("*","CollisionObject3D",true,false).is_empty(),"physics remains independent")
	var pools := fx.get_child_count()
	var carrier := (fx.get_node("PipeFlow") as MultiMeshInstance3D).multimesh
	var strands := (fx.get_node("JetStrands") as MultiMeshInstance3D).multimesh
	var splashes := (fx.get_node("WetSplash") as MultiMeshInstance3D).multimesh
	var beads := (fx.get_node("WaterBeads") as MultiMeshInstance3D).multimesh
	fx._process(.08)
	verify(carrier.visible_instance_count==0 and strands.visible_instance_count==0,"valve lead comes before moving carrier")
	fx._process(.28)
	verify(carrier.visible_instance_count>0 and strands.visible_instance_count==0 and splashes.visible_instance_count==0,
		"water travels along selected pipe, with neither early spray nor wet patch")
	verify(fx._sample_pipe(0.).is_equal_approx(fx.to_local(pipe[0]))
		and fx._sample_pipe(fx._path_length).is_equal_approx(mouths[1]),"feed follows actual placed pipe from valve to farthest mouth")
	fx._process(fx._arrive-fx._elapsed+.14)
	verify(strands.visible_instance_count==4*Flow.STRAND_COUNT and beads.visible_instance_count==4 and splashes.visible_instance_count==0,
		"two distinct nozzles send bounded short spray before wet impact")
	for i in mouths.size():
		verify(fx._jet_path(i,0.).is_equal_approx(mouths[i]) and fx._jet_path(i,1.).is_equal_approx(beds[i]),"jet %d starts at mounted mouth and lands at exact authorized center"%i)
		verify(fx._jet_path(i,.5).y>mouths[i].lerp(beds[i],.5).y+.2,"legible low arc instead of aiming along soil")
	fx._process(fx._arrive+Flow.JET_TRAVEL-fx._elapsed+.06)
	verify(splashes.visible_instance_count==2 and beads.visible_instance_count<=beads.instance_count,
		"actual water impact makes exactly two transient splashes, never the untouched third bed")
	fx._process(2.)
	verify(not fx.is_playing() and not fx.is_processing() and signals==[true,false] and pools==fx.get_child_count() 		and carrier.visible_instance_count==0 and strands.visible_instance_count==0 and splashes.visible_instance_count==0 and beads.visible_instance_count==0,
		"natural completion clears every pooled instance and closes valve safely")
	var measured: Array[Vector3] = [pipe[0]]
	for i in range(1,pipe.size()):
		var divisions := ceili(pipe[i].distance_to(pipe[i-1])/.15)
		for j in range(1,divisions+1):measured.append(pipe[i-1].lerp(pipe[i],float(j)/divisions))
	verify(measured.size()>48 and fx.present_water(measured,authorized),"sampled terrain-following feed remains in bounds")
	var shown := fx.target_points()
	verify(shown.size()==2 and shown[0].is_equal_approx(fx.to_global(beds[0])) and shown[1].is_equal_approx(fx.to_global(beds[1])),
		"inspectable target snapshot names only authorized world-space beds")
	verify(fx._sample_pipe(fx._path_length).is_equal_approx(mouths[1]),"binary carrier sampler reaches exact farthest mouth")
	fx.cancel()
	fx.cancel()
	verify(signals==[true,false,true,false] and not fx.is_processing(),"explicit teardown is idempotent")
	parent.queue_free()
	await process_frame
	print("FARM_IRRIGATION_FLOW_RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
