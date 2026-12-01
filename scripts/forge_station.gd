extends CanvasLayer

const Rules := preload("res://scripts/forge_progress.gd")
const PAPER := Color("faeed5")
const MUTED := Color("b8c9ba")
const GOLD := Color("efc482")
const RUST := Color("fa9c82")
const DESIGN_SIZE := Vector2(1440,810)
const STAT_KEYS := ["sharp","body","tone","heat","strain"]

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
var cap_picker: OptionButton
var frame_counter: Label
var burst: Label
var _burst_tween: Tween
var _fps_clock := 0.
var _prior_fps: int
var shape_note: Label
var pick: Dictionary = {}
var book_title: Label
var book: Label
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
 var header:=_panel(Vector2(24,23),Vector2(395,90))
 _line(header,"溪谷铸剑工坊",32).autowrap_mode=TextServer.AUTOWRAP_OFF
 _line(header,"点击砧上的剑坯，或点下方的锤击按钮。",16,MUTED).autowrap_mode=TextServer.AUTOWRAP_OFF
 exit_button=_key(screen,"退出工位 · Esc","ForgeExit",leave,Vector2(168,44))
 exit_button.position=Vector2(1248,24)
 _build_fps()

 var left:=_panel(Vector2(24,132),Vector2(307,0))
 left_heading=_line(left,"坯料与锻造记录",24)
 choices=VBoxContainer.new()
 choices.add_theme_constant_override("separation",6)
 left.add_child(choices)
 for key in Rules.STOCK:
  pick[key]=_key(choices,"","ForgePick_"+key,_begin.bind(key),Vector2(0,50))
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
  frame.content_margin_left=10.
  frame.content_margin_right=10.
  frame.content_margin_top=5.
  frame.content_margin_bottom=6.
  tile.add_theme_stylebox_override("panel",frame)
  odds_board.add_child(tile)
  var content:=VBoxContainer.new()
  content.add_theme_constant_override("separation",1)
  tile.add_child(content)
  _line(content,Rules.OUTCOME_NAMES[outcome],15,MUTED)
  odds_labels[outcome]=_line(content,"—",25,Color(Rules.OUTCOME_COLORS[outcome]))
 _build_supplies(left)
 left.add_child(HSeparator.new())
 book_title=_line(left,"",19,GOLD)
 book=_line(left,"",16,MUTED)
 book.custom_minimum_size.y=43.
 shape_note=_line(left,"",16,MUTED)

 var right:=_panel(Vector2(1050,98),Vector2(366,544))
 blade_name=_line(right,"",26)
 element=_line(right,"",18,GOLD)
 price=_line(right,"",32)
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
 lore.custom_minimum_size.y=57
 forecast=_line(right,"",17,GOLD)
 forecast.custom_minimum_size.y=66

 var footer:=_panel(Vector2(332,645),Vector2(776,141))
 var controls:=HBoxContainer.new()
 controls.add_theme_constant_override("separation",7)
 footer.add_child(controls)
 heat_button=_key(controls,"回炉","ForgeHeat",_heat,Vector2(104,42))
 cool_button=_key(controls,"淬火","ForgeCool",_cool,Vector2(119,42))
 hammer_button=_key(controls,"锤击","ForgeSwing",_swing,Vector2(116,42))
 finish_button=_key(controls,"收工出售","ForgeFinish",_finish,Vector2(176,42))
 scrap_button=_key(controls,"回收坯料","ForgeScrap",_scrap,Vector2(145,42))
 action_hint=_line(footer,"",17,MUTED)
 action_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 result=_line(footer,"",18,GOLD)
 result.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 burst=_line(screen,"",40)
 burst.mouse_filter=Control.MOUSE_FILTER_IGNORE
 burst.name="ForgeBurst"
 burst.position=Vector2(510,124)
 burst.size=Vector2(420,62)
 burst.pivot_offset=Vector2(210,31)
 burst.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 burst.add_theme_constant_override("outline_size",10)
 burst.add_theme_color_override("font_outline_color",Color("242930"))
 burst.hide()

