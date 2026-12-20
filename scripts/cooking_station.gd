extends VBoxContainer

signal finished(marks: Dictionary)
signal speed_changed(slow: bool)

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
var prepared: Dictionary={}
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
var heat_level: Label
var view_note: Label
var taste_button: Button
var _tasting:=false
var practice:=false
var speed_button: Button
var slow_practice:=false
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
 if practice and recipe=="hodgepodge":_practice_flavor()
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
 view.draw.connect(_draw_scales)
 station_row.add_child(view)
 worktop=Worktop.new()
 worktop.decorate_counter=false
 view.add_child(worktop)
 worktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 worktop.camera.keep_aspect=Camera3D.KEEP_WIDTH
 worktop.camera.size=9.26
 # A deep mortar hides flat portions behind the near rim at the general stove angle.
 if method=="mortar":worktop.camera.look_at_from_position(Vector3(0,7.35,2.08),Vector3(0,.24,.12))
 tools=Tools.new(worktop,method,recipe,contents.keys(),false,prepared)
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
 taste_button=hud.button(view,"尝味 · T",_taste,"",Vector2(118,38))
 taste_button.name="CookingTaste"
 taste_button.tooltip_text="切换尝味与火候提示，不会暂停烹调。"
 taste_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
 taste_button.offset_left=-134.
 taste_button.offset_right=-16.
 taste_button.offset_top=11.
 taste_button.offset_bottom=49.
 taste_button.add_theme_font_size_override("font_size",17)
 if practice and state.mode!="mix":
  speed_button=hud.button(view,"慢练 · L",_toggle_speed,"",Vector2(126,38))
  speed_button.name="CookingPracticeSpeed"
  speed_button.tooltip_text="切换半速和常速。读秒按实际等待时间显示。"
  speed_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
  speed_button.offset_left=-268.
  speed_button.offset_right=-142.
  speed_button.offset_top=11.
  speed_button.offset_bottom=49.
  speed_button.add_theme_font_size_override("font_size",17)
  _speed_caption()
 _controls(controls)
 hud.text(controls,"调味 · 已加 / 建议",17,Color("3e5c42"))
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

# Unlisted dessert experiments get a sweet base if this vessel has sugar.
# Real recipes and their score targets always stay under the original rules.
func _practice_flavor() -> void:
 if not state.target_spices.has("sugar"):return
 var fruit:=0
 var savory:=0
 for key in contents:
  if key in ["strawberry","honey","starberry","milk_tea_tree","bread_tree"]:fruit+=int(contents[key])
  if key in ["beef","pork","chicken_meat","rabbit_meat","duck_meat","fish","truffle","tomato","cabbage"]:savory+=int(contents[key])
 if fruit==0 or savory>0:return
 for key in state.target_spices:state.target_spices[key]=0
 state.target_spices["sugar"]=0 if contents.has("honey") else (1 if fruit>=2 else 2)

func taste() -> String:
 var excess:=""
 var shortfall:=""
 for id in state.doses:
  var delta:=int(state.doses[id])-int(state.target_spices[id])
  var label: String=Rules.SPICES[id][0]
  if delta>0 and excess.is_empty():excess="%s多了 %d 份"%[label,delta]
  if delta<0 and shortfall.is_empty():
   if id=="scallion" and state.completion()<.30:shortfall="熟度三成后再撒葱花"
   elif id=="oil" and state.completion()>.33:shortfall="下次趁早淋油"
   else:shortfall="再加 %d 份%s"%[-delta,label]
 if not excess.is_empty():return excess+(" · "+shortfall if not shortfall.is_empty() else "")
 if not shortfall.is_empty():return shortfall
 if state.timing_losses>0:return "份量合适 · 留意葱花和油的时机"
 if int(state.target_spices.get("sugar",0))>0 or (contents.has("honey") and state.target_spices.get("salt",0)==0):return "甜味合适 · 保留原料的清香"
 if int(state.target_spices.get("vinegar",0))>0:return "酸味清亮 · 咸淡正好"
 return "咸淡正好 · 不必再调味"

