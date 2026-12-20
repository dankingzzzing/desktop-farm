extends "res://tests/casino_staff_lift.gd"
## Walk to the cashier, use the shipping camera, freeze one actual pose, then
## isolate the reading lamp from all other illumination. Do not make a wager.
func test_tour() -> bool:
	var baseline := "--k28-baseline" in OS.get_cmdline_user_args()
	farm.muted = true
	visit = load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0,7.60)) and visit._target()=="entrance","walk from car to the actual entrance"):return false
	await invoke_world()
	for point: Vector2 in [Vector2(0,6.4),Vector2(-4.8,4.45),Vector2(-8.81,2.91)]:
		if not verify(await leg(point),"walk to the cashier via "+str(point)):return false
		if point.is_equal_approx(Vector2(-4.8,4.45)):
			var approach_eye := visit.view as Camera3D
			var old_basis := approach_eye.global_basis
			approach_eye.look_at(Vector3(-8.88,1.55,1.44),Vector3.UP)
			await record_frame("k29_cashier_approach",true)
			approach_eye.global_basis=old_basis
	var level: Node3D = visit.set_piece
	var clerk: Node3D = level.get_node("CasinoStaff/CrewCashier")
	var reading := level.get_node_or_null("RetroArcadeFloor1/CashierReadingKey") as SpotLight3D
	var peg := level.get_node_or_null("PegCanopyTaskLight") as SpotLight3D
	if not verify(visit._target()=="cashier" and peg!=null and peg.light_energy>0.,"front desk and dedicated peg task light survive"):return false
	if baseline:
		if not verify(reading==null and level.has_node("RetroArcadeFloor1/CabinetKey"),"K28 comparison build"):return false
	elif not verify(reading!=null and not reading.shadow_enabled and reading.spot_range<3.0 and not level.has_node("RetroArcadeFloor1/CabinetKey"),"one repurposed, short non-shadowing light"):return false
	var eye := visit.view as Camera3D
	var crown := clerk.find_child("MotionCrown",true,false) as Node3D
	var folio := clerk.get_node("WorkProp_cashier") as MeshInstance3D
	clerk.get_node("RoleMotion").set_motion_enabled(false)
	clerk.get_parent()._process(0.)
	eye.look_at(crown.to_global(Vector3(0.,.16,.33)),Vector3.UP)
	await settle()
	if not verify(eye.current and not eye.is_position_behind(folio.global_position),"real book visible in standing player's camera"):return false
	var wallet := Vector2i(farm.coins,farm.casino_chips)
	await record_frame("k29_cashier_standing",true)
	if not baseline and DisplayServer.get_name()!="headless":
		var was_paused := paused
		paused = true
		# Mask out all pixels not truly occupied by the worker in this view.
		var lit: Image = await _frame()
		var work_arm := clerk.get_node("MotionLeft") as Node3D
		work_arm.visible=false
		var without_grip: Image = await _frame()
		work_arm.visible=true
		# The printed leaves tilt separately in PropKit.cashier_ledger.
		# Hiding the wrist must not reveal previously covered print in the
		# inner page (outside edges are deliberately available for gripping).
		for sign_x: float in [-1.,1.]:
			var angle := Basis(Vector3.RIGHT,deg_to_rad(44.))
			var leaf := angle*Basis(Vector3.FORWARD,-sign_x*.11)
			var origin := Vector3(0,.045,.022)+angle*Vector3(sign_x*.067,0,0)
			var poly := PackedVector2Array()
			for uv: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				var page := origin+leaf*Vector3(uv.x*.055,.013,uv.y*.070)
				poly.append(eye.unproject_position(folio.to_global(page)))
			var bounds := Rect2(poly[0],Vector2.ZERO)
			for point:Vector2 in poly:bounds=bounds.expand(point)
			var region := Rect2i(bounds.grow(1.)).intersection(Rect2i(Vector2i.ZERO,lit.get_size()))
			var masked := 0
			var intrusions := 0
			for y in range(region.position.y,region.end.y):
				for x in range(region.position.x,region.end.x):
					if not Geometry2D.is_point_in_polygon(Vector2(x+.5,y+.5),poly):continue
					masked+=1
					if absf(lit.get_pixel(x,y).get_luminance()-without_grip.get_pixel(x,y).get_luminance())>.025:intrusions+=1
			print("K29_LEDGER_PAGE side=",sign_x," print_pixels=",masked," hand_intrusion_pixels=",intrusions)
			if not verify(masked>=64 and intrusions<=4,"no visible fingertip protrudes through inset page "+str(sign_x)):
				paused=was_paused
				return false
		clerk.visible=false
		var background: Image = await _frame()
		clerk.visible=true
		reading.visible=false
		var unlit: Image = await _frame()
		reading.visible=true
		var again: Image = await _frame()
		paused = was_paused
		var points: Array[Vector2] = [eye.unproject_position(crown.to_global(Vector3(0.,.13,.33))),eye.unproject_position(folio.global_position)]
		for i in points.size():
			var center := Vector2i(points[i])
			var rect := Rect2i(center-Vector2i(34,24),Vector2i(68,48)).intersection(Rect2i(Vector2i.ZERO,lit.get_size()))
			var amount := 0
			var gain := 0.
			for y in range(rect.position.y,rect.end.y):
				for x in range(rect.position.x,rect.end.x):
					var a := lit.get_pixel(x,y).get_luminance()
					var b := background.get_pixel(x,y).get_luminance()
					var c := unlit.get_pixel(x,y).get_luminance()
					var d := again.get_pixel(x,y).get_luminance()
					if absf(a-b)>.05 and absf(a-d)<.009:
						amount+=1
						gain+=a-c
			var mean := gain/maxf(1.,float(amount))
			print("K29_READING_LIGHT ",["face","ledger"][i]," eligible_pixels=",amount," mean_luma_delta=",snappedf(mean,.0001)," center=",center)
			if not verify(amount>=60 and mean>.012,"desk lamp makes a measured local difference on "+["face","ledger"][i]):return false
	return verify(Vector2i(farm.coins,farm.casino_chips)==wallet and not visit.screen.is_open(),"inspection never starts a table or changes money")

func _frame() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return visit.room.get_texture().get_image()