func _build_fps() -> void:
 var panel:=_panel(Vector2(928,22),Vector2(306,52))
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",7)
 panel.add_child(row)
 frame_counter=_line(row,"实测 — FPS",15,MUTED)
 frame_counter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 frame_counter.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 cap_picker=_option(row,"ForgeFPS",118)
 for cap in Rules.FPS_CAPS:cap_picker.add_item("上限 %d"%cap,cap)
 cap_picker.item_selected.connect(_set_frame_cap)

func _build_supplies(left: VBoxContainer) -> void:
 supplies=VBoxContainer.new()
 supplies.add_theme_constant_override("separation",4)
 left.add_child(supplies)
 supplies.add_child(HSeparator.new())
 _line(supplies,"农场补给",19)
 var crops:=HBoxContainer.new()
 crops.add_theme_constant_override("separation",5)
 supplies.add_child(crops)
 giant_picker=_option(crops,"ForgeGiantStock",182)
 giant_apply=_key(crops,"融入","ForgeInfuse",_use_supply.bind("giant"),Vector2(52,34))
 giant_note=_line(supplies,"",14,MUTED)
 var meals:=HBoxContainer.new()
 meals.add_theme_constant_override("separation",5)
 supplies.add_child(meals)
 meal_picker=_option(meals,"ForgeMealStock",182)
 meal_apply=_key(meals,"食用","ForgeEat",_use_supply.bind("meal"),Vector2(52,34))
 meal_note=_line(supplies,"",14,MUTED)
 giant_picker.item_selected.connect(func(_index: int):_refresh_supplies(Farm.smithy.draft(Farm)))
 meal_picker.item_selected.connect(func(_index: int):_refresh_supplies(Farm.smithy.draft(Farm)))

func _option(parent: Node,id: String,width: float) -> OptionButton:
 var button:=OptionButton.new()
 button.name=id
 button.custom_minimum_size=Vector2(width,35)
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

func _key(parent: Node,copy: String,id: String,callback: Callable,extent: Vector2) -> Button:
 var button: Button=game.hud.button(parent,copy,callback,"",extent)
 button.name=id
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

func enter() -> bool:
 if active or Farm.paused or game.moon_expedition.active:return false
 var field: Node3D=game.field_control
 if not field.active or not workshop.can_use_from(field.position) or field.riding.busy() or is_instance_valid(field.held) or field._pending.is_valid():return false
 if game.fishing.stage!=game.fishing.Stage.IDLE:return false
 game.hud.close_modals()
 game.hud.toast.hide()
 _prior_pause=Farm.paused
 _prior_hud=game.hud.root.visible
 _prior_field=field.visible
 _prior_weather=game.weather_fx.visible
 _prior_rain_audio=game.weather_fx.rain_audio.stream_paused
 _prior_fps=Engine.max_fps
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
 _fps_clock=1.
 var cap: int=Farm.smithy.state(Farm)["fps"]
 cap_picker.select(Rules.FPS_CAPS.find(cap))
 Engine.max_fps=cap
 set_process(true)
 _refill_supplies()
 _notice("剑坯会保存，回来可以接着锻打。" if not Farm.smithy.draft(Farm).is_empty() else "先从左边选一块坯料。")
 _refresh()
 return true

func leave() -> void:
 if not active or _locked:return
 if not Farm.smithy.draft(Farm).is_empty() and not Farm.save_game():
  _notice("存档暂时写不进去。可重试退出工位。",RUST)
  return
 active=false
 set_process(false)
 Engine.max_fps=_prior_fps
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
 _fps_clock+=delta
 if _fps_clock<.34:return
 _fps_clock=0.
 var visible_cap: int=10 if get_window().mode==Window.MODE_MINIMIZED else Farm.smithy.state(Farm)["fps"]
 if Engine.max_fps!=visible_cap:Engine.max_fps=visible_cap
 frame_counter.text="实测 %d FPS"%Engine.get_frames_per_second()

