extends "res://tests/casino_staff_lift.gd"
## Real peg-machine inputs and replay; Native observes the active camera and
## current visible machine, while headless covers route, range, and collisions.
const SIDE:=preload("res://scripts/casino_side.gd")
const PEG_GUIDE:=preload("res://scripts/casino_hint_peg.gd")
const BUTTONS:=["left","middle","right","stake","launch"]
const LANES:=["left","middle","right"]
var controls: Node3D
var machine: Node3D

func _initialize() -> void:
	print("CASINO_PEG_CONTROLS_PID ",OS.get_process_id())
	create_timer(120.).timeout.connect(func():quit(90))
	call_deferred("_run")

func aim(action: String) -> bool:
	var point:Vector3=controls.control_target(action)
	var eye:=visit.view as Camera3D
	var start:=eye.rotation
	eye.look_at(point,Vector3.UP)
	if visit._spatial_mode and visit._can_point_at_control():
		var desired:=eye.rotation
		eye.rotation=start
		var motion:=InputEventMouseMotion.new()
		motion.screen_relative=Vector2(-wrapf(desired.y-start.y,-PI,PI),start.x-desired.x)/.0021
		if not visit.handle_input(motion):return false
	await physics_frame
	# Rotation/pointing is deterministic; request dispatch remains the normal input path.
	return visit._looked_spatial_action("secondary")==action

func trigger(use_mouse:=false) -> bool:
	if not use_mouse:
		return visit.handle_input(key_down(KEY_E))
	if DisplayServer.get_name()=="headless":
		return visit.handle_input(key_down(KEY_E))
	var press:=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	var accepted:bool=visit.handle_input(press)
	var release:=press.duplicate() as InputEventMouseButton
	release.pressed=false
	visit.handle_input(release)
	return accepted

func verify_first_use() -> bool:
	var prompt:Dictionary={"choice":"","stake":5,"qualified":true,"enough":true,"can_commit":false,"phase":"idle"}
	if not verify(PEG_GUIDE.next(prompt).contains("选口不扣筹码"),"first-use guidance starts with a free selector"):return false
	prompt["choice"]="right"
	if not verify(PEG_GUIDE.next(prompt).is_empty(),"unconfirmable stake cannot be presented as ready"):return false
	prompt["stake"]=10
	prompt["can_commit"]=true
	if not verify(PEG_GUIDE.next(prompt).contains("右投口") and PEG_GUIDE.next(prompt).contains("10 筹码"),
		"ready guidance names the selected inlet and explicit stake"):return false
	for state:Dictionary in [{"phase":"replaying"},{"qualified":false},{"enough":false},{"choice":"unknown"}]:
		var blocked:=prompt.duplicate()
		blocked.merge(state,true)
		if not verify(PEG_GUIDE.next(blocked).is_empty(),"station guidance defers to higher-priority state: "+str(state)):return false
	var panel:=controls.get_node("CabinetApron") as Node3D
	var choose:=panel.get_node("InletGuide/ChooseStamp") as Label3D
	var draw:=panel.get_node("ReleaseGuide/PressStamp") as Label3D
	var bracket:=panel.get_node("InletGuide/SelectorGroupingBar") as MeshInstance3D
	var press_plate:=panel.get_node("ReleaseGuide/ReleasePlate") as MeshInstance3D
	var view:=visit.view as Camera3D
	for stamp:Label3D in [choose,draw]:
		var at:=view.unproject_position(stamp.global_position)*root.get_visible_rect().size/Vector2(visit.room.size)
		var hud:=visit.screen._hint_card as Control
		var hud_rect:=hud.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,hud.size)
		if not verify(stamp.is_visible_in_tree() and not view.is_position_behind(stamp.global_position) and root.get_visible_rect().grow(-7.).has_point(at)
			and (not hud.is_visible_in_tree() or not hud_rect.grow(6.).has_point(at)),stamp.text+" is physically visible and clear of the HUD"):return false
	var region:=bracket.get_aabb()
	for action:String in LANES:
		var local:=bracket.to_local(controls.control_target(action))
		if not verify(local.x>region.position.x and local.x<region.end.x,"the wide guide covers the "+action+" inlet"):return false
	var stake_pos:=bracket.to_local(controls.control_target("stake"))
	var release_pos:=press_plate.to_local(controls.control_target("launch"))
	if not verify(stake_pos.x>region.end.x and absf(release_pos.x)<.002 and choose.text.begins_with("1") and draw.text.begins_with("2"),
		"stake remains optional between the wide selector and the separate plunger guide"):return false
	if not await visible_pixels([bracket],"grouped brass inlet guide",view,visit.room):return false
	return await visible_pixels([press_plate],"separate plunger guide",view,visit.room)