func _taste() -> void:
 if not _can_act() or _held>=0:return
 _tasting=not _tasting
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
  b.tooltip_text="按 %d · "%(index+1)+("下料前或刚下料时用油" if id=="oil" else ("熟度三成后加葱花" if id=="scallion" else "每次加一份%s"%spec[0]))
  condiment_buttons[id]=b
  index+=1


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
  heating.value_changed.connect(func(value: float):
   if Farm.paused:
    heating.set_value_no_signal(state.power*100.)
    return
   state.power=value*.01
   heat_level.text="%d%%"%roundi(value))
  heat_row.add_child(heating)
  heat_level=hud.text(heat_row,"0%",16)
  heat_level.custom_minimum_size.x=48
  heat_level.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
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
 readout=hud.text(parent,"",16,Color("3e5c42"))
 readout.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 readout.custom_minimum_size.y=50
 egg_note=hud.text(parent,"",15,Color("816039"))
 egg_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 egg_note.visible=not tools.eggs.is_empty()

func can_remix() -> bool:
 return practice and _can_act() and _held<0 and not _sweeping and not tools.is_moving() and not _pouring()

# Keep the original simulation and all its timings. Only the seasoning target
# depends on the revised mix; previous doses still count when you taste it.
func add_practice_food(items: Dictionary,key: String) -> void:
 if not practice:return
 contents=items
 recipe=key
 state.recipe=key
 state.target_spices=Rules.new(method,recipe,contents).target_spices
 if key=="hodgepodge":_practice_flavor()
 tools.append_practice_food(contents.keys(),key)
 _refresh()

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
 tools.place_ingredient(index,state.cooked,state.moves,state.scorch)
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

func _toggle_speed() -> void:
 if not practice or not speed_button or not _can_act():return
 slow_practice=not slow_practice
 speed_changed.emit(slow_practice)
 _speed_caption()
 _refresh()

func _speed_caption() -> void:
 speed_button.text="恢复 1× · L" if slow_practice else "慢练 · L"

func _speed() -> float:
 return .5 if practice and slow_practice and state.mode!="mix" else 1.

func _process(delta: float) -> void:
 if Farm.paused or not get_window().has_focus():
  if Farm.paused:view_note.text="已暂停 · 按 P 继续"
  _return_ingredient()
  _sweeping=false
  if sizzle.playing:sizzle.stop()
  return
 state.update(minf(.08,delta)*_speed())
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
 view_note.text="食材  %d/%d   ·   %s"%[loaded,total,_cue()]
 if speed_button:speed_button.disabled=not _can_act()
 taste_button.disabled=not _can_act()
 taste_button.text="看步骤 · T" if _tasting else "尝味 · T"
 if _tasting and is_processing():view_note.text="尝味  ·  "+taste()
 view.queue_redraw()
 var number:=0
 for id in condiment_buttons:
  var b: Button=condiment_buttons[id]
  number+=1
  var dose: int=state.doses[id]
  var goal: int=state.target_spices[id]
  b.text="%d  %s %d/%d"%[number,Rules.SPICES[id][0],dose,goal]
  var ink:=Color("9f472b") if dose>goal else Color("527958") if dose==goal else Color("344638")
  if b.get_theme_color("font_color")!=ink:b.add_theme_color_override("font_color",ink)
  b.disabled=dose>=6 or _loading_food or not _tool_open()
 load_button.disabled=loaded>=total or _loading_food or not _tool_open()
 use_button.disabled=_loading_food or tools.is_moving() or _pouring() or (not state.loaded and method not in ["steam","oven"])
 use_button.text=tool["action"]
 if state.covered:use_button.text="揭开蒸笼" if method=="steam" else "打开炉门"
 if method=="fry" and state.dipped:use_button.text="提篮沥油"
 plate_button.disabled=loaded<total or _loading_food or not _tool_open()
 if water_button:water_button.disabled=state.water>.86
 var advice:="用量合适"
 var missing:=PackedStringArray()
 var extra:=PackedStringArray()
 for id in state.doses:
  if state.doses[id]<state.target_spices[id]:missing.append(Rules.SPICES[id][0])
  elif state.doses[id]>state.target_spices[id]:extra.append(Rules.SPICES[id][0])
 if not missing.is_empty():advice="待加 "+ "、".join(missing)
 elif not extra.is_empty():advice="偏多 "+ "、".join(extra)
 var detail:="熟度绿区 %d%%–%d%%"%[roundi(Rules.TARGET.x*100.),roundi(Rules.TARGET.y*100.)]
 if state.mode in ["steam","pot"]:detail="水位 %d%%"%roundi(state.water*100.)
 if method=="fry" and not state.dipped and state.cooked.x>.50:detail="沥油 %d%%"%mini(100,roundi(state.drain/1.15*100.))
 if state.mode=="mix":detail="可以盛出了" if state.completion()>=1. else ("捣至细腻" if method=="mortar" else "拌至均匀")
 if state.mode in ["wok","pot"]:
  var motion:="翻炒" if state.mode=="wok" else "搅动"
  var count:="%s %d/%d 次"%[motion,state.moves,state.stir_goal()]
  detail=count if state.mode=="wok" else detail+" · "+count
 if state.scorch>.24:detail="焦色加深 · 留意火候"
 readout.text=detail+"\n"+advice
 var egg_status:="拖整蛋到锅内敲开"
 for index in tools.eggs:
  var egg=tools.eggs[index]
  if not egg.cracked:continue
  egg_status=egg.caption() if tools.installed.has(index) else "蛋壳分开 · 蛋液入锅"
  break
 egg_note.text=egg_status

