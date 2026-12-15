extends Control

# One instrument bay: the steampunk machine atlas cell sits on a well painted in
# the atlas plate colour, so the artwork reads as part of the panel. A small
# lamp breathes while the machine is working.

const ATLAS=preload("res://assets/ui/lab/instrument_atlas.png")
const MACHINES=["grind","heat","filter","evaporate","press","sensor"]
const PLATE=Color("131a18")
const BRASS=Color("c6a877")

var bench: Node
var station:="machine"
var equipment:=""
var busy:=false
var framed:=true
var machine:="grind":
 set(value):
  machine=value
  _pick_cell()
  queue_redraw()

var _frame: StyleBoxFlat
var _well: StyleBoxFlat
var _art: TextureRect
var _atlas: AtlasTexture
var _lamp:=0.

func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_STOP
 _frame=StyleBoxFlat.new()
 _frame.bg_color=Color("1b2420")
 _frame.border_color=Color("6f8170")
 _frame.set_border_width_all(1)
 _frame.set_corner_radius_all(9)
 _frame.shadow_color=Color(0.,0.,0.,.20)
 _frame.shadow_size=4
 _frame.shadow_offset=Vector2(0.,2.)
 _well=StyleBoxFlat.new()
 _well.bg_color=PLATE
 _well.set_corner_radius_all(7)
 _atlas=AtlasTexture.new()
 _atlas.atlas=ATLAS
 _art=TextureRect.new()
 _art.texture=_atlas
 _art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 _art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 _art.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(_art)
 resized.connect(_fit_art)
 _fit_art()
 _pick_cell()
 set_process(false)

func _fit_art() -> void:
 var inset:=7. if framed else 0.
 _art.position=Vector2(inset,inset)
 _art.size=Vector2(maxf(0.,size.x-inset*2.),maxf(0.,size.y-inset*2.))

func _pick_cell() -> void:
 if _atlas==null:return
 var index: int=MACHINES.find(machine)
 if index<0:index=0
 var cell:=Vector2(ATLAS.get_width()/3.,ATLAS.get_height()/2.)
 _atlas.region=Rect2(Vector2(float(index%3)*cell.x,float(int(index/3.0))*cell.y),cell)

func _draw() -> void:
 if framed:
  draw_style_box(_frame,Rect2(Vector2.ZERO,size))
  draw_style_box(_well,Rect2(Vector2(6.,6.),size-Vector2(12.,12.)))
 if busy:
  var center:=Vector2(size.x-13.,size.y-13.)
  var glow:=.45+.35*sin(_lamp*7.)
  draw_circle(center,5.6,Color(0.42,0.72,0.38,glow*.45))
  draw_circle(center,3.1,Color(0.78,0.95,0.58,glow))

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
