extends SceneTree

const RULES = preload("res://scripts/forge_progress.gd")

var output := ""
var resolution := Vector2i(1920, 1080)
var metadata: Array = []
var checks: Array = []
var failures: Array = []
var game
var farm
var bench
var forge
var ghost_seed := 0
var last_click := Vector2.ZERO

func _initialize() -> void:
	call_deferred("run")

func wait_frames(count: int) -> void:
	for i in count:
		await process_frame

func path_key(value: String) -> String:
	return value.replace("\\", "/").simplify_path().to_lower().trim_suffix("/")

func note(name_: String, accepted: bool, details: Dictionary = {}) -> void:
	checks.append({"name":name_, "passed":accepted, "details":details})
	if not accepted:
		failures.append(name_)
		push_warning("FORMAL_QA_FAIL "+name_)
	else:
		print("FORMAL_QA_OK ", name_)

func click_at(point: Vector2) -> void:
	last_click=point
	var move := InputEventMouseMotion.new()
	move.position=point
	move.global_position=point
	root.push_input(move,true)
	for down: bool in [true,false]:
		var button := InputEventMouseButton.new()
		button.position=point
		button.global_position=point
		button.button_index=MOUSE_BUTTON_LEFT
		button.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		button.pressed=down
		root.push_input(button,true)
		await process_frame

func click_button(button: Button, purpose: String) -> bool:
	if not is_instance_valid(button) or button.disabled or not button.is_visible_in_tree():
		note(purpose+" button reachable",false)
		return false
	var rect: Rect2=button.get_global_rect()
	var pos:=rect.get_center()
	var visible:=root.get_visible_rect().has_point(pos)
	note(purpose+" button reachable",visible,{"node":str(button.name),"text":button.text,"rect":str(rect),"point":str(pos)})
	if not visible:return false
	await click_at(pos)
	return true

func prep(family: String, hits: int, _heat: int, _strain: int) -> void:
	paused=false
	var job: Dictionary=forge._new_job(family)
	job.hits=hits
	job.phase="forge"
	job.strikes=hits
	job.begun=13579
	forge.state(farm)["draft"]=job
	bench._refresh()
	bench.workshop.place_workpiece()
	for i in range(150):
		await process_frame
		if not bench.workshop.workpiece_moving():
			break
	await wait_frames(3)

func dice_for(target: String, trigger: bool) -> bool:
	var odds: Dictionary=forge.odds(forge.draft(farm))
	var rng:=RandomNumberGenerator.new()
	for seed in range(1500,20000):
		rng.seed=seed
		if forge.choose_outcome(odds, rng.randi_range(1,1000))!=target:continue
		if target in ["steady","crit"]:
			var trigger_roll:=rng.randi_range(1,100)
			if (trigger_roll<=RULES.FRENZY_CHANCE)!=trigger:continue
		ghost_seed=seed
		forge.rng.seed=seed
		return true
	return false

func wait_idle() -> void:
	for i in 140:
		await process_frame
		if not bench._locked and not bench.workshop.workpiece_moving():break

func current_hit_count() -> int:
	return int(forge.draft(farm).get("strikes",-1))

func aim(surface: String) -> Vector2:
	if surface=="hammer":
		return bench.hammer_button.get_global_rect().get_center()
	return bench.workshop.zone_screen(1)

