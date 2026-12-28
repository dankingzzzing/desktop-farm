extends CanvasLayer

signal desktop_requested
signal fullscreen_requested
signal zoom_requested(amount: float)
signal reset_requested
signal view_requested(index: int)
signal audio_changed
signal quality_changed
signal pet_requested(id: int)
signal companion_requested(id: int)
signal collect_requested(id: int)

const Cartoon=preload("res://scripts/cartoon_art.gd")
const Creator=preload("res://scripts/creator_mode.gd")
const INK := Color("214c45")
const MUTED := Color("60766c")
const PAPER := Color("fffbef")
const GREEN := Color("467e68")
var root: Control
var dashboard: Control
var _watch_bar: PanelContainer
var _watch_clock: Label
var _watch_weather: TextureRect
var _watch_notice: Label
var money: Label
var supplies: Label
var seed_stock: Label
var clock_label: Label
var weather_icon: TextureRect
var day_label: Label
var ready_label: Label
var task_label: Label
var task_detail: Label
var meadow_dispatch: Control
var toast: PanelContainer
var toast_label: Label
var toast_timer: float = 0.0
var detail: PanelContainer
var kitchen_ui: Node
var buildings: Node
var garage: Node
var town_ui: Node
var build_shortcut: Button
var business_shortcut: Button
var daily_heading: Label
var animal_portrait: TextureRect
var animal_nickname: Label
var process_button: Button
var transfer_button: Button
var breed_button: Button
var outing_button: Button
var animal_title: Label
var activity: Label
var hunger: ProgressBar
var thirst: ProgressBar
var bond: ProgressBar
var collect_button: Button
var appearance_label: Label
var actions: Node
var pause_button: Button
var shop: PanelContainer
var shop_footer: VBoxContainer
var shop_body: VBoxContainer
var _shop_notice: Label
var settings: PanelContainer
var settings_body: VBoxContainer
var settings_scroll: ScrollContainer
var _settings_tab:=0
var _settings_tabs: Array[Button]=[]
var _shop_tabs: Array[Button]=[]
var _settings_notice: Label
var _save_slot: Label
var _save_status: Label
var _save_stamp: Label
var _save_action: Button
var selected_id: int = -1
var _shop_tab: int = 0
var _shop_stamp:=""
var performance_label: Label
var help_panel: PanelContainer
var tutorial: PanelContainer
var _refresh_elapsed: float = 0.0
var _modal_backdrop: ColorRect
var _watch_mode:=false
var journal_ui: Node
var outpost_ui: Node
var journal_button: Button
var field_ui: Node
var order_field_planner: Node
var creator_ui: Node
var view_strip: HBoxContainer
var view_toggle: Button
var care_dock: PanelContainer
var field_toggle: OptionButton
var control_hint: Label
var field_walk_active := false
var _walk_controls: Dictionary={}
var side_tools: VBoxContainer
var _hud_idle: float=0.0
var _views_idle: float=0.0
var management: GridContainer
var management_scroll: ScrollContainer
var management_toggle: Button
var yard_shortcut: Button
var plot_bubbles: Control
var _quiet_watch: Array = []
var _quiet_panels: Array[Control]=[]

func build() -> void:
 root = Control.new()
 root.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 # The fixed HUD lives in a CanvasLayer inside a safe rectangle. World camera
 # zoom/rotation never modifies this rectangle or its anchors.
 root.offset_left=24;root.offset_top=24;root.offset_right=-24;root.offset_bottom=-24
 root.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(root)
 var theme := Theme.new()
 # Keep the handwritten face crisp when the desktop viewport downsamples
 # a 1920px canvas. Clone the HUD font; other scene fonts are untouched.
 var ui_font:=load("res://assets/ui/fonts/LXGWWenKaiScreen.ttf").duplicate() as FontFile
 ui_font.oversampling=1.5
 theme.default_font=ui_font
 theme.default_font_size = 16
 theme.set_color("font_color","Label",INK)
 theme.set_color("font_color","Button",INK)
 theme.set_color("font_hover_color","Button",INK.darkened(.15))
 theme.set_color("font_pressed_color","Button",INK)
 theme.set_color("font_focus_color","Button",INK)
 for state in ["normal","hover","pressed","focus"]:
  var fill={"normal":Color("faf3df"),"hover":Color("d9eee0"),"pressed":Color("b9dfce"),"focus":Color(0,0,0,0)}[state]
  var frame=style(fill,11,Color("679482") if state in ["hover","pressed","focus"] else Color("dddcc7"));frame.shadow_size=0
  theme.set_stylebox(state,"Button",frame)
 var disabled=style(Color("edeedf"),10,Color("dfe2d3"));disabled.shadow_size=0
 theme.set_stylebox("disabled","Button",disabled);theme.set_color("font_disabled_color","Button",Color("7a8277"))
 var tooltip:=style(Color("fff8e3"),8,Color("c8d2b6"))
 tooltip.content_margin_left=10.;tooltip.content_margin_right=10.
 tooltip.content_margin_top=6.;tooltip.content_margin_bottom=6.
 theme.set_stylebox("panel","TooltipPanel",tooltip)
 theme.set_color("font_color","TooltipLabel",INK)
 theme.set_font_size("font_size","TooltipLabel",15)
 root.theme = theme
 # Keep the dashboard separate from prompts, confirmations and action feedback.
 # One parent visibility change preserves each tool's own visibility state.
 dashboard=Control.new()
 dashboard.name="RanchDashboard"
 dashboard.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(dashboard)
 dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _build_watch_bar()
 _top()
 _toolbar()
 _task_card()
 _animal_card()
 _modals()
 field_ui=preload("res://scripts/field_ui.gd").new();add_child(field_ui);field_ui.build(self)
 actions=preload("res://scripts/animal_actions.gd").new();add_child(actions);actions.setup(self)
 journal_ui=preload("res://scripts/journey_ui.gd").new();add_child(journal_ui);journal_ui.build(self)
 order_field_planner=preload("res://scripts/farm_order_field_ui.gd").new();add_child(order_field_planner);order_field_planner.build(self)
 outpost_ui=preload("res://scripts/outpost_ui.gd").new();add_child(outpost_ui);outpost_ui.build(self)
 management_scroll=ScrollContainer.new()
 management_scroll.name="ManagementFlyout"
 management_scroll.mouse_filter=Control.MOUSE_FILTER_STOP
 management_scroll.mouse_force_pass_scroll_events=false
 _bind_menu_trigger(management_toggle,management_scroll)
 management_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 dashboard.add_child(management_scroll)
 management_scroll.add_theme_stylebox_override("panel",_shell_frame(HUD_PAPER,16,10,10))
 management=GridContainer.new()
 management.name="ManagementMenu"
 management.columns=2
 management.add_theme_constant_override("h_separation",8)
 management.add_theme_constant_override("v_separation",7)
 management.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 management_scroll.add_child(management)
 set_management(false)
 journal_button=button(management,"牧场小日记",func():journal_ui.open(),"basket",Vector2(190,44))
 journal_button.name="OpenRanchJournal"
 var road_plan:=button(management,"道路规划",func():
  set_management(false)
  get_parent().building_editor.open_yard(preload("res://scripts/yard_editor.gd").ROAD),"leaf",Vector2(190,44))
 road_plan.name="OpenRoadPlanner"
 road_plan.tooltip_text="进入俯视铺路模式，规划农场的步道和主路。"
 var ranches:=button(management,"牧场开发",outpost_ui.open,"paw",Vector2(190,44))
 ranches.name="OpenOutpostManagement"
 var move_buildings:=button(management,"建筑布局",func():get_parent().building_editor.open(),"app",Vector2(190,44))
 move_buildings.name="OpenBuildingEditor"
 move_buildings.tooltip_text="移动建筑，调整入口的朝向。"
 yard_shortcut=button(management,"庭院工坊",open_yard,"leaf",Vector2(190,44))
 yard_shortcut.name="OpenGardenStudio"
 yard_shortcut.add_theme_font_size_override("font_size",17)
 buildings=preload("res://scripts/homestead_ui.gd").new();add_child(buildings);buildings.build(self)
 button(management,"开荒手账",func():buildings.open(),"leaf",Vector2(190,42)).name="OpenHomesteadJournal"
 garage=preload("res://scripts/pickup_garage.gd").new();add_child(garage);garage.build(self)
 button(management,"运货车库",garage.open,"coin",Vector2(190,42)).name="OpenPickupGarage"
 town_ui=preload("res://scripts/town_ui.gd").new();add_child(town_ui);town_ui.build(self)
 var story=button(management,"溪谷复兴",func():journal_ui.open_campaign(),"leaf",Vector2(190,42));story.name="OpenValleyStory"
 var market=button(management,"行情走势",func():town_ui.open("market"),"coin",Vector2(190,42));market.name="OpenMarketQuotes"
 var town=button(management,"信箱 · 报纸",town_ui.open_mailbox,"",Vector2(190,42));town.name="OpenTownNewspaper"
 kitchen_ui=preload("res://scripts/kitchen_ui.gd").new();add_child(kitchen_ui);kitchen_ui.build(self)
 var kitchen=button(management,"林间小厨房",func():kitchen_ui.open(),"",Vector2(190,42));kitchen.name="OpenKitchen"
 var forge_button:=button(management,"锻造工坊",func():get_parent().locate_forge(),"",Vector2(190,42))
 forge_button.name="LocateForgeWorkshop"
 forge_button.icon=preload("res://scripts/forge_art.gd").icon("anvil")
 forge_button.add_theme_constant_override("icon_max_width",24)
 plot_bubbles=preload("res://scripts/plot_status_ui.gd").new();dashboard.add_child(plot_bubbles);plot_bubbles.setup(self)
 _toast()
 meadow_dispatch=preload("res://scripts/meadow_dispatch.gd").new()
 dashboard.add_child(meadow_dispatch)
 meadow_dispatch.setup(self)
 if Creator.enabled():
  creator_ui=load("res://scripts/creator_ui.gd").new()
  add_child(creator_ui)
  creator_ui.build(self)
 Farm.changed.connect(refresh)
 Farm.message.connect(show_toast)
 Farm.save_status_changed.connect(_refresh_save_status)
 refresh()
 get_viewport().size_changed.connect(_fit_layout)
 call_deferred("_fit_layout")

