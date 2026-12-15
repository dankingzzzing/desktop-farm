extends CanvasLayer

var arena: Node3D
var panel: PanelContainer
var health_label: Label
var action_label: Label
var notice_label: Label
var foes_label: Label
var health_bar: ProgressBar
var charge_bar: ProgressBar
var dodge_card: PanelContainer
var dodge_label: Label
var dodge_slots: Array[ProgressBar] = []
var dodge_hint_left := 0.0
var previous_health := -1
var notice_left := 0.0
var spawn_warning := Vector3.INF
var edge_tip: Label
var defeat_overlay: CenterContainer
var result_title: Label
var result_stats: Label
var objective_label: Label
var gate_tip: Label
var charge_panel: PanelContainer
var portal_status_label: Label
const EnemyHealth = preload("res://combat/ui/enemy_health_overlay.gd")
var enemy_health := EnemyHealth.new()

func build(battle: Node3D) -> void:
	arena = battle
	enemy_health.animate_defeat = true
	add_child(enemy_health)
	panel = PanelContainer.new()
	panel.position = Vector2(14,14)
	panel.add_theme_stylebox_override("panel", card(Color("#f5eedc"), Color("#b8c49d"), 11))
	add_child(panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)
	add_line(column, arena.battlefield_title, 23)
	health_label = add_line(column, "", 17)
	health_bar = add_meter(column, Color("#9b5360"))
	action_label = add_line(column, "", 16)
	charge_bar = add_meter(column, Color("#69835d"))
	foes_label = add_line(column, "", 16)
	notice_label = add_line(column, "", 16)
	objective_label = add_line(column, "", 17)
	charge_panel = PanelContainer.new()
	charge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	charge_panel.add_theme_stylebox_override("panel", card(Color("#21443e"), Color("#e4c681"), 12))
	add_child(charge_panel)
	portal_status_label = add_line(charge_panel, "", 24)
	portal_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portal_status_label.add_theme_color_override("font_color", Color("#fff2c7"))
	gate_tip = Label.new()
	gate_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gate_tip.add_theme_font_size_override("font_size", 19)
	gate_tip.add_theme_color_override("font_color", Color("#30453c"))
	gate_tip.add_theme_stylebox_override("normal", card(Color("#e9f2db"), Color("#94a991"), 7))
	add_child(gate_tip)
	add_line(column, arena.roster_hint, 14)
	add_line(column, "左键轻击 · 右键蓄力 · Shift 闪避 / 奔跑", 14)
	add_line(column, "WASD 移动 · E 交互 · Esc 暂停" if arena.managed_expedition else "WASD 移动 · E 交互 · 1–3 选数量 · R 重开", 14)
	edge_tip = add_line(panel, "", 23)
	panel.remove_child(edge_tip)
	add_child(edge_tip)
	edge_tip.add_theme_stylebox_override("normal", card(Color("#fff1ce"), Color("#cb9268"), 9))
	edge_tip.hide()
	dodge_card = PanelContainer.new()
	dodge_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dodge_card.add_theme_stylebox_override("panel", card(Color("#26423b"), Color("#b8c49d"), 10))
	add_child(dodge_card)
	var dodge_column := VBoxContainer.new()
	dodge_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dodge_card.add_child(dodge_column)
	dodge_label = add_line(dodge_column, "闪避", 16)
	dodge_label.add_theme_color_override("font_color", Color("#f5eedc"))
	dodge_label.custom_minimum_size.x = 152.0
	var slots := HBoxContainer.new()
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dodge_column.add_child(slots)
	for index in 2:
		var slot := add_meter(slots, Color("#a3d0a8"))
		slot.custom_minimum_size = Vector2(72, 10)
		dodge_slots.append(slot)
	arena.player.dodge_charge_restored.connect(func(_available: int):
		dodge_label.text = "闪避充能已恢复"
		dodge_hint_left = .85)
	arena.player.successful_dodge.connect(func(_source: Variant): announce("成功闪避"))
	arena.player.perfect_dodge.connect(func(): announce("精准闪避"))
	arena.player.shift_classified.connect(func(outcome: StringName):
		if outcome == &"recharging":
			dodge_label.text = "闪避充能恢复中"
			dodge_hint_left = .85
		elif outcome == &"busy":
			dodge_label.text = "当前动作无法闪避"
			dodge_hint_left = .85)

	defeat_overlay = CenterContainer.new()
	defeat_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(defeat_overlay)
	var defeat_card := PanelContainer.new()
	defeat_card.add_theme_stylebox_override("panel", card(Color("#f5eedc"), Color("#9b5360"), 24))
	defeat_overlay.add_child(defeat_card)
	var defeat_text := VBoxContainer.new()
	defeat_text.add_theme_constant_override("separation", 10)
	defeat_card.add_child(defeat_text)
	result_title = add_line(defeat_text, "", 36)
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_stats = add_line(defeat_text, "", 18)
	result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	defeat_text.add_child(buttons)
	for entry in [["重新开始  R",arena.reset_current_fight],["返回入口  B",arena.return_to_entrance]]:
		var button := Button.new()
		button.text = entry[0]
		button.pressed.connect(entry[1])
		buttons.add_child(button)
	defeat_overlay.hide()

