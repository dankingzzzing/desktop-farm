extends Control

var commodity="carrot"
var span="21"
var rows: Array=[]
var hover_index=-1
var font: Font=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
var reveal=0.
var _area=Rect2()
var background: StyleBoxFlat
func _ready():
 custom_minimum_size=Vector2(850,220);mouse_filter=Control.MOUSE_FILTER_STOP
 background=StyleBoxFlat.new();background.bg_color=Color("fffbee");background.border_color=Color("dbdfcf");background.set_border_width_all(1);background.set_corner_radius_all(14)
 resized.connect(queue_redraw);mouse_exited.connect(func():hover_index=-1;queue_redraw())
func set_commodity(key: String,period: String="21"):
 commodity=key;span=period;rows=Farm.market.history(key,clampi(int(period),7,60));reveal=0.;hover_index=-1;set_process(true);queue_redraw()
func _process(delta: float):
 reveal=minf(1.,reveal+delta/0.55);queue_redraw()
 if reveal>=1.:set_process(false)
func _time(row: Dictionary) -> String:return "第 %d 天"%int(row["day"])
func _gui_input(event):
 if event is InputEventMouseMotion and not rows.is_empty():
  hover_index=clampi(roundi((event.position.x-_area.position.x)/maxf(1.,_area.size.x)*(rows.size()-1)),0,rows.size()-1);queue_redraw()
func _draw():
 if not background:return
 draw_style_box(background,Rect2(Vector2.ZERO,size))
 draw_string(font,Vector2(19,27),"收购价 / 金币每份",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("82907b"))
 if rows.is_empty():return
 var low=INF;var high=-INF
 for row in rows:low=minf(low,float(row["price"]));high=maxf(high,float(row["price"]))
 var step=maxi(1,ceili((high-low+2.)/4.));low=maxf(0.,floorf(low)-1.);high=low+step*4.
 _area=Rect2(58,51,maxf(20.,size.x-85.),maxf(20.,size.y-98.));var points=PackedVector2Array()
 for i in 5:
  var y=_area.position.y+_area.size.y*i/4.;draw_line(Vector2(_area.position.x,y),Vector2(_area.end.x,y),Color("e5e7dc"),1.)
  draw_string(font,Vector2(19,y+5),str(roundi(lerpf(high,low,i/4.))),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("82907b"))
 for i in rows.size():
  var x=_area.position.x+(_area.size.x*i/(rows.size()-1) if rows.size()>1 else _area.size.x*.5)
  var y=_area.end.y-inverse_lerp(low,high,float(rows[i]["price"]))*_area.size.y;points.append(Vector2(x,y))
 if points.size()>1:
  var polygon=points.duplicate();polygon.append(Vector2(_area.end.x,_area.end.y));polygon.append(Vector2(_area.position.x,_area.end.y));draw_colored_polygon(polygon,Color(.54,.66,.47,.065))
 var cursor=points[0]
 for i in range(1,points.size()):
  var t=clampf((1.-pow(1.-reveal,3.))*(points.size()-1)-(i-1),0.,1.)
  if t<=0.:break
  var color=Color("bb816e") if rows[i]["price"]>rows[i-1]["price"] else Color("7a9c85")
  if rows[i]["price"]==rows[i-1]["price"]:color=Color("9aa18a")
  cursor=points[i-1].lerp(points[i],t);draw_line(points[i-1],cursor,color,2.7,true)
 for i in points.size():
  if i/float(maxi(1,points.size()-1))<=1.-pow(1.-reveal,3.):draw_circle(points[i],2.8,Color("79917c"))
 var labels=[]
 for fraction in [0.,.33,.66,1.]:
  var i=roundi((points.size()-1)*fraction)
  if i in labels:continue
  labels.append(i);var time_text=_time(rows[i]);var w=font.get_string_size(time_text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
  draw_string(font,Vector2(clampf(points[i].x-w*.5,15,size.x-w-15),size.y-20),time_text,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("82907b"))
 draw_circle(cursor,6.0,Color("fffbee"));draw_circle(cursor,3.8,Color("b88765"))
 var index=hover_index if hover_index>=0 else rows.size()-1;var p=points[index]
 if hover_index>=0:
  draw_line(Vector2(p.x,_area.position.y),Vector2(p.x,_area.end.y),Color("b9c3b0"),1.)
  draw_circle(p,6.,Color("fffbee"));draw_circle(p,4.,Color("526f5d"))
 var text="%s  ·  %d 金币"%[_time(rows[index]),rows[index]["price"]]
 var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
 draw_string(font,Vector2(size.x-22-width,28),text,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("52694f"))
