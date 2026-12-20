extends "res://tests/casino_staff_lift.gd"
## Matched native integration on the real game Main._input; fixture positions the
## player at known K27 standing marks. No wagers/round simulation and no OS input.
var game: Node
var old := false
var flags: Array
var sum_camera := 0
var sum_targets := 0
var shot_count := 0

func _initialize() -> void:
	print("K28_INPUT_PID ",OS.get_process_id())
	create_timer(115.).timeout.connect(func():quit(90))
	call_deferred("_run")

func send_key(code:Key, down:=true, repeat:=false) -> void:
	var event:=key_down(code)
	event.pressed=down
	event.echo=repeat
	root.push_input(event,true)

func tap(code:Key) -> void:
	send_key(code)
	send_key(code,false)

func lmb() -> void:
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.pressed=down
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=root.get_visible_rect().size*.5
		event.global_position=event.position
		root.push_input(event,true)

func warp_fixture(at:Vector3) -> void:
	visit.body.position=at+Vector3.UP*.055
	visit.body.velocity=Vector3.ZERO
	visit.body.rotation.y=0.
	visit.view.rotation=Vector3.ZERO
	for i in 14:await physics_frame

func shot(id:String) -> void:
	if "--shots" not in flags:return
	await record_frame(id,true)
	shot_count+=1

func jump_case(n:int) -> void:
	var b:CharacterBody3D=visit.body
	var eye:Camera3D=visit.view
	await warp_fixture(Vector3(0.,0.,6.8))
	eye.look_at(Vector3(0.,1.1,-6.),Vector3.UP)
	verify(visit._walking_input() and b.is_on_floor(),"native focus + capture and grounded before the actual window Space event")
	var y:=b.global_position.y
	var top:=y
	var lifts:=0
	var travelled_air:=false
	var last_floor:=true
	if n==1 and "--shots" in flags:await shot("f1-standing")
	send_key(KEY_SPACE)
	for i in 58:
		await physics_frame
		top=maxf(top,b.global_position.y)
		if last_floor and not b.is_on_floor():lifts+=1
		last_floor=b.is_on_floor()
		if not b.is_on_floor():travelled_air=true
		if i==7:send_key(KEY_SPACE,true,true)
		if n==1 and i==11 and not old:await shot("f1-jump")
		if i==8 and not old:tap(KEY_SPACE) # a second press in midair must not boost
		if i==16:send_key(KEY_SPACE,false)
	verify((not travelled_air and absf(top-y)<.02) if old else (travelled_air and lifts==1 and top-y>.52 and top-y<.83),"grounded Space "+("reproduces K27 zero displacement" if old else "actually lifts once, no held/echo double jump"))
	verify(b.is_on_floor() and absf(b.global_position.y-y)<.03,"normal physics returns to original floor")
	print("K28_JUMP F",n," displacement_m=",snappedf(top-y,.001)," lift_count=",lifts," landed=",b.is_on_floor())

