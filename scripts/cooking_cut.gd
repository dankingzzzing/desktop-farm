extends Control

signal finished(score: int)

const Worktop := preload("res://scripts/cooking_worktop.gd")
const Contact := preload("res://scripts/model_contact.gd")
const Slice := preload("res://scripts/cooking_slice_mesh.gd")
const Art := preload("res://scripts/cartoon_art.gd")
const CUT_SOUND := preload("res://assets/audio/harvest_soft.wav")
const CRUNCH_SOUND := preload("res://assets/audio/plant_soft.wav")
const BOARD := Vector3(-.64,.238,.22)
const FOOD := BOARD+Vector3.UP*.53
const BOARD_SIZE := Vector2(4.84,2.58)
const MAX_PIECES := 20
const SOFT := ["tomato","strawberry","starberry","fish","pork","beef","chicken_meat","duck_meat","rabbit_meat"]

var ingredient := ""
var choices: Array[String]=[]
var worktop: Worktop
var knife: Node3D
var knife_edge := 0.
var stroke := Vector3.INF
var pointer := FOOD
var boards: Dictionary={}
var count := 0
var busy := false
var done: Button
var picker: HBoxContainer
var sound: AudioStreamPlayer
var _hand: Tween
var _held_piece: MeshInstance3D
var _hold_offset := Vector3.ZERO
var _keyboard := false
var _miss := false

func _ready() -> void:
 custom_minimum_size=Vector2(930,459)
 size_flags_horizontal=Control.SIZE_EXPAND_FILL
 mouse_filter=Control.MOUSE_FILTER_STOP
 clip_contents=true
 worktop=Worktop.new()
 add_child(worktop)
 worktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 worktop.camera.look_at_from_position(Vector3(1.7,5.1,6.46),Vector3(0,.22,.19))
 worktop.board(BOARD,BOARD_SIZE)
 knife=worktop.blade_tool()
 knife_edge=Contact.bounds(knife).position.y
 knife.position=Vector3(1.35,.71-knife_edge,.84)
 sound=AudioStreamPlayer.new()
 sound.max_polyphony=2
 add_child(sound)
 picker=HBoxContainer.new()
 picker.alignment=BoxContainer.ALIGNMENT_END
 add_child(picker)
 picker.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
 picker.offset_left=246
 picker.offset_top=11
 picker.offset_right=-14
 picker.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var selection:=ButtonGroup.new()
 for key in choices:
  var tab:=Button.new()
  tab.text=Farm.PRODUCTS[key]["name"]
  tab.add_theme_font_size_override("font_size",16)
  tab.icon=Art.texture(key)
  tab.add_theme_constant_override("icon_max_width",22)
  tab.add_theme_constant_override("h_separation",5)
  tab.toggle_mode=true
  tab.button_group=selection
  tab.button_pressed=key==ingredient
  tab.focus_mode=Control.FOCUS_NONE
  tab.pressed.connect(_show.bind(key))
  picker.add_child(tab)
 done=Button.new()
 done.text="完成 · Enter"
 done.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 done.name="FinishFreeCut"
 done.focus_mode=Control.FOCUS_NONE
 add_child(done)
 done.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
 done.offset_left=-138
 done.offset_right=-14
 done.offset_top=-49
 done.offset_bottom=-12
 done.disabled=true
 done.pressed.connect(_finish)
 _show(ingredient)

func _show(item: String) -> void:
 if busy:return
 if Farm.paused and not boards.is_empty():
  for i in choices.size():(picker.get_child(i) as Button).set_pressed_no_signal(choices[i]==ingredient)
  return
 _held_piece=null
 pointer=FOOD
 _miss=false
 if boards.has(ingredient):boards[ingredient].holder.hide()
 stroke=Vector3.INF
 ingredient=item
 if not boards.has(item):
  var holder:=worktop.holder(Vector3.ZERO)
  var faces:=Slice.whole(item)
  var model:=Slice.model(worktop,faces,item)
  model.reparent(holder,false)
  model.name="WholeIngredient"
  model.position=FOOD
  model.position.y=Worktop.BOARD_Y-model.get_aabb().position.y+.004
  boards[item]={"holder":holder,"pieces":[{"mesh":model,"shape":faces}],"cuts":0}
 boards[item].holder.show()
 queue_redraw()

