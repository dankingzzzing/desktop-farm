extends Control

# A view of this frame's existing rule preview, never an additional game clock.
const Rules := preload("res://scripts/forge_progress.gd")
const INK := Color("162923")
const PAPER := Color("fff2d3")
const BRASS := Color("f0bd76")
const JADE := Color("9edbc1")
const ASH := Color("a8bcb1")
var firing := false
var phase := ""
var elapsed := -1.
var sides := Vector2.ZERO
var exposed := 0
var hold := 0.
var pressure := 0.

func _init() -> void:
 name="ForgeRhythm"
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 custom_minimum_size=Vector2(554,55)

func update_sample(clock: float,timing: String,fire: Dictionary) -> void:
 elapsed=clock
 phase=timing
 firing=not fire.is_empty()
 if firing:
  sides=fire.faces
  exposed=fire.exposed
  hold=clampf(float(fire.hold)/Rules.FIRING_HOLD,0.,1.)
  pressure=fire.pressure
 queue_redraw()

func _draw() -> void:
 if firing:_draw_faces()
 else:_draw_water()

func _caption(copy: String,x: float,width: float,baseline: float,tint: Color) -> void:
 draw_string(get_theme_default_font(),Vector2(x,baseline),copy,HORIZONTAL_ALIGNMENT_CENTER,width,16,tint)

func _pin(point: Vector2,tint: Color) -> void:
 var axis:=Vector2(0,8)
 var across:=Vector2(6,0)
 var shape:=PackedVector2Array([point-axis,point+across,point+axis,point-across])
 draw_colored_polygon(shape,tint)
 shape.append(shape[0])
 draw_polyline(shape,INK,2.,true)

func _draw_faces() -> void:
 var start:=72.
 var span:=size.x-start-82.
 var low:=start+span*Rules.FIRING_ZONE.x*.01
 var high:=start+span*Rules.FIRING_ZONE.y*.01
 # One shared target, two independently moving pins. Ring = uninterrupted hold.
 draw_rect(Rect2(low,2.,high-low,49.),Color("50755e"))
 for side in 2:
  var y:=14.+side*25.
  var active:=exposed==side
  var tint:=BRASS if active else PAPER
  _caption(("正面" if side==0 else "背面"),0.,48.,y+6.,tint)
  if active:
   for i in 3:
    draw_rect(Rect2(48.+i*5.,y-2.-i*2.,3.,5.+i*4.),BRASS if pressure*3.>i else ASH.darkened(.45))
  draw_line(Vector2(start,y),Vector2(start+span,y),INK,8.)
  draw_line(Vector2(low,y),Vector2(high,y),JADE,6.)
  var x:=start+span*sides[side]*.01
  _pin(Vector2(x,y),tint)
 var centre:=Vector2(size.x-36.,26.)
 draw_arc(centre,23.,0.,TAU,48,INK,4.,true)
 if hold>0.:draw_arc(centre,23.,-PI*.5,-PI*.5+TAU*hold,48,JADE,4.,true)
 _caption("均热",centre.x-22.,44.,32.,JADE if hold>=1. else PAPER)

func _draw_water() -> void:
 var x0:=8.
 var span:=size.x-2.*x0
 var scale_x:=span/Rules.THERMAL_LIMIT
 var start:=x0+Rules.QUENCH_WINDOW.x*scale_x
 var end:=x0+Rules.QUENCH_WINDOW.y*scale_x
 _caption("偏早",x0,start-x0,19.,ASH)
 _caption("偏晚",end,size.x-x0-end,19.,ASH)
 draw_line(Vector2(x0,36.),Vector2(x0+span,36.),INK,12.)
 for key in Rules.QUENCH_ORDER:
  var profile: Dictionary=Rules.QUENCH_PROFILES[key]
  var band: Vector2=profile.band
  var left:=x0+band.x*scale_x
  var width: float=(band.y-band.x)*scale_x
  var current: bool=phase==key and elapsed>=0.
  var tint:=Color(profile.color)
  _caption(profile.label,left,width,19.,PAPER if current else tint.lightened(.26))
  draw_rect(Rect2(left+1.,30.,width-2.,12.),tint)
  if current:draw_rect(Rect2(left,27.,width,18.),PAPER,false,2.)
 if elapsed>=0.:
  var x:=x0+clampf(elapsed,0.,Rules.THERMAL_LIMIT)*scale_x
  draw_line(Vector2(x,25.),Vector2(x,51.),PAPER,2.)
  _pin(Vector2(x,36.),PAPER)