func _set_frame_cap(index: int) -> void:
 if not active:return
 var data: Dictionary=Farm.smithy.state(Farm)
 var cap: int=cap_picker.get_item_id(index)
 var old: int=data["fps"]
 if old==cap:return
 data["fps"]=cap
 if not Farm.save_game():
  data["fps"]=old
  cap_picker.select(Rules.FPS_CAPS.find(old))
  _notice("帧率设置还未写入存档。",RUST)
  return
 Engine.max_fps=cap
 _fps_clock=1.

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
  picker.add_item("%s%s ×%d"%["巨型" if giant else "",item,count])
  picker.set_item_metadata(index,key)
  if key==current:picker.select(index)
 if picker.item_count==0:
  picker.add_item("仓库暂无巨果" if giant else "仓库暂无对应料理")
  picker.set_item_metadata(0,"")
 if picker.selected<0:picker.select(0)

func _use_supply(kind: String) -> void:
 if not active or _locked:return
 var giant:=kind=="giant"
 var id:=_selected(giant_picker if giant else meal_picker)
 if id=="":return
 if not Farm.smithy.apply_supply(Farm,kind,id):
  _notice("补给未能入炉，请检查库存或重试。",RUST)
  return
 _scrap_pending=false
 var item: String=Farm.PRODUCTS[id]["name"]
 _notice("融入巨型%s，刃面结出新的纹晶。"%item if giant else "%s已食用，加成持续三锤。"%item)
 _refill_supplies()
 _refresh()

func _refresh_supplies(job: Dictionary) -> void:
 var incoming:=_selected(giant_picker)
 var dish:=_selected(meal_picker)
 var infused: String=job.get("giant","")
 var active_dish: String=job.get("meal","")
 giant_picker.disabled=_locked or infused!="" or incoming==""
 meal_picker.disabled=_locked or active_dish!="" or dish==""
 giant_apply.disabled=giant_picker.disabled or not Farm.smithy.can_apply(job,"giant")
 meal_apply.disabled=meal_picker.disabled or not Farm.smithy.can_apply(job,"meal")
 if infused!="":giant_note.text="已融入巨型%s · %s"%[Farm.PRODUCTS[infused]["name"],Rules.GIANTS[infused]["note"]]
 else:giant_note.text=Rules.GIANTS[incoming]["note"] if incoming!="" else "巨果会改变外形，并提高属性。"
 if active_dish!="":
  var count: int=job.get("meal_left",0)
  meal_note.text="%s · 剩 %d 锤"%( [Farm.PRODUCTS[active_dish]["name"],count] )
  if count>0:meal_note.text+="\n"+String(Rules.MEALS[active_dish]["note"])
 else:meal_note.text=String(Rules.MEALS[dish]["note"])+"，持续 3 锤。" if dish!="" else "料理可为接下来的 3 锤加成。"


