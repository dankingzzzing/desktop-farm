extends CanvasLayer

const Rules := preload("res://scripts/forge_progress.gd")
const Icons := preload("res://scripts/forge_art.gd")
const Goods := preload("res://scripts/cartoon_art.gd")
const PAPER := Color("faeed5")
const MUTED := Color("b8c9ba")
const GOLD := Color("efc482")
const RUST := Color("fa9c82")
const DESIGN_SIZE := Vector2(1440,810)
const STAT_KEYS := ["sharp","body","tone","heat","strain"]
const TOOLS := {"heat":"火炉","quench":"水槽"}
const HOLD_DELAY := .17

var active := false
var game: Node3D
var workshop: Node3D
var screen: Control
var choices: VBoxContainer
var left_heading: Label
var odds_board: GridContainer
var odds_labels: Dictionary = {}
var supplies: VBoxContainer
var giant_picker: OptionButton
var meal_picker: OptionButton
var giant_apply: Button
var meal_apply: Button
var giant_note: Label
var meal_note: Label
var burst: Label
var _burst_tween: Tween
var weapon_preview: TextureRect
var growth: Label
var chain_panel: Control
var chain_title: Label
var chain_count: Label
var chain_bar: ProgressBar
var treatment_panel: Control
var treatment_title: Label
var treatment_symbol: TextureRect
var treatment_readout: Label
var track: Control
var green_band: ColorRect
var quench_bands: Dictionary={}
var needle: ColorRect
var rear_needle: ColorRect
var bellows: Button
var turn_face: Button
var _firing: Dictionary={}
var _pump_key:=false
var _pump_button:=false
var pull: Button
var tags: Dictionary = {}
var shape_note: Label
var pick: Dictionary = {}
var book_title: Label
var book: Label
var book_scroll: ScrollContainer
var blade_name: Label
var element: Label
var price: Label
var lore: Label
var forecast: Label
var stats: Dictionary = {}
var bars: Dictionary = {}
var action_hint: Label
var result: Label
var heat_button: Button
var cool_button: Button
var hammer_button: Button
var finish_button: Button
var scrap_button: Button
var exit_button: Button
var _locked := false
var last_impact_us: int = 0
var _pointer := false
var _on_button := false
var _held_swing := false
var _dragging := false
var _press_origin := Vector2.ZERO
var _press_wait := 0.
var _queued := false
var _treatment := ""
var _treatment_time := 0.
var _treatment_source: Dictionary = {}
var _rainbow_time := 0.
var _scrap_pending := false
var _prior_pause: bool
var _prior_hud: bool
var _prior_field: bool
var _prior_weather: bool
var _prior_rain_audio: bool

func setup(owner: Node3D) -> void:
 game=owner
 workshop=game.world.forge_workshop
 name="ForgeStation"
 layer=29
 screen=Control.new()
 screen.name="ForgeCanvas"
 screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
 screen.theme=game.hud.root.theme
 add_child(screen)
 screen.size=DESIGN_SIZE
 _build()
 get_viewport().size_changed.connect(_fit)
 _fit()
 set_process(false)
 hide()

