extends "res://tests/casino_fitout_walk.gd"
## Runs in an explicitly empty private fixture. Walks the shipping capsule; uses the
## production input methods and viewport mouse events, never emits a floor action.
const CAST := [
	["CrewDiceDealer","CrewCashier","CrewMechanic"],
	["CrewCardDealer","CrewTeaServer","CrewUsher"],
	["CrewCroupier","CrewSteward","CrewCurator"]
]
const ROLES := [
	["dice_dealer","cashier","mechanic"],["card_dealer","tea_server","usher"],["croupier","steward","curator"]
]
const EYE_STOP := Vector2(9.75,9.65)
const TWO := "CasinoLiftFloor2"

func _initialize() -> void:
	print("CASINO_STAFF_LIFT_PID ",OS.get_process_id())
	create_timer(235.).timeout.connect(func():quit(90))
	call_deferred("_run")

func settle() -> void:
	await process_frame
	await process_frame

func record_frame(id: String,overlay:=false) -> void:
	if not "--shots" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return
	await settle()
	await RenderingServer.frame_post_draw
	var img: Image=root.get_texture().get_image() if overlay else visit.room.get_texture().get_image()
	var ok:=img!=null and not img.is_empty() and img.get_width()>=400 and img.get_height()>=240
	if ok:
		var darkest:=1.
		var brightest:=0.
		for y in range(2,18):
			for x in range(2,31):
				var value:=img.get_pixel(img.get_width()*x/32,img.get_height()*y/20).get_luminance()
				darkest=minf(darkest,value)
				brightest=maxf(brightest,value)
		ok=brightest-darkest>.15
	verify(ok and img.save_png(farm.save_dir.path_join(id+".png"))==OK,"content in actual viewport: "+id)

func key_down(code: Key) -> InputEventKey:
	var ev:=InputEventKey.new()
	ev.pressed=true
	ev.keycode=code
	ev.physical_keycode=code
	return ev

func mouse_on(control: Button) -> bool:
	if control==null or not control.is_visible_in_tree():return false
	var scroll:=visit.screen.find_child("CasinoDialogScroll",true,false) as ScrollContainer
	if scroll and scroll.is_ancestor_of(control):
		scroll.ensure_control_visible(control)
		await settle()
	var p:=control.get_global_transform_with_canvas()*(control.size*.5)
	if not root.get_visible_rect().has_point(p):return false
	var move:=InputEventMouseMotion.new()
	move.position=p
	move.global_position=p
	root.push_input(move,true)
	for pressed in [true,false]:
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=p
		click.global_position=p
		click.pressed=pressed
		root.push_input(click,true)
		await process_frame
	return true

func invoke_world(click:=false) -> void:
	if DisplayServer.get_name()=="headless":
		# A headless DisplayServer cannot capture the mouse. Dispatch the same
		# camera ray and proximity branch here; native tests exercise E and left-click.
		var aimed:int=visit._looked_lift_floor()
		if aimed>0:visit._press_lift_button(aimed)
		else:visit._interact(visit._target())
	else:
		visit._capture(true)
		if click:
			var press:=InputEventMouseButton.new()
			press.button_index=MOUSE_BUTTON_LEFT
			press.pressed=true
			visit.handle_input(press)
		else:visit.handle_input(key_down(KEY_E))
	await settle()

func button(level:int) -> Button:
	return visit.screen.find_child("CasinoLiftFloor%d"%level,true,false) as Button

func button_ok(level:int,wanted:String,disabled:bool) -> bool:
	var b:=button(level)
	if b==null or not b.is_visible_in_tree() or b.disabled!=disabled:return false
	var state:=b.find_child("LiftState",true,false) as Label
	return state!=null and state.text==wanted and (b.focus_mode!=Control.FOCUS_NONE or disabled)

func visible_mesh_under(where:Node) -> bool:
	for child in where.find_children("*","MeshInstance3D",true,false):
		var part:=child as MeshInstance3D
		if part.mesh!=null and part.is_visible_in_tree() and part.mesh.get_surface_count()>0:return true
	return false

