extends Control

signal finished(score: int)

const Worktop := preload("res://scripts/cooking_worktop.gd")
const Contact := preload("res://scripts/model_contact.gd")
const CUT_SOUND := preload("res://assets/audio/harvest_soft.wav")
const LIMIT := 22.
const COUNT := 4
const ORIGIN := Vector3(-.65,.74,.05)
const SPACING := .347
const RECEIVE := Vector3(2.91,.23,.36)

var ingredient := ""
var cuts := 0
var seconds := 0.
var last_points := 0
var busy := false
var aim := ORIGIN.x
var feedback := ""
var worktop: SubViewportContainer
var knife: Node3D
var guide: MeshInstance3D
var gathered: Array[Node3D]=[]
var sound: AudioStreamPlayer
var total := 0

func _ready() -> void:
 custom_minimum_size=Vector2(760,375)
 size_flags_horizontal=Control.SIZE_EXPAND_FILL
 mouse_filter=Control.MOUSE_FILTER_STOP
 clip_contents=true
 worktop=Worktop.new()
 add_child(worktop)
 worktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 worktop.board(Vector3(-.58,.235,.02),Vector2(4.94,2.55))
 worktop.vessel(RECEIVE,1.08,Color("718971"),true)
 for i in COUNT:
  var piece: Node3D=worktop.cut_segment(ingredient,i,COUNT)
  piece.position=ORIGIN+Vector3((float(i)-(COUNT-1)*.5)*SPACING,0,0)
  gathered.append(piece)
 knife=worktop.blade_tool()
 knife.position=Vector3(aim,.94,.17)
 guide=worktop.box(worktop.world,Vector3(target_x(),.322,.03),Vector3(.186,.008,2.09),Color("b9cc8e"))
 sound=AudioStreamPlayer.new()
 sound.stream=CUT_SOUND
 sound.volume_db=-8.
 add_child(sound)

func target_x() -> float:
 var index:=maxi(0,COUNT-1-cuts)
 return ORIGIN.x+(float(index)-(COUNT-1)*.5)*SPACING-.17

func target() -> Vector2:
 return worktop.screen(Vector3(target_x(),Worktop.BOARD_Y,.62))

func _process(delta: float) -> void:
 if Farm.paused or not get_window().has_focus():return
 seconds+=delta
 if seconds>=LIMIT and not busy:_finish()
 queue_redraw()

func _gui_input(event: InputEvent) -> void:
 if Farm.paused or busy or not is_processing():return
 if event is InputEventMouseMotion or event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
  var tip: Vector3=worktop.surface(event.position,Worktop.BOARD_Y)
  if tip.x< -2.7 or tip.x>1.7 or absf(tip.z)>.99:return
  aim=tip.x
  knife.position.x=aim
  if event is InputEventMouseButton:strike()
  accept_event()

func strike() -> void:
 if Farm.paused or busy or not is_processing() or cuts>=COUNT:return
 var distance:=absf(target_x()-aim)
 last_points=100 if distance<=.11 else (82 if distance<=.24 else (62 if distance<=.47 else 34))
 busy=true
 var chop:=create_tween()
 chop.tween_property(knife,"position:y",.315,.105).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
 chop.tween_callback(_slice_landed)
 chop.tween_property(knife,"position:y",.94,.17).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 chop.tween_interval(.20)
 chop.tween_callback(func():
  busy=false
  if cuts==COUNT:_finish()
 )

func _slice_landed() -> void:
 var piece:=gathered[COUNT-1-cuts]
 var angle:=float(cuts)*1.8
 var turn:=Vector3(.02*sin(angle),angle,PI*.50)
 var edge: AABB=Transform3D(Basis.from_euler(turn)*Basis.from_scale(Vector3.ONE*.81),Vector3.ZERO)*Contact.bounds(piece)
 var plate:=RECEIVE+Vector3(.31*cos(angle),.066+.042*cuts-edge.position.y,.32*sin(angle))
 cuts+=1
 total+=last_points
 feedback="切得整齐" if last_points==100 else ("已切开" if last_points>=62 else "偏离标线")
 if not Farm.muted:sound.play()
 guide.visible=cuts<COUNT
 guide.position.x=target_x()
 var settle:=create_tween()
 settle.tween_property(piece,"position",piece.position+Vector3(.20,.24,0),.12).set_trans(Tween.TRANS_CUBIC)
 settle.tween_property(piece,"position",Vector3(plate.x,1.03,plate.z),.16).set_trans(Tween.TRANS_SINE)
 settle.parallel().tween_property(piece,"rotation",turn,.16)
 settle.parallel().tween_property(piece,"scale",Vector3.ONE*.81,.16)
 settle.tween_property(piece,"position",plate,.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 queue_redraw()

func _finish() -> void:
 if not is_processing():return
 set_process(false)
 guide.hide()
 queue_redraw()
 finished.emit(roundi(float(total)/COUNT))

func _draw() -> void:
 var font:=get_theme_default_font()
 draw_rect(Rect2(12,10,332,37),Color("344738ee"))
 var caption:="%d / %d 片    %.0f 秒    %s"%[cuts,COUNT,maxf(0.,LIMIT-seconds),feedback]
 draw_string(font,Vector2(24,35),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("fff3db"))
 if not is_instance_valid(worktop) or cuts>=COUNT:return
 var aiming_at:=target()
 draw_circle(aiming_at,8,Color("587c4b"),true,-1.,true)
 draw_arc(aiming_at,11,0.,TAU,24,Color("ecf4bf"),2.,true)