func _build() -> void:
 var header:=_panel(Vector2(24,23),Vector2(363,76))
 var brand:=HBoxContainer.new()
 brand.add_theme_constant_override("separation",8)
 header.add_child(brand)
 _image(brand,"anvil",47)
 var heading:=VBoxContainer.new()
 brand.add_child(heading)
 _line(heading,"溪谷铸剑工坊",29).autowrap_mode=TextServer.AUTOWRAP_OFF
 _line(heading,"点按落锤 · 长按连锤",15,MUTED).autowrap_mode=TextServer.AUTOWRAP_OFF
 exit_button=_key(screen,"退出工位 · Esc","ForgeExit",leave,Vector2(168,44))
 exit_button.position=Vector2(1248,24)
 _build_chain()

 var left:=_panel(Vector2(24,114),Vector2(288,0))
 left_heading=_line(left,"坯料与锻造记录",24)
 choices=VBoxContainer.new()
 choices.add_theme_constant_override("separation",6)
 left.add_child(choices)
 for key in Rules.STOCK:
  pick[key]=_key(choices,"","ForgePick_"+key,_begin.bind(key),Vector2(0,50))
  pick[key].icon=Icons.icon(key)
  pick[key].alignment=HORIZONTAL_ALIGNMENT_LEFT
 odds_board=GridContainer.new()
 odds_board.name="ForgeOdds"
 odds_board.columns=2
 odds_board.add_theme_constant_override("h_separation",7)
 odds_board.add_theme_constant_override("v_separation",7)
 left.add_child(odds_board)
 for outcome in Rules.OUTCOMES:
  var tile:=PanelContainer.new()
  tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var frame:=_flat(Color("344741"),7)
  frame.content_margin_left=6.
  frame.content_margin_right=6.
  frame.content_margin_top=5.
  frame.content_margin_bottom=6.
  tile.add_theme_stylebox_override("panel",frame)
  odds_board.add_child(tile)
  var result_row:=HBoxContainer.new()
  result_row.add_theme_constant_override("separation",4)
  tile.add_child(result_row)
  _image(result_row,outcome,26)
  var content:=VBoxContainer.new()
  content.add_theme_constant_override("separation",1)
  result_row.add_child(content)
  _line(content,Rules.OUTCOME_NAMES[outcome],15,MUTED).autowrap_mode=TextServer.AUTOWRAP_OFF
  odds_labels[outcome]=_line(content,"—",25,Color(Rules.OUTCOME_COLORS[outcome]))
  odds_labels[outcome].autowrap_mode=TextServer.AUTOWRAP_OFF
 _build_supplies(left)
 left.add_child(HSeparator.new())
 book_title=_line(left,"",19,GOLD)
 book_scroll=ScrollContainer.new()
 book_scroll.custom_minimum_size.y=118.
 book_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 left.add_child(book_scroll)
 book=_line(book_scroll,"",16,MUTED)
 book.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 shape_note=_line(left,"",16,MUTED)

 var right:=_panel(Vector2(1109,104),Vector2(307,0))
 var weapon:=HBoxContainer.new()
 weapon.add_theme_constant_override("separation",7)
 right.add_child(weapon)
 weapon_preview=_image(weapon,"anvil",54)
 weapon_preview.name="ForgeWeaponPreview"
 blade_name=_line(weapon,"",22)
 blade_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 blade_name.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 element=_line(right,"",18,GOLD)
 price=_line(right,"",28)
 growth=_line(right,"",16,MUTED)
 right.add_child(HSeparator.new())
 for i in STAT_KEYS.size():
  var key: String=STAT_KEYS[i]
  stats[key]=_line(right,["锋利","韧性","元素共鸣","火候","应力"][i],16)
  var gauge:=ProgressBar.new()
  gauge.show_percentage=false
  gauge.mouse_filter=Control.MOUSE_FILTER_IGNORE
  gauge.custom_minimum_size=Vector2(0,7)
  gauge.add_theme_stylebox_override("background",_flat(Color("4d574e"),5))
  var tint: Color=[Color("c1c9c3"),Color("a5bd97"),GOLD,Color("d99d67"),Color("d78069")][i]
  gauge.add_theme_stylebox_override("fill",_flat(tint,5))
  if key=="heat":gauge.tooltip_text="60–76 最佳火候，49–85 可稳定锻打。"
  right.add_child(gauge)
  bars[key]=gauge
 lore=_line(right,"",16,MUTED)
 lore.custom_minimum_size.y=46
 forecast=_line(right,"",17,GOLD)
 forecast.custom_minimum_size.y=66

 var footer:=_panel(Vector2(332,645),Vector2(776,141))
 var controls:=HBoxContainer.new()
 controls.add_theme_constant_override("separation",7)
 footer.add_child(controls)
 heat_button=_key(controls,"回炉","ForgeHeat",_heat,Vector2(104,42))
 cool_button=_key(controls,"淬火","ForgeCool",_cool,Vector2(119,42))
 hammer_button=_key(controls,"锤击","ForgeSwing",_swing,Vector2(116,42))
 hammer_button.button_down.connect(_tool_down)
 hammer_button.button_up.connect(func():_on_button=false)
 finish_button=_key(controls,"收工出售","ForgeFinish",_finish,Vector2(176,42))
 scrap_button=_key(controls,"回收坯料","ForgeScrap",_scrap,Vector2(145,42))
 action_hint=_line(footer,"",17,MUTED)
 action_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 result=_line(footer,"",18,GOLD)
 result.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _build_treatment()
 for mode in TOOLS:
  var marker:=_panel(Vector2.ZERO,Vector2(100,35))
  var row:=HBoxContainer.new()
  row.add_theme_constant_override("separation",3)
  marker.add_child(row)
  _image(row,mode,25)
  _line(row,TOOLS[mode],16).autowrap_mode=TextServer.AUTOWRAP_OFF
  marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
  marker.get_parent().mouse_filter=Control.MOUSE_FILTER_IGNORE
  row.mouse_filter=Control.MOUSE_FILTER_IGNORE
  tags[mode]=marker.get_parent()
 burst=_line(screen,"",40)
 burst.mouse_filter=Control.MOUSE_FILTER_IGNORE
 burst.name="ForgeBurst"
 burst.position=Vector2(510,164)
 burst.size=Vector2(420,62)
 burst.pivot_offset=Vector2(210,31)
 burst.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 burst.add_theme_constant_override("outline_size",10)
 burst.add_theme_color_override("font_outline_color",Color("242930"))
 burst.hide()

func _build_chain() -> void:
 var panel:=_panel(Vector2(514,28),Vector2(412,71))
 chain_panel=panel.get_parent()
 chain_panel.name="ForgeFrenzy"
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",7)
 panel.add_child(row)
 _image(row,"crit",27)
 chain_title=_line(row,"连铸蓄力",19)
 chain_title.autowrap_mode=TextServer.AUTOWRAP_OFF
 chain_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 chain_count=_line(row,"",16,GOLD)
 chain_count.autowrap_mode=TextServer.AUTOWRAP_OFF
 chain_bar=ProgressBar.new()
 chain_bar.show_percentage=false
 chain_bar.custom_minimum_size.y=7
 chain_bar.add_theme_stylebox_override("background",_flat(Color("4c594f"),5))
 chain_bar.add_theme_stylebox_override("fill",_flat(Color("b1cb95"),5))
 panel.add_child(chain_bar)

func _build_treatment() -> void:
 var panel:=_panel(Vector2(405,494),Vector2(630,138))
 treatment_panel=panel.get_parent()
 treatment_panel.name="ForgeTempering"
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",7)
 panel.add_child(row)
 treatment_symbol=_image(row,"heat",38)
 treatment_title=_line(row,"",18)
 treatment_title.autowrap_mode=TextServer.AUTOWRAP_OFF
 treatment_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 treatment_title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 bellows=_key(row,"风箱","ForgeBellows",func():pass,Vector2(79,40))
 bellows.button_down.connect(func():_pump_button=true)
 bellows.button_up.connect(func():_pump_button=false)
 turn_face=_key(row,"翻面","ForgeTurnFace",_flip_face,Vector2(80,40))
 pull=_key(row,"取回坯料","ForgePull",_take_out,Vector2(130,40))
 track=Panel.new()
 track.custom_minimum_size.y=24
 track.add_theme_stylebox_override("panel",_flat(Color("1b2822"),5))
 panel.add_child(track)
 green_band=ColorRect.new()
 green_band.color=Color("72976c")
 green_band.mouse_filter=Control.MOUSE_FILTER_IGNORE
 track.add_child(green_band)
 for id in Rules.QUENCH_ORDER:
  var segment:=ColorRect.new()
  segment.color=Color(Rules.QUENCH_PROFILES[id]["color"])
  segment.mouse_filter=Control.MOUSE_FILTER_PASS
  segment.tooltip_text="%s   %.2f–%.2f 秒\n%s"%[
   Rules.QUENCH_PROFILES[id]["label"],Rules.QUENCH_PROFILES[id]["band"].x,
   Rules.QUENCH_PROFILES[id]["band"].y,Rules.QUENCH_PROFILES[id]["hint"]]
  track.add_child(segment)
  quench_bands[id]=segment
 needle=ColorRect.new()
 needle.color=Color("ffe2a7")
 needle.mouse_filter=Control.MOUSE_FILTER_IGNORE
 track.add_child(needle)
 rear_needle=ColorRect.new()
 rear_needle.color=Color("b7dcee")
 rear_needle.mouse_filter=Control.MOUSE_FILTER_IGNORE
 track.add_child(rear_needle)
 treatment_readout=_line(panel,"",16,MUTED)
 treatment_panel.hide()

