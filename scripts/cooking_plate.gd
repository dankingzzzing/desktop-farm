extends Control

signal finished(score: int)
signal ready_to_confirm(ready: bool)

const MortarArt:=preload("res://scripts/cooking_mortar_art.gd")
const ServingArt := preload("res://scripts/cooking_serving_art.gd")
const Worktop := preload("res://scripts/cooking_worktop.gd")
const Tools := preload("res://scripts/cooking_tools.gd")
const Egg := preload("res://scripts/cooking_egg.gd")
const Contact := preload("res://scripts/model_contact.gd")
const Slice := preload("res://scripts/cooking_slice_mesh.gd")
const FoodContact := preload("res://scripts/cooking_food_contact.gd")
const DISH_SOUND := preload("res://assets/audio/plant_soft.wav")
const DISH := Vector3(-1.18,.174,.35)
const SOURCE_Y := Worktop.BOARD_Y+.012
const TRAY := Vector3(2.62,.237,.52)
const TRAY_SIZE := Vector2(3.11,2.82)
const INK := Color("fff1d5")
var items: Array=[]
var sliced: Dictionary={}
var cooked_eggs: Dictionary={}
var visual_finish: Dictionary={}
var browning := 0.
var recipe := ""
var method := ""
var worktop: Worktop
var dishes: Array[Node3D]=[]
var bounds: Array[AABB]=[]
var vertices: Array[PackedVector3Array]=[]
var posed_bounds: Array[AABB]=[]
var height_fields: Array[PackedVector2Array]=[]
var landed: Dictionary={}
var placement_order: Array[int]=[]
var landing_tweens: Dictionary={}
var held := -1
var _focus_piece := -1
var _key_target := Vector2.ZERO
var old_pos := Vector3.ZERO
var old_rotation := Vector3.ZERO
var old_layer := -1
var aimed := Vector3.INF
var placement_audio: AudioStreamPlayer
var _closeup := false
var _view_start: Vector3
var _aim_start: Vector3
var _dish_aim: Vector3
var _dish_zoom: float
const PRESENTATION_ANGLE := Vector3(1.23,3.06,4.0)

func _ready() -> void:
 custom_minimum_size=Vector2(930,459)
 size_flags_horizontal=Control.SIZE_EXPAND_FILL
 mouse_filter=Control.MOUSE_FILTER_STOP
 clip_contents=true
 worktop=Worktop.new()
 add_child(worktop)
 worktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 # A short-range contact shade grounds small portions without changing farm lighting.
 var room:=worktop.camera.get_world_3d().environment
 if room and RenderingServer.get_current_rendering_method()=="forward_plus":
  room.ssao_enabled=true
  room.ssao_radius=.23
  room.ssao_intensity=2.4
  room.ssao_power=1.36
 ServingArt.setting(worktop,DISH)
 Tools.serve(worktop,DISH,method,recipe)
 worktop.board(TRAY,TRAY_SIZE)
 for i in items.size():
  var model: Node3D
  var finish: Dictionary=visual_finish.get(items[i],{})
  var grind:=MortarArt.stage(float(finish.get("mash",0.)))
  if method=="mortar" and grind and MortarArt.COLORS.has(items[i]):model=MortarArt.make(worktop,items[i],grind)
  elif sliced.has(i):
   model=Slice.serve(worktop,sliced[i],items[i],browning)
  elif cooked_eggs.has(items[i]):
   model=Egg.serve(worktop,items[i],cooked_eggs[items[i]],method in ["pan","griddle","wok","fry","oven"])
  elif items[i]=="beef" and recipe in ["pepper_steak","roast_beef"]:
   model=worktop.holder(Vector3.ZERO)
   var steak:=Tools.steak_piece(worktop)
   steak.reparent(model,false)
   steak.get_node("FaceA").visible=finish.get("side_a",true)
   steak.get_node("FaceB").visible=finish.get("side_b",false)
   steak.scale=Vector3.ONE*.82
   steak.position.y=.102
  elif items[i]=="fish" and method in ["steam","fry"]:model=Tools.fish_piece(worktop,method,true)
  elif recipe=="griddle_corn_cake" and items[i] in ["corn","flour"]:model=worktop.garnish("corn_cake",i)
  elif recipe in ["honey_pancake","corn_pancake"] and items[i]=="wheat":model=worktop.garnish("pancake",i)
  elif items[i]=="tomato":
   model=worktop.holder(Vector3.ZERO)
   var slice:=worktop.cut_segment("tomato",1+i%2,4)
   slice.reparent(model,false)
   slice.rotation.z=PI*.5
   slice.position.y=.183
  else:model=worktop.garnish(items[i],i)
  if not finish.is_empty():ServingArt.apply_finish(ServingArt.paints(model),items[i],finish)
  var points:=_mesh_points(model)
  var extent:=_outline(points,Basis.IDENTITY)
  var cap:=minf(.74,_slot_size().x*.82)
  if recipe=="moon_pie":cap=minf(.48,cap)
  var width:=maxf(extent.size.x,extent.size.z)
  model.scale=Vector3.ONE*minf(1.,cap/maxf(.01,width))
  model.scale.y*=1.-float(finish.get("squeeze",0.))
  bounds.append(extent)
  dishes.append(model)
  vertices.append(points)
  posed_bounds.append(AABB())
  height_fields.append(PackedVector2Array())
  _fit_pose(i)
  model.position=tray(i)
 if recipe=="moon_pie":
  ServingArt.moon_pie(worktop,DISH,Tools.serving_floor(method),_plate_floor()-DISH.y)
 elif recipe=="tomato_eggs" or (method=="wok" and visual_finish.get("tomato",{}).get("heat",0.)>.45):
  ServingArt.tomato_glaze(worktop,DISH,Tools.serving_floor(method))
 placement_audio=AudioStreamPlayer.new()
 placement_audio.stream=DISH_SOUND
 placement_audio.max_polyphony=2
 add_child(placement_audio)

