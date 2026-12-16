extends CanvasLayer

const Rules := preload("res://scripts/forge_progress.gd")
const Icons := preload("res://scripts/forge_art.gd")
const Craft := preload("res://scripts/craft_icons.gd")
const Goods := preload("res://scripts/cartoon_art.gd")
const Ledger := preload("res://scripts/forge_ledger.gd")
const Rhythm := preload("res://scripts/forge_rhythm.gd")
const PAPER := Color("faeed5")
const MUTED := Color("b8c9ba")
const GOLD := Color("efc482")
const RUST := Color("fa9c82")
const DESIGN_SIZE := Vector2(1440,810)
const HOLD_DELAY := .17
const ROOM_VIEWS := ["工坊全景","备料台","陈列架"]
const Paper := preload("res://scripts/ui_motion.gd")

var active := false
var game: Node3D
var workshop: Node3D
var screen: Control
var choices: VBoxContainer
var choice_scroll: ScrollContainer
var weapon_filter: OptionButton
var guild_ledger: Ledger
var guild_button: Button
var tour_button: Button
var room_strip: Control
var room_tabs: Array[Button]=[]
var _tour_view:=-1
var _restore_supplies:=false
var ready_filter: Button
var stock_count: Label
var stock_hint: Label
var reset_stock: Button
var work_title: Label
var work_count: Label
var work_strip: HBoxContainer
var morph_progress: ProgressBar
var stock_panel: Control
var supply_panel: Control
var supply_toggle: Button
var bench_panel: Control
var bench_actions: HBoxContainer
var odds_board: GridContainer
var odds_labels: Dictionary = {}
var odds_bars: Dictionary = {}
var rhythm: Rhythm
var treatment_note: Label
var supplies: VBoxContainer
var giant_picker: OptionButton
var meal_picker: OptionButton
var giant_apply: Button
var meal_apply: Button
var giant_note: Label
var meal_note: Label
var burst: Label
var _burst_tween: Tween
var chain_panel: Control
var chain_title: Label
var chain_count: Label
var chain_bar: ProgressBar
var _rainbow_fill: StyleBoxTexture
var exam_clock: Label
var treatment_panel: Control
var bellows: Button
var turn_face: Button
var _firing: Dictionary={}
var _pump_key:=false
var _pump_button:=false
var pull: Button
var shape_note: Label
var material_note: Label
var attribute_note: Label
var pick: Dictionary = {}
var book_title: Label
var book: VBoxContainer
var book_scroll: ScrollContainer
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
var _scrap_pending := false
var _prior_pause: bool
var _prior_hud: bool
var _prior_field: bool
var _prior_weather: bool
var _prior_rain_audio: bool

