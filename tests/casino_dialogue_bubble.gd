extends SceneTree
## Executable component regression; no wallet, farm writes, or persistent player profile.
const Bubble := preload("res://scripts/casino_dialogue_bubble.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	print("CASINO_DIALOGUE_BUBBLE_PID ", OS.get_process_id())
	create_timer(9.0).timeout.connect(func(): quit(90))
	call_deferred("_run")


func _expect(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
	print("PASS " if value else "FAIL ", message)


func _frames(count := 3) -> void:
	for i in count:
		await process_frame


func _run() -> void:
	var host := SubViewportContainer.new()
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.position = Vector2(40, 30)
	host.size = Vector2(740, 420)
	host.stretch = true
	host.stretch_shrink = 2
	root.add_child(host)
	var world := SubViewport.new()
	world.own_world_3d = true
	host.add_child(world)
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.make_current()
	var actor := Marker3D.new()
	actor.position = Vector3(0.0, .12, -4.0)
	world.add_child(actor)
	var bubble := Bubble.new()
	root.add_child(bubble)
	await _frames()
	var card := bubble.get_node("Paper") as Panel
	var speaker := card.find_child("Speaker", true, false) as Label
	var text_label := card.find_child("DialogueText", true, false) as Label
	var tail := card.get_node("Pointer") as Polygon2D
	_expect(not card.visible and not bubble.is_processing(), "idle is invisible and has no draw loop")
	bubble.show_line(camera, actor, "赤狐", "窗边安静些，能看见河面。")
	await _frames()
	_expect(card.visible and bubble.is_processing(), "line appears on invocation")
	_expect(spatial_bounds(card).has_area() and root.get_visible_rect().encloses(spatial_bounds(card)), "first line remains inside window")
	_expect(speaker.text == "赤狐" and text_label.text == "窗边安静些，能看见河面。", "distinct CJK roles and readable body")
	_expect(text_label.accessibility_name == "赤狐：窗边安静些，能看见河面。" and text_label.accessibility_live == AccessibilityServer.LIVE_POLITE, "complete polite screen-reader label")
	_expect(tail.visible and tail.polygon.size() == 3, "on-screen speaker gets a pointer")
	var expected := host.get_global_transform_with_canvas() * (camera.unproject_position(actor.global_position) * host.size / Vector2(world.size))
	_expect(absf(card.position.x + tail.polygon[2].x - expected.x) <= 2.0, "projection accounts for offset host and 2x subviewport resolution")
	_expect(card.mouse_filter == Control.MOUSE_FILTER_IGNORE and speaker.mouse_filter == Control.MOUSE_FILTER_IGNORE and text_label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "all overlay controls ignore pointer")
	var last_position := card.position
	actor.position.x += .9
	await _frames()
	_expect(card.position.x > last_position.x + 20.0, "dialogue tracks the speaking 3D marker without focus changes")
	actor.position = Vector3(0.0, 0.0, 5.0)
	await _frames()
	var screen := root.get_visible_rect().size
	_expect(card.visible and not tail.visible and absf(spatial_bounds(card).get_center().x - screen.x * .5) <= 2.0 and card.position.y > screen.y * .6, "behind-camera speaker gets lower-screen caption only")
	actor.position = Vector3(1000.0, 0.0, -3.0)
	await _frames()
	_expect(not tail.visible and root.get_visible_rect().encloses(spatial_bounds(card)), "off-screen speaker does not pin to screen edge")
	actor.position.x = 0.0
	actor.position.y = 1.9
	await _frames()
	_expect(tail.visible and tail.polygon[2].y < 0.0 and root.get_visible_rect().encloses(spatial_bounds(card)), "near top speaker flips pointer with safe margins")
	bubble.show_line(camera, actor, "星厅荷官", "这一句故意写得稍微有一点长，用来检查画面缩放的时候文字可以换行，不会把明确的楼层提醒切掉，也不会遮住玩家准星。", true)
	await _frames(6)
	var stern_style := card.get_theme_stylebox("panel") as StyleBoxFlat
	_expect(stern_style.bg_color == Bubble.STERN_PAPER and text_label.get_line_count() >= 2 and root.get_visible_rect().encloses(spatial_bounds(card)), "stern is gently distinct, and longer CJK stays wrapped and visible")
	_expect(card.size.y < 190.0 and text_label.size.y <= card.size.y, "wrapped panel remains compact after settling")
	bubble.clear()
	bubble.show_line(camera, actor, "电梯门卫", "站住。没带银穗卡？先去一楼前台办。", true)
	var first_height := card.size.y
	_expect(card.visible and first_height <= 112.0 and text_label.get_line_count() <= 3, "real denied line is compact before its first drawing frame")
	await _frames()
	_expect(is_equal_approx(card.size.y, first_height), "no one-frame oversized panel or height snap")
	bubble.show_line(camera, actor, "电梯门卫", "卡验过了。里面请！")
	_expect(card.size.y <= first_height, "short replacement shrinks without waiting for auto-layout")
	_expect(card.modulate.a == 1.0, "no fade, flashing or movement animation required")
	var obsolete := actor
	actor = Marker3D.new()
	actor.position.z = -4.0
	world.add_child(actor)
	bubble.show_line(camera, actor, "工坊技工", "换了个说话人。")
	obsolete.free()
	_expect(card.visible and speaker.text == "工坊技工", "exiting old speaker cannot clear replacement line")
	actor.free()
	_expect(not card.visible and not bubble.is_processing(), "active speaker exiting clears immediately")
	actor = Marker3D.new()
	actor.position.z = -4.0
	world.add_child(actor)
	bubble.show_line(camera, actor, "引位员", "请慢走。")
	bubble._process(Bubble.LINE_SECONDS + 0.1)
	_expect(not card.visible and not bubble.is_processing(), "expired line releases update loop")
	bubble.show_line(camera, actor, "引位员", "今晚风很轻。")
	bubble.clear()
	_expect(not card.visible and not bubble.is_processing(), "explicit close is idempotent")
	bubble.clear()
	bubble.show_line(camera, actor, "引位员", "   ")
	_expect(not card.visible, "empty line never leaves a ghost label")
	bubble.free()
	host.free()
	print("CASINO_DIALOGUE_BUBBLE_RESULT ", checks-failures, "/", checks)
	quit(0 if failures == 0 else 1)


func spatial_bounds(control: Control) -> Rect2:
	return Rect2(control.position, control.size)
