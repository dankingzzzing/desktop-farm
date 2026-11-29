extends Control

signal finished(score: int)
const LIMIT := 7.0
const PanArt=preload("res://scripts/cooking_pan_art.gd")
var ideal := Vector2(45,65)
var temperature := 30.0
var elapsed := 0.0
var good_time := 0.0
var heating := false
var started := false

func _ready() -> void:
 custom_minimum_size=Vector2(510,235)
 mouse_filter=MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  heating=event.pressed and started and is_processing() and not Farm.paused
  accept_event()

func _process(delta: float) -> void:
 if Farm.paused or not get_window().has_focus():
  heating=false
  return
 if started:
  advance(delta,heating or Input.is_physical_key_pressed(KEY_SPACE))

func start() -> void:
 if started or Farm.paused or not is_processing():return
 started=true
 queue_redraw()

func advance(delta: float, powered: bool) -> void:
 if not is_processing():return
 var duration:=minf(delta,LIMIT-elapsed)
 var rate:=25.0 if powered else -15.0
 var start: float=(ideal.x-temperature)/rate
 var end: float=(ideal.y-temperature)/rate
 good_time+=maxf(0.,minf(duration,maxf(start,end))-maxf(0.,minf(start,end)))
 temperature=clampf(temperature+rate*duration,0.,100.)
 elapsed+=duration
 queue_redraw()
 if elapsed>=LIMIT:
  set_process(false)
  finished.emit(roundi(100.*good_time/LIMIT))

func _draw() -> void:
 var font:=get_theme_default_font()
 var bar:=Rect2(24,55,size.x-48,22)
 draw_rect(bar,Color("e4d7bd"))
 draw_rect(Rect2(bar.position+Vector2(bar.size.x*ideal.x/100.,0),Vector2(bar.size.x*(ideal.y-ideal.x)/100.,22)),Color("83a460"))
 for tick in range(0,101,25):
  var tick_x:=bar.position.x+bar.size.x*tick/100.
  draw_line(Vector2(tick_x,78),Vector2(tick_x,84),Color("806b52"),2.)
 var x:=bar.position.x+bar.size.x*temperature/100.
 draw_line(Vector2(x,50),Vector2(x,82),Color("ae4732") if temperature>ideal.y else Color("674c3b"),5.)
 var timer := "%.1f 秒"%maxf(0.,LIMIT-elapsed) if started else "按空格开始"
 var warning:=" · 温度过高！" if temperature>ideal.y else ""
 draw_string(font,Vector2(24,34),"温度 %.0f · 最佳 %d–%d · %s%s"%[temperature,ideal.x,ideal.y,timer,warning],HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("ae4732") if warning!="" else Color("445338"))
 var center:=Vector2(size.x*.5-28.,136)
 var heat:=temperature/100.
 var hearth:=center+Vector2(0,85)
 draw_line(hearth-Vector2(72,0),hearth+Vector2(72,0),Color("ad8f73"),5.,true)
 draw_line(hearth-Vector2(48,0),hearth+Vector2(48,0),Color("69564b"),7.,true)
 for i in 5:
  var sway:=sin(elapsed*16.+i*1.8)
  var height:=13.+heat*32.+sway*(1.+heat*3.)
  var base:=hearth+Vector2((i-2)*17,1)
  draw_colored_polygon(PackedVector2Array([base+Vector2(-11,0),base+Vector2(-10,-height*.36),base+Vector2(sway*5.,-height),base+Vector2(9,-height*.42),base+Vector2(11,0)]),Color("ef9948").lerp(Color("d94d32"),heat))
  draw_colored_polygon(PackedVector2Array([base+Vector2(-5,-2),base+Vector2(sway*2.,-height*.65),base+Vector2(6,-2)]),Color("ffd277"))
 PanArt.draw_pan(self,center,0.,35.,true,temperature,elapsed)
 for i in 3:
  var phase:=fposmod(elapsed*(.5+heat*.5)+i/3.,1.)
  var steam:=center+Vector2((i-1)*26.+sin(phase*TAU)*5.,-23.-phase*14.)
  var alpha:=maxf(0.,heat-.32)*(1.-phase)
  draw_arc(steam,5.+phase*4.,PI,TAU,12,Color(.64,.48,.35,alpha),2.5,true)
 if temperature>ideal.y:
  draw_rect(bar.grow(4),Color(1.,.35,.18,.45+sin(elapsed*10.)*.18),false,2.)