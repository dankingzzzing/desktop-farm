extends RefCounted
## Side-table illustrations. The caller owns playback/confirmation; these
## render the same observations and settled samples without rolling or writes.

const Side := preload("res://scripts/casino_side.gd")
const IVORY := Color("f3ead4")
const BRASS := Color("b99661")
const LINE := Color("748679")
const DARK := Color("282f31")
const TRACK := [Color("8ac6b2"), Color("da99a2"), Color("e6c786")]

static func draw_game(board: Control, id: String, data: Dictionary, elapsed: float, tempo: float) -> void:
	match id:
		"peg":
			_draw_peg(board, data.get("values", []), elapsed)
		"cup", "observe":
			_draw_cups(board, id, data, elapsed / maxf(tempo, 1.0))
		"race":
			_draw_race(board, data.get("values", []), elapsed)

static func _label(board: Control, at: Vector2, copy: String, tint: Color, height := 12, width := 42) -> void:
	board.draw_string(board.get_theme_default_font(), at+Vector2(-width*.5,4), copy, HORIZONTAL_ALIGNMENT_CENTER, width, height, tint)

static func _pin(column: int, row: int) -> Vector2:
	return Vector2(180.0+(float(column)-(2.0+row)*.5)*43.0,12.0+16.0*row)

static func _peg_valid(path: Array) -> bool:
	if path.size()!=5 or not path[0] in [0,1,2]:
		return false
	for i in range(1,5):
		if path[i] != path[i-1] and path[i] != path[i-1]+1:
			return false
	return true

static func _draw_peg(board: Control, path: Array, elapsed: float) -> void:
	board.draw_rect(Rect2(19,4,322,94),Color("333d35"))
	board.draw_rect(Rect2(19,4,322,94),BRASS,false,1.0)
	board.draw_line(Vector2(28,75),Vector2(331,75),LINE,1.0,true)
	for row in 4:
		for col in range(3+row):
			var at := _pin(col,row)+Vector2(0,5)
			board.draw_circle(at+Vector2(.9,1.2),3.0,DARK,true,-1.0,true)
			board.draw_circle(at,2.6,BRASS,true,-1.0,true)
			board.draw_circle(at-Vector2(.7,.7),.8,IVORY,true,-1.0,true)
	for slot in 7:
		var at := _pin(slot,4)
		board.draw_rect(Rect2(at+Vector2(-18,1),Vector2(36,20)),Color("26302b"))
		_label(board,at+Vector2(0,14),"×%d"%Side.MULTIPLIERS[slot],IVORY)
	if not _peg_valid(path):
		for i in 3:
			board.draw_arc(_pin(i,0),4.0,0,TAU,16,IVORY,1.2,true)
		return
	var phase := clampf(elapsed/.33,0.0,4.0)
	var step := mini(int(phase),3)
	for i in step:
		board.draw_line(_pin(path[i],i),_pin(path[i+1],i+1),Color("9aa98e"),1.1,true)
	var origin := _pin(path[step],step)
	var landing := _pin(path[step+1],step+1)
	var u := clampf(phase-step,0.0,1.0)
	# Downward acceleration within each known segment and an exact pocket finish.
	# X never goes beyond its two recorded pin columns.
	var ball := Vector2(lerpf(origin.x,landing.x,u),lerpf(origin.y,landing.y,u*(.55+.45*u)))
	if phase>=4.0:
		var bounce := smoothstep(0.0,.045,elapsed-1.32)*(1.0-smoothstep(.045,.14,elapsed-1.32))
		ball.y -= 1.8*bounce
		board.draw_rect(Rect2(landing+Vector2(-18,1),Vector2(36,20)),IVORY,false,1.3)
	board.draw_line(origin,ball,Color("a9b39c"),1.2,true)
	board.draw_circle(ball+Vector2(.7,1.2),5.6,Color("20292a"),true,-1.0,true)
	board.draw_circle(ball,5.2,IVORY,true,-1.0,true)
	board.draw_circle(ball+Vector2(-1.4,-1.4),1.5,Color("fff8e8"),true,-1.0,true)

static func _cup(board: Control, at: Vector2) -> void:
	var edges := PackedVector2Array([at+Vector2(-12,-24),at+Vector2(12,-24),at+Vector2(22,-1),at+Vector2(19,1),at+Vector2(-19,1),at+Vector2(-22,-1)])
	board.draw_colored_polygon(edges,Color("e8d9bc"))
	var poly := PackedVector2Array([at+Vector2(3,-24),edges[1],edges[2],edges[3],at+Vector2(8,0)])
	board.draw_colored_polygon(poly,Color("b7a598"))
	board.draw_line(at+Vector2(-20,-4),at+Vector2(20,-4),Color("496375"),1.6,true)
	board.draw_line(at+Vector2(-6,-26),at+Vector2(6,-26),BRASS,2.0,true)
	board.draw_circle(at+Vector2(0,-28),3.1,IVORY,true,-1.0,true)
	board.draw_line(at+Vector2(0,-17),at+Vector2(0,-8),Color("496375"),1.25,true)
	for s: float in [-1.0,1.0]:
		board.draw_line(at+Vector2(0,-11),at+Vector2(s*5,-15),Color("496375"),1.3,true)

