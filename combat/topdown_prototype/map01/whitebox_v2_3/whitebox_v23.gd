extends "res://combat/topdown_prototype/map01/whitebox_v2_2/whitebox_v22.gd"

const Yard := preload("res://combat/topdown_prototype/map01/whitebox_v2_3/layout_v23.gd")
const READ_RANGE := 2.1
const RECORDS := [
	[Vector3(-1.4,0,25.3), "已扣货单", "月亮邮戳仍贴在货箱上。检查记录写着「暂扣」，交接一栏留白。"],
	[Vector3(19.0,0,-5.1), "停用装卸机", "机械停在半程，维修签提示先核对封锁记录。"],
	[Vector3(21.4,0,-14.9), "防御系统日志", "封锁仍有效。记录末尾的古印纹样，与货单封签上的图样一致。"]
]

var record_panel: PanelContainer
var record_text: Label
var record_left := 0.0

func build_map() -> void:
	super.build_map()
	site.add_child(Yard.new())
	for index in RECORDS.size():
		var marker := Label3D.new()
		marker.text = "◇ %s" % RECORDS[index][1]
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.pixel_size = .008
		marker.font_size = 32
		marker.modulate = Color("#ffe2a6")
		site.add_child(marker)
		marker.position = RECORDS[index][0] + Vector3.UP * .65

func _ready() -> void:
	super._ready()
	record_panel = PanelContainer.new()
	record_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	record_panel.add_theme_stylebox_override("panel", hud.card(Color("#243e37"), Color("#e4c681"), 12))
	hud.add_child(record_panel)
	record_text = hud.add_line(record_panel, "", 20)
	record_text.add_theme_color_override("font_color", Color("#fff2cb"))
	record_panel.hide()

func nearby_record() -> int:
	var closest := READ_RANGE
	var selected := -1
	for index in RECORDS.size():
		var at: Vector3 = RECORDS[index][0]
		var distance: float = run.distance_to(at)
		if distance > closest:
			continue
		var ray := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * .6, at + Vector3.UP * .6, 1)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			selected = index
			closest = distance
	return selected

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY_E and investigation_available():
		var index := nearby_record()
		if index >= 0:
			record_text.text = "%s\n%s" % [RECORDS[index][1], RECORDS[index][2]]
			record_left = 6.0
			get_viewport().set_input_as_handled()
			return
	super._unhandled_key_input(event)

func investigation_available() -> bool:
	return run.active() and run.distance_to(run.entrance) > run.INTERACT_RADIUS and not run.in_portal_range()

func _process(delta: float) -> void:
	super._process(delta)
	record_left = maxf(0.0, record_left - delta)
	record_panel.hide()
	if not investigation_available():
		return
	var index := nearby_record() if record_left == 0.0 else -1
	if index >= 0:
		record_text.text = "按 E 调查 · %s" % RECORDS[index][1]
	if record_left > 0.0 or index >= 0:
		record_panel.reset_size()
		record_panel.position = Vector2((get_viewport().get_visible_rect().size.x-record_panel.size.x)*.5,
			get_viewport().get_visible_rect().size.y-record_panel.size.y-20.0)
		record_panel.show()

func reset_fight(count: int) -> void:
	record_left = 0.0
	super.reset_fight(count)
