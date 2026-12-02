extends Node

const Ledger = preload("res://combat/integration/test_ledger.gd")
const Food = preload("res://combat/maps/expedition_supplies.gd")
const Names := ["运输检查站", "Map02_Test", "Map03_Test"]
var ledger := Ledger.new()
var selector: OptionButton
var order: OptionButton
var weapons: Array[OptionButton] = []
var dishes: Array[OptionButton] = []
var amounts: Array[SpinBox] = []
var screen: CanvasLayer
var layout: VBoxContainer
var notice: Label
var battle: Node3D
var run_id := ""
var farm_clock := 0.0
var farm_held := false
var last: Dictionary = {}

func _ready() -> void:
	var farm := get_tree().root.get_node_or_null("Farm")
	if farm and farm.test_mode and OS.get_cmdline_user_args().has("--integration-ledger"):
		if not ledger.open(farm.save_dir.path_join("expedition-integration.dat")):
			push_error("Integration test ledger could not be opened")
			return
	show_preparation()

func _process(delta: float) -> void:
	if not farm_held:
		farm_clock += delta

func _layer(fade := false) -> void:
	if is_instance_valid(screen):
		remove_child(screen)
		screen.queue_free()
	screen = CanvasLayer.new()
	screen.layer = 20
	add_child(screen)
	var background := ColorRect.new()
	background.color = Color("#233435")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(background)
	if fade:
		background.modulate.a = 0.0
		background.create_tween().tween_property(background, "modulate:a", 1.0, 0.30)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_child(center)
	layout = VBoxContainer.new()
	layout.custom_minimum_size.x = 540
	layout.add_theme_constant_override("separation", 12)
	center.add_child(layout)

func _label(value: String, size := 17) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	layout.add_child(label)
	return label

func _option(values: Array) -> OptionButton:
	var field := OptionButton.new()
	for item in values:
		field.add_item(String(item))
	layout.add_child(field)
	return field

func _button(title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	layout.add_child(button)
	button.pressed.connect(action)

func show_preparation() -> void:
	_layer()
	_label("远征准备 · 独立集成测试", 26)
	_label("模拟农场 · 金币 %d · 专属送餐料理 %d" % [ledger.data.coins, ledger.data.delivery])
	selector = _option(Names)
	for i in Names.size():
		if i >= ledger.data.unlocked:
			selector.set_item_text(i, Names[i] + " · 未解锁")
			selector.set_item_disabled(i, true)
	order = _option(["自由远征", "测试剧情委托 · 检查站", "测试日常委托"])
	order.set_item_disabled(1, ledger.data.orders.story)
	order.set_item_disabled(2, ledger.data.orders.daily)
	_label("测试武器 · 最多两把")
	var choices := ["空槽"]
	for key in ["long", "short"]:
		var profile = ledger.weapons()[key]
		choices.append("%s · 伤害 %d · 距离 %.2f · 破韧 %.1f" % [profile.weapon_name, profile.damage, profile.reach, profile.poise_damage])
	weapons = [_option(choices), _option(choices)]
	weapons[0].select(1)
	weapons[1].select(2)
	dishes.clear()
	amounts.clear()
	for slot in 3:
		var row := HBoxContainer.new()
		layout.add_child(row)
		var dish := OptionButton.new()
		for i in 3:
			dish.add_item("%s · %d星 · 库存 %d" % [Food.Recipes[i].name, i+1, ledger.data.stock[i]])
		dish.select(slot)
		row.add_child(dish)
		dishes.append(dish)
		var count := SpinBox.new()
		count.max_value = 3
		count.step = 1
		count.value = mini(1, ledger.data.stock[slot])
		row.add_child(count)
		amounts.append(count)
	_label("暖汤恢复生命 · 炖菜提高攻击 · 果饮提高移速")
	notice = _label("")
	_button("乘皮卡出发", _launch_selection)

func _launch_selection() -> void:
	var gear: Array = []
	for field in weapons:
		if field.selected > 0:
			gear.append(["long","short"][field.selected - 1])
	var slots: Array = []
	for i in 3:
		var dish := dishes[i].selected
		slots.append({"dish":dish,"count":int(amounts[i].value),"stars":dish+1})
	if not launch(selector.selected, ["free","story","daily"][order.selected], gear, slots):
		notice.text = "出发条件未满足，请检查地图、订单、武器和品质库存。"

func launch(index: int, contract: String, gear: Array, slots: Array, test_scene: PackedScene = null) -> bool:
	if is_instance_valid(battle) or not run_id.is_empty():
		return false
	run_id = ledger.begin(index, contract, gear, slots)
	if run_id.is_empty():
		return false
	farm_held = true
	var packed := test_scene if test_scene else load(Ledger.Maps[index]) as PackedScene
	if not packed:
		_complete("load_failed")
		return true
	var next := packed.instantiate()
	if not next is Node3D or not next.has_signal("settled"):
		next.free()
		_complete("load_failed")
		return true
	battle = next
	battle.delivery_servings = int(contract != "free")
	battle.prepared_slots = slots.duplicate(true)
	var owned := ledger.weapons()
	var profiles: Array = gear.map(func(key): return owned[key])
	battle.prepared_weapons = profiles
	battle.supplies.authorize = func(slot): return ledger.consume(run_id, slot)
	battle.allow_debug_retry = false
	battle.settled.connect(func(outcome: Dictionary): _complete.call_deferred(String(outcome.outcome)))
	add_child(battle)
	if not is_instance_valid(battle.player):
		_complete("load_failed")
	else:
		screen.hide()
	return true

func _complete(outcome: String) -> void:
	if run_id.is_empty():
		return
	var summary := ledger.settle(run_id, outcome)
	if summary.is_empty():
		_layer()
		_label("结算保存失败")
		_button("重试结算", _complete.bind(outcome))
		return
	last = summary
	run_id = ""
	if is_instance_valid(battle):
		remove_child(battle)
		battle.queue_free()
	battle = null
	farm_held = false
	_layer(true)
	if outcome == "success" and summary.order != "free":
		_label("月亮收到料理 · 测试送餐演出", 25)
		if summary.order == "daily" or not summary.first:
			_button("跳过演出", _show_result)
		_button("查看结算", _show_result)
	else:
		_show_result()

func _show_result() -> void:
	_layer()
	_label("远征结算", 26)
	_label("结果 %s · 测试地图奖励 %d · 测试订单报酬 %d" % [last.outcome, last.map_reward, last.order_reward])
	_label("送餐损失 %d · 未食用的普通补给已经返还（测试规则）" % last.delivery_lost)
	_button("返回模拟农场", show_preparation)

func _exit_tree() -> void:
	if not run_id.is_empty():
		ledger.settle(run_id, "interrupted")
