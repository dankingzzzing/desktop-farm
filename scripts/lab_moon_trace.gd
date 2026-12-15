extends Control

# A passive instrument. The story owns the actual puzzle, resources and save.
const NIGHT:=Color("222b37")
const SILVER:=Color("c7f5e5")
const SHADE:=Color("aba2bd")
const BRASS:=Color("efc48b")
var stage:=-1
var _sweep:=1.
var _blocked:=false

func _ready() -> void:
 custom_minimum_size.y=222.
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 visibility_changed.connect(_stop_when_hidden)
 set_process(false)

func _stop_when_hidden() -> void:
 if is_visible_in_tree():return
 _sweep=1.
 _blocked=false
 set_process(false)
 queue_redraw()

func display(step: int,blocked: bool=false) -> void:
 if step==stage and not blocked:return
 stage=step
 _blocked=blocked
 _sweep=0. if is_visible_in_tree() and stage>0 else 1.
 set_process(_sweep<1.)
 queue_redraw()

func _process(delta: float) -> void:
 _sweep=minf(1.,_sweep+delta*1.25)
 if _sweep>=1.:
  _blocked=false
  set_process(false)
 queue_redraw()

func _ring(at: Vector2,radius: float,tint: Color,width: float=1.) -> void:
 draw_arc(at,radius,0.,TAU,48,tint,width,true)

func _light(at: Vector2,tint: Color) -> void:
 draw_circle(at,9.,Color(tint,.11),true,-1.,true)
 draw_circle(at,5.,Color(tint,.26),true,-1.,true)
 draw_circle(at,2.8,tint,true,-1.,true)

func _draw() -> void:
 if stage<0 or size.x<100.:return
 var source:=Vector2(size.x*.5,47.)
 var branch:=Vector2(source.x,87.)
 for i in range(1,14):
  for j in range(1,11):
   draw_circle(Vector2(size.x*i/14.,size.y*j/11.),1.,Color(SILVER,.12))
 for r in [29.,35.]:_ring(source,r,Color(BRASS,.42))
 draw_circle(source,24.,NIGHT,true,-1.,true)
 _ring(source,24.,BRASS,1.5)
 if stage==0:
  for i in 6:
   draw_circle(source+Vector2.from_angle(i*TAU/6.)*12.,4.,BRASS,true,-1.,true)
  _light(source,BRASS)
  for i in 4:_ring(Vector2(source.x,104.+i*25.),2.+i,Color(BRASS,.5-.08*i))
  return
 # The same specimen after grinding, with a single fork and two distinct traces.
 for i in 19:
  var at:=source+Vector2.from_angle(i*2.4)*sqrt(float(i))*4.
  draw_circle(at,1.8,BRASS,true,-1.,true)
 draw_line(source+Vector2(0,25),branch,BRASS,2.,true)
 for side in [-1,1]:
  _trace(branch,Vector2(source.x+side*size.x*.24,size.y-46.),side<0)
 _light(branch,BRASS)

func _trace(start: Vector2,end: Vector2,bright: bool) -> void:
 var ink:=SILVER if bright else SHADE
 var closed:=not bright and (stage>=3 or _blocked)
 if closed:ink=BRASS if _blocked else Color("878598")
 var tip:=end-Vector2(0,30)
 var bend:=Vector2(0.,(tip.y-start.y)*.38)
 var a:=start+bend
 var b:=tip-bend
 var points:=PackedVector2Array([start])
 for i in range(1,37):
  points.append(start.bezier_interpolate(a,b,tip,i/36.))
 if bright:
  draw_polyline(points,ink,2.4,true)
 else:
  for i in range(0,36,6):draw_polyline(points.slice(i,i+5),ink,1.8,true)
 if closed:
  var cross:=start.bezier_interpolate(a,b,tip,.63)
  draw_circle(cross,10.,NIGHT)
  for side in [-1,1]:
   var arm:=Vector2(5.,5.*side)
   draw_line(cross-arm,cross+arm,ink,2.5,true)
 var show_pulse:=not bright if _blocked else (bright or stage<3)
 if _sweep<1. and show_pulse:
  _light(start.bezier_interpolate(a,b,tip,_sweep*(.63 if closed else 1.)),ink)
 draw_circle(end,29.,NIGHT,true,-1.,true)
 _ring(end,29.,ink,1.6)
 if stage==1:
  draw_string(get_theme_default_font(),end+Vector2(-20,8),"?",HORIZONTAL_ALIGNMENT_CENTER,40.,24,ink)
 elif bright:
  _ring(end,34.,Color(ink,.42 if stage>=3 else .15))
  draw_circle(end,17.,ink,true,-1.,true)
  draw_circle(end+Vector2(7,-5),14.,NIGHT,true,-1.,true)
  _light(end+Vector2(12,-8),BRASS)
 else:
  draw_circle(end,17.,Color(ink,.26),true,-1.,true)
  for side in [-1,1]:
   var eye:=end+Vector2(7*side,0)
   draw_line(eye+Vector2(3*side,-3),eye+Vector2(-2*side,1),ink,3.,true)
