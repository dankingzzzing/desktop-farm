extends CanvasLayer
## Presentation only: all wallet rules and settlement belong to the casino controller.

signal action(kind: String, payload: Variant)
signal table_cue(kind: String, phase: String)

const Economy := preload("res://scripts/casino_economy.gd")
const Side := preload("res://scripts/casino_side.gd")
const HISTORY_LIMIT := 8
# Only these consoles have a physical control path. Each one explicitly names
# its draft and confirm actions; the underlying choices still come from rules.
const STATION_COPY := {
	"dice": ["先选择小或大", "确认掷骰", "骰桌选择小或大"],
	"peg": ["先选投口", "确认投放", "选择左、中或右投口"],
	"cards": ["先选玩家牌比庄家大或小", "确认发牌", "判断玩家牌比庄家大或小；同点退还本金"],
	"cup": ["先选左、中或右盏", "确认揭盏", "免费观察换位结束后，选左盏、中盏或右盏"],
	"wheel": ["先选颜色、单双、区段或单号", "确认拨轮", "选择轮盘玩法及具体投注项；绿色与单独选 0 均可用"],
	"race": ["先选一匹木驹", "确认发车", "选择青玉、绯红或鎏金木驹；三匹木驹的胜率相同"],
}
const LiftPicker := preload("res://scripts/casino_lift_picker.gd")
const Tableau := preload("res://scripts/casino_tableau.gd")
const INK := Color("#141f20")
const JADE := Color("#223535")
const IVORY := Color("#f7efe0")
const GOLD := Color("#e9c88b")
const MUTED := Color("#c5cbbe")
const RIM := Color("#606453")
const GOOD := Color("#bde1ba")
const BAD := Color("#f3b9ae")

var _screen: Control
var _brand: PanelContainer
var _nameplate: Label
var _wallet: Label
var _hint: Label
var _hint_card: PanelContainer
# Shape, not color alone: passive dot, actionable ring, unavailable dashed ring.
class StationReticle extends Control:
	var mode := "idle":
		set(value):
			if mode == value: return
			mode = value
			queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var edge := Color(0.05, 0.08, 0.08, 0.90)
		if mode == "paused": return
		if mode == "idle":
			draw_circle(center, 2.5, edge, true, -1.0, true)
			draw_circle(center, 1.25, Color("#f7efe0"), true, -1.0, true)
			return
		var ink := Color("#f9e9bf") if mode == "ready" else Color("#ffc9ae")
		var sections := 1 if mode == "ready" else 4
		for i in range(sections):
			var start := TAU * i / sections
			var end := start + (TAU if sections == 1 else TAU * 0.14)
			draw_arc(center, 5.5, start, end, 24, edge, 3.5, true)
			draw_arc(center, 5.5, start, end, 24, ink, 1.5, true)

var _reticle: StationReticle
var _leave_button: Button
var _ledger_button: Button
var _history: Array[Dictionary] = []
var _notice_card: PanelContainer
var _notice_label: Label
var _notice_timer: Timer
var _arrival: Control
var _arrival_title: Label
var _arrival_subtitle: Label
var _arrival_skip: Button
var _arrival_cancel: Button
var _veil: ColorRect
var _card: PanelContainer
var _eyebrow: Label
var _heading: Label
var _dialog_return: Button
var _dialog_close: Button
var _dialog_scroll: ScrollContainer
var _counter_dock_active := false
var _exchange_mode := ""
var _exchange_revision := 0
var _standard_dialog_skin: StyleBoxFlat
var _counter_dialog_skin: StyleBoxFlat
var _board_slot: VBoxContainer
var _world_receipt_slot: VBoxContainer
var _body: VBoxContainer
var _modal_open := false
var _table_balance: Label
var _table_result: Label
var _table_wager: SpinBox
var _table_button: Button
var _table_floor := 0
var _table_min := 0
var _table_max := 0
var _table_allowed := false
var _active_table_chips := 0
var _table_choices: OptionButton
var _wheel_market: OptionButton
var _wheel_sections: Array = []
var _stake_shortcuts: Array[Button] = []
var _bet_preview: Label
var _slow_follow: CheckButton
var _tableau: Control
var _world_table_active := false
var _world_dock_toggle: Button
var _station_spatial_table := false
var _station_spatial := false
var _station_spatial_hint := ""
var _direct_results := false
var _side_id := ""
var _cup_ready := false
var _observe: Button
var _observation: Label
var _text_follow: CheckButton
var _record: Dictionary = {}
var _last_floor := -1
var _last_coins := -1
var _last_chips := -1


func _ready() -> void:
	layer = 15
	_screen = Control.new()
	_screen.name = "CasinoInterface"
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_screen.theme = _theme()
	_build_status()
	_build_arrival()
	_build_modal()
	_screen.resized.connect(_layout)
	get_viewport().size_changed.connect(_fit_window)
	_fit_window()
	_layout()


func _fit_window() -> void:
	# The farm camera uses a 1920-wide design surface. Without local compensation
	# 18 pt help text becomes 8 px in a 900 px window. Keep the 3D world untouched.
	var viewport := get_viewport()
	var logical := viewport.get_visible_rect().size
	if logical.x < 1.0: return
	var physical := Vector2(get_window().size)
	var effective := minf(physical.x/logical.x, physical.y/logical.y)
	var correction := clampf(1.0/maxf(0.1,effective), 1.0, 4.0)
	transform = Transform2D(0.0, Vector2.ONE*correction, 0.0, Vector2.ZERO)
	_screen.size = logical/correction


func set_hud(floor: int, coins: int, chips: int, hint: String) -> void:
	if floor != _last_floor:
		var level: String = "门廊" if floor <= 0 else LiftPicker.ROOM_NAMES[clampi(floor-1, 0, 2)]
		_nameplate.text = "金穗会馆  /  %s" % level
		if floor > 0:
			_nameplate.text += " · %dF" % floor
	if coins != _last_coins or chips != _last_chips:
		_wallet.text = "%s 金币   ·   %s 筹码" % [_amount(coins), _amount(chips)]
		if _modal_open and _table_floor == floor:
			_update_table(chips)
	_last_floor = floor
	_last_coins = coins
	_last_chips = chips
	if _station_spatial:
		return
	if _hint.text != hint:
		_hint.text = hint
		_hint_card.visible = not hint.is_empty() and not _modal_open and not _arrival.visible


func show_arrival(title: String, subtitle: String, skip_allowed: bool, cancel_allowed:=false) -> void:
	_arrival_title.text = title
	_arrival_subtitle.text = subtitle
	_arrival_skip.visible = skip_allowed
	_arrival_cancel.visible = cancel_allowed
	_arrival.show()
	_refresh_chrome()


