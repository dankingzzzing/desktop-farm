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
const INK := Color("3e574d")
const MUTED := Color("81917e")
const PAPER := Color("fcf9ed")
const GREEN := Color("7c9667")
var root: Control
var dashboard: Control
var _watch_bar: PanelContainer
var _watch_clock: Label
var _watch_weather: TextureRect
var _watch_notice: Label
var money: Label
var supplies: Label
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
var moonrise: ColorRect
var moon_shortcut: Button
var build_shortcut: Button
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
var settings: PanelContainer
var settings_body: VBoxContainer
var settings_scroll: ScrollContainer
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
var journal_ui: Node
var outpost_ui: Node
var journal_button: Button
var field_ui: Node
var creator_ui: Node
var view_strip: HBoxContainer
var view_toggle: Button
var care_dock: PanelContainer
var field_toggle: Button
var control_hint: Label
var field_walk_active := false
var _walk_controls: Dictionary={}
var side_tools: VBoxContainer
var _hud_idle: float=0.0
var _views_idle: float=0.0
var lab_ui: Node
var management: VBoxContainer
var management_scroll: ScrollContainer
var management_toggle: Button
var yard_shortcut: Button
var plot_bubbles: Control
var _quiet_watch: Array = []
var _quiet_panels: Array[Control]=[]

