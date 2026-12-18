extends "res://tests/casino_staff_lift.gd"
## Round 02: approach the original front desk as Visitor, not via a promo camera.
## Wallet and member card are a synthetic save. This does not enter a wager.
func _initialize() -> void:
	print("CASINO_CASHIER_PID ",OS.get_process_id())
	create_timer(115.).timeout.connect(func():quit(90))
	call_deferred("_run")

func test_tour() -> bool:
	# Godot's 64 px dummy window does not model a usable desktop. Set the
	# tested physical width before constructing the UI on both display paths.
	root.size=Vector2i(900,600) if "--narrow" in OS.get_cmdline_user_args() else Vector2i(1280,800)
	if not verify(farm.set_casino_wallet(10125,0),"fixture with optional membership 2"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0,7.60)) and visit._target()=="entrance","walk from parked car to the entrance"):return false
	await invoke_world()
	if not verify(visit.floor_index==1,"first-person walks into original lobby"):return false
	for stop: Vector2 in [Vector2(0,6.4),Vector2(-4.8,4.45),Vector2(-8.81,2.91)]:
		if not verify(await leg(stop),"walk the real first-floor cashier route (%s)"%stop):return false
	var clerk:=visit.set_piece.get_node("CasinoStaff/CrewCashier") as Node3D
	var task: Node=clerk.get_node("RoleMotion")
	var folio:=clerk.get_node("WorkProp_cashier") as MeshInstance3D
	var camera:=visit.view as Camera3D
	var crown:=clerk.find_child("MotionCrown",true,false) as Node3D
	if not verify(visit._target()=="cashier" and camera.current,"original front desk remains the reachable interaction"):return false
	camera.look_at(crown.to_global(Vector3(.0,.16,.33)),Vector3.UP)
	var camera_pose:=camera.global_transform
	var clerk_pose:=clerk.global_transform
	await settle()
	if not await wardrobe_pixels(clerk,camera,visit.room):return false
	if not await visible_pixels([folio],"open ledger above the physical desk",camera,visit.room):return false
	await record_frame("02_cashier_approach",true)
	await invoke_world()
	if not verify(visit.screen.is_open() and task._service_kind=="" and camera.global_position.is_equal_approx(camera_pose.origin),
			"opening the front desk moves neither the visitor eye nor service state"):return false
	if not verify(visit.screen._veil.color.a<.15,"front desk leaves the physical room undimmed"):return false
	var target_uv:=camera.unproject_position(crown.to_global(Vector3(0,.16,.33)))/Vector2(visit.room.size)
	var face_point:=target_uv*root.get_visible_rect().size
	var control:=visit.screen._card as Control
	var in_card:=control.get_global_transform_with_canvas().affine_inverse()*face_point
	print("CASHIER_DOCK_PROJECTION window=",root.size," room=",visit.room.size," root=",root.get_visible_rect(),
		" face=",face_point," face_uv=",target_uv," card=",control.get_global_rect()," local=",in_card,
		" physical_frame_changed=",not camera.global_transform.basis.is_equal_approx(camera_pose.basis))
	if not verify(not Rect2(Vector2.ZERO,control.size).has_point(in_card),"front-desk dock does not cover the clerk's face"):return false
	var rejected:=visit.screen.find_child("CasinoMembership3",true,false) as Button
	var accepted:=visit.screen.find_child("CasinoMembership2",true,false) as Button
	if not verify(rejected!=null and accepted!=null and rejected.disabled and not accepted.disabled,
			"Gold card stays disabled below its funds threshold; Jade is available"):return false
	if not verify(await mouse_on(rejected) and task._service_kind=="" and farm.casino_membership_tier==1,
			"no physical handover on a locked member option"):return false
	# Hold only the uniquely-named pending path of this test slot. The real
	# atomic save must fail, without a positive gesture or a changed receipt.
	var pending: String=farm.save_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
	var farm_file: String=farm.save_dir.path_join("farm.json")
	var on_disk:=FileAccess.get_file_as_string(farm_file)
	if not verify(DirAccess.make_dir_absolute(pending)==OK,"force real atomic save failure inside the isolated slot"):return false
	var possible:=await mouse_on(accepted)
	var intact: bool=farm.casino_membership_tier==1 and task._service_kind=="" and FileAccess.get_file_as_string(farm_file)==on_disk
	var released:=DirAccess.remove_absolute(pending)==OK
	if not verify(possible and intact and released,"failed save produces no handover nor membership and keeps the authoritative file"):return false
	if not verify(await mouse_on(accepted) and farm.casino_membership_tier==2 and task._service_kind=="membership",
			"actual UI issuance persists the card then triggers the world handover"):return false
	task.set_process(false)
	task.advance_pose(.45)
	clerk.get_parent()._process(0.)
	if not verify(clerk.global_transform.is_equal_approx(clerk_pose) and folio.global_position.y>1.16 and folio.global_position.y<1.78,
			"book sits above countertop below hatch and the clerk stays planted"):return false
	await record_frame("02_cashier_handover",true)
	task.advance_pose(2.0)
	task.set_process(true)
	if not verify(task._service_kind=="" and farm.coins==10_125 and farm.casino_chips==0,
			"handover settles and membership never charges the wallet"):return false
	var buy:=visit.screen.find_child("CasinoBuyChips",true,false) as Button
	if not verify(await mouse_on(buy) and farm.coins==10_124 and farm.casino_chips==1 and task._service_kind=="buy",
			"actual chip exchange updates wallet once and shows the same staffed station"):return false
	var redeem:=visit.screen.find_child("CasinoRedeemChips",true,false) as Button
	if not verify(await mouse_on(redeem) and farm.coins==10_125 and farm.casino_chips==0 and task._service_kind=="redeem",
			"chip redemption restores the synthetic balance and shows the counter gesture"):return false
	visit.handle_input(key_down(KEY_ESCAPE))
	return verify(not visit.screen.is_open() and visit._target()=="cashier" and camera.global_transform.is_equal_approx(camera_pose),
		"Escape restores the original view, keeping the visitor at the same booth")
