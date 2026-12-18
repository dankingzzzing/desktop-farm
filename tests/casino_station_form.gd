extends SceneTree
## Exercise the actual fallback/spatial bridge without a world, wallet or RNG.
const HUD := preload("res://scripts/casino_hud.gd")
const ECONOMY := preload("res://scripts/casino_economy.gd")
var screen: CanvasLayer
var bets: Array = []
var passed := 0
var failed := 0

func _initialize() -> void:
	print("CASINO_STATION_FORM_PID ", OS.get_process_id())
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ", label)

func select_option(id: String) -> void:
	var opts: OptionButton = screen._table_choices
	for i in opts.item_count:
		if str(opts.get_item_metadata(i)) == id:
			opts.select(i)
			opts.item_selected.emit(i)
			return

func _run() -> void:
	screen = HUD.new()
	root.add_child(screen)
	screen.action.connect(func(kind: String, data: Variant):
		if kind == "bet": bets.append(data))
	await process_frame
	screen.show_table(2, ECONOMY.floor_rules(2), 250, true, true, true)
	var opts: OptionButton = screen._table_choices
	var confirm: Button = screen._table_button
	check(not screen._card.visible and not screen._world_dock_toggle.visible, "world-only start")
	check(opts.selected == -1 and confirm.disabled and screen.dice_values().choice == "", "no default")
	screen.set_dice_spatial(false)
	check(screen._card.visible and root.gui_get_focus_owner() == opts, "keyboard fallback focus")
	check("庄家" in opts.accessibility_name and "骰" not in opts.accessibility_name, "cards-specific accessible name")
	check(opts.item_count == 2 and opts.get_item_text(0) == "玩家较大" and opts.get_item_text(1) == "玩家较小", "genuine card rules")
	select_option("low")
	screen._table_wager.value = 75
	check(not confirm.disabled and "发牌" in confirm.text, "explicit choice arms deal")
	check(screen.dice_values() == {"choice":"low","wager":75}, "fallback returns explicit draft")
	screen.set_dice_spatial(true)
	screen._bet()
	check(bets.is_empty(), "hidden fallback cannot fire")
	screen.set_dice_values("high",50)
	screen.set_dice_spatial(false)
	check(screen.dice_values() == {"choice":"high","wager":50}, "world draft round-trips")
	screen.show_result({"ok":false,"error":"fixture rejection"})
	check(opts.selected >= 0 and not confirm.disabled, "rejected request keeps draft")
	screen._bet()
	check(bets == [{"choice":"high","wager":50}], "one explicit request; no implied bet")
	var receipt := {"ok":true,"choice":"high","wager":50,"payout":50,"delta":0,"chips":250,
		"push":true,"outcome":"同点","values":[2,15]}
	screen.show_result(receipt)
	check(opts.selected == -1 and confirm.disabled and screen._tableau.busy, "committed round disarms during reveal")
	screen._bet()
	screen._tableau.complete_replay()
	check(opts.selected == -1 and confirm.disabled and bets.size() == 1, "repeat needs new choice")
	check(screen._table_result.text.contains("退回本金"), "actual push receipt")
	screen.set_dice_spatial(true)
	screen.set_table_allowed(false)
	screen.set_dice_spatial(false)
	check(root.gui_get_focus_owner() == screen._dialog_close, "ineligible fallback can leave")
	screen.close_panel()
	check(not screen.is_open(), "closed")
	screen.queue_free()
	await process_frame
	print("CASINO_STATION_FORM ", passed, "/", passed + failed)
	quit(0 if failed == 0 else 1)
