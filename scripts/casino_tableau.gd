extends Control
## Only renders a recorded route or a free observation. Never rolls, settles or writes.
signal finished
const SideVisual := preload("res://scripts/casino_side_visual.gd")
const Economy := preload("res://scripts/casino_economy.gd")
const POCKETS := [0,32,15,19,4,21,2,25,17,34,6,27,13,36,11,30,8,23,10,5,24,16,33,1,20,14,31,9,22,18,29,7,28,12,35,3,26]
const GOLD := Color("#edc785")
const PAPER := Color("#f2ebd4")
const JADE := Color("#89c9b0")
const ROSE := Color("#eda5a0")
const FAINT := Color("#394f49")
const MAIN_REVEAL_SECONDS := {"dice": .40, "cards": .46, "wheel": 1.40}
const INK := Color("#283139")
const TABLE_SHADOW := Color("#1d2d28")
const CARD_BACK := Color("#613c49")
var kind := ""
var sample: Dictionary = {}
var elapsed := 0.0
var length := 0.0
var busy := false
var _selection := ""
var _tempo := 1.0
var _recorded_main_values := PackedInt32Array()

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
	_recorded_main_values.clear()
	set_process(false)
	queue_redraw()

func play(id: String, data: Dictionary, tempo:=1.0) -> void:
	show_table(id)
	_tempo=clampf(tempo,1.0,1.8)
	sample = data.duplicate(true)
	if id == "observe": length = 3.55*_tempo
	elif id == "race": length = 0.2 + 0.19 * sample.values.size()
	elif id == "peg": length = 1.5
	elif id == "cup" and not sample.get("values",[]).is_empty(): length = .48
	elif MAIN_REVEAL_SECONDS.has(id):
		_recorded_main_values = _main_values(id, sample.get("values"))
		if not _recorded_main_values.is_empty():
			length = MAIN_REVEAL_SECONDS[id]
	busy = length > 0.0
	set_process(busy)
	queue_redraw()

# Only authoritative values can be revealed. Unrevealed pieces use neutral
# faces or backs; there are no random candidate numbers or near-miss states.
func _main_values(id: String, values: Variant) -> PackedInt32Array:
	var valid := PackedInt32Array()
	if not values is Array:
		return valid
	var count := 1 if id == "wheel" else 2
	var low := 1 if id == "dice" else 0
	var high := 6 if id == "dice" else (51 if id == "cards" else 36)
	if values.size() != count:
		return valid
	for value: Variant in values:
		if not value is int or value < low or value > high:
			return PackedInt32Array()
		valid.append(value)
	return valid

func _main_progress() -> float:
	return clampf(elapsed/length,0.0,1.0) if length > 0.0 else 1.0

func set_selection(value: String) -> void:
	if _selection==value: return
	_selection=value
	queue_redraw()

func _process(delta: float) -> void:
	elapsed = minf(elapsed+delta, length)
	if elapsed >= length:
		complete_replay()
	else:
		queue_redraw()

# Used by the direct-result preference. Does not change what was recorded,
# and even a repeated call after completion cannot emit another receipt.
func complete_replay() -> void:
	if not busy:
		return
	elapsed = length
	busy = false
	set_process(false)
	queue_redraw()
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
		"peg", "cup", "observe", "race": SideVisual.draw_game(self,kind,sample,elapsed,_tempo)

func _label(center: Vector2, value: String, color: Color, font_size := 13) -> void:
	draw_string(get_theme_default_font(),center+Vector2(-28,4),value,HORIZONTAL_ALIGNMENT_CENTER,56,font_size,color)

# Skin has a short shadow and a thin ivory edge. No reward-dependent flicker.
func _face(plane: Rect2, background: Color, offset := Vector2(2,3)) -> void:
	draw_rect(Rect2(plane.position+offset,plane.size),TABLE_SHADOW)
	draw_rect(plane,background)
	draw_rect(plane,GOLD,false,1.25)
	draw_line(plane.position+Vector2(3,2),plane.position+Vector2(plane.size.x-3,2),
		Color("#fff4db") if background==PAPER else ROSE,1.2,true)