func clear_arrival() -> void:
	_arrival.hide()
	_refresh_chrome()


func notice(message: String) -> void:
	_notice_label.text = message
	_notice_card.visible = not message.is_empty()
	if _notice_card.visible:
		_notice_timer.start()


func _dismiss_notice() -> void:
	_notice_timer.stop()
	_notice_card.hide()
	_notice_label.text = ""

func is_open() -> bool:
	return _modal_open


func close_panel() -> void:
	_modal_open = false
	_veil.hide()
	_clear_content()
	_refresh_chrome()


func show_exchange(coins: int, chips: int, limit: int, reserve: int, member_tier := 1) -> void:
	if member_tier <= 0:
		_show_exit_exchange(coins, chips, limit, reserve)
		return
	var restoring := _modal_open and _exchange_mode == "cashier"
	var old_scroll := _dialog_scroll.scroll_vertical if restoring else 0
	var previous_focus := get_viewport().gui_get_focus_owner()
	var focus_id := ""
	if restoring and is_instance_valid(previous_focus) and _card.is_ancestor_of(previous_focus):
		focus_id = str(previous_focus.name)
		# Successful transfers rebuild the form. Return to its amount, not to a
		# transfer button that could repeat via the keyboard.
		if focus_id in ["CasinoBuyChips", "CasinoRedeemChips"]:
			focus_id = "CasinoCounterAmount"
	_open("一楼 · 前台", "会员与筹码")
	_exchange_mode = "cashier"
	_counter_dock_active = true
	_veil.color.a = 0.0
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", _counter_dialog_skin)
	_heading.add_theme_font_size_override("font_size", 24)
	_dialog_return.hide()
	_metric_line("%s 金币" % _amount(coins), "%s 筹码" % _amount(chips))
	_add_text(_body, "筹码兑换", GOLD, 19)
	_add_text(_body, "1 金币 ⇄ 1 筹码，仅在游戏内使用。", MUTED, 16)
	_add_text(_body, "最多买入 %s 枚，保留 %s 金币用于农场。" % [_amount(limit), _amount(reserve)], MUTED, 15)
	_make_counter_amount(limit, chips)
	_divider()
	_member_cards(coins, chips, member_tier)
	_layout()
	_restore_counter_focus(_exchange_revision, old_scroll, focus_id)


func _make_counter_amount(limit: int, chips: int) -> void:
	var amount := LineEdit.new()
	amount.name = "CasinoCounterAmount"
	amount.accessibility_name = "兑换数量（整数）"
	amount.tooltip_text = "填入正整数，再选择买入或兑回。"
	amount.placeholder_text = "兑换数量"
	amount.max_length = 18
	amount.text = "1"
	amount.custom_minimum_size.y = 42
	_body.add_child(amount)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	var buy := _button(row, "用金币买入", true)
	buy.name = "CasinoBuyChips"
	buy.accessibility_name = "用金币买入筹码"
	buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sell := _button(row, "兑回金币")
	sell.name = "CasinoRedeemChips"
	sell.accessibility_name = "将筹码兑回金币"
	sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var update := func(input: String) -> void:
		var quantity := _counter_quantity(input)
		buy.disabled = quantity < 1 or quantity > limit
		sell.disabled = quantity < 1 or quantity > chips
	amount.text_changed.connect(update)
	update.call(amount.text)
	buy.pressed.connect(func() -> void:
		var quantity := _counter_quantity(amount.text)
		if quantity > 0 and quantity <= limit:
			action.emit("buy", quantity))
	sell.pressed.connect(func() -> void:
		var quantity := _counter_quantity(amount.text)
		if quantity > 0 and quantity <= chips:
			action.emit("redeem", quantity))


func _counter_quantity(input: String) -> int:
	var clean := input.strip_edges()
	return clean.to_int() if clean.is_valid_int() else 0


func _restore_counter_focus(revision: int, scroll_position: int, focus_id: String) -> void:
	# Apply only after the new scroll content has a valid range. A quick
	# Escape or switch to another panel must not restore obsolete focus.
	await get_tree().process_frame
	if revision != _exchange_revision or not counter_is_open():
		return
	_dialog_scroll.scroll_vertical = scroll_position
	var focus := _card.find_child(focus_id, true, false) as Control if not focus_id.is_empty() else null
	if not is_instance_valid(focus) or (focus is Button and (focus as Button).disabled):
		focus = _dialog_close
	focus.grab_focus()


func _show_exit_exchange(coins: int, chips: int, limit: int, reserve: int) -> void:
	_open("一楼 · 出入口", "筹码结账")
	_exchange_mode = "exit"
	_add_text(_body, "1 枚金币 ⇄ 1 枚筹码。这里仅处理筹码兑换，办理会员卡请到一楼前台。", MUTED)
	_metric_line("%s 金币" % _amount(coins), "%s 筹码" % _amount(chips))
	_divider()
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 8)
	_body.add_child(form)
	_add_text(form, "保留 %s 金币用于经营；当前最多可买入 %s 枚。" % [_amount(reserve), _amount(limit)], MUTED, 16)
	_add_text(form, "兑换数量", IVORY, 16)
	var amount := _amount_field(form, 1, maxi(maxi(limit, chips), 1), 1)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	form.add_child(buttons)
	var buy := _button(buttons, "用金币买入", true)
	buy.name = "CasinoBuyChips"
	buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy.pressed.connect(func() -> void: action.emit("buy", int(amount.value)))
	var sell := _button(buttons, "换回金币")
	sell.name = "CasinoRedeemChips"
	sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell.pressed.connect(func() -> void: action.emit("redeem", int(amount.value)))
	var update := func(_value: float) -> void:
		buy.disabled = int(amount.value) > limit
		sell.disabled = int(amount.value) > chips
	update.call(amount.value)
	amount.value_changed.connect(update)


