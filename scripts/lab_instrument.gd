extends Control

# Preserve the hand-painted patina and silhouettes; the tool's moving highlights
# are registered to a 220×220 square in each atlas cell, not the UI resolution.
const ATLAS=preload("res://assets/ui/lab/instrument_atlas.png")
const MACHINES=["grind","heat","filter","evaporate","press","sensor"]
const PLATE=Color("131a18")
const BRASS=Color("c6a877")
const MINT=Color("bbf3bd")

var bench: Node
var station:="machine"
var equipment:=""
var busy:=false:
 set(value):
  if busy==value:return
  busy=value
  _lamp=0.
  _sync_motion()
var docked:=false:
 set(value):
  if docked==value:return
  docked=value
  queue_redraw()
var framed:=true
var machine:="grind":
 set(value):
  machine=value
  _pick_cell()
  queue_redraw()

var _frame: StyleBoxFlat
var _well: StyleBoxFlat
var _atlas: AtlasTexture
var _lamp:=0.

func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_STOP
 _frame=StyleBoxFlat.new()
 _frame.bg_color=Color("29352e")
 _frame.border_color=Color("788775")
 _frame.set_border_width_all(1)
 _frame.set_corner_radius_all(9)
 _frame.shadow_color=Color(0.,0.,0.,.20)
 _frame.shadow_size=4
 _frame.shadow_offset=Vector2(0.,2.)
 _well=StyleBoxFlat.new()
 _well.bg_color=PLATE
 _well.border_color=Color("0d1512")
 _well.set_border_width_all(1)
 _well.set_corner_radius_all(7)
 _atlas=AtlasTexture.new()
 _atlas.atlas=ATLAS
 _pick_cell()
 visibility_changed.connect(_sync_motion)
 _sync_motion()

func _sync_motion() -> void:
 set_process(busy and is_visible_in_tree())
 queue_redraw()

func _pick_cell() -> void:
 if _atlas==null:return
 var index: int=maxi(0,MACHINES.find(machine))
 var cell:=Vector2(ATLAS.get_width()/3.,ATLAS.get_height()/2.)
 _atlas.region=Rect2(Vector2(float(index%3)*cell.x,float(int(index/3.0))*cell.y),cell)

func _draw() -> void:
 if _atlas==null or minf(size.x,size.y)<16.:return
 var sensor:=machine=="sensor"
 if framed:
  draw_style_box(_frame,Rect2(Vector2.ZERO,size))
  draw_style_box(_well,Rect2(Vector2(4.,4.),size-Vector2(8.,8.)))
  if not sensor:
   for x in [8.,size.x-8.]:
    for y in [8.,size.y-8.]:
     var screw:=Vector2(x,y)
     draw_circle(screw,2.7,Color("0f1815"),true,-1.,true)
     draw_circle(screw,1.8,BRASS,true,-1.,true)
     draw_line(screw-Vector2.ONE,screw+Vector2.ONE,Color("645038"),.9,true)
 # Leave a separate seat for the vial instead of painting over the mechanism.
 var seat:=minf(44.,size.x*.24) if docked else 0.
 var side:=minf(size.x-seat,size.y)-(10. if framed else 0.)
 var origin:=(size-Vector2(seat,0.)-Vector2.ONE*side)*.5
 draw_texture_rect(_atlas,Rect2(origin,Vector2.ONE*side),false)
 if busy:
  var center:=Vector2(size.x-9.,size.y-9.) if sensor else Vector2(size.x*.5,4.)
  var glow:=.60+.30*sin(_lamp*8.)
  draw_circle(center,4.,Color(MINT,glow*.29),true,-1.,true)
  draw_circle(center,2.1,Color(MINT,glow),true,-1.,true)
  if docked or sensor:
   draw_set_transform(origin,0.,Vector2.ONE*(side/220.))
   _mechanism()
   draw_set_transform(Vector2.ZERO)