func _plate_floor() -> float:
 return DISH.y+(.181 if recipe=="moon_pie" else Tools.serving_floor(method))

func serving_area() -> Vector2:
 return Vector2(.79,.63) if recipe=="moon_pie" else Tools.serving_area(method)

func tray(index: int) -> Vector3:
 var columns:=_columns()
 @warning_ignore("integer_division")
 var row:=index/columns
 var slot:=_slot_size()
 return Vector3(TRAY.x-TRAY_SIZE.x*.5+(index%columns+.5)*slot.x,SOURCE_Y-bounds[index].position.y*dishes[index].scale.y,TRAY.z-TRAY_SIZE.y*.5+(row+.5)*slot.y)

func _columns() -> int:
 return 2 if items.size()<=6 else (3 if items.size()<=12 else (4 if items.size()<=20 else 5))

func _slot_size() -> Vector2:
 var columns:=_columns()
 return TRAY_SIZE/Vector2(columns,maxi(1,ceili(float(items.size())/columns)))

func spot(index: int) -> Vector2:
 return worktop.screen(_footprint(index,dishes[index].position).get_center())

func _process(_delta: float) -> void:
 if Farm.paused or not get_window().has_focus():
  _cancel_drag()
  return

func _cancel_drag() -> void:
 if held<0:return
 var index:=held
 held=-1
 aimed=Vector3.INF
 dishes[index].rotation=old_rotation
 _fit_pose(index)
 if old_layer>=0:
  placement_order.insert(old_layer,index)
  landed[index]=old_pos
  _resettle()
 else:_animate_to(index,old_pos)
 ready_to_confirm.emit(not landed.is_empty())
 queue_redraw()

func _gui_input(event: InputEvent) -> void:
 if _closeup or Farm.paused:return
 if _focus_piece>=0:
  if not event is InputEventMouseButton or not event.pressed:return
  _cancel_drag()
  _focus_piece=-1
 if event is InputEventMouseButton:
  if held>=0 and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
   var turn:=.21 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -.21
   if event.shift_pressed:dishes[held].rotation.x+=turn
   else:dishes[held].rotation.y+=turn
   _fit_pose(held)
   _hover_drop(event.position)
   accept_event()
  elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and held>=0:
   _cancel_drag()
   accept_event()
  elif event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed:
    _pick(event.position)
   elif held>=0:_drop(event.position)
   accept_event()
 elif event is InputEventMouseMotion and held>=0:
  _hover_drop(event.position)
  accept_event()
 queue_redraw()