static func _flower(board: Control, at: Vector2) -> void:
	board.draw_line(at+Vector2(0,2),at+Vector2(0,-9),TRACK[0],1.8,true)
	for j in 5:
		var d := Vector2.from_angle(j*TAU/5.0-PI*.5)*4.0
		board.draw_circle(at+Vector2(0,-7)+d,2.25,IVORY,true,-1.0,true)
	board.draw_circle(at+Vector2(0,-7),1.9,BRASS,true,-1.0,true)

static func _draw_cups(board: Control, id: String, data: Dictionary, time: float) -> void:
	var seats: Array[Vector2] = [Vector2(85,61),Vector2(180,61),Vector2(275,61)]
	var cups := seats.duplicate()
	var revealed := -1
	if id=="observe" and Side.cup_end(data)>=0:
		if time<.80:
			revealed=int(data.start)
			cups[revealed].y -= 28.0*(1.0-smoothstep(.40,.80,time))
		else:
			var r := (time-.80)/.90
			var step := int(r)
			if step<3:
				var swap: Array = data.swaps[step]
				var a: int = swap[0]
				var b: int = swap[1]
				var t := smoothstep(.04,.98,r-step)
				var arc := sin(PI*t)
				cups[a] = seats[a].lerp(seats[b],t)+Vector2(0,-16.0*arc)
				cups[b] = seats[b].lerp(seats[a],t)+Vector2(0,5.0*arc)
	elif id=="cup":
		var path: Array = data.get("values",[])
		if path.size()==2 and path[1] in [0,1,2]:
			revealed=int(path[1])
			cups[revealed].y -= 28.0
	board.draw_rect(Rect2(37,46,286,24),Color("5a3946"))
	board.draw_rect(Rect2(37,46,286,24),BRASS,false,1.0)
	for i in seats.size():
		_label(board,seats[i]+Vector2(0,22),["左","中","右"][i],IVORY)
	for i in cups.size():
		var at: Vector2 = cups[i]
		board.draw_line(Vector2(at.x-16,63),Vector2(at.x+16,63),Color("362c33"),3.6,true)
	if revealed>=0:
		_flower(board,seats[revealed])
	# Rear/front order follows the cup lift, including a crossed pair.
	cups.sort_custom(func(a: Vector2,b: Vector2) -> bool: return a.y<b.y)
	for at: Vector2 in cups:
		_cup(board,at)

static func _horse(board: Control, nose: Vector2, tone: Color, gait: float) -> void:
	var at := nose-Vector2(11.0,0.0)
	board.draw_line(at+Vector2(-11,7),at+Vector2(10,7),Color("28363b"),4.0,true)
	var d := 1.65*gait
	board.draw_line(at+Vector2(-6,-1),at+Vector2(-6.6+d,6),tone,2.2,true)
	board.draw_line(at+Vector2(4,-2),at+Vector2(4.6-d,6),tone,2.2,true)
	var outline := PackedVector2Array([at+Vector2(-13,-4),at+Vector2(-8,-6),at+Vector2(-4,-3),at+Vector2(2,-4),at+Vector2(4,-10),at+Vector2(6,-11),at+Vector2(6,-8),at+Vector2(11,-5),at+Vector2(10,-2),at+Vector2(7,-3),at+Vector2(4,1),at+Vector2(-7,1)])
	board.draw_colored_polygon(outline,tone)
	board.draw_line(at+Vector2(-11,7),at+Vector2(10,7),tone,1.4,true)
	board.draw_circle(at+Vector2(6.7,-5.4),.65,DARK,true,-1.0,true)

static func _draw_race(board: Control, path: Array, elapsed: float) -> void:
	var counts := [0.0,0.0,0.0]
	var step := 0
	var moving_lane := -1
	var gait := 0.0
	var valid := path.size()>=4 and path.size()<=10 and path.all(func(k):return k in [0,1,2])
	if valid:
		var phase := clampf((elapsed-.20)/.19,0.0,float(path.size()))
		step = mini(int(phase),path.size())
		for i in step:
			counts[path[i]]+=1.0
		if step<path.size():
			var fraction := fmod(phase,1.0)
			moving_lane=int(path[step])
			counts[moving_lane]+=smoothstep(0.0,1.0,fraction)
			gait=sin(fraction*TAU)
	for lane in 3:
		var y := 21.0+lane*29.0
		board.draw_rect(Rect2(43,y-10,286,21),Color("30394a") if lane%2==0 else Color("37404e"))
		board.draw_line(Vector2(46,y+9),Vector2(328,y+9),LINE,1.0,true)
		for tick in 5:
			board.draw_line(Vector2(70+tick*59,y+5),Vector2(70+tick*59,y+9),LINE,1.0,true)
		_label(board,Vector2(22,y),["玉","绯","金"][lane],TRACK[lane])
		# The foremost point of a model aligns with its actual cell. No decorative
		# motion moves its nose across the line before the fourth recorded step.
		_horse(board,Vector2(70+minf(counts[lane],4.0)*59.0,y),TRACK[lane],gait if moving_lane==lane else 0.0)
	for y in 16:
		for x in 2:
			board.draw_rect(Rect2(307+x*2,3+y*5.5,2,5.5),IVORY if (x+y)%2==0 else DARK)