func _cue() -> String:
 var missing:=tools.installed.size()<tools.ingredients.size()
 var ready:=state.completion()>=Rules.TARGET.x
 if not is_processing():return "已离火 · 本次成绩已记下"
 if Farm.paused:return "已暂停 · 按 P 继续"
 if _loading_food:return "下料中，等食材落稳"
 if _held>=0:return "移到厨具中央，再松手" if _tool_open() else "先把厨具打开"
 if missing and state.covered:return "打开炉门再放食材" if method=="oven" else "揭盖再放食材"
 if missing and state.dipped:return "先提起炸篮，再放入剩余食材"
 if missing and state.loaded:return "趁早下齐食材，别让后下的夹生"
 if state.mode in ["pot","steam"] and state.water<.18:return "水位已低 · 按 W 补水"
 if state.mode=="fry" and not state.dipped and ready:
  return "沥油完成，可以摆盘" if state.drain>=1.15 else "提篮沥油，等油滴落"
 if state.mode=="mix":
  if missing:return "把食材放进石臼" if method=="mortar" else "先把食材放进碗里"
  if state.completion()>=1.:return "细度刚好，可以盛出" if method=="mortar" else "拌匀了，可以盛出"
  return "按空格捣细 · 还差 %d 下"%maxi(1,6-state.moves) if method=="mortar" else "沿碗边划动，或按空格搅拌"
 if ready:
  if state.covered:return "开门出炉" if method=="oven" else "揭盖出笼"
  if state.dipped:return "提篮沥油"
  return "已过最佳熟度，尽快出锅" if maxf(state.cooked.x,state.cooked.y)>Rules.TARGET.y else "熟度刚好，可以出锅"
 if state.mode=="pan":
  var face:="正面" if state.side==0 else "反面"
  var other:="反面" if state.side==0 else "正面"
  if state.cooked[state.side]>Rules.TARGET.y:return face+"过火 · 立即按空格翻面"
  if state.cooked[state.side]>=Rules.TARGET.x:return face+"煎好了 · 按空格翻面"
  if state.cooked[1-state.side]>Rules.TARGET.y:return other+"过火 · "+face+"煎熟就出锅"
 var power_range:=state.heat_range()
 var setting:=roundi(state.power*100.)
 var target:="建议炉火 %d–%d%%"%[power_range.x,power_range.y]
 if state.temperature>state.band.y:
  return "降温中 · 保持炉火" if setting>=power_range.x and setting<=power_range.y else "偏热 · "+target
 if state.temperature<state.band.x:
  return "升温中 · 保持炉火" if setting>=power_range.x and setting<=power_range.y else "预热 · "+target
 if missing:
  if setting>power_range.y:return "即将过热 · "+target
  if int(state.doses.get("oil",0))<int(state.target_spices.get("oil",0)):return "锅热了，先加油再下料"
  return "温度正好，拖入食材或按 A 下料"
 match state.mode:
  "pan":return ("正面" if state.side==0 else "反面")+"朝下，到了绿区再翻面或出锅"
  "steam":return "保持蒸汽，熟度到绿区再揭盖" if state.covered else "盖上蒸笼，留住蒸汽"
  "oven":return "保持炉温，熟度到绿区再开门" if state.covered else "关上炉门，开始烘烤"
  "fry":return "炸到金黄再提篮" if state.dipped else "放下炸篮，开始油炸"
  "wok","pot":
   if state.clock-state.last_move>2.1:return "按空格翻炒，别让菜贴底" if state.mode=="wok" else "按空格搅动，别让汤粘底"
   if state.completion()>=.30 and int(state.doses.get("scallion",0))<int(state.target_spices.get("scallion",0)):return "这时可以撒葱花了"
   return "趁热翻炒，留意熟度" if state.mode=="wok" else "保持轻沸，间歇搅动"
 return ""