func build() -> void:
 root = Control.new()
 root.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 # The fixed HUD lives in a CanvasLayer inside a safe rectangle. World camera
 # zoom/rotation never modifies this rectangle or its anchors.
 root.offset_left=24;root.offset_top=24;root.offset_right=-24;root.offset_bottom=-24
 root.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(root)
 var theme := Theme.new()
 theme.default_font = load("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
 theme.default_font_size = 16
 theme.set_color("font_color","Label",INK)
 theme.set_color("font_color","Button",INK)
 theme.set_color("font_hover_color","Button",INK.darkened(.15))
 theme.set_color("font_pressed_color","Button",INK)
 for state in ["normal","hover","pressed","focus"]:
  var fill={"normal":Color("f8f3e3"),"hover":Color("e8edda"),"pressed":Color("dce7cf"),"focus":Color(0,0,0,0)}[state]
  var frame=style(fill,11,Color("b0c19b") if state in ["hover","pressed","focus"] else Color("dddcc7"));frame.shadow_size=0
  theme.set_stylebox(state,"Button",frame)
 var disabled=style(Color("edeedf"),10,Color("dfe2d3"));disabled.shadow_size=0
 theme.set_stylebox("disabled","Button",disabled);theme.set_color("font_disabled_color","Button",Color("a2aa94"))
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
 outpost_ui=preload("res://scripts/outpost_ui.gd").new();add_child(outpost_ui);outpost_ui.build(self)
 management_scroll=ScrollContainer.new()
 management_scroll.name="ManagementFlyout"
 management_scroll.mouse_filter=Control.MOUSE_FILTER_STOP
 management_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 dashboard.add_child(management_scroll)
 management=VBoxContainer.new()
 management.name="ManagementMenu"
 management.add_theme_constant_override("separation",7)
 management.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 management_scroll.add_child(management)
 management_toggle=button(dashboard,"经营手账  ▾",func():set_management(not management_scroll.visible),"leaf",Vector2(190,42))
 management_toggle.position=Vector2(26,197)
 set_management(false)
 journal_button=button(management,"牧场小日记",func():journal_ui.open(),"basket",Vector2(190,44))
 journal_button.name="OpenRanchJournal"
 var story_records:=button(management,"主线记录",journal_ui.open_story,"app",Vector2(190,44))
 story_records.name="OpenStoryJournal"
 var ranches:=button(management,"牧场开发",outpost_ui.open,"paw",Vector2(190,44))
 ranches.name="OpenOutpostManagement"
 var move_buildings:=button(management,"移动建筑",func():get_parent().building_editor.open(),"app",Vector2(190,44))
 move_buildings.name="OpenBuildingEditor"
 yard_shortcut=button(management,"庭院工坊",_open_yard,"leaf",Vector2(190,44))
 yard_shortcut.name="OpenGardenStudio"
 yard_shortcut.add_theme_font_size_override("font_size",17)
 buildings=preload("res://scripts/homestead_ui.gd").new();add_child(buildings);buildings.build(self)
 button(management,"开荒手账",func():buildings.open(),"leaf",Vector2(190,42)).name="OpenHomesteadJournal"
 garage=preload("res://scripts/pickup_garage.gd").new();add_child(garage);garage.build(self)
 button(management,"运货车库",garage.open,"coin",Vector2(190,42)).name="OpenPickupGarage"
 town_ui=preload("res://scripts/town_ui.gd").new();add_child(town_ui);town_ui.build(self)
 moonrise=preload("res://scripts/moonrise.gd").new()
 add_child(moonrise)
 moonrise.setup(self)
 var story=button(management,"溪谷复兴",func():journal_ui.open_campaign(),"leaf",Vector2(190,42));story.name="OpenValleyStory"
 var market=button(management,"行情走势",func():town_ui.open("market"),"coin",Vector2(190,42));market.name="OpenMarketQuotes"
 var town=button(management,"信箱 · 报纸",town_ui.open_mailbox,"",Vector2(190,42));town.name="OpenTownNewspaper"
 kitchen_ui=preload("res://scripts/kitchen_ui.gd").new();add_child(kitchen_ui);kitchen_ui.build(self)
 var kitchen=button(management,"林间小厨房",func():kitchen_ui.open(),"",Vector2(190,42));kitchen.name="OpenKitchen"
 lab_ui=preload("res://scripts/lab_ui.gd").new();add_child(lab_ui);lab_ui.build(self)
 var forge_button:=button(management,"铸剑工坊",func():get_parent().locate_forge(),"",Vector2(190,42))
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
 for modal in [lab_ui.panel,fish_merchant,fish_book,shop,settings,help_panel,field_ui.field_panel,field_ui.plot_panel,field_ui.book_panel,actions.dialog,actions.guide,journal_ui.panel,outpost_ui.panel,town_ui.panel,town_ui.market_panel,kitchen_ui.panel,creator_panel,buildings.panel,garage.panel]:
  if not is_instance_valid(modal):continue
  modal.z_index=100
  if modal.visible:required=required.max(modal.get_combined_minimum_size()+Vector2(50,50))
 var density:=maxf(1.,viewport_size.x/maxf(1.,get_window().size.x))
 var fit:=minf(density*1.20,minf(available.x/required.x,available.y/required.y))
 root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
 root.position=margin;root.scale=Vector2.ONE*fit;root.size=available/fit
 if detail:detail.custom_minimum_size.y=0.;detail.size=Vector2(316,minf(590.,root.size.y-260.))
 if toast and toast.visible:_position_toast()
 _fit_management()

func _fit_management() -> void:
 if not management_scroll or not management_toggle:return
 var toggle_bottom:=management_toggle.position.y+management_toggle.size.y
 management_scroll.position=Vector2(management_toggle.position.x,toggle_bottom+9.)
 management_scroll.size=Vector2(maxf(218.,management_toggle.size.x+16.),minf(management.get_combined_minimum_size().y,maxf(60.,root.size.y-toggle_bottom-107.)))

func set_management(shown: bool) -> void:
 if not management_scroll:return
 management_scroll.visible=shown
 management_toggle.text="经营手账  ▴" if shown else "经营手账  ▾"
 tutorial.visible=not shown
 if shown:
  _yard_hint()
  management_scroll.scroll_vertical=0
  _fit_management()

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

func _open_yard() -> void:
 var tab:=_yard_hint()
 set_management(false)
 get_parent().building_editor.open_yard(tab)

func present_panel(control: Control) -> void:
 preload("res://scripts/ui_motion.gd").reveal(control)
 set_management(false)

func style(color: Color = PAPER,radius: int = 18,border: Color = Color("d5d9be")) -> StyleBoxFlat:
 var s := StyleBoxFlat.new()
 s.bg_color = color
 s.set_corner_radius_all(radius)
 s.set_border_width_all(1)
 s.border_color = border
 s.content_margin_left = 18
 s.content_margin_right = 18
 s.content_margin_top = 13
 s.content_margin_bottom = 13
 s.shadow_color = Color(.20,.28,.16,.13)
 s.shadow_size = 3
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

func _top() -> void:
 var p := panel(dashboard,Vector2(210,64))
 _quiet_panels.append(p)
 p.position = Vector2(26,22)
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation",12)
 p.add_child(row)
 icon(row,"app",33)
 var v := VBoxContainer.new()
 row.add_child(v)
 text(v,"桌面农场",21)
 text(v,"A  L I T T L E  M E A D O W",9,MUTED)
 var time_panel := panel(dashboard,Vector2(204,64))
 _quiet_panels.append(time_panel)
 time_panel.anchor_left = .5
 time_panel.anchor_right = .5
 time_panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
 time_panel.offset_left = -110
 time_panel.offset_right = 110
 time_panel.offset_top = 22
 var times := HBoxContainer.new()
 times.add_theme_constant_override("separation",14)
 time_panel.add_child(times)
 weather_icon = icon(times,"sun",32)
 var tv := VBoxContainer.new()
 times.add_child(tv)
 clock_label = text(tv,"10 : 20",21)
 day_label = text(tv,"第 1 天 · 晴朗的一天",11,MUTED)
 var resource_panel := panel(dashboard,Vector2(310,64))
 _quiet_panels.append(resource_panel)
 resource_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 resource_panel.grow_horizontal=Control.GROW_DIRECTION_BEGIN
 resource_panel.offset_left = -336
 resource_panel.offset_right = -26
 resource_panel.offset_top = 22
 var rr := HBoxContainer.new()
 rr.add_theme_constant_override("separation",11)
 resource_panel.add_child(rr)
 icon(rr,"coin",30)
 money = text(rr,"260",21)
 var spacer := Control.new()
 spacer.custom_minimum_size.x = 7
 rr.add_child(spacer)
 icon(rr,"hay",25)
 supplies = text(rr,"120  ·  种子 24",14)
 view_toggle=button(dashboard,"视角 · 图鉴",_toggle_views,"leaf",Vector2(114,33))
 view_toggle.position=Vector2(26,99)
 view_toggle.tooltip_text="展开视角和图鉴 · F1 / F2 / F3 / F5 / F6 · V 静赏"
 var views := HBoxContainer.new();view_strip=views
 views.position = Vector2(26,141)
 views.add_theme_constant_override("separation",6)
 dashboard.add_child(views)
 for i in 3:
  button(views,["牧场","近看","农田"][i],func():view_requested.emit(i),["leaf","paw","seed"][i],Vector2(83,35))
 button(views,"林间",func():view_requested.emit(3),"leaf",Vector2(83,35))
 button(views,"全景",func():view_requested.emit(4),"leaf",Vector2(83,35))
 button(views,"图鉴",func():field_ui.open_book(),"leaf",Vector2(83,35))
 var watch:=button(views,"静赏 · V",toggle_watch,"",Vector2(91,35))
 watch.name="EnterWatch"
 watch.tooltip_text="只收起界面，牧场照常运转。按 V 或 Esc 返回。"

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
 return not dashboard.visible

func toggle_watch() -> void:
 if not root.visible or modal_open():return
 if management_scroll.visible:set_management(false)
 view_strip.hide()
 var enable:=not watching()
 dashboard.visible=not enable
 _watch_bar.visible=enable
 if toast and toast.visible:_position_toast()
 if enable:
  _sync_watch(Farm.supply_warning())
  preload("res://scripts/ui_motion.gd").reveal(_watch_bar)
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
 var dock := panel(dashboard,Vector2(648,74));care_dock=dock
 dock.name = "CareToolbar"
 dock.anchor_left = .5
 dock.anchor_right = .5
 dock.anchor_top = 1
 dock.anchor_bottom = 1
 dock.offset_left = -324
 dock.offset_right = 324
 dock.offset_top = -102
 dock.offset_bottom = -28
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation",8)
 dock.add_child(row)
 var specs := [["摸摸","paw","点击小动物，看看它的心情"],["添粮","hay","按各圈食槽的缺口补充牧草；饲养越多，消耗越快"],["加水","water","补满各圈清水，也浇好菜园"],["播种","seed","打开田区管理 · 选种、补种、扩建与升级"],["收获","basket","成熟产出先入仓库，再到小商店的仓库与出售页换金币"],["小商店","shop","领养朋友、补给与装饰；仓库与出售页可卖出收获"]]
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
  var b := button(row,s[0],action,s[1],Vector2(91,46))
  b.tooltip_text = s[2]
  b.name = ["Pet","Feed","Water","Plant","Harvest","Shop"][i]
 var tools := VBoxContainer.new();side_tools=tools
 tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
 tools.offset_left = -79
 tools.offset_right = -28
 tools.offset_top = -459
 tools.offset_bottom = -28
 tools.add_theme_constant_override("separation",9)
 dashboard.add_child(tools)
 button(tools,"",func():zoom_requested.emit(-2.0),"zoom_in",Vector2(46,43)).tooltip_text = "放大 · 滚轮向上"
 button(tools,"",func():zoom_requested.emit(2.0),"zoom_out",Vector2(46,43)).tooltip_text = "缩小 · 滚轮向下"
 button(tools,"",func():reset_requested.emit(),"reset",Vector2(46,43)).tooltip_text = "回到牧场全景 · Home"
 field_toggle=button(tools,"走",func():get_parent().toggle_field_mode(),"",Vector2(46,43))
 field_toggle.name="FieldModeToggle"
 field_toggle.tooltip_text="实地操作 · F7"
 button(tools,"",func():desktop_requested.emit(),"pin",Vector2(46,43)).tooltip_text = "桌面陪伴模式 · F8"
 button(tools,"",toggle_settings,"gear",Vector2(46,43)).tooltip_text = "设置"
 button(tools,"",toggle_help,"help",Vector2(46,43)).tooltip_text = "怎么玩"
 pause_button = button(tools,"",toggle_pause,"pause",Vector2(46,43))
 pause_button.tooltip_text = "暂停牧场 · P"
 var hint := text(dashboard,"F7 实地操作 · 滚轮缩放 · 中键平移 · 右键旋转",12,Color("f9f4df"))
 control_hint=hint
 hint.anchor_left = .5
 hint.anchor_right = .5
 hint.anchor_top = 1
 hint.anchor_bottom = 1
 hint.offset_left = -330
 hint.offset_right = 330
 hint.offset_top = -23
 hint.offset_bottom = -3
 hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _task_card() -> void:
 tutorial = panel(dashboard,Vector2(218,122))
 var compact:=style();compact.content_margin_left=12;compact.content_margin_right=12;compact.content_margin_top=10;compact.content_margin_bottom=10
 tutorial.add_theme_stylebox_override("panel",compact)
 tutorial.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
 tutorial.grow_vertical=Control.GROW_DIRECTION_BEGIN
 tutorial.offset_left = 26
 tutorial.offset_right = 244
 tutorial.offset_top = -248
 tutorial.offset_bottom = -126
 var v := VBoxContainer.new()
 v.add_theme_constant_override("separation",5)
 tutorial.add_child(v)
 daily_heading=text(v,"慢慢来，就很好",16)
 build_shortcut=button(v,"开荒手账 · B",func():buildings.open(),"leaf",Vector2(0,30))
 build_shortcut.name="OpenStarterConstruction"
 moon_shortcut=button(v,"月亮来信",func():town_ui.open("moon"),"moon",Vector2(0,30))
 moon_shortcut.name="OpenMoonLetter"
 task_label = text(v,"今天的三件小事",12,MUTED)
 task_detail = text(v,"○ 添牧草   ○ 加清水   ○ 收一次获",11)
 ready_label = text(v,"9 份小确幸可以收获",12,GREEN)
 performance_label = text(dashboard,"",11,Color("e6efd8"))
 performance_label.position = Vector2(29,157)
 performance_label.visible="--show-performance" in OS.get_cmdline_user_args()

func _animal_card() -> void:
 detail=panel(root,Vector2(316,520));detail.name="AnimalCompanionCard"
 detail.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT);detail.grow_horizontal=Control.GROW_DIRECTION_BEGIN
 detail.offset_left=-342;detail.offset_right=-26;detail.offset_top=120
 var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;detail.add_child(scroll)
 var v:=VBoxContainer.new();v.custom_minimum_size.x=276;v.size_flags_horizontal=Control.SIZE_EXPAND_FILL;v.add_theme_constant_override("separation",10);scroll.add_child(v)
 var top:=HBoxContainer.new();top.add_theme_constant_override("separation",9);v.add_child(top)
 animal_portrait=icon(top,"animal_cow",80);animal_portrait.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var name_column:=VBoxContainer.new();name_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top.add_child(name_column)
 animal_title=text(name_column,"奶牛",24);animal_nickname=text(name_column,"名字：牛奶糖",13,MUTED)
 button(name_column,"改昵称",func():actions.open_rename(selected_id),"",Vector2(100,30))
 button(top,"",func():select_animal(-1),"close",Vector2(30,30))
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
 _modal_backdrop = ColorRect.new()
 _modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _modal_backdrop.color = Color(.15,.23,.14,.34)
 root.add_child(_modal_backdrop)
 _modal_backdrop.hide()
 _modal_backdrop.gui_input.connect(func(e):
  if e is InputEventMouseButton and e.pressed:close_modals())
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
  button(tabs,["小伙伴","补给与装饰","仓库与出售"][i],func():_shop_tab=i;_refresh_shop(),["paw","seed","basket"][i],Vector2(235,43))
 var scroll := ScrollContainer.new()
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 v.add_child(scroll)
 shop_body = VBoxContainer.new()
 shop_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 shop_body.add_theme_constant_override("separation",10)
 scroll.add_child(shop_body)
 shop_footer=VBoxContainer.new();shop_footer.add_theme_constant_override("separation",8);v.add_child(shop_footer)
 text(v,"不赶时间。用今天的小小收获，换一点新的期待。",13,MUTED)
 shop.hide()
 _build_settings()
 help_panel = panel(root,Vector2(570,480))
 help_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 help_panel.offset_left = -285
 help_panel.offset_right = 285
 help_panel.offset_top = -240
 help_panel.offset_bottom = 240
 var hv := VBoxContainer.new()
 hv.add_theme_constant_override("separation",15)
 help_panel.add_child(hv)
 text(hv,"欢迎来到你的小小牧场",25)
 text(hv,"G 庭院工坊 · 铺路、摆设、花房与精修。F9 可搬迁建筑。",15)
 for line in ["B 打开开荒手账；在工地蓝图台旁按 E 可查看工地。","小动物会自己散步、吃饭、喝水，夜深后休息。","点击动物可改名；奶牛挤奶、绵羊剪毛；成年猪兔育肥后可加工。","直接点击田里的杂草和小虫，逐个清理。","点击窝里的蛋收取；留蛋游玩约 8 分钟会尝试孵化。","宝宝跟着家长，累计在线约 2 小时长大，点击可看进度。","点击田畦，选择种子、浇水和收获。","点击皮卡打开车库，从货仓装车出售。载重和送达时间随改装变化。","滚轮靠近远离 · 中键平移 · 右键拖动调节视角。","F1 牧场 · F2 近看 · F3 农田 · F4 图鉴。","F5 林间 · F6 全景；步行近看生灵或风景按 N 写生，F4 翻看。","F7 实地操作；步行时按 C 切换「芽芽漫步」，按 Esc 返回。","靠近栅栏、农田或溪边后按 E，按屏幕提示互动。","鱼咬钩时左键提竿，按住左键加力，松开卸力。","近处左键播种、收割、抱起小动物 · 右键放下。","Ctrl 左键查看动物 · Shift 左键踢脚逗鸡。","F11 全屏 · F8 桌面小窗 · V 静赏 · Tab 隐藏界面 · P 暂停。"]:
  text(hv,line,15)
 button(hv,"好，慢慢生活吧",close_modals,"leaf",Vector2(500,44))
 help_panel.hide()

