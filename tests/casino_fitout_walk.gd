extends SceneTree
## Native spectator rehearsal: steer the shipping Visitor capsule at its walk speed.
## Only transitions/spawn points use production teleportation. The tour does not warp
## between samples, synthesise keyboard events, bet, or read the owner's farm.
const VISIT_RESOURCE := "res://scripts/casino_visit.gd"
const SPEED := 3.45
var farm: Node
var visit: CanvasLayer
var checks := 0
var failures := 0
var walked := 0.0

func _initialize() -> void:
	print("CASINO_FITOUT_WALK_PID ",OS.get_process_id())
	create_timer(150.0).timeout.connect(func():quit(90))
	call_deferred("_run")

func verify(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	else: print("WALK_OK ",label)
	return ok

func await_floor(destination:int, seconds:=1.6) -> bool:
	var original:=visit.is_physics_processing()
	visit.set_physics_process(true)
	var limit:=create_timer(seconds)
	while visit.floor_index!=destination and limit.time_left>0.0:await process_frame
	visit.set_physics_process(original)
	return visit.floor_index==destination

func snapshot(label: String) -> void:
	if not "--shots" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image=visit.room.get_texture().get_image()
	verify(image != null and not image.is_empty() and image.save_png(farm.save_dir.path_join(label+".png"))==OK,"live visitor camera image "+label)

func leg(end: Vector2) -> bool:
	# Feed only direction to the real body; floor contact and wall sliding are solved
	# by Godot physics. Rendering can be slow without changing the route or speed.
	var body: CharacterBody3D=visit.body
	var tick:=1.0/float(Engine.physics_ticks_per_second)
	var start:=Vector2(body.position.x,body.position.z)
	var max_frames:=ceili(start.distance_to(end)/(tick*SPEED))+60
	for _i in max_frames:
		await physics_frame
		var now:=Vector2(body.position.x,body.position.z)
		var gap:=end-now
		if gap.length()<0.07:
			body.velocity=Vector3.ZERO
			return body.is_on_floor() and body.position.y>-.04 and body.position.y<.18
		var unit:=gap.normalized()
		body.rotation.y=atan2(-unit.x,-unit.y)
		visit.view.rotation=Vector3.ZERO
		var speed:=minf(gap.length()/tick,SPEED)
		body.velocity.x=unit.x*speed
		body.velocity.z=unit.y*speed
		body.velocity.y=-.2 if body.is_on_floor() else body.velocity.y-19.*tick
		body.move_and_slide()
		var flat:=Vector2(body.position.x,body.position.z)
		var step:=now.distance_to(flat)
		if body.position.y < -.1 or step>SPEED*tick+.035:break
		walked+=step
	push_error("Floor %d: walking stopped at %s before %s"%( [visit.floor_index,body.position,end] ))
	return false

func from_lift_through_foyer() -> bool:
	# Go along the public cross-corridor, not diagonally through a hall return wall.
	return await leg(Vector2(8.1,10.8)) and await leg(Vector2(0.,10.8))

func _walk_floor(floor_no: int) -> bool:
	var id: String="F%d "%floor_no
	var at: Vector3=visit.body.position
	var arrival: Vector3=visit.PARK if floor_no==1 else visit.LIFT_LANDING
	if not verify(visit.floor_index==floor_no and at.distance_to(arrival)<.10 and visit.view.current,id+"arrived at the correct entrance or lift landing with visitor camera"):return false
	if floor_no>1 and not verify(await from_lift_through_foyer(),id+"walks the public corridor from the lift"):return false
	if not verify(await leg(Vector2(0,7)),id+"first-person approach across entry"):return false
	visit.body.rotation.y=0
	visit.view.rotation=Vector3.ZERO
	await snapshot("walk_floor%d_approach"%floor_no)
	if not verify(await leg(Vector2(0,2.50)) and visit._target()=="table",id+"main table reached on foot"):return false
	visit._interact(visit._target())
	if not verify(visit.screen.is_open() and visit._table_target=="table",id+"main interaction opens without placing a wager"):return false
	visit.screen.action.emit("close",null)
	if not verify(await leg(Vector2(0,5.5)),id+"step away from main table"):return false
	if not verify(await leg(Vector2(6.5,-1.25)) and visit._target()=="secondary",id+"secondary table reached on foot"):return false
	visit.body.rotation.y=0
	visit.view.rotation.x=-.20
	await snapshot("walk_floor%d_side"%floor_no)
	visit._interact(visit._target())
	if not verify(visit.screen.is_open() and visit._table_target=="secondary",id+"secondary game opens without placing a wager"):return false
	visit.screen.action.emit("close",null)
	if not verify(await leg(Vector2(0,5.5)) and await leg(Vector2(0,12)),id+"return through clear central crossover"):return false
	if not verify(await leg(Vector2(8.0,9.45)) and visit._target()=="lift",id+"lift reached on foot"):return false
	visit._interact(visit._target())
	if not verify(visit.screen.is_open(),id+"lift menu opens from reachable position"):return false
	if floor_no<3:
		visit.screen.action.emit("floor",floor_no+1)
		if not verify(await await_floor(floor_no+1),id+"approved lift gesture completes before travel"):return false
	return true

func _run() -> void:
	farm=root.get_node("Farm")
	if not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
		quit(2)
		return
	# Use only synthetic wallet data; no need to touch a farm outside the fixture.
	farm.casino_membership_tier=3 # Pre-existing member fixture; enrollment gets its own real counter test.
	if not verify(farm.set_casino_wallet(100_500,0),"synthetic admission budget in isolated farm"):
		quit(3)
		return
	var script: Script=load(VISIT_RESOURCE)
	if script==null or not script.can_instantiate():
		quit(4)
		return
	visit=script.new()
	root.add_child(visit)
	visit.screen.action.emit("skip",null)
	visit.set_physics_process(false)
	if not verify(visit.stage=="walk" and visit.view.get_parent()==visit.body,"first-person camera attached to production Visitor"):
		quit(4)
		return
	if not verify(await leg(Vector2(0,7.6)) and visit._target()=="entrance","walk from parked vehicle to front door"):
		quit(4)
		return
	visit._interact(visit._target())
	await physics_frame
	for floor_no in [1,2,3]:
		if not await _walk_floor(floor_no):break
	verify(visit.floor_index==3 and walked>80.0,"cumulative real horizontal travel %.1f m through all three levels"%walked)
	verify(farm.coins==100_500 and farm.casino_chips==0,"walkthrough never changed either balance")
	# Tear down like a real return to the farm: the application keeps processing
	# frames, including deferred HUD deletions and the audio mixer releasing its
	# crossfading playback. Immediate SceneTree.quit() would not allow either.
	var live_visit: WeakRef=weakref(visit)
	visit.screen.action.emit("close",null)
	farm.muted=true
	await process_frame
	await process_frame
	visit._leave()
	visit=null
	# --fixed-fps accelerates test time, but the mix thread still follows its
	# real device clock. A short capped wait is confined to this test's teardown.
	var until:=Time.get_ticks_msec()+300
	while Time.get_ticks_msec()<until:
		await process_frame
		OS.delay_msec(4)
	if live_visit.get_ref()!=null:
		push_error("Visitor was not freed after return")
		failures+=1
	print("CASINO_FITOUT_WALK_RESULT ",checks-failures,"/",checks," walked_metres=",snappedf(walked,.1))
	quit(0 if failures==0 else 1)