func button_event(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position=point
	event.global_position=point
	event.button_index=MOUSE_BUTTON_LEFT
	event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed=pressed
	root.push_input(event,true)
	await process_frame

func prepared(for_frenzy: bool) -> void:
	forge.manual_frenzy=false
	await prep("milk_blade",12,74,5)
	forge.manual_frenzy=for_frenzy
	bench._refresh()
	await wait_frames(3)
	dice_for("steady",false)

func fresh(point: Vector2, prior: int, id_: String) -> void:
	var safe:=dice_for("steady",false)
	await click_at(point)
	await wait_idle()
	note(id_+" fresh click after animation executes once",safe and current_hit_count()==prior+1,{"hits":current_hit_count(),"prior":prior})

func exercise(frenzy: bool, surface: String) -> void:
	var id_: String=("frenzy" if frenzy else "normal")+" "+surface
	await prepared(frenzy)
	var initial:=current_hit_count()
	var before:=aim(surface)
	var ready:=root.get_visible_rect().has_point(before) and root.has_focus() and bool(forge.is_frenzy(forge.draft(farm)))==frenzy
	note(id_+" right mode + UI route + focus",ready,{"point":str(before)})
	await click_at(before)
	note(id_+" first click starts the swing",bench._locked)
	var injected:=0
	for i in 3:
		if not bench._locked:break
		await click_at(before)
		injected+=1
	await wait_idle()
	await wait_frames(30)
	note(id_+" rapid clicks while busy are dropped",injected==3 and current_hit_count()==initial+1 and not bench._locked,{"hits_before":initial,"hits_after":current_hit_count(),"busy_clicks":injected,"caption":bench.hammer_button.text})
	await fresh(aim(surface),current_hit_count(),id_)
	await prepared(frenzy)
	initial=current_hit_count()
	before=aim(surface)
	await click_at(before)
	var second_busy: bool=bench._locked
	await button_event(before,true)
	var unlocked_frame: int=-1
	for i in 155:
		await process_frame
		if not bench._locked:
			unlocked_frame=i
			break
	await wait_frames(20)
	var before_release:=current_hit_count()
	await button_event(before,false)
	await wait_idle()
	await wait_frames(25)
	note(id_+" busy press held across end then released stays dropped",second_busy and unlocked_frame>=0 and before_release==initial+1 and current_hit_count()==initial+1 and not bench._locked,{"start":initial,"before_release":before_release,"after_release":current_hit_count(),"unlock_frame_while_held":unlocked_frame})
	await fresh(aim(surface),current_hit_count(),id_+" after ignored press")

func seed_safe_hold() -> bool:
	var live:Dictionary=forge.draft(farm)
	for seed in range(1500,30000):
		var candidate:Dictionary=live.duplicate(true)
		var sample_rng:=RandomNumberGenerator.new()
		sample_rng.seed=seed
		var good:=true
		for n in range(3):
			var chart:Dictionary=forge.odds(candidate)
			var chosen:String=forge.choose_outcome(chart,sample_rng.randi_range(1,1000))
			if chosen!="steady" or sample_rng.randi_range(1,100)<=RULES.FRENZY_CHANCE:
				good=false
				break
			candidate=forge.preview(candidate,"steady")
		if good:
			forge.rng.seed=seed
			return true
	return false

func original_idle_hold(surface: String) -> void:
	await prepared(false)
	var initial:=current_hit_count()
	var p:=aim(surface)
	var focused:=root.has_focus() and seed_safe_hold()
	await button_event(p,true)
	for i in 220:
		await process_frame
		if current_hit_count()>=initial+2:break
	var pressed_result:=current_hit_count()
	await button_event(p,false)
	await wait_idle()
	await wait_frames(30)
	note("legitimate normal hold started idle works and release stops "+surface,focused and pressed_result==initial+2 and current_hit_count()==pressed_result,{"start":initial,"at_release":pressed_result,"after_release":current_hit_count()})

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--out="):output=a.substr(6)
		if a.begins_with("--qa-resolution="):
			var parts:=a.trim_prefix("--qa-resolution=").split("x")
			if parts.size()==2:resolution=Vector2i(int(parts[0]),int(parts[1]))
	farm=root.get_node("Farm")
	
	
	var data_dir:=path_key(OS.get_user_data_dir())
	output=str(farm.save_dir).get_base_dir()
	if not farm.test_mode or not ("--test" in args) or not Array(args).any(func(arg):return arg.begins_with("--save-dir=")) or not data_dir.begins_with(path_key(output)+"/") or not DirAccess.get_files_at(farm.save_dir).is_empty():
		push_error("QUEUE_QA isolation refused.")
		quit(2);return
	print("QUEUE_QA_START pid=",OS.get_process_id()," display=",DisplayServer.get_name())
	root.mode=Window.MODE_WINDOWED
	root.borderless=true
	root.size=resolution
	farm.new_farm()
	farm.skip_next_intro=true
	farm.coins=2200
	forge=farm.smithy
	if change_scene_to_file("res://scenes/main.tscn")!=OK:quit(3);return
	await scene_changed
	game=current_scene
	var ready_:=false
	for i in 600:
		await process_frame
		if game.get("_world_ready")==true:
			ready_=true;break
	if not ready_:push_error("Main not ready");quit(3);return
	if game.field_control.active:game.toggle_field_mode()
	bench=game.forge_station
	await wait_frames(8)
	if not bench.enter(true):quit(4);return
	root.grab_focus()
	await wait_frames(5)
	note("exact requested window dimensions",root.size==resolution,{"actual":str(root.size),"requested":str(resolution)})
	for frenzy: bool in [false,true]:
		for surface: String in ["hammer","sword"]:
			await exercise(frenzy,surface)
	await original_idle_hold("hammer")
	await original_idle_hold("sword")
	forge.manual_frenzy=false
	bench.leave()
	await wait_frames(15)
	note("forge exit clears active worksite",not bench.active)
	var f:=FileAccess.open(output.path_join("formal_qa.json"),FileAccess.WRITE)
	if f==null:quit(5);return
	f.store_string(JSON.stringify({"pid":OS.get_process_id(),"display":DisplayServer.get_name(),"resolution":str(resolution),"checks":checks,"failures":failures},"  "))
	f.close()
	print("QUEUE_QA_DONE failures=",failures)
	quit(0 if failures.is_empty() else 6)
