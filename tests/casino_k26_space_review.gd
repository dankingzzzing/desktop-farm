extends "res://tests/casino_staff_lift.gd"
## K26: same real visitor/capsule route for baseline and candidate. No stakes placed.
## Native --shots renders the actual game viewport; timings are observations, not a fixed FPS target.
var is_new:=false
var native_shots:=false

func _initialize() -> void:
	print("K26_CASINO_SPACE_PID ",OS.get_process_id())
	create_timer(210.).timeout.connect(func():quit(90))
	call_deferred("_run")

func walk_to(x:float,z:float) -> bool:
	return verify(await leg(Vector2(x,z)),"F%d real capsule can reach %.2f,%.2f"%[visit.floor_index,x,z])

func at_leg_path(path:Array, backwards:=false) -> bool:
	var route:=path.duplicate()
	if backwards:route.reverse()
	for mark:Vector2 in route:
		if not await walk_to(mark.x,mark.y):return false
	return true

func frame_scene(key:String,aim:Vector3) -> void:
	var cam:Camera3D=visit.view
	cam.look_at(aim,Vector3.UP)
	await process_frame
	var center:=cam.unproject_position(aim)
	var vp:SubViewport=visit.room
	verify(cam.current and cam.get_parent()==visit.body and not cam.is_position_behind(aim) and Rect2(Vector2.ZERO,Vector2(vp.size)).has_point(center),"real eye, target projects into its viewport "+key)
	if not native_shots:return
	# Let fixed-camera renderer exposure, shadows and draw counters settle.
	for i in 3:await RenderingServer.frame_post_draw
	var calls:Array[int]=[];var tris:Array[int]=[];var intervals:Array[float]=[]
	var previous:=Time.get_ticks_usec()
	for i in 9:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		intervals.append((now-previous)/1000.)
		previous=now
		calls.append(vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		tris.append(vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	calls.sort();tris.sort();intervals.sort()
	var image:Image=vp.get_texture().get_image()
	if not verify(image!=null and image.get_size()==vp.size and image.get_width()>=900,"actual room viewport pixels "+key):return
	var mini:=image.duplicate() as Image
	mini.resize(24,16,Image.INTERPOLATE_BILINEAR)
	var levels:Array[float]=[]
	for y in mini.get_height():
		for x in mini.get_width():levels.append(mini.get_pixel(x,y).get_luminance())
	levels.sort()
	verify(levels[345]-levels[38]>.045,"nonempty first-person photograph "+key)
	verify(image.save_png(farm.save_dir.path_join(key+".png"))==OK,"native screenshot "+key)
	print("K26_FRAME ",key," eye=",cam.global_position," aim=",aim," fov=",cam.fov," size=",vp.size," visible_calls=",calls[4]," primitives=",tris[4]," frame_callback_median_ms=",snappedf(intervals[4],.1))

func room_contract(n:int) -> void:
	var room:Node3D=visit.set_piece
	var candles:=0
	for light:Light3D in room.find_children("*","Light3D",true,false):
		if light.is_visible_in_tree() and light.shadow_enabled:candles+=1
	var batches:=room.find_children("*","MultiMeshInstance3D",true,false)
	var objs:=0;var surfaces:=0
	for b:MultiMeshInstance3D in batches:
		if b.multimesh:objs+=b.multimesh.instance_count
	for m:MeshInstance3D in room.find_children("*","MeshInstance3D",true,false):
		if m.mesh:surfaces+=m.mesh.get_surface_count()
	print("K26_BUDGET F",n," batches=",batches.size()," instances=",objs," separate_surfaces=",surfaces," shadow_lights=",candles)
	verify(candles==1 and batches.size()<115 and objs<2000,"old fixture shadow/batching contract floor "+str(n))
	var billboards:=room.find_children("*","Label3D",true,false).filter(func(l:Label3D):return l.fixed_size or l.billboard!=BaseMaterial3D.BILLBOARD_DISABLED)
	verify(billboards.is_empty(),"no floating facility text F"+str(n))
	for node in ["CasinoStaff","CasinoGuests","CasinoGatekeeper","LiftControl","CasinoLiveTable","CasinoLiveSecondary"]:
		verify(room.has_node(node),"shipping "+node+" F"+str(n))

func hit_family(room:Node3D,start:Vector3,end:Vector3,expect:StaticBody3D) -> bool:
	if expect==null:return false
	var ray:=PhysicsRayQueryParameters3D.create(start,end,1,[visit.body.get_rid()])
	var hit:=room.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.get("collider")==expect

func candidate_furniture(room:Node3D,n:int) -> void:
	match n:
		1:
			var pieces:=room.find_children("ParcelBench*","CollisionShape3D",true,false)
			var inside:=pieces.size()==6
			for piece:CollisionShape3D in pieces:
				var ext:Vector3=(piece.shape as BoxShape3D).size*.5
				var p:=piece.global_position
				inside=inside and not piece.disabled and p.x-ext.x>=3.324 and p.x+ext.x<=5.776 and p.z-ext.z>=6.394 and p.z+ext.z<=7.206
			verify(inside,"six rack solids bounded by original F1 seat footprint")
			var post:CollisionShape3D=room.find_child("ParcelBenchPostL",true,false)
			verify(post!=null and hit_family(room,post.global_position+Vector3.BACK*.35,post.global_position,post.get_parent()),"F1 luggage upright physically blocks a probe above the old seat")
		2:
			var loge:StaticBody3D=room.find_child("WestListeningLoge",true,false)
			var middle:=Vector3(-10.8,1.9,4.26)
			verify(hit_family(room,middle,middle+Vector3.DOWN*1.8,loge),"F2 cushions backed by a physical seat under them")
			verify(hit_family(room,middle,middle+Vector3.UP*1.5,loge),"F2 sloping roof has a real underside")
		3:
			for label in ["CurioCabinet","CurioRestingSeat"]:
				var stand:StaticBody3D=room.find_child(label,true,false)
				verify(stand!=null and hit_family(room,stand.global_position+stand.global_basis.z*1.28,stand.global_position,stand),"F3 physical front blocks body probe: "+label)

func six_station(target:String) -> bool:
	if not verify(visit._target()==target,"walk reached correct "+target+" F"+str(visit.floor_index)):return false
	visit._interact(visit._target())
	if not verify(visit._spatial_mode and visit._spatial_table_open() and visit._table_target==target and is_instance_valid(visit._world_actor),"in-world controls enter "+target+" F"+str(visit.floor_index)):return false
	visit.handle_input(key_down(KEY_ESCAPE))
	return verify(not visit._table_view_active and not visit.screen.is_open(),"normal Escape returns to physical hall")

func tour(n:int) -> bool:
	room_contract(n)
	if is_new:
		await physics_frame
		candidate_furniture(visit.set_piece,n)
	if n>1:
		if not await lift_landing(n):return false
		if not verify(await from_lift_through_foyer(),"exit from real lift landing"):return false
	if not await walk_to(0.,11.9):return false
	await frame_scene("f%d-entry"%n,Vector3(-1.4,1.35,-2.0))
	var path:Array=[]
	var aim:=Vector3.ZERO
	match n:
		1:
			path=[Vector2(2.25,11.9),Vector2(2.25,9.30)]
			aim=Vector3(4.60,1.29,6.67)
		2:
			path=[Vector2(0.,6.4),Vector2(0.,2.0),Vector2(-3.35,.65),Vector2(-7.55,.98)]
			aim=Vector3(-10.85,1.45,4.73)
		3:
			path=[Vector2(0.,8.05),Vector2(-1.10,8.05)]
			aim=Vector3(-6.25,1.04,4.9)
	if not await at_leg_path(path):return false
	await frame_scene("f%d-venue"%n,aim)
	if not await at_leg_path(path,true) or not await walk_to(0.,11.9):return false
	if not await walk_to(0.,6.4) or not await walk_to(0.,2.50) or not await six_station("table"):return false
	if not await walk_to(0.,5.5) or not await walk_to(6.5,-1.25) or not await six_station("secondary"):return false
	if not await walk_to(0.,5.5) or not await walk_to(0.,12.20) or not await walk_to(8.10,12.20):return false
	await frame_scene("f%d-lift"%n,Vector3(12.05,2.85,7.80))
	if not await walk_to(9.75,9.65) or not verify(visit._target()=="lift","unblocked lift control F"+str(n)):return false
	var next:=n+1 if n<3 else 1
	if not verify(await face(next),"unobstructed real lift button ray from control F"+str(n)):return false
	visit._press_lift_button(next)
	return verify(await await_floor(next),"qualified lift travel reaches "+str(next))

func _run() -> void:
	farm=root.get_node("Farm")
	var flags:=Array(OS.get_cmdline_user_args())
	if not farm.test_mode or not farm.save_dir.is_absolute_path() or not flags.has("--save-dir="+farm.save_dir) or not DirAccess.dir_exists_absolute(farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
		push_error("K26 requires a fresh isolated absolute save path");quit(2);return
	is_new=flags.has("--k26-candidate")
	native_shots=flags.has("--shots") and DisplayServer.get_name()!="headless"
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,800)
	farm.muted=true
	farm.casino_membership_tier=3
	if not verify(farm.set_casino_wallet(100500,0),"isolated qualified member without playable chips"):quit(2);return
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER));visit.set_physics_process(false)
	if await walk_to(0.,7.60) and verify(visit._target()=="entrance","entrance"):
		visit._interact(visit._target())
		await physics_frame
		for n in [1,2,3]:
			if not await tour(n):break
	verify(visit.floor_index==1 and walked>120.,"returns down via lift after three floors; walked %.1fm"%walked)
	verify(farm.coins==100500 and farm.casino_chips==0,"no settlement or wallet change")
	visit._leave();visit=null
	for i in 7:await process_frame
	var until:=Time.get_ticks_msec()+320
	while Time.get_ticks_msec()<until:
		await process_frame
		OS.delay_msec(4)
	print("K26_CASINO_SPACE_RESULT ",checks-failures,"/",checks," walked_metres=",snappedf(walked,.1)," screenshots=",native_shots," candidate=",is_new)
	quit(int(failures>0))