func handle_key(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo:
  match event.keycode:
   KEY_ESCAPE:leave()
   KEY_F11:game.toggle_fullscreen()
  get_viewport().set_input_as_handled()

func click_bench(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and workshop.hit_test(event.position):
  _swing()
  get_viewport().set_input_as_handled()

func _notice(copy: String,tint: Color=GOLD) -> void:
 result.text=copy
 result.add_theme_color_override("font_color",tint)

func _begin(id: String) -> void:
 if not active or _locked:return
 if not Farm.smithy.begin(Farm,id):
  _notice("坯料尚未备齐，或存档暂时写不进去。",RUST)
  return
 _scrap_pending=false
 _notice("坯料已上砧。左边看下一锤的概率，右边看估价。")
 _refresh()

func _heat() -> void:
 if not active or _locked:return
 _scrap_pending=false
 if Farm.smithy.heat(Farm):_notice("回炉升温。60–76 是最佳火候。")
 _refresh()

func _cool() -> void:
 if not active or _locked:return
 _scrap_pending=false
 var before: int=Farm.smithy.draft(Farm).get("strain",0)
 if Farm.smithy.cool(Farm):
  var after: int=Farm.smithy.draft(Farm)["strain"]
  _notice("淬火完成。应力 %d → %d，火候同时降低。"%[before,after])
 _refresh()

func _swing() -> void:
 if not active or _locked:return
 var job: Dictionary=Farm.smithy.draft(Farm)
 if not Farm.smithy.can_strike(job):return
 _scrap_pending=false
 _locked=true
 _refresh()
 workshop.play_swing(_land_hit.bind(job),_end_swing)

func _land_hit(old: Dictionary) -> String:
 if not Farm.smithy.strike(Farm):return ""
 var job: Dictionary=Farm.smithy.draft(Farm)
 var outcome: String=job["last"]
 workshop.impact(outcome,Engine.max_fps)
 var tint:=Color(Rules.OUTCOME_COLORS[outcome])
 if outcome=="shatter":
  _notice("%s · 碎裂，可回收碎料。"%Farm.smithy.title(job),tint)
 else:
  var gain: int=Farm.smithy.price(job)-Farm.smithy.price(old)
  var worth: String="封印委托" if job["id"]==Rules.STORY_BLANK else "估价 %+d"%gain
  _notice("%s · %s   锋利 %+d   韧性 %+d   共鸣 %+d   %s"%[
   Farm.smithy.title(job),Rules.OUTCOME_NAMES[outcome],int(job["sharp"])-int(old["sharp"]),
   int(job["body"])-int(old["body"]),int(job["tone"])-int(old["tone"]),worth],tint)
 if outcome in ["crit","shatter"]:_show_burst(Rules.OUTCOME_NAMES[outcome]+"  +1",tint)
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
 if active:_refresh()

func _finish() -> void:
 if not active or _locked:return
 var job: Dictionary=Farm.smithy.draft(Farm)
 if not Farm.smithy.finished(job):return
 var story: bool=job["id"]==Rules.STORY_BLANK
 var amount: int=Farm.smithy.price(job)
 var name_copy: String=Farm.smithy.title(job)
 var grade: String=Rules.GRADES[Farm.smithy.grade(job)]
 if not Farm.smithy.settle(Farm):
  _notice("成品还在砧上。存档恢复后可以再结算。",RUST)
  return
 _scrap_pending=false
 if story:
  leave()
  game.hud.town_ui.open("moon")
  game.hud.show_toast("封印剑已铸成 · 月心入口已开放")
  return
 _notice("%s · %s 级 · 已售出 +%d 金币"%[name_copy,grade,amount])
 _refresh()

func _scrap() -> void:
 if not active or _locked:return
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
 book.visible=not working
 left_heading.text="下一锤概率" if working else "坯料与锻造记录"
 var chart: Dictionary=forge.odds(job)
 for outcome in Rules.OUTCOMES:
  odds_labels[outcome].text="%d%%"%int(chart[outcome]) if not chart.is_empty() else "—"
 if working:_refresh_supplies(job)
 var entries := PackedStringArray()
 for key in pick:
  var spec: Dictionary=Rules.STOCK[key]
  var row: Button=pick[key]
  row.visible=key!=Rules.STORY_BLANK or can_story
  row.disabled=_locked or not forge.can_begin(Farm,key)
  var materials: String="" if spec["item"]=="" else " + "+String(Farm.PRODUCTS[spec["item"]]["name"])
  row.text="%s   %s"%[spec["name"],"主线" if key==Rules.STORY_BLANK else "%d 金币%s"%[spec["cost"],materials]]
  row.tooltip_text=spec["lore"]
  if book_data.has(key):
   var record: Dictionary=book_data[key]
   entries.append("%s   %s"%[forge.title(record),Rules.GRADES[int(record["grade"])]])
 book_title.text="已铸成 %d / %d · 金币 %d"%[book_data.size(),Rules.STOCK.size(),Farm.coins]
 book.text="铸成各类刀剑后，记录会保存在这里。" if entries.is_empty() else "\n".join(entries)
 shape_note.visible=working
 if working:
  var hits: int=job["hits"]
  var target: int=3 if hits<3 else (7 if hits<7 else 10)
  shape_note.text="下次轮廓进阶 · +%d"%target if hits<10 else "最终轮廓 · +%d / +%d"%[hits,Rules.MAX_HITS]
 var form_id: int=forge.form(job) if working else 0
 var color: Color=forge.tint(job) if working else Color.WHITE
 workshop.show_blade(job,form_id,color)
 blade_name.text=forge.title(job) if working else "铁砧待命"
 var affinity: String=stock.get("element","")
 var fruit: String=job.get("giant","")
 if fruit!="":affinity+=" / "+String(Rules.GIANTS[fruit]["prefix"])
 element.text="%s  ·  %s 级"%[affinity,Rules.GRADES[forge.grade(job)]] if working else "选坯后显示元素和评级"
 price.text=("封印委托" if story else "估价  %d 金币"%forge.price(job)) if working else "估价  —"
 for key in STAT_KEYS:
  var val: int=int(job.get(key,0))
  var label: Label=stats[key]
  label.text="%s   %s"%[{"sharp":"锋利","body":"韧性","tone":"元素共鸣","heat":"火候","strain":"应力"}[key],str(val) if working else "—"]
  bars[key].value=val
 lore.text=stock["lore"] if working else "麦子、蜂蜜和溪鱼可以改变剑坯的元素和成形方向。"
 _forecast(job,chart,story)
 action_hint.text="至少锤 3 下即可收工。继续锤打可成新形，淬火次数有限。"
 if story:action_hint.text="铸成 B 级即可交给守护者。继续锤打可改变封印剑外形。"
 elif can_story and not working:action_hint.text="主线封印坯已备好。选「守护者的封印坯」开始委托。"
 heat_button.disabled=_locked or not forge.can_heat(job)
 cool_button.disabled=_locked or not forge.can_cool(job)
 cool_button.text="淬火 %d / %d"%[job.get("quenches",0),Rules.QUENCHES]
 hammer_button.disabled=_locked or chart.is_empty()
 finish_button.disabled=_locked or not forge.finished(job)
 finish_button.text="交付封印剑" if story else "收工出售"
 scrap_button.disabled=_locked or not working
 scrap_button.text="确认回收" if _scrap_pending else "回收坯料"
 exit_button.disabled=_locked

func _forecast(job: Dictionary,chart: Dictionary,story: bool) -> void:
 forecast.add_theme_color_override("font_color",GOLD)
 if chart.is_empty():
  forecast.text="碎坯可以回收。" if int(job.get("strain",0))>=100 else "已达到本坯的强化上限。" if not job.is_empty() else "每次落锤强化 +1，同时累积应力。"
  return
 if chart["shatter"]==100:
  forecast.text="下一锤碎裂 100%。"
  if Farm.smithy.can_cool(job):forecast.text+="可先淬火降低应力。"
  elif Farm.smithy.can_heat(job):forecast.text+="可先回炉，再核对概率。"
  elif Farm.smithy.finished(job):forecast.text+="现在仍可收工。"
  forecast.add_theme_color_override("font_color",RUST)
  return
 var label := "steady" if chart["steady"]>0 else ("crit" if chart["crit"]>0 else "chip")
 var forge=Farm.smithy
 var next: Dictionary=forge.preview(job,label)
 forecast.text="%s预计  锋利 %+d  韧性 %+d  共鸣 %+d\n应力 %d → %d"%[
  Rules.OUTCOME_NAMES[label],int(next["sharp"])-int(job["sharp"]),int(next["body"])-int(job["body"]),
  int(next["tone"])-int(job["tone"]),job["strain"],next["strain"]]
 if not story:forecast.text+="  ·  估价 %+d"%int(forge.price(next)-forge.price(job))
