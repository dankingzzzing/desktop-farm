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
var _held := -1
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
 worktop.decorate_counter=false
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
 var shelf_origin:=Vector3(2.66,.21,-1.66) if method=="oven" else Vector3(.04,.21,-1.67)
 var spacing:=.66 if method=="oven" else 1.67
 var shelf:=worktop.board(shelf_origin,Vector2(3.48 if method=="oven" else 7.8,1.04))
 shelf.name="SeasoningShelf"
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",5)
 add_child(row)
 var index:=0
 for key in state.doses:
  var id: String=key
  var spec: Array=Rules.SPICES[id]
  var at:=shelf_origin+Vector3((index-2)*spacing,.081,-.02)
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
 load_button=hud.button(top,"全部下料",_load_food,"",Vector2(103,39))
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
  if not event.pressed:
   if _held>=0:_drop_ingredient(event.position)
   view.accept_event()
   return
  if not _can_act():return
  if _pick_ingredient(event.position):
   view.accept_event()
   return
  for id in jars:
   var shelf_point: Vector3=jars[id].get_meta("shelf")
   if worktop.screen(shelf_point+Vector3.UP*.30).distance_to(event.position)<27.:
    _season(id)
    view.accept_event()
    return
  if worktop.screen(tools.active_spot()).distance_to(event.position)<(45. if method in ["steam","fry","oven"] else 78.):
   _operate()
   _sweeping=method in ["wok","pot","mix"] and state.loaded
   _distance=0.
  view.accept_event()
 elif event is InputEventMouseMotion and _held>=0:
  if (event.button_mask&MOUSE_BUTTON_MASK_LEFT)==0:
   _return_ingredient()
   return
  var at:=worktop.surface(event.position,_lift_height())
  tools.ingredients[_held].position=Vector3(clampf(at.x,-3.3,4.3),at.y,clampf(at.z,-.52,2.88))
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

func _pick_ingredient(point: Vector2) -> bool:
 if _held>=0 or tools.is_moving() or _pouring():return false
 var radius:=clampf(view.size.x*.028,21.,34.)
 for index in tools.ingredients.size():
  if tools.installed.has(index):continue
  var distance:=tools.ingredient_spot(index).distance_to(point)
  if distance>=radius:continue
  radius=distance
  _held=index
 if _held<0:return false
 var piece:=tools.ingredients[_held]
 piece.reparent(worktop.world,true)
 piece.position.y=_lift_height()
 view.mouse_default_cursor_shape=Control.CURSOR_DRAG
 return true

func _lift_height() -> float:
 return 1.73 if method=="oven" else 1.57

func _drop_ingredient(point: Vector2) -> void:
 if not _can_act() or not _tool_open() or not tools.accepts_drop(point):
  _return_ingredient()
  return
 var index:=_held
 _held=-1
 view.mouse_default_cursor_shape=Control.CURSOR_ARROW
 _transfer([index])

func _return_ingredient() -> void:
 if _held<0:return
 var piece:=tools.ingredients[_held]
 piece.reparent(tools.tray,false)
 piece.position=tools.prep_spots[_held]
 _held=-1
 view.mouse_default_cursor_shape=Control.CURSOR_ARROW

func _tool_open() -> bool:
 return not state.covered and not state.dipped and not tools.is_moving() and not _pouring()

func _load_food() -> void:
 if not _can_act() or not _tool_open() or _held>=0:return
 var pending: Array[int]=[]
 for index in tools.ingredients.size():
  if not tools.installed.has(index):pending.append(index)
 if not pending.is_empty():_transfer(pending)