func _fit_layout() -> void:
 if not is_inside_tree():return
 if town_ui:town_ui.fit_paper()
 _modal_backdrop.z_index=90
 if toast:toast.z_index=120
 # Size the actual HUD canvas independently from the 3D camera and the window's
 # aspect ratio. Small/embedded windows keep every modal and toolbar reachable.
 var viewport_size:=get_viewport().get_visible_rect().size
 var margin:=Vector2(24,24)
 var available:=viewport_size-margin*2
 var required:=Vector2(1030,710)
 var fishing: Node3D=get_parent().fishing
 var fish_book: Control=fishing.ui.book if fishing and fishing.ui else null
 var fish_merchant: Control=fishing.ui.merchant if fishing and fishing.ui else null
 var creator_panel: Control=creator_ui.panel if creator_ui else null
 for modal in [fish_merchant,fish_book,shop,settings,help_panel,field_ui.field_panel,field_ui.plot_panel,field_ui.book_panel,actions.dialog,actions.guide,journal_ui.panel,order_field_planner.panel,outpost_ui.panel,town_ui.panel,town_ui.market_panel,kitchen_ui.panel,creator_panel,buildings.panel,garage.panel]:
  if not is_instance_valid(modal):continue
  modal.z_index=100
  if modal.visible:required=required.max(modal.get_combined_minimum_size()+Vector2(50,50))
 var density:=maxf(1.,viewport_size.x/maxf(1.,get_window().size.x))
 var fit:=minf(density*1.20,minf(available.x/required.x,available.y/required.y))
 root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
 root.position=margin;root.scale=Vector2.ONE*fit;root.size=available/fit
 # The scrim covers the safe margins too. In the transparent desktop
 # mode it intercepts input without filling the alpha outside the farm.
 _modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
 _modal_backdrop.position=-margin/fit
 _modal_backdrop.size=viewport_size/fit
 _modal_backdrop.color=Color.TRANSPARENT if get_parent().get("desktop_mode")==true else Color("202c2380")
 if detail:detail.custom_minimum_size.y=0.;detail.size=Vector2(316,minf(590.,root.size.y-260.))
 _fit_management()
 if toast and toast.visible:_position_toast()

func _fit_management() -> void:
 if not management_scroll or not management_toggle:return
 # Follow measured bounds, not requested sizes. Shared text/icon padding used
 # to push the camera row across its own trigger in a 900 × 600 window.
 var clock: Control=dashboard.get_node("PastureClock")
 var top:=clock.position.y+clock.size.y+HUD_GAP
 view_toggle.position=Vector2(HUD_EDGE,top)
 management_toggle.position=Vector2(view_toggle.position.x+view_toggle.size.x+HUD_GAP,top)
 var flyout_y:=top+maxf(view_toggle.size.y,management_toggle.size.y)+HUD_GAP
 var fishing: Node3D=get_parent().fishing
 if fishing and fishing.ui and fishing.ui.goal:
  flyout_y=maxf(flyout_y,fishing.ui.goal.get_rect().end.y+HUD_GAP)
 view_strip.position=Vector2(HUD_EDGE+5.,flyout_y+5.)
 management_scroll.position=Vector2(HUD_EDGE,flyout_y)
 var full:=management.get_combined_minimum_size()+management_scroll.get_theme_stylebox("panel").get_minimum_size()
 var height:=minf(full.y,maxf(58.,care_dock.position.y-flyout_y-16.))
 var overflow:=management_scroll.get_v_scroll_bar().get_combined_minimum_size().x if height<full.y else 0.
 management_scroll.size=Vector2(full.x+overflow,height)

func set_management(shown: bool) -> void:
 if not management_scroll:return
 management_scroll.visible=shown
 tutorial.visible=not shown
 if shown:
  view_strip.hide()
  _yard_hint()
  _shell_ledger()
  management_scroll.scroll_vertical=0
  _fit_management()
  preload("res://scripts/ui_motion.gd").paper(management_scroll)
 if toast and toast.visible:_position_toast()

# Freeze the ledger's reading order on first opening, after the lab and
# fishing routes register. Navigation still invokes the original buttons.
func _shell_ledger() -> void:
 if management.has_node("FarmColumn"):return
 var farm_heading:=text(management,"  建设与经营",17,HUD_INK)
 farm_heading.name="FarmColumn"
 var valley_heading:=text(management,"  溪谷生活",17,Color("835728"))
 for heading in [farm_heading,valley_heading]:
  var ink:=_shell_frame(HUD_LEAF if heading==farm_heading else Color("faebc9"),9,4,5)
  ink.set_border_width_all(0)
  ink.shadow_size=0
  heading.add_theme_stylebox_override("normal",ink)
  heading.mouse_filter=Control.MOUSE_FILTER_IGNORE
 management.move_child(farm_heading,0)
 management.move_child(valley_heading,1)
 var routes: Array[String]=[
  "OpenRoadPlanner","OpenValleyStory",
  "OpenBuildingEditor","OpenKitchen",
  "OpenGardenStudio","LocateForgeWorkshop",
  "OpenHomesteadJournal","OpenFishingBook",
  "OpenRanchJournal","OpenFishingMerchant",
  "OpenOutpostManagement","OpenTownNewspaper",
  "OpenPickupGarage","OpenMarketQuotes"]
 var shortcuts:={"OpenHomesteadJournal":"B","OpenBuildingEditor":"F9","OpenGardenStudio":"G"}
 var slot:=2
 for route in routes:
  var entry:=management.get_node_or_null(route) as Button
  if not entry:continue
  management.move_child(entry,slot)
  entry.icon=preload("res://scripts/ledger_glyphs.gd").get_icon(route)
  _shell_button(entry,Vector2(194,40),Color("e9efda") if route=="OpenRoadPlanner" else Color.TRANSPARENT)
  entry.add_theme_constant_override("icon_max_width",19)
  entry.add_theme_constant_override("h_separation",8)
  var focus:=entry.get_theme_stylebox("focus") as StyleBoxFlat
  focus.set_border_width_all(2)
  focus.border_color=Color("678756")
  entry.alignment=HORIZONTAL_ALIGNMENT_LEFT
  for state in ["normal","hover","pressed","focus","disabled"]:
   entry.get_theme_stylebox(state).content_margin_left=13
  if shortcuts.has(route):_key_hint(entry,shortcuts[route],false)
  slot+=1
 var hint:=text(management,"   Esc  收起手账",13,MUTED)
 hint.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _yard_hint() -> int:
 var editor=preload("res://scripts/yard_editor.gd")
 var tab: int=editor.ROAD
 if Farm.yard.nursery.phase()==3:
  tab=editor.FLOWERS
 elif Farm.yard.state().last_visit<Farm.day:
  var guest: Dictionary=Farm.yard.visitor()
  if guest.open and guest.ready:tab=editor.VISIT
 yard_shortcut.text="庭院工坊"+{editor.FLOWERS:" · 收花",editor.VISIT:" · 迎客"}.get(tab,"")
 return tab

func open_yard() -> void:
 var tab:=_yard_hint()
 set_management(false)
 get_parent().building_editor.open_yard(tab)

func present_panel(control: Control) -> void:
 preload("res://scripts/ui_motion.gd").reveal(control)
 if management_scroll and management_scroll.visible:set_management(false)

func style(color: Color = PAPER,radius: int = 18,border: Color = Color("d6ccaf")) -> StyleBoxFlat:
 var s := StyleBoxFlat.new()
 s.bg_color = color
 s.set_corner_radius_all(radius)
 s.set_border_width_all(1)
 s.border_color = border
 s.content_margin_left = 18
 s.content_margin_right = 18
 s.content_margin_top = 13
 s.content_margin_bottom = 13
 s.shadow_color = Color("15373330")
 s.shadow_size = 6
 s.shadow_offset = Vector2(0,2)
 return s

func panel(parent: Node,min_size: Vector2 = Vector2.ZERO) -> PanelContainer:
 var p := PanelContainer.new()
 p.add_theme_stylebox_override("panel",style())
 p.custom_minimum_size = min_size
 parent.add_child(p)
 return p

func text(parent: Node,value: String,size: int = 16,color: Color = INK) -> Label:
 var l := Label.new()
 l.text = value
 l.add_theme_font_size_override("font_size",size)
 l.add_theme_color_override("font_color",color)
 parent.add_child(l)
 return l

func icon(parent: Node,icon_name: String,size: int = 28) -> TextureRect:
 var t := TextureRect.new()
 t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 t.texture = Cartoon.texture(icon_name)
 t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 t.custom_minimum_size = Vector2(size,size)
 t.mouse_filter = Control.MOUSE_FILTER_IGNORE
 parent.add_child(t)
 return t

func button(parent: Node,label: String,action: Callable,icon_name: String = "",minimum: Vector2 = Vector2.ZERO) -> Button:
 var b := Button.new()
 b.text = label
 b.custom_minimum_size = minimum
 b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 b.focus_mode = Control.FOCUS_NONE
 if icon_name != "":
  b.icon = Cartoon.texture(icon_name)
  b.add_theme_constant_override("icon_max_width",24)
  b.add_theme_constant_override("h_separation",7)
 b.pressed.connect(action)
 b.mouse_entered.connect(func():preload("res://scripts/ui_motion.gd").hover(b,true))
 b.mouse_exited.connect(func():preload("res://scripts/ui_motion.gd").hover(b,false))
 parent.add_child(b)
 return b

# The permanent HUD is two short instrument strips, not another title screen.
# All measurements here are in the safe canvas' logical coordinates.
const HUD_EDGE:=18.
const HUD_GAP:=10.
const HUD_WIDTH:=266.
const HUD_PAPER:=Color("fff9e9")
const HUD_LEAF:=Color("d9eee0")
const HUD_INK:=Color("173e39")

func _shell_frame(fill: Color,radius: int,pad_x: float,pad_y: float) -> StyleBoxFlat:
 var skin:=style(fill,radius,Color("c9c4a6"))
 skin.content_margin_left=pad_x;skin.content_margin_right=pad_x
 skin.content_margin_top=pad_y;skin.content_margin_bottom=pad_y
 skin.shadow_color=Color("122e3140")
 skin.shadow_size=4
 return skin

func _instrument_skin(pad:float)->StyleBoxFlat:
 var frame:=_shell_frame(Color("153f3bf7"),24,pad,8)
 frame.border_color=Color("92b7a6")
 return frame

