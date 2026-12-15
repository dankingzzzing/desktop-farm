extends Control

signal finished(score: int)

const Worktop := preload("res://scripts/cooking_worktop.gd")
const Tools := preload("res://scripts/cooking_tools.gd")
const Contact := preload("res://scripts/model_contact.gd")
const LIMIT := 32.
const DISH := Vector3(-1.18,.174,.35)
const SOURCE_Y := .376
const INK := Color("fff1d5")
var items: Array=[]
var recipe := ""
var method := ""
var worktop: SubViewportContainer
var dishes: Array[Node3D]=[]
var bounds: Array[AABB]=[]
var layout: Array[Vector3]=[]
var landed: Dictionary={}
var landing_tweens: Dictionary={}
var elapsed := 0.
var held := -1
var old_pos := Vector3.ZERO
var old_yaw := 0.
var done: Button

func _ready() -> void:
 custom_minimum_size=Vector2(760,375)
 size_flags_horizontal=Control.SIZE_EXPAND_FILL
 mouse_filter=Control.MOUSE_FILTER_STOP
 clip_contents=true
 worktop=Worktop.new()
 add_child(worktop)
 worktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 Tools.serve(worktop,DISH,method)
 worktop.board(Vector3(2.62,.237,.43),Vector2(3.17,2.28))
 for i in items.size():
  var angle: float=-PI*.50+TAU*float(i)/float(items.size())
  var model: Node3D
  if items[i]=="beef" and recipe in ["pepper_steak","roast_beef"]:
   model=worktop.holder(Vector3.ZERO)
   var steak:=Tools.steak_piece(worktop)
   steak.reparent(model,false)
   steak.get_node("FaceA").show()
   steak.scale=Vector3.ONE*.82
   steak.position.y=.102
  elif items[i]=="fish" and method in ["steam","fry"]:model=Tools.fish_piece(worktop,method,true)
  else:model=worktop.garnish(items[i],i)
  var extent:=Contact.bounds(model)
  var cap:=.45 if items.size()>4 or recipe=="moon_pie" else .62
  var width:=maxf(extent.size.x,extent.size.z)
  model.scale=Vector3.ONE*minf(1.,cap/maxf(.01,width))
  bounds.append(extent)
  dishes.append(model)
  var guide_radius:=.48 if recipe=="moon_pie" else .74
  if method=="pot":guide_radius=minf(guide_radius,.66)
  layout.append(Vector3(DISH.x+guide_radius*cos(angle),_serving_height(i),DISH.z+guide_radius*sin(angle)*_depth()))
  model.position=tray(i)
  worktop.vessel(Vector3(model.position.x,.315,model.position.z),.41,Color("a48767"))
 if recipe=="moon_pie":
  var crust: MeshInstance3D=worktop.cylinder(worktop.world,DISH+Vector3.UP*.102,.69,.77,.11,Color("c38a4c"))
  crust.scale.z=.79
  worktop.cylinder(worktop.world,DISH+Vector3.UP*.169,.534,.54,.021,Color("e7b369")).scale.z=.79
 elif recipe=="tomato_eggs":
  for i in 6:
   var angle:=TAU*i/6.
   var glaze: MeshInstance3D=worktop.orb(worktop.world,DISH+Vector3(.51*cos(angle),.076,.37*sin(angle)),Vector3(.34,.012,.12),Color("d98956"),.31)
   glaze.rotation.y=-angle
 done=Button.new()
 done.text="确认摆盘"
 done.name="ConfirmCookingPlate"
 add_child(done)
 done.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
 done.offset_left=-139.
 done.offset_right=-15.
 done.offset_top=-50.
 done.offset_bottom=-12.
 done.disabled=true
 done.pressed.connect(_confirm)
 done.focus_mode=Control.FOCUS_NONE

func _depth() -> float:
 return .77 if method in ["pan","oven","fry"] else 1.

func _serving_height(index: int) -> float:
 var bottom:=bounds[index].position.y*dishes[index].scale.y
 var floor_y:=.181 if recipe=="moon_pie" else Tools.serving_floor(method)
 return DISH.y+floor_y-bottom+.004

func tray(index: int) -> Vector3:
 @warning_ignore("integer_division")
 var row:=index/2
 return Vector3(1.96+1.2*(index%2),SOURCE_Y-bounds[index].position.y*dishes[index].scale.y,-.08+row*.84)

func target(index: int) -> Vector2:
 return worktop.screen(layout[index])

func spot(index: int) -> Vector2:
 return worktop.screen(dishes[index].position+Vector3.UP*.14)

