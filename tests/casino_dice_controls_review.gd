extends "res://tests/casino_staff_lift.gd"
## FPS controls: the shipping active camera targets a collision body and dispatches
## ordinary E / primary-click / Escape events, never a HUD or payout action signal.
const ECONOMY:=preload("res://scripts/casino_economy.gd")
const DICE_HINT:=preload("res://scripts/casino_hint_dice.gd")

var controls: Node3D
var live_table: Node3D

func _initialize() -> void:
	print("CASINO_DICE_CONTROLS_PID ",OS.get_process_id())
	create_timer(115.).timeout.connect(func():quit(90))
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
	return visit._looked_spatial_action("table")==action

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

func aim_feedback() -> String:
	visit._refresh_spatial_controls(0.)
	return visit.screen._reticle.mode

func visibility_and_actions() -> bool:
	var room_rect:=Rect2(Vector2.ZERO,Vector2(visit.room.size)).grow(-8.)
	for action: String in ["low","high","stake","roll"]:
		var cap:=controls.get_node_or_null("SlopedFace/DiceControl_"+action) as StaticBody3D
		var point:Vector3=controls.control_target(action)
		var view:=visit.view as Camera3D
		if not verify(cap!=null and cap.get_meta("casino_dice_action","")==action
			and cap.get_world_3d()==view.get_world_3d() and cap.collision_layer==64
			and not view.is_position_behind(point) and room_rect.has_point(view.unproject_position(point)),
			"actual %s control collides and projects into unhidden first-person frame"%action):return false
	return true

func guide_ready(step: String) -> bool:
	var guide := controls.get_node("SlopedFace/OperatorRail") as Node3D
	for badge in guide.get_children():
		if badge.get_node("IndexNotch").visible != (badge.name==step):
			return false
	return true

func first_use_guidance() -> bool:
	var guide := controls.get_node("SlopedFace/OperatorRail") as Node3D
	var view:=visit.view as Camera3D
	var room_rect:=Rect2(Vector2.ZERO,Vector2(visit.room.size)).grow(-8.)
	for item in [["Choose","1  选小或大"],["Check","2  核对筹码"],["Throw","3  按木柄"]]:
		var engraving := guide.get_node(item[0]+"/Engraving") as Label3D
		if not verify(engraving.text==item[1] and not engraving.no_depth_test
			and engraving.billboard==BaseMaterial3D.BILLBOARD_DISABLED
			and not view.is_position_behind(engraving.global_position)
			and room_rect.has_point(view.unproject_position(engraving.global_position)),
			"mounted stage engraving visible from standing view: %s"%item[0]):return false
	if not verify(guide_ready("Choose"),"idle physical rail points only to choosing a range"):return false
	var state := {"choice":"","stake":5,"qualified":true,"enough":true,"can_commit":false,"phase":""}
	if not verify(DICE_HINT.next(state).contains("不扣筹码"),"idle next cue states that selection costs nothing"):return false
	state.choice="high"
	state.can_commit=true
	if not verify(DICE_HINT.next(state).begins_with("已选大"),"ready next cue names the actual range"):return false
	state.phase="revealing"
	if not verify(DICE_HINT.next(state).is_empty(),"reveal leaves generic playback status unmodified"):return false
	state.phase=""
	state.can_commit=false
	state.enough=false
	return verify(DICE_HINT.next(state).is_empty(),"low balance leaves generic wallet status unmodified")