func _pick(point: Vector2) -> void:
 if held>=0:return
 var pixel:=point*Vector2(worktop.viewport.size)/worktop.size.max(Vector2.ONE)
 var origin: Vector3=worktop.camera.project_ray_origin(pixel)
 var ray: Vector3=worktop.camera.project_ray_normal(pixel)
 var at:=worktop.surface(point,SOURCE_Y)
 var picking_tray:=at.x>=TRAY.x-TRAY_SIZE.x*.5-.23
 var closest:=INF
 for i in dishes.size():
  if picking_tray==landed.has(i):continue
  var contact: Variant=_footprint(i,dishes[i].position).intersects_ray(origin,ray)
  if contact==null:continue
  var distance:=point.distance_squared_to(spot(i)) if picking_tray else origin.distance_squared_to(Vector3(contact))
  if distance>=closest:continue
  closest=distance
  held=i
 if held>=0:_lift(point)

func _lift(point: Vector2) -> void:
 var landing: Tween=landing_tweens.get(held)
 if landing and landing.is_running():landing.kill()
 landing_tweens.erase(held)
 old_pos=landed.get(held,tray(held))
 old_rotation=dishes[held].rotation
 old_layer=placement_order.find(held)
 if old_layer>=0:
  placement_order.remove_at(old_layer)
  landed.erase(held)
  _resettle()
 ready_to_confirm.emit(false)
 _hover_drop(point)

func _drop_position(index: int,point: Vector2) -> Vector3:
 var on_plate: Vector3=worktop.surface(point,_plate_floor())
 var local_shape:=_footprint(index,Vector3.ZERO)
 on_plate.x-=local_shape.get_center().x
 on_plate.z-=local_shape.get_center().z
 var shape:=_footprint(index,on_plate)
 var center:=shape.get_center()
 var offset:=Vector2(center.x-DISH.x,center.z-DISH.z)
 var half:=Vector2(shape.size.x,shape.size.z)*.5
 var interior:=serving_area()
 if not Contact.footprint_fits(offset,half,interior,Tools.rectangular_dish(method) and recipe!="moon_pie"):return Vector3.INF
 return on_plate

func _hover_drop(point: Vector2) -> void:
 aimed=_drop_position(held,point)
 if aimed.is_finite():
  var landing:=_supported(held,aimed,placement_order)
  dishes[held].position=landing+Vector3.UP*.24
 else:
  var surface_point: Vector3=worktop.surface(point,.60)
  dishes[held].position=Vector3(clampf(surface_point.x,-3.8,4.),.60,clampf(surface_point.z,-1.45,2.35))

func _drop(point: Vector2) -> void:
 queue_redraw()
 var index:=held
 var on_plate:=_drop_position(index,point)
 if not on_plate.is_finite():
  var at:=worktop.surface(point,Worktop.BOARD_Y)-TRAY
  if old_layer>=0 and absf(at.x)<=TRAY_SIZE.x*.5 and absf(at.z)<=TRAY_SIZE.y*.5:
   held=-1
   aimed=Vector3.INF
   dishes[index].rotation=Vector3.ZERO
   _fit_pose(index)
   _animate_to(index,tray(index))
   ready_to_confirm.emit(not landed.is_empty())
   return
  _cancel_drag()
  return
 held=-1
 aimed=Vector3.INF
 placement_order.append(index)
 landed[index]=on_plate
 _resettle()
 ready_to_confirm.emit(true)
 var arrival: Tween=landing_tweens.get(index)
 if arrival and arrival.is_running():
  arrival.finished.connect(_land_sound.bind(index))
 else:_land_sound(index)

func _land_sound(index: int) -> void:
 if Farm.muted or not landed.has(index):return
 var base:=_footprint(index,landed[index]).position.y
 placement_audio.pitch_scale=1.10 if base<_plate_floor()+.03 else .88
 placement_audio.volume_db=-15.
 placement_audio.play()

func _rect(shape: AABB) -> Rect2:
 return Rect2(Vector2(shape.position.x,shape.position.z),Vector2(shape.size.x,shape.size.z))