func _mechanism() -> void:
 var phase:=_lamp*TAU
 match machine:
  "grind":
   # A short orbit around the visible pestle and two streaks on the flywheel.
   for i in 2:
    _ellipse_arc(Vector2(110,66),Vector2(29,9),phase*2.+i*PI,1.1,Color("fff0ae"),2.6)
   for i in 9:
    var theta:=phase*2.+TAU*i/9.
    var a:=Vector2(110.+39.*cos(theta),136.+9.*sin(theta)+6.*sin(theta*2.))
    draw_line(a,a+Vector2(4.*sin(theta),-4.),Color("d9ec8b"),2.8,true)
  "heat":
   for i in 3:
    var r:=19.+float(i)*15.
    var glow:=.7+.22*sin(phase*2.-i*.6)
    _ellipse_arc(Vector2(111,73),Vector2(r,r*.43),0.,TAU,Color(1.,.36,.09,glow*.38),8.)
    _ellipse_arc(Vector2(111,73),Vector2(r,r*.43),0.,TAU,Color(1.,.73,.26,glow),3.3)
  "filter":
   var t:=fposmod(_lamp*3.,1.)
   draw_circle(Vector2(99,92.+t*t*40.),2.2+t,Color("f7e480"),true,-1.,true)
   _ellipse_arc(Vector2(98,155),Vector2(21.,4.)*t,0.,TAU,Color(1.,1.,.7,1.-t),2.)
  "evaporate":
   for i in 7:
    var t:=fposmod(_lamp*1.8+i*.18,1.)
    var p:=Vector2(155.+sin(i*2.6+t*5.)*14.,139.-t*40.)
    draw_circle(p,2.+t,Color(.74,1.,1.,1.-t*.66),false,1.5,true)
   for i in 4:
    var t:=fposmod(_lamp*3.+i*.15,1.)
    draw_circle(Vector2(51.+38.*t,49.+i*15.-6.*t),3.,Color("ffce79"),true,-1.,true)
  "press":
   # Move the engraved die itself; reuse its atlas shading, not a flat fill.
   var stroke:=sin(minf(PI,_lamp*4.76))*11.
   var patch:=Rect2(69.,85.,52.,24.)
   var ratio:=_atlas.region.size/220.
   draw_rect(patch,PLATE)
   var shaft:=Rect2(86.,76.,18.,9.)
   draw_texture_rect_region(ATLAS,Rect2(86.,84.,18.,stroke+2.),Rect2(_atlas.region.position+shaft.position*ratio,shaft.size*ratio))
   draw_texture_rect_region(ATLAS,Rect2(patch.position+Vector2.DOWN*stroke,patch.size),Rect2(_atlas.region.position+patch.position*ratio,patch.size*ratio))
  "sensor":
   var t:=.5+.45*sin(phase)
   draw_line(Vector2(54.-12.*t,42.+40.*t),Vector2(112.-10.*t,46.+40.*t),MINT,6.,true)

func _ellipse_arc(center: Vector2,radius: Vector2,start: float,length: float,color: Color,width: float) -> void:
 var points:=PackedVector2Array()
 for i in 29:points.append(center+Vector2.from_angle(start+length*i/28.)*radius)
 draw_polyline(points,color,width,true)

func _process(delta: float) -> void:
 _lamp+=delta
 queue_redraw()

func _can_drop_data(_at: Vector2,data: Variant) -> bool:
 if not (data is Dictionary):return false
 if data.get("bench")!=bench:return false
 var id:=String(data.get("equipment",""))
 if id!="":return station=="machine" and bench.can_place_equipment(id)
 var from:=String(data.get("station",""))
 if from=="" or bench==null:return false
 return bench.can_move_sample(from)

func _drop_data(_at: Vector2,data: Variant) -> void:
 var id:=String(data.get("equipment",""))
 if id!="":bench.install_equipment(id)
 else:bench.move_sample(station)
