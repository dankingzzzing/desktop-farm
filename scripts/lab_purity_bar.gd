extends Control

# Horizontal purity gauge for the detector screen: a padded track, a live fill,
# ten percent ticks and a fixed marker at the recipe's required purity.

const MINT=Color("bde093")
const AMBER=Color("e6b877")
const TICK=Color("f1e6c6")

var purity:=0.
var target:=.72
var active:=false
var _pass:=false
var _track: StyleBoxFlat
var _fill: StyleBoxFlat

func setup(required: float) -> void:
 target=required
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 custom_minimum_size.y=18
 if _track:return
 _track=StyleBoxFlat.new()
 _track.bg_color=Color("131a16")
 _track.border_color=Color("4c5b4e")
 _track.set_border_width_all(1)
 _track.set_corner_radius_all(9)
 _fill=StyleBoxFlat.new()
 _fill.bg_color=MINT
 _fill.set_corner_radius_all(9)

func set_value(value: float,on: bool) -> void:
 var reached: bool=on and value>=target
 if active==on and _pass==reached and is_equal_approx(purity,value):return
 purity=value
 active=on
 _pass=reached
 queue_redraw()

func _draw() -> void:
 if _track==null:return
 var height:=12.
 var top:=(size.y-height)*.5
 draw_style_box(_track,Rect2(Vector2(0.,top),Vector2(size.x,height)))
 if active:
  var width:=clampf(purity,0.,1.)*size.x
  if width>3.:
   _fill.bg_color=MINT if _pass else AMBER
   draw_style_box(_fill,Rect2(Vector2(0.,top),Vector2(width,height)))
 for step in range(1,10):
  var x:=size.x*float(step)/10.
  draw_line(Vector2(x,top+2.),Vector2(x,top+height-2.),Color(1.,1.,1.,.14),1.)
 var mark:=clampf(target,0.,1.)*size.x
 draw_line(Vector2(mark,top-3.),Vector2(mark,top+height+3.),TICK,2.,true)