const LEFT_HAND_DUTIES := ["cashier","tea_server","usher","steward"]
const SPECIES := ["root_sack","velvet_pod","void_conch"]
const BODY_SURFACES := ["FurrowedStock","VelvetRhizome","HewnAnchor"]

# A node may be "visible" yet be buried inside a creature or behind a rail.
# At the visitor's real eye, compare A/B/A frames toggling only that worker's
# wardrobe, with gameplay paused. Count stable changed pixels inside the
# projected costume boxes, not animated lights elsewhere in the room.
func wardrobe_pixels(actor: Node3D, camera: Camera3D, target: SubViewport) -> bool:
	var role := str(actor.get_meta("role"))
	var parts: Array[MeshInstance3D] = []
	for prefix in ["WorkAttire_","CrownSignature_"]:
		var part := actor.find_child(prefix+role,true,false) as MeshInstance3D
		if part==null or not part.is_visible_in_tree() or part.mesh==null:
			return verify(false,"missing visible signature on "+role)
		parts.append(part)
	return await visible_pixels(parts,role+" wardrobe",camera,target)

func visible_pixels(parts: Array[MeshInstance3D], tag: String, camera: Camera3D, target: SubViewport) -> bool:
	var bounds := Rect2()
	var has_point := false
	for part in parts:
		var box := part.get_aabb()
		for i in 8:
			var at := part.to_global(box.get_endpoint(i))
			if camera.is_position_behind(at):continue
			var uv := camera.unproject_position(at)
			if not has_point:bounds = Rect2(uv,Vector2.ZERO);has_point=true
			else:bounds = bounds.expand(uv)
	if not verify(has_point and bounds.has_area() and bounds.intersects(Rect2(Vector2.ZERO,Vector2(target.size))),tag+" projects into first-person view"):return false
	if DisplayServer.get_name()=="headless":return true
	var was_paused:=paused
	paused=true
	await RenderingServer.frame_post_draw
	var before: Image=target.get_texture().get_image()
	for part in parts:part.visible=false
	await RenderingServer.frame_post_draw
	var hidden: Image=target.get_texture().get_image()
	for part in parts:part.visible=true
	await RenderingServer.frame_post_draw
	var restored: Image=target.get_texture().get_image()
	paused=was_paused
	if before==null or hidden==null or restored==null or before.get_size()!=target.size or hidden.get_size()!=target.size or restored.get_size()!=target.size:
		return verify(false,tag+" viewport readback")
	var crop:=Rect2i(bounds.grow(2).intersection(Rect2(Vector2.ZERO,Vector2(target.size))))
	var changed:=0
	for y in range(crop.position.y,crop.end.y):
		for x in range(crop.position.x,crop.end.x):
			var a:=before.get_pixel(x,y)
			var b:=hidden.get_pixel(x,y)
			var c:=restored.get_pixel(x,y)
			var ab:=maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))
			var ac:=maxf(absf(a.r-c.r),maxf(absf(a.g-c.g),absf(a.b-c.b)))
			if ab>.045 and ac<ab*.35:changed+=1
	var coverage:=float(changed)/maxf(1.,float(crop.get_area()))
	print("CASINO_STAFF_SURFACE ",tag," visible_changed_pixels=",changed," silhouette_fill=",snappedf(coverage,.001)," viewport=",target.size)
	if not tag.ends_with("wardrobe"):
		if not verify(coverage>.10,tag+" readable above the minimum share of its projected model bounds"):return false
	return verify(changed>=12,tag+" changes the actual image and is not inside another mesh")

