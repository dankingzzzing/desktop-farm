extends Control

const WarningOverlay = preload("res://combat/maps/expedition_warning_overlay.gd")
const Food = preload("res://combat/maps/expedition_supplies.gd")

var vitals: Label
var tools: Label
var clock: Label
var objective: Label
var boss_health: ProgressBar
var boss_poise: ProgressBar
var portal_pointer: Label
var truck_pointer: Label
var _text_left := 0.0
var _warning_overlay := WarningOverlay.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vitals = _label(Vector2(0, 1), Vector2(22, -105), Vector2(375, 90))
	tools = _label(Vector2(1, 1), Vector2(-350, -130), Vector2(330, 112))
	clock = _label(Vector2(1, 0), Vector2(-265, 16), Vector2(245, 58))
	objective = _label(Vector2(0.5, 0), Vector2(-200, 16), Vector2(400, 62))
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_health = _bar(83, Color("#c77859"))
	boss_poise = _bar(106, Color("#91bfce"))
	portal_pointer = _label(Vector2.ZERO, Vector2.ZERO, Vector2(144, 26))
	truck_pointer = _label(Vector2.ZERO, Vector2.ZERO, Vector2(144, 26))
	add_child(_warning_overlay)
	_warning_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warning_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _label(anchor: Vector2, offset: Vector2, extent: Vector2) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_constant_override("outline_size", 8)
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

func refresh(map: Node3D, delta: float) -> void:
	_warning_overlay.set_directions(0 if get_tree().paused else map.warnings.mask)
	var actor = map.player
	_pointer(portal_pointer, actor.camera, map.portal + Vector3.UP * 1.1, "传送门", -13.0)
	_pointer(truck_pointer, actor.camera, map.truck + Vector3.UP * 1.1, "皮卡", 13.0)
	_text_left -= delta
	if _text_left > 0.0:
		return
	_text_left = 0.075
	var buffs: PackedStringArray = []
	for key in map.supplies.buffs:
		buffs.append("%s %.0f秒" % ["攻击" if key == "attack" else "移速", map.supplies.buffs[key].left])
	vitals.text = "生命 %d / %d\n%s" % [actor.health, actor.settings.player_health, " · ".join(buffs)]
	var counts: PackedInt32Array = map.supplies.quantities
	tools.text = "武器  %s  ·  滚轮切换\n闪避 %d / %d  ·  恢复 %.1f 秒\n1 %s ×%d   2 %s ×%d   3 %s ×%d" % [
		actor.current_weapon_name(), actor.dodge_charges, actor.settings.dodge_capacity, actor.dodge_recharge_left,
		Food.Recipes[map.supplies.recipe_ids[0]].name, counts[0], Food.Recipes[map.supplies.recipe_ids[1]].name, counts[1], Food.Recipes[map.supplies.recipe_ids[2]].name, counts[2]]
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
	var show_boss: bool = is_instance_valid(map.boss) and map.phase == map.Expedition.BOSS
	boss_health.visible = show_boss
	boss_poise.visible = show_boss
	if show_boss:
		boss_health.max_value = map.boss.settings.monster_health
		boss_health.value = map.boss.health
		boss_poise.max_value = map.boss.max_poise
		boss_poise.value = map.boss.poise
		objective.text += "\n生命 %d/%d · 韧性 %.1f/%.1f" % [map.boss.health, map.boss.settings.monster_health, map.boss.poise, map.boss.max_poise]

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