func setup(host: Node3D) -> void:
 game=host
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
 var header:=_panel(Vector2(24,22),Vector2(320,0))
 var brand:=HBoxContainer.new()
 brand.add_theme_constant_override("separation",8)
 header.add_child(brand)
 _image(brand,"anvil",35)
 var heading:=VBoxContainer.new()
 brand.add_child(heading)
 _line(heading,"溪谷铸剑工坊",24).autowrap_mode=TextServer.AUTOWRAP_OFF
 exam_clock=_line(heading,"",16,GOLD)
 exam_clock.hide()
 exit_button=_key(screen,"退出工位 · Esc","ForgeExit",leave,Vector2(174,50))
 exit_button.position=Vector2(1242,24)
 guild_button=_key(screen,"工匠公会","ForgeOpenGuild",_open_guild,Vector2(142,50))
 guild_button.position=Vector2(1090,24)
 _build_chain()
 _build_room_controls()

 var left:=_panel(Vector2(24,116),Vector2(320,0))
 stock_panel=left.get_parent()
 stock_panel.name="ForgeStock"
 var title_row:=HBoxContainer.new()
 left.add_child(title_row)
 _line(title_row,"选择坯料",22).size_flags_horizontal=Control.SIZE_EXPAND_FILL
 stock_count=_line(title_row,"",18,GOLD)
 stock_count.autowrap_mode=TextServer.AUTOWRAP_OFF
 stock_count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 var filters:=HBoxContainer.new()
 filters.add_theme_constant_override("separation",8)
 left.add_child(filters)
 weapon_filter=_option(filters,"ForgeWeaponFilter",144.)
 weapon_filter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 weapon_filter.custom_minimum_size.y=43
 weapon_filter.add_item("全部造型")
 weapon_filter.set_item_metadata(0,"")
 for kind in Rules.Guild.TYPES:
  weapon_filter.add_icon_item(Craft.kind(kind,27),Rules.Guild.TYPES[kind])
  weapon_filter.set_item_metadata(weapon_filter.item_count-1,kind)
 weapon_filter.item_selected.connect(func(_i: int):choice_scroll.scroll_vertical=0;_refresh())
 ready_filter=_key(filters,"只看可选","ForgeAvailableOnly",_filter_stock,Vector2(117,43))
 ready_filter.toggle_mode=true
 ready_filter.tooltip_text="只列出当前金币和材料都够的坯料"
 choice_scroll=ScrollContainer.new()
 choice_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 choice_scroll.follow_focus=true
 left.add_child(choice_scroll)
 choices=VBoxContainer.new()
 choices.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 choices.add_theme_constant_override("separation",6)
 choice_scroll.add_child(choices)
 for key in Rules.STOCK:
  var choice:=_key(choices,"","ForgePick_"+key,_begin.bind(key),Vector2(0,72))
  pick[key]=choice
  _stock_card(choice,key)
 stock_hint=_line(choices,"",18,MUTED)
 reset_stock=_key(choices,"显示全部坯料","ForgeResetFilter",_reset_stock,Vector2(0,47))
 left.add_child(HSeparator.new())
 book_title=_line(left,"",19,GOLD)
 book_scroll=ScrollContainer.new()
 book_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 left.add_child(book_scroll)
 book=VBoxContainer.new()
 book.add_theme_constant_override("separation",4)
 book.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 book_scroll.add_child(book)

 supply_toggle=_key(screen,"工件与补给","ForgeSupplies",_toggle_supplies,Vector2(174,43))
 supply_toggle.position=Vector2(24,118)
 supply_toggle.toggle_mode=true
 var materials:=_panel(Vector2(24,171),Vector2(308,0))
 supply_panel=materials.get_parent()
 material_note=_line(materials,"",17,GOLD)
 attribute_note=_line(materials,"",15,MUTED)
 shape_note=_line(materials,"",15,MUTED)
 _build_supplies(materials)
 supply_panel.hide()

 var footer:=_panel(Vector2(348,673),Vector2(744,0))
 bench_panel=footer.get_parent()
 bench_panel.resized.connect(func():bench_panel.position.y=DESIGN_SIZE.y-bench_panel.size.y-18.)
 work_strip=HBoxContainer.new()
 footer.add_child(work_strip)
 work_title=_line(work_strip,"",19,PAPER)
 work_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 work_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 work_title.max_lines_visible=1
 work_count=_line(work_strip,"",18,GOLD)
 work_count.autowrap_mode=TextServer.AUTOWRAP_OFF
 work_strip.add_theme_constant_override("separation",12)
 morph_progress=ProgressBar.new()
 morph_progress.name="ForgeEvolution"
 morph_progress.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 morph_progress.custom_minimum_size=Vector2(105,8)
 morph_progress.show_percentage=false
 morph_progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
 morph_progress.add_theme_stylebox_override("background",_flat(Color("132322"),4))
 morph_progress.add_theme_stylebox_override("fill",_flat(GOLD,4))
 work_strip.add_child(morph_progress)
 _build_odds(footer)
 bench_actions=HBoxContainer.new()
 bench_actions.alignment=BoxContainer.ALIGNMENT_CENTER
 bench_actions.add_theme_constant_override("separation",7)
 footer.add_child(bench_actions)
 heat_button=_key(bench_actions,"回炉","ForgeHeat",_heat,Vector2(92,40))
 cool_button=_key(bench_actions,"淬火","ForgeCool",_cool,Vector2(92,40))
 hammer_button=_key(bench_actions,"锤击","ForgeSwing",_swing,Vector2(110,40))
 hammer_button.button_down.connect(_tool_down)
 hammer_button.button_up.connect(func():_on_button=false)
 finish_button=_key(bench_actions,"收工结算","ForgeFinish",_finish,Vector2(158,40))
 scrap_button=_key(bench_actions,"回收坯料","ForgeScrap",_scrap,Vector2(132,40))
 action_hint=_line(footer,"",18,MUTED)
 action_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 result=_line(footer,"",18,GOLD)
 result.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _build_treatment()
 burst=_line(screen,"",36)
 burst.mouse_filter=Control.MOUSE_FILTER_IGNORE
 burst.name="ForgeBurst"
 burst.position=Vector2(510,335)
 burst.size=Vector2(420,54)
 burst.pivot_offset=Vector2(210,27)
 burst.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 burst.add_theme_constant_override("outline_size",8)
 burst.add_theme_color_override("font_outline_color",Color("242930"))
 burst.hide()
 guild_ledger=Ledger.new()
 screen.add_child(guild_ledger)
 guild_ledger.setup(self)
 guild_ledger.visibility_changed.connect(func():
  if active and not guild_ledger.visible:workshop.frame_workbench()
 )

func _build_room_controls() -> void:
 tour_button=_key(screen,"环顾工坊 · I","ForgeTour",_show_room.bind(0),Vector2(171,50))
 tour_button.position=Vector2(909,24)
 tour_button.tooltip_text="不消耗材料，随时回到当前工件"
 var box:=_panel(Vector2(328,715),Vector2(784,0))
 room_strip=box.get_parent()
 room_strip.name="ForgeRoomControls"
 room_strip.resized.connect(func():room_strip.position.y=DESIGN_SIZE.y-room_strip.size.y-16.)
 var row:=HBoxContainer.new()
 row.alignment=BoxContainer.ALIGNMENT_CENTER
 row.add_theme_constant_override("separation",9)
 box.add_child(row)
 var hint:=_line(row,"←  视角  →",17,MUTED)
 hint.autowrap_mode=TextServer.AUTOWRAP_OFF
 hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 for i in ROOM_VIEWS.size():
  var tab:=_key(row,ROOM_VIEWS[i],"ForgeRoom%d"%i,_show_room.bind(i),Vector2(136,46))
  tab.toggle_mode=true
  room_tabs.append(tab)
 var back:=_key(row,"回到工位 · Esc","ForgeRoomBack",_show_room.bind(-1),Vector2(190,46))
 back.tooltip_text="返回原工位 · I 或 Esc"
 room_strip.hide()

func _can_tour() -> bool:
 return active and not guild_ledger.visible and not _locked and not _pointer and not _queued and not _on_button and not _dragging and _treatment.is_empty() and not workshop.workpiece_moving() and not Farm.smithy.is_frenzy(Farm.smithy.draft(Farm))

