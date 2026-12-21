extends "res://tests/casino_staff_lift.gd"
## Walk the real camera to the two rooms sharing the CC0 Bunny; freeze the same
## authored Idle phase for a paired ear-on/ear-off/ear-on photograph & rig check.
const GUESTS := preload("res://scripts/casino_guests.gd")
var observed := {}

func _initialize() -> void:
	print("K32_EAR_PID ",OS.get_process_id())
	create_timer(135.).timeout.connect(func():quit(90))
	call_deferred("_run")

func capture_pose(sk:Skeleton3D) -> void:
	observed.clear()
	for i in sk.get_bone_count():
		observed[sk.get_bone_name(i)] = sk.get_bone_global_pose(i)

func sample(ear:GUESTS.ListeningEar) -> Dictionary:
	var sk:=ear.get_skeleton()
	ear.modification_processed.connect(capture_pose.bind(sk),CONNECT_ONE_SHOT)
	sk.advance(.016)
	await process_frame
	await process_frame
	return observed.duplicate()

func expose() -> Image:
	for i in 3:await RenderingServer.frame_post_draw
	return visit.room.get_texture().get_image()

func inspect_ear(level:int) -> bool:
	var cast:GUESTS=visit.set_piece.get_node("CasinoGuests")
	var ear:=cast._ear
	var actor:Node3D=cast.get_node("HouseGuest")
	if not verify(ear!=null and actor.is_ancestor_of(ear) and cast.find_children("GuestListeningEar","",true,false).size()==1,"only Bunny receives secondary ear motion F%d"%level):return false
	var sk:=ear.get_skeleton()
	var side:=String(sk.get_bone_name(ear.hinge)).right(1)
	var other:="L" if side=="R" else "R"
	var anchor:=actor.get_node("OffAisleFootprint") as Node3D
	var root_before:=actor.global_transform
	var hull_before:=anchor.global_transform
	var actor_anim:=actor.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	if not verify(actor_anim.is_playing() and actor_anim.current_animation=="Idle","original skinned Idle is playing"):return false
	cast.set_process(false)
	for a in cast.find_children("*","AnimationPlayer",true,false):
		a.speed_scale=0.
		a.seek(.27,true)
	cast._seconds=0.;cast.advance_attention(.01)
	var rest:=await sample(ear)
	cast.advance_attention(1.56 if level==1 else 1.57)
	if not verify(ear.lean>.22 and ear.drag>.035 and cast._looks[1].angles.length()<.001,"ear leads the head toward speaking partner F%d"%level):return false
	var peak:=await sample(ear)
	cast.advance_attention(2.55)
	# Head may still be completing its gesture here. Compare pinna alone in head space.
	var end:=await sample(ear)
	var tip:="Ear3."+side
	var apex:Vector3=(rest["Head"].affine_inverse()*rest[tip]).origin
	var apex_peak:Vector3=(peak["Head"].affine_inverse()*peak[tip]).origin
	var apex_end:Vector3=(end["Head"].affine_inverse()*end[tip]).origin
	var deflection:=sk.to_global(peak[tip].origin).distance_to(sk.to_global(rest[tip].origin))
	if not verify(deflection>.045 and deflection<.19 and apex.distance_to(apex_peak)>.001 and apex_end.distance_to(apex)<.0002,"actual ear-tip moves 4.5-19 cm and settles exactly F%d"%level):return false
	var toward:=cast.get_node("JuniorAttendant").global_position as Vector3
	toward-=actor.global_position;toward.y=0.
	var travel:=sk.to_global(peak[tip].origin)-sk.to_global(rest[tip].origin)
	if not verify(travel.dot(toward.normalized())>deflection*.55,"deforming ear reaches toward actual neighbouring bird"):return false
	for id in ["Head","Ear3."+other,"Foot.L","Foot.R","Body","Middle1.L"]:
		if not verify((rest[id] as Transform3D).is_equal_approx(peak[id]),"stationary "+id+" during lead-in"):return false
	if not verify(actor.global_transform.is_equal_approx(root_before) and anchor.global_transform.is_equal_approx(hull_before),"no shift in collision or pose origin"):return false
	cast._seconds=0.;cast.advance_attention(1.57)
	var at:Vector3=actor.global_position
	var walk:Array[Vector2]
	if level==1:
		walk=[Vector2(0,8.85),Vector2(at.x,9.93),Vector2(at.x-.45,at.z+1.46)]
	else:
		walk=[Vector2(3.22,4.89),Vector2(4.22,2.30),Vector2(at.x+.45,at.z-2.32),Vector2(at.x+.53,at.z-1.56)]
	for stop in walk:
		if not verify(await leg(stop),"public route F%d from aisle to rabbit"%level):return false
	var cam:Camera3D=visit.view
	cam.look_at(at+Vector3.UP*.90,Vector3.UP)
	await settle()
	if DisplayServer.get_name()!="headless":
		var pos:=cam.unproject_position(sk.to_global(rest[tip].origin))
		var size:=Vector2(visit.room.size)
		var box:=Rect2i(Rect2(pos-size*Vector2(.08,.10),size*Vector2(.16,.20)).intersection(Rect2(Vector2.ZERO,size)))
		# Keep normal skeleton/renderer ticks during readback; the gestures and
		# imported Idle phases alone are fixed. Freezing the tree freezes the skin.
		var on:=await expose()
		var a:=ear.lean
		var b:=ear.drag
		ear.lean=0.;ear.drag=0.;sk.advance(.016)
		var off:=await expose()
		ear.lean=a;ear.drag=b;sk.advance(.016)
		var again:=await expose()
		var pixels:=0
		for y in range(box.position.y,box.end.y):
			for x in range(box.position.x,box.end.x):
				var c:=on.get_pixel(x,y)
				var d:=off.get_pixel(x,y)
				var e:=again.get_pixel(x,y)
				var ab:=maxf(absf(c.r-d.r),maxf(absf(c.g-d.g),absf(c.b-d.b)))
				var ac:=maxf(absf(c.r-e.r),maxf(absf(c.g-e.g),absf(c.b-e.b)))
				if ab>.048 and ac<ab*.35:pixels+=1
		print("K32_EAR_PIXELS F",level," count=",pixels," tip_m=",deflection," box=",box," eye=",cam.global_position)
		if "--shots" in OS.get_cmdline_user_args():
			var out:=OS.get_environment("FARM_QA_IMAGE_DIR")
			if not verify(not out.is_empty() and on.save_png(out.path_join("ear-f%d-attend.png"%level))==OK and off.save_png(out.path_join("ear-f%d-neutral.png"%level))==OK,"paired real-camera frames F%d"%level):return false
		if not verify(pixels>=24,"stable visible ear pixels F%d"%level):return false
	walk.reverse()
	for j in range(1,walk.size()):
		if not await leg(walk[j]):return false
	return await leg(Vector2(0,6.4))

func test_tour() -> bool:
	farm.casino_membership_tier=3
	if not verify(farm.set_casino_wallet(100500,0),"isolated fixture wallet"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit);visit.handle_input(key_down(KEY_ENTER));visit.set_physics_process(false)
	if not await leg(Vector2(0,7.60)):return false
	await invoke_world()
	for level in [1,2]:
		if level==2 and not await from_lift_through_foyer():return false
		if not await leg(Vector2(0,6.4)) or not await inspect_ear(level):return false
		if not await leg(Vector2(0,11.9)) or not await leg(EYE_STOP) or not await face(level+1):return false
		await invoke_world()
		if not verify(await await_floor(level+1),"lift travel unchanged"):return false
	var upstairs:GUESTS=visit.set_piece.get_node("CasinoGuests")
	if not verify(upstairs._ear==null and upstairs.find_children("GuestListeningEar","",true,false).is_empty(),"bird/fox pair unaffected on F3"):return false
	return verify(farm.coins==100500 and farm.casino_chips==0 and visit.screen._history.is_empty(),"looking never touches wallet or plays")