func _build_supplies(left: VBoxContainer) -> void:
 supplies=VBoxContainer.new()
 supplies.add_theme_constant_override("separation",4)
 left.add_child(supplies)
 supplies.add_child(HSeparator.new())
 _line(supplies,"农场补给",19)
 var crops:=HBoxContainer.new()
 crops.add_theme_constant_override("separation",5)
 supplies.add_child(crops)
 giant_picker=_option(crops,"ForgeGiantStock",161)
 giant_apply=_key(crops,"融入","ForgeInfuse",_use_supply.bind("giant"),Vector2(52,34))
 giant_note=_line(supplies,"",14,MUTED)
 var meals:=HBoxContainer.new()
 meals.add_theme_constant_override("separation",5)
 supplies.add_child(meals)
 meal_picker=_option(meals,"ForgeMealStock",161)
 meal_apply=_key(meals,"食用","ForgeEat",_use_supply.bind("meal"),Vector2(52,34))
 meal_note=_line(supplies,"",14,MUTED)
 giant_picker.item_selected.connect(func(_index: int):_refresh_supplies(Farm.smithy.draft(Farm)))
 meal_picker.item_selected.connect(func(_index: int):_refresh_supplies(Farm.smithy.draft(Farm)))

func _option(parent: Node,id: String,width: float) -> OptionButton:
 var button:=OptionButton.new()
 button.name=id
 button.custom_minimum_size=Vector2(width,35)
 button.fit_to_longest_item=false
 button.clip_text=true
 button.add_theme_constant_override("icon_max_width",21)
 button.add_theme_font_size_override("font_size",15)
 button.add_theme_stylebox_override("normal",_flat(Color("41554a"),6))
 button.add_theme_stylebox_override("hover",_flat(Color("566955"),6))
 button.add_theme_stylebox_override("disabled",_flat(Color("344039"),6))
 button.add_theme_color_override("font_color",PAPER)
 button.add_theme_color_override("font_disabled_color",MUTED)
 var menu:=button.get_popup()
 menu.add_theme_stylebox_override("panel",_flat(Color("283b34"),7))
 menu.add_theme_color_override("font_color",PAPER)
 parent.add_child(button)
 return button

func _flat(fill: Color,corner: int) -> StyleBoxFlat:
 var sheet:=StyleBoxFlat.new()
 sheet.bg_color=fill
 sheet.set_corner_radius_all(corner)
 return sheet

func _panel(at: Vector2,extent: Vector2) -> VBoxContainer:
 var panel:=PanelContainer.new()
 panel.position=at
 panel.size=extent
 panel.custom_minimum_size=extent
 var trim:=_flat(Color("293531f0"),13)
 trim.set_border_width_all(1)
 trim.border_color=Color("a1aa8e")
 trim.content_margin_left=15.
 trim.content_margin_right=15.
 trim.content_margin_top=13.
 trim.content_margin_bottom=13.
 panel.add_theme_stylebox_override("panel",trim)
 screen.add_child(panel)
 var contents:=VBoxContainer.new()
 contents.add_theme_constant_override("separation",7)
 panel.add_child(contents)
 panel.minimum_size_changed.connect(panel.reset_size)
 return contents

func _line(parent: Node,copy: String,point_size: int,tint: Color=PAPER) -> Label:
 var label: Label=game.hud.text(parent,copy,point_size,tint)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 label.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return label

func _image(parent: Node,icon: String,size: float) -> TextureRect:
 var picture:=TextureRect.new()
 picture.texture=Icons.icon(icon)
 picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 picture.custom_minimum_size=Vector2.ONE*size
 picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent.add_child(picture)
 return picture

func _key(parent: Node,copy: String,id: String,callback: Callable,extent: Vector2) -> Button:
 var button: Button=game.hud.button(parent,copy,callback,"",extent)
 button.name=id
 var icons: Dictionary={"ForgeHeat":"heat","ForgeCool":"quench","ForgeBellows":"heat","ForgeTurnFace":"return","ForgeSwing":"hammer","ForgeFinish":"sell",
  "ForgeScrap":"scrap","ForgeExit":"return","ForgePull":"return","ForgeInfuse":"star","ForgeEat":"buff"}
 if icons.has(id):
  button.icon=Icons.icon(icons[id])
  button.add_theme_constant_override("icon_max_width",23)
  button.add_theme_constant_override("h_separation",4)
 button.add_theme_font_size_override("font_size",17)
 var shades: Dictionary={"normal":Color("46564b"),"hover":Color("61705b"),"pressed":Color("788164"),"disabled":Color("374239")}
 for state in shades:
  var frame:=_flat(shades[state],7)
  frame.set_border_width_all(1)
  frame.border_color=Color("697865")
  button.add_theme_stylebox_override(state,frame)
 button.add_theme_color_override("font_color",PAPER)
 button.add_theme_color_override("font_hover_color",PAPER)
 button.add_theme_color_override("font_pressed_color",PAPER)
 button.add_theme_color_override("font_disabled_color",Color("9ca89b"))
 return button

