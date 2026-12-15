extends Control

const WarningOverlay = preload("res://combat/maps/expedition_warning_overlay.gd")
const Food = preload("res://combat/maps/expedition_supplies.gd")

var vitals: Label
var weapons: Array[Label] = []
var dishes: Array[Label] = []
var tools: Label
var clock: Label
var objective: Label
var health_meter: ProgressBar
var portal_meter: ProgressBar
var dodge_meter: ProgressBar
const EnemyHealth = preload("res://combat/ui/enemy_health_overlay.gd")
const Bar = preload("res://combat/ui/enemy_health_bar.gd")
var enemy_health := EnemyHealth.new()
var boss_panel: PanelContainer
var boss_health: Bar
var boss_poise: Bar
var boss_health_text: Label
var boss_poise_text: Label
var boss_owner: Node3D
var portal_pointer: Label
var truck_pointer: Label
var _region_hint: Label
var _active_landmark: Label3D
var _region_remaining := 0.0
var _text_left := 0.0
var _warning_overlay := WarningOverlay.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_region_hint = _label(Vector2(0.5, 0), Vector2(-210, 133), Vector2(420, 35))
	_region_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_region_hint.hide()
	vitals = _label(Vector2(0, 1), Vector2(22, -105), Vector2(375, 90))
	tools = _label(Vector2(1, 1), Vector2(-350, -61), Vector2(330, 26))
	for index in 2:
		weapons.append(_slot(Vector2(-350 + index * 165, -149), 158))
	for index in 3:
		dishes.append(_slot(Vector2(-350 + index * 110, -101), 104))
	clock = _label(Vector2(1, 0), Vector2(-265, 16), Vector2(245, 58))
	objective = _label(Vector2(0.5, 0), Vector2(-200, 16), Vector2(400, 62))
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_meter = _corner_meter(false, Color("#de7770"))
	dodge_meter = _corner_meter(true, Color("#e4bd73"))
	portal_meter = _bar(65, Color("#84cbbb"))
	add_child(enemy_health)
	_build_boss_panel()
	portal_pointer = _label(Vector2.ZERO, Vector2.ZERO, Vector2(144, 26))
	truck_pointer = _label(Vector2.ZERO, Vector2.ZERO, Vector2(144, 26))
	add_child(_warning_overlay)
	_warning_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warning_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _build_boss_panel() -> void:
	boss_panel = PanelContainer.new()
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_panel)
	boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_left = -158
	boss_panel.offset_right = 158
	boss_panel.offset_top = 86
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#2e4442ee")
	surface.border_color = Color("#809084")
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(9)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		surface.set_content_margin(side,8)
	boss_panel.add_theme_stylebox_override("panel",surface)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.add_child(column)
	boss_health_text = _boss_caption(column,Color("#f2d7c6"))
	boss_health = Bar.new()
	boss_health.fixed_tint = Color("#de8d7e")
	boss_health.custom_minimum_size.y = 13
	column.add_child(boss_health)
	boss_poise_text = _boss_caption(column,Color("#d7eee9"))
	boss_poise = Bar.new()
	boss_poise.fixed_tint = Color("#91c7c8")
	boss_poise.custom_minimum_size.y = 10
	column.add_child(boss_poise)
	boss_panel.hide()

func _boss_caption(parent: Control,tint: Color) -> Label:
	var caption := Label.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_size_override("font_size",15)
	caption.add_theme_color_override("font_color",tint)
	parent.add_child(caption)
	return caption

func _label(anchor: Vector2, offset: Vector2, extent: Vector2) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_constant_override("outline_size", 3)
	add_child(label)
	label.set_anchor(SIDE_LEFT, anchor.x)
	label.set_anchor(SIDE_RIGHT, anchor.x)
	label.set_anchor(SIDE_TOP, anchor.y)
	label.set_anchor(SIDE_BOTTOM, anchor.y)
	label.offset_left = offset.x
	label.offset_right = offset.x + extent.x
	label.offset_top = offset.y
	label.offset_bottom = offset.y + extent.y
	return label

func _bar(top: float, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.offset_left = -140
	bar.offset_right = 140
	bar.offset_top = top
	bar.offset_bottom = top + 14
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	return bar

func _slot(offset: Vector2, width: float) -> Label:
	var slot := _label(Vector2.ONE, offset, Vector2(width, 39))
	slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot.clip_text = true
	slot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	slot.add_theme_font_size_override("font_size", 14)
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#15232ee5")
	surface.set_corner_radius_all(6)
	slot.add_theme_stylebox_override("normal", surface)
	return slot

func _corner_meter(right: bool, color: Color) -> ProgressBar:
	var bar := _bar(0, color)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT if right else Control.PRESET_BOTTOM_LEFT)
	bar.offset_left = -350 if right else 22
	bar.offset_right = -20 if right else 260
	bar.offset_top = -33
	bar.offset_bottom = -21
	return bar