func cast_and_motion(level:int) -> bool:
	var staff: Node=visit.set_piece.get_node_or_null("CasinoStaff")
	if not verify(staff!=null,"F%d staff cast exists in the actual room"%level):return false
	if not verify(staff.get_child_count()==3,"F%d exactly three station staff"%level):return false
	for i in 3:
		var role:=str(ROLES[level-1][i])
		var actor:=staff.get_node_or_null(str(CAST[level-1][i])) as Node3D
		if not verify(actor!=null and actor.get_meta("role","")==role and actor.is_visible_in_tree(),"named working role "+str(CAST[level-1][i])):return false
		var attire:=actor.find_child("WorkAttire_"+role,true,false) as MeshInstance3D
		var signature:=actor.find_child("CrownSignature_"+role,true,false) as MeshInstance3D
		if not verify(attire!=null and signature!=null and visible_mesh_under(actor.get_node("MotionBody")) and attire.mesh!=null and signature.mesh!=null and attire.mesh.get_surface_count()>0 and signature.mesh.get_surface_count()>0 and attire.is_visible_in_tree() and signature.is_visible_in_tree() and attire.get_parent().name==&"MotionBody" and signature.get_parent().name==&"MotionCrown","visible duty wardrobe and species signature are part of the actual rig: "+role):return false
		var motion:=actor.get_node_or_null("RoleMotion")
		var body:=actor.get_node_or_null("MotionBody") as Node3D
		var crown:=actor.find_child("MotionCrown",true,false) as Node3D
		var left:=actor.get_node_or_null("MotionLeft") as Node3D
		var right:=actor.get_node_or_null("MotionRight") as Node3D
		var arm:=left if role in LEFT_HAND_DUTIES else right
		var grip:=actor.find_child("WorkGripSocket",true,false) as Node3D
		var tool:=actor.get_node_or_null("WorkProp_"+role) as MeshInstance3D
		var surface:=actor.find_child(str(BODY_SURFACES[level-1]),true,false) as MeshInstance3D
		if not verify(actor.get_node_or_null("Performer")==null and actor.find_children("*","Skeleton3D",true,false).is_empty(),"organic scene has no reused humanoid rig: "+actor.name):return false
		if not verify(motion!=null and motion.has_method("advance_pose") and motion.has_method("cue") and body!=null and crown!=null and body.is_ancestor_of(crown) and left!=null and right!=null and grip!=null and arm.is_ancestor_of(grip) and visible_mesh_under(body) and visible_mesh_under(crown) and visible_mesh_under(left) and visible_mesh_under(right),"nonhuman meshes, articulated limbs and role-specific grip: "+actor.name):return false
		if not verify(actor.get_meta("species","")==SPECIES[level-1] and surface!=null and surface.mesh!=null and surface.is_visible_in_tree() and tool!=null and tool.mesh!=null and tool.is_visible_in_tree(),"distinct authored species surface and actual work prop: "+actor.name):return false
		motion.advance_pose(0.)
		staff._process(0.)
		var grip_offset:=tool.position-actor.to_local(grip.global_position)
		var baseline:=arm.quaternion
		var where:=actor.global_transform
		var arm_origin:=arm.position
		var initial_grip:=grip.global_position
		var arm_peak:=0.
		var grip_peak:=0.
		var planted:=true
		motion.cue()
		for step in 264:
			motion.advance_pose(1./30.)
			staff._process(0.)
			planted=planted and actor.global_transform.is_equal_approx(where) and arm.position.is_equal_approx(arm_origin) and (tool.position-actor.to_local(grip.global_position)).is_equal_approx(grip_offset)
			arm_peak=maxf(arm_peak,baseline.angle_to(arm.quaternion))
			grip_peak=maxf(grip_peak,initial_grip.distance_to(grip.global_position))
		var calm:=role=="tea_server"
		if not verify(planted and arm_peak>(.009 if calm else .03) and grip_peak>(.0015 if calm else .010),"grip follows visible limb motion at a fixed station: %s (%.3f rad / %.3f m)"%[actor.name,arm_peak,grip_peak]):return false
	return true

func look_at_crown(actor: Node3D) -> void:
	var crown:=actor.find_child("MotionCrown",true,false) as Node3D
	# Aim at the seam between crown and torso so both expression and prop read.
	visit.view.look_at(crown.global_position-Vector3.UP*.15,Vector3.UP)

