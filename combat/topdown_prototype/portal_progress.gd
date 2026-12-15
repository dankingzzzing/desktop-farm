extends Node3D

var run: Node3D
var viewport: SubViewport
var graphic: Sprite3D
var meter: ProgressBar
var label: Label
var fill: StyleBoxFlat
var shown := 0.0

func build(expedition: Node3D) -> void:
	run = expedition
	viewport = SubViewport.new()
	viewport.size = Vector2i(520, 110)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var card := PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_theme_stylebox_override("panel", style(Color("#203a36"), Color("#e8ce8b"), 14))
	viewport.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	card.add_child(stack)
	meter = ProgressBar.new()
	meter.custom_minimum_size.y = 29
	meter.max_value = 1
	meter.show_percentage = false
	meter.add_theme_stylebox_override("background", style(Color("#3b514a"),Color("#142d2a"),0))
	fill = style(Color("#f4c767"),Color("#f7de9b"),0)
	meter.add_theme_stylebox_override("fill",fill)
	stack.add_child(meter)
	label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color("#fff5d3"))
	stack.add_child(label)
	graphic = Sprite3D.new()
	graphic.texture = viewport.get_texture()
	graphic.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	graphic.pixel_size = 0.0072
	graphic.no_depth_test = true
	graphic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(graphic)
	graphic.hide()

func style(tint: Color, edge: Color, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = tint
	box.border_color = edge
	box.set_corner_radius_all(7)
	box.set_border_width_all(3)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box

func _process(delta: float) -> void:
	var charging: bool = run.phase == run.Phase.CHARGING
	var open: bool = run.phase == run.Phase.OPEN
	var showing := charging or open
	if graphic.visible != showing:
		graphic.visible = showing
		viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if showing else SubViewport.UPDATE_DISABLED
	if not showing:
		shown = 0.0
		return
	var progress: float = run.progress_fraction()
	var paused: bool = charging and not run.in_portal_range()
	shown = progress if paused or open else lerpf(shown, progress, 1.0 - exp(-delta*16.0))
	meter.value = shown
	fill.bg_color = Color("#a9e7b3") if open else (Color("#efd0a1") if paused else Color("#f4c767"))
	label.text = "%d%%   ·   剩余 %.1f 秒" % [floori(progress*100.0),run.CHARGE_SECONDS-run.charged]