func refresh(map: Node3D, delta: float) -> void:
	_warning_overlay.set_directions(0 if get_tree().paused else map.warnings.mask)
	var actor = map.player
	_pointer(portal_pointer, actor.camera, map.portal + Vector3.UP * 1.1, "传送门", -13.0)
	_pointer(truck_pointer, actor.camera, map.truck + Vector3.UP * 1.1, "皮卡", 13.0)
	_region_remaining = maxf(0.0, _region_remaining - delta)
	_region_hint.modulate.a = minf(1.0, _region_remaining)
	_region_hint.visible = _region_remaining > 0.0
	_refresh_boss(map,delta)
	_text_left -= delta
	if _text_left > 0.0:
		return
	_text_left = 0.075
	var next_landmark: Label3D
	var nearest := 64.0
	for landmark: Label3D in map.landmarks:
		var distance: float = (landmark.global_position - actor.global_position).slide(Vector3.UP).length_squared()
		if distance < nearest:
			nearest = distance
			next_landmark = landmark
	if next_landmark != _active_landmark:
		_active_landmark = next_landmark
		if is_instance_valid(next_landmark):
			_region_hint.text = next_landmark.text
			_region_remaining = 2.5
	health_meter.max_value = actor.settings.player_health
	health_meter.value = actor.health
	dodge_meter.max_value = actor.settings.dodge_capacity
	var fraction := 0.0
	if actor.dodge_recharge_left > 0.0 and actor.settings.dodge_recharge > 0.0:
		fraction = clampf(1.0 - actor.dodge_recharge_left / actor.settings.dodge_recharge, 0.0, 1.0)
	dodge_meter.value = actor.dodge_charges + fraction
	portal_meter.max_value = map.charge_duration
	portal_meter.value = map.charged
	portal_meter.visible = map.phase == map.Expedition.CHARGING
	var buffs: PackedStringArray = []
	for key in map.supplies.buffs:
		buffs.append("%s %.0f秒" % ["攻击" if key == "attack" else "移速", map.supplies.buffs[key].left])
	vitals.text = "生命 %d / %d\n%s" % [actor.health, actor.settings.player_health, " · ".join(buffs)]
	var counts: PackedInt32Array = map.supplies.quantities
	for index in weapons.size():
		weapons[index].text = actor.weapon_name_at(index)
		weapons[index].modulate = Color.WHITE if actor.weapon_slot == index else Color("#9aabbd")
	for index in dishes.size():
		dishes[index].text = "%d  %s ×%d\n%d★" % [index + 1, Food.Recipes[map.supplies.recipe_ids[index]].name, counts[index], map.supplies.stars[index]]
		dishes[index].modulate = Color.WHITE if counts[index] > 0 else Color("#8191a4")
	tools.text = "闪避 %d / %d  ·  恢复 %.1f 秒" % [actor.dodge_charges, actor.settings.dodge_capacity, actor.dodge_recharge_left]
	clock.text = "远征 %d 秒 · 警戒 %d\n在场敌人 %d" % [int(map.elapsed), map.alert_level(), map.enemies.size()]
	objective.text = ["寻找传送门 · E 激活", "传送门充能", "击败守卫", "传送门已开启 · E 进入", "远征结束 · R 重试"][map.phase]
	if map.phase != map.Expedition.ENDED:
		objective.text += "  %d%%" % mini(100, floori(100.0 * map.charged / maxf(0.01, map.charge_duration)))
	if map.phase == map.Expedition.CHARGING:
		objective.text += "  %.1f 秒" % maxf(0.0, map.charge_duration - map.charged)
	if map.supplies.slot >= 0:
		objective.text += "\n食用 %.1f 秒" % map.supplies.remaining
	if not map.result.is_empty():
		objective.text += "\n" + {"success":"通关","defeated":"战败","abandoned":"放弃","retreated":"撤离"}.get(map.result.outcome, "")
func _refresh_boss(map: Node3D,delta: float) -> void:
	var live: bool = is_instance_valid(map.boss) and map.phase == map.Expedition.BOSS and map.boss.health > 0
	boss_panel.visible = live
	_region_hint.position.y = boss_panel.get_rect().end.y + 9.0 if live else 133.0
	boss_health.visible = live
	boss_poise.visible = live
	if not live:
		boss_owner = null
		return
	var snap: bool = boss_owner != map.boss
	boss_owner = map.boss
	boss_health.set_fraction(float(map.boss.health)/maxi(1,map.boss.settings.monster_health),snap)
	boss_poise.set_fraction(map.boss.poise/maxf(.01,map.boss.max_poise),snap)
	boss_health.advance(delta)
	boss_poise.advance(delta)
	boss_health_text.text = "守卫生命   %d / %d" % [map.boss.health,map.boss.settings.monster_health]
	boss_poise_text.text = "韧性   %.1f / %.1f" % [map.boss.poise,map.boss.max_poise]

func _pointer(label: Label, camera: Camera3D, target: Vector3, title: String, shift: float) -> void:
	var screen := get_viewport_rect().size
	var local := camera.to_local(target)
	var pixel: Vector2
	if local.z >= -camera.near:
		var direction := Vector2(local.x, -local.y)
		pixel = screen * 0.5 + direction.normalized() * screen.length()
		if absf(local.x) < 0.1:
			pixel.y = screen.y
	else:
		pixel = camera.unproject_position(target)
	var low := Vector2(16, 136)
	var high := Vector2(maxf(16, screen.x - 152), maxf(136, screen.y - 164))
	var clamped := (pixel + Vector2(-72, shift)).clamp(low, high)
	var edge := ""
	var overflow := pixel + Vector2(-72, shift) - clamped
	if overflow.length() > 4:
		if absf(overflow.x) > absf(overflow.y):
			edge = "→ " if overflow.x > 0 else "← "
		else:
			edge = "↓ " if overflow.y > 0 else "↑ "
	label.position = clamped
	label.text = "%s%s %.0f米" % [edge, title, camera.global_position.distance_to(target)]