func show_defeat(is_defeated: bool) -> void:
	defeat_overlay.visible = is_defeated

func show_result(outcome: StringName, statistics: String) -> void:
	result_title.text = {"success":"成功撤离", "defeated":"战败", "retreated":"主动撤离"}.get(outcome, "远征结束")
	result_stats.text = statistics
	defeat_overlay.show()

func update_portal_tip() -> void:
	objective_label.text = arena.run.objective()
	charge_panel.visible = arena.run.active()
	if charge_panel.visible:
		var status: String = arena.run.portal_status()
		if portal_status_label.text != status:
			portal_status_label.text = status
			charge_panel.reset_size()
		charge_panel.position = Vector2((get_viewport().get_visible_rect().size.x - charge_panel.size.x) * .5, 15)
		if charge_panel.get_rect().intersects(panel.get_global_rect().grow(8)):
			charge_panel.position.y = panel.get_global_rect().end.y + 8.0
	gate_tip.visible = arena.run.active() and not arena.run.in_portal_range()
	if not gate_tip.visible:
		return
	var camera: Camera3D = arena.site.camera
	var point: Vector3 = arena.run.portal + Vector3.UP
	var projected := camera.unproject_position(point)
	var rect := get_viewport().get_visible_rect()
	var relative := projected - rect.get_center()
	var text := "传送门 · %.2f 米" % arena.run.distance_to(arena.run.portal)
	if not rect.grow(-40).has_point(projected):
		if absf(relative.y) > absf(relative.x):
			text = ("↑ " if relative.y < 0 else "↓ ") + text
		else:
			text = ("← " if relative.x < 0 else "→ ") + text
	gate_tip.text = text
	gate_tip.reset_size()
	gate_tip.position = (projected - gate_tip.size * .5).clamp(Vector2(20,20),rect.size - gate_tip.size - Vector2(20,20))
	if gate_tip.get_rect().intersects(panel.get_global_rect().grow(8)):
		gate_tip.position.y = panel.get_global_rect().end.y + 8.0
	if charge_panel.visible and gate_tip.get_rect().intersects(charge_panel.get_rect().grow(8)):
		gate_tip.position.y = charge_panel.get_rect().end.y + 8.0
	if edge_tip.visible and gate_tip.get_rect().intersects(edge_tip.get_rect().grow(8)):
		gate_tip.position.y = clampf(edge_tip.get_rect().end.y + 8.0,20.0,rect.size.y-gate_tip.size.y-20.0)

func set_spawn_warning(point: Vector3) -> void:
	spawn_warning = point
	update_spawn_tip()

func update_spawn_tip() -> void:
	if not spawn_warning.is_finite():
		edge_tip.hide()
		return
	var camera: Camera3D = arena.site.camera
	var projected := camera.unproject_position(spawn_warning)
	var bounds := get_viewport().get_visible_rect()
	var direction := projected - bounds.get_center()
	var visible_on_screen := not camera.is_position_behind(spawn_warning) and bounds.grow(-18.0).has_point(projected)
	if visible_on_screen and not panel.get_global_rect().grow(12).has_point(projected):
		edge_tip.hide()
		return
	if direction.is_zero_approx():
		direction = Vector2.UP
	var arrow := "←" if direction.x < 0 else "→"
	if absf(direction.y) > absf(direction.x):
		arrow = "↑" if direction.y < 0 else "↓"
	edge_tip.text = arrow + "  增援"
	edge_tip.reset_size()
	var inset := Vector2(22,22)
	var limit := bounds.size * 0.5 - inset - edge_tip.size * 0.5
	var factor := maxf(absf(direction.x) / maxf(1.0,limit.x), absf(direction.y) / maxf(1.0,limit.y))
	edge_tip.position = bounds.get_center() + direction / factor - edge_tip.size * 0.5
	if edge_tip.get_rect().intersects(panel.get_global_rect().grow(8)):
		edge_tip.position.y = panel.get_global_rect().end.y + 8.0
	edge_tip.show()