func photo_guests(level:int) -> bool:
	var crew: Node3D=visit.set_piece.get_node_or_null("CasinoGuests")
	if not verify(crew!=null and crew.is_visible_in_tree(),"F%d new visitors actually attached to the room"%level):return false
	var expected: Array = [["arcade_helper","bench_visitor"],["coatroom_attendant","salon_visitor"],["lounge_attendant","window_visitor"]][level-1]
	var pair:Array[Node3D]=[]
	var sets:Array=[]
	for id in ["JuniorAttendant","HouseGuest"]:
		var actor:=crew.get_node_or_null(id) as Node3D
		if not verify(actor!=null and actor.is_visible_in_tree() and actor.get_world_3d()==visit.view.get_world_3d(),"F%d real 3D %s"%[level,id]):return false
		var footprint:=actor.find_child("OffAisleFootprint",false,false) as StaticBody3D
		if not verify(actor.get_meta("guest_role","")==expected[pair.size()] and footprint!=null and not footprint.find_children("*","CollisionShape3D",false,false).is_empty() and actor.find_children("*","Label3D",true,false).is_empty(),"F%d %s has assigned role, planted footprint and no floating sign"%[level,id]):return false
		var meshes:Array[MeshInstance3D]=[]
		for part: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
			if part.mesh!=null and part.is_visible_in_tree() and part.mesh.get_surface_count()>0:meshes.append(part)
		if not verify(not meshes.is_empty(),"F%d %s has actual model surfaces"%[level,id]):return false
		pair.append(actor)
		sets.append(meshes)
	var at:Vector3=(pair[0].global_position+pair[1].global_position)*.5
	var walk:Array[Vector2]=[]
	# All stations are seen from the public side of their own installation.
	# Move the real capsule, never warp the eye into decorative space.
	match level:
		1: walk=[Vector2(0.,8.85), Vector2(at.x+.09,8.85), Vector2(at.x+.13,at.z+2.65)]
		2: walk=[Vector2(3.22,4.89), Vector2(4.22,2.30),Vector2(at.x,at.z-2.32)]
		3: walk=[Vector2(-5.15,3.17),Vector2(-7.87,-.46),Vector2(-7.92,-6.4),Vector2(at.x+.10,at.z+2.84)]
	for stop in walk:
		if not verify(await leg(stop),"F%d public guest route (%.2f,%.2f)"%[level,stop.x,stop.y]):return false
	visit.view.look_at(at+Vector3.UP*.51,Vector3.UP)
	await settle()
	for i in pair.size():
		if not await visible_pixels(sets[i], "F%d %s"%[level,pair[i].name],visit.view,visit.room):return false
	await record_frame("guest_floor%d"%level)
	walk.reverse()
	for j in range(1,walk.size()):
		if not await leg(walk[j]):return false
	return verify(await leg(Vector2(0.,6.4)),"F%d returns to the aisle from visitor recess"%level)

func photo_station(level:int) -> bool:
	if level>1 and not verify(await from_lift_through_foyer(),"F%d walks the public cross-corridor from the lift"%level):return false
	if not verify(await leg(Vector2(0.,6.4)),"F%d walks in from lift without NPC blocking"%level):return false
	if not await photo_guests(level):return false
	var point:Vector2
	var hero:String
	match level:
		1:
			if not await leg(Vector2(-4.8,4.45)):return false
			point=Vector2(-8.74,2.86);hero="CrewCashier"
		2:
			point=Vector2(-2.65,6.35);hero="CrewUsher"
		_:
			if not await leg(Vector2(-4.75,2.96)):return false
			point=Vector2(-5.57,-2.79);hero="CrewCurator"
	if not verify(await leg(point),"F%d reachable visitor photo station"%level):return false
	var actor:=visit.set_piece.get_node("CasinoStaff/"+hero) as Node3D
	look_at_crown(actor)
	await settle()
	if not await wardrobe_pixels(actor,visit.view,visit.room):return false
	await record_frame("staff_floor%d"%level)
	if level==1:
		if not await leg(Vector2(-4.8,4.45)):return false
	elif level==3:
		if not await leg(Vector2(-4.75,2.96)):return false
	if not verify(await leg(Vector2(0.,6.4)) and await leg(Vector2(0.,2.45)) and visit._target()=="table","F%d real public route to staffed table"%level):return false
	var dealer:=visit.set_piece.get_node("CasinoStaff/"+str(CAST[level-1][0])) as Node3D
	look_at_crown(dealer)
	var cast_node: Node=visit.set_piece.get_node("CasinoStaff")
	# Stage the same role gesture raised by the real table interaction, with the
	# room visible rather than covered by the transaction sheet.
	if not verify(cast_node.cue_for("table"),"F%d shop interaction routes to the actual dealer"%level):return false
	for step in 15:await process_frame
	if not await wardrobe_pixels(dealer,visit.view,visit.room):return false
	await record_frame("dealer_floor%d"%level)
	await invoke_world()
	if not verify(visit.screen.is_open() and visit._table_target=="table","F%d open table for viewing without a wager"%level):return false
	await record_frame("arrival_table_floor%d"%level,true)
	visit.handle_input(key_down(KEY_ESCAPE))
	if not await leg(Vector2(0.,12.)):return false
	return verify(await leg(EYE_STOP) and visit._target()=="lift","F%d real route to lift faceplate"%level)

