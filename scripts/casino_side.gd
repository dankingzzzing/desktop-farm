extends RefCounted
## Local, optional side tables. Presentation consumes these exact samples, never rerolls.
const Economy := preload("res://scripts/casino_economy.gd")
const LANES := ["青玉", "绯红", "鎏金"]
const MULTIPLIERS := [3, 1, 1, 0, 1, 1, 3]
const TABLES := {
	1: {"id":"peg", "title":"金穗弹珠", "choices":["left","middle","right"], "labels":["左投口","中投口","右投口"],
		"rules":"选投口，小球每碰一排钉都等概率往左或右，共四次。七格从左到右共返 3、1、1、0、1、1、3 倍投入（含本金）；左右投口落入 0 倍格各为 4/16，中投口为 6/16。"},
	2: {"id":"cup", "title":"绯红寻花", "choices":["left","middle","right"], "labels":["左盏","中盏","右盏"],
		"rules":"免费观察藏花和三次换位，再选一盏。找中返还本金，另奖投入的五分之一（向下取整）；找错不返还。关窗不扣筹码。"},
	3: {"id":"race", "title":"星轨木驹", "choices":["jade","rose","gold"], "labels":["青玉驹","绯红驹","鎏金驹"],
		"rules":"三驹均从零起步。每拍随机一驹前进一格，先到四格者胜；三驹胜率相同。选中头名共返 3 倍投入（含本金）。"}
}

static func rules(floor: int) -> Dictionary:
	if not TABLES.has(floor):
		return {}
	var info := Economy.floor_rules(floor)
	info.merge(TABLES[floor].duplicate(true), true)
	return info

static func preview(floor: int, wager: int, choice: String) -> Dictionary:
	var info := rules(floor)
	if info.is_empty() or wager<info.min_bet or wager>info.max_bet or choice not in info.choices:
		return {}
	match floor:
		1:
			if choice=="middle":
				return {"gross_max":wager,"hit":"","push":"中投口无法到达 3 倍格；10 / 16 退回本金，6 / 16 不返还"}
			return {"gross_max":wager*3,"hit":"1 / 16","push":"11 / 16 退回本金，4 / 16 不返还"}
		2:
			@warning_ignore("integer_division")
			return {"gross_max":wager+wager/5,"hit":"","push":"找中才返还；观察速度不影响奖励"}
		3:
			return {"gross_max":wager*3,"hit":"1 / 3","push":""}
	return {}

static func cup_challenge(rng: RandomNumberGenerator) -> Dictionary:
	var start := rng.randi_range(0, 2)
	var swaps: Array = []
	for i in 3:
		var a := rng.randi_range(0, 2)
		var b := (a + rng.randi_range(1, 2)) % 3
		swaps.append([a,b])
	return {"start": start, "swaps": swaps}

static func cup_end(cup: Dictionary) -> int:
	var at := int(cup.get("start", -1))
	var swaps: Array = cup.get("swaps", [])
	if at not in [0,1,2] or swaps.size() != 3:
		return -1
	for pair in swaps:
		if not pair is Array or pair.size()!=2 or pair[0] not in [0,1,2] or pair[1] not in [0,1,2] or pair[0]==pair[1]:
			return -1
		if at == pair[0]: at = pair[1]
		elif at == pair[1]: at = pair[0]
	return at

static func settle(floor: int, coins: int, chips: int, wager: int, choice: String,
		rng: RandomNumberGenerator, cup: Dictionary = {}) -> Dictionary:
	var fail := {"ok":false,"error":"请核对楼层资格、筹码及本桌限额。","chips":chips}
	var info := rules(floor)
	if info.is_empty() or not Economy.can_enter(floor, coins, chips) or rng==null or wager<info.min_bet or wager>info.max_bet or wager>chips:
		return fail
	var selected: int = info.choices.find(choice)
	if selected<0 or chips > Economy.MAX_INT - 2*wager:
		return fail
	var path: Array = []
	var payout := 0
	var outcome := ""
	match floor:
		1:
			var slot := selected
			path.append(slot)
			for row in 4:
				slot += rng.randi_range(0,1)
				path.append(slot)
			var factor: int = MULTIPLIERS[slot]
			payout = wager * factor
			outcome = "弹珠落入第 %d 格 · 返还 %d 倍" % [slot + 1, factor]
		2:
			var final := cup_end(cup)
			if final < 0:
				fail.error = "请先观察本局的换位。"
				return fail
			path = [int(cup.start), final]
			@warning_ignore("integer_division")
			payout = wager + wager / 5 if selected == final else 0
			outcome = "麦花在%s盏 · %s" % [["左","中","右"][final], "找中了" if final==selected else "未找到"]
		3:
			var progress := [0,0,0]
			var leader := -1
			# Three tracks, four steps to finish: at most ten beats and no ties.
			for beat in 10:
				var lane := rng.randi_range(0,2)
				progress[lane] += 1
				path.append(lane)
				if progress[lane] == 4:
					leader = lane
					break
			payout = wager * 3 if selected == leader else 0
			outcome = "%s驹最先到达终点 · %d 拍" % [LANES[leader], path.size()]
	var delta := payout-wager
	return {"ok":true,"error":"","id":info.id,"values":path,"selected":selected,
		"won":delta>0,"push":delta==0,"outcome":outcome,"wager":wager,"choice":choice,"payout":payout,"delta":delta,"chips":chips+delta}
