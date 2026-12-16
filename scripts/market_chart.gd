extends Control

# One point per published farm-day quote. The copper ticks belong to stories,
# not simulated trades. A click/keyboard selection survives pointer exit.
signal day_selected(day: int)

const INK := Color("304d47")
const MUTE := Color("62716a")
const COPPER := Color("9b522f")
const RISE := Color("ad4935")
const FALL := Color("236e59")
const PAPER := Color("fffbee")
const FONT: Font = preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")

var commodity := "carrot"
var span := "21"
var rows: Array = []
var hover_index := -1
var selected := -1
var _previous: Dictionary = {}
var _area := Rect2()
var _points := PackedVector2Array()
var _floor := 0
var _step := 1
var _minimum := 0
var _maximum := 0
var _mean := 0.
var _linked_headline := ""
var _linked_day := -1
var _frame := StyleBoxFlat.new()

func _ready() -> void:
 custom_minimum_size = Vector2(550,278)
 focus_mode = Control.FOCUS_ALL
 mouse_filter = Control.MOUSE_FILTER_STOP
 mouse_default_cursor_shape = Control.CURSOR_CROSS
 _frame.bg_color = PAPER
 _frame.border_color = Color("dcd8c4")
 _frame.set_border_width_all(1)
 _frame.set_corner_radius_all(12)
 resized.connect(_layout)
 focus_entered.connect(queue_redraw)
 focus_exited.connect(queue_redraw)
 mouse_exited.connect(func(): _hover(-1))

func set_commodity(key: String,period: String="21",day: int=-1,headline: String="") -> void:
 _linked_headline=headline
 _linked_day=day
 commodity = key
 span = period
 var limit := clampi(int(period),7,60)
 rows = Farm.market.history(key,limit+1)
 _previous = rows.pop_front() if not rows.is_empty() and int(rows.front().day)<=int(Farm.day)-limit else {}
 hover_index = -1
 selected = rows.size()-1
 _mean = 0.
 if not rows.is_empty():
  _minimum = int(rows[0].price)
  _maximum = _minimum
  for i in rows.size():
   var price := int(rows[i].price)
   _minimum = mini(_minimum,price)
   _maximum = maxi(_maximum,price)
   _mean += price
   if int(rows[i].day)==day: selected=i
  _mean /= float(rows.size())
  _step = maxi(1,ceili((_maximum-_minimum+2.)/4.))
  _floor = maxi(0,floori((_minimum+_maximum)*.5)-2*_step)
 _layout()

func _layout() -> void:
 _points.clear()
 _area = Rect2(59,60,maxf(20.,size.x-91),maxf(20.,size.y-134))
 if not rows.is_empty():
  var start := int(rows.front().day)
  var duration := int(rows.back().day)-start
  for row in rows:
   var fraction := float(int(row.day)-start)/duration if duration>0 else .5
   var height := (float(row.price)-_floor)/(_step*4.)
   _points.append(Vector2(_area.position.x+fraction*_area.size.x,_area.end.y-height*_area.size.y))
 queue_redraw()

func _nearest(x: float) -> int:
 var closest := 0
 for i in _points.size():
  if absf(_points[i].x-x)<absf(_points[closest].x-x): closest=i
 return closest

func _hover(i: int) -> void:
 if i==hover_index:return
 hover_index=i
 queue_redraw()

func _select(i: int) -> void:
 if rows.is_empty():return
 selected=clampi(i,0,rows.size()-1)
 hover_index=-1
 day_selected.emit(int(rows[selected].day))
 queue_redraw()

func _gui_input(event: InputEvent) -> void:
 if rows.is_empty():return
 if event is InputEventMouseMotion:
  _hover(_nearest(event.position.x) if _area.grow(16.).has_point(event.position) else -1)
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
  grab_focus()
  if _area.grow(16.).has_point(event.position): _select(_nearest(event.position.x))
  accept_event()
 elif event is InputEventKey and event.pressed:
  match event.keycode:
   KEY_LEFT: _select(selected-1)
   KEY_RIGHT: _select(selected+1)
   KEY_HOME: _select(0)
   KEY_END: _select(rows.size()-1)
   _:return
  accept_event()

func _text(s: String,x: float,y: float,pt: int,color: Color,width: float=-1.,align: int=HORIZONTAL_ALIGNMENT_LEFT) -> void:
 draw_string(FONT,Vector2(x,y),s,align,width,pt,color,TextServer.JUSTIFICATION_KASHIDA|TextServer.JUSTIFICATION_WORD_BOUND,TextServer.DIRECTION_AUTO,TextServer.ORIENTATION_HORIZONTAL,1.5)

