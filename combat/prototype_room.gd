extends Node3D

const TrainingTarget = preload("res://combat/training_target.gd")
const FirstPerson = preload("res://combat/first_person.gd")
const MONSTER_STATES := ["待机", "巡逻", "警戒", "追击", "攻击预警", "攻击后恢复", "受击", "战败"]

@onready var player: FirstPerson = $Player
@onready var target: TrainingTarget = $TrainingTarget
@onready var status: Label = $HUD/Status
@onready var hint: Label = $HUD/Hint

@onready var monster = get_node_or_null("Monster")
var _flash: ColorRect
var _flash_tween: Tween

var _stamina_label: Label
var _spawn: Transform3D
var _last_result: String

func _ready() -> void:
	_spawn = player.global_transform
	_stamina_label = Label.new()
	_stamina_label.add_theme_font_override("font", status.get_theme_font("font"))
	_stamina_label.add_theme_font_size_override("font_size", 24)
	_stamina_label.position = Vector2(30, 150)
	_stamina_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUD.add_child(_stamina_label)
	player.defense_feedback.connect(_on_defense_feedback)
	_last_result = "瞄准木靶 · 有效距离 %.2f 米" % player.attack_reach
	target.health_changed.connect(_refresh_status)
	player.attack_resolved.connect(_on_attack_resolved)
	get_window().focus_exited.connect(_release_mouse)
	if monster:
		_last_result = "掩体可挡住攻击"
		monster.player = player
		monster.state_changed.connect(func(_state): _refresh_status(target.health, target.max_health))
		_flash = ColorRect.new()
		_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash.color = Color(0.8, 0.10, 0.08, 0.0)
		$HUD.add_child(_flash)
		_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		player.health_changed.connect(_on_player_health)
		player.defeated.connect(_on_player_defeated)
	_refresh_status(target.health, target.max_health)

func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_release_mouse()
		elif event.physical_keycode == KEY_R or event.keycode == KEY_R:
			reset_room()
		elif (event.keycode == KEY_SPACE or event.physical_keycode == KEY_SPACE) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			player.request_jump()
		elif (event.keycode == KEY_Q or event.physical_keycode == KEY_Q) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			player.request_dodge(player.movement_axis())
		else:
			return
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.set_guard(event.pressed)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if player.health <= 0:
			return
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			player.begin_attack_input()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			hint.text = "WASD 移动 · Shift 奔跑 · 空格跳跃 · 左键挥击 · 右键格挡 · Q 闪避 · R 重置 · Esc 释放鼠标"
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		player.finish_attack_input()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.look_relative(event.screen_relative)
	else:
		return
	get_viewport().set_input_as_handled()

func reset_room() -> void:
	player.reset_at(_spawn)
	_last_result = "训练场已重置"
	target.reset_health()
	if monster:
		monster.reset_monster()
		hint.text = "点击画面捕获鼠标 · R 重置" if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED else hint.text

func _release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.release_controls()
	hint.text = "点击画面捕获鼠标 · R 重置"

func _on_attack_resolved(outcome: StringName) -> void:
	match outcome:
		&"hit":
			_last_result = "木靶已倒下 · 按 R 重置" if not monster and target.health == 0 else "命中"
		&"miss":
			_last_result = "挥空"
		&"blocked":
			_last_result = "墙体挡住了挥击"
		&"defeated":
			_last_result = "目标已战败 · 按 R 重置"
	_refresh_status(target.health, target.max_health)

func _refresh_status(current: int, maximum: int) -> void:
	status.text = "阶段 01 · 第一人称白盒\n木靶耐久 %d / %d\n%s" % [current, maximum, _last_result]
	if monster:
		status.text = "阶段 02 · 近战训练\n生命 %d / %d · 怪物生命 %d\n状态 %s · %s" % [player.health, player.settings.player_health, monster.health, MONSTER_STATES[monster.state], _last_result]

func _on_player_health(current: int, maximum: int) -> void:
	if _flash_tween and _flash_tween.is_running():
		_flash_tween.kill()
	_flash.color.a = 0.40 if current < maximum else 0.0
	if current < maximum:
		_flash_tween = create_tween()
		_flash_tween.tween_property(_flash, "color:a", 0.0, 0.28)
	_refresh_status(target.health, target.max_health)

func _on_player_defeated() -> void:
	_release_mouse()
	hint.text = "战败 · 按 R 重置训练场"



func _process(_delta: float) -> void:
	_stamina_label.text = "耐力 %d / %d%s" % [player.stamina, player.settings.max_stamina, " · 格挡" if player.guarding else ""]

func _on_defense_feedback(outcome: StringName) -> void:
	_last_result = {&"tired": "耐力不足", &"guard": "格挡成功", &"dodge": "闪避", &"evaded": "闪避成功"}.get(outcome, _last_result)
	_refresh_status(target.health, target.max_health)