func station(n:int,side:bool) -> void:
	var id:="f%d-%s"%[n,"secondary" if side else "table"]
	var station_id:="secondary" if side else "table"
	var b:CharacterBody3D=visit.body
	var eye:Camera3D=visit.view
	await warp_fixture(Vector3(6.5,0,-1.25) if side else Vector3(0.,0.,2.50))
	eye.rotation.x=.48 # neutral above the controls, not an aimed selection
	var base:Transform3D=eye.transform
	var stand:Transform3D=b.transform
	var world_top:Vector3=visit.WorldCamera.LOOKS[n-1][int(side)]
	if not verify(visit._target()==station_id,id+" fixture standing in real station proximity"):return
	if not verify(visit._looked_spatial_action(station_id).is_empty(),id+" E is proximity entry, not pre-aimed click"):return
	tap(KEY_E)
	await settle()
	if not verify(visit._spatial_table_open() and visit._spatial_mode and visit._table_target==station_id,id+" real root E enters spatial station"):return
	var cfg:Dictionary=visit._station_config(station_id)
	var ctrls:Node3D=visit._spatial_controls_for(station_id)
	var layer:int=visit.STATION_PICK_LAYER
	var hud:Control=visit.screen._hint_card
	var hint_rect:=hud.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,hud.size)
	var eye_up:=eye.position.y-base.origin.y
	var screen_box:=root.get_visible_rect()
	var pp:=eye.unproject_position(world_top)*screen_box.size/Vector2(visit.room.size)
	verify(eye.current and not eye.is_position_behind(world_top) and screen_box.grow(-8.).has_point(pp) and not hint_rect.has_point(pp),id+" physical table top projects outside status overlay")
	var total:=0
	var count:=0
	for pad:StaticBody3D in ctrls.find_children("*","StaticBody3D",true,false):
		if not pad.has_meta(cfg.tag) or (pad.collision_layer&layer)==0:continue
		total+=1
		var p:=eye.unproject_position(pad.global_position)*screen_box.size/Vector2(visit.room.size)
		if not eye.is_position_behind(pad.global_position) and screen_box.grow(-4.).has_point(p) and not hint_rect.grow(2.).has_point(p):count+=1
	verify(total>=3 and count==total,id+" all %d physical inputs clear of HUD, visible=%d"%[total,count])
	sum_targets+=count
	verify(b.transform.is_equal_approx(stand) and (old or eye_up>=.40),id+" stand-up frame with unchanged capsule")
	if old or eye_up>=.40:sum_camera+=1
	print("K28_STATION ",id," walk_eye=",base.origin.y," work_eye=",eye.position.y," world_top_y=",world_top.y," eye_lift=",snappedf(eye_up,.001)," physical_controls=",count,"/",total)
	await shot(id)
	var feet:=b.position.y
	tap(KEY_SPACE)
	for i in 5:await physics_frame
	verify(absf(b.position.y-feet)<.01,id+" table Space does not jump")
	tap(KEY_ESCAPE)
	await settle()
	verify(not visit._table_view_active and not visit.screen.is_open() and eye.transform.is_equal_approx(base) and b.transform.is_equal_approx(stand),id+" Esc restores original eye and actual capsule")
	if n!=1 or not side:return
	var pick:Vector3=ctrls.control_target("middle")
	eye.look_at(pick,Vector3.UP)
	await physics_frame
	var pre:=eye.transform
	if not verify(visit._looked_spatial_action("secondary")=="middle","pre-entry center ray hits middle peg selector"):return
	var coins:=Vector2i(farm.coins,farm.casino_chips)
	lmb()
	verify(visit._spatial_mode and visit._spatial_choice=="middle" and visit._looked_spatial_action("secondary")=="middle","physical cold click opens and selects same left-right axis target")
	verify(old or eye.position.y-pre.origin.y>.38,"cold mouse entry also raises eye height")
	verify(coins==Vector2i(farm.coins,farm.casino_chips),"selecting a physical lane never charges")
	await shot("f1-peg-selected")
	tap(KEY_ESCAPE)
	verify(eye.transform.is_equal_approx(pre),"cold-click Esc restores original aimed eye")

func _run() -> void:
	farm=root.get_node("Farm")
	flags=Array(OS.get_cmdline_user_args())
	old="--baseline" in flags
	if not farm.test_mode or not farm.save_dir.is_absolute_path() or not flags.has("--save-dir="+farm.save_dir) or not DirAccess.dir_exists_absolute(farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty() or DisplayServer.get_name()=="headless":
		push_error("K28 needs native renderer and empty explicit --test slot");quit(2);return
	farm.muted=true
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game=current_scene
	while not game._world_ready:await process_frame
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(900,600) if "--narrow" in flags else Vector2i(1280,800)
	farm.casino_membership_tier=3
	if not verify(farm.set_casino_wallet(100500,60),"isolated fictional balance for free table controls"):quit(2);return
	game._visit_casino()
	visit=game.casino_visit
	var starting:=Vector2i(farm.coins,farm.casino_chips)
	tap(KEY_ENTER)
	await settle()
	for n in [1,2,3]:
		visit._switch_room(n,n>1)
		await settle()
		visit._capture(true)
		await jump_case(n)
		for side:bool in [false,true]:await station(n,side)
	verify(sum_camera==6 and sum_targets>=24,"all six shipping stations exercised")
	verify(starting==Vector2i(farm.coins,farm.casino_chips),"no round was submitted and test wallet is unchanged")
	visit._leave()
	await settle()
	verify(game.casino_visit==null and game.hud.visible,"normal return to the farm")
	print("K28_INPUT_RESULT ",checks-failures,"/",checks," stations=",sum_camera," visible_controls=",sum_targets," shots=",shot_count," baseline=",old," size=",root.size)
	quit(int(failures>0))
