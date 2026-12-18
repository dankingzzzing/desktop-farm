extends Control
## Only renders a recorded route or a free observation. Never rolls, settles or writes.
signal finished
const Side := preload("res://scripts/casino_side.gd")
const Economy := preload("res://scripts/casino_economy.gd")
const POCKETS := [0,32,15,19,4,21,2,25,17,34,6,27,13,36,11,30,8,23,10,5,24,16,33,1,20,14,31,9,22,18,29,7,28,12,35,3,26]
const GOLD := Color("#edc785")
const PAPER := Color("#f2ebd4")
const JADE := Color("#89c9b0")
const ROSE := Color("#eda5a0")
const LINE := Color("#65796e")
const FAINT := Color("#394f49")
const TRACK := [JADE, ROSE, GOLD]
var kind := ""
var sample: Dictionary = {}
var elapsed := 0.0
var length := 0.0
var busy := false
var _selection := ""
var _tempo := 1.0

func _ready() -> void:
	custom_minimum_size = Vector2(200,102)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

func show_table(id: String) -> void:
	kind = id
	sample = {}
	elapsed = 0
	length = 0
	busy = false
	set_process(false)
	queue_redraw()

func play(id: String, data: Dictionary, tempo:=1.0) -> void:
	show_table(id)
	_tempo=clampf(tempo,1.0,1.8)
	sample = data.duplicate(true)
	if id == "observe": length = 3.55*_tempo
	elif id == "race": length = 0.2 + 0.19 * sample.values.size()
	elif id == "peg": length = 1.5
	else: length = 0.0
	busy = length > 0
	set_process(busy)
	queue_redraw()

func set_selection(value: String) -> void:
	if _selection==value: return
	_selection=value
	queue_redraw()

func _process(delta: float) -> void:
	elapsed = minf(elapsed+delta, length)
	queue_redraw()
	if elapsed >= length:
		busy = false
		set_process(false)
		finished.emit()

func _draw() -> void:
	draw_style_box(get_theme_stylebox("normal","LineEdit"), Rect2(Vector2.ZERO,size))
	var scale_: float = minf((size.x-12.0)/360.0,(size.y-8.0)/100.0)
	if scale_ <= 0: return
	draw_set_transform((size-Vector2(360,100)*scale_)/2.0,0.0,Vector2.ONE*scale_)
	match kind:
		"dice": _dice()
		"cards": _cards()
		"wheel": _wheel()
		"peg": _pins()
		"cup","observe": _cups()
		"race": _race()

func _label(center: Vector2, value: String, color: Color, font_size := 13) -> void:
	draw_string(get_theme_default_font(),center+Vector2(-28,4),value,HORIZONTAL_ALIGNMENT_CENTER,56,font_size,color)

func _pin(column: int, row: int) -> Vector2:
	return Vector2(180+(float(column)-(2.0+row)*0.5)*44,12+16*row)

func _pins() -> void:
	for row in 4:
		for col in range(3+row):
			var at := _pin(col,row)
			draw_circle(at+Vector2(0,5),2.3,GOLD,true,-1,true)
	for slot in 7:
		_label(_pin(slot,4)+Vector2(0,13),"×%d" % Side.MULTIPLIERS[slot], JADE if Side.MULTIPLIERS[slot]>1 else PAPER)
	if sample.is_empty():
		for i in 3:
			draw_arc(_pin(i,0),4,0,TAU,16,JADE,1.6,true)
		return
	var path: Array = sample.values
	var t := clampf(elapsed / 0.33,0,4)
	var step := mini(int(t),3)
	for i in step:
		draw_line(_pin(path[i],i),_pin(path[i+1],i+1),JADE,1.5,true)
	var origin := _pin(path[step],step)
	var landing := _pin(path[step+1],step+1)
	var a := clampf(t-step,0,1)
	var ball := origin.lerp(landing,a) + Vector2(0,-4.5*sin(a*PI))
	draw_line(origin,ball,JADE,1.5,true)
	draw_circle(ball,5.5,PAPER,true,-1,true)
	draw_circle(ball+Vector2(-1,-1.6),1.6,Color.WHITE)

func _cup(pos: Vector2) -> void:
	var poly := PackedVector2Array([pos+Vector2(-14,-23),pos+Vector2(14,-23),pos+Vector2(23,1),pos+Vector2(-23,1)])
	draw_colored_polygon(poly,Color("#965667"))
	draw_polyline(PackedVector2Array([poly[3],poly[0],poly[1],poly[2],poly[3]]),GOLD,2,true)
	draw_line(pos+Vector2(-19,-5),pos+Vector2(19,-5),ROSE,1.8,true)

func _flower(pos: Vector2) -> void:
	draw_line(pos+Vector2(0,7),pos+Vector2(0,-7),JADE,2,true)
	for i in 3:
		var d := Vector2(0,4-i*4)
		draw_line(pos+d,pos+d+Vector2(-5,-5),GOLD,3,true)
		draw_line(pos+d,pos+d+Vector2(5,-5),GOLD,3,true)