func add_line(parent: Control, value: String, font_size: int) -> Label:
	var line := Label.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.text = value
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", Color("#30453c"))
	parent.add_child(line)
	return line

func card(fill: Color, border: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

func add_meter(parent: Control, tint: Color) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.custom_minimum_size = Vector2(0, 8)
	meter.show_percentage = false
	meter.max_value = 1.0
	meter.add_theme_stylebox_override("background", card(Color("#dbd8c7"), Color("#d1cebd"), 0))
	meter.add_theme_stylebox_override("fill", card(tint, tint, 0))
	parent.add_child(meter)
	return meter

func attach_enemy(enemy: CharacterBody3D) -> void:
	enemy_health.attach(enemy)

func announce(message: String) -> void:
	notice_label.text = message
	notice_left = 2.2

func clear_notice() -> void:
	notice_left = 0.0
	notice_label.text = ""
	previous_health = -1

func _process(delta: float) -> void:
	if not is_instance_valid(arena) or not is_instance_valid(arena.player):
		return
	update_spawn_tip()
	update_portal_tip()
	var p: CharacterBody3D = arena.player
	update_dodge_card(delta, p)
	if previous_health > p.health:
		announce(("受到攻击  −%d" % (previous_health-p.health)) if p.health > 0 else "战败 · 按 R 重新开始")
	if previous_health != p.health:
		health_label.add_theme_color_override("font_color", Color("#a13836") if float(p.health) / p.settings.player_health <= .4 else Color("#324b42"))
	previous_health = p.health
	notice_left = maxf(0.0, notice_left - delta)
	if notice_left <= 0.0:
		notice_label.text = "警戒中 · 增援持续刷新" if arena.run.allow_reinforcements() else ""
	health_label.text = "生命  %d / %d  ·  闪避  %d / %d" % [
		p.health, p.settings.player_health, p.dodge_charges, p.settings.dodge_capacity]
	health_bar.value = float(p.health) / p.settings.player_health
	health_label.add_theme_color_override("font_color", Color("#a13836") if health_bar.value <= .4 else Color("#324b42"))
	if p._charge_time >= 0:
		charge_bar.value = p.charge_progress()
		var charge_name := "强化重击" if p.charge_boosted else "重击"
		action_label.text = "%s %d/2 · 松开右键释放" % [charge_name, p.charge_stage]
	else:
		charge_bar.value = 0.0
		var action := "移动"
		if p._dodge_left > 0:
			action = "闪避中 · 已缓冲下一段" if not p.pending_dodge.is_zero_approx() else "闪避中"
		elif p._swing_left > 0:
			action = ("快速重击" if p.quick_swing else "重击") if p._heavy else "轻击 %d / 3" % p.combo_step
			if p.heavy_release_pending:
				action += " · 已缓冲重击"
			elif p._light_buffered:
				action += " · 已缓冲轻击"
		elif p._sprinting:
			action = "奔跑"
		action_label.text = action
	var count := 0
	for enemy: Node3D in arena.enemies:
		count += int(enemy.health > 0)
	foes_label.text = "敌人 %d  ·  %s" % [count, "交战区域" if count else "当前安全"]



func update_dodge_card(delta: float, player: CharacterBody3D) -> void:
	dodge_card.visible = arena.run.active()
	dodge_card.position = get_viewport().get_visible_rect().size - dodge_card.size - Vector2(16, 16)
	dodge_hint_left = maxf(0.0, dodge_hint_left - delta)
	if dodge_hint_left == 0.0:
		dodge_label.text = "闪避  %d / 2" % player.dodge_charges
	for index in dodge_slots.size():
		var value := 0.0
		if index < player.dodge_charges:
			value = 1.0
		elif index == player.dodge_charges:
			value = clampf(1.0 - player.dodge_recharge_left / player.settings.dodge_recharge, 0.0, 1.0)
		dodge_slots[index].value = value
