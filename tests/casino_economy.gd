extends SceneTree

const Economy := preload("res://scripts/casino_economy.gd")
var total := 0
var failures := 0

func _initialize() -> void:
	print("CASINO_RULES_PID ", OS.get_process_id())
	call_deferred("_run")

func _check(pass_: bool, label: String) -> void:
	total += 1
	if not pass_:
		failures += 1
		push_error(label)

func _run() -> void:
	_check(Economy.floor_rules(0).is_empty(), "Unknown floor")
	var mutable := Economy.floor_rules(2)
	mutable["choices"].clear()
	_check(Economy.floor_rules(2)["choices"].size() == 2, "Caller cannot mutate rules")
	_check(Economy.can_enter(1, 0, 0), "Entry floor is always available")
	_check(not Economy.can_enter(2, 400, 199), "Level 2 threshold below")
	_check(Economy.can_enter(2, 400, 200), "Level 2 threshold exact")
	_check(not Economy.can_enter(3, 1200, 799), "Level 3 threshold below")
	_check(Economy.can_enter(3, 1200, 800), "Level 3 threshold exact")
	_check(not Economy.can_enter(4, 100_000, 100_000), "No fourth floor")
	_check(not Economy.can_enter(1, -1, 100_000), "Invalid negative coins rejected")
	_check(not Economy.can_enter(1, 100_000, -1), "Invalid negative chips rejected")
	_check(Economy.can_enter(3, Economy.MAX_INT, Economy.MAX_INT), "Eligibility cannot overflow")
	_check(Economy.exchange_limit(59, 0) == 0, "Poor farm cannot exchange")
	_check(Economy.exchange_limit(60, 0) == 0, "Exact reserve must remain")
	_check(Economy.exchange_limit(120, 50) == 60, "Only spend above reserve")
	_check(Economy.exchange_limit(100_000, 29_999) == 1, "Buy-in cap")
	_check(Economy.exchange_limit(100_000, 30_001) == 0, "Above cap winnings preserved")
	_check(Economy.exchange_limit(500, -1) == 0, "Invalid exchange wallet")

	var rng := RandomNumberGenerator.new()
	rng.seed = 3322
	var initial := rng.state
	_check(not Economy.settle(2, 400, 199, 25, "high", rng).ok, "Membership checked during every wager")
	_check(not Economy.settle(3, 1200, 799, 60, "red", rng).ok, "Direct wagering cannot bypass floor access")
	_check(not Economy.settle(1, 60, 5, 5, "red", rng).ok, "Wrong table choice rejected")
	_check(not Economy.settle(1, 60, 100, 4, "low", rng).ok, "Under minimum rejected")
	_check(not Economy.settle(1, 60, 100, 31, "low", rng).ok, "Above maximum rejected")
	var insufficient := Economy.settle(1, 60, 4, 5, "low", rng)
	_check(not insufficient.ok and insufficient.chips == 4 and insufficient.delta == 0, "Invalid wager does not deduct chips")
	_check(not Economy.settle(1, 60, 100, 5, "low", null).ok, "Missing RNG rejected")
	_check(not Economy.settle(3, 2000, Economy.MAX_INT, 300, "green", rng).ok, "Possible payout overflow rejected")
	_check(rng.state == initial, "Invalid commands do not consume a result")
	_check(Economy.card_label(-1) == "" and Economy.card_label(52) == "", "Invalid card IDs")
	_check(Economy.card_label(12) == "♠A" and Economy.card_label(51) == "♣A", "Card display IDs")

	var dice_seen := {}
	var card_seen := {}
	var wheel_seen := {}
	var overflow_safe_win := false
	var exact := true
	# Seeded trials validate independent rules, all three outcomes per table, and payout conservation.
	for i in 2400:
		var guess := "high" if i % 2 == 0 else "low"
		var dice := Economy.settle(1, 60, 30, 5, guess, rng)
		var sum := int(dice.values[0]) + int(dice.values[1])
		dice_seen[sum] = true
		var dice_match := (sum > 7 and guess == "high") or (sum < 7 and guess == "low")
		exact = exact and dice.ok and dice.push == (sum == 7) and dice.won == dice_match
		exact = exact and dice.payout == (5 if sum == 7 else (10 if dice_match else 0))
		exact = exact and dice.chips == 30 + int(dice.payout) - 5 and dice.delta == int(dice.chips) - 30
		var cards := Economy.settle(2, 600, 60, 25, guess, rng)
		var a := int(cards.values[0])
		var b := int(cards.values[1])
		var ar := a % 13
		var br := b % 13
		card_seen[0 if ar == br else (-1 if ar < br else 1)] = true
		var card_match := (ar > br and guess == "high") or (ar < br and guess == "low")
		exact = exact and cards.ok and a != b and a >= 0 and a < 52 and b >= 0 and b < 52
		exact = exact and cards.push == (ar == br) and cards.won == card_match
		exact = exact and cards.payout == (25 if ar == br else (50 if card_match else 0))
		exact = exact and cards.chips == 60 + int(cards.payout) - 25
		var color: String = ["red", "green", "black"][i % 3]
		var wheel := Economy.settle(3, 2000, 30_000, 300, color, rng)
		var pocket := int(wheel.values[0])
		wheel_seen[pocket] = true
		var actual := "green" if pocket == 0 else ("red" if pocket in [1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36] else "black")
		var wheel_match := color == actual
		var expected := 300 * (36 if actual == "green" else 2) if wheel_match else 0
		exact = exact and wheel.ok and not wheel.push and wheel.won == wheel_match
		exact = exact and wheel.payout == expected and wheel.chips == 30_000 + expected - 300
		if color == "green" and pocket == 0:
			overflow_safe_win = wheel.chips == 40_500
	_check(exact, "Matched outcomes, gross payouts, push and conservation across 7200 plays")
	_check(dice_seen.size() == 11, "Every dice sum reachable")
	_check(card_seen.size() == 3, "Every card result reachable")
	_check(wheel_seen.size() == 37, "Every roulette pocket reachable")
	_check(overflow_safe_win, "Buy-in cap never confiscates winnings")
	var groups:Array=Economy.floor_rules(3).sections
	_check(groups.size()==4 and groups[3].values.size()==37,"all four conceptual markets with 37 exact numbers")
	var exact_markets:=true
	for group in groups:
		for key: String in group.values:
			var expected_count:=1
			var expected_multiplier:=36
			if key in ["red","black","odd","even"]:
				expected_count=18
				expected_multiplier=2
			if key.begins_with("dozen:"):
				expected_count=12
				expected_multiplier=3
			var count:=0
			for pocket in 37:
				var expected_hit:=false
				match key:
					"red": expected_hit=pocket in wheel_red_pockets()
					"black": expected_hit=pocket!=0 and pocket not in wheel_red_pockets()
					"green": expected_hit=pocket==0
					"odd": expected_hit=pocket%2==1
					"even": expected_hit=pocket!=0 and pocket%2==0
					"dozen:1": expected_hit=pocket>=1 and pocket<=12
					"dozen:2": expected_hit=pocket>=13 and pocket<=24
					"dozen:3": expected_hit=pocket>=25 and pocket<=36
					_: expected_hit=key=="number:%d" % pocket
				var matched:=Economy.wheel_hit(pocket,key)
				exact_markets=exact_markets and expected_hit==matched
				count+=int(matched)
			exact_markets=exact_markets and count==expected_count and Economy.wheel_market(key)==Vector2i(expected_count,expected_multiplier)
			exact_markets=exact_markets and Economy.preview(3,60,key).gross_max==60*expected_multiplier
			for play in 97:
				var outcome:=Economy.settle(3,2000,1010,60,key,rng)
				var won:=Economy.wheel_hit(outcome.values[0],key)
				var gross:=60*expected_multiplier*int(won)
				exact_markets=exact_markets and outcome.won==won and outcome.payout==gross and outcome.delta==gross-60 and outcome.chips==1010+gross-60
	_check(exact_markets,"all 45 options by every possible pocket, + 4365 settled rounds vs gross/net/preview")
	var stable:=rng.state
	for malformed in ["number:-1","number:37","number:03","number:+4","number:4.0","number:0 ","dozen:0","dozen:4","nonsense"]:
		_check(not Economy.settle(3,2000,1000,60,malformed,rng).ok and Economy.preview(3,60,malformed).is_empty(),"reject noncanonical choice "+malformed)
	_check(not Economy.settle(3,2000,Economy.MAX_INT,60,"number:0",rng).ok and rng.state==stable,"blocked market inputs do not draw")
	_check(not Economy.wheel_hit(0,"even") and not Economy.wheel_hit(0,"dozen:1") and Economy.wheel_hit(0,"number:0"),"zero boundary in multiple markets")

	print("CASINO_RULES_SUMMARY %d/%d" % [total - failures, total])
	quit(1 if failures else 0)

func wheel_red_pockets() -> Array:
	return [1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]
