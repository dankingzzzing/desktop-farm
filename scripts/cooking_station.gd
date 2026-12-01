extends VBoxContainer

signal finished(marks: Dictionary)

const Rules := preload("res://scripts/cooking_methods.gd")
const Tools := preload("res://scripts/cooking_tools.gd")
const Worktop := preload("res://scripts/cooking_worktop.gd")
const CHOP_SOUND := preload("res://assets/audio/plant_soft.wav")
const WATER_SOUND := preload("res://assets/audio/water_soft.wav")

var recipe := ""
var method := "pan"
var contents: Dictionary={}
var hud: CanvasLayer
var view: Control
var worktop: Worktop
var state: Rules
var tools: Tools
var heating: HSlider
var load_button: Button
var use_button: Button
var water_button: Button
var plate_button: Button
var readout: Label
var progress: ProgressBar
var view_note: Label
var condiment_buttons: Dictionary={}
var jars: Dictionary={}
var spice_tweens: Dictionary={}
var audio: AudioStreamPlayer
var _loading_food := false
var _sweeping := false
var _distance := 0.
var _refresh_in := 0.

func _ready() -> void:
 add_theme_constant_override("separation",7)
 state=Rules.new(method,recipe,contents)
 view=Control.new()
 view.name="CookingModelView"
 view.custom_minimum_size=Vector2(866,343)
 view.clip_contents=true
 view.mouse_filter=Control.MOUSE_FILTER_STOP
 view.gui_input.connect(_use_model)
 add_child(view)
 worktop=Worktop.new()
 view.add_child(worktop)
 worktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 tools=Tools.new(worktop,method,recipe,contents.keys())
 _condiments()
 view_note=hud.text(view,"",16,Color("f4e6ca"))
 view_note.position=Vector2(16,11)
 view_note.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var badge:=StyleBoxFlat.new()
 badge.bg_color=Color("33463af0")
 badge.set_corner_radius_all(6)
 badge.content_margin_left=11.
 badge.content_margin_right=11.
 badge.content_margin_top=5.
 badge.content_margin_bottom=5.
 view_note.add_theme_stylebox_override("normal",badge)
 _controls()
 audio=AudioStreamPlayer.new()
 audio.volume_db=-10.
 add_child(audio)
 _refresh()

func _condiments() -> void:
 var shelf:=worktop.board(Vector3(.04,.21,-1.67),Vector2(7.8,1.04))
 shelf.name="SeasoningShelf"
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",5)
 add_child(row)
 var index:=0
 for key in state.doses:
  var id: String=key
  var spec: Array=Rules.SPICES[id]
  var at:=Vector3(-3.33+1.67*index,.291,-1.69)
  jars[id]=worktop.season_jar(at,Color(spec[1]))
  jars[id].set_meta("shelf",at)
  var b: Button=hud.button(row,"",_season.bind(id),"",Vector2(159,37))
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  b.name="CookingSpice_"+id
  b.tooltip_text="下料前或刚下料时用油" if id=="oil" else ("接近出锅时加葱花" if id=="scallion" else "每次加一份%s"%spec[0])
  condiment_buttons[id]=b
  index+=1
 hud.text(self,"已加 / 建议份量　油宜早下，葱花宜在出锅前加。",14,hud.MUTED)

func _controls() -> void:
 var top:=HBoxContainer.new()
 top.add_theme_constant_override("separation",10)
 add_child(top)
 if method!="mix":
  hud.text(top,"炉火",17)
  heating=HSlider.new()
  heating.name="CookingFlame"
  heating.custom_minimum_size=Vector2(150,32)
  heating.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  heating.max_value=100.
  heating.step=1.
  heating.scrollable=false
  heating.tooltip_text="拖动调节炉火，温度会逐渐变化。"
  heating.value_changed.connect(func(value: float):state.power=value*.01)
  top.add_child(heating)
 load_button=hud.button(top,"放入食材",_load_food,"",Vector2(103,39))
 load_button.name="CookingLoadIngredients"
 use_button=hud.button(top,"",_operate,"",Vector2(118,39))
 use_button.name="CookingOperateTool"
 if method in ["steam","pot"]:
  water_button=hud.button(top,"补水" if method=="steam" else "补汤",_water,"",Vector2(55,39))
  water_button.name="CookingRefillWater"
 var stretch:=Control.new()
 stretch.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 top.add_child(stretch)
 plate_button=hud.button(top,"出锅摆盘",_finish,"",Vector2(124,39))
 plate_button.name="CookingServeDish"
 readout=hud.text(self,"",16,hud.GREEN)
 progress=ProgressBar.new()
 progress.name="CookingDoneness"
 progress.max_value=1.25
 progress.step=0.
 progress.show_percentage=false
 progress.custom_minimum_size.y=8
 progress.tooltip_text="熟度接近目标刻度即可出锅。"
 add_child(progress)

func _can_act() -> bool:
 return is_processing() and not Farm.paused and not _loading_food

