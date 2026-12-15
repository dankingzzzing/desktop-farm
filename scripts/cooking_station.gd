extends VBoxContainer

signal finished(marks: Dictionary)

const Rules := preload("res://scripts/cooking_methods.gd")
const Tools := preload("res://scripts/cooking_tools.gd")
const Worktop := preload("res://scripts/cooking_worktop.gd")
const Craft := preload("res://scripts/craft_icons.gd")
const CHOP_SOUND := preload("res://assets/audio/plant_soft.wav")
const WATER_SOUND := preload("res://assets/audio/water_soft.wav")
const SIZZLE_SOUND := preload("res://assets/audio/kitchen_sizzle.ogg")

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
var egg_note: Label
var progress: ProgressBar
var view_note: Label
var condiment_buttons: Dictionary={}
var jars: Dictionary={}
var spice_tweens: Dictionary={}
var audio: AudioStreamPlayer
var sizzle: AudioStreamPlayer
var _loading_food := false
var _held := -1
var _sweeping := false
var _distance := 0.
var _refresh_in := 0.

func _ready() -> void:
 add_theme_constant_override("separation",7)
 state=Rules.new(method,recipe,contents)
 var station_row:=HBoxContainer.new()
 station_row.add_theme_constant_override("separation",14)
 add_child(station_row)
 view=Control.new()
 view.name="CookingModelView"
 view.custom_minimum_size=Vector2(868,490)
 view.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 view.clip_contents=true
 view.mouse_filter=Control.MOUSE_FILTER_STOP
 view.gui_input.connect(_use_model)
 station_row.add_child(view)
 worktop=Worktop.new()
 worktop.decorate_counter=false
 view.add_child(worktop)
 worktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 worktop.camera.keep_aspect=Camera3D.KEEP_WIDTH
 worktop.camera.size=9.26
 tools=Tools.new(worktop,method,recipe,contents.keys())
 var sidebar:=hud.panel(station_row,Vector2(254,0)) as PanelContainer
 var controls:=VBoxContainer.new()
 controls.add_theme_constant_override("separation",7)
 sidebar.add_child(controls)
 var tool_title:=HBoxContainer.new()
 controls.add_child(tool_title)
 Craft.picture(tool_title,Craft.cookware(method),34)
 hud.text(tool_title,"拌制与操作" if state.mode=="mix" else "火候与操作",19)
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
 _controls(controls)
 hud.text(controls,"调味",17,hud.GREEN)
 _condiments(controls)
 var space:=Control.new()
 space.size_flags_vertical=Control.SIZE_EXPAND_FILL
 controls.add_child(space)
 plate_button=hud.button(controls,"盛出摆盘" if state.mode=="mix" else "出锅摆盘",_finish,"",Vector2(226,44))
 plate_button.name="CookingServeDish"
 plate_button.icon=Craft.cookware("mix")
 plate_button.add_theme_constant_override("icon_max_width",24)
 audio=AudioStreamPlayer.new()
 audio.volume_db=-10.
 add_child(audio)
 sizzle=AudioStreamPlayer.new()
 var looping:=SIZZLE_SOUND.duplicate() as AudioStreamOggVorbis
 looping.loop=true
 sizzle.stream=looping
 add_child(sizzle)
 _refresh()

