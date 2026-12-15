extends Node

const ENTRIES := [
	{
		"title": "Map01 · 工业运输检查站",
		"roster": "石钳蟹 · 圆头异客 · 高颈异客",
		"path": "res://combat/topdown_prototype/map01/whitebox_v2_4/map01_whitebox_v2_4.tscn",
		"image": "map01.webp",
		"accent": Color("#d69d70"),
	},
	{
		"title": "Map02 · 溪谷林场",
		"roster": "小野猪 · 蘑菇怪 · 林角鹿",
		"path": "res://combat/topdown_prototype/map02/map02.tscn",
		"image": "map02.webp",
		"accent": Color("#9abe77"),
	},
	{
		"title": "Map03 · 月影古代遗迹",
		"roster": "幽灵 · 小恶魔",
		"path": "res://combat/topdown_prototype/map03/map03.tscn",
		"image": "map03.webp",
		"accent": Color("#83c7bd"),
	},
]
const PREVIEW_DIR := "res://combat/topdown_prototype/expedition_hub/previews/"
const CREAM := Color("#f4ead1")
const INK := Color("#203a34")

var arena: Node3D
var menu: Control
var grid: GridContainer
var status: Label
var return_button: Button
var map_buttons: Array[Button] = []
var selected := 0

func _ready() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 20
	add_child(ui)
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(menu)
	build_menu()
	return_button = Button.new()
	return_button.text = "返回远征选择"
	return_button.custom_minimum_size = Vector2(238,62)
	return_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	return_button.offset_left = -119
	return_button.offset_right = 119
	return_button.offset_top = -91
	return_button.offset_bottom = -29
	style_button(return_button,Color("#d4bc7f"))
	return_button.pressed.connect(return_to_menu)
	ui.add_child(return_button)
	return_button.hide()
	get_viewport().size_changed.connect(adapt_menu)
	adapt_menu()
	map_buttons[0].grab_focus()

func _process(_delta: float) -> void:
	return_button.visible = is_instance_valid(arena) and not arena.run.active()

func _unhandled_key_input(event: InputEvent) -> void:
	if not menu.visible or not event.pressed or event.echo:
		return
	var index: int = event.physical_keycode-KEY_1
	if index >= 0 and index < ENTRIES.size():
		get_viewport().set_input_as_handled()
		open_map(index)

func open_map(index: int) -> void:
	if is_instance_valid(arena) or index < 0 or index >= ENTRIES.size():
		return
	var scene := load(ENTRIES[index]["path"]) as PackedScene
	if scene == null:
		status.text = "这张地图暂时无法加载。"
		status.show()
		return
	selected = index
	status.hide()
	menu.hide()
	arena = scene.instantiate() as Node3D
	add_child(arena)

func return_to_menu() -> void:
	if not is_instance_valid(arena) or arena.run.active():
		return
	var finished := arena
	arena = null
	finished.process_mode = Node.PROCESS_MODE_DISABLED
	remove_child(finished)
	finished.queue_free()
	return_button.hide()
	menu.show()
	map_buttons[selected].grab_focus()

func build_menu() -> void:
	var background := ColorRect.new()
	background.color = Color("#192d2a")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(background)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	menu.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left","top","right","bottom"]:
		margin.add_theme_constant_override("margin_"+side,20)
	scroll.add_child(margin)
	var center := CenterContainer.new()
	margin.add_child(center)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",19)
	center.add_child(content)
	content.add_child(label("俯视远征",54,CREAM))
	content.add_child(label("选择地图",25,Color("#c4ceab")))
	grid = GridContainer.new()
	grid.add_theme_constant_override("h_separation",14)
	grid.add_theme_constant_override("v_separation",14)
	content.add_child(grid)
	for index in ENTRIES.size():
		build_map_card(index)
	status = label("",17,Color("#efb695"))
	content.add_child(status)
	status.hide()

func build_map_card(index: int) -> void:
	var entry: Dictionary = ENTRIES[index]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",panel_style(Color("#29433b"),Color("#51675a"),12,12))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(card)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation",10)
	card.add_child(contents)
	var cover := TextureRect.new()
	cover.texture = load(PREVIEW_DIR+entry["image"]) as Texture2D
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.custom_minimum_size = Vector2(332,199)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contents.add_child(cover)
	contents.add_child(label(entry["title"],25,CREAM))
	contents.add_child(label(entry["roster"],20,Color("#d1d9bf")))
	var button := Button.new()
	button.text = "进入远征  %d" % (index+1)
	button.custom_minimum_size.y = 55
	style_button(button,entry["accent"])
	button.pressed.connect(open_map.bind(index))
	contents.add_child(button)
	map_buttons.append(button)

func adapt_menu() -> void:
	var window_width := get_window().size.x
	var viewport_size := get_viewport().get_visible_rect().size
	var narrow := window_width < 880
	grid.columns = 1 if narrow else 3
	# Keep text readable when the farm project scales its 1920px canvas into a narrow window.
	var ui_scale := clampf(.64*viewport_size.x/maxi(window_width,1),1.0,2.0) if narrow else 1.0
	menu.scale = Vector2.ONE*ui_scale
	menu.offset_right = viewport_size.x/ui_scale-viewport_size.x
	menu.offset_bottom = viewport_size.y/ui_scale-viewport_size.y

func label(value: String, font_size: int, tint: Color) -> Label:
	var line := Label.new()
	line.text = value
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size",font_size)
	line.add_theme_color_override("font_color",tint)
	return line

func style_button(button: Button, accent: Color) -> void:
	button.add_theme_font_size_override("font_size",24)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		button.add_theme_color_override(state,INK)
	button.add_theme_stylebox_override("normal",panel_style(accent,accent,7,8))
	button.add_theme_stylebox_override("hover",panel_style(accent.lightened(.16),CREAM,7,8))
	button.add_theme_stylebox_override("pressed",panel_style(accent.darkened(.12),accent,7,8))
	var focus := panel_style(Color.TRANSPARENT,CREAM,8,0)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus",focus)

func panel_style(fill: Color, border: Color, radius: int, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	return style