func verify_ports() -> bool:
	var view:=visit.view as Camera3D
	var bounds:=Rect2(Vector2.ZERO,Vector2(visit.room.size)).grow(-4.)
	for action: String in BUTTONS:
		var hit:=controls.get_node_or_null("CabinetApron/PegPick_"+action) as StaticBody3D
		var point:Vector3=controls.control_target(action)
		if not verify(hit!=null and hit.get_meta("casino_peg_action","")==action and hit.collision_layer==64
			and hit.get_world_3d()==view.get_world_3d() and not view.is_position_behind(point)
			and bounds.has_point(view.unproject_position(point)),action+" real physical control is in the standing frame"):return false
		var stamp:=hit.find_child("LaneStamp" if action in LANES else ("ShownStake" if action=="stake" else "ReleaseStamp"),true,false) as Label3D
		var footer:=visit.screen._hint_card as Control
		if not verify(stamp!=null and stamp.is_visible_in_tree() and footer.is_visible_in_tree(),
			action+" physical label and quiet hint both present"):return false
		var projected:=view.unproject_position(stamp.global_position)*root.get_visible_rect().size/Vector2(visit.room.size)
		var rect:=footer.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,footer.size)
		# A margin at each projected label center prevents the bottom help line
		# from brushing the glyphs at the narrow physical window size.
		print("PEG_FOOTER ",action," at=",projected," footer=",rect)
		if not verify(root.get_visible_rect().grow(-6.).has_point(projected) and not rect.grow(6.).has_point(projected),
			action+" physical caption is clear of the help hint"):return false
	return true

func keycap_positions(wanted: String) -> bool:
	for lane: String in LANES:
		var cap := controls.get_node_or_null("CabinetApron/PegPick_"+lane+"/InletKeycap") as Node3D
		var expected := -.011 if lane == wanted else 0.
		if cap == null or not is_equal_approx(cap.position.z,expected):return false
	return true

# Photograph the real accepted pose with the production camera. Only this
# optional proof capture holds its own visual tween for one drawn frame.
func keycap_photo(id: String, held: Tween = null) -> bool:
	if not "--shots" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return true
	if held != null:held.pause()
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if held != null:held.play()
	var valid := image != null and not image.is_empty() and image.get_width()>=400 and image.get_height()>=240
	return verify(valid and image.save_png(farm.save_dir.path_join(id+".png"))==OK,"same-camera physical key pose "+id)

func picked_inlet(wanted:String) -> bool:
	for lane: String in LANES:
		var marker:=controls.get_node_or_null("Inlet_"+lane+"/InletTick") as MeshInstance3D
		if marker==null or marker.visible!=(lane==wanted):return false
	return true