func _fit() -> void:
 var available:=get_viewport().get_visible_rect().size
 var zoom:=minf(available.x/DESIGN_SIZE.x,available.y/DESIGN_SIZE.y)
 screen.position=(available-DESIGN_SIZE*zoom)*.5
 screen.scale=Vector2.ONE*zoom

func enter(from_panorama: bool=false) -> bool:
 if active or game.moon_expedition.active:return false
 var field: Node3D=game.field_control
 if from_panorama:
  if field.active:return false
 elif not field.active or field.airborne or not workshop.can_use_from(field.position) or field.riding.busy() or is_instance_valid(field.held) or field._pending.is_valid():
  return false
 if game.fishing.stage!=game.fishing.Stage.IDLE:return false
 game.hud.close_modals()
 game.hud.toast.hide()
 _prior_pause=Farm.paused
 _prior_hud=game.hud.root.visible
 _prior_field=field.visible
 _prior_weather=game.weather_fx.visible
 _prior_rain_audio=game.weather_fx.rain_audio.stream_paused
 Farm.paused=true
 field.hide()
 game.weather_fx.hide()
 game.weather_fx.rain_audio.stream_paused=true
 game.weather_fx.ripple_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
 game.hud.root.hide()
 active=true
 workshop.focus(true)
 _scrap_pending=false
 show()
 _fit()
 set_process(true)
 _refill_supplies()
 _notice("剑坯会保存，回来可以接着锻打。" if not Farm.smithy.draft(Farm).is_empty() else "先从左边选一块坯料。")
 _refresh()
 if not Farm.smithy.draft(Farm).is_empty():
  workshop.place_workpiece()
  if Farm.smithy.is_frenzy(Farm.smithy.draft(Farm)):workshop.workpiece_prism(true,randf_range(0.,TAU))
 return true

func leave() -> void:
 if not active or _locked:return
 if _treatment!="":
  _take_out()
  return
 if not Farm.smithy.draft(Farm).is_empty() and not Farm.save_game():
  _notice("存档暂时写不进去。可重试退出工位。",RUST)
  return
 active=false
 set_process(false)
 _clear_press()
 _rainbow_time=0.
 last_impact_us=0
 if _burst_tween and _burst_tween.is_valid():_burst_tween.kill()
 burst.hide()
 hide()
 workshop.focus(false)
 game.world.camera.make_current()
 game.field_control.visible=_prior_field
 game.field_control.velocity=Vector2.ZERO
 game.field_control.avatar.reset_feet()
 game.weather_fx.visible=_prior_weather
 game.weather_fx.rain_audio.stream_paused=_prior_rain_audio
 game.hud.root.visible=_prior_hud
 Farm.paused=_prior_pause
 game.hud.refresh()

func _process(delta: float) -> void:
 var forge=Farm.smithy
 var job: Dictionary=forge.draft(Farm)
 _place_tags(job)
 if not get_window().has_focus():
  _clear_press()
  _pump_key=false
  _pump_button=false
  return
 if _treatment!="":_tick_treatment(delta)
 elif _queued and not _locked and not workshop.workpiece_moving():
  _queued=false
  _request_swing()
 if forge.is_frenzy(job):
  job["frenzy"]=maxf(0.,float(job["frenzy"])-delta)
  _chain_status(job)
  if not forge.is_frenzy(job):
   _pointer=false
   _on_button=false
   _queued=false
   _held_swing=true
   _notice("狂热结束 · 查看概率，再按下锤击。")
   _refresh()
 _rainbow_time=maxf(0.,_rainbow_time-delta)
 if _rainbow_time==0. and not forge.is_frenzy(job) and workshop._blade._prism_on:
  workshop.workpiece_prism(false)
 if (_pointer or _on_button) and not _dragging and not _held_swing:
  _press_wait+=delta
  if _press_wait>=HOLD_DELAY:
   _held_swing=true
   _request_swing(false)

func _place_tags(job: Dictionary) -> void:
 for mode in tags:
  var badge: Control=tags[mode]
  badge.visible=_treatment=="" and Farm.smithy.can_strike(job)
  if not badge.visible:continue
  var point: Vector2=(workshop.device_screen(mode)-screen.position)/screen.scale.x
  badge.position=point+Vector2(-badge.size.x*.50,-55.)
  badge.modulate.a=1. if _dragging and Farm.smithy.can_treat(job,mode) else .73

func _selected(picker: OptionButton) -> String:
 if picker.selected<0:return ""
 return String(picker.get_item_metadata(picker.selected))

func _refill_supplies() -> void:
 Farm.lots.reconcile()
 _fill_stock(giant_picker,Rules.GIANTS,true)
 _fill_stock(meal_picker,Rules.MEALS,false)

func _fill_stock(picker: OptionButton,catalog: Dictionary,giant: bool) -> void:
 var current:=_selected(picker)
 picker.clear()
 for key in catalog:
  var count:=0
  if giant:
   for row in Farm.inventory_lots.get(key,[]):
    if row["giant"]:count+=int(row["qty"])
  else:count=int(Farm.inventory.get(key,0))
  if count<=0:continue
  var item: String=Farm.PRODUCTS[key]["name"]
  var index:=picker.item_count
  picker.add_icon_item(Goods.texture(key),"%s%s ×%d"%["巨型" if giant else "",item,count])
  picker.set_item_metadata(index,key)
  if key==current:picker.select(index)
 if picker.item_count==0:
  picker.add_item("仓库暂无巨果" if giant else "仓库暂无对应料理")
  picker.set_item_metadata(0,"")
 if picker.selected<0:picker.select(0)