func _use_model(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
  _sweeping=false
  if not _can_act() or not event.pressed:return
  if not state.loaded and worktop.screen(Tools.TRAY+Vector3.UP*.13).distance_to(event.position)<78.:
   _load_food()
  else:
   for id in jars:
    var position: Vector3=jars[id].get_meta("shelf")
    if worktop.screen(position+Vector3.UP*.30).distance_to(event.position)<27.:
     _season(id)
     view.accept_event()
     return
   if worktop.screen(tools.active_spot()).distance_to(event.position)<89.:
    _operate()
    _sweeping=method in ["wok","pot","mix"] and state.loaded
    _distance=0.
  view.accept_event()
 elif event is InputEventMouseMotion and _sweeping:
  if (event.button_mask&MOUSE_BUTTON_MASK_LEFT)==0:
   _sweeping=false
   return
  if worktop.screen(tools.active_spot()).distance_to(event.position)>105.:return
  _distance+=event.relative.length()
  if _distance>58. and state.clock-state.last_move>=.48:
   _distance=0.
   _operate()
  view.accept_event()

func _load_food() -> void:
 if not _can_act() or not state.load_food():return
 _loading_food=true
 if method in ["steam","oven"]:tools.animate_action(state)
 var food:=tools.food
 var destination:=tools.food_center()
 var shift:=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
 shift.tween_property(food,"position",food.position.lerp(destination,.41)+Vector3.UP*.67,.16)
 shift.tween_property(food,"position",destination,.24)
 shift.tween_callback(func():
  tools.home_food()
  _loading_food=false
  _play(CHOP_SOUND)
  _refresh())
 _refresh()

func _operate() -> void:
 if not _can_act() or not state.action():return
 tools.animate_action(state)
 _play(WATER_SOUND if method in ["pot","fry","steam"] else CHOP_SOUND)
 _refresh()

func _season(id: String) -> void:
 if not _can_act():return
 var prior: Tween=spice_tweens.get(id)
 if prior and prior.is_running():return
 if not state.add_spice(id):return
 var jar: Node3D=jars[id]
 var home: Vector3=jar.get_meta("shelf")
 var target:=tools.food.position+Vector3(.08,.92,.15)
 var motion:=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
 spice_tweens[id]=motion
 motion.tween_property(jar,"position",target,.18)
 motion.parallel().tween_property(jar,"rotation:z",1.65,.19)
 motion.tween_callback(func():_scatter(id,jar))
 motion.tween_property(jar,"position",home,.25)
 motion.parallel().tween_property(jar,"rotation:z",0.,.23)
 _refresh()

func _scatter(id: String,jar: Node3D) -> void:
 var tint:=Color(Rules.SPICES[id][1]).lightened(.23)
 var from:=jar.to_global(Vector3(0,.51,0))
 for i in 9:
  var flake:=worktop.orb(worktop.world,from,Vector3(.033,.026,.031),tint)
  var at:=tools.food.position+Tools.portion_position(i,9,.18+.039*i)+Vector3.UP*.10
  var fall:=create_tween()
  fall.tween_property(flake,"position",at,.22+.01*i).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
  fall.tween_interval(.45)
  fall.tween_callback(flake.queue_free)
 _play(CHOP_SOUND)

func _water() -> void:
 if not _can_act() or not state.replenish():return
 _play(WATER_SOUND)
 _refresh()

func _play(sound: AudioStream) -> void:
 if Farm.muted:return
 audio.stream=sound
 audio.play()

func _process(delta: float) -> void:
 if Farm.paused or not get_window().has_focus():
  _sweeping=false
  return
 if not _loading_food:state.update(minf(.08,delta))
 tools.update(state)
 _refresh_in-=delta
 if _refresh_in<=0.:
  _refresh_in=.075
  _refresh()

func _refresh() -> void:
 var tool: Dictionary=Rules.TOOLS[method]
 view_note.text=String(tool["tool"])+(" · 食材已入锅" if state.loaded else " · 点击砧板下料")
 for id in condiment_buttons:
  var b: Button=condiment_buttons[id]
  b.text="%s %d / %d"%[Rules.SPICES[id][0],state.doses[id],state.target_spices[id]]
 load_button.disabled=state.loaded
 use_button.disabled=_loading_food or (not state.loaded and method not in ["steam","oven"])
 use_button.text=tool["action"]
 if state.covered:use_button.text="揭开蒸笼" if method=="steam" else "打开炉门"
 if method=="fry" and state.dipped:use_button.text="提篮沥油"
 plate_button.disabled=not state.loaded or _loading_food
 if water_button:water_button.disabled=state.water>.86
 var band:=state.band
 var parts:=PackedStringArray()
 if method!="mix":parts.append("火候 %d  ·  目标 %d–%d"%[roundi(state.temperature),int(band.x),int(band.y)])
 if method=="pan":parts.append("正面 %d%%  /  反面 %d%%"%[roundi(state.cooked.x*100.),roundi(state.cooked.y*100.)])
 elif method=="mix":parts.append("拌匀 %d%%"%roundi(state.completion()*100.))
 else:parts.append("熟度 %d%%"%roundi(state.completion()*100.))
 if method in ["steam","pot"]:parts.append("水位 %d%%"%roundi(state.water*100.))
 if method=="fry" and not state.dipped and state.cooked.x>.50:parts.append("沥油 %d%%"%mini(100,roundi(state.drain/1.15*100.)))
 if method in ["wok","pot","mix"]:parts.append("翻拌 %d 次"%state.moves)
 if state.scorch>.24:parts.append("焦色开始加深")
 readout.text="    ·    ".join(parts)
 progress.value=state.completion()

func _finish() -> void:
 if not _can_act() or not state.loaded:return
 _sweeping=false
 set_process(false)
 if heating:heating.editable=false
 for b in condiment_buttons.values():b.disabled=true
 use_button.disabled=true
 plate_button.disabled=true
 if water_button:water_button.disabled=true
 finished.emit(state.grade())