func _gui_input(event: InputEvent) -> void:
 if Farm.paused or not is_processing():return
 if event is InputEventMouseMotion:
  if _keyboard:
   _keyboard=false
   queue_redraw()
  pointer=_aim(event.position)
  if is_instance_valid(_held_piece):
   _held_piece.position=_on_board(_held_piece,pointer+_hold_offset)
   accept_event()
  if stroke.is_finite():queue_redraw()
  return
 if not event is InputEventMouseButton:return
 if event.button_index==MOUSE_BUTTON_RIGHT:
  if event.pressed and not busy and not stroke.is_finite():_pick_piece(event.position)
  else:_held_piece=null
  stroke=Vector3.INF
  accept_event()
  queue_redraw()
  return
 if event.button_index!=MOUSE_BUTTON_LEFT:return
 pointer=_aim(event.position)
 if event.pressed and not busy and not is_instance_valid(_held_piece):
  var offset:=pointer-BOARD
  if absf(offset.x)<=BOARD_SIZE.x*.5 and absf(offset.z)<=BOARD_SIZE.y*.5:stroke=pointer
 elif not event.pressed and stroke.is_finite():
  var from:=stroke
  stroke=Vector3.INF
  if pointer.distance_to(from)<.105:
   from=pointer+Vector3.FORWARD*.48
   _cut(from,pointer+Vector3.BACK*.48)
  else:_cut(from,pointer)
 accept_event()
 queue_redraw()

func _aim(at: Vector2) -> Vector3:
 var target:=worktop.surface(at,FOOD.y)
 target.y=Worktop.BOARD_Y
 return target

func _pick_piece(at: Vector2) -> void:
 var pixel:=at*Vector2(worktop.viewport.size)/worktop.size.max(Vector2.ONE)
 var eye:=worktop.camera.project_ray_origin(pixel)
 var direction:=worktop.camera.project_ray_normal(pixel)
 var best:=INF
 for piece in boards[ingredient].pieces:
  var model: MeshInstance3D=piece.mesh
  var box:=model.transform*model.get_aabb()
  var contact: Variant=box.intersects_ray(eye,direction)
  if contact==null:continue
  var rank:=eye.distance_squared_to(Vector3(contact))
  if rank>=best:continue
  _held_piece=model
  best=rank
 if is_instance_valid(_held_piece):_hold_offset=_held_piece.position-_aim(at)

func _on_board(model: MeshInstance3D,at: Vector3) -> Vector3:
 var shell:=model.get_aabb()
 at.x=clampf(at.x,BOARD.x-BOARD_SIZE.x*.5-shell.position.x,BOARD.x+BOARD_SIZE.x*.5-shell.end.x)
 at.z=clampf(at.z,BOARD.z-BOARD_SIZE.y*.5-shell.position.z,BOARD.z+BOARD_SIZE.y*.5-shell.end.z)
 at.y=model.position.y
 return at

func handle_key(event: InputEventKey) -> void:
 if Farm.paused or not is_processing() or busy or is_instance_valid(_held_piece) or stroke.is_finite():return
 match event.keycode:
  KEY_TAB:
   var i:=posmod(choices.find(ingredient)+(-1 if event.shift_pressed else 1),choices.size())
   _show(choices[i])
   for j in choices.size():(picker.get_child(j) as Button).set_pressed_no_signal(i==j)
  KEY_ENTER,KEY_KP_ENTER:
   _finish()
   return
  KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_SPACE:
   if not _keyboard and event.keycode!=KEY_SPACE:pointer=FOOD
   pointer.y=FOOD.y
   var step:=.035 if event.shift_pressed else .13
   if event.keycode==KEY_LEFT:pointer.x-=step
   elif event.keycode==KEY_RIGHT:pointer.x+=step
   elif event.keycode==KEY_UP:pointer.z-=step
   elif event.keycode==KEY_DOWN:pointer.z+=step
   pointer.x=clampf(pointer.x,BOARD.x-BOARD_SIZE.x*.5,BOARD.x+BOARD_SIZE.x*.5)
   pointer.z=clampf(pointer.z,BOARD.z-BOARD_SIZE.y*.5,BOARD.z+BOARD_SIZE.y*.5)
  _:return
 _keyboard=true
 queue_redraw()

func strike() -> void:
 if is_processing() and not Farm.paused and not busy and not stroke.is_finite() and not is_instance_valid(_held_piece):
  _cut(pointer+Vector3.FORWARD*.64,pointer+Vector3.BACK*.64)

func _cut(from: Vector3,to: Vector3) -> void:
 if busy or count>=MAX_PIECES-1:return
 var lane: Vector3=(to-from).normalized()
 var normal:=lane.cross(Vector3.UP)
 if normal.length_squared()<.9:return
 var board: Dictionary=boards[ingredient]
 var controller:=board.holder as Node3D
 var current: Array=board.pieces
 var changes: Array=[]
 for piece in current:
  if count+changes.size()>=MAX_PIECES-1:break
  var center: Vector3=piece.mesh.position
  var plane:=Plane(normal,normal.dot(from-center))
  var halves:=Slice.split(piece.shape,plane,from-center,to-center)
  if not halves.is_empty():changes.append({"previous":piece,"center":center,"fragments":halves})
 _miss=changes.is_empty()
 queue_redraw()
 if _miss:return
 busy=true
 for tab: Button in picker.get_children():tab.disabled=true
 count+=changes.size()
 board.cuts+=1
 knife.position=(from+to)*.5+Vector3.UP*(.84-knife_edge)
 knife.rotation.y=atan2(lane.x,lane.z)
 if _hand and _hand.is_running():_hand.kill()
 _hand=create_tween()
 _hand.tween_property(knife,"position:y",Worktop.BOARD_Y+.022-knife_edge,.092).set_trans(Tween.TRANS_QUAD)
 _hand.tween_callback(_separate.bind(controller,current,changes,normal))
 _hand.tween_property(knife,"position:y",Worktop.BOARD_Y+.84-knife_edge,.15)
 _hand.tween_callback(func():
  busy=false
  done.disabled=false
  for tab: Button in picker.get_children():tab.disabled=false
 )