func show_table(floor: int, rules: Dictionary, chips: int, allowed: bool, world_table := false, physical_controls := false) -> void:
	_open("第 %d 层  /  TABLE" % floor, str(rules.get("title", "游戏桌")))
	_world_table_active = world_table
	if _world_table_active:
		_veil.color.a = 0.0
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_world_dock_toggle.text = "隐藏控制"
		_world_dock_toggle.show()
	_table_floor = floor
	_side_id = str(rules.get("id",""))
	_table_min = maxi(int(rules.get("min_bet", 1)), 1)
	_table_max = maxi(int(rules.get("max_bet", _table_min)), _table_min)
	_table_allowed = allowed
	_tableau = Tableau.new()
	_tableau.name = "CasinoTableau"
	_board_slot.add_child(_tableau)
	# The original presenter is now only a shared clock during a world session.
	_tableau.visible = not _world_table_active
	_board_slot.show()
	_layout()
	_tableau.show_table(_side_id if not _side_id.is_empty() else _main_id(floor))
	_tableau.finished.connect(_playback_finished)
	_station_spatial_table = physical_controls and world_table and STATION_COPY.has(_station_id())
	var direct := CheckButton.new()
	direct.name = "CasinoDirectResults"
	direct.text = "直接显示结果"
	direct.tooltip_text = "跳过已结算桌局的演出。免费的观察环节不会跳过。"
	direct.button_pressed = _direct_results
	direct.toggled.connect(_set_direct_results)
	_board_slot.add_child(direct)
	if _world_table_active:
		_add_text(_board_slot, "在场景内查看 · 右键拖动视角", MUTED, 14)
	_add_text(_body, str(rules.get("rules", "")), MUTED)
	if _side_id == "cup":
		_observe = _button(_body, "观察藏花与换位 · 免费")
		_observe.name = "CasinoObserveCups"
		_observe.pressed.connect(func(): action.emit("observe", null))
		_slow_follow = CheckButton.new()
		_slow_follow.text = "从容观察（换位更慢，规则不变）"
		_slow_follow.name = "CasinoSlowObservation"
		_body.add_child(_slow_follow)
		_text_follow = CheckButton.new()
		_text_follow.text = "同时阅读换位记录"
		_body.add_child(_text_follow)
		_observation = _add_text(_body, "", IVORY, 16)
		_observation.hide()
		_text_follow.toggled.connect(func(pressed: bool): _observation.visible = pressed and not _observation.text.is_empty())
	_table_balance = _add_text(_body, "", GOLD, 17)
	_divider()
	var choices: Array = rules.get("choices", [])
	var labels: Array = rules.get("labels", [])
	# Side.rules inherits the main floor's limits. The derby is not a
	# second roulette wheel: expose only its three canonical lane choices.
	_wheel_sections = rules.get("sections",[]) if _station_id() == "wheel" else []
	if not _wheel_sections.is_empty():
		_add_text(_body,"选择玩法",IVORY,16)
		_wheel_market = OptionButton.new()
		_wheel_market.name = "CasinoWheelMarket"
		_wheel_market.custom_minimum_size.y = 42
		_body.add_child(_wheel_market)
		for section in _wheel_sections: _wheel_market.add_item(section.name)
		_wheel_market.item_selected.connect(_select_market)
		_wheel_market.select(0)
	_add_text(_body, {"peg":"选择投口","cup":"麦花在哪一盏？","race":"选择木驹"}.get(_side_id,"选择押注"), IVORY, 16)
	_table_choices = OptionButton.new()
	_table_choices.name = "CasinoBetChoice"
	_table_choices.custom_minimum_size.y = 42
	_body.add_child(_table_choices)
	if not _wheel_sections.is_empty():
		_select_market(0)
	else: _populate_choices(choices,labels)
	if _station_spatial_table:
		_table_choices.accessibility_name = "%s，未选择时不能%s" % [_station_copy(2), _station_copy(1)]
		_table_choices.item_selected.connect(func(_index:int):_update_table(_active_table_chips))
	else:
		_table_choices.item_selected.connect(func(_index:int):_update_bet_preview())
	_add_text(_body, "本局投入（筹码）", IVORY, 16)
	_table_wager = _amount_field(_body, _table_min, _table_max, _table_min)
	_table_wager.name = "CasinoBetWager"
	_table_wager.value_changed.connect(func(_value:float):_update_bet_preview())
	_add_quick_stakes()
	var summary := PanelContainer.new()
	summary.add_theme_stylebox_override("panel",_box(Color("#263736"),Color("#747653"),9,12))
	_body.add_child(summary)
	_bet_preview = _add_text(summary,"",IVORY,16)
	_bet_preview.name = "CasinoStakePreview"
	var status := PanelContainer.new()
	status.add_theme_stylebox_override("panel", _box(Color("#1b2c2d"), Color("#455951"), 9, 12))
	var status_host: VBoxContainer = _world_receipt_slot if _world_table_active else _body
	status_host.add_child(status)
	if _world_table_active:_world_receipt_slot.show()
	_table_result = _add_text(status, "仅在你确认后开始一局。", MUTED, 16)
	_table_result.name = "CasinoBetResult"
	_table_button = _button(status_host, "确认投注 · 仅此一局", true)
	_table_button.name = "CasinoPlayOneRound"
	_table_button.pressed.connect(_bet)
	_update_table(chips)
	if _station_spatial_table:
		_station_spatial_hint = "对准台面按钮按 E · Tab 键盘面板 · Esc 离桌"
		set_dice_spatial(true)


## Physical tables share the same modal/receipt clock and the
## existing visit methods. Neither visibility nor focus selects an option.
## Showing the fallback changes visibility and focus, not the current round.
func _station_id() -> String:
	return _side_id if not _side_id.is_empty() else _main_id(_table_floor)

func _station_copy(column: int) -> String:
	return STATION_COPY[_station_id()][column]


func set_dice_spatial(spatial: bool) -> void:
	if not _station_spatial_table or not _modal_open or _station_spatial == spatial:
		return
	_station_spatial = spatial
	_reticle.mode = "idle"
	_card.visible = not spatial
	_world_dock_toggle.visible = not spatial
	_world_dock_toggle.text = "回到桌面"
	_world_dock_toggle.tooltip_text = "关闭键盘面板，使用桌面实体按钮（F1）。"
	_hint.text = _station_spatial_hint if spatial else ""
	_layout_interaction_hint()
	_refresh_chrome()
	if not spatial:
		var first: Control = _dialog_close if _table_choices.disabled else _table_choices
		if _side_id == "cup" and is_instance_valid(_observe) and not _observe.disabled:
			first = _observe
		elif is_instance_valid(_wheel_market) and not _wheel_market.disabled and _table_choices.selected < 0:
			first = _wheel_market
		first.grab_focus()


func set_station_aim(mode: String) -> void:
	if _station_spatial:
		_reticle.mode = mode


func set_dice_hud(copy: String) -> void:
	if not _station_spatial_table or _station_spatial_hint == copy:
		return
	_station_spatial_hint = copy
	if _station_spatial:
		_hint.text = _station_spatial_hint
		_refresh_chrome()


