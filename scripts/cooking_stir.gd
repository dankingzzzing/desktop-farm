extends Control

signal finished(score: int)
const TURN_SPEED := TAU / 2.0
const GOAL := TAU*2.0
const INNER := 43.0
const Art=preload("res://scripts/cartoon_art.gd")
var good := 0.0
var wrong := 0.0
var last_turn_wrong := false
var direction := 1
var ingredient := ""
var spoon_angle := 0.0
var dragging := false
var has_sample := false
var previous := Vector2.ZERO

func _ready() -> void:
 custom_minimum_size=Vector2(510,245)
 size_flags_horizontal=Control.SIZE_EXPAND_FILL
 mouse_filter=Control.MOUSE_FILTER_STOP

func _process(delta: float) -> void:
 if Farm.paused or not get_window().has_focus():
  dragging=false
  has_sample=false
  return
 if dragging:return
 var turn := int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
 if turn==0:return
 var angle := delta*TURN_SPEED
 _turn(turn*angle)

func _gui_input(event: InputEvent) -> void:
 if Farm.paused or not is_processing():return
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  if not event.pressed and dragging:_sample(event.position-bowl_center())
  dragging=event.pressed
  has_sample=false
  if dragging:_sample(event.position-bowl_center())
  accept_event()
 elif event is InputEventMouseMotion and dragging:
  _sample(event.position-bowl_center())
  accept_event()

func _sample(point: Vector2) -> void:
 var radius:=point.length()
 if radius<INNER or radius>109.:
  has_sample=false
  return
 if has_sample:
  var angle:=previous.angle_to(point)
  var chord:=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,previous,point)
  if absf(angle)<=1.3 and chord.length()>=36.:
   _turn(angle)
 previous=point
 has_sample=true

func _turn(angle: float) -> void:
 spoon_angle=fposmod(spoon_angle+angle,TAU)
 last_turn_wrong=angle*direction<0.
 if angle*direction>0.:
  good=minf(GOAL,good+absf(angle))
 else:
  wrong+=absf(angle)
 if good>=GOAL:_finish()
 queue_redraw()

func bowl_center() -> Vector2:
 return Vector2(size.x*.5,132)

func _finish() -> void:
 if not is_processing():return
 set_process(false)
 var accuracy:=good/maxf(.001,good+wrong)
 finished.emit(roundi(100.*minf(1.,good/GOAL)*accuracy))

func _draw() -> void:
 var center:=bowl_center()
 # Wide side grips frame the circular gesture area.
 for side in [-1.,1.]:
  var grip:=center+Vector2(side*104.,5.)
  draw_circle(grip+Vector2(0,4),22.,Color("927352"),true,-1.,true)
  draw_circle(grip,22.,Color("80946d"),true,-1.,true)
  draw_circle(grip,11.,Color("ede4cb"),true,-1.,true)
 draw_circle(center+Vector2(0,6),103,Color("cbb297"))
 draw_circle(center+Vector2(0,3),103,Color("9b6c55"))
 draw_circle(center,103,Color("aa8165"))
 draw_circle(center,95,Color("f1ddbd"))
 draw_arc(center,99,3.45,5.65,36,Color("f6e6c8"),3.,true)
 draw_circle(center,83,Color("d5ab79"))
 draw_circle(center,78,Color("efd4a8").lerp(Color("e3b879"),good/GOAL))
 draw_circle(center,INNER,Color("d9bd92"))
 var art: Texture2D=Art.texture(ingredient)
 for i in 3:
  var angle:=good*direction+i*TAU/3.
  draw_arc(center,59.+i*6.,angle,angle+direction*.85,18,Color("fff0cb"),2.5,true)
 var arrow_angle:=-PI*.5+direction*.55
 var arrow_point:=center+Vector2.from_angle(arrow_angle)*89.
 var tangent:=Vector2.from_angle(arrow_angle+direction*PI*.5)
 draw_colored_polygon(PackedVector2Array([arrow_point+tangent*7.,arrow_point-tangent*5.+tangent.orthogonal()*5.,arrow_point-tangent*5.-tangent.orthogonal()*5.]),Color("738754"))
 if art:
  draw_set_transform(center,good*direction)
  draw_texture_rect(art,Rect2(-35,-35,70,70),false)
  draw_set_transform(Vector2.ZERO)
 var route_color:=Color("a66d4a") if last_turn_wrong else Color("698356")
 for i in 12:
  var start:=i*TAU/12.
  draw_arc(center,89.,start,start+.29,7,route_color,2.,true)
 var a:=Vector2.from_angle(spoon_angle)
 draw_line(center+a*22,center+a*88,Color("8b633e"),10.,true)
 draw_circle(center+a*22,12,Color("9f7951"),true,-1.,true)
 draw_circle(center+a*22-Vector2(2,2),7,Color("bc9867"),true,-1.,true)
 draw_arc(center,101,-PI*.5,-PI*.5+TAU*minf(good/GOAL,1.)*direction,64,Color("739951"),5.,true)
 draw_rect(Rect2(22,237,size.x-44,7),Color("ddd3b9"))
 draw_rect(Rect2(22,237,(size.x-44)*minf(good/GOAL,1.),7),Color("739951"))
 var target := "按住 D 顺时针" if direction==1 else "按住 A 逆时针"
 var status := target if is_processing() else "已完成"
 var label := "%s    %.1f / 2 圈"%[status,good/TAU]
 if is_processing() and wrong>0. and last_turn_wrong:label+=" · 请按提示方向"
 draw_string(get_theme_default_font(),Vector2(23,24),label,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("445338"))


