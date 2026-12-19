extends SceneTree
## Matched first-person art captures, with the production visit's eye height,
## FOV and near plane. Run using an empty --test --save-dir= fixture.
## This tests rendering only; casino_staff_lift.gd tests physical navigation.
const ART := preload("res://scripts/casino_art.gd")
const EYE_HEIGHT := 1.33
const FOV := 68.0
const VIEWS := {
	"room": [Vector3(0.0, EYE_HEIGHT, 6.9), Vector3(1.3, 1.62, -6.8)],
	"wing": [Vector3(3.68, EYE_HEIGHT, 1.90), Vector3(7.0, 1.42, -5.20)],
}

const DETAILS := {
	1: [Vector3(-7.42, EYE_HEIGHT, -1.68), Vector3(-7.34, 1.53, -4.91)],
	3: [Vector3(-9.80, EYE_HEIGHT, -6.91), Vector3(-12.56, 2.38, -13.40)],
}

var farm: Node
var evaluations := 0
var successes := 0

func _initialize() -> void:
	print("CASINO_STYLE_PID ", OS.get_process_id())
	create_timer(80.0).timeout.connect(func(): quit(90))
	call_deferred("_run")

func verify(condition: bool, description: String) -> bool:
	evaluations += 1
	if condition:
		successes += 1
		print("STYLE_OK ", description)
	else:
		push_error(description)
	return condition

func sample(cam: Camera3D, mark: String, waypoints: Array) -> void:
	cam.position = waypoints[0]
	cam.look_at(waypoints[1], Vector3.UP)
	for i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not verify(image != null and not image.is_empty() and image.get_width() >= 800 and image.get_height() >= 450, mark + " native viewport"):
		return
	var values := PackedFloat32Array()
	for row in range(2, 18):
		for column in range(2, 30):
			var x := roundi(float(image.get_width() - 1) * column / 32.0)
			var y := roundi(float(image.get_height() - 1) * row / 20.0)
			values.append(image.get_pixel(x, y).get_luminance())
	values.sort()
	var span := values[roundi((values.size() - 1) * .98)] - values[roundi((values.size() - 1) * .02)]
	var coverage := 0
	for value in values:
		if value > .04:
			coverage += 1
	print("STYLE_FRAME %s image=%dx%d luma_span=%.3f visible_pixels=%.1f%% draw_calls_total=%d" % [
		mark, image.get_width(), image.get_height(), span, 100.0 * coverage / values.size(),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	verify(span > .13 and coverage * 2 >= values.size(), mark + " non-blank, visible contrast")
	verify(image.save_png(farm.save_dir.path_join(mark + ".png")) == OK, mark + " saved")

func _run() -> void:
	farm = root.get_node("Farm")
	var supplied := Array(OS.get_cmdline_user_args()).any(func(argument): return argument.begins_with("--save-dir="))
	if not farm.test_mode or not supplied or farm.save_dir == OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
		push_error("An explicitly empty, isolated test save directory is required.")
		quit(2)
		return
	if DisplayServer.get_name() == "headless":
		push_error("Run with the native renderer; use casino_architecture.gd for headless testing.")
		quit(2)
		return
	var art := ART.new()
	root.add_child(art)
	var cam := Camera3D.new()
	cam.fov = FOV
	cam.near = .05
	art.add_child(cam)
	cam.make_current()
	for floor_id in range(1, 4):
		var stage: Node3D = art.build_floor(floor_id)
		art.add_child(stage)
		await process_frame
		for view_name: String in VIEWS:
			await sample(cam, "style_%df_%s" % [floor_id, view_name], VIEWS[view_name])
		if DETAILS.has(floor_id):
			await sample(cam, "style_%df_detail" % floor_id, DETAILS[floor_id])
		art.remove_child(stage)
		stage.free()
		await process_frame
	art.queue_free()
	await process_frame
	print("CASINO_STYLE_RESULT ", successes, "/", evaluations)
	quit(0 if successes == evaluations else 1)