func _refresh_shop() -> void:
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
 settings=panel(root,Vector2(522,682))
 settings.name="FarmSettings"
 settings.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 settings.offset_left=-261;settings.offset_right=261
 settings.offset_top=-341;settings.offset_bottom=341
 var shell:=VBoxContainer.new()
 shell.add_theme_constant_override("separation",12)
 settings.add_child(shell)
 var header:=HBoxContainer.new()
 shell.add_child(header)
 var title:=text(header,"牧场设置",26)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var close:=button(header,"",close_modals,"close",Vector2(36,36))
 close.name="CloseFarmSettings"
 close.tooltip_text="关闭设置 · Esc"
 close.focus_mode=Control.FOCUS_ALL
 var divider:=HSeparator.new()
 var rule:=StyleBoxLine.new()
 rule.color=Color("d8ddc7")
 divider.add_theme_stylebox_override("separator",rule)
 shell.add_child(divider)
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
 _save_slot.text="存档  ·  "+("开荒档" if Farm.homestead_slot() else "日常档")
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

func _refresh_settings() -> void:
 for c in settings_body.get_children():
  settings_body.remove_child(c)
  c.queue_free()
 text(settings_body,"画面与声音",13,MUTED)
 button(settings_body,"重看开场 · 风从溪谷来",func():close_modals();get_parent().play_prologue(),"play",Vector2(450,44)).name="ReplayPrologue"
 button(settings_body,"画面：高清 / 立体光照 / 细腻抗锯齿" if Farm.quality == 1 else "画面：轻盈 / 节省功耗",func():Farm.quality=1-Farm.quality;quality_changed.emit();_refresh_settings(),"leaf",Vector2(450,44))
 var rate_row:=HBoxContainer.new()
 rate_row.add_theme_constant_override("separation",8)
 settings_body.add_child(rate_row)
 var rate_title:=text(rate_row,"帧率上限",16)
 rate_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 rate_title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 for cap in Farm.FRAME_LIMITS:
  var rate_button:=button(rate_row,"%d FPS"%cap,_set_frame_limit.bind(cap),"",Vector2(84,42))
  rate_button.name="FrameLimit%d"%cap
  rate_button.toggle_mode=true
  rate_button.set_pressed_no_signal(Farm.frame_limit==cap)
 var notices:=HBoxContainer.new()
 notices.add_theme_constant_override("separation",10)
 settings_body.add_child(notices)
 button(notices,"声音：已关闭" if Farm.muted else "声音：轻轻响着",func():Farm.muted=not Farm.muted;audio_changed.emit();_refresh_settings(),"mute" if Farm.muted else "sound",Vector2(220,44))
 var comics:=button(notices,"漫画提醒：开" if meadow_dispatch.enabled() else "漫画提醒：关",meadow_dispatch.toggle,"leaf",Vector2(220,44))
 comics.name="ToggleMeadowComics"
 comics.tooltip_text="报社小雀偶尔捎来一格漫画。照着收获，还有机会收到回信。"
 button(settings_body,"桌面陪伴小窗  ·  F8",func():close_modals();desktop_requested.emit(),"pin",Vector2(450,44))
 button(settings_body,"原生分辨率全屏  ·  F11",func():close_modals();fullscreen_requested.emit(),"zoom_in",Vector2(450,44))
 text(settings_body,"换一种光线，看看小动物",13,MUTED)
 var times := HBoxContainer.new()
 times.add_theme_constant_override("separation",9)
 settings_body.add_child(times)
 for spec in [["午后",840.0],["黄昏",1110.0],["夜晚",1320.0]]:
  button(times,spec[0],func():Farm.minute=spec[1];Farm.changed.emit(),"sun" if spec[0] != "夜晚" else "moon",Vector2(142,42))
 var weather_row := HBoxContainer.new()
 weather_row.add_theme_constant_override("separation",9)
 settings_body.add_child(weather_row)
 for spec in [["晴天","sun"],["细雨","rain"],["自然变化","auto"]]:
  button(weather_row,spec[0],func():Farm.weather_mode=spec[1];Farm.weather="sun" if spec[1] == "auto" else spec[1];Farm.changed.emit(),"rain" if spec[1] == "rain" else "sun",Vector2(142,42))
 var wind_label:=text(settings_body,"雨线方向：%d°"%Farm.rain_direction,13,MUTED)
 var wind:=HSlider.new();wind.name="RainDirection";wind.min_value=-55;wind.max_value=55;wind.step=1;wind.value=Farm.rain_direction;wind.custom_minimum_size=Vector2(450,28)
 settings_body.add_child(wind)
 wind.value_changed.connect(func(value):Farm.rain_direction=value;wind_label.text="雨线方向：%d°"%value)
 wind.drag_ended.connect(func(_changed):Farm.save_game())
 if creator_ui:
  button(settings_body,"创建者模式 · F10",creator_ui.open,"",Vector2(450,42)).name="OpenCreatorMode"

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
 if journal_ui and journal_ui.story_journal.is_visible_in_tree():
  journal_ui.story_journal.notice(value)
  return
 if kitchen_ui and kitchen_ui.steps and kitchen_ui.steps.visible:return
 if kitchen_ui and kitchen_ui.panel and kitchen_ui.panel.visible:
  kitchen_ui.notice(value)
  return
 if field_ui and field_ui.field_panel.visible:
  field_ui.notice(value)
  return
 if is_instance_valid(lab_ui) and is_instance_valid(lab_ui.panel) and lab_ui.panel.visible:return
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
 var skin:=toast.get_theme_stylebox("panel")
 var margins:=skin.get_minimum_size()
 var font:=toast_label.get_theme_font("font")
 var size:=toast_label.get_theme_font_size("font_size")
 var flags:=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE|toast_label.autowrap_trim_flags
 var natural:=font.get_multiline_string_size(toast_label.text,HORIZONTAL_ALIGNMENT_CENTER,-1.,size,-1,flags)
 var limit:=maxf(180.,minf(490.,root.size.x-48.))
 var width:=clampf(ceilf(natural.x)+margins.x+6.,minf(166.,limit),limit)
 var content_width:=width-margins.x
 toast_label.custom_maximum_size.x=content_width
 var wrapped:=font.get_multiline_string_size(toast_label.text,HORIZONTAL_ALIGNMENT_CENTER,content_width,size,-1,flags)
 var lines:=maxf(1.,ceilf(wrapped.y/maxf(1.,font.get_height(size))))
 var height:=maxf(40.,ceilf(wrapped.y+margins.y+(lines-1.)*3.+4.))
 toast.offset_left=-width*.5
 toast.offset_right=width*.5
 toast.offset_top=bottom-height
 toast.offset_bottom=bottom