func _shell_button(b: Button,minimum: Vector2,fill: Color=Color.TRANSPARENT) -> void:
 # Shared dialog button padding is too generous for tool strips. Override every
 # state, including focus and disabled, so hovering cannot resize a row.
 b.custom_minimum_size=minimum
 b.set_meta("fixed_hit_area",true)
 b.add_theme_font_size_override("font_size",16)
 b.add_theme_color_override("font_color",HUD_INK)
 b.add_theme_constant_override("h_separation",6)
 b.add_theme_constant_override("icon_max_width",23)
 for state in ["normal","hover","pressed","focus","disabled"]:
  var tint: Color={"normal":fill,"hover":Color("d4eee3"),"pressed":Color("a9d9c5"),"focus":Color.TRANSPARENT,"disabled":Color("f1f0de")}[state]
  var skin:=_shell_frame(tint,11,6,4)
  skin.set_border_width_all(0)
  skin.shadow_size=0
  b.add_theme_stylebox_override(state,skin)

func _shell_divider(row: HBoxContainer) -> void:
 var rule:=ColorRect.new()
 rule.color=Color("cdd6b9")
 rule.custom_minimum_size=Vector2(1,22)
 rule.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
 row.add_child(rule)

# Keep the exact stock, but group large debug balances into readable thousands.
func _ledger_number(value: int) -> String:
 var raw:=str(absi(value))
 var grouped:=""
 for i in raw.length():
  if i>0 and (raw.length()-i)%3==0:grouped+=","
  grouped+=raw[i]
 return ("-" if value<0 else "")+grouped

func _top() -> void:
 dashboard.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 var time_panel:=panel(dashboard,Vector2(HUD_WIDTH,52))
 time_panel.name="PastureClock"
 time_panel.position=Vector2(HUD_EDGE,14)
 time_panel.add_theme_stylebox_override("panel",_instrument_skin(14))
 _quiet_panels.append(time_panel)
 var times:=HBoxContainer.new()
 times.add_theme_constant_override("separation",10)
 times.alignment=BoxContainer.ALIGNMENT_CENTER
 time_panel.add_child(times)
 weather_icon=icon(times,"sun",30)
 clock_label=text(times,"10:20",21,Color("ffdb8d"))
 clock_label.custom_minimum_size.x=57
 clock_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _shell_divider(times)
 day_label=text(times,"第 1 天 · 晴天",16,HUD_PAPER)
 var resource_panel:=panel(dashboard,Vector2(264,52))
 resource_panel.name="FarmStock"
 resource_panel.add_theme_stylebox_override("panel",_instrument_skin(16))
 _quiet_panels.append(resource_panel)
 resource_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 resource_panel.grow_horizontal=Control.GROW_DIRECTION_BEGIN
 resource_panel.offset_left=-282
 resource_panel.offset_right=-HUD_EDGE
 resource_panel.offset_top=14
 var row:=HBoxContainer.new()
 row.alignment=BoxContainer.ALIGNMENT_CENTER
 row.add_theme_constant_override("separation",10)
 resource_panel.add_child(row)
 icon(row,"coin",28).texture=preload("res://assets/ui/coin.svg")
 money=text(row,"260",21,Color("ffdb8d"))
 _shell_divider(row)
 icon(row,"hay",23).texture=preload("res://assets/ui/hay.svg")
 supplies=text(row,"120",17,HUD_PAPER)
 supplies.tooltip_text="饲料库存"
 _shell_divider(row)
 icon(row,"leaf",23).texture=preload("res://assets/ui/seed.svg")
 seed_stock=text(row,"24",17,HUD_PAPER)
 seed_stock.tooltip_text="共用种子库存"
 row.tooltip_text="金币　／　饲料　／　共用种子"
 var tab_size:=Vector2((HUD_WIDTH-HUD_GAP)*.5,42)
 view_toggle=button(dashboard,"观景构图 · 图鉴",_toggle_views)
 view_toggle.name="ViewMenuToggle"
 _shell_button(view_toggle,tab_size,HUD_PAPER)
 view_toggle.tooltip_text="观景模式下选择构图；图鉴 · F4，静赏 · V"
 management_toggle=button(dashboard,"经营手账",func():set_management(not management_scroll.visible))
 management_toggle.name="ManagementToggle"
 _shell_button(management_toggle,tab_size,HUD_PAPER)
 management_toggle.tooltip_text="订单、建设、工坊与小镇消息"
 view_strip=HBoxContainer.new()
 view_strip.name="CameraChoices"
 view_strip.mouse_filter=Control.MOUSE_FILTER_STOP
 view_strip.mouse_force_pass_scroll_events=false
 view_strip.add_theme_constant_override("separation",4)
 dashboard.add_child(view_strip)
 _shell_strip(view_strip)
 for i in 5:
  var option:=button(view_strip,["牧场","近看","农田","林间","全景"][i],func():view_requested.emit(i))
  _shell_button(option,Vector2(61,58))
  var key: String=["F1","F2","F3","F5","F6"][i]
  option.name="View"+key
  _key_hint(option,key)
  option.tooltip_text="切换到"+option.text+" · "+key
 _shell_divider(view_strip)
 var album:=button(view_strip,"图鉴",func():field_ui.open_book(),"leaf")
 album.name="OpenFieldGuide"
 _shell_button(album,Vector2(78,58),HUD_LEAF)
 _key_hint(album,"F4")
 album.tooltip_text="打开图鉴 · F4"
 var watch:=button(view_strip,"静赏",toggle_watch)
 _shell_button(watch,Vector2(61,58),Color("f9e9c6"))
 _key_hint(watch,"V")
 watch.name="EnterWatch"
 watch.tooltip_text="只收起界面，牧场照常运转。按 V 或 Esc 返回。"
 view_strip.hide()
 _bind_menu_trigger(view_toggle,view_strip)

# The paper tabs share one baseline and a drawn chevron. Neither the width
# nor the clickable target changes when the menu is opened or closed.
func _bind_menu_trigger(trigger: Button,menu: Control) -> void:
 trigger.alignment=HORIZONTAL_ALIGNMENT_LEFT
 for state in ["normal","hover","pressed","focus","disabled"]:
  var frame:=trigger.get_theme_stylebox(state)
  frame.content_margin_left=12.
  frame.content_margin_right=26.
 var skin:=trigger.get_theme_stylebox("normal") as StyleBoxFlat
 var sync:=func():
  skin.bg_color=HUD_LEAF if menu.visible else HUD_PAPER
  trigger.queue_redraw()
 menu.visibility_changed.connect(sync)
 sync.call()
 trigger.draw.connect(func():
  var at:=Vector2(trigger.size.x-16.,trigger.size.y*.5)
  var dy:=-2. if menu.visible else 2.
  trigger.draw_polyline(PackedVector2Array([at+Vector2(-4.,-dy),at+Vector2(0.,dy),at+Vector2(4.,-dy)]),HUD_INK,1.9,true))

func _key_hint(entry: Button,key: String,below:=true) -> void:
 # Keep key labels inside their parent target; no extra hover or click.
 var hint:=text(entry,key,14,Color("405d4d"))
 hint.name="KeyHint"
 hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
 hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 var skin:=_shell_frame(Color("fffdf3"),6,2,0)
 skin.shadow_size=0
 hint.add_theme_stylebox_override("normal",skin)
 for state in ["normal","hover","pressed","focus","disabled"]:
  var frame:=entry.get_theme_stylebox(state)
  if below:frame.content_margin_bottom=24.
  else:frame.content_margin_right=44.
 if below:
  hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
  hint.offset_left=-15.;hint.offset_right=15.
  hint.offset_top=-26.;hint.offset_bottom=-5.
 else:
  hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
  hint.offset_left=-39.;hint.offset_right=-9.
  hint.offset_top=-11.;hint.offset_bottom=11.

# Draw the shared paper on the strip itself. C, V and fishing can still
# hide/restore the actual controls without leaving an empty frame behind.
func _shell_strip(strip: BoxContainer) -> void:
 var skin:=_shell_frame(HUD_PAPER,16,0,0)
 strip.draw.connect(func():strip.draw_style_box(skin,Rect2(Vector2.ZERO,strip.size).grow(5.)))

func _build_watch_bar() -> void:
 var center:=CenterContainer.new()
 center.mouse_filter=Control.MOUSE_FILTER_IGNORE
 root.add_child(center)
 center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
 center.offset_top=22
 _watch_bar=panel(center)
 _watch_bar.name="WatchBar"
 _watch_bar.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 var skin:=style(Color("fffbedf2"),24,Color("d9dfc8"))
 skin.content_margin_top=6;skin.content_margin_bottom=6;skin.content_margin_right=7
 _watch_bar.add_theme_stylebox_override("panel",skin)
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",10)
 _watch_bar.add_child(row)
 _watch_weather=icon(row,"sun",26)
 _watch_clock=text(row,"",19)
 _watch_clock.custom_minimum_size.x=48
 _watch_notice=text(row,"",16,Color("924c2b"))
 var back:=button(row,"退出静赏 · V",toggle_watch,"",Vector2(110,36))
 back.name="ExitWatch"
 back.tooltip_text="恢复工具栏和手账 · V / Esc"
 _watch_bar.hide()

func watching() -> bool:
 return _watch_mode

func _sync_navigation_layer() -> void:
 var modal: bool=is_instance_valid(_modal_backdrop) and _modal_backdrop.visible
 dashboard.visible=not modal and not _watch_mode
 var fishing: Node3D=get_parent().fishing
 _watch_bar.visible=_watch_mode and not modal and (not fishing or fishing.stage==fishing.Stage.IDLE)

func _modal_layer_changed() -> void:
 _sync_navigation_layer()
 if _modal_backdrop.visible:
  dismiss_navigation()
  if toast:
   toast_timer=0.
   toast.hide()
  var field:=get_parent().get("field_control") as Node3D
  if field and field.prompt:field.prompt.hide()
 call_deferred("_fit_layout")

func toggle_watch() -> void:
 if not root.visible or modal_open():return
 dismiss_navigation()
 _watch_mode=not _watch_mode
 _sync_navigation_layer()
 if toast and toast.visible:_position_toast()
 if _watch_mode:
  _sync_watch(Farm.supply_warning())
  preload("res://scripts/ui_motion.gd").paper(_watch_bar)
 _hud_idle=0.

func _sync_watch(warning: String) -> void:
 _watch_weather.texture=weather_icon.texture
 _watch_clock.text=clock_label.text.replace(" ","")
 # The full warning names a hidden action; give the condition here instead.
 var notice:=PackedStringArray()
 if Farm.paused:notice.append("已暂停")
 if warning!="":notice.append(warning.get_slice(" · ",0))
 _watch_notice.text=" · ".join(notice)
 _watch_notice.visible=not notice.is_empty()