func face(level:int) -> bool:
	var hit:=visit.set_piece.get_node_or_null("LiftControl/LiftButton%d"%level) as Area3D
	if hit==null:return false
	visit.view.look_at(hit.global_position,Vector3.UP)
	await physics_frame
	return visit._looked_lift_floor()==level

func open_bank() -> bool:
	# Look at the door, not at a numbered key: E opens the accessible full panel.
	visit.view.look_at(Vector3(9.,1.5,7.66),Vector3.UP)
	await physics_frame
	if visit._looked_lift_floor()>0:return false
	await invoke_world()
	return visit.screen.is_open() and visit.screen.find_child("CasinoLiftReadout",true,false)!=null

func lift_landing(level:int) -> bool:
	await physics_frame
	var p: Vector3 = visit.body.global_position
	var body_shape:=visit.body.get_child(0) as CollisionShape3D
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=body_shape.shape
	query.transform=body_shape.global_transform
	query.exclude=[visit.body.get_rid()]
	query.collision_mask=1
	var room_state: PhysicsDirectSpaceState3D = visit.body.get_world_3d().direct_space_state
	var forward: Vector3 = -visit.view.global_basis.z
	if not verify(visit.floor_index==level and p.x>8. and p.x<9. and p.z>9. and p.z<9.7 and visit._target()=="lift", "F%d arrives at the east lift, not the entrance"%level):return false
	var yaw:=deg_to_rad(68.) if level>1 else PI*.5
	var expected:=Vector3(-sin(yaw),0.,-cos(yaw))
	return verify(forward.dot(expected)>.999 and room_state.intersect_shape(query,1).is_empty(), "F%d exact exit heading with room for the actual capsule"%level)