# The room uses the original farm, not a copy. Only the camera and HUD change.
func _show_room(index: int) -> void:
 if not active or index< -1 or index>=ROOM_VIEWS.size():return
 var was_inside:=_tour_view>=0
 if not was_inside and (index<0 or not _can_tour()):return
 if not was_inside:
  _restore_supplies=supply_panel.visible
  _close_supplies()
  _clear_press()
  burst.hide()
  bench_panel.hide()
  stock_panel.hide()
  supply_toggle.hide()
  guild_button.hide()
  exit_button.hide()
  tour_button.hide()
  room_strip.show()
  Paper.paper(room_strip)
 _tour_view=index
 if index>=0:
  for i in room_tabs.size():room_tabs[i].set_pressed_no_signal(i==index)
  workshop.frame_interior(index)
  return
 room_strip.hide()
 guild_button.show()
 exit_button.show()
 tour_button.show()
 workshop.frame_workbench()
 _refresh()
 if _restore_supplies and supply_toggle.visible:
  supply_toggle.set_pressed_no_signal(true)
  _toggle_supplies()
 _restore_supplies=false

func _toggle_supplies() -> void:
 supply_panel.visible=supply_toggle.button_pressed
 if supply_panel.visible:Paper.paper(supply_panel)

func _filter_stock() -> void:
 choice_scroll.scroll_vertical=0
 _refresh()

func _reset_stock() -> void:
 weapon_filter.select(0)
 ready_filter.set_pressed_no_signal(false)
 _filter_stock()

func _stock_card(button: Button,id: String) -> void:
 var art:=TextureRect.new()
 art.name="Sketch"
 art.texture=Craft.weapon(id)
 art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 art.mouse_filter=Control.MOUSE_FILTER_IGNORE
 art.position=Vector2(9,10)
 art.size=Vector2(51,51)
 button.add_child(art)
 for i in 2:
  var line:=_line(button,"",20 if i==0 else 17)
  line.name="Title" if i==0 else "Cost"
  line.autowrap_mode=TextServer.AUTOWRAP_OFF
  line.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
  line.anchor_right=1.
  line.offset_left=67.
  line.offset_right=-6.
  line.offset_top=6. if i==0 else 37.
  line.offset_bottom=36. if i==0 else 63.
  line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

func _build_odds(parent: VBoxContainer) -> void:
 odds_board=GridContainer.new()
 odds_board.name="ForgeOdds"
 odds_board.columns=4
 odds_board.add_theme_constant_override("h_separation",7)
 parent.add_child(odds_board)
 for outcome in Rules.OUTCOMES:
  var tile:=PanelContainer.new()
  tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var frame:=_flat(Color("344741"),7)
  frame.content_margin_left=12.
  frame.content_margin_right=12.
  frame.content_margin_top=5.
  frame.content_margin_bottom=6.
  tile.add_theme_stylebox_override("panel",frame)
  odds_board.add_child(tile)
  var stack:=VBoxContainer.new()
  stack.add_theme_constant_override("separation",3)
  tile.add_child(stack)
  var result_row:=HBoxContainer.new()
  result_row.alignment=BoxContainer.ALIGNMENT_CENTER
  result_row.add_theme_constant_override("separation",7)
  stack.add_child(result_row)
  _image(result_row,outcome,21)
  _line(result_row,Rules.OUTCOME_NAMES[outcome],17,MUTED).autowrap_mode=TextServer.AUTOWRAP_OFF
  odds_labels[outcome]=_line(result_row,"—",20,Color(Rules.OUTCOME_COLORS[outcome]))
  odds_labels[outcome].autowrap_mode=TextServer.AUTOWRAP_OFF
  var meter:=ProgressBar.new()
  meter.name="ForgeOdds_"+outcome
  meter.show_percentage=false
  meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
  meter.custom_minimum_size.y=4.
  meter.add_theme_stylebox_override("background",_flat(Color("1d302a"),2))
  meter.add_theme_stylebox_override("fill",_flat(Color(Rules.OUTCOME_COLORS[outcome]),2))
  stack.add_child(meter)
  odds_bars[outcome]=meter

func _build_chain() -> void:
 var panel:=_panel(Vector2(386,24),Vector2(455,78))
 chain_panel=panel.get_parent()
 chain_panel.name="ForgeFrenzy"
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",7)
 panel.add_child(row)
 _image(row,"crit",29)
 chain_title=_line(row,"虹纹狂热",19)
 chain_title.autowrap_mode=TextServer.AUTOWRAP_OFF
 chain_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 chain_count=_line(row,"",22,GOLD)
 chain_count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 chain_count.autowrap_mode=TextServer.AUTOWRAP_OFF
 chain_bar=ProgressBar.new()
 chain_bar.show_percentage=false
 chain_bar.custom_minimum_size.y=13
 chain_bar.add_theme_stylebox_override("background",_flat(Color("4c594f"),5))
 var colors:=Gradient.new()
 colors.offsets=PackedFloat32Array([0.,.22,.46,.73,1.])
 colors.colors=PackedColorArray([Color("fcaa97"),Color("f7d080"),Color("b7de85"),Color("7dd9dd"),Color("cfa4ff")])
 var lights:=GradientTexture2D.new()
 lights.gradient=colors
 lights.width=250
 lights.height=16
 lights.fill_to=Vector2(1.,0.)
 _rainbow_fill=StyleBoxTexture.new()
 _rainbow_fill.texture=lights
 panel.add_child(chain_bar)
 chain_bar.add_theme_stylebox_override("fill",_rainbow_fill)