func _supported(index: int,at: Vector3,lower_layers: Array[int]) -> Vector3:
 var base:=_plate_floor()-posed_bounds[index].position.y
 var footprint:=_rect(_footprint(index,Vector3(at.x,0.,at.z)))
 for lower in lower_layers:
  var surface_point: Vector3=landed[lower]
  var beneath:=_rect(_footprint(lower,surface_point))
  base=maxf(base,FoodContact.support_height(height_fields[index],footprint,height_fields[lower],beneath,surface_point.y))
 return Vector3(at.x,base+.004,at.z)

func _resettle() -> void:
 var below: Array[int]=[]
 for index in placement_order:
  var level:=_supported(index,landed[index],below)
  landed[index]=level
  _animate_to(index,level)
  below.append(index)

func _animate_to(index: int,surface_point: Vector3) -> void:
 var previous: Tween=landing_tweens.get(index)
 if previous and previous.is_running():previous.kill()
 landing_tweens.erase(index)
 if dishes[index].position.is_equal_approx(surface_point):return
 var landing:=create_tween()
 landing_tweens[index]=landing
 landing.tween_property(dishes[index],"position",surface_point,.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 landing.finished.connect(queue_redraw)

func _footprint(index: int,at: Vector3) -> AABB:
 var shape:=posed_bounds[index]
 shape.position+=at
 return shape

func _fit_pose(index: int) -> void:
 var food:=dishes[index]
 var pose:=Basis.from_euler(food.rotation).scaled(food.scale)
 var extent:=_outline(vertices[index],pose)
 posed_bounds[index]=extent
 height_fields[index]=FoodContact.height_field(vertices[index],pose,extent)

func _mesh_points(model: Node3D) -> PackedVector3Array:
 var samples:=PackedVector3Array()
 var relative:=model.global_transform.affine_inverse()
 for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  if not part.mesh or not part.visible:continue
  var pose:=relative*part.global_transform
  for point in part.mesh.get_faces():samples.append(pose*point)
 return samples

func _outline(points: PackedVector3Array,pose: Basis) -> AABB:
 if points.is_empty():return AABB()
 var shape:=AABB(pose*points[0],Vector3.ZERO)
 for point in points:shape=shape.expand(pose*point)
 return shape

func handle_key(event: InputEventKey) -> void:
 if _closeup or Farm.paused or (held>=0 and _focus_piece<0):return
 match event.keycode:
  KEY_TAB:
   if held>=0:return
   if _focus_piece<0:_focus_piece=items.size()-1 if event.shift_pressed else 0
   else:_focus_piece=posmod(_focus_piece+(-1 if event.shift_pressed else 1),items.size())
  KEY_SPACE:
   if held<0:
    if _focus_piece<0:_focus_piece=0
    held=_focus_piece
    var anchor:=DISH
    if landed.has(held):anchor=_footprint(held,landed[held]).get_center()
    _key_target=Vector2(anchor.x,anchor.z)
    _lift(_key_point())
   elif aimed.is_finite():_drop(_key_point())
  KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT:
   if held<0:return
   var step:=.04 if event.shift_pressed else .13
   match event.keycode:
    KEY_UP:_key_target.y-=step
    KEY_DOWN:_key_target.y+=step
    KEY_LEFT:_key_target.x-=step
    KEY_RIGHT:_key_target.x+=step
   var center:=Vector2(DISH.x,DISH.z)
   _key_target=_key_target.clamp(center-serving_area(),center+serving_area())
   _hover_drop(_key_point())
  KEY_Q,KEY_E:
   if held<0:return
   var turn:=.21 if event.keycode==KEY_E else -.21
   if event.shift_pressed:dishes[held].rotation.x+=turn
   else:dishes[held].rotation.y+=turn
   _fit_pose(held)
   _hover_drop(_key_point())
  KEY_BACKSPACE:
   if held>=0:_cancel_drag()
   elif _focus_piece>=0 and landed.has(_focus_piece):
    held=_focus_piece
    _lift(spot(held))
    _drop(worktop.screen(TRAY))
  KEY_ENTER,KEY_KP_ENTER:confirm()
  _:return
 queue_redraw()

func _key_point() -> Vector2:
 return worktop.screen(Vector3(_key_target.x,_plate_floor(),_key_target.y))

func confirm() -> void:
 if not _closeup and not Farm.paused and held<0 and not landed.is_empty():_finish()

func _finish() -> void:
 if _closeup:return
 _cancel_drag()
 _closeup=true
 ready_to_confirm.emit(false)
 _view_start=worktop.camera.position
 _aim_start=_view_start-worktop.camera.basis.z*_view_start.distance_to(Vector3(0,.24,.12))
 var visible_food:=AABB(DISH+Vector3(-1.64,-.06,-1.43),Vector3(3.28,.20,2.86))
 for index in landed:
  visible_food=visible_food.merge(_footprint(index,landed[index]))
 _dish_aim=visible_food.get_center()
 var guide:=Basis.looking_at(-PRESENTATION_ANGLE,Vector3.UP)
 var screen_box:=Transform3D(guide.transposed(),Vector3.ZERO)*visible_food
 var aspect:=worktop.size.x/maxf(worktop.size.y,1.)
 _dish_zoom=maxf(2.34,maxf(screen_box.size.y,screen_box.size.x/aspect)*1.10)
 var sweep:=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
 sweep.tween_method(_frame_dish,0.,1.,.86)
 sweep.tween_callback(func():
  set_process(false)
  finished.emit(_score())
 )
 queue_redraw()

func _frame_dish(weight: float) -> void:
 var camera:=worktop.camera
 camera.look_at_from_position(_view_start.lerp(_dish_aim+PRESENTATION_ANGLE,weight),_aim_start.lerp(_dish_aim,weight))
 camera.size=lerpf(4.75,_dish_zoom,weight)

func _score() -> int:
 var required: Dictionary={}
 for key in items:
  if key!="leaf":required[key]=true
 var plated: Dictionary={}
 for index in landed:
  if items[index]!="leaf":plated[items[index]]=true
 return roundi(100.*plated.size()/maxi(1,required.size()))

func _draw() -> void:
 if not is_instance_valid(worktop) or _closeup:return
 var font:=get_theme_default_font()
 var caption:="盘中 %d 块   ·   摆盘 %d 分"%[landed.size(),_score()]
 if _focus_piece>=0 or held>=0:
  var index:=held if held>=0 else _focus_piece
  var ingredient: String=Farm.PRODUCTS[items[index]]["name"] if items[index]!="leaf" else "点缀叶"
  if held>=0:
   caption=ingredient+("   ·   可以落盘" if aimed.is_finite() else "   ·   往盘心移一点")
   if old_layer>=0 and not aimed.is_finite() and _focus_piece<0:caption=ingredient+"   ·   拖回备菜板或移向盘心"
  else:
   caption="%s  %d/%d   ·   空格拿起"%[ingredient,index+1,items.size()]
   var ring:=spot(index)
   draw_arc(ring,29.,0.,TAU,48,Color("2f443a"),5.,true)
   draw_arc(ring,29.,0.,TAU,48,Color("ffdf89"),2.7,true)
 var width:=ceilf(font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
 var background:=Color("354838")
 draw_rect(Rect2(27,12,width+12.,32),background)
 draw_circle(Vector2(27,28),16,background,true,-1.,true)
 draw_circle(Vector2(39+width,28),16,background,true,-1.,true)
 draw_string(font,Vector2(33,34),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)
 if not is_processing() or held<0:return
 if not aimed.is_finite():
  var warning:=spot(held)
  draw_arc(warning,26.,0.,TAU,48,Color("633828"),5.,true)
  draw_arc(warning,26.,0.,TAU,48,Color("ffd585"),2.5,true)
  return
 var settled:=_supported(held,aimed,placement_order)
 var footprint:=_footprint(held,settled)
 var center: Vector3=footprint.get_center()
 center.y=footprint.position.y+.01
 # Project the actual landing envelope onto the dish, including stack height.
 # The four corners track the box used by the existing fit test after a turn.
 var half:=Vector3(footprint.size.x,0.,footprint.size.z)*.5
 for side in [-1,1]:
  for edge in [-1,1]:
   var corner:=center+Vector3(side*half.x,0.,edge*half.z)
   var a:=worktop.screen(corner-Vector3(side*half.x*.54,0.,0.))
   var b:=worktop.screen(corner)
   var c:=worktop.screen(corner-Vector3(0.,0.,edge*half.z*.54))
   var elbow:=PackedVector2Array([a,b,c])
   draw_polyline(elbow,Color("36512cce"),4.,true)
   draw_polyline(elbow,Color("ecf7aa"),1.9,true)
