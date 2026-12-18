extends SceneTree
const Side := preload("res://scripts/casino_side.gd")
const Main := preload("res://scripts/casino_economy.gd")
var total := 0
var failures := 0
func check(ok:bool, msg:String) -> void:
	total += 1
	if not ok:
		failures += 1
		push_error(msg)

func _initialize() -> void:
	print("CASINO_SIDE_PID ", OS.get_process_id())
	var rng:=RandomNumberGenerator.new()
	rng.seed=2349235
	check(Side.rules(0).is_empty(),"unknown floor")
	for floor in range(1,4):
		check(Side.rules(floor).asset_min==Main.floor_rules(floor).asset_min and Side.rules(floor).min_bet==Main.floor_rules(floor).min_bet and Side.rules(floor).max_bet==Main.floor_rules(floor).max_bet,"same stake and access rules as primary")
	var r:=Side.rules(1)
	r.choices.clear()
	check(Side.rules(1).choices.size()==3,"copied rule dictionaries cannot mutate catalog")
	var old:=rng.state
	check(not Side.settle(3,500,500,60,"gold",rng).ok and not Side.settle(2,500,50,25,"left",rng).ok,"upper floor assets checked")
	check(not Side.settle(1,100,100,5,"gold",rng).ok and not Side.settle(1,100,2,5,"left",rng).ok,"bad choice and bad wallet")
	check(not Side.settle(1,200,Main.MAX_INT,5,"left",rng).ok and not Side.settle(2,1000,55,25,"left",rng,{}).ok,"no overflow or unobserved cup")
	check(not Side.settle(1,100,100,4,"left",rng).ok and not Side.settle(1,100,100,31,"left",rng).ok,"stake bounds")
	check(old==rng.state,"invalid inputs never consume randomness")
	check(Side.cup_end({"start":1,"swaps":[[2,2],[1,0],[2,1]]})==-1,"malformed cup path")
	var slots:Dictionary={}
	var cups:Dictionary={}
	var winners:Dictionary={}
	var exact:=true
	for i in 3000:
		var sel:=i%3
		var opening:=200
		var peg:=Side.settle(1,100,opening,10,Side.rules(1).choices[sel],rng)
		var path:Array=peg.values
		exact=exact and path.size()==5 and path[0]==sel
		for j in 4: exact=exact and (path[j+1]-path[j]) in [0,1]
		var slot:int=path[-1]
		slots[slot]=true
		exact=exact and peg.payout==Side.MULTIPLIERS[slot]*10 and peg.chips==opening+int(peg.payout)-10
		var challenge:=Side.cup_challenge(rng)
		var flowers:=[false,false,false]
		flowers[int(challenge.start)]=true
		for pair in challenge.swaps:
			var temp:bool=flowers[pair[0]]
			flowers[pair[0]]=flowers[pair[1]]
			flowers[pair[1]]=temp
		var end:=flowers.find(true)
		cups[end]=true
		var cup:=Side.settle(2,600,opening,27,Side.rules(2).choices[sel],rng,challenge)
		exact=exact and cup.values[1]==end and cup.payout==(32 if end==sel else 0) and cup.chips==opening+int(cup.payout)-27
		var race:=Side.settle(3,2000,opening,60,Side.rules(3).choices[sel],rng)
		var counts:=[0,0,0]
		var lanes:Array=race.values
		exact=exact and lanes.size()>=4 and lanes.size()<=10
		for lane in lanes:
			exact=exact and not 4 in counts
			counts[lane]+=1
		var first:=counts.find(4)
		winners[first]=true
		exact=exact and first==lanes[-1] and race.payout==(180 if first==sel else 0) and race.chips==opening+int(race.payout)-60
	check(exact,"9000 actual routes, rank reconstruction, payout and balances")
	check(slots.size()==7 and cups.size()==3 and winners.size()==3,"all result endpoints reachable")
	print("CASINO_SIDE_RESULT ",total-failures,"/",total)
	quit(0 if not failures else 1)
