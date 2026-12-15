extends SceneTree

const SCREEN := "res://combat/topdown_prototype/expedition_hub/expedition_hub.tscn"
const ROSTERS := [[&"Crab",&"Alien",&"Alien_Tall"],[&"Pig",&"Mushroom",&"Deer"],[&"Ghost",&"Demon"]]
const RUN := preload("res://combat/topdown_prototype/expedition_run.gd")
var hub: Node
var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("verify")

func check(condition: bool, detail: String) -> void:
	passed += int(condition)
	failed += int(not condition)
	print("CHECK ",detail," ","PASS" if condition else "FAIL")

func step(frames: int) -> void:
	for index in frames:
		await physics_frame

func key(code: Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		root.push_input(event)

func click(button: Button) -> void:
	if DisplayServer.get_name() == "headless":
		button.pressed.emit()
		return
	var at := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion,true)
	await process_frame
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = pressed
		root.push_input(event,true)
		await process_frame

func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var target := OS.get_environment("HUB_SHOTS").path_join(name+".png")
	check(root.get_texture().get_image().save_png(target)==OK,"Vulkan screenshot "+name)

func move_player(arena: Node3D, at: Vector3) -> void:
	arena.player.position = at+Vector3.UP*.07
	arena.player.velocity = Vector3.ZERO

func verify() -> void:
	root.size = Vector2i(1280,720)
	hub = load(SCREEN).instantiate()
	root.add_child(hub)
	await step(8)
	check(hub.menu.visible and hub.map_buttons.size()==3 and hub.arena==null,"three map selections on startup")
	if DisplayServer.get_name() != "headless":
		check(hub.grid.columns==3,"wide selection grid")
		await capture("01-hub")
		root.size = Vector2i(650,700)
		await step(10)
		check(hub.grid.columns==1,"narrow selection scrolls vertically")
		await capture("02-narrow")
		root.size = Vector2i(1280,720)
		await step(10)
	for index in ROSTERS.size():
		await verify_map(index)
	await defeat_return()
	print("HUB passed=",passed," failed=",failed)
	quit(failed)

func verify_map(index: int) -> void:
	var tag := "Map0%d" % (index+1)
	if is_instance_valid(hub.arena):
		check(false,tag+" cannot start with old map still mounted")
		return
	if index%2 == 0:
		await click(hub.map_buttons[index])
	else:
		key(KEY_2)
	await step(12)
	var arena: Node3D = hub.arena
	check(is_instance_valid(arena) and not hub.menu.visible,tag+" opens with live input")
	if not is_instance_valid(arena):
		return
	check(arena.scene_file_path==hub.ENTRIES[index]["path"] and arena.matchup==ROSTERS[index],tag+" original scene and roster")
	check(arena.run.charge_radius==4.0 and arena.run.CHARGE_SECONDS==15.0 and arena.enemies.size()==3,tag+" initial enemies and portal rules")
	hub.return_to_menu()
	check(hub.arena==arena and not hub.return_button.visible,tag+" active expedition requires normal retreat")
	var nav: RID = arena.region.get_navigation_map()
	var start := NavigationServer3D.map_get_closest_point(nav,arena.player.position)
	var finish := NavigationServer3D.map_get_closest_point(nav,arena.run.portal)
	var route := NavigationServer3D.map_get_path(nav,start,finish,true)
	check(route.size()>1 and route[-1].distance_to(finish)<.3,tag+" live navigation connects spawn to portal")
	await capture("map0%d-running" % (index+1))
	for foe in arena.enemies:
		foe.set_physics_process(false)
	arena.reinforcements.set_physics_process(false)
	move_player(arena,arena.run.entrance)
	await step(4)
	key(KEY_E)
	await step(5)
	check(arena.run.result==&"retreated" and hub.return_button.visible,tag+" pickup retreat uses existing result")
	key(KEY_B)
	await step(4)
	check(arena.run.phase==RUN.Phase.ENTRANCE and hub.return_button.visible,tag+" B returns to local entrance")
	key(KEY_E)
	await step(8)
	check(arena.run.active() and arena.enemies.size()==3 and not hub.return_button.visible,tag+" E starts clean run")
	for foe in arena.enemies:
		foe.set_physics_process(false)
	arena.reinforcements.set_physics_process(false)
	move_player(arena,arena.run.portal+Vector3.LEFT*4.15)
	await step(5)
	key(KEY_E)
	check(arena.run.phase==RUN.Phase.EXPLORE,tag+" E rejects out-of-range portal")
	move_player(arena,arena.run.portal+Vector3.LEFT*.75)
	await step(5)
	key(KEY_E)
	await step(915)
	check(arena.run.phase==RUN.Phase.OPEN and arena.run.charged==15.0,tag+" 15-second portal charge")
	key(KEY_E)
	await step(6)
	check(arena.run.result==&"success" and hub.return_button.visible,tag+" E extracts and opens selection return")
	await capture("map0%d-result" % (index+1))
	var old: WeakRef = weakref(arena)
	await click(hub.return_button)
	await step(8)
	check(hub.menu.visible and hub.arena==null and old.get_ref()==null,tag+" returns to menu and disposes old map")
	check(hub.map_buttons[index].has_focus(),tag+" selection focus restored")



func defeat_return() -> void:
	if is_instance_valid(hub.arena):
		return
	key(KEY_3)
	await step(8)
	if not is_instance_valid(hub.arena):
		check(false,"Map03 can be selected again")
		return
	check(hub.arena.run.active() and hub.arena.run.kills==0,"Map03 can be selected again with fresh run state")
	hub.arena.end_battle()
	await step(4)
	check(hub.arena.run.result==&"defeated" and hub.return_button.visible,"defeat displays return to selection")
	await click(hub.return_button)
	await step(5)
	check(hub.menu.visible and hub.arena==null,"defeat can return to selection")