func _use_supply(kind: String) -> void:
 if _busy():return
 var giant:=kind=="giant"
 var id:=_selected(giant_picker if giant else meal_picker)
 if id=="":return
 if not Farm.smithy.apply_supply(Farm,kind,id):
  _notice("补给未能入炉，请检查库存或重试。",RUST)
  return
 _scrap_pending=false
 var item: String=Farm.PRODUCTS[id]["name"]
 _notice("融入巨型%s · 武器外形已改变。"%item if giant else "%s已食用，加成持续三锤。"%item)
 _refill_supplies()
 _refresh()

func _refresh_supplies(job: Dictionary) -> void:
 var incoming:=_selected(giant_picker)
 var dish:=_selected(meal_picker)
 var infused: String=job.get("giant","")
 var active_dish: String=job.get("meal","")
 giant_picker.disabled=_busy() or infused!="" or incoming==""
 meal_picker.disabled=_busy() or active_dish!="" or dish==""
 giant_apply.disabled=giant_picker.disabled or not Farm.smithy.can_apply(job,"giant")
 meal_apply.disabled=meal_picker.disabled or not Farm.smithy.can_apply(job,"meal")
 if infused!="":giant_note.text="已入炉 · %s"%Farm.PRODUCTS[infused]["name"]
 elif incoming!="":giant_note.text="%s\n%s"%[Rules.GIANTS[incoming]["forms"][1],Rules.GIANTS[incoming]["note"]]
 else:giant_note.text="巨果可锻成锤、枪、匕首或镰刃。"
 if active_dish!="":
  var count: int=job.get("meal_left",0)
  meal_note.text="%s · 剩 %d 锤"%( [Farm.PRODUCTS[active_dish]["name"],count] )
  if count>0:meal_note.text+="\n"+String(Rules.MEALS[active_dish]["note"])
 else:meal_note.text=String(Rules.MEALS[dish]["note"])+"，持续 3 锤。" if dish!="" else "料理可为接下来的 3 锤加成。"


func _busy() -> bool:
 return not active or _locked or _dragging or _treatment!=""

func _clear_press() -> void:
 if _dragging:workshop.place_workpiece()
 _pointer=false
 _on_button=false
 _held_swing=false
 _dragging=false
 _queued=false

func handle_input(event: InputEvent) -> void:
 if event is InputEventKey and _treatment=="heat" and event.keycode==KEY_SPACE:
  _pump_key=event.pressed
  get_viewport().set_input_as_handled()
  return
 if event is InputEventKey and event.pressed and not event.echo:
  match event.keycode:
   KEY_ESCAPE:
    if _dragging:_clear_press()
    else:leave()
   KEY_SPACE:
    if _treatment=="quench":_take_out()
   KEY_E,KEY_ENTER:
    if _treatment!="":_take_out()
   KEY_Q:
    if _treatment=="heat":_flip_face()
   KEY_F11:game.toggle_fullscreen()
  get_viewport().set_input_as_handled()
  return
 if not _pointer:return
 if event is InputEventMouseMotion and not _locked and not _held_swing:
  var limit:=11.*screen.scale.x
  if _dragging or event.position.distance_squared_to(_press_origin)>limit*limit:
   _dragging=true
   workshop.drag_workpiece(event.position)
   get_viewport().set_input_as_handled()
 elif event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
   _clear_press()
   get_viewport().set_input_as_handled()
  elif event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
   _pointer=false
   if _dragging:
    _dragging=false
    var zone: String=workshop.device_at(event.position)
    if zone!="" and Farm.smithy.can_treat(Farm.smithy.draft(Farm),zone):_begin_treatment(zone)
    else:workshop.place_workpiece()
   elif not _held_swing:_request_swing()
   get_viewport().set_input_as_handled()

func click_bench(event: InputEvent) -> void:
 if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT:return
 if _treatment!="":
  if _treatment=="quench" and workshop.device_at(event.position)==_treatment:
   _take_out()
   get_viewport().set_input_as_handled()
  return
 if not Farm.smithy.can_strike(Farm.smithy.draft(Farm)) or not workshop.hit_test(event.position):return
 _pointer=true
 _held_swing=false
 _press_wait=0.
 _press_origin=event.position
 get_viewport().set_input_as_handled()

func _tool_down() -> void:
 _on_button=true
 _held_swing=false
 _press_wait=0.

func _notice(copy: String,tint: Color=GOLD) -> void:
 result.text=copy
 result.add_theme_color_override("font_color",tint)

func _begin(id: String) -> void:
 if _busy():return
 if not Farm.smithy.begin(Farm,id):
  _notice("坯料尚未备齐，或存档暂时写不进去。",RUST)
  return
 _scrap_pending=false
 _notice("点按或长按铁砧。火候不足时，把坯料拖进火炉。")
 _refresh()
 workshop.place_workpiece()

func _heat() -> void:
 _begin_treatment("heat")

func _cool() -> void:
 _begin_treatment("quench")

func _begin_treatment(mode: String) -> void:
 var job: Dictionary=Farm.smithy.draft(Farm)
 if _busy() or not Farm.smithy.can_treat(job,mode):return
 _clear_press()
 _scrap_pending=false
 _rainbow_time=0.
 workshop.workpiece_prism(false)
 _treatment=mode
 _treatment_source=job
 _treatment_time=-1.
 _pump_button=false
 _pump_key=false
 _firing=Farm.smithy.start_firing(job) if mode=="heat" else {}
 bellows.visible=mode=="heat"
 turn_face.visible=mode=="heat"
 rear_needle.visible=mode=="heat"
 treatment_symbol.texture=Icons.icon(mode)
 treatment_title.text="风箱控温" if mode=="heat" else "淬火时机"
 treatment_panel.show()
 workshop.start_treatment(mode)
 _refresh()
 _tick_treatment(0.)