func _condiments(parent: VBoxContainer) -> void:
 var shelf_origin:=Vector3(2.66,.21,-1.66) if method=="oven" else Vector3(.04,.21,-1.67)
 var spacing:=.66 if method=="oven" else 1.67
 var shelf:=worktop.board(shelf_origin,Vector2(3.48 if method=="oven" else 7.8,1.04))
 shelf.name="SeasoningShelf"
 var row:=GridContainer.new()
 row.columns=2
 row.add_theme_constant_override("h_separation",5)
 row.add_theme_constant_override("v_separation",5)
 parent.add_child(row)
 var index:=0
 for key in state.doses:
  var id: String=key
  var spec: Array=Rules.SPICES[id]
  var at:=shelf_origin+Vector3((index-2)*spacing,.081,-.02)
  jars[id]=worktop.oil_bottle(at) if id=="oil" else worktop.season_jar(at,Color(spec[1]))
  jars[id].set_meta("shelf",at)
  var b: Button=hud.button(row,"",_season.bind(id),"",Vector2(111,37))
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  b.icon=Craft.spice(id,spec[1])
  b.add_theme_constant_override("icon_max_width",23)
  b.add_theme_constant_override("h_separation",3)
  b.add_theme_font_size_override("font_size",15)
  b.name="CookingSpice_"+id
  b.tooltip_text="下料前或刚下料时用油" if id=="oil" else ("接近出锅时加葱花" if id=="scallion" else "每次加一份%s"%spec[0])
  condiment_buttons[id]=b
  index+=1
 var hint: Label=hud.text(parent,"已加 / 建议份量",14,hud.MUTED)
 hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func _controls(parent: VBoxContainer) -> void:
 if state.mode!="mix":
  var heat_row:=HBoxContainer.new()
  parent.add_child(heat_row)
  hud.text(heat_row,"炉火",16)
  heating=HSlider.new()
  heating.name="CookingFlame"
  heating.custom_minimum_size=Vector2(150,32)
  heating.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  heating.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  heating.max_value=100.
  heating.step=1.
  heating.scrollable=false
  heating.tooltip_text="拖动调节炉火，温度会逐渐变化。"
  heating.value_changed.connect(func(value: float):state.power=value*.01)
  heat_row.add_child(heating)
 var actions:=HBoxContainer.new()
 actions.add_theme_constant_override("separation",5)
 parent.add_child(actions)
 load_button=hud.button(actions,"全部下料",_load_food,"",Vector2(104,39))
 load_button.name="CookingLoadIngredients"
 use_button=hud.button(actions,"",_operate,"",Vector2(117,39))
 use_button.name="CookingOperateTool"
 use_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 if state.mode in ["steam","pot"]:
  water_button=hud.button(parent,"补水" if state.mode=="steam" else "补汤",_water,"water",Vector2(55,35))
  water_button.name="CookingRefillWater"
 readout=hud.text(parent,"",15,hud.GREEN)
 readout.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 progress=ProgressBar.new()
 progress.name="CookingDoneness"
 progress.max_value=1.25
 progress.step=0.
 progress.show_percentage=false
 progress.custom_minimum_size.y=11
 progress.tooltip_text="熟度接近目标刻度即可出锅。"
 var track:=StyleBoxFlat.new()
 track.bg_color=Color("dfd9c8")
 track.set_corner_radius_all(5)
 progress.add_theme_stylebox_override("background",track)
 var fill:=track.duplicate() as StyleBoxFlat
 fill.bg_color=Color("8aa47a")
 progress.add_theme_stylebox_override("fill",fill)
 parent.add_child(progress)
 egg_note=hud.text(parent,"",15,Color("816039"))
 egg_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 egg_note.visible=not tools.eggs.is_empty()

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
  if worktop.screen(tools.active_spot()).distance_to(event.position)<(45. if state.mode in ["steam","fry","oven"] else 78.):
   _operate()
   _sweeping=state.mode in ["wok","pot","mix"] and method!="mortar" and state.loaded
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
 var latest:=0.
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
  var crack_time:=0.
  if tools.eggs.has(index):
   crack_time=.22
   shift.tween_callback(_crack_egg.bind(index))
   shift.tween_interval(crack_time)
  shift.tween_property(piece,"position",destination,.16)
  shift.tween_callback(_seat_ingredient.bind(index))
  latest=maxf(latest,.48+.072*j+crack_time)
 var timer:=create_tween()
 timer.tween_interval(latest)
 timer.tween_callback(func():
  _loading_food=false
  _refresh())
 _refresh()

func _crack_egg(index: int) -> void:
 tools.eggs[index].crack()
 _play(CHOP_SOUND,1.63)

func _seat_ingredient(index: int) -> void:
 if not state.load_food():state.note_addition()
 tools.place_ingredient(index,state.cooked,state.moves)
 _play(WATER_SOUND if tools.eggs.has(index) else CHOP_SOUND)

