extends RefCounted
## Pure rules for offline, fictional-coin casino games. No payments or persistence here.
## The caller supplies the current authoritative balances and persists the result atomically.

const FARM_RESERVE := 60
const CHIP_CAP := 30_000 # Caps exchanging coins for chips, never caps credited winnings.
const MAX_INT := 9_223_372_036_854_775_807
const RED_POCKETS := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const SUITS := ["♠", "♥", "♦", "♣"]
const RANKS := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]

const FLOORS := {
	1: {
		"title": "一楼 · 翡翠骰桌", "asset_min": 0, "min_bet": 5, "max_bet": 30,
		"choices": ["low", "high"], "labels": ["小 2–6", "大 8–12"],
		"rules": "两颗骰子相加。2–6 为小，8–12 为大，7 退还本金。命中共返 2 倍（含本金）。"
	},
	2: {
		"title": "二楼 · 绯红牌室", "asset_min": 600, "min_bet": 25, "max_bet": 100,
		"choices": ["high", "low"], "labels": ["玩家较大", "玩家较小"],
		"rules": "洗一副 52 张的牌，不放回抽两张，玩家与庄家各一张。A 最大，花色不比大小；同点退还本金，命中共返 2 倍（含本金）。"
	},
	3: {
		"title": "三楼 · 金顶轮盘", "asset_min": 2000, "min_bet": 60, "max_bet": 300,
		"choices": ["red", "black", "green"], "labels": ["红色", "黑色", "绿色 0"],
		"rules": "0–36 共 37 个等概率格：18 红、18 黑、1 绿。红黑命中共返 2 倍；绿 0 命中共返 36 倍（均含本金）。"
	},
}

static func floor_rules(floor: int) -> Dictionary:
	return FLOORS.get(floor, {}).duplicate(true)

static func can_enter(floor: int, coins: int, chips: int) -> bool:
	if not FLOORS.has(floor) or coins < 0 or chips < 0:
		return false
	var minimum := int(FLOORS[floor]["asset_min"])
	return coins >= minimum or chips >= minimum - coins

static func exchange_limit(coins: int, chips: int) -> int:
	if coins <= FARM_RESERVE or chips < 0 or chips >= CHIP_CAP:
		return 0
	return mini(coins - FARM_RESERVE, CHIP_CAP - chips)

static func settle(floor: int, coins: int, chips: int, wager: int, choice: String, rng: RandomNumberGenerator) -> Dictionary:
	if not FLOORS.has(floor):
		return _reject(chips, "不存在此楼层。")
	if not can_enter(floor, coins, chips):
		return _reject(chips, "金币和筹码合计未达到本楼门槛。")
	var rules: Dictionary = FLOORS[floor]
	if choice not in rules["choices"]:
		return _reject(chips, "请先选择本桌的一个有效结果。")
	if wager < int(rules["min_bet"]) or wager > int(rules["max_bet"]):
		return _reject(chips, "本桌每局限 %d–%d 筹码。" % [rules["min_bet"], rules["max_bet"]])
	if wager > chips:
		return _reject(chips, "筹码不足，可到柜台兑换。")
	if rng == null:
		return _reject(chips, "无法开始本局。")
	# Ensure all possible payouts fit before consuming randomness.
	var largest_factor := 36 if floor == 3 and choice == "green" else 2
	if chips > MAX_INT - (wager * (largest_factor - 1)):
		return _reject(chips, "余额太高，请先把筹码换回金币。")

	var values: Array = []
	var outcome := ""
	var actual := ""
	var factor := 2
	var push := false
	match floor:
		1:
			var first := rng.randi_range(1, 6)
			var second := rng.randi_range(1, 6)
			var sum := first + second
			push = sum == 7
			actual = "low" if sum < 7 else "high"
			var word := "和局" if push else ("小" if actual == "low" else "大")
			values = [first, second]
			outcome = "%d ＋ %d ＝ %d · %s" % [first, second, sum, word]
		2:
			var player := rng.randi_range(0, 51)
			var dealer := rng.randi_range(0, 50)
			if dealer >= player:
				dealer += 1
			var player_rank := player % 13
			var dealer_rank := dealer % 13
			push = player_rank == dealer_rank
			actual = "low" if player_rank < dealer_rank else "high"
			var word := "同点" if push else ("玩家较小" if actual == "low" else "玩家较大")
			values = [player, dealer]
			outcome = "玩家 %s · 庄家 %s · %s" % [card_label(player), card_label(dealer), word]
		3:
			var pocket := rng.randi_range(0, 36)
			actual = "green" if pocket == 0 else ("red" if pocket in RED_POCKETS else "black")
			factor = 36 if actual == "green" else 2
			var word := "绿色" if actual == "green" else ("红色" if actual == "red" else "黑色")
			values = [pocket]
			outcome = "滚珠落在 %d · %s" % [pocket, word]

	var won := actual == choice and not push
	var payout := wager if push else (wager * factor if won else 0)
	var delta := payout - wager
	return {"ok": true, "error": "", "chips": chips + delta, "delta": delta,
		"payout": payout, "won": won, "push": push, "outcome": outcome, "values": values}

static func card_label(card: int) -> String:
	if card < 0 or card >= 52:
		return ""
	@warning_ignore("integer_division")
	return "%s%s" % [SUITS[card / 13], RANKS[card % 13]]

static func _reject(chips: int, reason: String) -> Dictionary:
	return {"ok": false, "error": reason, "chips": chips, "delta": 0, "payout": 0,
		"won": false, "push": false, "outcome": "", "values": []}
