extends Control

signal finished(score: int)

const Worktop := preload("res://scripts/cooking_worktop.gd")
const SOUND := preload("res://assets/audio/plant_soft.wav")
const TARGET_TIME := 27.
const BOWL := Vector3(0,.174,.66)
const SWEET := ["star_milk","moon_pie","bread_pudding","strawberry_milk","egg_custard","wheat_bread","strawberry_tart","honey_milk","honey_pancake","baked_pumpkin"]
const DELICATE := ["tomato_eggs","veg_soup","veggie_salad","pumpkin_soup","corn_chowder","egg_custard"]
const SHADES := [Color("cfb58e"),Color("966354"),Color("789267")]
const SWEET_SHADES := [Color("dba04f"),Color("79a069"),Color("b1737e")]
var recipe := ""
var ingredients: Array=[]
var names: Array[String]=[]
var targets: Array[int]=[]
var portions: Array[int]=[0,0,0]
var worktop: SubViewportContainer
var jars: Array[Node3D]=[]
var jar_positions: Array[Vector3]=[]
var dust: Node3D
var reset: Button
var confirm: Button
var busy:=-1
var seconds:=0.
var sweet:=false
var sound: AudioStreamPlayer

func _ready() -> void:
 custom_minimum_size=Vector2(760,375)
 size_flags_horizontal=Control.SIZE_EXPAND_FILL
 mouse_filter=Control.MOUSE_FILTER_STOP
 clip_contents=true
 sweet=recipe in SWEET
 names.assign(["蜂蜜","香草","果干"] if sweet else ["海盐","胡椒","香草"])
 if sweet:
  targets.assign([2,1,1] if recipe in ["moon_pie","strawberry_tart"] else [1,1,0])
 elif recipe in DELICATE:targets.assign([2,0,1])
 elif recipe in ["pan_fish","fish_soup"]:targets.assign([1,2,1])
 else:targets.assign([2,1,2])
 worktop=Worktop.new()
 add_child(worktop)
 worktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 worktop.board(Vector3(0,.221,-1.23),Vector2(7.05,1.43))
 worktop.vessel(BOWL,1.37,Color("7b9c83"),true)
 for i in ingredients.size():
  var component: Node3D=worktop.garnish(ingredients[i],i)
  var angle:=i*2.29+.12
  component.position=BOWL+Vector3(.43*cos(angle),.10,.42*sin(angle))
 for i in 3:
  var at:=Vector3((i-1)*2.33,.301,-1.19)
  jar_positions.append(at)
  jars.append(worktop.season_jar(at,(SWEET_SHADES if sweet else SHADES)[i]))
 dust=worktop.holder(Vector3.ZERO)
 confirm=_button("完成调味","ConfirmCookingSeason",Vector2(-14,-12),_finish)
 reset=_button("重置调料","ResetCookingSeason",Vector2(-153,-12),_reset_portions)
 sound=AudioStreamPlayer.new()
 sound.stream=SOUND
 sound.volume_db=-9.
 add_child(sound)

func _button(copy: String,id: String,bottom: Vector2,action: Callable) -> Button:
 var trigger:=Button.new()
 trigger.text=copy
 trigger.name=id
 trigger.focus_mode=Control.FOCUS_NONE
 trigger.disabled=true
 add_child(trigger)
 trigger.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
 trigger.offset_right=bottom.x
 trigger.offset_left=bottom.x-126.
 trigger.offset_bottom=bottom.y
 trigger.offset_top=bottom.y-36.
 trigger.pressed.connect(action)
 return trigger

func jar_spot(index: int) -> Vector2:
 return worktop.screen(jar_positions[index]+Vector3.UP*.29)

func _process(delta: float) -> void:
 if Farm.paused or not get_window().has_focus():return
 seconds+=delta
 if seconds>=TARGET_TIME and busy<0:_finish()
 queue_redraw()

func _gui_input(event: InputEvent) -> void:
 if Farm.paused or not is_processing():return
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  for i in jars.size():
   if jar_spot(i).distance_to(event.position)<=38.:
    _pinch(i)
    accept_event()
    return

func handle_key(event: InputEventKey) -> void:
 if event.pressed and not event.echo and (event.keycode in [KEY_1,KEY_2,KEY_3]):
  _pinch(event.keycode-KEY_1)

func _pinch(index: int) -> void:
 if Farm.paused or not is_processing() or busy>=0 or portions[index]>=6:return
 busy=index
 confirm.disabled=true
 reset.disabled=true
 var jar:=jars[index]
 var toy:=create_tween()
 toy.tween_property(jar,"position",BOWL+Vector3(.16,1.0,.27),.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 toy.parallel().tween_property(jar,"rotation:z",1.52,.23)
 toy.tween_callback(_sprinkle.bind(index))
 toy.tween_property(jar,"rotation:z",1.85,.13)
 toy.tween_property(jar,"position",jar_positions[index],.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 toy.parallel().tween_property(jar,"rotation:z",0.,.20)
 toy.tween_callback(func():
  busy=-1
  confirm.disabled=false
  reset.disabled=false
 )

func _sprinkle(index: int) -> void:
 portions[index]+=1
 var tone: Color=([Color("f5be56"),Color("b0ca79"),Color("d88a9f")] if sweet else Worktop.SEASON_COLORS)[index]
 var source: Vector3=jars[index].to_global(Vector3(0,.58,0))
 for i in 8:
  var angle:=i*2.1+portions[index]*.8+index*.91
  var radius:=.22+.075*i
  var point:=BOWL+Vector3(radius*cos(angle),.151+sin(angle)*.024,radius*sin(angle))
  var grain: MeshInstance3D=worktop.orb(dust,source,Vector3(.025,.012,.023)*(1.4 if sweet else 1.),tone)
  var fall:=create_tween()
  fall.tween_property(grain,"position",point,.28+i*.012).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
 if not Farm.muted:sound.play()
 queue_redraw()

func _reset_portions() -> void:
 if busy>=0 or not is_processing():return
 portions.assign([0,0,0])
 for grain in dust.get_children():grain.queue_free()
 confirm.disabled=true
 reset.disabled=true
 queue_redraw()

func grade() -> int:
 var score:=100
 for i in targets.size():
  var difference:=portions[i]-targets[i]
  score-=abs(difference)*(14 if difference>0 else 11)
 return maxi(0,score)

func _finish() -> void:
 if not is_processing() or busy>=0 or Farm.paused:return
 set_process(false)
 confirm.hide()
 reset.hide()
 queue_redraw()
 finished.emit(grade())

func _draw() -> void:
 if not is_instance_valid(worktop):return
 var font:=get_theme_default_font()
 var parchment:=Color("fff3dc")
 var dark:=Color("344738ee")
 draw_rect(Rect2(12,8,236,27),dark)
 draw_string(font,Vector2(23,27),"按目标份量调味    %.0f 秒"%maxf(0.,TARGET_TIME-seconds),HORIZONTAL_ALIGNMENT_LEFT,-1,16,parchment)
 for i in 3:
  var pin:=jar_spot(i)+Vector2(0,-65.)
  var tint:=Color("f2aa8b") if portions[i]>targets[i] else (Color("d2e5af") if portions[i]==targets[i] else parchment)
  draw_rect(Rect2(pin-Vector2(59.,0.),Vector2(118.,37.)),dark)
  draw_string(font,pin+Vector2(-49.,25.),"%s  %d / %d"%[names[i],portions[i],targets[i]],HORIZONTAL_ALIGNMENT_LEFT,-1,16,tint)
