extends CanvasLayer
## Transient NPC caption in the root canvas; does not capture focus or camera input.

const LINE_SECONDS := 4.8
const EDGE := 18.0
const POINTER := 11.0
const GAP := 18.0
const MAX_WIDTH := 386.0
const PAD_X := 16.0
const PAD_TOP := 9.0
const PAD_BOTTOM := 12.0
const LINE_GAP := 2.0
const INK := Color("#292923")
const PAPER := Color("#fff3da")
const RIM := Color("#c4a977")
const STERN_PAPER := Color("#faeee2")
const STERN_RIM := Color("#ae8374")

var _camera: Camera3D
var _anchor: Node3D
var _card: Panel
var _speaker: Label
var _line: Label
var _tail: Polygon2D
var _tail_edge: Polygon2D
var _remaining := 0.0
var _desirable_width := 0.0
var _layout_width := 0.0
var _normal := StyleBoxFlat.new()
var _stern := StyleBoxFlat.new()


func _ready() -> void:
	name = "CasinoDialogueBubble"
	layer = 142
	_card = Panel.new()
	_card.name = "Paper"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for style in [_normal, _stern]:
		style.bg_color = PAPER if style == _normal else STERN_PAPER
		style.border_color = RIM if style == _normal else STERN_RIM
		style.set_border_width_all(1)
		style.set_corner_radius_all(12)
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 9
		style.content_margin_bottom = 12
		style.shadow_color = Color("#25221c42")
		style.shadow_size = 7
		style.shadow_offset = Vector2(0, 3)
		style.corner_detail = 8
	add_child(_card)
	# Bundled, readable CJK font instead of relying on a specific Windows font.
	var face := preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
	_speaker = Label.new()
	_speaker.name = "Speaker"
	_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.add_theme_font_override("font", face)
	_speaker.add_theme_font_size_override("font_size", 18)
	_speaker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_card.add_child(_speaker)
	_line = Label.new()
	_line.name = "DialogueText"
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_theme_font_override("font", face)
	_line.add_theme_font_size_override("font_size", 21)
	_line.add_theme_color_override("font_color", INK)
	_line.add_theme_constant_override("line_spacing", int(LINE_GAP))
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.accessibility_live = AccessibilityServer.LIVE_POLITE
	_card.add_child(_line)
	_tail_edge = Polygon2D.new()
	_tail_edge.name = "PointerEdge"
	_card.add_child(_tail_edge)
	_tail = Polygon2D.new()
	_tail.name = "Pointer"
	_card.add_child(_tail)
	clear()