func _tick_treatment(delta: float) -> void:
 if _treatment_time<0. and not workshop.workpiece_moving():_treatment_time=0.
 if _treatment_time>=0.:_treatment_time+=delta
 var seconds:=clampf(_treatment_time,0.,Rules.THERMAL_LIMIT)
 var forge=Farm.smithy
 var heating:=_treatment=="heat"
 if heating and _treatment_time>=0.:forge.fan_fire(_firing,_pump_key or _pump_button,delta)
 var sample: Dictionary
 var tint:=MUTED
 if heating:
  sample=forge.finish_firing(_treatment_source,_firing)["job"]
  var faces: Vector2=_firing["faces"]
  var progress: float=float(_firing["hold"])/Rules.FIRING_HOLD
  var exposed: String="正面" if _firing["exposed"]==0 else "背面"
  treatment_readout.text="%s朝火   正面 %d   背面 %d   均热 %d%%"%[exposed,roundi(faces.x),roundi(faces.y),roundi(progress*100.)]
  _draw_heat_strip(Rules.FIRING_ZONE/100.,faces.x/100.,faces.y/100.)
  if progress>=1.:tint=Color("bde6b0")
  elif maxf(faces.x,faces.y)>Rules.FIRING_ZONE.y:tint=RUST
  workshop.treatment_frame(_treatment,_treatment_time,sample["heat"],float(_firing["pressure"]),faces[int(_firing["exposed"])])
 else:
  var attempt: Dictionary=forge.quench(_treatment_source,seconds)
  sample=attempt["job"]
  var selected: Dictionary=Rules.QUENCH_PROFILES.get(attempt["timing"],{})
  var label: String=selected.get("label","过久" if seconds>Rules.QUENCH_WINDOW.y else "入水")
  treatment_readout.text="%.2f 秒   %s   火候 %d   应力 %d   脆化 %d"%[seconds,label,sample["heat"],sample["strain"],sample["brittle"]]
  _draw_heat_strip(Rules.QUENCH_WINDOW/Rules.THERMAL_LIMIT,seconds/Rules.THERMAL_LIMIT)
  tint=Color(selected["color"]).lightened(.2) if not selected.is_empty() else (RUST if seconds>Rules.QUENCH_WINDOW.y else MUTED)
  workshop.treatment_frame(_treatment,seconds,sample["heat"])
 var chart: Dictionary=forge.odds(sample)
 for outcome in Rules.OUTCOMES:odds_labels[outcome].text="%d%%"%int(chart.get(outcome,0))
 stats["heat"].text="火候   %d"%sample["heat"]
 stats["strain"].text="应力   %d"%sample["strain"]
 bars["heat"].value=sample["heat"]
 bars["strain"].value=sample["strain"]
 treatment_readout.text+="   取回碎裂 %d%%"%chart.get("shatter",0)
 treatment_readout.add_theme_color_override("font_color",tint)
 pull.disabled=_treatment_time<0. or workshop.workpiece_moving()
 turn_face.disabled=pull.disabled
 if not heating and _treatment_time>=Rules.THERMAL_LIMIT:_take_out()

func _draw_heat_strip(band: Vector2,front: float,back: float=-1.) -> void:
 var width:=maxf(0.,track.size.x)
 green_band.position=Vector2(band.x*width,2.)
 green_band.size=Vector2((band.y-band.x)*width,20.)
 green_band.visible=back>=0.
 for id in quench_bands:
  var segment: ColorRect=quench_bands[id]
  segment.visible=back<0.
  if not segment.visible:continue
  var span: Vector2=Rules.QUENCH_PROFILES[id]["band"]/Rules.THERMAL_LIMIT
  segment.position=Vector2(span.x*width,2.)
  segment.size=Vector2((span.y-span.x)*width-1.,20.)
 needle.position=Vector2(clampf(front*width-2.,0.,maxf(0.,width-4.)),0.)
 needle.size=Vector2(4.,24. if back<0. else 11.)
 if back>=0.:
  rear_needle.position=Vector2(clampf(back*width-2.,0.,maxf(0.,width-4.)),13.)
  rear_needle.size=Vector2(4.,11.)

func _flip_face() -> void:
 if _treatment!="heat" or _treatment_time<0. or not workshop.turn_workpiece():return
 _firing["exposed"]=1-int(_firing["exposed"])

func _take_out() -> void:
 if _treatment=="" or _treatment_time<0. or workshop.workpiece_moving():return
 var forge=Farm.smithy
 var heating:=_treatment=="heat"
 var outcome: Dictionary=forge.finish_firing(_treatment_source,_firing) if heating else forge.quench(_treatment_source,minf(_treatment_time,Rules.THERMAL_LIMIT))
 var next: Dictionary=outcome["job"]
 forge.state(Farm)["draft"]=next
 var wording: Dictionary={"early":"取回偏早","late":"停留过久"}
 var timing: String=outcome["timing"]
 if not heating:timing=Rules.QUENCH_PROFILES.get(timing,{}).get("label",wording.get(timing,timing))
 var success: bool=outcome["good"]
 _notice("%s · %s   火候 %d → %d   应力 %d → %d"%["回炉" if heating else "淬火",timing,_treatment_source["heat"],
  next["heat"],_treatment_source["strain"],next["strain"]],GOLD if success else RUST)
 _treatment=""
 _treatment_source={}
 _firing={}
 _pump_key=false
 _pump_button=false
 treatment_panel.hide()
 workshop.stop_treatment()
 workshop.place_workpiece()
 _refresh()

func _swing() -> void:
 if not _held_swing:_request_swing()

func _request_swing(deliberate: bool=true) -> void:
 if not active or _dragging or _treatment!="":return
 if _locked:
  if deliberate:_queued=true
  return
 if workshop.workpiece_moving():
  _queued=true
  return
 var forge=Farm.smithy
 var job: Dictionary=forge.draft(Farm)
 var chart: Dictionary=forge.odds(job)
 if chart.is_empty() or (not deliberate and chart["shatter"]==100):return
 _scrap_pending=false
 _locked=true
 var fast: bool=forge.is_frenzy(job) or forge.frenzy_ready(job)
 _refresh()
 workshop.play_swing(_land_hit.bind(job,fast),_end_swing,fast)