func _separate(holder: Node3D,pieces: Array,changes: Array,normal: Vector3) -> void:
 for change in changes:
  var previous: MeshInstance3D=change.previous.mesh
  var center: Vector3=change.center
  pieces.erase(change.previous)
  previous.hide()
  previous.queue_free()
  for side in 2:
   var faces: Array=change.fragments[side]
   var piece:=Slice.model(worktop,faces,ingredient)
   piece.reparent(holder,false)
   piece.position=center
   var nudge:=normal*(.108 if side==0 else -.108)
   var drift:=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
   drift.tween_property(piece,"position",_on_board(piece,piece.position+nudge),.19)
   pieces.append({"mesh":piece,"shape":faces})
 if not Farm.muted:
  sound.stream=CUT_SOUND if ingredient in SOFT else CRUNCH_SOUND
  sound.pitch_scale=randf_range(.86,1.12)
  sound.volume_db=-10. if ingredient in SOFT else -7.
  sound.play()
 queue_redraw()

func prepared_portions() -> Dictionary:
 var result: Dictionary={}
 for key in boards:
  if boards[key].cuts<=0:continue
  var portions: Array=[]
  for piece in boards[key].pieces:portions.append(piece.shape)
  result[key]=portions
 return result

func _finish() -> void:
 if Farm.paused or busy or not is_processing() or count==0:return
 set_process(false)
 stroke=Vector3.INF
 done.hide()
 picker.hide()
 finished.emit(_mark())

func _mark() -> int:
 return mini(100,60+count*10) if count>0 else 0

func _process(_delta: float) -> void:
 if Farm.paused or not get_window().has_focus():
  _held_piece=null
  if stroke.is_finite():
   stroke=Vector3.INF
   queue_redraw()

func _draw() -> void:
 if not is_instance_valid(worktop):return
 var font:=get_theme_default_font()
 var total: int=boards.get(ingredient,{}).get("pieces",[]).size()
 var caption:="%s  ·  %d 块"%[Farm.PRODUCTS[ingredient]["name"],total]
 var banner:=Color("30483efa")
 draw_rect(Rect2(25,12,169,34),banner)
 for x in [25,194]:draw_circle(Vector2(x,29),17.,banner,true,-1.,true)
 draw_string(font,Vector2(23,35),caption,HORIZONTAL_ALIGNMENT_LEFT,168,17,Color("fff1d5"))
 var y:=size.y-30.
 draw_rect(Rect2(30,y-20,212,40),banner)
 for x in [30,242]:draw_circle(Vector2(x,y),20.,banner,true,-1.,true)
 draw_string(font,Vector2(27,y+6),"刀工  %d 分"%_mark() if count else "试着切一块",HORIZONTAL_ALIGNMENT_LEFT,100,17,Color("fff1d5"))
 for i in 4:
  var at:=Vector2(153.+i*27,y)
  draw_circle(at,8.,Color("74947f"),true,-1.,true)
  if count>i:
   draw_circle(at,8.,Color("ffd58a"),true,-1.,true)
   draw_line(at+Vector2(-3,-2),at+Vector2(2,2),Color("ad763f"),1.5,true)
 if count>=MAX_PIECES-1 or _miss:
  draw_rect(Rect2(270,y-18,248,36),Color("603d2ee8"))
  draw_string(font,Vector2(270,y+6),"砧板装满了，可以开始烹调" if count>=MAX_PIECES-1 else "没切开，换个位置再试试",HORIZONTAL_ALIGNMENT_CENTER,248,17,Color("fff1d5"))
 if stroke.is_finite() or _keyboard and is_processing():
  var start:=worktop.screen(stroke+Vector3.UP*(FOOD.y-Worktop.BOARD_Y)) if stroke.is_finite() else worktop.screen(pointer+Vector3.FORWARD*.64)
  var end:=worktop.screen(pointer+Vector3.UP*(FOOD.y-Worktop.BOARD_Y)) if stroke.is_finite() else worktop.screen(pointer+Vector3.BACK*.64)
  draw_line(start,end,Color("52473eca"),5.,true)
  draw_line(start,end,Color("f4db94"),2.,true)
  for at in [start,end]:draw_circle(at,4.,Color("ffedd2"),true,-1.,true)