func test_tour() -> bool:
	root.size=Vector2i(900,600) if "--narrow" in OS.get_cmdline_user_args() else Vector2i(1280,800)
	if not verify(farm.set_casino_wallet(505,60),"isolated fictional wallet"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0,7.60)) and visit._target()=="entrance","walk from parked car to original entrance"):return false
	await invoke_world()
	if not verify(visit.floor_index==1 and await leg(Vector2(0.,6.40)),"walk to public hall outside table range"):return false
	live_table=visit.set_piece.get_node("CasinoLiveTable") as Node3D
	controls=live_table.get_node_or_null("DiceControls") as Node3D
	if not verify(controls!=null and controls.has_method("control_target"),"physical control cluster sits on the shipping dice table"):return false
	var disk_path:String=farm.save_dir.path_join("farm.json")
	var before:=FileAccess.get_file_as_string(disk_path)
	var rng_before:int=visit._rng.state
	if not verify(not await aim("roll") and visit.screen._history.is_empty() and farm.casino_chips==60,
		"ray aimed at roll from out of reach never selects it"):return false
	if not verify(await leg(Vector2(0.,2.30)) and visit._target()=="table","visitor walks the original aisle to the main table"):return false
	# A click on the roll key while only passing the desk may enter, but it
	# must not pick a side or spend. Close it to test the ordinary E flow too.
	if DisplayServer.get_name()!="headless":
		visit._capture(true)
		if not verify(await aim("roll") and trigger(true) and visit._spatial_mode and visit._spatial_choice.is_empty()
			and visit.screen._history.is_empty() and farm.casino_chips==60 and visit._rng.state==rng_before,
			"first physical click opens spatial mode without rolling or picking a side"):return false
		visit.handle_input(key_down(KEY_ESCAPE))
	# Aim at the edge of the felt, not an individual button. E should prepare
	# the standing viewpoint but never paper over the table or place a stake.
	visit.view.look_at(Vector3(-.02,1.52,.20),Vector3.UP)
	if not verify(visit._looked_spatial_action("table").is_empty(),"ordinary first-use aim is not accidentally on a key"):return false
	var before_pose:Transform3D=visit.view.transform
	var body_pose:Transform3D=visit.body.transform
	await invoke_world()
	if not verify(visit.screen._history.is_empty() and farm.casino_chips==60 and visit._rng.state==rng_before,
		"opening first-person controls settles nothing"):return false
	if DisplayServer.get_name()!="headless":
		if not verify(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not visit.screen._card.is_visible_in_tree(),
			"captured view leaves the side dock shut"):return false
	if not visibility_and_actions() or not first_use_guidance():return false
	var mechanism:=controls.get_node("SlopedFace/DiceControl_roll")
	var palm:=mechanism.get_node("KeyTravel/PalmLever") as Node3D
	var pin:=mechanism.get_node("HingePin") as MeshInstance3D
	var latch_l:=controls.get_node("SlopedFace/DiceControl_low/KeyTravel/ChoiceLatch") as Node3D
	var latch_h:=controls.get_node("SlopedFace/DiceControl_high/KeyTravel/ChoiceLatch") as Node3D
	var rest:=palm.rotation.x
	var shaft:=pin.global_transform
	if not verify(palm.position.is_equal_approx(pin.position) and rest<-.15 and is_zero_approx(latch_l.position.y) and is_zero_approx(latch_h.position.y),"resting palm lever hinges at its fixed spindle; both unselected range keys are level"):return false
	await record_frame("04_spatial_overview",true)
	for action: String in ["low","high","stake","roll"]:
		if not verify(await aim(action),"center ray identifies real control: "+action):return false
	# Put a new room-solid between the same eye and the button. Physics, not
	# a forged pick ID, must reject aiming and pressing through the wall.
	var block:=StaticBody3D.new()
	block.collision_layer=1
	block.collision_mask=0
	var shape:=CollisionShape3D.new()
	var occ:=BoxShape3D.new()
	occ.size=Vector3(.27,.27,.27)
	shape.shape=occ
	block.add_child(shape)
	visit.set_piece.add_child(block)
	block.global_position=visit.view.global_position.lerp(controls.control_target("roll"),.50)
	await physics_frame
	await physics_frame
	var stopped:bool=visit._looked_spatial_action("table").is_empty()
	if DisplayServer.get_name()!="headless":
		if not verify(aim_feedback()=="idle","solid occlusion returns center mark to neutral dot"):return false
	trigger(true)
	block.queue_free()
	await physics_frame
	await physics_frame
	if not verify(stopped and visit.screen._history.is_empty() and farm.casino_chips==60 and visit._rng.state==rng_before,
		"first solid blocks the reticle and physical input does not settle"):return false
	if DisplayServer.get_name()=="headless":
		return verify(visit._spatial_mode and farm.casino_chips==60,"headless geometry only; native suite verifies captured physical controls")
	if not verify(await aim("roll") and aim_feedback()=="blocked","unarmed roll shows a segmented ring"):return false
	if not verify(await aim("low") and aim_feedback()=="ready","physical selection shows solid ring"):return false
	visit._capture(false)
	if not verify(aim_feedback()=="paused","released pointer clears aim feedback"):return false
	if not verify(trigger() and visit._spatial_choice.is_empty() and aim_feedback()=="ready","first press restores aim without selecting anything"):return false
	if not verify(await aim("roll") and trigger(true) and visit.screen._history.is_empty() and farm.casino_chips==60 and visit._rng.state==rng_before,
		"physical roll without chosen side cannot spend chips"):return false
	visit.handle_input(key_down(KEY_TAB))
	await settle()
	if not verify(not visit._spatial_mode and visit.screen._card.is_visible_in_tree()
		and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and not visit.screen._reticle.visible,"Tab hides aim and provides an accessible keyboard alternative"):return false
	visit.handle_input(key_down(KEY_F1))
	if not verify(visit._spatial_mode and not visit.screen._card.is_visible_in_tree() and visit._spatial_choice.is_empty()
		and await aim("roll") and trigger(true) and farm.casino_chips==60 and visit.screen._history.is_empty(),
		"Tab then F1 without choosing still cannot spend any chips"):return false
	if not verify(await aim("low") and trigger() and visit._spatial_choice=="low","E selects low on the physical key"):return false
	if not verify(await aim("high") and trigger(true) and visit._spatial_choice=="high","primary click selects the other physical key"):return false
	if not verify(latch_h.position.y<-.005 and is_zero_approx(latch_l.position.y) and is_equal_approx(palm.rotation.x,rest),"only the chosen range key latches; selecting a range cannot throw the lever"):return false
	if not verify(guide_ready("Throw"),"physical range selection enables the throw marker without forcing a stake change"):return false
	if not verify(await aim("stake") and trigger(true) and visit._spatial_stake==10 and farm.casino_chips==60 and visit.screen._history.is_empty() and visit._rng.state==rng_before,
		"stake key grows the draft from 5 to 10 without settlement"):return false
	await record_frame("04_stake_cursor",true)
	if not verify(await aim("roll") and aim_feedback()=="ready","armed physical commit has a solid ring"):return false
	var modified_key:=key_down(KEY_E)
	modified_key.ctrl_pressed=true
	visit.handle_input(modified_key)
	var modified_click:=InputEventMouseButton.new()
	modified_click.button_index=MOUSE_BUTTON_LEFT
	modified_click.pressed=true
	modified_click.alt_pressed=true
	visit.handle_input(modified_click)
	if not verify(farm.casino_chips==60 and visit.screen._history.is_empty() and visit._rng.state==rng_before,
		"Ctrl+E and modified click never settle at an otherwise armed key"):return false
	if not verify(farm.set_casino_wallet(505,7) and aim_feedback()=="blocked" and trigger(true) and farm.casino_chips==7 and visit.screen._history.is_empty() and visit._rng.state==rng_before,
		"physical commit respects changed wallet; cannot pay a stale stake"):return false
	if not verify(farm.set_casino_wallet(505,60),"restore test fixture funds for subsequent authorized round"):return false
	before=FileAccess.get_file_as_string(disk_path)
	var pending:String=farm.save_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
	if not verify(DirAccess.make_dir_absolute(pending)==OK,"intercept only test slot atomic write"):return false
	var pressed:=await aim("roll") and trigger(true)
	var blocked:bool=pressed and visit.screen._history.is_empty() and farm.casino_chips==60 and visit._rng.state==rng_before and FileAccess.get_file_as_string(disk_path)==before
	if not verify(DirAccess.remove_absolute(pending)==OK and blocked,"failed physical roll restores RNG and leaves authoritative save untouched"):return false
	if not verify(is_equal_approx(palm.rotation.x,rest) and latch_h.position.y<0.,"failed debit leaves lever at rest and draft physically selected"):return false
	var rng:=RandomNumberGenerator.new()
	rng.state=rng_before
	var result:Dictionary=ECONOMY.settle(1,505,60,10,"high",rng)
	if not verify(await aim("roll") and trigger(),"E activates the actual roll key once"):return false
	if not verify(visit.screen._history.size()==1 and visit.screen._record.values==result.values and int(visit.screen._record.wager)==10
		and visit.screen._record.choice=="high" and farm.casino_chips==int(result.chips)
		and FileAccess.get_file_as_string(disk_path)!=before and visit._rng.state==rng.state,
		"chosen high and next stake 10 save precisely one real settlement"):return false
	if not verify(palm.rotation.x-rest>.24 and pin.global_transform.is_equal_approx(shaft) and is_zero_approx(latch_h.position.y),"accepted physical throw rotates the palm around a fixed axle and releases the side latch"):return false
	if not verify(guide_ready(""),"operator cue clears during replay; it does not invite another throw"):return false
	trigger(true)
	trigger()
	if not verify(visit.screen._history.size()==1 and farm.casino_chips==int(result.chips) and visit._rng.state==rng.state,
		"rapid physical repeat while replaying adds neither record nor debit"):return false
	var wait:=create_timer(4.0)
	while wait.time_left>0.0 and float(live_table.get_meta("replay_progress",0.))<1.:
		await process_frame
	if not verify(is_equal_approx(palm.rotation.x,rest) and pin.global_transform.is_equal_approx(shaft),"lever spring resets without moving the hinge or rolling again"):return false
	var result_tag:=live_table.get_node("RecordedValueTag") as Node3D
	var panel:=result_tag.get_node("InstrumentFace") as Node3D
	var value_tag:=panel.get_node("ActualValue") as Label3D
	if not verify(result_tag.visible and bool(live_table.get_meta("recorded_play",false)) and
		value_tag.text==str(int(result.values[0])+int(result.values[1])),"fitted tally gives the stored final total"):return false
	visit.view.look_at(Vector3(.0,1.22,.52),Vector3.UP)
	if not await visible_pixels([panel.get_node("EbonyLeaf") as MeshInstance3D],"world dice tally plate",visit.view,visit.room):return false
	await record_frame("04_spatial_result",true)
	if not verify(await aim("high") and trigger() and await aim("roll") and visit._spatial_choice=="high",
		"explicitly arm a new draft before simulating focus-out"):return false
	visit.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not verify(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and visit.screen._history.size()==1 and farm.casino_chips==int(result.chips),
		"actual focus-out releases capture without changing result"):return false
	if not await aim("roll"):return false
	if DisplayServer.get_name()!="headless":
		trigger(true)
		if not verify(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and visit.screen._history.size()==1 and farm.casino_chips==int(result.chips),
			"uncaptured click after focus-out cannot initiate another round"):return false
	visit.handle_input(key_down(KEY_ESCAPE))
	return verify(visit.view.transform.is_equal_approx(before_pose) and visit.body.transform.is_equal_approx(body_pose)
		and visit.screen._history.size()==1 and farm.casino_chips==int(result.chips),
		"Esc returns the original camera and body with one saved round")