func select_animal(id: int) -> void:
 selected_id = id
 detail.visible = id >= 0
 refresh()

func refresh() -> void:
 if yard_shortcut and management_scroll.visible:_yard_hint()
 if not root:return
 var moon_hint: String=Farm.moon_story.shortcut_text(Farm)
 build_shortcut.visible=not Farm.construction.built("coop") or not Farm.construction.built("house")
 moon_shortcut.visible=not moon_hint.is_empty()
 if moon_shortcut.visible and moon_shortcut.text!=moon_hint:moon_shortcut.text=moon_hint
 daily_heading.visible=not moon_shortcut.visible
 if journal_button:journal_button.text="Lv.%d · 订单与布置"%Farm.journey.level()
 money.text = str(Farm.coins)
 supplies.text = "%d  ·  种子 %d" % [Farm.feed,Farm.seeds]
 clock_label.text = "%02d : %02d" % [int(int(Farm.minute)/60.0),int(Farm.minute)%60]
 day_label.text = "第 %d 天 · %s" % [Farm.day,"雨滴慢慢落" if Farm.weather == "rain" else ("好梦的夜晚" if Farm.is_night() else "晴朗的一天")]
 weather_icon.texture = load("res://assets/ui/%s.svg" % ("rain" if Farm.weather == "rain" else ("moon" if Farm.is_night() else "sun")))
 task_detail.text = "%s 添粮   %s 加水   %s 收获" % ["●" if Farm.tasks["feed"] else "○","●" if Farm.tasks["water"] else "○","●" if Farm.tasks["harvest"] else "○"]
 task_label.text = "做完三件小事，奖励 80 金币" if not Farm.tasks["reward"] else "今天已经照顾得很好了"
 ready_label.text = "%d 份小确幸可以收获" % Farm.ready_count() if Farm.ready_count() > 0 else "食槽 %d%%  ·  清水 %d%%" % [Farm.food,Farm.water]
 var warning:=Farm.supply_warning()
 if warning!="":ready_label.text=warning
 elif Farm.yard.nursery.phase()==3:ready_label.text="花房已开花  ·  按 G 收花"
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