func show_line(camera: Camera3D, anchor: Node3D, speaker: String, line: String, stern := false) -> void:
	clear()
	if _card == null or not is_instance_valid(camera) or not is_instance_valid(anchor):
		return
	if not camera.is_inside_tree() or not anchor.is_inside_tree() or line.strip_edges().is_empty():
		return
	_camera = camera
	_anchor = anchor
	_anchor.tree_exiting.connect(clear, CONNECT_ONE_SHOT)
	_speaker.text = speaker.strip_edges()
	_speaker.visible = not _speaker.text.is_empty()
	_speaker.add_theme_color_override("font_color", Color("#774332") if stern else Color("#5d4b30"))
	_line.text = line.strip_edges()
	_line.accessibility_name = _line.text if _speaker.text.is_empty() else _speaker.text + "：" + _line.text
	_card.add_theme_stylebox_override("panel", _stern if stern else _normal)
	_tail.color = STERN_PAPER if stern else PAPER
	_tail_edge.color = STERN_RIM if stern else RIM
	var body_width := _line.get_theme_font("font").get_string_size(_line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var name_width := _speaker.get_theme_font("font").get_string_size(_speaker.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	_desirable_width = clampf(ceilf(maxf(body_width, name_width)) + 34.0, 224.0, MAX_WIDTH)
	# A longer authored line gets enough time to finish reading.
	_remaining = clampf(_line.text.length() * .105 + 1.35, LINE_SECONDS, 8.5)
	_layout_width = 0.0
	_place()
	set_process(true)


func clear() -> void:
	if is_instance_valid(_anchor) and _anchor.tree_exiting.is_connected(clear):
		_anchor.tree_exiting.disconnect(clear)
	_anchor = null
	_camera = null
	_remaining = 0.0
	set_process(false)
	if _card != null:
		_card.hide()


func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0 or not is_instance_valid(_camera) or not is_instance_valid(_anchor):
		clear()
		return
	if not _camera.is_inside_tree() or not _anchor.is_inside_tree():
		clear()
		return
	_place()


func _place() -> void:
	var screen := get_viewport().get_visible_rect().size
	if screen.x < EDGE * 2.0 + 1.0 or screen.y < 70.0:
		_card.hide()
		return
	var width := minf(_desirable_width, screen.x - EDGE * 2.0)
	if not is_equal_approx(width, _layout_width):
		_layout_width = width
		_measure_card(width)
	var card_size := _card.size
	var head := _projected_speaker(screen)
	var box := Rect2(Vector2.ONE * EDGE, screen - Vector2.ONE * EDGE * 2.0)
	var pinned := head.is_finite() and box.grow(3.0).has_point(head)
	var underline := pinned and head.y < EDGE + card_size.y + GAP
	var desired := Vector2((screen.x - card_size.x) * .5, screen.y * .82 - card_size.y * .5)
	if pinned:
		desired.x = head.x - card_size.x * .5
		desired.y = head.y + GAP if underline else head.y - GAP - card_size.y
	_card.position = Vector2(
		clampf(desired.x, EDGE, maxf(EDGE, screen.x - EDGE - card_size.x)),
		clampf(desired.y, EDGE, maxf(EDGE, screen.y - EDGE - card_size.y))
	).round()
	if pinned:
		var seam_x := clampf(head.x - _card.position.x, 20.0, card_size.x - 20.0)
		var direction := -1.0 if underline else 1.0
		var seam := Vector2(seam_x, 0.0 if underline else card_size.y)
		_tail_edge.polygon = PackedVector2Array([seam + Vector2(-9, -direction), seam + Vector2(9, -direction), seam + Vector2(0, direction * POINTER)])
		_tail.polygon = PackedVector2Array([seam + Vector2(-7, -direction * 2), seam + Vector2(7, -direction * 2), seam + Vector2(0, direction * (POINTER - 2.0))])
	_tail.visible = pinned
	_tail_edge.visible = pinned
	_card.show()


func _measure_card(width: float) -> void:
	# A label initially laid out at its one-glyph minimum can report one
	# wrapped line per glyph. Let the final width drive wrapping synchronously;
	# a plain Panel then uses that actual height instead of a stale VBox minimum.
	var content_width := maxf(1.0, width - PAD_X * 2.0)
	var top := PAD_TOP
	if _speaker.visible:
		var heading_height := float(_speaker.get_line_height())
		_speaker.position = Vector2(PAD_X, top)
		_speaker.size = Vector2(content_width, heading_height)
		top += heading_height + LINE_GAP
	_line.position = Vector2(PAD_X, top)
	_line.size.x = content_width
	var rows := maxi(1, _line.get_line_count())
	var body_height := float(_line.get_line_height()) * rows + LINE_GAP * (rows - 1)
	_line.size.y = body_height
	_card.size = Vector2(width, ceilf(top + body_height + PAD_BOTTOM))


func _projected_speaker(screen: Vector2) -> Vector2:
	var point := _anchor.global_position
	if _camera.is_position_behind(point):
		return Vector2.INF
	var source := _camera.get_viewport()
	var local_size := source.get_visible_rect().size
	if local_size.x < 1.0 or local_size.y < 1.0:
		return Vector2.INF
	var projected := _camera.unproject_position(point)
	if source == get_viewport():
		return projected
	var host := source.get_parent() as SubViewportContainer
	if host != null:
		# Convert through the SubViewportContainer, not the OS window's physical pixels.
		return host.get_global_transform_with_canvas() * (projected * host.size / local_size)
	return projected * screen / local_size