func _build_treatment() -> void:
 var panel:=_panel(Vector2(500,721),Vector2.ZERO)
 treatment_panel=panel.get_parent()
 treatment_panel.name="ForgeTempering"
 treatment_note=_line(panel,"",17,PAPER)
 treatment_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 rhythm=Rhythm.new()
 panel.add_child(rhythm)
 treatment_panel.resized.connect(func():
  treatment_panel.position.x=(DESIGN_SIZE.x-treatment_panel.size.x)*.5
  treatment_panel.position.y=DESIGN_SIZE.y-treatment_panel.size.y-24.
 )
 var row:=HBoxContainer.new()
 row.alignment=BoxContainer.ALIGNMENT_CENTER
 row.add_theme_constant_override("separation",7)
 panel.add_child(row)
 bellows=_key(row,"鼓风 · 空格","ForgeBellows",func():pass,Vector2(135,40))
 bellows.button_down.connect(func():_pump_button=true)
 bellows.button_up.connect(func():_pump_button=false)
 turn_face=_key(row,"翻面 · Q","ForgeTurnFace",_flip_face,Vector2(114,40))
 pull=_key(row,"取回 · E","ForgePull",_take_out,Vector2(110,40))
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
 button.add_theme_font_size_override("font_size",17)
 for state in ["normal","hover","disabled","pressed"]:
  var shade:=_flat(Color("41554a") if state=="normal" else Color("55695a"),7)
  shade.content_margin_left=9.
  shade.content_margin_right=8.
  button.add_theme_stylebox_override(state,shade)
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
 var trim:=_flat(Color("203331f6"),13)
 trim.set_border_width_all(1)
 trim.border_color=Color("ad9468")
 trim.shadow_color=Color("16181252")
 trim.shadow_size=7
 trim.shadow_offset=Vector2(0,3)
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
 button.set_meta("fixed_hit_area",true)
 var icons: Dictionary={"ForgeHeat":"heat","ForgeCool":"quench","ForgeBellows":"heat","ForgeTurnFace":"return","ForgeSwing":"hammer","ForgeFinish":"sell",
  "ForgeScrap":"scrap","ForgeExit":"return","ForgePull":"return","ForgeInfuse":"star","ForgeEat":"buff"}
 if icons.has(id):
  button.icon=Icons.icon(icons[id])
  button.add_theme_constant_override("icon_max_width",23)
  button.add_theme_constant_override("h_separation",4)
 button.add_theme_font_size_override("font_size",18)
 var accent:=id in ["ForgeSwing","ForgeRoomBack","ForgeDeliverContract"]
 var shades: Dictionary={"normal":Color("38514b"),"hover":Color("4d6960"),"pressed":Color("6e5739"),"disabled":Color("2b403e")}
 if accent:
  shades.merge({"normal":Color("f1c588"),"hover":Color("ffe1a5"),"pressed":Color("dcb078")},true)
 for state in shades:
  var frame:=_flat(shades[state],7)
  frame.set_border_width_all(1)
  frame.border_color=GOLD if state=="pressed" else Color("657863")
  if id.begins_with("ForgePick_"):
   frame.border_color=Color("52655e") if state=="disabled" else GOLD
   frame.border_width_left=1 if state=="disabled" else 4
  button.add_theme_stylebox_override(state,frame)
 var ink:=Color("35291e") if accent else PAPER
 for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
  button.add_theme_color_override(state,ink)
 button.add_theme_stylebox_override("hover_pressed",button.get_theme_stylebox("pressed"))
 button.add_theme_color_override("font_disabled_color",Color("aebdb1"))
 return button

func _fit() -> void:
 var available:=get_viewport().get_visible_rect().size
 var zoom:=minf(available.x/DESIGN_SIZE.x,available.y/DESIGN_SIZE.y)
 screen.position=(available-DESIGN_SIZE*zoom)*.5
 screen.scale=Vector2.ONE*zoom
 if zoom>0.:
  guild_ledger.position=-screen.position/zoom
  guild_ledger.size=available/zoom

func enter(from_panorama: bool=false) -> bool:
 if active or game.moon_expedition.active:return false
 var field: Node3D=game.field_control
 if from_panorama:
  if field.active:return false
 elif not field.active or field.airborne or not workshop.can_use_from(field.position) or field.riding.busy() or is_instance_valid(field.held) or field._pending.is_valid():
  return false
 if game.fishing.stage!=game.fishing.Stage.IDLE:return false
 field.resource_work.cancel()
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
 _close_supplies()
 weapon_filter.select(0)
 ready_filter.set_pressed_no_signal(false)
 choice_scroll.scroll_vertical=0
 show()
 _fit()
 set_process(true)
 _refill_supplies()
 _notice("剑坯会保存，回来可以接着锻打。" if not Farm.smithy.draft(Farm).is_empty() else "从左侧选坯，或按 I 环顾工坊。")
 _refresh()
 if not Farm.smithy.draft(Farm).is_empty():
  workshop.place_workpiece()
  if Farm.smithy.is_frenzy(Farm.smithy.draft(Farm)):workshop.workpiece_prism(true,randf_range(0.,TAU))
 return true