func set_dice_values(choice: String, stake: int) -> void:
	if not _station_spatial_table or not is_instance_valid(_table_choices) or not is_instance_valid(_table_wager):
		return
	# Opening the keyboard form must not arm the physical roll. No selection
	# is a real draft state, not a request to restore the form's first option.
	var selected := -1
	if _station_id() == "wheel" and not choice.is_empty():
		# The same number is not the same market: keep green and number:0
		# distinct, and never change an exact single-number bet to a color bet.
		for group_index in _wheel_sections.size():
			var group: Dictionary = _wheel_sections[group_index]
			if choice in group.values:
				if _wheel_market.selected != group_index:
					_wheel_market.select(group_index)
					_select_market(group_index)
				break
	for i in _table_choices.item_count:
		if str(_table_choices.get_item_metadata(i)) == choice and (_side_id != "cup" or _cup_ready):
			selected = i
			break
	var stake_valid := stake >= _table_min and stake <= int(_table_wager.max_value)
	_table_choices.select(selected if stake_valid else -1)
	if stake_valid:
		_table_wager.value = stake
	_update_table(_active_table_chips)


func dice_values() -> Dictionary:
	if not _station_spatial_table or not is_instance_valid(_table_choices) or not is_instance_valid(_table_wager):
		return {}
	# F1 is handled before the line edit loses focus. Commit only the draft
	# text here so a typed amount survives switching back to physical controls.
	var choice := "" if _table_choices.selected < 0 else str(_table_choices.get_selected_metadata())
	var amount_field := _table_wager.get_line_edit()
	if not _station_spatial and _table_wager.editable and amount_field.has_focus():
		var typed := amount_field.text.strip_edges()
		var amount := typed.to_int() if typed.length() <= 9 and typed.is_valid_int() else -1
		if amount < _table_min or amount > int(_table_wager.max_value):
			notice("输入量超出有效范围或不是整数。回到实体桌后请重新选择。")
			return {"choice": "", "wager": int(_table_wager.value)}
		_table_wager.apply()
	return {"choice": choice, "wager": int(_table_wager.value)}


func _populate_choices(choices: Array, labels: Array) -> void:
	_table_choices.clear()
	for idx in choices.size():
		_table_choices.add_item(str(labels[idx]) if idx<labels.size() else str(choices[idx]))
		_table_choices.set_item_metadata(idx,str(choices[idx]))
	if not choices.is_empty(): _table_choices.select(-1 if _station_spatial_table else 0)

func _select_market(index: int) -> void:
	if index<0 or index>=_wheel_sections.size(): return
	var group:Dictionary = _wheel_sections[index]
	_populate_choices(group.values,group.labels)
	if _station_spatial_table and is_instance_valid(_table_button):
		_update_table(_active_table_chips)
	else:
		_update_bet_preview()

func _add_quick_stakes() -> void:
	var spacing: Array = [[5,10],[10,25],[20,40]][clampi(_table_floor-1,0,2)]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	_body.add_child(row)
	var amounts := [_table_min,_table_min+int(spacing[0]),_table_min+int(spacing[1])]
	for i in amounts.size():
		var amount: int = amounts[i]
		if amount>_table_max: continue
		var quick := _button(row,("%d 最低" % amount) if i==0 else str(amount))
		quick.name = "CasinoQuickStake%d" % amount
		quick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		quick.set_meta("stake",amount)
		quick.pressed.connect(_set_quick_stake.bind(amount))
		_stake_shortcuts.append(quick)

func _set_quick_stake(amount: int) -> void:
	if amount>=_table_min and amount<=int(_table_wager.max_value) and _table_wager.editable:
		_table_wager.value=amount

func _update_bet_preview() -> void:
	if not is_instance_valid(_bet_preview) or not is_instance_valid(_table_wager) or not is_instance_valid(_table_choices): return
	if not _table_allowed:
		_bet_preview.text="当前资产不足，本桌不能确认。"
		return
	if _active_table_chips<_table_min:
		_bet_preview.text="筹码不足。换额不会自动下注。"
		return
	if _station_spatial_table and _side_id == "cup" and not _cup_ready:
		_bet_preview.text = "先免费观察藏花与换位；观察不消耗筹码。"
		return
	if _table_choices.selected<0:
		if _station_spatial_table and _station_id() == "wheel": _tableau.set_selection("")
		if _station_spatial_table:
			_bet_preview.text = "%s。只有%s时才会扣筹码。" % [_station_copy(0), _station_copy(1)]
		return
	var wager:=int(_table_wager.value)
	var choice:=str(_table_choices.get_selected_metadata())
	if _table_floor==3 and _side_id.is_empty(): _tableau.set_selection(choice)
	var preview:=Economy.preview(_table_floor,wager,choice) if _side_id.is_empty() else Side.preview(_table_floor,wager,choice)
	if preview.is_empty():
		_bet_preview.text="请选择有效的项目和投入。"
		return
	var gross:=int(preview.gross_max)
	var purpose:=_table_choices.get_item_text(_table_choices.selected)
	if _side_id=="cup" and not _cup_ready: purpose="先免费观察，再选茶盏"
	var max_text:="找中返还 %s（含本金），净增 %s" % [_amount(gross),_amount(gross-wager)] if _side_id=="cup" else "最高返还 %s（含本金），净增 %s" % [_amount(gross),_amount(gross-wager)]
	_bet_preview.text="%s · 本局投入 %s\n%s；未返还时净减 %s。" % [purpose,_amount(wager),max_text,_amount(wager)]
	if not str(preview.hit).is_empty(): _bet_preview.text+="\n最高返还的机会：%s。" % preview.hit
	if not str(preview.push).is_empty(): _bet_preview.text+="\n%s。" % preview.push

func _main_id(floor: int) -> String:
	return ["dice","cards","wheel"][clampi(floor-1,0,2)]

func set_table_allowed(allowed: bool) -> void:
	if _table_allowed == allowed:
		return
	_table_allowed = allowed
	_update_table(_active_table_chips)


func show_result(result: Dictionary) -> void:
	if not is_instance_valid(_table_result):
		var error := str(result.get("error", "本局未结算"))
		notice(error if not error.is_empty() else "本局未结算")
		return
	if not bool(result.get("ok", false)):
		_table_result.text = str(result.get("error", "本局未结算"))
		_table_result.add_theme_color_override("font_color", BAD)
		return
	_dismiss_notice()
	_history.push_front({
		"floor":_table_floor, "table":_heading.text, "choice":_settled_choice(str(result.get("choice",""))),
		"wager":int(result.get("wager",0)), "outcome":str(result.get("outcome","")),
		"gross":int(result.get("payout",0)), "net":int(result.get("delta",0)), "end":int(result.get("chips",0))
	})
	if _history.size()>HISTORY_LIMIT: _history.pop_back()
	# Both ways of using a physical console require a fresh selection after
	# a committed round. A rejected or unsaved action retains the draft.
	if _station_spatial_table:
		_table_choices.select(-1)
	if is_instance_valid(_tableau):
		_record = result.duplicate(true)
		_cup_ready = false
		_tableau.play(_side_id if not _side_id.is_empty() else _main_id(_table_floor),result)
		if _tableau.busy:
			if _direct_results:
				_tableau.complete_replay()
			else:
				_table_result.text = "本局已结算 · 正在回放实际经过"
				_table_result.add_theme_color_override("font_color", MUTED)
				_update_table(int(result.chips))
				table_cue.emit(_tableau.kind,"start")
			return
		table_cue.emit(_tableau.kind,"reveal")
	_print_receipt(result)


