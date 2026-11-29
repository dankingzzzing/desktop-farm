extends Control

signal finished(score: int)
const LIMIT := 8.0
const PanArt=preload("res://scripts/cooking_pan_art.gd")
const TARGETS := [.37,.66,.49]
const Art=preload("res://scripts/cartoon_art.gd")
var ingredient := ""
var speed := 1.15
var width := .06
var elapsed := 0.0
var attempts := 0
var total := 0
var lift := 0.0
var feedback := ""

func _ready() -> void:
 custom_minimum_size=Vector2(510,235)
 mouse_filter=MOUSE_FILTER_STOP

func pointer() -> float:
 return pingpong(elapsed*speed,1.)

func _process(delta: float) -> void:
 if Farm.paused or not get_window().has_focus():return
 elapsed+=delta
 lift=maxf(0.,lift-delta*2.5)
 queue_redraw()
 if (attempts==3 and lift<=0.) or (elapsed>=LIMIT and attempts<3):_finish()

func strike() -> void:
 if Farm.paused or not is_processing() or lift>0. or attempts>=3:return
 var error:=absf(pointer()-TARGETS[attempts])
 var points:=100 if error<=width else (70 if error<=width*2. else (40 if error<=width*3. else 0))
 total+=points
 attempts+=1
 lift=1.
 feedback="%s +%d 分"%[{100:"完美",70:"良好",40:"普通",0:"失误"}[points],points]
 queue_redraw()

func _gui_input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  if event.pressed:strike()
  accept_event()

func _finish() -> void:
 if not is_processing():return
 set_process(false)
 finished.emit(roundi(total/3.))

func _draw() -> void:
 var x:=24.
 var span:=size.x-48.
 var target: float=TARGETS[mini(attempts,2)]
 draw_string(get_theme_default_font(),Vector2(x,32),"%d / 3 次 · %.1f 秒 · %s"%[attempts,maxf(0.,LIMIT-elapsed),feedback],HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("445338"))
 draw_rect(Rect2(x,48,span,20),Color("e4d7bd"))
 draw_rect(Rect2(x+(target-width)*span,48,width*2.*span,20),Color("83a460"))
 var marker:=x+span*pointer()
 draw_line(Vector2(marker,40),Vector2(marker,76),Color("402b20"),5.)
 draw_circle(Vector2(marker,40),4,Color("402b20"))
 var progress:=1.-lift
 var arc:=sin(progress*PI)
 var tilt:=-arc*.29-sin(progress*TAU)*.12
 var pan:=Vector2(size.x*.5-26.+arc*13.,180-arc*18.)
 var art: Texture2D=Art.texture(ingredient)
 PanArt.draw_pan(self,pan,tilt,31.,false,0.,0.)
 if art:
  var food_center:=pan+Vector2(-arc*13.,-5.-arc*44.)
  var squash:=1.-arc*.26
  draw_set_transform(food_center,sin(progress*TAU)*.52,Vector2(1.,squash))
  draw_texture_rect(art,Rect2(-30,-29,60,58),false)
  draw_set_transform(Vector2.ZERO)