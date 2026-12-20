extends VBoxContainer
## The room controller supplies authoritative access states and revalidates on travel.
## All destinations use standard Buttons: mouse, keyboard, gamepad and accessibility.
signal floor_chosen(level: int)

const GOLD := Color("#efd29a")
const CREAM := Color("#fff6df")
const SOFT := Color("#c7d3c7")
const QUIET := Color("#abbbb3")
const ROOM_NAMES := ["旧工棚街机厅","绯绒读书会","星穹观测厅"]
const TABLES := ["骰桌与弹珠机","牌桌与寻花茶盏","轮盘与星轨木驹"]
var _keys: Dictionary = {}

func configure(current_floor: int, assets: int, floors: Array, back: Button) -> void:
	name = "CasinoLiftPicker"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 7)
	var meter := PanelContainer.new()
	meter.name = "CasinoLiftReadout"
	meter.add_theme_stylebox_override("panel", _plate(Color("#1a302d"), Color("#54746a"), 8, 10))
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(meter)
	var meter_line := _row(meter, 10)
	var floor_display := _label(meter_line, "%dF" % current_floor, GOLD, 28, "LiftCurrentFloor")
	floor_display.custom_minimum_size.x = 46
	var captions := VBoxContainer.new()
	captions.add_theme_constant_override("separation", 1)
	captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	captions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter_line.add_child(captions)
	_label(captions, "当前停靠 · %s" % ROOM_NAMES[clampi(current_floor-1,0,2)], CREAM, 17)
	_label(captions, "可用资产 %s  ·  金币与筹码合计" % _amount(assets), SOFT, 15)
	var levels := {}
	for i in floors.size():
		if floors[i] is Dictionary:
			var data: Dictionary = floors[i]
			var number := int(data.get("floor",i+1))
			if number >= 1 and number <= 3:
				levels[number] = data
	var available: Array[Button] = []
	for number: int in [3,2,1]:
		if not levels.has(number):
			continue
		var button := _key(number,current_floor,assets,levels[number])
		_keys[number] = button
		if not button.disabled:
			available.append(button)
	_label(self, "点楼层或按 1 / 2 / 3 选层；Esc 关闭。未开放楼层可询问实体电梯旁的门卫。", SOFT, 15)
	# Confine up/down to operational keys; tab still reaches Close and Return.
	for i in available.size():
		var key := available[i]
		key.focus_neighbor_top = key.get_path_to(available[maxi(i-1,0)])
		key.focus_neighbor_bottom = key.get_path_to(available[mini(i+1,available.size()-1)])
	var preferred: Button = null
	for number in range(current_floor+1,4):
		var candidate: Button = _keys.get(number)
		if candidate and not candidate.disabled:
			preferred = candidate
			break
	if not preferred and not available.is_empty():
		preferred = available[0]
	if preferred:
		preferred.grab_focus()
	elif is_instance_valid(back):
		back.grab_focus()

func _key(number: int, current_floor: int, assets: int, data: Dictionary) -> Button:
	var current := number == current_floor
	var unlocked := bool(data.get("unlocked",false))
	var state := "本层" if current else ("可前往" if unlocked else "未开放")
	var minimum := int(data.get("asset_min",0))
	var threshold := "自由进入" if minimum == 0 else "门槛 %s" % _amount(minimum)
	var remaining := maxi(0, minimum - assets)
	var detail: String = threshold if unlocked or current or remaining == 0 else "还差 %s" % _amount(remaining)
	var card: String = str(data.get("membership",""))
	if not unlocked and not current and remaining == 0 and not card.is_empty() and not bool(data.get("has_card",false)):
		detail = "前台办%s" % card
	elif unlocked and number < current_floor:
		detail = "可自由下楼"
	var button := Button.new()
	button.name = "CasinoLiftFloor%d" % number
	button.custom_minimum_size.y = 72
	button.disabled = current or not unlocked
	button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW if button.disabled else Control.CURSOR_POINTING_HAND
	button.tooltip_text = "%dF %s · %s · %s%s" % [number,ROOM_NAMES[number-1],state,threshold,(" · "+detail) if detail!=threshold else ""]
	button.accessibility_name = button.tooltip_text
	button.add_theme_stylebox_override("normal",_plate(Color("#253933"),Color("#698077"),9,0))
	button.add_theme_stylebox_override("hover",_plate(Color("#34483d"),GOLD,9,0))
	button.add_theme_stylebox_override("pressed",_plate(Color("#435343"),GOLD,9,0))
	button.add_theme_stylebox_override("disabled",_plate(Color("#253b35") if current else Color("#222d2c"),Color("#739385") if current else Color("#49534f"),9,0))
	var focus := _plate(Color.TRANSPARENT,GOLD,9,0)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus",focus)
	add_child(button)
	var line := _row(button, 12)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 12
	line.offset_right = -12
	line.offset_top = 5
	line.offset_bottom = -5
	var medallion := PanelContainer.new()
	medallion.custom_minimum_size = Vector2(42,42)
	medallion.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medallion.add_theme_stylebox_override("panel", _plate(Color("#d3b97e") if current else Color("#172322"),GOLD if current or unlocked else Color("#657069"),12,2))
	line.add_child(medallion)
	var digit := _label(medallion,str(number),Color("#203329") if current else (CREAM if unlocked else QUIET),24)
	digit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 0)
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(group)
	_label(group,ROOM_NAMES[number-1],CREAM if current or unlocked else SOFT,19,"LiftFloorTitle")
	_label(group,TABLES[number-1],SOFT,15,"LiftTableTypes")
	var status := VBoxContainer.new()
	status.add_theme_constant_override("separation", 0)
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(status)
	var label := _label(status,state,Color("#b5dfcd") if current else (GOLD if unlocked else QUIET),17,"LiftState")
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var req := _label(status,detail,SOFT,15,"LiftRequirement")
	req.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	button.pressed.connect(_choose.bind(number))
	return button

func _choose(level: int) -> void:
	var b: Button = _keys.get(level)
	if b and not b.disabled and is_visible_in_tree():
		floor_chosen.emit(level)

func _shortcut_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo or key.alt_pressed or key.ctrl_pressed or key.meta_pressed:
		return
	var code := key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	var number := 0
	if code >= KEY_1 and code <= KEY_3:
		number = int(code)-int(KEY_1)+1
	elif code >= KEY_KP_1 and code <= KEY_KP_3:
		number = int(code)-int(KEY_KP_1)+1
	if _keys.has(number):
		get_viewport().set_input_as_handled()
		_choose(number)

func _row(parent: Node, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",gap)
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	return row

func _label(parent: Node, message: String, color: Color, sz: int, key: String="") -> Label:
	var label := Label.new()
	if not key.is_empty(): label.name=key
	label.text=message
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",sz)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func _plate(fill: Color, edge: Color, radius: int, pad: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color=fill
	box.border_color=edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left=pad
	box.content_margin_right=pad
	box.content_margin_top=pad
	box.content_margin_bottom=pad
	return box

func _amount(value: int) -> String:
	var raw:=str(value)
	var parts:=PackedStringArray()
	while raw.length()>3:
		parts.insert(0,raw.right(3))
		raw=raw.left(-3)
	parts.insert(0,raw)
	return ",".join(parts)