func _toolbar() -> void:
 care_dock=panel(dashboard)
 care_dock.name="CareToolbar"
 care_dock.add_theme_stylebox_override("panel",_shell_frame(HUD_PAPER,18,8,7))
 care_dock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
 care_dock.grow_horizontal=Control.GROW_DIRECTION_BOTH
 care_dock.grow_vertical=Control.GROW_DIRECTION_BEGIN
 care_dock.offset_top=-32
 care_dock.offset_bottom=-32
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",5)
 care_dock.add_child(row)
 var specs := [["摸摸","paw","点击小动物，看看它的心情"],["添粮","hay","按各圈食槽的缺口补充牧草；饲养越多，消耗越快"],["加水","water","补满各圈清水，也浇好菜园"],["播种","seed","打开田区管理 · 选种、补种、扩建与升级"],["收获","basket","一起收取成熟作物、动物产品和两座蜂箱的蜂蜜"],["小商店","shop","领养朋友、补给与装饰；仓库与出售页可卖出收获"]]
 for i in specs.size():
  var s: Array = specs[i]
  var action: Callable
  match i:
   0:action = func():show_toast("点击一位小伙伴，再按右侧的摸摸它")
   1:action = func():Farm.care("feed")
   2:action = func():Farm.care("water")
   3:action = func():field_ui.open_fields()
   4:action = func():Farm.collect()
   _:action = toggle_shop
  if i in [3,5]:_shell_divider(row)
  var b:=button(row,s[0],action,s[1])
  if i in [1,4,5]:b.icon=load("res://assets/ui/%s.svg"%s[1])
  _shell_button(b,Vector2(99 if i==5 else 83,43),Color("ffda91") if i==5 else (HUD_LEAF if i in [3,4] else Color.TRANSPARENT))
  b.tooltip_text=s[2]
  b.name=["Pet","Feed","Water","Plant","Harvest","Shop"][i]
 side_tools=VBoxContainer.new()
 side_tools.name="RanchTools"
 dashboard.add_child(side_tools)
 side_tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
 side_tools.grow_horizontal=Control.GROW_DIRECTION_BEGIN
 side_tools.grow_vertical=Control.GROW_DIRECTION_BEGIN
 side_tools.offset_left=-HUD_EDGE
 side_tools.offset_right=-HUD_EDGE
 side_tools.offset_top=-32
 side_tools.offset_bottom=-32
 side_tools.add_theme_constant_override("separation",5)
 _shell_strip(side_tools)
 button(side_tools,"",func():zoom_requested.emit(-2.0),"zoom_in").tooltip_text="放大 · 滚轮向上"
 button(side_tools,"",func():zoom_requested.emit(2.0),"zoom_out").tooltip_text="缩小 · 滚轮向下"
 button(side_tools,"",func():reset_requested.emit(),"reset").tooltip_text="回到牧场全景 · Home"
 # Always visible even while mouse-look owns the pointer.
 field_toggle=OptionButton.new()
 field_toggle.name="FieldModeToggle"
 dashboard.add_child(field_toggle)
 for label in ["观景","第三人称","第一人称"]:field_toggle.add_item("视角 · "+label)
 field_toggle.item_selected.connect(func(index:int):
  get_parent().choose_play_view(index)
  update_view_choice())
 field_toggle.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 field_toggle.offset_left=-178.;field_toggle.offset_right=-18.
 field_toggle.offset_top=80.;field_toggle.offset_bottom=122.
 field_toggle.grow_horizontal=Control.GROW_DIRECTION_BEGIN
 _shell_button(field_toggle,Vector2(160,42),HUD_LEAF)
 field_toggle.tooltip_text="唯一视角切换按钮 · 第一人称按 Esc 释放鼠标"
 button(side_tools,"",func():desktop_requested.emit(),"pin").tooltip_text="桌面陪伴模式 · F8"
 button(side_tools,"",toggle_settings,"gear").tooltip_text="设置"
 button(side_tools,"",toggle_help,"help").tooltip_text="怎么玩"
 pause_button=button(side_tools,"",toggle_pause,"pause")
 pause_button.tooltip_text="暂停牧场 · P"
 for tool in side_tools.get_children():
  _shell_button(tool,Vector2(43,40),HUD_LEAF if tool==field_toggle else Color.TRANSPARENT)
 var hint:=text(dashboard,"视角按钮切换 · 滚轮缩放 · 中键平移 · 右键旋转",15,Color("fffbe8"))
 control_hint=hint
 hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
 hint.offset_left=-320;hint.offset_right=320
 hint.offset_top=-25;hint.offset_bottom=-3
 hint.add_theme_color_override("font_shadow_color",Color("233528cf"))
 hint.add_theme_constant_override("shadow_outline_size",3)
 hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func _task_card() -> void:
 tutorial=panel(dashboard,Vector2(236,0))
 tutorial.name="DailyNote"
 tutorial.add_theme_stylebox_override("panel",_shell_frame(HUD_PAPER,16,12,12))
 tutorial.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
 tutorial.grow_vertical=Control.GROW_DIRECTION_BEGIN
 tutorial.offset_left=HUD_EDGE
 tutorial.offset_right=HUD_EDGE+236
 tutorial.offset_top=-110
 tutorial.offset_bottom=-110
 var v:=VBoxContainer.new()
 v.add_theme_constant_override("separation",6)
 tutorial.add_child(v)
 # Optional shortcuts come and go. Keep the bottom edge
 # fixed rather than drifting upward a row each time a line disappears.
 tutorial.minimum_size_changed.connect(func():
  tutorial.offset_top=tutorial.offset_bottom-tutorial.get_combined_minimum_size().y
 )
 daily_heading=text(v,"今天的牧场",17,HUD_INK)
 build_shortcut=button(v,"开荒手账 · B",func():buildings.open(),"leaf")
 _shell_button(build_shortcut,Vector2(0,36),HUD_LEAF)
 build_shortcut.name="OpenStarterConstruction"
 business_shortcut=button(v,"接单赚钱",func():journal_ui.open_orders(),"basket")
 _shell_button(business_shortcut,Vector2(0,36),Color("faebc9"))
 business_shortcut.name="OpenFarmBusiness"
 task_label=text(v,"三件小事 · 奖励 80 金币",15,INK)
 task_detail=text(v,"○ 添粮   ○ 加水   ○ 收获",15,HUD_INK)
 ready_label=text(v,"可以收获啦",15,Color("4d6b40"))
 performance_label=text(dashboard,"",13,Color("e6efd8"))
 performance_label.position=Vector2(HUD_EDGE,214)
 performance_label.visible="--show-performance" in OS.get_cmdline_user_args()

func _animal_card() -> void:
 detail=panel(dashboard,Vector2(316,0));detail.name="AnimalCompanionCard"
 detail.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT);detail.grow_horizontal=Control.GROW_DIRECTION_BEGIN
 detail.offset_left=-408;detail.offset_right=-92;detail.offset_top=153
 var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;detail.add_child(scroll)
 var v:=VBoxContainer.new();v.custom_minimum_size.x=276;v.size_flags_horizontal=Control.SIZE_EXPAND_FILL;v.add_theme_constant_override("separation",10);scroll.add_child(v)
 var top:=HBoxContainer.new();top.add_theme_constant_override("separation",9);v.add_child(top)
 animal_portrait=icon(top,"animal_cow",80);animal_portrait.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var name_column:=VBoxContainer.new();name_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top.add_child(name_column)
 animal_title=text(name_column,"奶牛",24);animal_nickname=text(name_column,"名字：牛奶糖",13,MUTED)
 button(name_column,"改昵称",func():actions.open_rename(selected_id),"",Vector2(100,30))
 var close:=button(top,"",func():select_animal(-1),"close",Vector2(33,33))
 _shell_button(close,Vector2(33,33),HUD_LEAF)
 close.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 close.tooltip_text="收起伙伴资料"
 appearance_label=text(v,"",13,MUTED)
 activity=text(v,"",14,GREEN);activity.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;activity.custom_minimum_size.x=270
 hunger=_meter(v,"饱食",Color("b5bf81"));thirst=_meter(v,"饮水",Color("a4c7c5"));bond=_meter(v,"亲密",Color("d2aaa0"))
 var care:=HBoxContainer.new();care.add_theme_constant_override("separation",8);v.add_child(care)
 button(care,"添食槽",func():Farm.care("feed"),"hay",Vector2(130,36));button(care,"添清水",func():Farm.care("water"),"water",Vector2(130,36))
 button(v,"摸摸它 · 亲密 +5",func():pet_requested.emit(selected_id),"heart",Vector2(274,40))
 collect_button=button(v,"收下产物",_collect_action,"basket",Vector2(274,43))
 process_button=button(v,"送去加工",func():actions.open_slaughter(selected_id),"basket",Vector2(274,40))
 transfer_button=button(v,"篮球鸡转会",func():actions.open_transfer(selected_id),"coin",Vector2(274,40))
 breed_button=button(v,"照料繁育 · 迎接小兔",func():Farm.breed_rabbits(),"heart",Vector2(274,40))
 outing_button=button(v,"出门找小收获",func():companion_requested.emit(selected_id),"paw",Vector2(274,43))
 detail.hide()

func _meter(parent: Node,label: String,color: Color) -> ProgressBar:
 var v := VBoxContainer.new()
 v.add_theme_constant_override("separation",3)
 parent.add_child(v)
 text(v,label,12,MUTED)
 var bar := ProgressBar.new()
 bar.custom_minimum_size.y = 14
 bar.show_percentage = true
 bar.add_theme_font_size_override("font_size",11)
 var track:=StyleBoxFlat.new();track.bg_color=Color("e7e9d9");track.set_corner_radius_all(5)
 bar.add_theme_stylebox_override("background",track)
 var fill := StyleBoxFlat.new()
 fill.bg_color = color
 fill.set_corner_radius_all(5)
 bar.add_theme_stylebox_override("fill",fill)
 v.add_child(bar)
 return bar