func _process(delta: float) -> void:
 if Farm.paused or not get_window().has_focus():
  _cancel_drag()
  return
 elapsed+=delta
 if elapsed>=LIMIT:_finish()
 queue_redraw()

func _cancel_drag() -> void:
 if held<0:return
 dishes[held].position=old_pos
 dishes[held].rotation.y=old_yaw
 held=-1

func _gui_input(event: InputEvent) -> void:
 if not is_processing() or Farm.paused:return
 if event is InputEventMouseButton:
  if held>=0 and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
   dishes[held].rotation.y+=.21 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -.21
   accept_event()
  elif event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed:
    _pick(event.position)
   elif held>=0:_drop(event.position)
   accept_event()
 elif event is InputEventMouseMotion and held>=0:
  var surface_point: Vector3=worktop.surface(event.position,.62)
  dishes[held].position=Vector3(clampf(surface_point.x,-3.8,4.),.62,clampf(surface_point.z,-1.4,2.4))
  accept_event()
 queue_redraw()

func _pick(point: Vector2) -> void:
 var best:=37.
 for i in dishes.size():
  var distance:=spot(i).distance_to(point)
  if distance>=best:continue
  best=distance
  held=i
 if held<0:return
 var landing: Tween=landing_tweens.get(held)
 if landing and landing.is_running():landing.kill()
 landing_tweens.erase(held)
 old_pos=landed.get(held,tray(held))
 old_yaw=dishes[held].rotation.y

func _drop(point: Vector2) -> void:
 var index:=held
 var on_plate: Vector3=worktop.surface(point,_serving_height(index))
 var shape: AABB=_footprint(index,on_plate)
 var center:=shape.get_center()
 var offset:=Vector2(center.x-DISH.x,center.z-DISH.z)
 var half:=Vector2(shape.size.x,shape.size.z)*.5
 var interior:=Vector2(.86,.72) if recipe=="moon_pie" else Tools.serving_area(method)
 var collision:=false
 for other in landed:
  if other==index:continue
  var existing:=_footprint(other,landed[other])
  var existing_rect:=Rect2(Vector2(existing.position.x,existing.position.z),Vector2(existing.size.x,existing.size.z))
  var candidate:=Rect2(Vector2(shape.position.x,shape.position.z),Vector2(shape.size.x,shape.size.z))
  if candidate.grow(.017).intersects(existing_rect):collision=true
 if Contact.footprint_fits(offset,half,interior,method in ["oven","fry"] and recipe!="moon_pie") and not collision:
  landed[index]=on_plate
  var landing:=create_tween()
  landing_tweens[index]=landing
  landing.tween_property(dishes[index],"position",on_plate,.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 else:_cancel_drag()
 held=-1
 done.disabled=landed.size()!=items.size()

func _footprint(index: int,at: Vector3) -> AABB:
 var item:=dishes[index]
 return Transform3D(Basis(Vector3.UP,item.rotation.y).scaled(item.scale),at)*bounds[index]

func handle_key(event: InputEventKey) -> void:
 if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:_confirm()

func _confirm() -> void:
 if not Farm.paused and held<0 and not done.disabled:_finish()

func _finish() -> void:
 if not is_processing():return
 _cancel_drag()
 set_process(false)
 done.hide()
 var rating:=0.
 for i in landed:
  var center: Vector3=landed[i]
  var nearest:=INF
  for guide in layout:nearest=minf(nearest,center.distance_to(guide))
  rating+=100.-minf(28.,nearest*40.)
 queue_redraw()
 finished.emit(roundi(rating/maxi(1,items.size())))

func _draw() -> void:
 if not is_instance_valid(worktop):return
 var font:=get_theme_default_font()
 draw_rect(Rect2(12,10,265,37),Color("344738ee"))
 draw_string(font,Vector2(25,35),"已摆放 %d / %d    %.0f 秒"%[landed.size(),items.size(),maxf(0.,LIMIT-elapsed)],HORIZONTAL_ALIGNMENT_LEFT,-1,17,INK)
 if not is_processing():return
 for i in layout.size():
  var target_pixel: Vector2=worktop.screen(layout[i]+Vector3.UP*.010)
  var covered:=false
  for pos in landed.values():
   if layout[i].distance_to(pos)<.39:covered=true
  if covered:continue
  draw_circle(target_pixel,16.,Color("c5d8a971"),true,-1.,true)
  draw_arc(target_pixel,16.,0.,TAU,32,Color("88a375"),2.,true)