func _delta(i: int) -> String:
 var before: Dictionary=rows[i-1] if i>0 else _previous
 if before.is_empty() or int(before.day)+1!=int(rows[i].day) or int(before.price)<=0:return "无前日报价"
 var diff:=int(rows[i].price)-int(before.price)
 return "较前日持平" if diff==0 else "较前日 %+.1f%%"%(100.*diff/int(before.price))

func _draw() -> void:
 _frame.border_color=Color("537c69") if has_focus() else Color("dcd8c4")
 _frame.set_border_width_all(2 if has_focus() else 1)
 draw_style_box(_frame,Rect2(Vector2.ZERO,size))
 if rows.is_empty():
  _text("暂无收购记录",0,size.y*.5,18,MUTE,size.x,HORIZONTAL_ALIGNMENT_CENTER)
  return
 var index:=hover_index if hover_index>=0 else selected
 var row: Dictionary=rows[index]
 var info:="%d 天报价 · 均价 %.1f    最低 %d    最高 %d"%[rows.size(),_mean,_minimum,_maximum]
 _text("第 %d 天    %d 金币 / 份    %s"%[int(row.day),int(row.price),_delta(index)],19,30,18,INK)
 _text(info,0,30,16,MUTE,size.x-20,HORIZONTAL_ALIGNMENT_RIGHT)
 for i in 5:
  var y:=_area.end.y-_area.size.y*(i*.25)
  draw_line(Vector2(_area.position.x,y),Vector2(_area.end.x,y),Color("e2e1d2"),1.,true)
  _text(str(_floor+i*_step),4,y+5,15,MUTE,41,HORIZONTAL_ALIGNMENT_RIGHT)
 var cursor:=_points[index]
 draw_line(Vector2(cursor.x,_area.position.y-9.),Vector2(cursor.x,_area.end.y),Color("b2bba9"),1.4,true)
 for i in range(1,rows.size()):
  # A missing date is a gap, not an observed straight-line movement.
  if int(rows[i].day)!=int(rows[i-1].day)+1:continue
  var a:=_points[i-1]
  var b:=_points[i]
  draw_colored_polygon(PackedVector2Array([a,b,Vector2(b.x,_area.end.y),Vector2(a.x,_area.end.y)]),Color("79997b1b"))
  var diff:=int(rows[i].price)-int(rows[i-1].price)
  draw_line(a,b,RISE if diff>0 else (FALL if diff<0 else MUTE),2.6,true)
 var mean_y:=_area.end.y-(_mean-_floor)/(_step*4.)*_area.size.y
 if rows.size()>1:
  draw_dashed_line(Vector2(_area.position.x,mean_y),Vector2(_area.end.x,mean_y),Color("8f8147a8"),1.,5.)
 for i in _points.size():
  var p:=_points[i]
  draw_circle(p,3. if rows.size()<30 else 2.3,INK,true,-1,true)
  if not str(rows[i].get("event","")).is_empty():
   var tick:=Vector2(p.x,_area.position.y-10.)
   draw_colored_polygon(PackedVector2Array([tick+Vector2(-4,-4),tick+Vector2(4,-4),tick+Vector2(0,2)]),COPPER)
 var last_label_end:=-1.
 var n:=mini(rows.size(),clampi(floori(_area.size.x/114.),2,7))
 for j in n:
  var i:=roundi((rows.size()-1)*j/float(maxi(1,n-1)))
  var s:="第 %d 天"%int(rows[i].day)
  var width:=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
  var x:=clampf(_points[i].x-width*.5,10.,size.x-width-10.)
  if x<last_label_end+7.:continue
  if j<n-1 and x+width>size.x-98.:continue
  _text(s,x,_area.end.y+23.,15,MUTE)
  last_label_end=x+width
 if index!=selected:draw_circle(_points[selected],5.,INK,false,1.4,true)
 draw_circle(cursor,7.,PAPER,true,-1,true)
 draw_circle(cursor,5.5,INK,false,2.,true)
 draw_circle(cursor,2.5,INK,true,-1,true)
 var headline:=str(row.get("event",""))
 if int(row.day)==_linked_day and _linked_headline in row.get("events",[]):
  headline=_linked_headline
 var extra:=maxi(0,row.get("events",[]).size()-1)
 var prefix:="第 %d 天 · "%int(row.day)
 var caption:=prefix+("这天没有相关报道" if headline.is_empty() else headline+(" 等 %d 则"%(extra+1) if extra else ""))
 if rows.size()==1 and int(row.day)==1:caption+="    ·    首日报价，明天起可对照走势"
 draw_line(Vector2(18,size.y-40),Vector2(size.x-18,size.y-40),Color("dfdccb"))
 if FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x>size.x-42.:
  while caption.length()>0 and FONT.get_string_size(caption+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,17).x>size.x-42.:
   caption=caption.left(-1)
  caption+="…"
 _text(caption,20,size.y-14,17,COPPER if not headline.is_empty() else MUTE)