func test_tour() -> bool:
	root.size=Vector2i(900,600) if "--narrow" in OS.get_cmdline_user_args() else Vector2i(1280,800)
	if not verify(farm.set_casino_wallet(505,60),"isolated fictional wallet"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0,7.60)) and visit._target()=="entrance","walk from parked car to original entrance"):return false
	await invoke_world()
	if not verify(visit.floor_index==1 and await leg(Vector2(0.,5.50)),"walk into main hall outside peg cabinet range"):return false
	machine=visit.set_piece.get_node("CasinoLiveSecondary") as Node3D
	controls=machine.get_node_or_null("PegControls") as Node3D
	var marble:=machine.get_node("PegMarble") as MeshInstance3D
	if not verify(controls!=null and controls.has_method("control_target"),"the shipping bagatelle cabinet hosts its physical controls"):return false
	var plate:=controls.get_node("RecordedPocket") as Label3D
	var gate:=controls.get_node("CabinetApron/SteppingGate") as Node3D
	var tick:=controls.get_node("PocketWitness") as MeshInstance3D
	var fork:=controls.get_node("FeedBridge/SlidingFeedFork") as Node3D
	var coil:=controls.get_node("CabinetApron/PegPick_launch/ExposedHelicalSpring") as MeshInstance3D
	var piston:=controls.get_node("CabinetApron/PegPick_launch/ReleasePlunger") as Node3D
	var register:=controls.get_node("PocketRegister") as Node3D
	var flat:float=register.get_node("PocketTab1").rotation.x
	if not verify(fork.position.x<-.40 and coil.mesh is ArrayMesh and is_equal_approx(coil.scale.z,1.) and not marble.visible,
		"off-lane parked feed mechanism and extended wound spring at rest, no false marble"):return false
	var save:String=farm.save_dir.path_join("farm.json")
	var disk_before:=FileAccess.get_file_as_string(save)
	visit._rng.seed=7604
	var rng_before:int=visit._rng.state
	if not verify(not await aim("launch") and not marble.visible and not tick.visible and picked_inlet(""),
		"out of reach: no pick, false ball, slot or hint of a result"):return false
	if not verify(await leg(Vector2(6.50,-1.25)) and visit._target()=="secondary","walk original route to real machine"):return false
	if DisplayServer.get_name()!="headless":
		visit._capture(true)
		if not verify(await aim("launch") and trigger(true) and visit._spatial_mode and visit._spatial_choice.is_empty() and not marble.visible
			and visit.screen._history.is_empty() and farm.casino_chips==60,"cold plunger click opens but does not implicitly pick or spend"):return false
		visit.handle_input(key_down(KEY_ESCAPE))
	var view:=visit.view as Camera3D
	view.look_at(machine.to_global(Vector3(0,.433,-.20)),Vector3.UP)
	var initial_camera:=view.transform
	var original_body:Transform3D=visit.body.transform
	await invoke_world()
	if not verify(visit._spatial_mode and visit._table_target=="secondary" and not visit.screen._card.is_visible_in_tree()
		and visit._spatial_choice.is_empty() and not marble.visible and not gate.visible and picked_inlet(""),
		"opening plunger view leaves no side panel, ball, gate selection or payout marker"):return false
	if not verify_ports():return false
	if not await verify_first_use():return false
	await record_frame("05_peg_overview",true)
	for act: String in BUTTONS:
		if not verify(await aim(act),"real view ray hits assigned "+act):return false
	var blocker:=StaticBody3D.new()
	blocker.collision_layer=1
	blocker.collision_mask=0
	var obstacle:=CollisionShape3D.new()
	var slab:=BoxShape3D.new()
	slab.size=Vector3(.25,.25,.25)
	obstacle.shape=slab
	blocker.add_child(obstacle)
	visit.set_piece.add_child(blocker)
	blocker.global_position=view.global_position.lerp(controls.control_target("launch"),.50)
	await physics_frame
	await physics_frame
	if not verify(visit._looked_spatial_action("secondary").is_empty(),"first room solid blocks the plunger ray"):return false
	trigger(true)
	blocker.queue_free()
	await physics_frame
	await physics_frame
	if not verify(farm.casino_chips==60 and visit._rng.state==rng_before and visit.screen._history.is_empty(),
		"blocked input never starts a round"):return false
	if not verify(keycap_positions(""),"aiming and blocked inputs leave every inlet keycap at rest"):return false
	if DisplayServer.get_name()=="headless":
		return verify(visit._spatial_mode and not marble.visible,"headless geometry stops before captured native input")
	if not verify(await aim("launch") and trigger(true) and visit.screen._history.is_empty() and not marble.visible,
		"bare spring plunger cannot act without an explicit inlet"):return false
	visit.handle_input(key_down(KEY_TAB))
	await settle()
	if not verify(not visit._spatial_mode and visit.screen._card.is_visible_in_tree(),"peg offers the same accessible keyboard fallback"):return false
	visit.handle_input(key_down(KEY_F1))
	if not verify(visit._spatial_mode and visit._spatial_choice.is_empty() and not visit.screen._card.is_visible_in_tree()
		and await aim("launch") and trigger(true) and visit.screen._history.is_empty() and not marble.visible,
		"return from fallback without selection still cannot launch"):return false
	var gate_x: Array[float]=[]
	for lane: String in LANES:
		var fixed_anchor: Vector3 = controls.control_target(lane)
		if not verify(await aim(lane) and trigger(lane!="left") and visit._spatial_choice==lane and picked_inlet(lane)
			and gate.visible and not marble.visible and not tick.visible and farm.casino_chips==60
			and visit._rng.state==rng_before,"only %s inlet lights; gate selection does not show ball or consume funds"%lane):return false
		if not verify(keycap_positions(lane) and controls.control_target(lane).is_equal_approx(fixed_anchor),
			"accepted "+lane+" depresses only its own cap without moving the pick target"):return false
		if lane=="right" and not await keycap_photo("k28-right-key-down",controls._motion.get("inlet_right") as Tween):return false
		await create_timer(.2).timeout
		if not verify(keycap_positions("") and picked_inlet(lane),"cap springs back while the actual selection persists"):return false
		if lane=="right" and not await keycap_photo("k28-right-key-released"):return false
		gate_x.append(gate.position.x)
		var inlet:=controls.get_node("Inlet_"+lane) as Node3D
		if not verify(absf(fork.position.x-inlet.position.x)<.002,"physical fork aligned over real "+lane+" inlet"):return false
	if not verify(gate_x[1]-gate_x[0]>.16 and gate_x[2]-gate_x[1]>.16,"three distinct physical selector detents snap across the front rail"):return false
	if not verify(await aim("stake") and trigger(true) and visit._spatial_stake==10 and farm.casino_chips==60
		and visit._rng.state==rng_before and visit.screen._history.is_empty(),"stake ratchet adjusts 5 -> 10 without starting a game"):return false
	await record_frame("05_peg_setting",true)
	var pending:String=farm.save_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
	if not verify(DirAccess.make_dir_absolute(pending)==OK,"intercept only this fixture atomic write"):return false
	var pressed:=await aim("launch") and trigger(true)
	var blocked:bool=pressed and visit.screen._history.is_empty() and farm.casino_chips==60 and visit._rng.state==rng_before
	blocked=blocked and FileAccess.get_file_as_string(save)==disk_before and not marble.visible and not tick.visible
	if not verify(DirAccess.remove_absolute(pending)==OK and blocked,"failed save restores RNG and never drops a ghost marble"):return false
	var rng:=RandomNumberGenerator.new()
	rng.state=rng_before
	var recorded:Dictionary=SIDE.settle(1,505,60,10,"right",rng)
	var trajectory:Array=recorded.values
	var ended:int=trajectory[4]
	if not verify(await aim("launch") and trigger(),"E at the real plunger starts one recorded launch"):return false
	if not verify(visit.screen._history.size()==1 and visit.screen._record.values==trajectory and int(trajectory[0])==2
		and visit.screen._record.wager==10 and farm.casino_chips==int(recorded.chips) and visit._rng.state==rng.state
		and marble.visible and not tick.visible and FileAccess.get_file_as_string(save)!=disk_before,
		"authoritative record and wallet are committed before the ball leaves the right inlet"):return false
	if not verify(coil.scale.z<.60 and piston.position.z<-.025 and absf(fork.position.x-marble.position.x)<.002,
		"accepted shot compresses the visible coil; feed fork aligns with recorded launch"):return false
	var first_x:float=marble.position.x
	if not verify(first_x>.19,"actual ball first appears at the chosen right inlet"):return false
	trigger(true)
	trigger()
	if not verify(visit.screen._history.size()==1 and farm.casino_chips==int(recorded.chips) and visit._rng.state==rng.state,
		"repeated launch and E during physical playback are idempotent"):return false
	var mid:=create_timer(4.0)
	while mid.time_left>0.0 and float(machine.get_meta("replay_progress",0.))<.46:
		await process_frame
	var tableau:Control=visit.screen._tableau
	tableau.set_process(false)
	var expected_mid:=float(machine.get_meta("replay_progress",0.))
	var all_flat:=true
	for i in 7:
		all_flat=all_flat and is_equal_approx(register.get_node("PocketTab%d"%(i+1)).rotation.x,flat)
	if not verify(expected_mid>=.46 and expected_mid<1. and not tick.visible and all_flat and plate.text.contains("—"),
		"rolling marble has no earlier landing light or unearned result"):return false
	view.look_at(machine.to_global(Vector3(0,.045,.19)),Vector3.UP)
	if not await visible_pixels([marble],"recorded marble on sloped board",view,visit.room):return false
	await record_frame("05_peg_rolling",true)
	tableau.set_process(true)
	var finish:=create_timer(4.0)
	while finish.time_left>0.0 and float(machine.get_meta("replay_progress",0.))<1.:
		await process_frame
	if not verify(bool(machine.get_meta("recorded_play",false)) and tick.visible
		and plate.text.contains(str(ended+1)) and plate.text.contains("×"+str(SIDE.MULTIPLIERS[ended]))
		and absf(marble.position.x-float(ended-3)*.243)<.0001,
		"world plate and landing tick show the same exact stored one-of-seven pocket"):return false
	if not verify(is_equal_approx(coil.scale.z,1.) and is_zero_approx(piston.position.z),
		"return spring and release cap reach exact rest after a shot"):return false
	var landed_tab:=register.get_node("PocketTab%d"%(ended+1)) as Node3D
	if not verify(landed_tab.rotation.x-flat>.45 and absf(landed_tab.position.x-marble.position.x)<.002,
		"only the real occupied pocket lifts its physical numbered flag"):return false
	var numbered_flag:=landed_tab.get_node("PressedBrass") as MeshInstance3D
	if not await visible_pixels([numbered_flag],"raised brass flag on actual landing",view,visit.room):return false
	var face:=controls.get_node("PocketReadoutEnamel") as MeshInstance3D
	if not await visible_pixels([face],"wood-mounted pocket readout",view,visit.room):return false
	var world_plate:=view.unproject_position(plate.global_position)*root.get_visible_rect().size/Vector2(visit.room.size)
	var footer:=visit.screen._hint_card as Control
	var footer_rect:=footer.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,footer.size)
	print("PEG_RESULT_PLATE at=",world_plate," hint=",footer_rect)
	if not verify(root.get_visible_rect().grow(-8.).has_point(world_plate) and not footer_rect.grow(8.).has_point(world_plate)
		and not visit.screen._card.is_visible_in_tree(),"physical backed readout is clear of the short hint and does not depend on a side panel"):return false
	await record_frame("05_peg_result",true)
	if not verify(await aim("middle") and trigger() and await aim("launch") and visit._spatial_choice=="middle",
		"second round explicitly armed before simulated focus-out"):return false
	visit.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not verify(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED,"focus-out releases the mouse"):return false
	trigger(true)
	if not verify(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and visit.screen._history.size()==1
		and visit._rng.state==rng.state and farm.casino_chips==int(recorded.chips),
		"recapture cannot spend the already armed next round"):return false
	visit.handle_input(key_down(KEY_ESCAPE))
	return verify(view.transform.is_equal_approx(initial_camera) and visit.body.transform.is_equal_approx(original_body)
		and visit.screen._history.size()==1 and farm.casino_chips==int(recorded.chips),
		"Escape restores the real walk camera and never double-settles")