func _set_direct_results(enabled: bool) -> void:
	_direct_results = enabled
	if enabled and is_instance_valid(_tableau) and _tableau.busy and _tableau.kind!="observe":
		_tableau.complete_replay()

func _settled_choice(choice:String) -> String:
	var rules:=Economy.floor_rules(_table_floor) if _side_id.is_empty() else Side.rules(_table_floor)
	var options:Array=rules.get("choices",[])
	var names:Array=rules.get("labels",[])
	var found:=options.find(choice)
	if found>=0 and found<names.size(): return str(names[found])
	for market in rules.get("sections",[]):
		found=market.values.find(choice)
		if found>=0 and found<market.labels.size(): return str(market.labels[found])
	return "未记录"

func _print_receipt(result: Dictionary) -> void:
	var delta := int(result.get("delta", 0))
	var signed := _signed(delta)
	_table_result.text = "%s\n%s  ·  总返还 %s  ·  余额 %s" % [
		str(result.get("outcome", "本局已结算")),
		"退回本金" if bool(result.get("push", false)) else ("%s 筹码" % signed),
		_amount(int(result.get("payout", 0))), _amount(int(result.get("chips", 0)))]
	_table_result.add_theme_color_override("font_color", GOOD if delta > 0 else (BAD if delta < 0 else IVORY))
	_update_table(int(result.get("chips", 0)))

## Read-only phase: observation never costs chips. Busy is authoritative, so a
## settled result cannot be used to skip its reveal and start a new observation.
func cup_phase() -> String:
	if not _modal_open or _side_id != "cup" or not is_instance_valid(_tableau): return "idle"
	if _tableau.busy: return "observing" if _tableau.kind == "observe" else "revealing"
	if _cup_ready: return "ready"
	return "settled" if not _record.is_empty() and _tableau.kind == "cup" else "idle"

func observe_cups(challenge: Dictionary) -> void:
	if _side_id != "cup" or not is_instance_valid(_tableau) or cup_phase() not in ["idle","settled"]: return
	if _station_spatial_table: _table_choices.select(-1)
	_record.clear()
	_cup_ready = false
	_tableau.play("observe", challenge, 1.55 if _slow_follow.button_pressed else 1.0)
	var names := ["左","中","右"]
	var parts := PackedStringArray()
	for pair in challenge.swaps: parts.append("%s↔%s" % [names[pair[0]],names[pair[1]]])
	_observation.text = "开始在%s盏；依次互换：%s。" % [names[challenge.start], "、".join(parts)]
	_observation.visible = _text_follow.button_pressed
	_table_result.text = "从容观察中，尚未投入筹码。" if _slow_follow.button_pressed else "免费观察中，尚未投入筹码。"
	_update_table(_active_table_chips)

func can_confirm_round() -> bool:
	return _modal_open and is_instance_valid(_tableau) and not _tableau.busy and (_side_id!="cup" or _cup_ready)

func _playback_finished() -> void:
	if _side_id=="cup" and _tableau.kind=="observe":
		_cup_ready=true
		_table_result.text = "换位结束。选一盏，再确认投入。"
	elif not _record.is_empty():
		_print_receipt(_record)
		table_cue.emit(_tableau.kind,"reveal")
	_update_table(_active_table_chips)

func show_receipts() -> void:
	_open("本次来访  /  LEDGER","桌面收据")
	_add_text(_body,"只显示这次来访最近 %d 局。返还含本金，净变动已扣本局投入；换筹码不计为一局。" % HISTORY_LIMIT,MUTED,16)
	if _history.is_empty():
		_add_text(_body,"本次还没有已结算的局。",GOLD,19)
		return
	for receipt in _history:
		var card:=PanelContainer.new()
		card.add_theme_stylebox_override("panel",_box(JADE,RIM,10,12))
		_body.add_child(card)
		var content:=VBoxContainer.new()
		card.add_child(content)
		_add_text(content,"%dF · %s" % [receipt.floor,receipt.table],GOLD,17)
		_add_text(content,"选择：%s｜结果：%s" % [receipt.choice,receipt.outcome],IVORY,16)
		_add_text(content,"投入 %s  ·  返还 %s  ·  净变动 %s  ·  余额 %s" % [
			_amount(receipt.wager),_amount(receipt.gross),_signed(receipt.net),_amount(receipt.end)],MUTED,16)

func _signed(delta:int) -> String:
	return "+"+_amount(delta) if delta>0 else ("−"+_amount(-delta) if delta<0 else "±0")

func show_lift(floor: int, coins: int, chips: int, floors: Array) -> void:
	_open("金穗会馆  /  LIFT", "电梯选层")
	var picker := LiftPicker.new()
	_body.add_child(picker)
	picker.floor_chosen.connect(func(level: int) -> void: action.emit("floor",level))
	var assets := coins + mini(chips, Economy.MAX_INT - coins)
	var back := _card.find_child("CasinoDialogClose",true,false) as Button
	picker.configure(floor, assets, floors, back)
	_layout()


func _bet() -> void:
	if not _modal_open or _station_spatial or not is_instance_valid(_table_choices) or _table_choices.selected < 0 or _table_button.disabled:
		return
	action.emit("bet", {"wager": int(_table_wager.value), "choice": str(_table_choices.get_selected_metadata())})


func show_counter_line(speaker: String, text: String) -> void:
	var host := _world_receipt_slot if counter_is_open() else _body
	var old := host.get_node_or_null("CasinoCounterDialogue")
	if old != null:
		host.remove_child(old)
		old.queue_free()
	var callout := PanelContainer.new()
	callout.name = "CasinoCounterDialogue"
	callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	callout.add_theme_stylebox_override("panel", _box(JADE, RIM, 9, 9))
	host.add_child(callout)
	if host == _world_receipt_slot:
		host.show()
	else:
		host.move_child(callout, 0)
	var caption := _add_text(callout, "%s：%s" % [speaker, text], IVORY, 16)
	caption.accessibility_live = AccessibilityServer.LIVE_POLITE
	var expiry := Timer.new()
	expiry.one_shot = true
	callout.add_child(expiry)
	expiry.timeout.connect(func() -> void:
		if callout.get_parent() != host:
			return
		host.remove_child(callout)
		callout.queue_free()
		if host == _world_receipt_slot and host.get_child_count() == 0:
			host.hide())
	expiry.start(5.0)