func leave() -> void:
 if not active or _locked:return
 if _tour_view>=0:_show_room(-1)
 guild_ledger.hide()
 if _treatment!="":
  _take_out()
  return
 if not Farm.smithy.draft(Farm).is_empty() and not Farm.save_game():
  _notice("存档暂时写不进去。可重试退出工位。",RUST)
  return
 var job: Dictionary=Farm.smithy.draft(Farm)
 if not job.is_empty():job["frenzy"]=0.
 active=false
 set_process(false)
 _clear_press()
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
 var remaining: float=forge.guild.exam_left(Farm)
 var exam: Dictionary=forge.guild.data(Farm)["contract"]
 exam_clock.visible=not exam.is_empty() and int(exam["exam"])>=0
 if exam_clock.visible:
  exam_clock.text="考核余时 %d 秒"%ceili(remaining) if remaining>0. else "考核时间已到"
  exam_clock.add_theme_color_override("font_color",RUST if remaining<10. else GOLD)
 if forge.is_frenzy(job):
  job["frenzy"]=maxf(0.,float(job["frenzy"])-delta)
  _chain_status(job)
  if not forge.is_frenzy(job):
   _pointer=false
   _on_button=false
   _queued=false
   _held_swing=true
   _notice("虹纹消退 · 下一锤恢复常规概率。")
   _refresh()
 if guild_ledger.visible:
  if guild_ledger.exam_open and remaining<=0.:guild_ledger.refresh()
  return
 if _tour_view>=0:return
 tour_button.disabled=not _can_tour()
 odds_board.visible=_on_anvil(job)
 workshop.hold_tongs(_dragging or _treatment!="")
 if not get_window().has_focus():
  _clear_press()
  _pump_key=false
  _pump_button=false
  return
 if _treatment!="":_tick_treatment(delta)
 elif _queued and not _locked and not workshop.workpiece_moving():
  _queued=false
  _request_swing()
 if not forge.is_frenzy(job) and workshop._blade._prism_on:
  workshop.workpiece_prism(false)
 if (_pointer or _on_button) and not _dragging and not _held_swing and not _tap_only(job):
  _press_wait+=delta
  if _press_wait>=HOLD_DELAY:
   _held_swing=true
   _request_swing(false)

func _close_supplies() -> void:
 supply_toggle.set_pressed_no_signal(false)
 supply_panel.hide()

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
 return _tour_view>=0 or not active or _locked or _dragging or _treatment!=""

func _clear_press() -> void:
 if _dragging:
  workshop.set_drop_hover("")
  workshop.place_workpiece()
 _pointer=false
 _on_button=false
 _held_swing=false
 _dragging=false
 _queued=false

func handle_input(event: InputEvent) -> void:
 if guild_ledger.visible:
  if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
   guild_ledger.hide()
   get_viewport().set_input_as_handled()
  return
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_I:
  _show_room(-1 if _tour_view>=0 else 0)
  get_viewport().set_input_as_handled()
  return
 if _tour_view>=0:
  if event is InputEventKey and event.pressed and not event.echo:
   match event.keycode:
    KEY_LEFT:_show_room(posmod(_tour_view-1,ROOM_VIEWS.size()))
    KEY_RIGHT:_show_room(posmod(_tour_view+1,ROOM_VIEWS.size()))
    KEY_ESCAPE:_show_room(-1)
    KEY_F11:game.toggle_fullscreen()
   get_viewport().set_input_as_handled()
  return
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
   if not _dragging:_close_supplies()
   _dragging=true
   workshop.drag_workpiece(event.position)
   var job: Dictionary=Farm.smithy.draft(Farm)
   var target: String=workshop.device_at(event.position)
   var fueled: bool=target!="heat" or job.get("id","")==Rules.STORY_BLANK or Farm.construction.stock("wood")>0
   workshop.set_drop_hover(target if fueled and target!="" and Farm.smithy.can_treat(job,target) else "")
   get_viewport().set_input_as_handled()
 elif event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
   _clear_press()
   get_viewport().set_input_as_handled()
  elif event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
   _pointer=false
   if _dragging:
    _dragging=false
    workshop.set_drop_hover("")
    var zone: String=workshop.device_at(event.position)
    if zone!="" and Farm.smithy.can_treat(Farm.smithy.draft(Farm),zone):_begin_treatment(zone)
    else:workshop.place_workpiece()
   elif not _held_swing:_request_swing()
   get_viewport().set_input_as_handled()

func click_bench(event: InputEvent) -> void:
 if _tour_view>=0 or guild_ledger.visible:return
 if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT:return
 if _treatment!="":
  if _treatment=="quench" and workshop.device_at(event.position)==_treatment:
   _take_out()
   get_viewport().set_input_as_handled()
  return
 var job: Dictionary=Farm.smithy.draft(Farm)
 if not Farm.smithy.can_strike(job) or not workshop.hit_test(event.position):return
 if _tap_only(job):
  _request_swing()
 else:
  _pointer=true
  _held_swing=false
  _press_wait=0.
  _press_origin=event.position
 get_viewport().set_input_as_handled()

func _tool_down() -> void:
 if _tour_view>=0:return
 _held_swing=_tap_only(Farm.smithy.draft(Farm))
 _on_button=not _held_swing
 _press_wait=0.
 if _held_swing:_request_swing()

func _tap_only(job: Dictionary) -> bool:
 return Farm.smithy.is_frenzy(job)

func _notice(copy: String,tint: Color=GOLD) -> void:
 result.text=copy
 result.add_theme_color_override("font_color",tint)

func _begin(id: String) -> void:
 if _busy():return
 if not Farm.smithy.begin(Farm,id):
  _notice("坯料尚未备齐，或存档暂时写不进去。",RUST)
  return
 _scrap_pending=false
 _notice("坯料已放上铁砧。")
 _refresh()
 workshop.place_workpiece()

func _heat() -> void:
 _begin_treatment("heat")

func _cool() -> void:
 _begin_treatment("quench")