# The lower counter is a live set of scales, not a weighted score prediction.
# Face B must not mask the progress of face A on the pan and griddle.
func _draw_scales() -> void:
 var y:=view.size.y-36.
 var center:=Vector2(44.,y)
 var background:=Color("263f37f6")
 view.draw_line(center,Vector2(view.size.x-44.,y),background,55.)
 for x in [44.,view.size.x-44.]:view.draw_circle(Vector2(x,y),27.5,background,true,-1.,true)
 var slots:=3 if state.mode=="pan" else 2
 var width:=(view.size.x-54.)/slots
 if state.mode=="mix":
  var goal:=6 if method=="mortar" else 5
  _scale(0,width,"捣压" if method=="mortar" else "搅拌","%d / %d 次"%[state.moves,goal],minf(1.,float(state.moves)/goal),Vector2(.999,1.))
  _scale(1,width,"细度" if method=="mortar" else "均匀度","%d%%"%roundi(state.completion()*100.),state.completion(),Vector2(.999,1.))
  return
 _scale(0,width,"温度","%d    目标 %d–%d"%[roundi(state.temperature),state.band.x,state.band.y],(state.temperature-20.)/85.,(state.band-Vector2.ONE*20.)/85.)
 for i in slots-1:
  var face:="熟度"
  if state.mode=="pan":face=("正面" if i==0 else "反面")+(" · 朝下" if state.side==i else "")
  _scale(i+1,width,face,_reading(i),state.cooked[i]/1.6,Rules.TARGET/1.6)

func _reading(i: int) -> String:
 var value:="%d%%"%roundi(state.cooked[i]*100.)
 if state.cooked[i]>Rules.TARGET.y:return "过火  "+value
 if not is_processing() or Farm.paused or i!=state.side:return value
 var eta:=state.time_to_edge()/_speed()
 if eta<0. or eta>60.:return value
 var label:="约 %.1f 秒达标" if state.cooked[i]<Rules.TARGET.x else "还剩 %.1f 秒"
 return label%eta+"  "+value

func _scale(index: int,width: float,caption: String,reading: String,fraction: float,zone: Vector2) -> void:
 var x:=44.+index*width
 var y:=view.size.y-36.
 var span:=width-34.
 var font:=get_theme_default_font()
 var tint:=Color("ffc876") if fraction<zone.x else Color("a2e7af") if fraction<=zone.y else Color("ff9c7a")
 view.draw_string(font,Vector2(x,y-1.),caption,HORIZONTAL_ALIGNMENT_LEFT,span,16,Color("fff1d5"))
 view.draw_string(font,Vector2(x,y-1.),reading,HORIZONTAL_ALIGNMENT_RIGHT,span,16,tint)
 var left:=Vector2(x,y+12.)
 var head:=left+Vector2.RIGHT*span*fraction
 view.draw_line(left,left+Vector2.RIGHT*span,Color("607669"),6.)
 view.draw_line(left,head,tint,4.)
 if zone.y-zone.x>.01:
  view.draw_line(left+Vector2.RIGHT*span*zone.x,left+Vector2.RIGHT*span*zone.y,Color("8fc79c"),9.)
 view.draw_circle(head,6.,Color("203931"),true,-1.,true)
 view.draw_circle(head,4.,Color("fffae5"),true,-1.,true)

func handle_key(event: InputEventKey) -> void:
 if not _can_act() or _held>=0:return
 match event.keycode:
  KEY_LEFT,KEY_RIGHT:
   if heating and heating.editable:
    heating.value+=(-1. if event.keycode==KEY_LEFT else 1.)*(1. if event.shift_pressed else 5.)
  KEY_A:_load_food()
  KEY_T:_taste()
  KEY_L:_toggle_speed()
  KEY_SPACE:_operate()
  KEY_W:
   if water_button:_water()
  KEY_ENTER,KEY_KP_ENTER:_finish()
  KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
   var index:=event.keycode-KEY_1
   var order: Array=Rules.TOOLS[method]["spices"]
   if index<order.size():_season(order[index])

func _finish() -> void:
 if not _can_act() or tools.installed.size()<tools.ingredients.size() or not _tool_open() or _held>=0:return
 _sweeping=false
 sizzle.stop()
 set_process(false)
 _refresh()
 if heating:heating.editable=false
 for b in condiment_buttons.values():b.disabled=true
 use_button.disabled=true
 plate_button.disabled=true
 if water_button:water_button.disabled=true
 finished.emit(state.grade())