func _member_cards(coins: int, chips: int, member_tier: int) -> void:
	_add_text(_body, "会员卡", GOLD, 19)
	_add_text(_body, "办卡免费，按金币与可兑筹码合计核验。上楼时仍需复核余额。", MUTED, 15)
	for tier: int in [2, 3]:
		var name_on_card := "银穗卡" if tier == 2 else "金穗卡"
		var min_wallet := Economy.membership_minimum(tier)
		var covered := member_tier >= tier
		var eligible := Economy.meets_membership_assets(tier, coins, chips)
		var status := "已开通" if covered else ("免费办理" if eligible else "未达标")
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel", _box(JADE, RIM, 9, 9))
		_body.add_child(badge)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		badge.add_child(row)
		var copy := VBoxContainer.new()
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		copy.add_theme_constant_override("separation", 1)
		row.add_child(copy)
		_add_text(copy, "%s · %dF" % [name_on_card, tier], IVORY, 17)
		_add_text(copy, "%s 金币门槛" % _amount(min_wallet), MUTED, 14)
		var button := _button(row, status, eligible and not covered)
		button.name = "CasinoMembership%d" % tier
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = covered or not eligible
		button.tooltip_text = "包括二楼和三楼" if tier == 3 else "可进入二楼"
		button.accessibility_name = "%s，%d 楼，%s 金币门槛，%s" % [name_on_card, tier, _amount(min_wallet), status]
		button.pressed.connect(func() -> void: action.emit("membership", tier))


func _update_table(chips: int) -> void:
	if not is_instance_valid(_table_balance):
		return
	_active_table_chips = chips
	var revealing: bool = _tableau.busy and _tableau.kind!="observe"
	if revealing:
		# Settlement is durable at this point; don't spoil it with a changed
		# balance or field clamp, or pretend that the previous balance is current.
		_table_balance.text = "筹码已结算 · 回放后显示余额"
	else:
		_table_balance.text = "筹码余额 %s   /   本桌限额 %s–%s" % [
			_amount(chips), _amount(_table_min), _amount(_table_max)]
		_table_wager.max_value = maxi(_table_min, mini(chips, _table_max))
	_table_wager.editable = _table_allowed and chips >= _table_min and not _tableau.busy
	_table_choices.disabled = not _table_wager.editable or (_station_spatial_table and _side_id == "cup" and not _cup_ready)
	var needs_choice := _station_spatial_table and _table_choices.selected < 0
	_table_button.disabled = not _table_wager.editable or _table_choices.item_count == 0 or needs_choice or not can_confirm_round()
	var confirm_text := ("%s · 仅此一局" % _station_copy(1)) if _station_spatial_table else "确认投注 · 仅此一局"
	_table_button.text = ("未满足本楼会员或余额要求" if not _table_allowed else
		("筹码不足 · 请先兑换" if chips < _table_min else confirm_text))
	if is_instance_valid(_tableau):
		if _tableau.busy: _table_button.text = "正在观察…" if _tableau.kind=="observe" else "正在回放本局…"
		elif _side_id=="cup" and not _cup_ready and _table_wager.editable: _table_button.text = "请先免费观察换位"
		elif needs_choice and _table_wager.editable: _table_button.text = _station_copy(0)
	if is_instance_valid(_wheel_market): _wheel_market.disabled = not _table_wager.editable
	for quick in _stake_shortcuts:
		quick.disabled = not _table_wager.editable or int(quick.get_meta("stake"))>int(_table_wager.max_value) or _tableau.busy
	if is_instance_valid(_observe):
		_observe.disabled = _tableau.busy or _cup_ready
		_slow_follow.disabled = _tableau.busy or _cup_ready
	if not revealing:_update_bet_preview()


func _build_status() -> void:
	_brand = _floating(_screen, "CasinoStatus")
	_brand.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 2)
	_brand.add_child(stack)
	_nameplate = _add_text(stack, "金穗会馆", GOLD, 19, false)
	_wallet = _add_text(stack, "", IVORY, 17, false)
	_leave_button = _button(_screen, "返回农场")
	_leave_button.name = "CasinoLeave"
	_leave_button.focus_mode = Control.FOCUS_NONE
	_leave_button.pressed.connect(func() -> void: action.emit("leave", null))
	_ledger_button=_button(_screen,"桌面收据")
	_ledger_button.name="CasinoOpenReceipts"
	_ledger_button.focus_mode=Control.FOCUS_NONE
	_ledger_button.pressed.connect(func() -> void:action.emit("receipts",null))
	_reticle = StationReticle.new()
	_reticle.name = "CasinoAimMark"
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_reticle)
	_hint_card = _floating(_screen, "CasinoInteractPrompt")
	_hint = _add_text(_hint_card, "", IVORY, 18)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_card.hide()
	_notice_card = _floating(_screen, "CasinoNotice")
	_notice_label = _add_text(_notice_card, "", GOLD, 17)
	_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_card.hide()
	_notice_timer = Timer.new()
	_notice_timer.one_shot = true
	_notice_timer.wait_time = 3.0
	_notice_timer.timeout.connect(_notice_card.hide)
	add_child(_notice_timer)


func _build_arrival() -> void:
	_arrival = Control.new()
	_arrival.name = "CasinoArrival"
	_arrival.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_arrival)
	_arrival.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cinema_bar(false)
	_cinema_bar(true)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color("#192827ed"), GOLD, 10, 15))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrival.add_child(panel)
	_edges(panel, 0, 1, 0, 1, 24, -163, 347, -30)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	panel.add_child(stack)
	_add_text(stack, "溪谷来访  /  THE GOLDEN SHEAF", GOLD, 15)
	_arrival_title = _add_text(stack, "", IVORY, 27)
	_arrival_subtitle = _add_text(stack, "", MUTED, 17)
	_arrival_skip = _button(_arrival, "跳过过场")
	_edges(_arrival_skip, 1, 1, 1, 1, -142, -78, -22, -31)
	_arrival_skip.pressed.connect(func() -> void: action.emit("skip", null))
	_arrival_cancel = _button(_arrival, "取消行程")
	_arrival_cancel.name = "CancelBikeArrival"
	_edges(_arrival_cancel, 1, 1, 1, 1, -272, -78, -152, -31)
	_arrival_cancel.pressed.connect(func() -> void: action.emit("cancel_cycle", null))
	_arrival.hide()