func _begin_treatment(mode: String) -> void:
 var job: Dictionary=Farm.smithy.draft(Farm)
 if _busy() or not Farm.smithy.can_treat(job,mode):return
 if mode=="heat" and not Farm.smithy.stoke(Farm):
  _notice("回炉需要一份木料，先到落枝堆劈木。",RUST)
  workshop.place_workpiece()
  return
 _clear_press()
 _scrap_pending=false
 workshop.workpiece_prism(false)
 _treatment=mode
 _treatment_source=job
 _treatment_time=-1.
 _pump_button=false
 _pump_key=false
 _firing=Farm.smithy.start_firing(job) if mode=="heat" else {}
 bellows.visible=mode=="heat"
 turn_face.visible=mode=="heat"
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
 var preview: Dictionary=forge.finish_firing(_treatment_source,_firing) if heating else forge.quench(_treatment_source,seconds)
 var sample: Dictionary=preview["job"]
 if heating:
  var faces: Vector2=_firing["faces"]
  workshop.treatment_frame(_treatment,_treatment_time,sample["heat"],float(_firing["pressure"]),faces[int(_firing["exposed"])])
 else:
  workshop.treatment_frame(_treatment,seconds,sample["heat"])
 pull.disabled=_treatment_time<0. or workshop.workpiece_moving()
 turn_face.disabled=pull.disabled
 rhythm.update_sample(_treatment_time,preview.timing,_firing)
 var hint: String
 if _treatment_time<0.:
  hint="移向火炉 · 两面同在绿带内，等圆环亮满" if heating else "移向水面 · 选一个色带，按空格或 E 提起"
 elif heating:
  if pull.disabled:hint="正在翻面"
  elif preview.good:hint="两面均热 · 可按 E 取回"
  else:hint="%s · 两面同在绿带内，等圆环亮满"%preview.timing
 else:
  hint="选一个色带，按空格或 E 提起" if preview.timing=="early" else ("已过色带 · 即将自动取回" if preview.timing=="late" else "%s · 按空格或 E 提起"%Rules.QUENCH_PROFILES[preview.timing].label)
 if treatment_note.text!=hint:treatment_note.text=hint
 if not heating and _treatment_time>=Rules.THERMAL_LIMIT:_take_out()

func _flip_face() -> void:
 if _treatment!="heat" or _treatment_time<0. or not workshop.turn_workpiece():return
 _firing["exposed"]=1-int(_firing["exposed"])

func _take_out() -> void:
 if _treatment=="" or _treatment_time<0. or workshop.workpiece_moving():return
 var forge=Farm.smithy
 var heating:=_treatment=="heat"
 var outcome: Dictionary=forge.finish_firing(_treatment_source,_firing) if heating else forge.resolve_quench(_treatment_source,minf(_treatment_time,Rules.THERMAL_LIMIT))
 var next: Dictionary=outcome["job"]
 forge.state(Farm)["draft"]=next
 var finish: String=next.get("finish","")
 var fresh_finish:=not finish.is_empty() and finish!=String(_treatment_source.get("finish",""))
 if Farm.save_game():
  var effect: String=outcome.timing
  if not heating:
   effect="淬火 · "+str(Rules.QUENCH_PROFILES[effect].label) if outcome.good else ("提早取回" if effect=="early" else "错过色带")
  if fresh_finish:effect+=" · "+str(Rules.TEMPER_FINISHES[finish].name)
  _notice("%s　火候 %d　应力 %+d　脆化 %+d"%[effect,next.heat,int(next.strain)-int(_treatment_source.strain),int(next.brittle)-int(_treatment_source.brittle)],GOLD if outcome.good else PAPER)
 else:
  forge.state(Farm)["draft"]=_treatment_source
  _notice("处理结果未能写入存档，已把坯料带回铁砧。",RUST)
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
 if not active or _tour_view>=0 or _dragging or _treatment!="":return
 if _locked:
  if deliberate:_queued=true
  return
 if workshop.workpiece_moving():
  _queued=true
  return
 var forge=Farm.smithy
 var job: Dictionary=forge.draft(Farm)
 var chart: Dictionary=forge.odds(job)
 var fast:=_tap_only(job)
 if chart.is_empty() or (not deliberate and (fast or chart["shatter"]==100)):return
 _scrap_pending=false
 _locked=true
 _refresh()
 workshop.play_swing(_land_hit.bind(job,fast),_end_swing,fast)

func _land_hit(old: Dictionary,fast: bool) -> String:
 var period: float=workshop.FRENZY_PERIOD if fast else workshop.SWING_PERIOD
 var impact_after:=last_impact_us+roundi(period*1000000.)
 while Time.get_ticks_usec()<impact_after:
  await get_tree().process_frame
 var forge=Farm.smithy
 # An animation can land after the timer. Never turn a safe click into a paid risk.
 if fast and not forge.is_frenzy(old):return ""
 var had_frenzy: bool=forge.is_frenzy(old)
 last_impact_us=Time.get_ticks_usec()
 if not forge.strike(Farm):return ""
 var job: Dictionary=forge.draft(Farm)
 var outcome: String=job["last"]
 var tint:=Color(Rules.OUTCOME_COLORS[outcome])
 var changed: bool=forge.mutations(job)>forge.mutations(old)
 var started: bool=forge.is_frenzy(job) and not had_frenzy
 workshop.impact(outcome,fast)
 if outcome=="shatter":
  workshop.workpiece_prism(false)
  _notice("%s · 已碎裂，可回收碎料。"%forge.title(job),tint)
  _show_burst("碎裂  +1",tint)
 else:
  _notice("%s   锋利 %+d   韧性 %+d   共鸣 %+d"%[Rules.OUTCOME_NAMES[outcome],int(job["sharp"])-int(old["sharp"]),
   int(job["body"])-int(old["body"]),int(job["tone"])-int(old["tone"])],tint)
  if started:
   workshop.workpiece_prism(true,randf_range(0.,TAU))
   _show_burst("虹纹狂热",GOLD)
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
 var deliberate:=_queued
 _queued=false
 if deliberate:_request_swing()
 elif (_pointer or _on_button) and _held_swing:_request_swing(false)
 if not _locked:_refresh()