func _modals() -> void:
 _modal_backdrop=ColorRect.new()
 _modal_backdrop.name="FarmModalScrim"
 _modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _modal_backdrop.color=Color("202c2380")
 _modal_backdrop.mouse_filter=Control.MOUSE_FILTER_STOP
 _modal_backdrop.z_index=90
 root.add_child(_modal_backdrop)
 _modal_backdrop.hide()
 _modal_backdrop.visibility_changed.connect(_modal_layer_changed)
 _modal_backdrop.gui_input.connect(func(e):
  if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
   _modal_backdrop.accept_event()
   close_modals())
 shop = panel(root,Vector2(790,610))
 shop.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 shop.offset_left = -395
 shop.offset_right = 395
 shop.offset_top = -305
 shop.offset_bottom = 305
 var v := VBoxContainer.new()
 v.add_theme_constant_override("separation",16)
 shop.add_child(v)
 var title_row := HBoxContainer.new()
 v.add_child(title_row)
 icon(title_row,"shop",33)
 var l := text(title_row,"牧场小商店",25)
 l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 button(title_row,"",close_modals,"close",Vector2(36,36))
 var tabs := HBoxContainer.new()
 tabs.add_theme_constant_override("separation",10)
 v.add_child(tabs)
 for i in 3:
  var tab:=_farm_tab(tabs,["领养伙伴","农场补给","货仓与出货"][i],func():_shop_tab=i;_refresh_shop())
  _shop_tabs.append(tab)
 var scroll := ScrollContainer.new()
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 v.add_child(scroll)
 shop_body = VBoxContainer.new()
 shop_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 shop_body.add_theme_constant_override("separation",10)
 scroll.add_child(shop_body)
 _shop_notice=text(v,"",15,Color("4d684c"))
 _shop_notice.name="FarmShopNotice"
 _shop_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _shop_notice.custom_maximum_size.x=680.
 _shop_notice.hide()
 shop_footer=VBoxContainer.new();shop_footer.add_theme_constant_override("separation",8);v.add_child(shop_footer)
 shop.hide()
 _build_settings()
 _build_help()

func _build_help() -> void:
 help_panel=panel(root,Vector2(660,560))
 help_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 help_panel.offset_left=-330;help_panel.offset_right=330
 help_panel.offset_top=-280;help_panel.offset_bottom=280
 var stack:=VBoxContainer.new()
 stack.add_theme_constant_override("separation",12)
 help_panel.add_child(stack)
 var header:=HBoxContainer.new()
 stack.add_child(header)
 var copy:=VBoxContainer.new()
 copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 header.add_child(copy)
 text(copy,"农场操作手册",25)
 text(copy,"按用途找快捷键，不必一口气记完。",15,MUTED)
 var close:=button(header,"",close_modals,"close",Vector2(36,36))
 close.focus_mode=Control.FOCUS_ALL
 close.tooltip_text="关闭手册 · Esc"
 var scroll:=ScrollContainer.new()
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 stack.add_child(scroll)
 var body:=VBoxContainer.new()
 body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 body.add_theme_constant_override("separation",10)
 scroll.add_child(body)
 _help_chapter(body,"走一走","WASD 移动 · 空格跳跃 · E 互动\n右上角视角按钮选择观景、第三人称、第一人称；第一人称 Esc 释放鼠标，点击空白处继续环顾。\n观景时用滚轮缩放、中键平移、右键旋转。")
 _help_chapter(body,"照料农场","点击田畦播种、浇水、收获；杂草与小虫可逐个点击清理。\n实地靠近农场动物按 T 打开互动；第一人称先对准动物。第一人称对准鸡、雏鸡、鸭或兔按 F 抱起，再按 F 或右键轻放；Shift＋左键伸脚让路。\n第三人称 Shift＋左键可请挡路的小动物让开；Ctrl＋左键查看资料。奶牛可挤奶，绵羊可剪毛。")
 _help_chapter(body,"把地方布置成自己的样子","B 开荒手账 · G 庭院工坊 · F9 搬迁建筑\n工地蓝图台旁按 E 打开施工详情；在庭院可铺路、摆设、建花房。\n点击皮卡可选车型，从货仓装车出售。")
 _help_chapter(body,"发现与休息","F1 牧场 · F2 近看 · F3 农田 · F5 林间 · F6 全景。F4 打开图鉴。\n实地近看生灵或风景时按 N 写生；鱼咬钩时左键提竿，按住加力，松开卸力。\nF8 桌面小窗 · F11 全屏 · V 静赏 · Tab 隐藏界面 · P 暂停。")
 help_panel.hide()

func _help_chapter(parent: Node,title: String,description: String) -> void:
 var surface:=panel(parent)
 var paper:=style(Color("f3f3e4"),12,Color("dce0ce"))
 paper.shadow_size=0
 surface.add_theme_stylebox_override("panel",paper)
 var stack:=VBoxContainer.new()
 surface.add_child(stack)
 text(stack,title,17)
 var label:=text(stack,description,15,MUTED)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 label.custom_maximum_size.x=548.

func _refresh_shop() -> void:
 _mark_tab(_shop_tabs,_shop_tab)
 var stamp=JSON.stringify([_shop_tab,Farm.inventory,Farm.inventory_lots,Farm.coins,Farm.feed,Farm.seeds,Farm.day,Farm.decorations,Farm.animals.map(func(a):return [a["type"],a.get("variant",""),a.get("outpost","")]),Farm.delivery.is_empty(),Farm.plots.size(),Farm.resident_capacity(),Farm.construction.data()["levels"],Farm.pickup.data()])
 if stamp==_shop_stamp:return
 _shop_stamp=stamp
 for c in shop_footer.get_children():
  shop_footer.remove_child(c);c.queue_free()
 for c in shop_body.get_children():
  shop_body.remove_child(c)
  c.queue_free()
 if _shop_tab == 0:
  text(shop_body,"牧场伙伴 %d / %d · 畜棚每圈 %d 位 · 鸡舍 %d 位" % [Farm.animals.size(),Farm.resident_capacity(),Farm.habitat_capacity("cow"),Farm.habitat_capacity("chicken")],14,MUTED)
  var grid := GridContainer.new()
  grid.columns = 3
  grid.add_theme_constant_override("h_separation",11)
  grid.add_theme_constant_override("v_separation",11)
  shop_body.add_child(grid)
  text(shop_body,"随机毛色：原生 60% · 奶油 25% · 雾蓝 10% · 花斑 4% · 月光 1%",13,MUTED)
  button(shop_body,"打开异色手帐与 3D 毛色预览",func():actions.open_guide(),"paw",Vector2(710,38))
  for key in Farm.CATALOG:
   if key=="goata":continue
   var d: Dictionary = Farm.CATALOG[key]
   var card := panel(grid,Vector2(230,174))
   card.add_theme_stylebox_override("panel",style(Color("f0f0de"),13,Color("dce1ca")))
   var vv := VBoxContainer.new()
   vv.add_theme_constant_override("separation",6)
   card.add_child(vv)
   var row := HBoxContainer.new()
   vv.add_child(row)
   var thumb := TextureRect.new()
   thumb.texture = Cartoon.texture("animal_"+key)
   thumb.custom_minimum_size = Vector2(82,82)
   thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
   thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
   row.add_child(thumb)
   var names := VBoxContainer.new()
   row.add_child(names)
   text(names,d["name"],19)
   var owned := 0
   for a in Farm.animals:
    if a["type"] == key:owned += 1
   text(names,"已陪伴 %d 位\n住处 %d / %d" % [owned,Farm.habitat_count(key),Farm.habitat_capacity(key)],12,MUTED)
   var ranch_full:bool=Farm.animals.size()>=Farm.resident_capacity()
   var full:bool=ranch_full or Farm.habitat_count(key)>=Farm.habitat_capacity(key)
   var unbuilt:=Farm.habitat_capacity(key)==0
   var adopt:=button(vv,"住处待建" if unbuilt else ("牧场已满" if ranch_full else ("住处已满" if full else "%d 金币 · 领养" % d["price"])),func():_adopt(key),"coin",Vector2(190,35))
   adopt.disabled=full or (key=="milk_goat" and not Farm.fields.is_open(Farm.fields.EXTENSION))
   if key=="milk_goat":
    adopt.name="AdoptMilkGoat"
    if not Farm.fields.is_open(Farm.fields.EXTENSION):adopt.text="扩建田解锁后领养"
 elif _shop_tab == 1:
  _supply_row("牧草补给","香香的干草，60 份",18,func():Farm.buy_supply("feed"),"hay")
  _supply_row("蔬菜种子","菜园与幻想作物共用，12 颗",12,func():Farm.buy_supply("seed"),"seed")
  _supply_row("晚风小夜灯","门前添上四盏暖灯，夜晚自动亮起",90,func():Farm.buy_decoration("lanterns"),"moon",Farm.decorations["lanterns"])
  _supply_row("门前小花境","让回家的小路开满雏菊",65,func():Farm.buy_decoration("garden"),"leaf",Farm.decorations["garden"])
  button(shop_body,"庭院工坊   ·   试摆装饰、铺路、建花房",func():get_parent().building_editor.open_yard(1),"leaf",Vector2(710,42))
 else:
  var count:=0
  var grid:=GridContainer.new();grid.columns=3
  grid.add_theme_constant_override("h_separation",10);grid.add_theme_constant_override("v_separation",10)
  shop_body.add_child(grid)
  for key in Farm.PRODUCTS:
   var n:=int(Farm.inventory.get(key,0))
   if n<=0:continue
   var card:=panel(grid,Vector2(230,120));card.add_theme_stylebox_override("panel",style(Color("f5eed9"),16,Color("e0d5b7")))
   var content:=VBoxContainer.new();content.add_theme_constant_override("separation",4);card.add_child(content)
   var row:=HBoxContainer.new();row.add_theme_constant_override("separation",8);content.add_child(row)
   Cartoon.picture(row,key,Vector2(58,58))
   var names:=VBoxContainer.new();row.add_child(names)
   text(names,Farm.PRODUCTS[key]["name"],17)
   text(names,"已收好  × %d"%n,13,MUTED)
   var batch_note=text(content,Farm.lots.note(key),12,MUTED);batch_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;batch_note.custom_minimum_size.x=190
   var price:=HBoxContainer.new();content.add_child(price)
   Cartoon.picture(price,"coin",Vector2(22,22))
   text(price,"共 %d 金币 · 基价 %d"%[Farm.lots.value(key,Farm.inventory_lots.get(key,[])),Farm.unit_price(key)],16,GREEN)
   count+=n
  if count==0:
   Cartoon.picture(shop_body,"warehouse",Vector2(160,120))
   var empty:=text(shop_body,"仓库里还空着，下一次收获正在路上。",17,MUTED);empty.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  var shipping:=not Farm.delivery.is_empty()
  var quote: Dictionary=Farm.pickup.preview_bulk()
  var dispatch:=button(shop_footer,"运送中 · %.1f 秒后结算"%float(Farm.delivery.get("seconds",0)) if shipping else "装车出售 %d 份 · +%d 金币"%[quote["units"],quote["value"]],func():Farm.dispatch_delivery();_refresh_shop(),"coin",Vector2(710,52))
  dispatch.name="WarehouseDispatch"
  dispatch.disabled=shipping or int(quote["value"])<=0
  text(shop_footer,"%s · 每趟 %d 份 · %.1f 秒送达 · 此单油费 %d 金币"%[Farm.pickup.vehicle()["name"],Farm.pickup.capacity(),Farm.pickup.seconds(),quote["fuel_cost"]],14,MUTED)