func _cinema_bar(bottom: bool) -> void:
	var strip := ColorRect.new()
	strip.color = Color(0.04, 0.065, 0.06, 0.88)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrival.add_child(strip)
	if bottom:
		_edges(strip, 0, 1, 1, 1, 0, -21, 0, 0)
	else:
		_edges(strip, 0, 0, 1, 0, 0, 0, 0, 21)


func _build_modal() -> void:
	_veil = ColorRect.new()
	_veil.name = "CasinoDialogBackdrop"
	_veil.color = Color(0.025, 0.06, 0.057, 0.73)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_screen.add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card = PanelContainer.new()
	_card.name = "CasinoDialog"
	_standard_dialog_skin = _box(INK, RIM, 16, 23)
	_counter_dialog_skin = _box(Color("#162322f7"), Color("#887654"), 14, 16)
	_card.add_theme_stylebox_override("panel", _standard_dialog_skin)
	_veil.add_child(_card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	_card.add_child(stack)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	stack.add_child(header)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 1)
	header.add_child(titles)
	_eyebrow = _add_text(titles, "", GOLD, 15)
	_heading = _add_text(titles, "", IVORY, 29)
	var leave := _button(header, "返家")
	leave.name = "CasinoDialogReturn"
	leave.tooltip_text = "筹码会按 1:1 兑回游戏金币。"
	leave.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	leave.pressed.connect(func() -> void: action.emit("leave", null))
	var close := _button(header, "关闭")
	close.name = "CasinoDialogClose"
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void: action.emit("close", null))
	close.tooltip_text = "关闭（Esc）"
	_dialog_return = leave
	_dialog_close = close
	var divider := HSeparator.new()
	stack.add_child(divider)
	_board_slot = VBoxContainer.new()
	_board_slot.name = "CasinoPinnedTableau"
	stack.add_child(_board_slot)
	_board_slot.hide()
	var scroll := ScrollContainer.new()
	scroll.name = "CasinoDialogScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_dialog_scroll = scroll
	stack.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)
	_world_receipt_slot = VBoxContainer.new()
	_world_receipt_slot.name = "CasinoWorldReceipt"
	_world_receipt_slot.add_theme_constant_override("separation",6)
	stack.add_child(_world_receipt_slot)
	_world_receipt_slot.hide()
	# Keep the bar above the scrim, so failed exchanges are readable.
	_screen.move_child(_notice_card, -1)
	_world_dock_toggle = _button(_screen, "隐藏控制")
	_world_dock_toggle.name = "CasinoWorldDockToggle"
	_world_dock_toggle.tooltip_text = "隐藏控制面板，可完整查看第一人称桌面。Esc 离桌。"
	_world_dock_toggle.pressed.connect(_toggle_world_dock)
	_world_dock_toggle.hide()
	_veil.hide()


func _toggle_world_dock() -> void:
	if not _world_table_active or not _modal_open:return
	if _station_spatial_table:
		action.emit("dice_spatial", null)
		return
	_card.visible = not _card.visible
	_world_dock_toggle.text = "隐藏控制" if _card.visible else "显示控制"



func world_replay_frame() -> Array:
	if not _world_table_active or not _modal_open or not is_instance_valid(_tableau):
		return []
	return [_tableau.kind, _tableau.sample, clampf(_tableau.elapsed/_tableau.length,0.,1.) if _tableau.length>0. else 1.]


func world_pointer_available(at: Vector2) -> bool:
	if not _world_table_active or not _modal_open or not is_instance_valid(_card):
		return false
	var local_point := _card.get_global_transform_with_canvas().affine_inverse()*at
	return not _card.visible or not Rect2(Vector2.ZERO,_card.size).has_point(local_point)


func counter_is_open() -> bool:
	return _counter_dock_active and _modal_open


func counter_pointer_available(at: Vector2) -> bool:
	if not counter_is_open() or not is_instance_valid(_card):
		return false
	var local_point := _card.get_global_transform_with_canvas().affine_inverse() * at
	return not Rect2(Vector2.ZERO, _card.size).has_point(local_point)


func _layout() -> void:
	if not is_instance_valid(_card):
		return
	if is_instance_valid(_tableau):
		_tableau.custom_minimum_size.y = 70 if _screen.size.y < 560.0 else 102
	var width := minf(maxf(280.0, _screen.size.x - 32.0), 628.0)
	var ceiling := 487.0 if _body.has_node("CasinoLiftPicker") else 640.0
	var height := minf(maxf(320.0, _screen.size.y - 52.0), ceiling)
	if _counter_dock_active:
		var counter_margin := 14.0 if _screen.size.x < 1100.0 else 22.0
		var counter_width := minf(clampf(_screen.size.x * .34, 290.0, 398.0), _screen.size.x - 2.0 * counter_margin)
		var counter_height := minf(maxf(220.0, _screen.size.y - 98.0), 548.0)
		var dock_top := -22.0 - counter_height * .5
		var dock_bottom := -22.0 + counter_height * .5
		_edges(_card, 1, .5, 1, .5, -counter_width - counter_margin, dock_top, -counter_margin, dock_bottom)
		_edges(_notice_card, 1, .5, 1, .5, -counter_width - counter_margin, dock_bottom + 8.0, -counter_margin, dock_bottom + 56.0)
	elif _world_table_active:
		var dock_width:=clampf(_screen.size.x*.34,280.0,405.0)
		dock_width=minf(dock_width,_screen.size.x-16.)
		var dock_margin := 12.0 if _screen.size.x<760. else 20.0
		var dock_height:=minf(maxf(244.0,_screen.size.y-2.*dock_margin-48.),650.0)
		_edges(_world_dock_toggle,1,0,1,0,-dock_margin-125.,dock_margin,-dock_margin,dock_margin+38.)
		_edges(_card,1,.5,1,.5,-dock_width-dock_margin,24.-dock_height*.5,-dock_margin,24.+dock_height*.5)
	else:
		_edges(_card, 0.5, 0.5, 0.5, 0.5, -width * 0.5, -height * 0.5, width * 0.5, height * 0.5)
	_edges(_brand, 0, 0, 0, 0, 20, 20, 282, 90)
	_edges(_leave_button, 1, 0, 1, 0, -122, 20, -20, 62)
	if _screen.size.x<545: _edges(_ledger_button,1,0,1,0,-126,70,-20,112)
	else: _edges(_ledger_button,1,0,1,0,-238,20,-132,62)
	_edges(_reticle, 0.5, 0.5, 0.5, 0.5, -16, -16, 16, 16)
	_layout_interaction_hint()
	if not _counter_dock_active:
		_edges(_notice_card, 0.5, 1, 0.5, 1, -width * 0.5, -138, width * 0.5, -94)