func _operate() -> void:
 if not _can_act() or _held>=0 or tools.is_moving() or _pouring() or not state.action():return
 tools.animate_action(state).finished.connect(_refresh)
 _play(WATER_SOUND if state.mode in ["pot","fry","steam"] else CHOP_SOUND)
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
 if id=="oil":
  _pour_stream(from)
  return
 for i in 9:
  var flake:=worktop.orb(worktop.world,from,Vector3(.033,.026,.031),tint)
  var at:=tools.food.position+Tools.portion_position(i,9,.18+.039*i)+Vector3.UP*.10
  var fall:=create_tween()
  fall.tween_property(flake,"position",at,.22+.01*i).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
  fall.tween_interval(.45)
  fall.tween_callback(flake.queue_free)
 _play(CHOP_SOUND)

func _pour_stream(from: Vector3) -> void:
 var target:=tools.food.position+Vector3.UP*.025
 var oil:=Color("edbd62")
 for i in 8:
  var drop:=worktop.orb(worktop.world,from,Vector3(.034,.094,.034),oil,.20)
  var fall:=create_tween()
  fall.tween_interval(i*.035)
  fall.tween_property(drop,"position",target+Vector3(.04*sin(i*1.4),0.,.04*cos(i*2.1)),.19).set_trans(Tween.TRANS_QUAD)
  if i==0:fall.tween_callback(tools.pour_oil.bind(int(state.doses["oil"])))
  fall.tween_callback(drop.queue_free)
 _play(WATER_SOUND)

func _water() -> void:
 if not _can_act() or not state.replenish():return
 _play(WATER_SOUND)
 _refresh()

func _play(sound: AudioStream,pitch: float=1.) -> void:
 if Farm.muted:return
 audio.pitch_scale=pitch
 audio.stream=sound
 audio.play()

func _process(delta: float) -> void:
 if Farm.paused or not get_window().has_focus():
  _return_ingredient()
  _sweeping=false
  if sizzle.playing:sizzle.stop()
  return
 state.update(minf(.08,delta))
 tools.update(state,delta)
 var noise:=tools.sizzle_strength(state)
 if noise>.06 and not Farm.muted:
  sizzle.volume_db=lerpf(-35.,-14.,noise)
  if not sizzle.playing:sizzle.play()
 elif sizzle.playing:sizzle.stop()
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
 elif loaded<total:loading_tip="拖食材入臼" if method=="mortar" else "拖食材到厨具上"
 view_note.text="食材  %d/%d%s"%[loaded,total," · "+loading_tip if loading_tip!="" else ""]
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
 if state.mode!="mix":parts.append("火候 %d  ·  目标 %d–%d"%[roundi(state.temperature),int(band.x),int(band.y)])
 if state.mode=="pan":parts.append("正面 %d%%  /  反面 %d%%"%[roundi(state.cooked.x*100.),roundi(state.cooked.y*100.)])
 elif method=="mortar":parts.append("细度 %d%%"%roundi(state.completion()*100.))
 elif state.mode=="mix":parts.append("拌匀 %d%%"%roundi(state.completion()*100.))
 else:parts.append("熟度 %d%%"%roundi(state.completion()*100.))
 if state.mode in ["steam","pot"]:parts.append("水位 %d%%"%roundi(state.water*100.))
 if method=="fry" and not state.dipped and state.cooked.x>.50:parts.append("沥油 %d%%"%mini(100,roundi(state.drain/1.15*100.)))
 if method=="mortar":parts.append("捣压 %d 次"%state.moves)
 elif state.mode in ["wok","pot","mix"]:parts.append("翻拌 %d 次"%state.moves)
 if state.scorch>.24:parts.append("焦色开始加深")
 readout.text="\n".join(parts)
 progress.value=state.completion()
 var egg_status:="拖整蛋到锅内敲开"
 for index in tools.eggs:
  var egg=tools.eggs[index]
  if not egg.cracked:continue
  egg_status=egg.caption() if tools.installed.has(index) else "蛋壳分开 · 蛋液入锅"
  break
 egg_note.text=egg_status

func _finish() -> void:
 if not _can_act() or tools.installed.size()<tools.ingredients.size() or not _tool_open():return
 _sweeping=false
 sizzle.stop()
 set_process(false)
 if heating:heating.editable=false
 for b in condiment_buttons.values():b.disabled=true
 use_button.disabled=true
 plate_button.disabled=true
 if water_button:water_button.disabled=true
 finished.emit(state.grade())