func _adopt(type: String) -> void:
 if Farm.buy(type):
  var a: Dictionary=Farm.animals.back()
  show_toast("欢迎 %s · %s"%[a["name"],Farm.Coats.NAMES[Farm.Coats.index(a)]])
  get_parent().harvest_fx.welcome(type)
 _refresh_shop()

func _supply_row(title: String,description: String,price: int,action: Callable,ico: String,owned: bool = false) -> void:
 var p := panel(shop_body,Vector2(710,88))
 p.add_theme_stylebox_override("panel",style(Color("f1f0df"),13,Color("dce1ca")))
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation",15)
 p.add_child(row)
 icon(row,ico,56)
 var v := VBoxContainer.new()
 v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 row.add_child(v)
 text(v,title,18)
 text(v,description,12,MUTED)
 var b := button(row,"已摆好" if owned else "%d 金币" % price,func():action.call();_refresh_shop(),"coin",Vector2(124,40))
 b.disabled = owned

func _build_settings() -> void:
 settings=panel(root,Vector2(548,604))
 settings.name="FarmSettings"
 settings.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 settings.offset_left=-274;settings.offset_right=274
 settings.offset_top=-302;settings.offset_bottom=302
 var shell:=VBoxContainer.new()
 shell.add_theme_constant_override("separation",12)
 settings.add_child(shell)
 var header:=HBoxContainer.new()
 shell.add_child(header)
 var labels:=VBoxContainer.new()
 labels.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 labels.add_theme_constant_override("separation",1)
 header.add_child(labels)
 text(labels,"牧场设置",28)
 text(labels,"调整这座小农场的样子与声音。",15,MUTED)
 var close:=button(header,"",close_modals,"close",Vector2(36,36))
 close.name="CloseFarmSettings"
 close.tooltip_text="关闭设置 · Esc"
 close.focus_mode=Control.FOCUS_ALL
 var divider:=HSeparator.new()
 var rule:=StyleBoxLine.new()
 rule.color=Color("d8ddc7")
 divider.add_theme_stylebox_override("separator",rule)
 shell.add_child(divider)
 var tabs:=HBoxContainer.new()
 tabs.add_theme_constant_override("separation",7)
 shell.add_child(tabs)
 for i in 3:
  var tab:=_farm_tab(tabs,["显示","陪伴","天气"][i],_change_settings_tab.bind(i))
  tab.name="FarmSettingsTab%d"%i
  _settings_tabs.append(tab)
 settings_scroll=ScrollContainer.new()
 settings_scroll.name="FarmPreferencesScroll"
 settings_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 settings_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 settings_scroll.follow_focus=true
 shell.add_child(settings_scroll)
 var bar:=settings_scroll.get_v_scroll_bar()
 for state in ["scroll","grabber","grabber_highlight","grabber_pressed"]:
  var rail:=StyleBoxFlat.new()
  rail.set_corner_radius_all(3)
  rail.content_margin_left=3.;rail.content_margin_right=3.
  rail.bg_color=Color("e9ecd9") if state=="scroll" else (Color("afbd9d") if state=="grabber" else Color("8eaa77"))
  bar.add_theme_stylebox_override(state,rail)
 settings_body=VBoxContainer.new()
 settings_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 settings_body.add_theme_constant_override("separation",11)
 settings_scroll.add_child(settings_body)
 _settings_notice=text(shell,"",14,Color("785034"))
 _settings_notice.name="FarmSettingsNotice"
 _settings_notice.custom_maximum_size.x=456.
 _settings_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _settings_notice.hide()
 var save_card:=panel(shell)
 var skin:=style(Color("f0f2e2"),14,Color("d5dec4"))
 skin.shadow_size=0;skin.content_margin_top=10;skin.content_margin_bottom=10
 save_card.add_theme_stylebox_override("panel",skin)
 var notes:=VBoxContainer.new()
 notes.add_theme_constant_override("separation",4)
 save_card.add_child(notes)
 var actions_row:=HBoxContainer.new()
 actions_row.add_theme_constant_override("separation",8)
 notes.add_child(actions_row)
 _save_slot=text(actions_row,"",17)
 _save_slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _save_slot.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 _save_action=button(actions_row,"保存进度",_save_from_settings,"basket",Vector2(127,34))
 _save_action.name="SaveGameNow"
 _save_action.focus_mode=Control.FOCUS_ALL
 _save_status=text(notes,"",16)
 _save_status.name="SaveGameStatus"
 _save_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _save_status.custom_maximum_size.x=432.
 _save_stamp=text(notes,"",14,Color("506448"))
 _save_stamp.name="SaveGameStamp"
 settings.hide()

func _save_from_settings() -> void:
 Farm.save_game()
 _refresh_save_status()

func _refresh_save_status() -> void:
 if not is_instance_valid(_save_status):return
 _save_slot.text="存档  ·  "+("调试档" if Farm.single_debug_slot else ("开荒档" if Farm.homestead_slot() else "日常档"))
 # Save state is read directly from the active slot.
 var blocked:=Farm.save_blocked()
 _save_action.disabled=blocked
 _save_status.text=Farm.save_status_text()
 _save_status.add_theme_color_override("font_color",Color("8b5037") if blocked else INK)
 var epoch:=Farm.last_saved_at
 if blocked:
  _save_stamp.text="本次进度不写入原档。请检查存档文件和游戏版本。"
 elif epoch>0.:
  var stamp:=Time.get_datetime_dict_from_unix_time(int(epoch)+int(Time.get_time_zone_from_system()["bias"])*60)
  _save_stamp.text="上次写入  %02d-%02d  %02d:%02d:%02d"%[stamp.month,stamp.day,stamp.hour,stamp.minute,stamp.second]
 else:
  _save_stamp.text="尚无可显示的保存时间"

func _farm_tab(parent: Node,title: String,action: Callable) -> Button:
 var tab:=button(parent,title,action,"",Vector2(108,38))
 tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 tab.focus_mode=Control.FOCUS_ALL
 tab.toggle_mode=true
 var selected:=style(Color("dce9d2"),9,Color("9aad8e"))
 selected.shadow_size=0
 tab.add_theme_stylebox_override("pressed",selected)
 tab.add_theme_color_override("font_pressed_color",Color("23412e"))
 tab.add_theme_color_override("font_hover_pressed_color",Color("23412e"))
 return tab

func _mark_tab(tabs: Array[Button],current: int) -> void:
 for i in tabs.size():tabs[i].set_pressed_no_signal(i==current)

func _change_settings_tab(index: int) -> void:
 if index==_settings_tab:
  _mark_tab(_settings_tabs,_settings_tab)
  return
 _settings_tab=index
 settings_scroll.scroll_vertical=0
 _settings_notice.hide()
 _refresh_settings()

func _preference_group(title: String,paragraph: String) -> VBoxContainer:
 var surface:=panel(settings_body)
 var paper:=style(Color("f3f3e5"),12,Color("d9decb"))
 paper.shadow_size=0
 paper.content_margin_left=13.;paper.content_margin_right=13.
 paper.content_margin_top=10.;paper.content_margin_bottom=10.
 surface.add_theme_stylebox_override("panel",paper)
 var stack:=VBoxContainer.new()
 stack.add_theme_constant_override("separation",6)
 surface.add_child(stack)
 text(stack,title,18)
 var label:=text(stack,paragraph,14,MUTED)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 label.custom_maximum_size.x=450.
 return stack

func _preference_button(parent: Node,title: String,action: Callable,art: String="") -> Button:
 var control:=button(parent,title,action,art,Vector2(104,37))
 control.focus_mode=Control.FOCUS_ALL
 control.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 return control

func _set_farm_quality(next: int) -> void:
 if Farm.quality!=next:
  Farm.quality=next
  quality_changed.emit()
 _refresh_settings()

func _refresh_settings() -> void:
 _mark_tab(_settings_tabs,_settings_tab)
 for c in settings_body.get_children():
  settings_body.remove_child(c)
  c.queue_free()
 match _settings_tab:
  0:
   var display:=_preference_group("画质","高清保留细腻光影；轻盈降低持续运行的负担。")
   var quality_row:=HBoxContainer.new()
   quality_row.add_theme_constant_override("separation",8)
   display.add_child(quality_row)
   _farm_tab(quality_row,"高清画面",_set_farm_quality.bind(1)).set_pressed_no_signal(Farm.quality==1)
   _farm_tab(quality_row,"轻盈画面",_set_farm_quality.bind(0)).set_pressed_no_signal(Farm.quality!=1)
   var rate:=_preference_group("帧率上限","请选择适合你的流畅度与功耗。")
   var rate_row:=HBoxContainer.new()
   rate_row.add_theme_constant_override("separation",7)
   rate.add_child(rate_row)
   for cap in Farm.FRAME_LIMITS:
    var rate_button:=_farm_tab(rate_row,"%d FPS"%cap,_set_frame_limit.bind(cap))
    rate_button.name="FrameLimit%d"%cap
    rate_button.set_pressed_no_signal(Farm.frame_limit==cap)
   _preference_button(settings_body,"切换屏幕模式 · F11",func():close_modals();fullscreen_requested.emit(),"zoom_in").name="ToggleFarmFullscreen"
  1:
   var sounds:=_preference_group("声音与来信","只调整提醒，不影响农场日期与工作进度。")
   var notices:=HBoxContainer.new()
   notices.add_theme_constant_override("separation",8)
   sounds.add_child(notices)
   _preference_button(notices,"声音：已关闭" if Farm.muted else "声音：开启",func():Farm.muted=not Farm.muted;audio_changed.emit();_refresh_settings(),"mute" if Farm.muted else "sound").name="ToggleFarmSound"
   var comics:=_preference_button(notices,"小雀漫画：开" if meadow_dispatch.enabled() else "小雀漫画：关",meadow_dispatch.toggle,"leaf")
   comics.name="ToggleMeadowComics"
   comics.tooltip_text="报社小雀偶尔捎来一格漫画。照着收获，还有机会收到回信。"
   var desktop:=_preference_group("陪伴方式","透明小窗适合把农场留在桌面一角。")
   _preference_button(desktop,"切换桌面小窗 · F8",func():close_modals();desktop_requested.emit(),"pin").name="ToggleFarmDesktop"
   _preference_button(desktop,"重看开场 · 风从溪谷来",func():close_modals();get_parent().play_prologue(),"play").name="ReplayPrologue"
   if creator_ui:
    _preference_button(settings_body,"创建者模式 · F10",creator_ui.open).name="OpenCreatorMode"
  2:
   var sky:=_preference_group("时段","换个时段，看同一片田的不同光线。")
   var times:=HBoxContainer.new()
   times.add_theme_constant_override("separation",7)
   sky.add_child(times)
   for spec in [["午后",840.0],["黄昏",1110.0],["夜晚",1320.0]]:
    _preference_button(times,spec[0],func():Farm.minute=spec[1];Farm.changed.emit(), "sun" if spec[0]!="夜晚" else "moon")
   var rains:=_preference_group("天气","选择自然变化，或暂时留在喜欢的天气。")
   var weather_row:=HBoxContainer.new()
   weather_row.add_theme_constant_override("separation",7)
   rains.add_child(weather_row)
   for spec in [["晴天","sun"],["细雨","rain"],["自然","auto"]]:
    _preference_button(weather_row,spec[0],func():Farm.weather_mode=spec[1];Farm.weather="sun" if spec[1]=="auto" else spec[1];Farm.changed.emit(),"rain" if spec[1]=="rain" else "sun")
   var wind_label:=text(rains,"雨线方向：%d°"%Farm.rain_direction,14,MUTED)
   var wind:=HSlider.new()
   wind.name="RainDirection"
   wind.min_value=-55;wind.max_value=55;wind.step=1;wind.value=Farm.rain_direction
   wind.custom_minimum_size.y=26.
   rains.add_child(wind)
   wind.value_changed.connect(func(value):Farm.rain_direction=value;wind_label.text="雨线方向：%d°"%value)
   wind.drag_ended.connect(func(_changed):Farm.save_game())