func _layout_interaction_hint() -> void:
	var width := minf(maxf(280.0, _screen.size.x - 32.0), 628.0)
	if _station_spatial and _side_id == "peg":
		# In a close look at the bagatelle the launch lever sits along the
		# bottom edge. Use the clear band above its result board instead.
		var half := minf(width, 580.0) * .5
		_hint.add_theme_font_size_override("font_size", 15)
		_edges(_hint_card, .5, 0, .5, 0, -half, 10., half, 50.)
	else:
		_hint.add_theme_font_size_override("font_size", 18)
		_edges(_hint_card, .5, 1, .5, 1, -width * .5, -80., width * .5, -26.)


func _refresh_chrome() -> void:
	var roaming := not _arrival.visible and not _modal_open
	_brand.visible = roaming
	_reticle.visible = roaming or _station_spatial
	_leave_button.visible = roaming
	_ledger_button.visible = roaming
	_hint_card.visible = (roaming or _station_spatial) and not _hint.text.is_empty()


func _open(eyebrow: String, title: String) -> void:
	_clear_content()
	_modal_open = true
	_eyebrow.text = eyebrow
	_heading.text = title
	_veil.show()
	_layout()
	_refresh_chrome()


func _clear_content() -> void:
	_dismiss_notice()
	_board_slot.hide()
	_counter_dock_active = false
	_exchange_mode = ""
	_exchange_revision += 1
	_dialog_scroll.scroll_vertical = 0
	_card.add_theme_stylebox_override("panel", _standard_dialog_skin)
	_heading.add_theme_font_size_override("font_size", 29)
	_dialog_return.show()
	_world_table_active = false
	if _station_spatial_table:
		_hint.text = ""
		_world_dock_toggle.tooltip_text = "隐藏控制面板，可完整查看第一人称桌面。Esc 离桌。"
	_station_spatial_table = false
	_station_spatial = false
	_station_spatial_hint = ""
	_reticle.mode = "idle"
	_layout_interaction_hint()
	_world_dock_toggle.hide()
	_card.show()
	_veil.color.a = 0.73
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	for board in _board_slot.get_children():
		_board_slot.remove_child(board)
		board.queue_free()
	_world_receipt_slot.hide()
	for receipt in _world_receipt_slot.get_children():
		_world_receipt_slot.remove_child(receipt)
		receipt.queue_free()
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_table_balance = null
	_table_result = null
	_table_wager = null
	_table_choices = null
	_table_button = null
	_table_floor = 0
	_wheel_market = null
	_wheel_sections = []
	_bet_preview = null
	_stake_shortcuts.clear()
	_slow_follow = null
	_tableau = null
	_observe = null
	_observation = null
	_text_follow = null
	_cup_ready = false
	_side_id = ""
	_record = {}


func _metric_line(first: String, second: String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(JADE, RIM, 10, 12))
	_body.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	var left := _add_text(row, first, IVORY, 18)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := _add_text(row, second, GOLD, 18)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _divider() -> void:
	_body.add_child(HSeparator.new())


func _amount_field(parent: Node, minimum: int, maximum: int, value: int) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.step = 1
	spin.value = value
	spin.custom_minimum_size.y = 42
	parent.add_child(spin)
	return spin


func _button(parent: Node, caption: String, emphasized: bool = false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 42
	if emphasized:
		button.add_theme_stylebox_override("normal", _box(GOLD, GOLD, 8, 10))
		button.add_theme_stylebox_override("hover", _box(Color("#fae0ac"), GOLD, 8, 10))
		button.add_theme_stylebox_override("pressed", _box(Color("#cba261"), GOLD, 8, 10))
		for style in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			button.add_theme_color_override(style, INK)
	parent.add_child(button)
	return button


func _add_text(parent: Node, value: String, color: Color, size: int = 18, wrap: bool = true) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _floating(parent: Node, title: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = title
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _box(Color("#192827f2"), RIM, 10, 11))
	parent.add_child(panel)
	return panel


func _edges(control: Control, left: float, top: float, right: float, bottom: float, x0: float, y0: float, x1: float, y1: float) -> void:
	control.set_anchor(SIDE_LEFT, left)
	control.set_anchor(SIDE_TOP, top)
	control.set_anchor(SIDE_RIGHT, right)
	control.set_anchor(SIDE_BOTTOM, bottom)
	control.offset_left = x0
	control.offset_top = y0
	control.offset_right = x1
	control.offset_bottom = y1


func _theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 18
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Microsoft YaHei UI", "Noto Sans CJK SC", "PingFang SC"])
	theme.default_font = face
	for control_type in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", control_type, _box(JADE, RIM, 8, 10))
		theme.set_stylebox("hover", control_type, _box(Color("#3b504a"), GOLD, 8, 10))
		theme.set_stylebox("pressed", control_type, _box(Color("#182827"), GOLD, 8, 10))
		theme.set_stylebox("disabled", control_type, _box(Color("#243030"), Color("#424c46"), 8, 10))
		theme.set_color("font_color", control_type, IVORY)
		theme.set_color("font_hover_color", control_type, IVORY)
		theme.set_color("font_pressed_color", control_type, IVORY)
		theme.set_color("font_disabled_color", control_type, Color("#a4ada3"))
		var focus := _box(Color.TRANSPARENT, GOLD, 8, 10)
		focus.set_border_width_all(2)
		theme.set_stylebox("focus", control_type, focus)
	theme.set_stylebox("panel", "PopupMenu", _box(JADE, RIM, 8, 7))
	theme.set_stylebox("hover", "PopupMenu", _box(Color("#435d54"), GOLD, 4, 6))
	theme.set_color("font_color", "PopupMenu", IVORY)
	theme.set_color("font_hover_color", "PopupMenu", IVORY)
	theme.set_stylebox("normal", "LineEdit", _box(JADE, RIM, 8, 10))
	theme.set_color("font_color", "LineEdit", IVORY)
	return theme


func _box(fill: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding
	box.content_margin_top = padding
	box.content_margin_right = padding
	box.content_margin_bottom = padding
	return box


func _amount(number: int) -> String:
	var plain := str(number)
	if plain.length() < 4:
		return plain
	var grouped := PackedStringArray()
	while plain.length() > 3:
		grouped.insert(0, plain.right(3))
		plain = plain.left(-3)
	grouped.insert(0, plain)
	return ",".join(grouped)