func _cups() -> void:
	var pos := [Vector2(85,60),Vector2(180,60),Vector2(275,60)]
	for i in 3:
		_label(pos[i]+Vector2(0,23),["左","中","右"][i],PAPER)
	draw_line(Vector2(42,67),Vector2(319,67),LINE,2,true)
	if kind=="observe" and not sample.is_empty():
		var start: int = sample.start
		var time:=elapsed/_tempo
		if time<0.80:
			_flower(pos[start])
			pos[start].y -= 29*(1.0-smoothstep(0.46,0.80,time))
		else:
			var k := (time-0.8)/0.9
			var index := int(k)
			if index < 3:
				var pair: Array = sample.swaps[index]
				var a: int = pair[0]
				var b: int = pair[1]
				var f := smoothstep(0.10,0.87,k-index)
				var left: Vector2 = pos[a]
				var right: Vector2 = pos[b]
				pos[a] = left.lerp(right,f)+Vector2(0,-21*sin(f*PI))
				pos[b] = right.lerp(left,f)+Vector2(0,8*sin(f*PI))
	elif not sample.is_empty():
		var slot: int = sample.values[1]
		_flower(pos[slot])
		pos[slot].y -= 28
	for at: Vector2 in pos:
		_cup(at)

func _horse(at: Vector2, tone: Color) -> void:
	var outline := PackedVector2Array([Vector2(-13,-1),Vector2(-11,-8),Vector2(-6,-5),Vector2(2,-5),Vector2(5,-13),Vector2(8,-16),Vector2(9,-11),Vector2(15,-7),Vector2(12,-4),Vector2(8,-6),Vector2(6,1),Vector2(2,3),Vector2(5,8),Vector2(2,9),Vector2(-3,4),Vector2(-8,5),Vector2(-12,8),Vector2(-14,7),Vector2(-9,1)])
	for j in outline.size(): outline[j] += at
	draw_colored_polygon(outline,tone)

func _race() -> void:
	var counts := [0.0,0.0,0.0]
	if not sample.is_empty():
		var path: Array = sample.values
		var shown := clampf((elapsed-0.12)/0.19,0,path.size())
		for i in mini(int(shown),path.size()):
			counts[path[i]]+=1.0
		if int(shown)<path.size():
			counts[path[int(shown)]]+=smoothstep(0.0,1.0,fmod(shown,1.0))
	for lane in 3:
		var y := 21.0+lane*29.0
		draw_line(Vector2(47,y+8),Vector2(320,y+8),FAINT,2,true)
		for tick in 5:
			draw_line(Vector2(62+tick*62,y+7),Vector2(62+tick*62,y+11),LINE,1,true)
		_label(Vector2(20,y),["玉","绯","金"][lane],TRACK[lane])
		_horse(Vector2(62+counts[lane]*62,y),TRACK[lane])
	draw_dashed_line(Vector2(310,3),Vector2(310,94),PAPER,1.5,4.0)
func _dice() -> void:
	var rolled: Array = sample.get("values",[])
	for i in 2:
		var face := Rect2(105+i*82,19,62,62)
		draw_rect(face,PAPER if not rolled.is_empty() else FAINT)
		draw_rect(face,GOLD,false,2)
		if rolled.is_empty():
			_label(face.get_center(),"·",GOLD,20)
			continue
		var n: int = rolled[i]
		var positions: Array = []
		if n%2: positions.append(Vector2.ZERO)
		if n>=2: positions.append_array([Vector2(-1,-1),Vector2(1,1)])
		if n>=4: positions.append_array([Vector2(-1,1),Vector2(1,-1)])
		if n==6: positions.append_array([Vector2(-1,0),Vector2(1,0)])
		for pip: Vector2 in positions:
			draw_circle(face.get_center()+pip*15,4.8,Color("#385c4e"),true,-1,true)

func _cards() -> void:
	var dealt: Array = sample.get("values",[])
	for i in 2:
		var face:=Rect2(105+i*90,4,55,70)
		var center:=face.get_center()
		draw_rect(face,PAPER if not dealt.is_empty() else Color("#613c49"))
		draw_rect(face,GOLD,false,2)
		if dealt.is_empty():
			draw_rect(face.grow(-6),ROSE,false,1.6)
			draw_polyline(PackedVector2Array([center-Vector2(0,15),center+Vector2(12,0),center+Vector2(0,15),center-Vector2(12,0),center-Vector2(0,15)]),GOLD,2,true)
		else:
			var card:int=dealt[i]
			var label:=Economy.card_label(card)
			var color:=Color("#9b3f49") if card>=13 and card<=38 else Color("#283139")
			_label(center,label,color,22)
		_label(Vector2(center.x,87),["玩家","庄家"][i],PAPER,14)

func _wheel() -> void:
	var rolled: Array = sample.get("values",[])
	var center:=Vector2(125,50)
	var step:=TAU/37.0
	for i in 37:
		var n:int=POCKETS[i]
		var tone:=Color("#597e6e") if n==0 else (Color("#994c55") if n in Economy.RED_POCKETS else Color("#303b40"))
		var a:=i*step-PI/2
		draw_arc(center,34,a,a+step*0.96,4,tone,13,true)
		if Economy.wheel_hit(n,_selection):
			draw_arc(center,45,a,a+step*0.93,4,JADE,2.3,true)
		if not rolled.is_empty() and rolled[0]==n:
			var ball:=center+Vector2.from_angle(a+step/2)*34
			draw_circle(ball,3.6,PAPER,true,-1,true)
	draw_arc(center,42,0,TAU,75,GOLD,2,true)
	draw_arc(center,24,0,TAU,60,GOLD,2,true)
	draw_circle(center,7,GOLD,true,-1,true)
	_label(Vector2(218,39),"落点",PAPER,15)
	_label(Vector2(218,67),"—" if rolled.is_empty() else str(rolled[0]),GOLD,24)
	draw_line(Vector2(285,34),Vector2(301,34),JADE,2.4,true)
	_label(Vector2(293,55),"所选范围",PAPER,12)