func _finish() -> void:
 if _busy():return
 var job: Dictionary=Farm.smithy.draft(Farm)
 if not Farm.smithy.finished(job):return
 if job["id"]==Rules.STORY_BLANK:_close_work("sell",105)
 else:
  _clear_press()
  _locked=true
  await workshop.frame_finished_work().finished
  _show_burst("%s 级成品"%Rules.GRADES[Farm.smithy.grade(job)],GOLD)
  await get_tree().create_timer(.55).timeout
  _locked=false
  guild_ledger.open("sale")

func _open_guild() -> void:
 if _busy():return
 _clear_press()
 guild_ledger.open("guild")

func _close_work(destination: String,reserve: int) -> void:
 if _busy():return
 var job: Dictionary=Farm.smithy.draft(Farm)
 if not Farm.smithy.finished(job):return
 var story: bool=job["id"]==Rules.STORY_BLANK
 var before: int=Farm.coins
 var name_copy: String=Farm.smithy.title(job)
 var grade: String=Rules.GRADES[Farm.smithy.grade(job)]
 if not Farm.smithy.settle(Farm,false,destination,reserve):
  _notice("成品仍在砧上，可重新选择结算方式。",RUST)
  guild_ledger.hide()
  return
 _clear_press()
 _scrap_pending=false
 guild_ledger.hide()
 if story:
  leave()
  game.hud.town_ui.open("moon")
  game.hud.show_toast("封印剑已铸成 · 月心入口已开放")
  return
 var status: String={"sell":"已售出","auction":"已挂牌 · 次日结算","contract":"已交付 · 公会经验已到账"}[destination]
 var payout:=Farm.coins-before
 if payout<0:status+=" · 挂牌费 %d 金币"%-payout
 _notice("%s · %s 级 · %s%s"%[name_copy,grade,status," +%d 金币"%payout if payout>0 else ""])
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
 if _tour_view>=0:return
 var forge=Farm.smithy
 var job: Dictionary=forge.draft(Farm)
 var working:=not job.is_empty()
 var on_bench:=_treatment.is_empty()
 var story: bool=job.get("id","")==Rules.STORY_BLANK
 var book_data: Dictionary=forge.state(Farm)["book"]
 var can_story: bool=forge.story_available(Farm)
 bench_panel.visible=on_bench
 bench_actions.visible=working
 tour_button.disabled=not _can_tour()
 work_strip.visible=working
 if working:
  work_title.text="%s  ·  %s 级"%[forge.title(job),Rules.GRADES[forge.grade(job)]]
  morph_progress.visible=forge.can_strike(job)
  morph_progress.max_value=forge.next_morph(job)
  morph_progress.value=job.hits
  work_count.text="下次异变   %d / %d"%[job.hits,int(morph_progress.max_value)] if morph_progress.visible else "已碎裂"
 stock_panel.visible=not working and on_bench
 supply_toggle.visible=working and on_bench
 if not supply_toggle.visible:_close_supplies()
 odds_board.visible=_on_anvil(job)
 var chart: Dictionary=forge.odds(job)
 for outcome in Rules.OUTCOMES:
  odds_labels[outcome].text="%d%%"%int(chart[outcome]) if not chart.is_empty() else "—"
  odds_bars[outcome].value=chart.get(outcome,0)
 if working:
  _refresh_supplies(job)
  _refresh_material(job)
 else:_refresh_stock(book_data,can_story)
 _refresh_appraisal(job)
 var form_id: int=forge.form(job) if working else 0
 var color: Color=forge.tint(job) if working else Color.WHITE
 workshop.show_blade(job,form_id,color)
 if _treatment!="":workshop._rim.hide()
 _chain_status(job)
 action_hint.visible=working or can_story
 action_hint.text="点按或按住锤击 · 向左拖回炉，向右拖淬火"
 if working and not forge.can_strike(job):action_hint.text="本件已碎裂 · 选择回收可清空工位"
 elif forge.is_frenzy(job):action_hint.text="虹纹期间应力冻结 · 快速点按，倒计时结束即停锤"
 elif int(chart.get("shatter",0))==100:
  action_hint.text="下一锤必碎 · "+("可收工保留成果" if forge.finished(job) else "请先检查应力与火候")
  if forge.can_treat(job,"quench"):action_hint.text+="，或淬火后再查概率"
 elif int(job.get("quench_left",0))>0:
  var profile: Dictionary=Rules.QUENCH_PROFILES.get(job.get("quench",""),{})
  if not profile.is_empty():action_hint.text="%s · 下 %d 锤生效   %s"%[profile["label"],job["quench_left"],profile["hint"]]
 elif story:action_hint.text="主线委托 · 强化 +%d 且达到 B 级可交付"%Rules.MIN_HITS
 elif can_story and not working:action_hint.text="主线封印坯已备好。选「守护者的封印坯」开始委托。"
 heat_button.disabled=_busy() or not forge.can_treat(job,"heat") or (not story and Farm.construction.stock("wood")<1)
 heat_button.tooltip_text="送入炉膛 · 消耗 1 份木料" if not story else "送入炉膛"
 cool_button.tooltip_text="火候至少 38 且已有应力 · 选色带，按空格或 E 提起"
 cool_button.disabled=_busy() or not forge.can_treat(job,"quench")
 hammer_button.disabled=chart.is_empty() or _treatment!=""
 finish_button.disabled=_busy() or not forge.finished(job)
 finish_button.text="交付封印剑" if story else "收工结算"
 if working and forge.can_strike(job) and int(job.hits)<Rules.MIN_HITS:
  finish_button.text="还差 %d 锤"%(Rules.MIN_HITS-int(job.hits))
 elif story and forge.can_strike(job) and not forge.finished(job):finish_button.text="尚需 B 级"
 scrap_button.disabled=_busy() or not working
 scrap_button.text="确认回收" if _scrap_pending else "回收坯料"
 exit_button.disabled=_locked