func _dice() -> void:
	var progress := _main_progress()
	var settled := _recorded_main_values.size()==2 and progress >= .25
	var approach := 1.0-smoothstep(.0,.90,progress)
	var tone := PAPER if settled else FAINT
	draw_line(Vector2(70,72),Vector2(290,72),FAINT,1.0,true)
	for i in 2:
		var rim := Rect2(104+i*99,10,53,53)
		var face := Rect2(rim.position+Vector2((i*2.-1.)*9.0,-6.0)*approach,rim.size)
		_face(face,tone,Vector2(2,3)+Vector2(0,approach*3.0))
		if not settled:
			_label(face.get_center(),"·",GOLD,20)
			continue
		var n := _recorded_main_values[i]
		var positions: Array[Vector2] = []
		if n%2: positions.append(Vector2.ZERO)
		if n>=2: positions.append_array([Vector2(-1,-1),Vector2(1,1)])
		if n>=4: positions.append_array([Vector2(-1,1),Vector2(1,-1)])
		if n==6: positions.append_array([Vector2(-1,0),Vector2(1,0)])
		for pip: Vector2 in positions:
			draw_circle(face.get_center()+pip*13,4.2,INK,true,-1,true)
	_label(Vector2(180,36),"+",GOLD,17)
	var ready := "等待开骰" if busy else "记录和值"
	if settled:
		ready = "和值 %d" % (_recorded_main_values[0]+_recorded_main_values[1])
	_label(Vector2(180,86),ready,PAPER,14)

func _cards() -> void:
	var progress := _main_progress()
	for i in 2:
		var settled := _recorded_main_values.size()==2 and progress >= .25+.18*i
		var slide := 1.0-smoothstep(.08*i,.92,progress)
		var still := Vector2(103+i*99,9)
		var face:=Rect2(still+Vector2((1.0-2.0*i)*10.0,-7.0)*slide,Vector2(56,60))
		var center:=face.get_center()
		_face(face,PAPER if settled else CARD_BACK)
		if not settled:
			draw_rect(face.grow(-6),ROSE,false,1.1)
			draw_polyline(PackedVector2Array([center-Vector2(0,12),center+Vector2(10,0),center+Vector2(0,12),center-Vector2(10,0),center-Vector2(0,12)]),GOLD,1.6,true)
		else:
			var card := _recorded_main_values[i]
			var label := Economy.card_label(card)
			var color:=Color("#9b3f49") if card>=13 and card<=38 else INK
			_label(center-Vector2(0,10),label.substr(0,1),color,22)
			_label(center+Vector2(0,14),label.substr(1),color,17)
		_label(Vector2(still.x+28,86),["玩家","庄家"][i],PAPER,14)

func _wheel() -> void:
	var progress := _main_progress()
	var recorded := not _recorded_main_values.is_empty()
	var actual := _recorded_main_values[0] if recorded and progress >= .84 else -1
	# Rotate only the wheel until it stops; the marble is never shown in an
	# adjacent pocket, and the actual result appears only on the settled wheel.
	var rotation := 2.32*(1.0-smoothstep(.0,.84,progress))
	var center:=Vector2(124,50)
	var step:=TAU/37.0
	var actual_angle := 0.0
	var choice := str(sample.get("choice",_selection)) if recorded else _selection
	for i in 37:
		var n:int=POCKETS[i]
		var tone:=Color("#597e6e") if n==0 else (Color("#994c55") if n in Economy.RED_POCKETS else Color("#303b40"))
		var a:=i*step-PI/2+rotation
		draw_arc(center,33,a,a+step*.89,4,tone,13,true)
		if Economy.wheel_hit(n,choice):
			draw_arc(center,45,a,a+step*.89,4,JADE,2.1,true)
		if actual==n:
			actual_angle = a+step*.44
	draw_arc(center,41,0,TAU,75,GOLD,1.65,true)
	draw_arc(center,24,0,TAU,60,GOLD,1.65,true)
	draw_circle(center,7,GOLD,true,-1,true)
	if actual>=0:
		var radial := Vector2.from_angle(actual_angle)
		var ball := center+radial*33.0
		draw_line(center+radial*9.5,center+radial*24.0,PAPER,1.25,true)
		draw_circle(ball,5.5,INK,true,-1,true)
		draw_circle(ball,3.65,PAPER,true,-1,true)
	_label(Vector2(213,30),"实际落点",PAPER,13)
	_label(Vector2(213,60),"—" if actual<0 else str(actual),GOLD,24)
	draw_line(Vector2(284,35),Vector2(301,35),JADE,2.4,true)
	_label(Vector2(293,56),"本局选择" if recorded else "所选范围",PAPER,12)
	if actual>=0:
		_label(Vector2(213,83),"绿" if actual==0 else ("红" if actual in Economy.RED_POCKETS else "黑"),PAPER,12)
