extends Control

signal finished(score: int)

const LIMIT:=12.0
const Art=preload("res://scripts/cartoon_art.gd")
const PLATE:=Vector2(214,171)
const TARGET_RADIUS:=23.
const INK:=Color("445643")
const CREAM:=Color("fff5df")

var items: Array=[]
var locations: Array[Vector2]=[]
var scores: Array[int]=[]
var elapsed:=0.
var held:=-1
var landed_at: Dictionary={}
var drag_origin:=Vector2.ZERO

func _ready() -> void:
 custom_minimum_size=Vector2(576,324)
 mouse_filter=MOUSE_FILTER_STOP
 for i in items.size():
  locations.append(tray_position(i))
  scores.append(-1)

func tray_position(index: int) -> Vector2:
 return Vector2(451.+(index%2)*58.,132.+(index/2)*63.)

func target(index: int) -> Vector2:
 return PLATE+Vector2.from_angle(-PI/2.+TAU*index/items.size())*64.

func _process(delta: float) -> void:
 if Farm.paused or not get_window().has_focus():
  reset_drag()
  return
 elapsed+=delta
 if elapsed>=LIMIT:_finish()
 queue_redraw()

func reset_drag() -> void:
 if held<0:return
 locations[held]=drag_origin
 held=-1
 queue_redraw()

func _gui_input(event: InputEvent) -> void:
 if not is_processing() or Farm.paused:return
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  if event.pressed:
   for i in locations.size():
    if scores[i]<100 and locations[i].distance_to(event.position)<=TARGET_RADIUS+3.:
     drag_origin=locations[i]
     held=i
     break
  elif held>=0:
   var distance: float=event.position.distance_to(target(held))
   scores[held]=100 if distance<=TARGET_RADIUS else (60 if distance<=TARGET_RADIUS+15. else 0)
   locations[held]=target(held) if scores[held]>0 else tray_position(held)
   if scores[held]>0:landed_at[held]=elapsed
   held=-1
   if scores.count(100)==items.size():_finish()
  accept_event()
 elif event is InputEventMouseMotion and held>=0:
  locations[held]=event.position
  accept_event()
 queue_redraw()

func _finish() -> void:
 if not is_processing():return
 set_process(false)
 reset_drag()
 var total:=0
 for score in scores:total+=maxi(0,score)
 finished.emit(roundi(float(total)/maxi(1,items.size())))

func _draw() -> void:
 var font:=get_theme_default_font()
 draw_string(font,Vector2(22,28),"已摆放 %d / %d"%[scores.count(100)+scores.count(60),items.size()],HORIZONTAL_ALIGNMENT_LEFT,-1,21,INK)
 var left:=maxf(0.,LIMIT-elapsed)
 draw_string(font,Vector2(444,28),"%.1f 秒"%left,HORIZONTAL_ALIGNMENT_LEFT,-1,20,INK)
 draw_rect(Rect2(23,44,532,7),Color("dddac6"))
 draw_rect(Rect2(23,44,532*left/LIMIT,7),Color("ab7957") if left<3. else Color("899c70"))

 # Large plate and ingredient tray stay separate so hands and targets stay legible.
 draw_rect(Rect2(22,66,376,238),Color("dce5ce"))
 for y in range(70,302,11):
  draw_line(Vector2(23,y),Vector2(397,y),Color("f0f0da"),1.)
 draw_line(Vector2(79,144),Vector2(79,222),Color("818b7c"),4.,true)
 for x in [72,79,86]:
  draw_line(Vector2(x,121),Vector2(x,153),Color("929f8d"),3.,true)
 draw_line(Vector2(72,153),Vector2(86,153),Color("929f8d"),3.,true)
 draw_line(Vector2(353,144),Vector2(353,222),Color("818b7c"),5.,true)
 draw_colored_polygon(PackedVector2Array([Vector2(351,119),Vector2(361,129),Vector2(359,177),Vector2(351,177)]),Color("a8b098"))
 draw_circle(PLATE+Vector2(0,5),111.,Color("ba9e82"),true,-1.,true)
 draw_circle(PLATE,111.,Color("d1b28b"),true,-1.,true)
 draw_circle(PLATE,105.,CREAM,true,-1.,true)
 draw_arc(PLATE,94.,0.,TAU,64,Color("e0c9a8"),2.,true)
 draw_arc(PLATE,102.,3.2,5.9,42,Color("fffdf1"),3.,true)
 for i in 20:
  var leaf:=PLATE+Vector2.from_angle(i*TAU/20.)*99.
  draw_circle(leaf,2.2,Color("aeb88d"),true,-1.,true)
 draw_rect(Rect2(413,66,141,238),Color("e9d5b4"))
 draw_rect(Rect2(413,66,141,238),Color("d0ab7d"),false,1.)
 draw_string(font,Vector2(434,96),"食材托盘",HORIZONTAL_ALIGNMENT_LEFT,-1,20,INK)
 for i in items.size():
  draw_circle(tray_position(i),25.,Color("dbc49e"),false,1.2,true)
  if scores[i]==100:continue
  var near_target: bool=held==i and locations[i].distance_to(target(i))<=TARGET_RADIUS+15.
  draw_circle(target(i),TARGET_RADIUS,Color("cadfa8") if near_target else Color("e9dfbe"),true,-1.,true)
  draw_arc(target(i),TARGET_RADIUS,0.,TAU,34,Color("729951") if near_target else Color("a9ab7f"),2.,true)
  draw_string(font,target(i)+Vector2(-6,7),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
 for i in items.size():
  if i!=held:_draw_item(i,font)
 if held>=0:_draw_item(held,font)

func _draw_item(index: int,font: Font) -> void:
 var point:=locations[index]
 var art: Texture2D=Art.texture(items[index])
 var scale_factor:=1.13 if index==held else 1.
 if landed_at.has(index) and is_processing():
  var age:=clampf((elapsed-float(landed_at[index]))/.26,0.,1.)
  scale_factor+=sin(age*PI)*.13
 if index==held:draw_circle(point+Vector2(3,6),25,Color(0.,0.,0.,.18),true,-1.,true)
 draw_circle(point,22.*scale_factor,Color("e5efcd") if scores[index]==100 else CREAM,true,-1.,true)
 if art:
  var half:=Vector2(19,19)*scale_factor
  draw_texture_rect(art,Rect2(point-half,half*2.),false)
 if scores[index]==100:return
 var tint:=Color("a74934") if scores[index]==0 else INK
 draw_string(font,point+Vector2(13,20),"×" if scores[index]==0 else str(index+1),HORIZONTAL_ALIGNMENT_LEFT,-1,16,tint)