func set_field_mode(active: bool, first_person: bool=false) -> void:
 # The pointer is reserved for looking; stop advertising clickable controls.
 var walk:=active and first_person
 if walk and not field_walk_active:
  for button_group in [view_toggle,view_strip,management_toggle,care_dock,side_tools]:
   _walk_controls[button_group]=button_group.visible
   button_group.hide()
 elif not walk and field_walk_active:
  for button_group in _walk_controls:
   button_group.visible=_walk_controls[button_group]
  _walk_controls.clear()
 field_walk_active=walk
 _position_toast()
 field_toggle.text="返" if active else "走"
 field_toggle.tooltip_text="返回观景 · F7" if active else "实地操作 · F7"
 control_hint.add_theme_color_override("font_outline_color",Color("263833ed"))
 control_hint.add_theme_constant_override("outline_size",4 if field_walk_active else 0)
 if field_walk_active:
  control_hint.text="芽芽漫步 · 鼠标环顾 · E / 左键互动 · C / Esc 返回"
 elif active:
  control_hint.text="WASD 移动 · 空格跳跃 · E 互动 · C 芽芽漫步"
 else:
  control_hint.text="F7 实地操作 · 滚轮缩放 · 中键平移 · 右键旋转"

func toggle_help() -> void:
 var show_now := not help_panel.visible
 close_modals()
 if show_now:
  help_panel.show()
  _modal_backdrop.show()