func _land_hit(old: Dictionary,fast: bool) -> String:
 var period: float=workshop.FRENZY_PERIOD if fast else workshop.SWING_PERIOD
 var impact_after:=last_impact_us+roundi(period*1000000.)
 while Time.get_ticks_usec()<impact_after:
  await get_tree().process_frame
 var forge=Farm.smithy
 var had_frenzy: bool=forge.is_frenzy(old)
 last_impact_us=Time.get_ticks_usec()
 if not forge.strike(Farm,fast):return ""
 var job: Dictionary=forge.draft(Farm)
 var outcome: String=job["last"]
 var tint:=Color(Rules.OUTCOME_COLORS[outcome])
 var changed: bool=forge.mutations(job)>forge.mutations(old)
 var started: bool=forge.is_frenzy(job) and not had_frenzy
 workshop.impact(outcome,fast)
 if outcome=="shatter":
  _rainbow_time=0.
  workshop.workpiece_prism(false)
  _notice("%s · 已碎裂，可回收碎料。"%forge.title(job),tint)
  _show_burst("碎裂  +1",tint)
 else:
  var worth: String="封印委托" if job["id"]==Rules.STORY_BLANK else "估价 +%s"%_coins(forge.price(job)-forge.price(old))
  _notice("%s   锋利 %+d   韧性 %+d   共鸣 %+d   %s"%[Rules.OUTCOME_NAMES[outcome],int(job["sharp"])-int(old["sharp"]),
   int(job["body"])-int(old["body"]),int(job["tone"])-int(old["tone"]),worth],tint)
  if outcome=="crit" or started:
   _rainbow_time=.94
   workshop.workpiece_prism(true,randf_range(0.,TAU))
  if started:_show_burst("虹纹狂热 · 继续长按",GOLD)
  elif changed:_show_burst(Rules.MUTATION_NAMES[job["mutation"]]+" 异变",GOLD)
  elif outcome=="crit" and not fast:_show_burst("暴击  +1",tint)
 _refresh()
 return outcome

