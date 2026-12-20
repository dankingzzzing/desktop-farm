extends "res://tests/casino_staff_lift.gd"
## Real 1P public route, isolated empty save. Freeze only the presentation clock to
## sample a sub-second blink; test its projected contribution independently of the
## body movement by rendering the same frame with/without the face mesh weights.

func _initialize() -> void:
	print("K30_FACE_PID ",OS.get_process_id())
	create_timer(135.).timeout.connect(func():quit(90))
	call_deferred("_run")

func expose() -> Image:
	for _i in 3:await RenderingServer.frame_post_draw
	return visit.room.get_texture().get_image()

func measure(crest:MeshInstance3D,center:Vector3,tag:String) -> bool:
	if DisplayServer.get_name()=="headless":return true
	var cam:Camera3D=visit.view
	var pos:=cam.unproject_position(crest.to_global(center))
	var edges:=Rect2(pos,Vector2.ZERO)
	for x in [-.15,.15]:
		for y in [-.063,.063]:
			edges=edges.expand(cam.unproject_position(crest.to_global(center+Vector3(x,y,0))))
	var box:=Rect2i(edges.grow(2)).intersection(Rect2i(Vector2i.ZERO,visit.room.size))
	var weights:=[crest.get_blend_shape_value(0),crest.get_blend_shape_value(1),crest.get_blend_shape_value(2)]
	var prev:=paused
	paused=true
	var a:=await expose()
	for i in 3:crest.set_blend_shape_value(i,0.)
	var b:=await expose()
	for i in 3:crest.set_blend_shape_value(i,weights[i])
	var c:=await expose()
	paused=prev
	var changed:=0
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			var ac:=a.get_pixel(x,y)
			var bc:=b.get_pixel(x,y)
			var cc:=c.get_pixel(x,y)
			var impact:=maxf(absf(ac.r-bc.r),maxf(absf(ac.g-bc.g),absf(ac.b-bc.b)))
			var drift:=maxf(absf(ac.r-cc.r),maxf(absf(ac.g-cc.g),absf(ac.b-cc.b)))
			if impact>.045 and drift<impact*.35:changed+=1
	print("K30_FACE_PIXELS ",tag," stable=",changed," center=",pos," crop=",box," size=",visit.room.size)
	if "--shots" in OS.get_cmdline_user_args():
		verify(a.save_png(farm.save_dir.path_join(tag+".png"))==OK,"visible production face photo: "+tag)
		verify(b.save_png(farm.save_dir.path_join(tag+"-neutral.png"))==OK,"same pose neutral comparator: "+tag)
	return verify(changed>=8,"on-screen facial contribution in natural room light: "+tag)

func read_floor(n:int) -> bool:
	if n>1 and not await from_lift_through_foyer():return false
	if not await leg(Vector2(0,11.9)) or not await leg(Vector2(0,6.4)):return false
	var station:="cashier" if n==1 else "table"
	if n==1:
		if not await leg(Vector2(-4.8,4.45)) or not await leg(Vector2(-8.74,2.86)):return false
	elif not await leg(Vector2(0,2.45)):return false
	var cast:=visit.set_piece.get_node("CasinoStaff") as Node3D
	var firsts:=[]
	for worker in cast.get_children():
		var anim:Node=worker.get_node("RoleMotion")
		var f:=anim.get("_face") as MeshInstance3D
		if not verify(f!=null and f.get_blend_shape_count()==3 and f.mesh.get_surface_count()==1,"one original crest and three poses: "+str(anim._role)):return false
		if not verify(f.mesh.get_blend_shape_name(0)=="LidClose" and f.mesh.get_blend_shape_name(2)=="Acknowledge","correct eye shapes"):return false
		anim.set_motion_enabled(false)
		if not verify(f.get_blend_shape_value(0)==0 and f.get_blend_shape_value(1)==0 and f.get_blend_shape_value(2)==0,"disabled restores K29 neutral eyes: "+str(anim._role)):return false
		anim.set_motion_enabled(true);anim.set_process(false)
		firsts.append(fposmod(float(anim._face_seed%41)*.137,float(anim._period)))
	if not verify(firsts[0]!=firsts[1] and firsts[1]!=firsts[2],"different blink times within the floor"):return false
	var actor:=cast.get_node("CrewCashier" if n==1 else "CrewCardDealer" if n==2 else "CrewCroupier") as Node3D
	var motion:Node=actor.get_node("RoleMotion")
	var crest:MeshInstance3D=motion._face
	var center:Vector3=[Vector3(.011,.148,.364),Vector3(-.015,.494,.359),Vector3(-.076,.007,.248)][n-1]
	visit.view.look_at(crest.to_global(center),Vector3.UP)
	var period:=float(motion._period)
	var before:=actor.transform
	# Find a fully held object-facing glance without inventing a standalone
	# input or detaching the crown. Use its actual clock and seeded profile.
	for i in 60:
		motion._clock=(float(i)/60.)*period
		motion.advance_pose(0.)
		if crest.get_blend_shape_value(1)>.99:break
	cast._process(0.)
	if not verify(crest.get_blend_shape_value(1)>.99,"work clock releases then holds object-facing glance"):return false
	if not await measure(crest,center,"face-f%d-work"%n):return false
	motion._clock=fposmod(.069-float(motion._face_seed%41)*.137,period)
	motion.advance_pose(0.)
	cast._process(0.)
	if not verify(crest.get_blend_shape_value(0)>.99,"actual work clock samples closed lids, floor "+str(n)):return false
	if not await measure(crest,center,"face-f%d-blink"%n):return false
	motion.advance_pose(.16)
	if not verify(crest.get_blend_shape_value(0)<.001,"blink opens again promptly"):return false
	if not verify(visit._target()==station,"actually reached assigned public station"):return false
	await invoke_world()
	if not verify(visit.screen.is_open() and motion._cue_age>=0.,"actual station acknowledged through E, not a wager"):return false
	motion.advance_pose(.74);cast._process(0.)
	if not verify(crest.get_blend_shape_value(2)>.99 and is_equal_approx(crest.get_blend_shape_value(1),0.),"NPC releases work glance to acknowledge visitor"):return false
	if not await measure(crest,center,"face-f%d-ack"%n):return false
	visit.handle_input(key_down(KEY_ESCAPE));await settle()
	motion.advance_pose(.8)
	if not verify(crest.get_blend_shape_value(2)<.001 and actor.transform.is_equal_approx(before),"welcome releases without moving the actor"):return false
	if n==1 and not await leg(Vector2(-4.8,4.45)):return false
	return await leg(Vector2(0,6.4))

func test_tour() -> bool:
	farm.casino_membership_tier=3
	if not verify(farm.set_casino_wallet(100500,0),"empty isolated wallet fixture"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit);visit.handle_input(key_down(KEY_ENTER));visit.set_physics_process(false)
	if not await leg(Vector2(0,7.60)):return false
	await invoke_world()
	for n in [1,2,3]:
		if not await read_floor(n):return false
		if n<3:
			if not await leg(Vector2(0,11.9)) or not await leg(EYE_STOP) or not await face(n+1):return false
			await invoke_world()
			if not verify(await await_floor(n+1),"physical lift advances to next floor"):return false
	return verify(farm.coins==100500 and farm.casino_chips==0 and visit.screen._history.is_empty(),"no money, play, or round touched while watching faces")