func _set_frame_limit(cap: int) -> void:
 var previous:=Farm.frame_limit
 Farm.frame_limit=cap
 if not Farm.save_game():
  Farm.frame_limit=previous
  show_toast("帧率设置未写入存档，请重试。")
 _refresh_settings()

func _toast() -> void:
 toast = panel(root)
 toast.name = "FieldReceipt"
 var skin:=style(Color("fff9e9"),14,Color("cdd6b7"))
 skin.content_margin_left=16.;skin.content_margin_right=16.
 skin.content_margin_top=9.;skin.content_margin_bottom=9.
 toast.add_theme_stylebox_override("panel",skin)
 toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
 toast.anchor_left = .5
 toast.anchor_right = .5
 toast.anchor_top = 1
 toast.anchor_bottom = 1
 toast_label = text(toast,"",17)
 toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 toast_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 toast_label.add_theme_constant_override("line_spacing",3)
 toast.hide()

func show_toast(value: String) -> void:
 if creator_ui and creator_ui.is_open():return
 if settings.visible:
  _settings_notice.text=value
  _settings_notice.show()
  return
 if outpost_ui and outpost_ui.panel.is_visible_in_tree():
  outpost_ui.notice(value)
  return
 if journal_ui and journal_ui.panel.is_visible_in_tree():
  journal_ui.notice(value)
  return
 if buildings and buildings.panel.is_visible_in_tree():
  buildings.notice(value)
  return
 if shop.visible:
  _shop_notice.text=value
  _shop_notice.show()
  return
 if kitchen_ui and kitchen_ui.steps and kitchen_ui.steps.visible:return
 if kitchen_ui and kitchen_ui.panel and kitchen_ui.panel.visible:
  kitchen_ui.notice(value)
  return
 if field_ui and (field_ui.field_panel.visible or field_ui.plot_panel.visible):
  field_ui.notice(value)
  return
 if garage and garage.panel.visible:
  garage.notice(value)
  return
 toast_label.text = value
 _position_toast()
 toast_timer = 4.+minf(2.,maxf(0.,value.length()-32.)*.032)
 toast.show()
 toast.modulate.a = 1.0

func _position_toast() -> void:
 # Measure the same font and wrapping used by the notice. Grow up from
 # the safe lower anchor, clear of the hands, care bar and live target.
 var in_building: bool=is_instance_valid(buildings) and buildings.panel.visible
 var bottom: float=-45. if field_walk_active else (-2. if in_building else (-43. if watching() else -136.))
 # The care dock is hidden behind an animal card. Use the free lower margin
 # for incoming notices instead of covering the active choices.
 if actions and actions.dialog.visible:bottom=-18.
 var skin:=toast.get_theme_stylebox("panel")
 var margins:=skin.get_minimum_size()
 var font:=toast_label.get_theme_font("font")
 var size:=toast_label.get_theme_font_size("font_size")
 var flags:=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE|toast_label.autowrap_trim_flags
 var natural:=font.get_multiline_string_size(toast_label.text,HORIZONTAL_ALIGNMENT_CENTER,-1.,size,-1,flags)
 # On a small screen the open ledger and companion card can share the
 # lower third with a receipt. Keep the message in the live gap between
 # them; leave it centred whenever the original footprint already fits.
 var left:=24.
 var right:=root.size.x-24.
 if dashboard.visible:
  if management_scroll.visible:left=management_scroll.get_rect().end.x+HUD_GAP
  elif tutorial.visible:left=tutorial.get_rect().end.x+HUD_GAP
  if detail.visible:right=detail.position.x-HUD_GAP
  elif side_tools.visible:right=side_tools.position.x-HUD_GAP
 var limit:=clampf(right-left,166.,490.)
 var width:=clampf(ceilf(natural.x)+margins.x+6.,minf(166.,limit),limit)
 var content_width:=width-margins.x
 toast_label.custom_maximum_size.x=content_width
 var wrapped:=font.get_multiline_string_size(toast_label.text,HORIZONTAL_ALIGNMENT_CENTER,content_width,size,-1,flags)
 var lines:=maxf(1.,ceilf(wrapped.y/maxf(1.,font.get_height(size))))
 var height:=maxf(40.,ceilf(wrapped.y+margins.y+(lines-1.)*3.+4.))
 var start:=clampf((root.size.x-width)*.5,left,right-width)-root.size.x*.5
 toast.offset_left=start
 toast.offset_right=start+width
 toast.offset_top=bottom-height
 toast.offset_bottom=bottom

func select_animal(id: int) -> void:
 selected_id = id
 detail.visible = id >= 0
 refresh()
 if toast and toast.visible:_position_toast()

func refresh() -> void:
 if yard_shortcut and management_scroll.visible:_yard_hint()
 if not root:return
 build_shortcut.visible=not Farm.construction.built("coop") or not Farm.construction.built("house")
 if journal_button:
  journal_button.text="订单与布置"
  journal_button.tooltip_text="牧场等级 %d · 查看订单、成长与庭院布置。"%Farm.journey.level()
 money.text = _ledger_number(Farm.coins)
 supplies.text = _ledger_number(Farm.feed)
 seed_stock.text = _ledger_number(Farm.seeds)
 clock_label.text = "%02d:%02d" % [int(int(Farm.minute)/60.0),int(Farm.minute)%60]
 day_label.text="第 %d 天 · %s"%[Farm.day,"雨天" if Farm.weather=="rain" else ("夜晚" if Farm.is_night() else "晴天")]
 weather_icon.texture = load("res://assets/ui/%s.svg" % ("rain" if Farm.weather == "rain" else ("moon" if Farm.is_night() else "sun")))
 task_detail.text = "%s 添粮   %s 加水   %s 收获" % ["●" if Farm.tasks["feed"] else "○","●" if Farm.tasks["water"] else "○","●" if Farm.tasks["harvest"] else "○"]
 task_detail.visible=not Farm.tasks["reward"]
 task_label.visible=task_detail.visible
 var available:=Farm.ready_count()
 ready_label.text = "%d 份小确幸可以收获" % available if available > 0 else "食槽 %d%%  ·  清水 %d%%" % [Farm.food,Farm.water]
 var warning:=Farm.supply_warning()
 if warning!="":ready_label.text=warning
 elif Farm.yard.nursery.phase()==3:ready_label.text="花房已开花  ·  按 G 收花"
 ready_label.add_theme_color_override("font_color",Color("964d28") if warning!="" else Color("4d6b40"))
 if watching():_sync_watch(warning)
 pause_button.icon = load("res://assets/ui/play.svg" if Farm.paused else "res://assets/ui/pause.svg")
 if selected_id >= 0:
  var a := Farm.get_animal(selected_id)
  if not a.is_empty():
   animal_title.text = Farm.CATALOG[a["type"]]["name"]
   animal_nickname.text="名字："+a["name"]
   animal_portrait.texture=Cartoon.texture("animal_duckling" if a["type"]=="duck" and Farm.is_baby(a) else "animal_"+a["type"])
   if Farm.is_baby(a):animal_title.text+=" · 宝宝"
   appearance_label.text="毛色："+Farm.Coats.NAMES[Farm.Coats.index(a)]
   if a.get("hobby","")=="basketball":appearance_label.text+="\n爱好：打篮球 · 体育头条时可高价转会"
   transfer_button.visible=a["type"]=="chicken" and not Farm.is_baby(a) and a.get("hobby","")=="basketball"
   transfer_button.disabled=not Farm.delivery.is_empty()
   if transfer_button.visible:transfer_button.text="篮球鸡转会 · %d 金币"%Farm.market.animal_quote(a)
   hunger.tooltip_text="饱食 %d / 100"%a["hunger"];thirst.tooltip_text="饮水 %d / 100"%a["thirst"]
   process_button.visible=a["type"] in ["chicken","duck","cow"] and not Farm.is_baby(a)
   process_button.disabled=not Farm.can_process_animal(a)
   if process_button.visible:process_button.text=("送去加工 · 得到"+Farm.PRODUCTS[Farm.PROCESSING[a["type"]]["product"]]["name"]) if not process_button.disabled else "继续饲养 · 肉用成长 %d%%"%int(float(a.get("meat_age",0.))/Farm.PROCESSING[a["type"]]["seconds"]*100.)
   breed_button.visible=a["type"]=="rabbit" and not Farm.is_baby(a)
   breed_button.disabled=Farm.rabbit_breed_day==Farm.day or Farm.habitat_count("rabbit")>=6
   outing_button.visible=a["type"] in ["cat","dog"]
   outing_button.text=("查看今日出游 / 出发捕鱼" if a["type"]=="cat" else "查看今日出游 / 出发寻宝")
   hunger.value = a["hunger"]
   thirst.value = a["thirst"]
   bond.value = a["bond"]
   collect_button.text = "收下礼物  × %d" % int(a["ready"]) if int(a["ready"]) > 0 else "礼物还在准备中"
   collect_button.disabled = int(a["ready"]) <= 0
   collect_button.tooltip_text=Farm.production_note(a)
   var quantity=int(a.get("yield_ready",Farm.cultivation.animal_result(a)).get("amount",1))
   if a["type"]=="cow":collect_button.text="挤牛奶 × %d"%quantity if int(a["ready"])>0 else "牛奶还在准备中"
   elif a["type"]=="milk_goat":collect_button.text="收取山羊奶 × %d"%quantity if int(a["ready"])>0 else "山羊奶还在准备中"
   elif a["type"] in ["sheep","alpaca"]:collect_button.text="剪羊毛 × %d"%quantity if int(a["ready"])>0 else "绒毛正在长回来"
   elif a["type"] in ["pig","rabbit"]:
    collect_button.text="送去加工 · 得到"+("猪肉" if a["type"]=="pig" else "兔肉") if int(a["ready"])>0 else "育肥中 · %d%%"%int(float(a["progress"])*100)
    collect_button.tooltip_text="加工会让这位朋友离开牧场，操作前会再次确认。"
   if Farm.is_baby(a):collect_button.text="宝宝 · 成长 %d%%"%int(float(a.get("age_seconds",0.))/Farm.BABY_GROW_SECONDS*100.);collect_button.disabled=true
   elif a["type"] in ["cat","dog"]:collect_button.text="今天已带回小礼物" if int(a.get("adventure_day",-1))==Farm.day else ("溪边捕鱼中" if a["type"]=="cat" else "林间寻宝中");collect_button.disabled=true
   elif a["type"] in ["duck","chicken"]:
    collect_button.text="收起窝里的蛋 × %d"%int(a["ready"]) if int(a["ready"])>0 else "今天的蛋已收好" if int(a.get("produced_today",0))>=1 else "正在准备今天的蛋"
    collect_button.tooltip_text="也可以直接点击小屋的蛋。留蛋游玩约 8 分钟会尝试孵化；满员时保留鸡蛋。"