func close_modals() -> void:
 if creator_ui:creator_ui.close()
 if moonrise and moonrise.visible:moonrise.finish()
 if management_scroll and management_scroll.visible:set_management(false)
 shop.hide()
 settings.hide()
 help_panel.hide()
 if actions:actions.close()
 _modal_backdrop.hide()
 if field_ui:field_ui.close()
 if journal_ui:journal_ui.panel.hide()
 if outpost_ui:outpost_ui.panel.hide()
 if town_ui:town_ui.panel.hide();town_ui.market_panel.hide()
 if kitchen_ui:
  if kitchen_ui.steps and kitchen_ui.steps.visible:kitchen_ui.steps.cancel()
  kitchen_ui.panel.hide()
 var fishing: Node3D=get_parent().fishing
 if fishing and fishing.ui:fishing.ui.book.hide();fishing.ui.merchant.hide()
 if lab_ui:lab_ui.panel.hide()
 if buildings:buildings.panel.hide()
 if garage:garage.panel.hide()
 call_deferred("_fit_layout")

func modal_open() -> bool:
 var fishing: Node3D=get_parent().fishing
 if (buildings and buildings.panel.visible) or (garage and garage.panel.visible):return true
 if creator_ui and creator_ui.is_open():return true
 if outpost_ui and outpost_ui.panel.visible:return true
 return (moonrise and moonrise.visible) or (lab_ui and lab_ui.panel.visible) or (fishing and fishing.ui and (fishing.ui.book.visible or fishing.ui.merchant.visible)) or (kitchen_ui!=null and kitchen_ui.panel.visible) or (town_ui!=null and (town_ui.panel.visible or town_ui.market_panel.visible)) or (journal_ui!=null and journal_ui.panel.visible) or (actions!=null and actions.is_open()) or shop.visible or settings.visible or help_panel.visible or (field_ui!=null and (field_ui.field_panel.visible or field_ui.plot_panel.visible or field_ui.book_panel.visible))

