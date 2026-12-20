extends "res://tests/casino_peg_controls_review.gd"
## A real opening camera and six world-space pick volumes, not a UI mockup.
const SIX := ["left","middle","right","stake","launch","practice"]

func _initialize() -> void:
	print("K31_PHYSICAL_SWITCH_PID ",OS.get_process_id())
	create_timer(110.).timeout.connect(func():quit(90))
	call_deferred("_run")

func test_tour() -> bool:
	root.size = Vector2i(900,600) if "--narrow" in OS.get_cmdline_user_args() else Vector2i(1280,800)
	if not verify(farm.set_casino_wallet(505,0),"isolated zero-chip wallet"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0,7.60)) and visit._target()=="entrance","reach genuine front door"):return false
	await invoke_world()
	if not verify(visit.floor_index==1 and await leg(Vector2(0.,5.50)),"walk first floor"):return false
	machine=visit.set_piece.get_node("CasinoLiveSecondary")
	controls=machine.get_node("PegControls")
	if not verify(await leg(Vector2(6.5,-1.25)) and visit._target()=="secondary","reach original cabinet"):return false
	var eye:Camera3D=visit.view
	eye.look_at(machine.to_global(Vector3(0,.433,-.20)),Vector3.UP)
	await invoke_world()
	await settle()
	if not verify(visit._spatial_mode and visit._table_target=="secondary","open 3D cabinet without credits"):return false
	var rest:=eye.transform
	if not verify_ports():return false
	var b:=controls.get_node("CabinetApron/PegPick_practice") as StaticBody3D
	var mark:=b.get_node("ModeRocker/ModeStamp") as Label3D
	var free:=b.get_node("FreeStamp") as Label3D
	var rocker:=b.get_node("ModeRocker") as Node3D
	var cap:=rocker.get_node("PivotFace") as MeshInstance3D
	var pose:=rocker.rotation.x
	if not verify(mark.text=="练习" and free.text=="不扣筹码" and pose>0.,"physical stamp states free mode and rocker rests off"):return false
	if not await visible_pixels([cap],"separate brass-bolted practice rocker",eye,visit.room):return false
	for stamp:Label3D in [mark,free]:
		var projected:=eye.unproject_position(stamp.global_position)*root.get_visible_rect().size/Vector2(visit.room.size)
		var footer:=visit.screen._hint_card as Control
		var hud_rect:=footer.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,footer.size)
		if not verify(root.get_visible_rect().grow(-7.).has_point(projected) and (not footer.is_visible_in_tree() or not hud_rect.grow(6.).has_point(projected)),stamp.text+" on screen and clear of the HUD"):return false
	for a:String in SIX:
		var point:Vector3=controls.control_target(a)
		eye.transform=rest
		var rect:=Rect2(Vector2.ZERO,Vector2(visit.room.size)).grow(-4.)
		if not verify(not eye.is_position_behind(point) and rect.has_point(eye.unproject_position(point)),a+" in initial standing frame"):return false
		eye.look_at(point,Vector3.UP)
		await physics_frame
		if not verify(visit._looked_station_control(controls,&"casino_peg_action",64,visit.STATION_CONTROL_REACH)==a,"first actual collision is "+a):return false
	eye.transform=rest
	if not verify(await aim("practice") and trigger(),"sixth ray reaches normal E interaction at zero chips"):return false
	await settle()
	if not verify(mark.text=="退出练习" and rocker.rotation.x<0. and free.text=="不扣筹码","accepted input changes switch detent and label"):return false
	var stake:=controls.get_node("CabinetApron/PegPick_stake/StakeRatchet/ShownStake") as Label3D
	var plunger:=controls.get_node("CabinetApron/PegPick_launch/ReleasePlunger/ReleaseStamp") as Label3D
	if not verify(stake.text=="免费" and plunger.text=="试投" and farm.casino_chips==0,"free labels replace the stake and paid release without funding"):return false
	eye.transform=rest
	await record_frame("k31-mode-switch-free",true)
	# A miss must be re-aimed, not presented as an enabled instant repeat.
	var dark:Color=controls._launch_face.albedo_color
	if not verify(await aim("right") and trigger() and not controls._launch_face.albedo_color.is_equal_approx(dark),"deliberate lane selection arms only the practice release"):return false
	if not verify(await aim("launch") and trigger() and plunger.text=="滚动","accepted physical release presses the free plunger"):return false
	if not verify(await aim("practice") and controls._practice_face.emission_enabled,"active free drill remains escapable while marble rolls"):return false
	var deadline:=Time.get_ticks_msec()+4500
	while visit._peg_practice.phase=="rolling" and Time.get_ticks_msec()<deadline:await process_frame
	if not verify(visit._peg_practice.phase=="result" and not visit._peg_practice.matched and plunger.text=="选入口" and controls._launch_face.albedo_color.is_equal_approx(dark),"missed receipt dims release until player chooses an inlet again"):return false
	if not verify(await aim("launch") and trigger() and visit._peg_practice.phase=="result" and farm.casino_chips==0,"press on unarmed release cannot replay a missed drill"):return false
	if not verify(await aim("practice") and trigger(),"same separate switch returns to paid mode"):return false
	eye.transform=rest
	await settle()
	await record_frame("k31-mode-switch-normal",true)
	return verify(mark.text=="练习" and is_equal_approx(rocker.rotation.x,pose) and stake.text!="免费" and farm.casino_chips==0,"exit restores original detent and ordinary stake without changing wallet")