func _refresh_material(job: Dictionary) -> void:
 var forge=Farm.smithy
 var stock: Dictionary=Rules.STOCK[job["id"]]
 var fruit: Dictionary=Rules.GIANTS.get(job.get("giant",""),{})
 var affinity: String=stock["element"]
 if not fruit.is_empty():affinity+=" / "+String(fruit["prefix"])
 material_note.text="%s · %s"%[Rules.Guild.TYPES[forge.weapon_kind(job)],affinity]
 attribute_note.text="锋利 %d · 韧性 %d · 共鸣 %d\n火候 %d · 应力 %d · 脆化 %d\n%s"%[job["sharp"],job["body"],job["tone"],job.heat,job.strain,job.brittle,fruit.get("lore",stock["lore"])]
 shape_note.text="%d 次异变 · 下一次 +%d"%[forge.mutations(job),forge.next_morph(job)] if forge.can_strike(job) else "可回收碎料。"

func _refresh_appraisal(job: Dictionary) -> void:
 if job.is_empty():
  workshop.set_appraisal("—","铁砧空闲","")
  return
 var forge=Farm.smithy
 var story: bool=job["id"]==Rules.STORY_BLANK
 var name_copy: String="%s · %s 级"%[forge.title(job),Rules.GRADES[forge.grade(job)]]
 var detail: String="落锤 %d 次"%int(job["hits"])
 if not forge.can_strike(job):
  detail="碎料可回收"
 elif not forge.finished(job):
  detail="火候 %d · 应力 %d · 脆化 %d"%[job.heat,job.strain,job.brittle]
 elif not story and forge.finished(job):
  var piece: Dictionary=forge.appraisal(job)
  detail="直售 %d · 经验 +%d"%[forge.guild.buyer_quote(Farm,piece),forge.guild.experience_for(piece)]
 workshop.set_appraisal("封印委托" if story else "%s 金币"%_coins(forge.price(job)),name_copy,detail)

func _refresh_stock(book_data: Dictionary,can_story: bool) -> void:
 var forge=Farm.smithy
 var filter: String=weapon_filter.get_selected_metadata()
 var total:=0
 var available:=0
 for key in pick:
  var spec: Dictionary=Rules.STOCK[key]
  var row: Button=pick[key]
  var eligible: bool=forge.can_begin(Farm,key)
  var matches: bool=(key!=Rules.STORY_BLANK or can_story) and (filter=="" or forge.weapon_kind({"id":key})==filter)
  row.visible=matches and (eligible or not ready_filter.button_pressed)
  if not matches:continue
  total+=1
  if eligible:available+=1
  row.disabled=_busy() or not eligible
  var price:=int(spec.cost)
  var cost: String="主线 · 无需金币" if key==Rules.STORY_BLANK else "%d 金币"%price
  if spec.item!="":
   var item: String=Farm.PRODUCTS[spec.item]["name"]
   cost+="  ·  "+("缺"+item if int(Farm.inventory.get(spec.item,0))<1 else item+" ×1")
  var title_line:=row.get_node("Title") as Label
  var price_line:=row.get_node("Cost") as Label
  title_line.text=spec.name
  title_line.add_theme_color_override("font_color",PAPER if eligible else MUTED)
  price_line.text=cost
  price_line.add_theme_color_override("font_color",GOLD if eligible else RUST)
  row.get_node("Sketch").modulate.a=1. if eligible else .65
  row.accessibility_name=spec.name+" · "+cost
  row.tooltip_text=String(spec.lore)
  if Farm.coins<price:row.tooltip_text+="\n还差 %d 金币"%(price-Farm.coins)
 stock_count.text="可选 %d / %d"%[available,total]
 stock_hint.visible=total==0 or (ready_filter.button_pressed and available==0)
 stock_hint.text="没有匹配的坯料，试试其他造型。" if total==0 else "暂时没有可选的坯料。查看全部，看看还差什么。"
 reset_stock.visible=stock_hint.visible
 # Keep complete cards in view and give the fifth slot back to the record book as it fills.
 choice_scroll.custom_minimum_size.y=384. if book_data.is_empty() else 306.
 book_scroll.custom_minimum_size.y=43. if book_data.is_empty() else 121.
 book_title.text="图鉴 %d / %d · 金币 %s"%[book_data.size(),Rules.STOCK.size()+Rules.GIANTS.size(),_coins(Farm.coins)]
 for child in book.get_children():
  book.remove_child(child)
  child.queue_free()
 if book_data.is_empty():_line(book,"完成的武器会记在这里。",16,MUTED)
 for record in book_data.values():
  var row:=HBoxContainer.new()
  book.add_child(row)
  Craft.picture(row,Craft.weapon(forge.family(record)),28)
  var named:=_line(row,"%s · %s"%[forge.title(record),Rules.GRADES[int(record["grade"])]],16,MUTED)
  named.size_flags_horizontal=Control.SIZE_EXPAND_FILL

func _chain_status(job: Dictionary) -> void:
 chain_panel.visible=Farm.smithy.is_frenzy(job)
 if not chain_panel.visible:return
 var remaining: float=job["frenzy"]
 chain_title.text="虹纹狂热 · 免碎"
 chain_count.text="%.1f 秒"%(ceilf(remaining*10.)*.1)
 chain_bar.value=100.*remaining/float(job.get("frenzy_total",Rules.FRENZY_SECONDS))

func _on_anvil(job: Dictionary) -> bool:
 return Farm.smithy.can_strike(job) and _treatment.is_empty() and not _dragging and not workshop.workpiece_moving() and not guild_ledger.visible

func _coins(value: int) -> String:
 return str(value) if value<1000000 else "%.2f 万"%(float(value)/10000.)
