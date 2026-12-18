extends RefCounted
## Pure rules for offline, fictional-coin casino games. No payments or persistence here.
## The caller supplies the current authoritative balances and persists the result atomically.

# Tier 1 denotes public access (no card). A tier 3 card includes tier 2.
const PUBLIC_MEMBERSHIP := 1
const MEMBERSHIP_MINIMUMS := {1: 0, 2: 10_000, 3: 100_000}

const FARM_RESERVE := 60
const CHIP_CAP := 30_000 # Caps exchanging coins for chips, never caps credited winnings.
const MAX_INT := 9_223_372_036_854_775_807
const RED_POCKETS := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const WHEEL_SECTIONS := [
	{"name":"颜色", "values":["red","black","green"], "labels":["红色", "黑色", "绿色 0"]},
	{"name":"单双", "values":["odd","even"], "labels":["单数 1–35","双数 2–36"]},
	{"name":"区段", "values":["dozen:1","dozen:2","dozen:3"], "labels":["第一组 1–12","第二组 13–24","第三组 25–36"]},
	{"name":"单号", "values":[], "labels":[]}
]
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
		"rules": "每局只选一项。37 格等概率；0 为绿，不算单双或区段。选单号也可选 0，赔率与绿色 0 相同。"
	},
}

static func floor_rules(floor: int) -> Dictionary:
	var rules: Dictionary = FLOORS.get(floor, {}).duplicate(true)
	if floor==3:
		var sections: Array = WHEEL_SECTIONS.duplicate(true)
		var straight: Dictionary = sections[-1]
		for number in 37:
			straight.values.append("number:%d" % number)
			var color_copy := "绿" if number==0 else ("红" if number in RED_POCKETS else "黑")
			straight.labels.append("%d 号 · %s" % [number,color_copy])
		rules["sections"] = sections
	return rules

## Number of covered pockets, gross multiplier and canonical input validation
## are shared by the preview and settlement.
static func wheel_market(choice: String) -> Vector2i:
	if choice in ["red","black","odd","even"]:
		return Vector2i(18,2)
	if choice in ["dozen:1","dozen:2","dozen:3"]:
		return Vector2i(12,3)
	if choice=="green":
		return Vector2i(1,36)
	if choice.begins_with("number:"):
		var text := choice.substr(7)
		if text.is_valid_int():
			var n := int(text)
			if n>=0 and n<=36 and text==str(n):
				return Vector2i(1,36)
	return Vector2i.ZERO

static func wheel_hit(pocket: int, choice: String) -> bool:
	if pocket<0 or pocket>36 or wheel_market(choice)==Vector2i.ZERO:
		return false
	match choice:
		"red": return pocket in RED_POCKETS
		"black": return pocket!=0 and not pocket in RED_POCKETS
		"green": return pocket==0
		"odd": return pocket%2==1
		"even": return pocket!=0 and pocket%2==0
		"dozen:1": return pocket>=1 and pocket<=12
		"dozen:2": return pocket>=13 and pocket<=24
		"dozen:3": return pocket>=25 and pocket<=36
	return pocket==int(choice.substr(7))

static func preview(floor: int, wager: int, choice: String) -> Dictionary:
	var rule: Dictionary = FLOORS.get(floor,{})
	if rule.is_empty() or wager<int(rule.min_bet) or wager>int(rule.max_bet):
		return {}
	if floor==3:
		var market:=wheel_market(choice)
		if market==Vector2i.ZERO: return {}
		return {"gross_max":wager*market.y,"hit":"%d / 37" % market.x,"push":""}
	if choice not in rule.choices: return {}
	return {"gross_max":wager*2,"hit":"15 / 36" if floor==1 else "24 / 51",
		"push":"和值为 7 退回本金" if floor==1 else "同点退回本金"}

static func membership_minimum(floor: int) -> int:
	return int(MEMBERSHIP_MINIMUMS.get(floor, -1))

static func meets_membership_assets(floor: int, coins: int, chips: int) -> bool:
	var required := membership_minimum(floor)
	if required < 0 or coins < 0 or chips < 0:
		return false
	# Chips are redeemable 1:1 in this game. Compare the remainder to
	# avoid even the theoretical int64 overflow of adding two balances.
	return coins >= required or chips >= required - coins

## Machine-readable entry decision. The visit itself handles descending.
static func floor_access_reason(floor: int, coins: int, chips: int, tier: int) -> String:
	if membership_minimum(floor) < 0:
		return "invalid_floor"
	if coins < 0 or chips < 0:
		return "invalid_wallet"
	if not MEMBERSHIP_MINIMUMS.has(tier):
		return "invalid_membership"
	if not meets_membership_assets(floor, coins, chips):
		return "insufficient_assets"
	if tier < floor:
		return "membership_required"
	return ""

static func has_floor_membership(floor: int, coins: int, chips: int, tier: int) -> bool:
	return floor_access_reason(floor, coins, chips, tier).is_empty()

## Historical asset guard kept for pure table settlement callers and previews.
## Do not use this as an access decision for the production casino visit.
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
	if (floor==3 and wheel_market(choice)==Vector2i.ZERO) or (floor!=3 and choice not in rules["choices"]):
		return _reject(chips, "请先选择本桌的一个有效结果。")
	if wager < int(rules["min_bet"]) or wager > int(rules["max_bet"]):
		return _reject(chips, "本桌每局限 %d–%d 筹码。" % [rules["min_bet"], rules["max_bet"]])
	if wager > chips:
		return _reject(chips, "筹码不足，可到柜台兑换。")
	if rng == null:
		return _reject(chips, "无法开始本局。")
	# Ensure all possible payouts fit before consuming randomness.
	var largest_factor := wheel_market(choice).y if floor==3 else 2
	if chips > MAX_INT - (wager * (largest_factor - 1)):
		return _reject(chips, "余额太高，请先把筹码换回金币。")

	var values: Array = []
	var outcome := ""
	var actual := ""
	var factor := 2
	var wheel_matches := false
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
			factor = largest_factor
			wheel_matches = wheel_hit(pocket,choice)
			var word := "绿色" if actual == "green" else ("红色" if actual == "red" else "黑色")
			values = [pocket]
			outcome = "滚珠落在 %d · %s" % [pocket, word]

	var won := wheel_matches if floor==3 else actual==choice and not push
	var payout := wager if push else (wager * factor if won else 0)
	var delta := payout - wager
	return {"ok": true, "error": "", "chips": chips + delta, "delta": delta,
		"wager": wager, "choice":choice, "payout": payout, "won": won, "push": push, "outcome": outcome, "values": values}

static func card_label(card: int) -> String:
	if card < 0 or card >= 52:
		return ""
	@warning_ignore("integer_division")
	return "%s%s" % [SUITS[card / 13], RANKS[card % 13]]

static func _reject(chips: int, reason: String) -> Dictionary:
	return {"ok": false, "error": reason, "chips": chips, "delta": 0, "payout": 0,
		"won": false, "push": false, "outcome": "", "values": []}