func _collect_action() -> void:
 var a:=Farm.get_animal(selected_id)
 if a.is_empty():return
 if a["type"] in ["pig","rabbit"]:actions.open_slaughter(selected_id)
 else:collect_requested.emit(selected_id)

func toggle_shop() -> void:
 var show_now := not shop.visible
 close_modals()
 if show_now:
  _shop_notice.hide()
  shop.show();present_panel(shop)
  _modal_backdrop.show()
  _refresh_shop()

func toggle_settings() -> void:
 var show_now := not settings.visible
 close_modals()
 if show_now:
  toast_timer=0.
  toast.hide()
  _settings_notice.hide()
  settings.show()
  _modal_backdrop.show()
  settings_scroll.scroll_vertical=0
  _refresh_settings()
  _refresh_save_status()

func update_view_choice() -> void:
 if not is_instance_valid(field_toggle):return
 var mode:int=get_parent().selected_view
 field_toggle.select(mode)
 field_toggle.tooltip_text="选择观景、第三人称或第一人称 · 第一人称按 Esc 释放鼠标"

func set_field_mode(active: bool, first_person: bool=false) -> void:
 # The pointer is reserved for looking; stop advertising clickable controls.
 var walk:=active and first_person
 if walk and not field_walk_active:
  for button_group in [view_toggle,view_strip,management_toggle,care_dock,side_tools,tutorial]:
   _walk_controls[button_group]=button_group.visible
   button_group.hide()
 elif not walk and field_walk_active:
  for button_group in _walk_controls:
   button_group.visible=_walk_controls[button_group]
  _walk_controls.clear()
 field_walk_active=walk
 _position_toast()
 update_view_choice()
 control_hint.add_theme_color_override("font_outline_color",Color("263833ed"))
 control_hint.add_theme_constant_override("outline_size",4 if field_walk_active else 0)
 var player:=get_parent().get("field_control") as Node3D
 if active and player and player.world.lake_harbor.field==player:
  control_hint.text="WASD 划船 · 鼠标环顾 · Esc 释放鼠标" if field_walk_active else "WASD 划船 · E 选钓点 · F 回港"
 elif active and player and player.shore.wet():
  control_hint.text="WASD 移动 · 鼠标环顾 · Esc 释放鼠标" if field_walk_active else "WASD 移动 · 视角按钮"
 elif field_walk_active and player and player.rest.active():
  control_hint.text="庭院休憩 · 鼠标环顾 · E / 移动起身"
  # The mode-entry shortcut hint is obsolete once seated. Do not discard
  # any real sale, construction, or saving notice that may replace it.
  if toast_label.text.begins_with("实地操作 · WASD 移动 · 空格跳跃"):
   toast_timer=0.
   toast.hide()
 elif field_walk_active:
  control_hint.text="芽芽漫步 · 鼠标环顾 · E / 左键互动 · Esc 释放鼠标"
 elif active:
  control_hint.text="WASD 移动 · 空格跳跃 · E 互动 · 视角按钮"
 else:
  control_hint.text="视角按钮切换 · 滚轮缩放 · 中键平移 · 右键旋转"

func toggle_help() -> void:
 var show_now := not help_panel.visible
 close_modals()
 if show_now:
  help_panel.show()
  _modal_backdrop.show()

func close_modals() -> void:
 var garden:=root.get_node_or_null("CourtyardFlowers") as Control
 if garden:garden.hide()
 if creator_ui:creator_ui.close()
 dismiss_navigation()
 shop.hide()
 settings.hide()
 help_panel.hide()
 if actions:actions.close()
 if field_ui:field_ui.close()
 if journal_ui:journal_ui.panel.hide()
 if order_field_planner:order_field_planner.panel.hide()
 if outpost_ui:outpost_ui.panel.hide()
 if town_ui:town_ui.panel.hide();town_ui.market_panel.hide()
 if kitchen_ui:
  if kitchen_ui.steps and kitchen_ui.steps.visible:kitchen_ui.steps.cancel()
  kitchen_ui.panel.hide()
 var fishing: Node3D=get_parent().fishing
 if fishing and fishing.ui:fishing.ui.book.hide();fishing.ui.merchant.hide()
 if buildings:buildings.panel.hide()
 if garage:garage.panel.hide()
 _modal_backdrop.hide()
 call_deferred("_fit_layout")

func dismiss_navigation() -> void:
 if management_scroll and management_scroll.visible:set_management(false)
 if view_strip:view_strip.hide()

func navigation_open() -> bool:
 return view_strip.visible or (management_scroll!=null and management_scroll.visible)

func modal_open() -> bool:
 var garden:=root.get_node_or_null("CourtyardFlowers") as Control
 if garden and garden.visible:return true
 var fishing: Node3D=get_parent().fishing
 if (buildings and buildings.panel.visible) or (garage and garage.panel.visible):return true
 if creator_ui and creator_ui.is_open():return true
 if outpost_ui and outpost_ui.panel.visible:return true
 if order_field_planner and order_field_planner.panel.visible:return true
 return (fishing and fishing.ui and (fishing.ui.book.visible or fishing.ui.merchant.visible)) or (kitchen_ui!=null and kitchen_ui.panel.visible) or (town_ui!=null and (town_ui.panel.visible or town_ui.market_panel.visible)) or (journal_ui!=null and journal_ui.panel.visible) or (actions!=null and actions.is_open()) or shop.visible or settings.visible or help_panel.visible or (field_ui!=null and (field_ui.field_panel.visible or field_ui.plot_panel.visible or field_ui.book_panel.visible))

func toggle_pause() -> void:
 Farm.paused = not Farm.paused
 show_toast("牧场暂停了，按 P 继续" if Farm.paused else "小日子继续慢慢过")
 refresh()

func _process(delta: float) -> void:
 # A world route (E or a click in an external panel) can open a paper
 # window after Tab hid the HUD. Never trap it in an invisible modal.
 if is_instance_valid(_modal_backdrop) and _modal_backdrop.visible and not root.visible:
  root.show()
 _update_quiet_hud(delta)
 if toast_timer > 0:
  toast_timer -= delta
  toast.modulate.a = minf(1.0,toast_timer*2)
  if toast_timer <= 0:toast.hide()
 _refresh_elapsed += delta
 if _refresh_elapsed > 1.0:
  _refresh_elapsed = 0.0
  if shop.visible and _shop_tab==2:
   _refresh_shop()
   var dispatch=shop.find_child("WarehouseDispatch",true,false)
   if dispatch and not Farm.delivery.is_empty():dispatch.text="运送中 · %.1f 秒后结算"%float(Farm.delivery["seconds"])
  performance_label.text = "%d FPS  ·  %d 位小伙伴" % [Engine.get_frames_per_second(),Farm.animals.size()]

func _toggle_views() -> void:
 if management_scroll.visible:set_management(false)
 view_strip.visible=not view_strip.visible
 if view_strip.visible:
  _fit_management()
  preload("res://scripts/ui_motion.gd").paper(view_strip)
 _views_idle=0.
 _hud_idle=0.

func _input(event: InputEvent) -> void:
 if event is InputEventMouseButton or event is InputEventKey:_hud_idle=0.0

func _update_quiet_hud(delta: float) -> void:
 if not root or not care_dock:return
 if _watch_mode:
  var fishing: Node3D=get_parent().fishing
  _watch_bar.visible=not modal_open() and not _modal_backdrop.visible and (not fishing or fishing.stage==fishing.Stage.IDLE)
  return
 if _modal_backdrop.visible:return
 _hud_idle+=delta;_views_idle+=delta
 var mouse:=root.get_global_mouse_position()
 if view_strip.get_global_rect().grow(14).has_point(mouse) or view_toggle.get_global_rect().grow(10).has_point(mouse):_views_idle=0.0
 if _views_idle>6.0:view_strip.hide()
 var idle: bool=_hud_idle>4.0 and not modal_open()
 if _quiet_watch.is_empty():_quiet_watch=[care_dock,side_tools,tutorial]
 for node in _quiet_watch:
  var near: bool=node.get_global_rect().grow(20).has_point(mouse)
  var target:=1.0 if near or not idle or node==tutorial else .86
  node.modulate.a=move_toward(node.modulate.a,target,delta*4.5)
 for node in _quiet_panels:node.modulate.a=move_toward(node.modulate.a,.94 if idle else 1.0,delta*3.0)
 var nav_alpha:=.92 if idle and not navigation_open() else 1.
 for trigger in [view_toggle,management_toggle]:
  trigger.modulate.a=move_toward(trigger.modulate.a,nav_alpha,delta*3.)