func toggle_pause() -> void:
 Farm.paused = not Farm.paused
 show_toast("牧场暂停了，按 P 继续" if Farm.paused else "小日子继续慢慢过")
 refresh()

func _process(delta: float) -> void:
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
 view_strip.visible=not view_strip.visible;_views_idle=0.0;_hud_idle=0.0

func _input(event: InputEvent) -> void:
 if event is InputEventMouseButton or event is InputEventKey:_hud_idle=0.0

func _update_quiet_hud(delta: float) -> void:
 if not root or not care_dock:return
 if watching():
  var fishing: Node3D=get_parent().fishing
  _watch_bar.visible=not modal_open() and (not fishing or fishing.stage==fishing.Stage.IDLE)
  return
 _hud_idle+=delta;_views_idle+=delta
 var mouse:=root.get_global_mouse_position()
 if view_strip.get_global_rect().grow(14).has_point(mouse) or view_toggle.get_global_rect().grow(10).has_point(mouse):_views_idle=0.0
 if _views_idle>6.0:view_strip.hide()
 var idle: bool=_hud_idle>4.0 and not modal_open()
 if _quiet_watch.is_empty():_quiet_watch=[care_dock,side_tools,tutorial]
 for node in _quiet_watch:
  var near: bool=node.get_global_rect().grow(20).has_point(mouse)
  var target:=1.0 if near or not idle else (.46 if node==side_tools else .58)
  node.modulate.a=move_toward(node.modulate.a,target,delta*4.5)
 for node in _quiet_panels:node.modulate.a=move_toward(node.modulate.a,.84 if idle else 1.0,delta*3.0)
 view_toggle.modulate.a=move_toward(view_toggle.modulate.a,.67 if idle and _views_idle>1.0 else 1.0,delta*3.0)