func _show_burst(copy: String,tint: Color) -> void:
 if _burst_tween and _burst_tween.is_valid():_burst_tween.kill()
 burst.text=copy
 burst.add_theme_color_override("font_color",tint)
 burst.modulate.a=1.
 burst.scale=Vector2.ONE*.84
 burst.show()
 _burst_tween=create_tween()
 _burst_tween.tween_property(burst,"scale",Vector2.ONE,.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
 _burst_tween.tween_interval(.36)
 _burst_tween.tween_property(burst,"modulate:a",0.,.24)
 _burst_tween.tween_callback(burst.hide)

func _end_swing() -> void:
 _locked=false
 if not active:return
 var again:=_queued or ((_pointer or _on_button) and _held_swing)
 _queued=false
 if again:_request_swing(false)
 if not _locked:_refresh()

func _finish() -> void:
 if _busy():return
 var job: Dictionary=Farm.smithy.draft(Farm)
 if not Farm.smithy.finished(job):return
 var story: bool=job["id"]==Rules.STORY_BLANK
 var amount: int=Farm.smithy.price(job)
 var name_copy: String=Farm.smithy.title(job)
 var grade: String=Rules.GRADES[Farm.smithy.grade(job)]
 if not Farm.smithy.settle(Farm):
  _notice("成品还在砧上。存档恢复后可以再结算。",RUST)
  return
 _clear_press()
 _scrap_pending=false
 if story:
  leave()
  game.hud.town_ui.open("moon")
  game.hud.show_toast("封印剑已铸成 · 月心入口已开放")
  return
 _notice("%s · %s 级 · 已售出 +%d 金币"%[name_copy,grade,amount])
 _refresh()

func _scrap() -> void:
 if _busy():return
 var job: Dictionary=Farm.smithy.draft(Farm)
 if job.is_empty():return
 if not _scrap_pending and int(job["strain"])<100:
  _scrap_pending=true
  _notice("再点一次确认回收当前坯料。",RUST)
  _refresh()
  return
 if not Farm.smithy.settle(Farm,true):
  _notice("回收尚未写入存档。请再试。",RUST)
  return
 _clear_press()
 _scrap_pending=false
 _notice("坯料已回收。" if job["id"]==Rules.STORY_BLANK else "回收坯料 +4 金币")
 _refresh()

func _refresh() -> void:
 var forge=Farm.smithy
 var job: Dictionary=forge.draft(Farm)
 var working := not job.is_empty()
 var stock: Dictionary=Rules.STOCK.get(job.get("id",""),{})
 var story: bool=job.get("id","")==Rules.STORY_BLANK
 var book_data: Dictionary=forge.state(Farm)["book"]
 var can_story: bool=forge.story_available(Farm)
 choices.visible=not working
 odds_board.visible=working
 supplies.visible=working
 book_scroll.visible=not working
 left_heading.text=("取回时概率" if _treatment!="" else "下一锤概率") if working else "坯料与锻造记录"
 var chart: Dictionary=forge.odds(job)
 for outcome in Rules.OUTCOMES:
  odds_labels[outcome].text="%d%%"%int(chart[outcome]) if not chart.is_empty() else "—"
 if working:_refresh_supplies(job)
 var entries := PackedStringArray()
 for key in pick:
  var spec: Dictionary=Rules.STOCK[key]
  var row: Button=pick[key]
  row.visible=key!=Rules.STORY_BLANK or can_story
  row.disabled=_busy() or not forge.can_begin(Farm,key)
  var materials: String="" if spec["item"]=="" else " + "+String(Farm.PRODUCTS[spec["item"]]["name"])
  row.text="%s\n%s"%[spec["name"],"主线" if key==Rules.STORY_BLANK else "%d 金币%s"%[spec["cost"],materials]]
  row.tooltip_text=spec["lore"]
 for record in book_data.values():
  entries.append("%s   %s"%[forge.title(record),Rules.GRADES[int(record["grade"])]])
 book_title.text="完成 %d / %d · 金币 %s"%[book_data.size(),Rules.STOCK.size()+Rules.GIANTS.size(),_coins(Farm.coins)]
 book.text="完成的武器会记在这里。" if entries.is_empty() else "\n".join(entries)
 shape_note.visible=working
 if working:
  shape_note.text="下一次异变 · +%d"%forge.next_morph(job) if forge.can_strike(job) else "可回收碎料。"
 var form_id: int=forge.form(job) if working else 0
 var color: Color=forge.tint(job) if working else Color.WHITE
 workshop.show_blade(job,form_id,color)
 if _treatment!="":workshop._rim.hide()
 weapon_preview.texture=Icons.icon(forge.family(job) if working else "anvil")
 blade_name.text=forge.title(job) if working else "铁砧待命"
 var affinity: String=stock.get("element","")
 var fruit: String=job.get("giant","")
 if fruit!="":affinity+=" / "+String(Rules.GIANTS[fruit]["prefix"])
 element.text="%s  ·  %s 级"%[affinity,Rules.GRADES[forge.grade(job)]] if working else "选坯后显示元素和评级"
 price.text=("封印委托" if story else "估价 %s 金币"%_coins(forge.price(job))) if working else "估价 —"
 growth.text=("%d 次异变"%forge.mutations(job) if story else "%d 次异变  ·  估价 ×%.2f"%[forge.mutations(job),forge.multiplier(job)]) if working else ""
 for key in STAT_KEYS:
  var val: int=int(job.get(key,0))
  var label: Label=stats[key]
  label.text="%s   %s"%[{"sharp":"锋利","body":"韧性","tone":"元素共鸣","heat":"火候","strain":"应力"}[key],str(val) if working else "—"]
  bars[key].value=val
 lore.text=Rules.GIANTS[fruit]["lore"] if fruit!="" and not story else (stock["lore"] if working else "麦子、蜂蜜和溪鱼会改变坯料的元素。")
 _forecast(job,chart,story)
 if _treatment!="":forecast.text="火候和应力按取回时的状态结算。"
 _chain_status(job)
 action_hint.text="点按或长按铁砧落锤 · 拖动坯料回炉或淬火"
 if _treatment=="heat":action_hint.text="长按空格或风箱加热 · Q 翻面 · 双针进绿区后按 E 取回"
 elif _treatment=="quench":action_hint.text="按空格取回   青色柔韧 · 绿色均衡 · 橙色硬锋"
 elif int(job.get("quench_left",0))>0:
  var profile: Dictionary=Rules.QUENCH_PROFILES.get(job.get("quench",""),{})
  if not profile.is_empty():action_hint.text="%s · 下 %d 锤生效   %s"%[profile["label"],job["quench_left"],profile["hint"]]
 elif story:action_hint.text="铸成 B 级即可交付。拖动坯料可以调整火候和应力。"
 elif can_story and not working:action_hint.text="主线封印坯已备好。选「守护者的封印坯」开始委托。"
 heat_button.disabled=_busy() or not forge.can_treat(job,"heat")
 cool_button.disabled=_busy() or not forge.can_treat(job,"quench")
 hammer_button.disabled=chart.is_empty() or _treatment!=""
 finish_button.disabled=_busy() or not forge.finished(job)
 finish_button.text="交付封印剑" if story else "收工出售"
 scrap_button.disabled=_busy() or not working
 scrap_button.text="确认回收" if _scrap_pending else "回收坯料"
 exit_button.disabled=_locked

func _chain_status(job: Dictionary) -> void:
 var forge=Farm.smithy
 chain_panel.visible=forge.can_strike(job)
 if not chain_panel.visible:return
 var remaining: float=job["frenzy"]
 var fill:=chain_bar.get_theme_stylebox("fill") as StyleBoxFlat
 var tone:=Color("ecb179") if remaining>0. else (GOLD if forge.frenzy_ready(job) else Color("b1cb95"))
 if fill.bg_color!=tone:fill.bg_color=tone
 if remaining>0.:
  chain_title.text="虹纹狂热 · 每秒最多 4 锤"
  chain_count.text="%.1f 秒"%remaining
  chain_bar.value=100.*remaining/Rules.FRENZY_SECONDS
 elif forge.frenzy_ready(job):
  chain_title.text="虹纹就绪 · 下一锤点燃"
  chain_count.text="碎裂 0%"
  chain_bar.value=100.
 else:
  chain_title.text="连铸蓄力 · 暴击加 2"
  chain_count.text="%d / %d"%[job["charge"],Rules.FRENZY_CHARGE]
  chain_bar.value=100.*int(job["charge"])/Rules.FRENZY_CHARGE

func _forecast(job: Dictionary,chart: Dictionary,story: bool) -> void:
 forecast.add_theme_color_override("font_color",GOLD)
 if chart.is_empty():
  forecast.text="碎坯可以回收。" if int(job.get("strain",0))>=100 else "每次落锤强化 +1，同时累积应力。"
  return
 if chart["shatter"]==100:
  forecast.text="下一锤碎裂 100%。"
  forecast.text+="可先调整火候、降低应力，或收工。"
  forecast.add_theme_color_override("font_color",RUST)
  return
 var label := "steady" if chart["steady"]>0 else ("crit" if chart["crit"]>0 else "chip")
 var forge=Farm.smithy
 var next: Dictionary=forge.preview(job,label)
 forecast.text="%s预估 · 应力 %d → %d\n脆化 %d"%[Rules.OUTCOME_NAMES[label],job["strain"],next["strain"],job["brittle"]]
 if not story:forecast.text+="   估价 +%s"%_coins(forge.price(next)-forge.price(job))

func _coins(value: int) -> String:
 return str(value) if value<1000000 else "%.2f 万"%(float(value)/10000.)
