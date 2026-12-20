extends "res://tests/casino_peg_controls_review.gd"
## Integrated feature walk. Never boot into a player save; native, non-input
## Windows desktop only. No precomputed payout is substituted for a real round.
var main_game: Node
var window_flags: Array
var desk_pose: Transform3D
var before_bytes: PackedByteArray
var rng_before: int
var slot_file: String

func _initialize() -> void:
	print("K31_LIVE_ROUTE_PID ",OS.get_process_id())
	create_timer(115.).timeout.connect(func():quit(90))
	call_deferred("_run")

func tapped(code: Key) -> void:
	for down:bool in [true,false]:
		var ev:=key_down(code)
		ev.pressed=down
		root.push_input(ev,true)

func clicked() -> void:
	for down:bool in [true,false]:
		var ev:=InputEventMouseButton.new()
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.pressed=down
		ev.position=root.get_visible_rect().size*.5
		ev.global_position=ev.position
		root.push_input(ev,true)

func press_control(action: String, mouse:=false) -> bool:
	if not verify(await aim(action),"gameplay ray reaches "+action):return false
	if mouse:clicked()
	else:tapped(KEY_E)
	return true

func pristine() -> bool:
	return farm.coins==505 and farm.casino_chips==0 and visit._rng.state==rng_before and visit.screen._history.is_empty() and FileAccess.get_file_as_bytes(slot_file)==before_bytes

func practice_state() -> Variant:
	return visit.get("_peg_practice")

func phase() -> String:
	var p:Variant=practice_state()
	return "" if p==null else str(p.phase)

func after_drop() -> bool:
	var cutoff:=Time.get_ticks_msec()+6000
	while phase()=="rolling" and Time.get_ticks_msec()<cutoff:await process_frame
	return verify(phase() in ["result","complete"],"natural production clock lands practice marble: "+phase())

func picture(label: String) -> void:
	if "--shots" not in window_flags:return
	# Same eye and real work-camera transform on both builds/states. We turn
	# back after an actual click, not pose a second camera or warp a player.
	visit.view.transform=desk_pose
	await record_frame("k31-"+label,true)

func play_sequence() -> bool:
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(900,600) if "--narrow" in window_flags else Vector2i(1280,800)
	farm.muted=false
	farm.casino_membership_tier=1
	if not verify(farm.set_casino_wallet(505,0),"explicit synthetic wallet for free-only visitor"):return false
	slot_file=farm.save_dir.path_join("farm.json")
	before_bytes=FileAccess.get_file_as_bytes(slot_file)
	if not verify(before_bytes.size()>10,"isolated save exists before arrival"):return false
	main_game._visit_casino()
	visit=main_game.casino_visit
	tapped(KEY_ENTER)
	await settle()
	visit.set_physics_process(false)
	if not verify(await leg(Vector2(0,7.60)) and visit._target()=="entrance","walked from parked vehicle to real entrance"):return false
	visit._capture(true)
	tapped(KEY_E)
	await settle()
	if not verify(visit.floor_index==1 and await leg(Vector2(0,5.50)) and await leg(Vector2(6.50,-1.25)) and visit._target()=="secondary","walk through 1F to reachable peg cabinet"):return false
	visit.set_physics_process(true)
	visit.view.look_at(visit.set_piece.get_node("CasinoLiveSecondary").to_global(Vector3(0,.433,-.20)),Vector3.UP)
	visit._capture(true)
	tapped(KEY_E)
	await settle()
	machine=visit.set_piece.get_node("CasinoLiveSecondary")
	controls=machine.get_node("PegControls")
	desk_pose=visit.view.transform
	rng_before=visit._rng.state
	if not verify(visit._spatial_mode and pristine() and not farm.muted,"real 3D mode opens, sound enabled, untouched wallet"):return false
	if "--baseline" in window_flags:
		await picture("original")
		return true
	await picture("cabinet")
	if not await press_control("practice",true):return false
	if not verify(phase()=="choose" and pristine(),"zero chips opens free practice with no economic call"):return false
	await picture("card-one")
	if not await press_control("launch"):return false
	if not verify(phase()=="choose" and pristine(),"unarmed spring is inert"):return false
	if not await press_control("right",true) or not await press_control("launch"):return false
	if not verify(phase()=="rolling" and pristine(),"explicit wrong answer follows deterministic practice, does not spend"):return false
	if not await after_drop():return false
	if not verify(not bool(practice_state().matched) and int(practice_state().index)==0 and pristine(),"miss is a factual result, keeps first card"):return false
	await picture("wrong-result")
	var spring:Label3D=controls.find_child("ReleaseStamp",true,false)
	if not verify(spring!=null and spring.text=="选入口","a missed route asks for another inlet, not a still-disabled launch"):return false
	# Redo via explicit input only, no clock can move to a new card.
	if not await press_control("launch"):return false
	if not verify(phase()=="result" and int(practice_state().index)==0 and pristine(),"unarmed launch cannot re-roll a missed card; next inlet selection retries"):return false
	for i in 3:
		var lane:String=["left","right","middle"][i]
		if not await press_control(lane) or not await press_control("launch",true):return false
		if not verify(phase()=="rolling" and pristine(),"real launch "+str(i+1)):return false
		if not await after_drop():return false
		if not verify(bool(practice_state().matched) and pristine(),"success on exercise "+str(i+1)):return false
		if i==0:
			await picture("solved-one")
			if not verify(spring.text=="下一题","a solved route offers a deliberate page turn, not another roll"):return false
		if i<2:
			if not await press_control("launch"):return false
			if not verify(phase()=="choose" and int(practice_state().index)==i+1 and pristine(),"explicitly advance without automatic launch"):return false
	if not verify(phase()=="complete" and pristine(),"all three completed without practice spending, history, RNG or disk change"):return false
	await picture("complete")
	if not verify(spring.text=="已完成","completed exercise makes no misleading play-again offer"):return false
	var head:Label3D=controls.find_child("GrossReturnStamp",true,false)
	var body:Label3D=controls.find_child("RecordedPocket",true,false)
	if not verify(head!=null and body!=null and head.text.contains("三谱完成") and body.text.contains("第3格"),"final cabinet uses physically witnessed pocket 3, no gross payout label"):return false
	tapped(KEY_ESCAPE)
	await settle()
	return verify(not visit._table_view_active and not visit.screen.is_open() and pristine(),"Esc returns to original walking mode, still no paid record")

func _run() -> void:
	farm=root.get_node("Farm")
	window_flags=Array(OS.get_cmdline_user_args())
	if DisplayServer.get_name()=="headless" or not farm.test_mode or not farm.save_dir.is_absolute_path() or not window_flags.has("--save-dir="+farm.save_dir) or not DirAccess.dir_exists_absolute(farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
		push_error("An explicit empty test save and native renderer are required");quit(2);return
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	main_game=current_scene
	while not main_game._world_ready:await process_frame
	var ok:=await play_sequence()
	if is_instance_valid(visit):visit._leave()
	await settle()
	print("K31_LIVE_ROUTE_RESULT ",checks-failures,"/",checks," ok=",ok," walk_m=",snappedf(walked,.1)," root=",root.size)
	quit(0 if ok and failures==0 else 1)