func _transfer(indices: Array) -> void:
 _loading_food=true
 var timer:=create_tween()
 for j in indices.size():
  var index: int=indices[j]
  var piece:=tools.ingredients[index]
  if piece.get_parent()!=worktop.world:piece.reparent(worktop.world,true)
  var destination:=tools.food.to_global(tools.meal_spots[index])
  var height:=_lift_height()+.035*j
  var shift:=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
  if j>0:shift.tween_interval(float(j)*.072)
  shift.tween_property(piece,"position:y",height,.10)
  shift.tween_property(piece,"position",Vector3(destination.x,height,destination.z),.20)
  shift.tween_property(piece,"position",destination,.16)
  shift.tween_callback(_seat_ingredient.bind(index))
 timer.tween_interval(.48+.072*(indices.size()-1))
 timer.tween_callback(func():
  _loading_food=false
  _refresh())
 _refresh()

func _seat_ingredient(index: int) -> void:
 if not state.load_food():state.note_addition()
 tools.place_ingredient(index)
 _play(CHOP_SOUND)

func _operate() -> void:
 if not _can_act() or _held>=0 or tools.is_moving() or _pouring() or not state.action():return
 tools.animate_action(state).finished.connect(_refresh)
 _play(WATER_SOUND if method in ["pot","fry","steam"] else CHOP_SOUND)
 _refresh()

func _season(id: String) -> void:
 if not _can_act() or _held>=0 or not _tool_open():return
 if not state.add_spice(id):return
 var jar: Node3D=jars[id]
 var home: Vector3=jar.get_meta("shelf")
 var target:=tools.food.position+Vector3(.08,.79,.13)
 var motion:=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
 spice_tweens[id]=motion
 motion.tween_property(jar,"position:y",target.y,.10)
 motion.tween_property(jar,"position",target,.18)
 motion.parallel().tween_property(jar,"rotation:z",1.65,.19)
 motion.tween_callback(func():_scatter(id,jar))
 motion.tween_property(jar,"rotation:z",0.,.15)
 motion.tween_property(jar,"position",Vector3(home.x,target.y,home.z),.20)
 motion.tween_property(jar,"position",home,.13)
 motion.finished.connect(_refresh)
 _refresh()

func _pouring() -> bool:
 for motion: Tween in spice_tweens.values():
  if motion.is_running():return true
 return false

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
  _return_ingredient()
  _sweeping=false
  return
 state.update(minf(.08,delta))
 tools.update(state)
 _refresh_in-=delta
 if _refresh_in<=0.:
  _refresh_in=.075
  _refresh()

func _refresh() -> void:
 var tool: Dictionary=Rules.TOOLS[method]
 var loaded:=tools.installed.size()
 var total:=tools.ingredients.size()
 var loading_tip:=""
 if state.covered:loading_tip="打开炉门" if method=="oven" else "揭开蒸笼"
 elif state.dipped:loading_tip="提篮沥油"
 elif loaded<total:loading_tip="拖食材入锅"
 view_note.text="%s   %d/%d%s"%[tool["tool"],loaded,total," · "+loading_tip if loading_tip!="" else ""]
 for id in condiment_buttons:
  var b: Button=condiment_buttons[id]
  b.text="%s %d / %d"%[Rules.SPICES[id][0],state.doses[id],state.target_spices[id]]
  b.disabled=_loading_food or not _tool_open()
 load_button.disabled=loaded>=total or _loading_food or not _tool_open()
 use_button.disabled=_loading_food or tools.is_moving() or _pouring() or (not state.loaded and method not in ["steam","oven"])
 use_button.text=tool["action"]
 if state.covered:use_button.text="揭开蒸笼" if method=="steam" else "打开炉门"
 if method=="fry" and state.dipped:use_button.text="提篮沥油"
 plate_button.disabled=loaded<total or _loading_food or not _tool_open()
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
 if not _can_act() or tools.installed.size()<tools.ingredients.size() or not _tool_open():return
 _sweeping=false
 set_process(false)
 if heating:heating.editable=false
 for b in condiment_buttons.values():b.disabled=true
 use_button.disabled=true
 plate_button.disabled=true
 if water_button:water_button.disabled=true
 finished.emit(state.grade())