func test_tour() -> bool:
	farm.casino_membership_tier=3 # The card cannot override the asset gate.
	if not verify(farm.set_casino_wallet(9990,10),"fixture starts exactly at second-floor threshold"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0.,7.60)) and visit._target()=="entrance","walk up to real entrance"):return false
	if not verify(await leg(Vector2(0.,1.28)) and visit._target()=="entrance",
		"walk through the actual exterior portal into the covered vestibule"):return false
	await invoke_world()
	if not verify(visit.floor_index==1 and absf(visit.body.position.x)<.06 and visit.body.position.z>12.8,"farm entrance still lands at public foyer"):return false
	for n in [1,2,3]:
		if not verify(visit.floor_index==n,"arrived in actual floor %d"%n):return false
		var billboards: Array =visit.set_piece.find_children("*","Label3D",true,false).filter(
			func(label: Label3D): return label.billboard!=BaseMaterial3D.BILLBOARD_DISABLED or label.fixed_size)
		if not verify(billboards.is_empty(),"F%d no floating place names in the actual room"%n):return false
		if n>1 and not await lift_landing(n):return false
		var shaft:=visit.set_piece.get_node_or_null("ArchitectureCollision/LiftServiceCore") as CollisionShape3D
		var slab:=shaft.shape as BoxShape3D if shaft else null
		if not verify(slab!=null and not shaft.disabled and slab.size.y>6.5 and shaft.position.x+slab.size.x*.5>=14.79,
			"F%d solid lift shaft connects to the east wall"%n):return false
		if n==1:
			visit.view.look_at(Vector3(7.80,1.60,7.70),Vector3.UP)
			await record_frame("lift_wayfinding")
		if not await cast_and_motion(n) or not await photo_station(n):return false
		for target in [1,2,3]:
			if not verify(await face(target),"F%d physically aims at button %d"%( [n,target] )):return false
		if n==1:
			await record_frame("lift_world")
			await invoke_world()
			if not verify(visit.floor_index==1 and not visit.screen.is_open() and visit._pending_floor==0,"physical key denial leaves the speaking guard visible, with no floor switch"):return false
			visit.set_physics_process(true)
			await physics_frame
			await physics_frame
			visit.set_physics_process(false)
			if not verify(await leg(EYE_STOP) and await open_bank() and button_ok(3,"未开放",true),"accessible picker explains locked floor separately from the physical guard"):return false
			visit.handle_input(key_down(KEY_ESCAPE))
			if not verify(await leg(EYE_STOP) and await face(1),"current-floor key reachable after the guard stops the visitor"):return false
			await invoke_world()
			if not verify(visit.floor_index==1 and Vector2(visit.body.position.x,visit.body.position.z).distance_to(EYE_STOP)<.15,"pressing 1F does not respawn current visitor"):return false
			if not verify(await open_bank(),"opens real elevator panel beside the physical numbers"):return false
			if not verify(button_ok(1,"本层",true) and button_ok(2,"可前往",false) and button_ok(3,"未开放",true),"panel distinguishes current, available and locked without color"):return false
			await record_frame("lift_panel",true)
			if not verify(await mouse_on(button(3)) and visit.screen.is_open() and visit.floor_index==1,"clicking disabled 3F keeps current room"):return false
			if not verify(await mouse_on(button(2)) and await await_floor(2) and not visit.screen.is_open(),"real viewport click on 2F transfers once"):return false
			if not verify(farm.coins==9990 and farm.casino_chips==10,"switching floors charges no coins or chips"):return false
			if not verify(farm.set_casino_wallet(99_999,1),"fixture reaches exactly the third-floor threshold"):return false
		elif n==2:
			await invoke_world(true)
			if not verify(await await_floor(3) and not visit.screen.is_open(),"3F physical button accepts qualified visitor"):return false
		else:
			if not verify(await open_bank(),"opens return panel on 3F"):return false
			if not verify(button_ok(1,"可前往",false) and button_ok(3,"本层",true),"downward and current states correct on 3F"):return false
			visit.handle_input(key_down(KEY_ESCAPE))
			if not verify(not visit.screen.is_open() and visit.floor_index==3,"Escape dismisses without moving floors"):return false
			if not verify(await open_bank(),"accessible panel can reopen"):return false
			var destination:=button(1)
			if destination==null:return false
			destination.grab_focus()
			await process_frame
			if not verify(root.gui_get_focus_owner()==destination,"keyboard focus reaches 1F"):return false
			var accept:=key_down(KEY_ENTER)
			root.push_input(accept,true)
			accept=accept.duplicate()
			accept.pressed=false
			root.push_input(accept,true)
			await settle()
			if not verify(visit.floor_index==1 and not visit.screen.is_open(),"keyboard Enter returns to 1F without a mouse"):return false
			if not await lift_landing(1):return false
	return verify(farm.coins==99_999 and farm.casino_chips==1 and visit.screen._history.is_empty(),"tour does not wager or change the wallet")

func _run() -> void:
	farm=root.get_node("Farm")
	if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
		quit(2)
		return
	if DisplayServer.get_name()!="headless":
		root.mode=Window.MODE_WINDOWED
		root.size=Vector2i(1280,800)
		await settle()
	var ok:=await test_tour()
	if not ok and failures==0:verify(false,"tour completed all stations")
	if is_instance_valid(visit):
		farm.muted=true
		await settle()
		visit._leave()
		visit=null
		var until:=Time.get_ticks_msec()+350
		while Time.get_ticks_msec()<until:
			await process_frame
			OS.delay_msec(4)
	print("CASINO_STAFF_LIFT_RESULT ",checks-failures,"/",checks," walked_metres=",snappedf(walked,.1))
	quit(0 if ok and failures==0 else 1)
