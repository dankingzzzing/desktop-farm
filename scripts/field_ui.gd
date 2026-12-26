extends Node
const Layout=preload("res://scripts/ranch_layout.gd")
const Tiers=preload("res://scripts/field_tier_info.gd")
var hud: CanvasLayer
var plot_panel: PanelContainer
var book_panel: PanelContainer
var field_panel: PanelContainer
var field_scroll: ScrollContainer
var planner:=preload("res://scripts/field_planner.gd").new()
var field_index:=0
var field_tabs: Array[Button]=[]
var field_plots: Array[Button]=[]
var field_title: Label
var field_total: Label
var field_detail: Label
var field_open_content: VBoxContainer
var field_automation: Control
var field_compost: Control
var field_upgrade_hint: Label
var field_notice: Label
var field_actions: Dictionary={}
var _upgrades: Dictionary={}
var plot_index := -1
var plot_title: Label
var plot_state: Label
var moisture: ProgressBar
var modes: HBoxContainer
var growth: ProgressBar
var _seed_shelf: GridContainer
var _gauges: HBoxContainer
var _plot_tip: Label
var _notice_timer: Timer
var _plant_note: Label
var _plot_return: Button
var actions: Dictionary = {}
var crop_keys: Array = []
var book_grid: GridContainer
var book_detail: VBoxContainer
var crop_art: TextureRect
var forecast: Label
var _mutation_forecast: Label
var seed_cards: Dictionary={}
var book_tab := "animals"
var book_key := "cow"
var _sketches:=preload("res://scripts/field_sketchbook.gd").new()
var _sketch_tab: Button
var _book_hint: Label
var _book_pages: HBoxContainer
var _book_tabs: Dictionary={}
var _book_filters: Array[Button]=[]
var _book_filter:=0
var _book_cards: Dictionary={}
var _book_snapshot: Dictionary={}
var _book_empty: VBoxContainer
var _book_missing: Label
var _book_summary: Label
var _book_frame: PanelContainer
var _book_select: Button
const BOOK_MUTED:=Color("566b55")
const BOOK_OCHRE:=Color("8b552b")

func build(owner_hud: CanvasLayer) -> void:
 hud=owner_hud;crop_keys=Farm.CROP_DATA.keys()
 _build_field_panel()
 _build_plot_panel()
 _build_guide()
 Farm.changed.connect(refresh)

func _build_plot_panel() -> void:
 plot_panel=hud.panel(hud.root,Vector2(866,340))
 plot_panel.name="FieldCare"
 plot_panel.set_anchors_preset(Control.PRESET_CENTER)
 plot_panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
 plot_panel.grow_vertical=Control.GROW_DIRECTION_BOTH
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",16)
 plot_panel.add_child(body)
 var top:=HBoxContainer.new()
 top.add_theme_constant_override("separation",10)
 body.add_child(top)
 plot_title=hud.text(top,"我的小菜园",25)
 plot_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _plot_return=_field_button(top,"回到田区",func():open_fields(Layout.field_for_plot(plot_index)),"seed",Vector2(124,40))
 _field_button(top,"作物图鉴",func():open_book("crops"),"leaf",Vector2(124,40)).tooltip_text="种植路线、异色概率与今日价格"
 _guide_button(top,"",hud.close_modals,"close",40).tooltip_text="关闭 · Esc"
 _seed_shelf=GridContainer.new()
 _seed_shelf.columns=7
 _seed_shelf.add_theme_constant_override("h_separation",10)
 _seed_shelf.add_theme_constant_override("v_separation",10)
 body.add_child(_seed_shelf)
 for key in crop_keys:
  var pick:=_guide_button(_seed_shelf,"",_choose_crop.bind(key),"",94)
  pick.toggle_mode=true
  pick.accessibility_name=Farm.CROP_DATA[key].name
  pick.tooltip_text=Farm.CROP_DATA[key].tip
  var face:=_card_face(pick)
  hud.Cartoon.picture(face,key,Vector2(60,60))
  var crop_label: Label=hud.text(face,Farm.CROP_DATA[key].name,17)
  crop_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  seed_cards[key]=pick

 var summary:=HBoxContainer.new()
 summary.add_theme_constant_override("separation",18)
 body.add_child(summary)
 crop_art=hud.icon(summary,"carrot",92)
 crop_art.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var details:=VBoxContainer.new()
 details.add_theme_constant_override("separation",6)
 details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 details.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 summary.add_child(details)
 plot_state=hud.text(details,"",21)
 forecast=hud.text(details,"",17,BOOK_MUTED)
 forecast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _mutation_forecast=hud.text(details,"",16,BOOK_MUTED)
 _mutation_forecast.name="FieldMutationForecast"
 _mutation_forecast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _plant_note=hud.text(details,"",16,BOOK_OCHRE)
 _plant_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _gauges=HBoxContainer.new()
 _gauges.add_theme_constant_override("separation",14)
 body.add_child(_gauges)
 growth=_meter("生长",Color("81a465"))
 moisture=_meter("水分",Color("679ca7"))
 modes=HBoxContainer.new()
 modes.add_theme_constant_override("separation",10)
 body.add_child(modes)
 for i in Farm.cultivation.MODES.size():
  var spec: Dictionary=Farm.cultivation.MODES[i]
  var pick:=_field_button(modes,spec.name,_choose_mode.bind(i),"",Vector2(180,42))
  pick.name="CultivationMode%d"%i
  pick.toggle_mode=true
  pick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  pick.tooltip_text=spec.tip
 var grid:=GridContainer.new()
 grid.columns=2
 grid.add_theme_constant_override("h_separation",12)
 grid.add_theme_constant_override("v_separation",10)
 body.add_child(grid)
 for spec in [["plant","种下这一畦","seed"],["water","给菜苗喝水","water"],["weed","拔除杂草","leaf"],["pest","手动捉虫","paw"],["fertilize","施堆肥","leaf"],["harvest","收下成熟蔬菜","basket"],["all","本区空田播同种","seed"]]:
  var action: String=spec[0]
  var button:=_field_button(grid,spec[1],act.bind(action),spec[2],Vector2(360,48))
  button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  if action in ["plant","harvest"]:
   button.add_theme_stylebox_override("normal",hud.style(Color("dceace"),12,Color("8fae75")))
  if action=="pest":button.name="FieldPest"
  if action=="fertilize":button.name="FieldFertilize"
  actions[action]=button
 _plot_tip=hud.text(body,"",16,BOOK_MUTED)
 _plot_tip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _plot_tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _notice_timer=Timer.new()
 _notice_timer.one_shot=true
 _notice_timer.timeout.connect(_show_plot_hint)
 plot_panel.add_child(_notice_timer)
 plot_panel.minimum_size_changed.connect(_fit_plot,CONNECT_DEFERRED)
 plot_panel.hide()

func _meter(title: String,tint: Color) -> ProgressBar:
 hud.text(_gauges,title,17,BOOK_MUTED)
 var bar:=ProgressBar.new()
 bar.accessibility_name=title
 bar.custom_minimum_size.y=12
 bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 bar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 bar.show_percentage=false
 for style in ["background","fill"]:
  var track: StyleBoxFlat=hud.style(Color("e5e8d7") if style=="background" else tint,6,Color.TRANSPARENT)
  track.set_content_margin_all(0)
  track.shadow_size=0
  bar.add_theme_stylebox_override(style,track)
 _gauges.add_child(bar)
 return bar

func _choose_crop(key: String) -> void:
 Farm.selected_crop=key
 refresh()

func _choose_mode(mode_index: int) -> void:
 Farm.planting_mode=mode_index
 refresh()

func _build_guide() -> void:
 book_panel=hud.panel(hud.root,Vector2(1060,660))
 book_panel.name="FieldGuide"
 book_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 book_panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
 book_panel.grow_vertical=Control.GROW_DIRECTION_BOTH
 var book:=VBoxContainer.new()
 book.add_theme_constant_override("separation",18)
 book_panel.add_child(book)
 var title:=HBoxContainer.new()
 book.add_child(title)
 title.add_theme_constant_override("separation",32)
 hud.text(title,"牧场图鉴",26)
 var tabs:=HBoxContainer.new()
 tabs.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 tabs.add_theme_constant_override("separation",8)
 title.add_child(tabs)
 _book_tabs.animals=_guide_button(tabs,"动物",_book_switch.bind("animals"),"paw")
 _guide_button(tabs,"异色手帐",func():hud.actions.open_guide(),"heart")
 _book_tabs.crops=_guide_button(tabs,"作物",_book_switch.bind("crops"),"seed")
 _sketch_tab=_guide_button(tabs,"溪谷写生",_book_switch.bind("sketches"),"leaf")
 _sketch_tab.name="ValleySketchTab"
 _book_tabs.sketches=_sketch_tab
 for tab in tabs.get_children():_navigation_style(tab)
 for tab in _book_tabs.values():tab.toggle_mode=true
 _guide_button(title,"",hud.close_modals,"close",40).tooltip_text="关闭图鉴 · Esc"
 _book_pages=HBoxContainer.new()
 _book_pages.add_theme_constant_override("separation",18)
 _book_pages.size_flags_vertical=Control.SIZE_EXPAND_FILL
 book.add_child(_book_pages)
 var index:=VBoxContainer.new()
 index.custom_minimum_size.x=612
 index.add_theme_constant_override("separation",14)
 _book_pages.add_child(index)
 var filters:=HBoxContainer.new()
 filters.add_theme_constant_override("separation",8)
 index.add_child(filters)
 for i in 3:
  var chip:=_guide_button(filters,"",_book_filter_changed.bind(i),"",38)
  chip.toggle_mode=true
  _navigation_style(chip,true)
  _book_filters.append(chip)
 _book_tabs.animals.focus_neighbor_bottom=_book_tabs.animals.get_path_to(_book_filters[0])
 book_grid=GridContainer.new()
 book_grid.columns=4
 book_grid.add_theme_constant_override("h_separation",12)
 book_grid.add_theme_constant_override("v_separation",12)
 index.add_child(book_grid)
 _book_empty=VBoxContainer.new()
 _book_empty.alignment=BoxContainer.ALIGNMENT_CENTER
 _book_empty.size_flags_vertical=Control.SIZE_EXPAND_FILL
 _book_empty.add_theme_constant_override("separation",16)
 _book_empty.visible=false
 index.add_child(_book_empty)
 hud.icon(_book_empty,"leaf",70)
 _book_missing=hud.text(_book_empty,"",19,BOOK_MUTED)
 _book_missing.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _guide_button(_book_empty,"查看全部",_book_filter_changed.bind(0)).size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 _book_frame=hud.panel(_book_pages)
 _book_frame.add_theme_stylebox_override("panel",hud.style(Color("fffbed"),15,Color("daceb0")))
 _book_frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 book_detail=VBoxContainer.new()
 book_detail.add_theme_constant_override("separation",9)
 _book_frame.add_child(book_detail)
 book.add_child(_sketches)
 _sketches.build(hud)
 var footer:=HBoxContainer.new()
 footer.add_theme_constant_override("separation",24)
 book.add_child(footer)
 _book_hint=hud.text(footer,"",16,BOOK_MUTED)
 _book_hint.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _book_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _book_summary=hud.text(footer,"",17,hud.INK)
 book_panel.hide()

func _build_field_panel() -> void:
 field_panel=hud.panel(hud.root,Vector2(998,620))
 field_panel.name="FieldManagement"
 field_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 field_panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
 field_panel.grow_vertical=Control.GROW_DIRECTION_BOTH
 field_panel.offset_left=-499;field_panel.offset_right=499
 field_panel.offset_top=-310;field_panel.offset_bottom=310
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",16)
 field_panel.add_child(body)
 var heading:=HBoxContainer.new()
 heading.add_theme_constant_override("separation",16)
 body.add_child(heading)
 hud.icon(heading,"seed",30)
 var title: Label=hud.text(heading,"田区管理",26)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 field_total=hud.text(heading,"",17,BOOK_MUTED)

 var spread:=HBoxContainer.new()
 spread.add_theme_constant_override("separation",20)
 spread.size_flags_vertical=Control.SIZE_EXPAND_FILL
 body.add_child(spread)
 var sections:=VBoxContainer.new()
 sections.add_theme_constant_override("separation",8)
 spread.add_child(sections)
 for index in Layout.FIELD_SECTIONS.size():
  var tab:=_field_button(sections,Layout.FIELD_SECTIONS[index].name,_select_field.bind(index),"",Vector2(158,62))
  tab.name="FieldSection%d"%index
  tab.toggle_mode=true
  _navigation_style(tab)
  field_tabs.append(tab)
 _divider(spread,true)
 field_scroll=ScrollContainer.new()
 field_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 field_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 field_scroll.follow_focus=true
 spread.add_child(field_scroll)
 var details:=VBoxContainer.new()
 details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 details.add_theme_constant_override("separation",14)
 field_scroll.add_child(details)
 planner.build(self,heading,details)
 _guide_button(heading,"",hud.close_modals,"close",40).tooltip_text="关闭田区 · Esc"
 var summary:=HBoxContainer.new()
 summary.add_theme_constant_override("separation",20)
 details.add_child(summary)
 field_title=hud.text(summary,"",21)
 field_detail=hud.text(summary,"",16,BOOK_MUTED)
 field_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 field_detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var opening:=HBoxContainer.new()
 opening.add_theme_constant_override("separation",12)
 details.add_child(opening)
 field_actions["unlock"]=_field_button(opening,"开垦田地",func():
  if field_index==1:hud.buildings.open("fields")
  else:Farm.fields.unlock(field_index),"seed",Vector2(225,44))
 field_actions["unlock"].name="UnlockField"
 field_actions["story"]=_field_button(opening,"查看溪谷复兴第 1 章",func():hud.journal_ui.open_campaign(1 if field_index==Farm.fields.DEW else 0),"app",Vector2(245,44))
 field_actions["story"].name="OpenFieldStory"
 field_open_content=VBoxContainer.new()
 field_open_content.add_theme_constant_override("separation",14)
 details.add_child(field_open_content)
 var grid:=GridContainer.new()
 grid.columns=3
 grid.add_theme_constant_override("h_separation",10)
 grid.add_theme_constant_override("v_separation",10)
 field_open_content.add_child(grid)
 for offset in Layout.PLOTS_PER_FIELD:
  var plot:=_field_button(grid,"",_open_field_plot.bind(offset),"",Vector2(196,64))
  plot.name="FieldPlot%d"%offset
  plot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  plot.add_theme_constant_override("icon_max_width",44)
  field_plots.append(plot)
 var care:=HBoxContainer.new()
 care.add_theme_constant_override("separation",10)
 field_open_content.add_child(care)
 field_actions["harvest"]=_field_button(care,"收获本区",func():Farm.harvest_field(field_index),"basket",Vector2(146,44))
 field_actions["harvest"].name="HarvestField"
 field_actions["water"]=_field_button(care,"浇水本区",func():Farm.water_field(field_index),"water",Vector2(146,44))
 field_actions["replant"]=_field_button(care,"按上轮补种",func():Farm.replant_field(field_index),"seed",Vector2(266,44))
 field_actions["replant"].name="ReplantField"
 for action in ["harvest","water","replant"]:field_actions[action].size_flags_horizontal=Control.SIZE_EXPAND_FILL
 field_compost=preload("res://scripts/farm_compost_ui.gd").new()
 field_open_content.add_child(field_compost)
 field_compost.build(hud)
 field_automation=preload("res://scripts/farm_automation_ui.gd").new()
 field_open_content.add_child(field_automation)
 field_automation.build(hud)
 _divider(field_open_content)
 field_upgrade_hint=hud.text(field_open_content,"",16,BOOK_MUTED)
 field_upgrade_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var upgrades:=HBoxContainer.new()
 upgrades.add_theme_constant_override("separation",10)
 field_open_content.add_child(upgrades)
 for row in [["","UpgradeFieldReservoir","water"],["quality","SpecializeFieldQuality","leaf"],["giant","SpecializeFieldGiant","seed"],["soil","UpgradeFieldSoil","leaf"],["conduit","UpgradeFieldConduit","seed"]]:
  var choice: String=row[0]
  var spec: Dictionary=Farm.fields.UPGRADES[choice]
  var button:=_field_button(upgrades,"%s · %d 金币"%[spec.name,spec.coins],func():Farm.fields.upgrade(field_index,choice),row[2],Vector2(235,42))
  button.name=row[1]
  button.tooltip_text=spec.effect
  _upgrades[choice]=button
 _divider(details)
 field_notice=hud.text(body,"",16,BOOK_MUTED)
 field_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 field_notice.hide()
 field_panel.hide()

func open_fields(section: int=-1) -> void:
 if section<0:
  section=field_index if Farm.fields.is_open(field_index) else 0
  if int(Farm.fields.status(section).empty)==0:
   for candidate in Layout.FIELD_SECTIONS.size():
    if Farm.fields.is_open(candidate) and int(Farm.fields.status(candidate).empty)>0:
     section=candidate
     break
 hud.close_modals()
 hud.toast.hide()
 field_panel.show();hud._modal_backdrop.show();hud.present_panel(field_panel)
 _select_field(clampi(section,0,Layout.FIELD_SECTIONS.size()-1))
 field_tabs[field_index].grab_focus()

func _select_field(section: int) -> void:
 field_index=section
 field_scroll.scroll_vertical=0
 field_notice.hide()
 for i in field_tabs.size():
  field_tabs[i].set_pressed_no_signal(i==section)
 _refresh_field_panel()

func _show_plot_hint() -> void:
 _plot_tip.text="方向键浏览     Enter 选择     Esc 返回" if _seed_shelf.visible else "杂草与小虫可直接点击清理，雨天会自动浇水。"

func notice(value: String) -> void:
 if plot_panel.visible:
  _plot_tip.text=value
  _notice_timer.start(4.)
  return
 if not field_panel.visible:return
 field_notice.text=value
 field_notice.show()
 hud.call_deferred("_fit_layout")

func _open_field_plot(offset: int) -> void:
 open_plot(field_index*Layout.PLOTS_PER_FIELD+offset)

func _refresh_field_panel() -> void:
 if not field_panel.visible:return
 var unlocked: bool=Farm.fields.is_open(field_index)
 var level: int=Farm.fields.level(field_index)
 var field_name: String=Layout.FIELD_SECTIONS[field_index].name
 field_total.text="全场可种 %d / %d 畦"%[Tiers.total_beds(Farm),Layout.MAX_PLOTS]
 if planner.page.visible:
  planner.refresh()
  return
 for i in field_tabs.size():
  var tag:="未开垦 · +6 畦"
  if Farm.fields.is_open(i):
   var state:=Farm.fields.status(i)
   tag="Lv.%d · %d/6 畦"%[Farm.fields.level(i),Tiers.open_beds(Farm,i)]
   field_tabs[i].tooltip_text="成熟 %d · 补水 %d · 空闲 %d"%[state.ripe,state.dry,state.empty]
  else:field_tabs[i].tooltip_text=Farm.fields.unlock_hint(i,true)
  field_tabs[i].text="%s\n%s"%[Layout.FIELD_SECTIONS[i].name,tag]
 field_title.text=field_name+(" · Lv.%d %s"%[level,Tiers.title(level,Farm.fields.specialty(field_index))] if unlocked else " · 新增 %d 畦"%Layout.PLOTS_PER_FIELD)
 field_actions["unlock"].get_parent().visible=not unlocked
 field_actions["unlock"].visible=not unlocked
 field_actions["story"].visible=not unlocked and field_index in [Farm.fields.EXTENSION,Farm.fields.DEW]
 field_actions["story"].text="查看溪谷复兴第 %d 章"%[2 if field_index==Farm.fields.DEW else 1]
 field_open_content.visible=unlocked
 field_automation.refresh_section(field_index)
 var element: String=Farm.fields.affinity(field_index)
 var affinity: String=""
 if element!="":affinity="\n田地适性 · 种植%s多收 1 份。"%Farm.PRODUCTS[Farm.elements.TYPES[element].crop].name
 if not unlocked:
  field_detail.text=Farm.fields.unlock_hint(field_index)+affinity
  var cost: int=Farm.fields.unlock_cost(field_index)
  field_actions["unlock"].text="开垦"+field_name+(" · %d 金币"%cost if cost>0 else "")
  field_actions["unlock"].disabled=field_index!=1 and not Farm.fields.can_unlock(field_index)
  if field_index==1:field_actions["unlock"].text="查看菜田工程"
  return
 field_compost.refresh()
 var status: Dictionary=Farm.fields.status(field_index)
 field_detail.text="本区可种 %d/6 畦 · 成熟 %d · 空闲 %d · 生长 %d"%[Tiers.open_beds(Farm,field_index),status.ripe,status.empty,status.growing]
 if level>=2:field_detail.text+=" · 已蓄水 %d 畦"%status.reserve
 field_detail.text+=affinity
 for index in Layout.field_plots(field_index):
  var plot: Dictionary=Farm.plots[index]
  var label: String="空闲 · 选种" if Farm.construction.plot_open(index) else "待整地"
  if plot.crop!="":
   var grown: float=float(plot.progress)
   label=Farm.CROP_DATA[plot.crop].name+(" · 成熟" if grown>=1. else (" · 有虫" if plot.get("pests",false) else " · %d%%"%int(grown*100.)))
   if grown<1.:
    var seconds:=ceili(Farm.cultivation.remaining_seconds(plot,Farm.weather))
    label+="\n约 %d 分 %02d 秒"%[seconds/60,seconds%60] if seconds>=60 else "\n约 %d 秒"%seconds
  var card:=field_plots[index%Layout.PLOTS_PER_FIELD]
  card.text="%02d  %s"%[index+1,label]
  card.icon=hud.Cartoon.texture(plot.crop) if plot.crop!="" else null
 field_actions["harvest"].disabled=Farm.paused or int(status.ripe)==0
 field_actions["water"].disabled=Farm.paused or status.dry==0
 var plan: Dictionary=Farm.fields.replant_plan(field_index)
 field_actions["replant"].text="按上轮补种 %d 畦 · %d 种子"%[plan.rows.size(),plan.cost] if not plan.rows.is_empty() else "按上轮补种"
 field_actions["replant"].disabled=Farm.paused or plan.rows.is_empty() or Farm.seeds<int(plan.cost)
 field_actions["replant"].tooltip_text="记住每畦上次的作物与培育方式" if not plan.rows.is_empty() else "种过一轮后，即可在空畦沿用上一轮布局"
 _refresh_upgrades(level)

func _refresh_upgrades(level: int) -> void:
 var options: Array=Farm.fields.available_upgrades(field_index)
 var hint: String="设施 Lv.%d%s · %s\n开垦增加土地；本区升阶改善设施，不增加畦数。"%[level,"（满级）" if options.is_empty() else "",Tiers.effects(level,Farm.fields.specialty(field_index))]
 for choice in _upgrades:
  _upgrades[choice].visible=choice in options
  _upgrades[choice].disabled=not Farm.fields.can_upgrade(field_index,choice)
 if not options.is_empty():
  var spec: Dictionary=Farm.fields.UPGRADES[options[0]]
  var supplies:=PackedStringArray()
  for key in spec.cargo:
   supplies.append("%s %d / %d"%[Farm.PRODUCTS[key].name,mini(Farm.inventory.get(key,0),spec.cargo[key]),spec.cargo[key]])
  var next: String=spec.effect if level!=2 else "精品：湿润且无草无虫更易获得高星；育种：巨果模式概率 +3 个百分点。任选其一，从下一轮播种生效。"
  if not supplies.is_empty():next+="  所需材料 · "+"、".join(supplies)
  hint+="\n"+next if not hint.is_empty() else next
 field_upgrade_hint.text=hint
 _upgrades[""].get_parent().visible=not options.is_empty()

func open_plot(i: int) -> void:
 if i<0 or i>=Farm.plots.size():return
 if not Farm.construction.plot_open(i):
  hud.buildings.open("fields")
  return
 hud.close_modals()
 plot_index=i
 hud.toast.hide()
 _notice_timer.stop()
 plot_panel.show()
 hud._modal_backdrop.show()
 refresh()
 _fit_plot()
 hud.present_panel(plot_panel)
 _focus_plot()

func _focus_plot() -> void:
 if _seed_shelf.visible:seed_cards[Farm.selected_crop].grab_focus()
 else:
  for key in ["harvest","pest","weed","water","fertilize"]:
   if actions[key].visible and not actions[key].disabled:
    actions[key].grab_focus()
    return
  _plot_return.grab_focus()

func _fit_plot() -> void:
 if not plot_panel.visible:return
 plot_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)
 hud._fit_layout()


func open_book(tab: String = "animals") -> void:
 hud.root.show()
 hud.toast.hide()
 hud.close_modals()
 book_panel.show();hud._modal_backdrop.show();_book_switch(tab)

func close() -> void:
 plot_panel.hide();book_panel.hide();field_panel.hide()

func act(action: String) -> void:
 if plot_index<0:return
 if action=="plant":Farm.plant_plot(plot_index)
 elif action=="all":Farm.plant_empty(Layout.field_for_plot(plot_index))
 elif action=="fertilize":Farm.fertilize_plot(plot_index)
 else:Farm.tend_plot(plot_index,action)
 refresh()
 if plot_panel.visible and (not actions[action].visible or actions[action].disabled):_focus_plot()

func refresh() -> void:
 _refresh_guide()
 _refresh_field_panel()
 if not plot_panel.visible or plot_index<0 or plot_index>=Farm.plots.size():return
 var p: Dictionary=Farm.plots[plot_index];var crop: String=p["crop"]
 var empty:=crop=="";var mature: bool=not empty and float(p["progress"])>=1
 plot_title.text="第 %02d 畦 · %s"%[plot_index+1,"待播种" if empty else Farm.CROP_DATA[crop]["name"]]
 var notes: Array[String]=[]
 if p.get("weeds",false):notes.append("需要除草")
 if p.get("pests",false):notes.append("叶间有小虫")
 if not p["watered"]:notes.append("土壤偏干")
 var selected: String=Farm.selected_crop if empty else crop
 plot_state.text="%s    ·    剩余种子 %d 颗"%[Farm.CROP_DATA[selected].name,Farm.seeds] if empty else ("成熟了，可以收获。" if mature else "正在生长 · "+("照顾得很好" if notes.is_empty() else " / ".join(notes)))
 crop_art.texture=hud.Cartoon.texture(selected)
 var local_mode:int=Farm.cultivation.seed_mode(selected,Farm.planting_mode)
 var info: Dictionary=Farm.CROP_DATA[selected]
 var cfg: Dictionary=Farm.cultivation.PROFILES[selected]
 var remaining:=ceili(Farm.cultivation.remaining_seconds(p,Farm.weather))
 var result: Dictionary=Farm.cultivation.result(p.duplicate(true)) if mature else {}
 var span: Vector2i=cfg["range"]
 forecast.text=("基础 %d 秒 · 产量 %d–%d 份 · 湿润生长 +%d%% · 每次供水约 %d 秒"%[info["grow_seconds"],span.x,span.y,int(cfg["bonus"]*100),cfg["water"]]) if empty else ("进度 %d%% · 水分 %d%% · %s"%[int(p["progress"]*100),int(p.get("moisture",0.)),("★".repeat(int(result["stars"]))+" · %d 份"%int(result["amount"])) if mature else "按当前照料状态约 %d 秒"%remaining])
 _plot_gene(p,selected,local_mode,empty)
 var lock: String=Farm.crop_lock_reason(selected)
 var cost: int=Farm.cultivation.seed_cost(selected)
 _plant_note.visible=empty
 if empty:
  if not lock.is_empty():_plant_note.text=lock
  elif Farm.seeds<cost:_plant_note.text="还差 %d 颗种子，可以到小商店补给。"%(cost-Farm.seeds)
  elif info.has("element"):_plant_note.text="可正常出售。种在适性的田区可获得额外收成。"
  else:_plant_note.text=Farm.cultivation.MODES[local_mode].tip
 if not empty and p.get("giant",false):plot_title.text+=" · 巨果"
 if not empty and p.get("variant","plain")!="plain":plot_title.text+=" · 异色"
 _seed_shelf.visible=empty
 _gauges.visible=not empty
 if _notice_timer.is_stopped():_show_plot_hint()
 moisture.value=float(p.get("moisture",0.))
 modes.visible=empty
 for i in modes.get_child_count():
  var b=modes.get_child(i)
  b.set_pressed_no_signal(local_mode==i)
  b.disabled=i==2 and selected not in Farm.cultivation.GIANT_CROPS
 growth.value=0. if empty else float(p["progress"])*100
 if empty:
  for key in seed_cards:seed_cards[key].set_pressed_no_signal(key==Farm.selected_crop)
 actions["plant"].visible=empty
 actions["plant"].disabled=Farm.seeds<cost or not lock.is_empty()
 actions["plant"].text="种下%s · %d 颗种子"%[info["name"],cost]
 actions["all"].visible=empty
 if empty:
  var count: int=mini(Farm.fields.status(Layout.field_for_plot(plot_index)).empty,Farm.seeds/cost)
  actions["all"].text="本区种 %d 畦 · %d 颗种子"%[count,count*cost] if count>0 else "本区播种 · 种子不足"
  actions["all"].disabled=actions["plant"].disabled or Farm.paused or count==0
 actions["water"].visible=not empty;actions["water"].disabled=float(p.get("moisture",0.))>82. or mature
 actions["water"].text="水分 %d%% · 暂时充足"%int(p.get("moisture",0.)) if float(p.get("moisture",0.))>82. else "补浇水 · 湿润生长 +%d%%"%int(cfg["bonus"]*100)
 actions["weed"].visible=p.get("weeds",false);actions["weed"].disabled=Farm.paused
 actions["pest"].visible=p.get("pests",false);actions["pest"].disabled=Farm.paused
 actions["pest"].tooltip_text="移走叶片上的小虫。虫害会拖慢生长，并压低成熟时的产量与星级。"
 actions["fertilize"].visible=not empty
 if not empty:
  var compost:Dictionary=Farm.compost_status(plot_index)
  actions["fertilize"].disabled=not bool(compost.can_fertilize)
  actions["fertilize"].text="本轮已施堆肥" if compost.get("applied",false) else "施堆肥 · 库存 %d"%int(compost.fertilizer)
  actions["fertilize"].tooltip_text=str(compost.fertilize_reason) if not compost.can_fertilize else "消耗 1 份堆肥，只对本轮作物有效。"
 actions["harvest"].visible=not empty;actions["harvest"].disabled=not mature
 actions["harvest"].text="收下 %d 份%s"%[int(result["amount"]),info["name"]] if mature else "慢慢长大 · %d%%"%int(p["progress"]*100)

func _percent(bp:int) -> String:
 return ("%.2f"%(float(bp)/100.)).rstrip("0").rstrip(".")+"%"

func _gene_name(tag:String) -> String:
 return str({"gold":"金色","ivory":"象牙白","violet":"紫色","plain":"普通色"}.get(tag,tag))

func _plot_gene(p:Dictionary,crop:String,mode:int,empty:bool) -> void:
 var gene:Dictionary=Farm.cultivation.gene_profile(crop,mode) if empty else Farm.cultivation.planted_gene_profile(p)
 if not empty and gene.get("locked",false):
  _mutation_forecast.text="异色已确定 · "+_gene_name(str(gene.get("variant","plain")))
  if p.get("giant",false):_mutation_forecast.text+=" · 巨果"
  return
 _mutation_forecast.text="异色变异 %s · %s"%[_percent(int(gene.mutation_bp)),Farm.cultivation.MODES[int(gene.mode)].name]
 if empty and int(gene.get("compost_bp",0))>0:
  var fertilized:Dictionary=Farm.cultivation.gene_profile(crop,mode,true)
  _mutation_forecast.text+=" · 65%% 生长前施堆肥 → %s"%_percent(int(fertilized.mutation_bp))
 elif not empty and gene.get("legacy",false):
  _mutation_forecast.text+=" · 旧批次规则"
 elif not empty and gene.get("compost",false):
  _mutation_forecast.text+=" · 已计入堆肥"

func _clear(parent: Node) -> void:
 for child in parent.get_children():parent.remove_child(child);child.queue_free()

func _picture(parent: Node,key: String,size: int) -> void:
 hud.Cartoon.picture(parent,key if book_tab=="crops" else "animal_"+key,Vector2(size,size))

func _unhandled_key_input(event: InputEvent) -> void:
 if not event is InputEventKey or event.keycode!=KEY_N or event.echo or not event.pressed:return
 if event.get_modifiers_mask()!=0:return
 var focus:=get_viewport().gui_get_focus_owner()
 if focus is LineEdit or focus is TextEdit:return
 if _sketches.try_sketch(hud.get_parent()):get_viewport().set_input_as_handled()

func _divider(parent: Container,vertical: bool=false) -> void:
 var rule:=ColorRect.new()
 rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
 rule.custom_minimum_size=Vector2(1,0) if vertical else Vector2(0,1)
 rule.color=Color("d9d9c2")
 parent.add_child(rule)

func _field_button(parent: Node,label: String,action: Callable,icon: String,minimum: Vector2) -> Button:
 var b: Button=hud.button(parent,label,action,icon,minimum)
 b.focus_mode=Control.FOCUS_ALL
 b.add_theme_font_size_override("font_size",17)
 b.add_theme_color_override("font_focus_color",hud.INK)
 b.add_theme_color_override("font_hover_pressed_color",hud.INK)
 b.add_theme_color_override("font_disabled_color",Color("6d765f"))
 var selected: StyleBoxFlat=hud.style(Color("e0edd6"),11,Color("608357"))
 selected.shadow_size=0
 selected.set_border_width_all(2)
 selected.set_content_margin_all(5)
 if icon!="" and icon!="close":
  selected.content_margin_left=12
  selected.content_margin_right=12
 for state in ["normal","hover","disabled"]:
  var frame: StyleBoxFlat=b.get_theme_stylebox(state).duplicate()
  frame.set_content_margin_all(5)
  if icon!="" and icon!="close":
   frame.content_margin_left=12
   frame.content_margin_right=12
  b.add_theme_stylebox_override(state,frame)
 b.add_theme_stylebox_override("pressed",selected)
 b.add_theme_stylebox_override("hover_pressed",selected)
 var ring: StyleBoxFlat=selected.duplicate()
 ring.draw_center=false
 ring.border_color=BOOK_OCHRE
 ring.set_expand_margin_all(2)
 b.add_theme_stylebox_override("focus",ring)
 return b

# One chrome-free navigation layer, above the illustrated action cards.
func _navigation_style(b: Button,filter_chip: bool=false) -> void:
 var plain:=StyleBoxEmpty.new()
 plain.set_content_margin_all(5)
 b.add_theme_stylebox_override("normal",plain)
 var active: StyleBoxFlat=hud.style(Color("e4edd8"),10,Color.TRANSPARENT)
 active.shadow_size=0
 active.set_content_margin_all(5)
 if filter_chip:
  active.bg_color=Color.TRANSPARENT
  active.border_color=Color("6b8a59")
  active.set_border_width_all(0)
  active.border_width_bottom=3
  active.set_corner_radius_all(0)
 b.add_theme_stylebox_override("pressed",active)
 b.add_theme_stylebox_override("hover_pressed",active)

func _card_face(card: Button) -> VBoxContainer:
 var face:=VBoxContainer.new()
 card.add_child(face)
 face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 face.mouse_filter=Control.MOUSE_FILTER_IGNORE
 face.alignment=BoxContainer.ALIGNMENT_CENTER
 face.add_theme_constant_override("separation",0)
 return face

func _guide_button(parent: Node,label: String,action: Callable,icon: String="",height: int=44) -> Button:
 var b:=_field_button(parent,label,action,icon,Vector2(height,height))
 if icon!="close":b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 if icon!="" and icon!="close":
  b.icon=null
  b.accessibility_name=label
  b.text=""
  var caption:=HBoxContainer.new()
  b.add_child(caption)
  caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
  caption.alignment=BoxContainer.ALIGNMENT_CENTER
  caption.add_theme_constant_override("separation",8)
  hud.icon(caption,icon,22)
  hud.text(caption,label,18)
 return b

func _book_switch(tab: String) -> void:
 book_tab=tab
 book_key="cow" if tab=="animals" else Farm.selected_crop
 _book_filter=0
 for key in _book_tabs:_book_tabs[key].set_pressed_no_signal(key==tab)
 _book_pages.visible=tab!="sketches"
 _sketches.visible=tab=="sketches"
 _book_summary.visible=tab!="sketches"
 _book_tabs[tab].grab_focus()
 if tab=="sketches":
  _book_hint.text="步行近看按 N 写生 · 同一题材只留第一幅     /     %s     /     Esc 返回"%_sketches.Sights.clue()
  _sketches.open_pages()
 else:
  _book_hint.text="方向键浏览     Enter 选中     Esc 返回     ·     散步时按 N 写生"
  _book_snapshot={}
  _refresh_guide()
 hud.call_deferred("_fit_layout")

# Farm.changed also fires for the clock and other unrelated changes. Keep the
# focused controls intact until something visible on this spread really changes.
func _refresh_guide() -> void:
 if not book_panel.visible or book_tab=="sketches":return
 var crops:=book_tab=="crops"
 var data: Dictionary=Farm.CROP_DATA if crops else Farm.CATALOG
 var records: Dictionary=Farm.discovered_crops if crops else Farm.discovered_animals
 var counts: Dictionary={}
 if not crops:
  for a in Farm.animals:counts[a.type]=int(counts.get(a.type,0))+1
 var state: Dictionary={}
 for key in data:
  var seen:=bool(records.get(key,false))
  var info:={"new":not seen,"ready":false,"caption":"已记录" if seen else "未记录"}
  if crops:
   info.lock=Farm.crop_lock_reason(key)
   info.cost=Farm.cultivation.seed_cost(key)
   info.ready=info.lock.is_empty() and Farm.seeds>=info.cost
   if not info.lock.is_empty():info.caption="待解锁"
   elif not info.ready:info.caption="还差 %d 颗"%[info.cost-Farm.seeds]
   elif key==Farm.selected_crop:info.caption="下次播种"
  elif key=="goata":
   info.caption="野生"
   info.new=false
  else:
   info.count=counts.get(key,0)
   info.ready=info.count>0
   if info.ready:info.caption="陪伴中 · %d 位"%info.count
  state[key]=info
 var snapshot:={"cards":state}
 if crops:snapshot.crop=[Farm.day,Farm.seeds,Farm.planting_mode,Farm.selected_crop,Farm.harvest_records.duplicate()]
 else:snapshot.homes=[Farm.construction.level("barns"),Farm.construction.level("coop")]
 if snapshot==_book_snapshot:return
 _book_snapshot=snapshot
 _book_summary.text="种子 %d 颗   /   下次播种 · %s"%[Farm.seeds,Farm.CROP_DATA[Farm.selected_crop].name] if crops else "正在陪伴 · %d 位伙伴"%Farm.animals.size()
 if _book_cards.keys()!=data.keys():
  _clear(book_grid)
  _book_cards.clear()
  for key in data:
   var card:=_guide_button(book_grid,"",_book_pick.bind(key),"",108 if crops else 146)
   card.custom_minimum_size.x=144
   if crops:card.name="CropGuide_"+key
   card.toggle_mode=true
   var face:=_card_face(card)
   _picture(face,key,51 if crops else 79)
   var title: Label=hud.text(face,data[key].name,18)
   title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   var status: Label=hud.text(face,"",16)
   status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   _book_cards[key]={"button":card,"status":status}
 for key in state:
  var row: Dictionary=_book_cards[key]
  row.status.text=state[key].caption
  row.status.add_theme_color_override("font_color",BOOK_OCHRE if crops and not state[key].ready else BOOK_MUTED)
  row.button.accessibility_name=data[key].name+" · "+state[key].caption
 var available:=0
 var missing:=0
 for info in state.values():
  if info.ready:available+=1
  if info.new:missing+=1
 _book_filters[0].text="全部 · %d"%data.size()
 _book_filters[1].text=("种子就绪 · %d" if crops else "陪伴中 · %d")%available
 _book_filters[2].text="未记录 · %d"%missing
 _book_filter_changed(_book_filter)

func _book_filter_changed(index: int) -> void:
 _book_filter=index
 for i in _book_filters.size():_book_filters[i].set_pressed_no_signal(i==index)
 var first: String=""
 for key in _book_cards:
  var info: Dictionary=_book_snapshot.cards[key]
  var shown: bool=index==0 or (info.ready if index==1 else info.new)
  _book_cards[key].button.visible=shown
  if shown and first.is_empty():first=key
 _book_empty.visible=first.is_empty()
 _book_frame.visible=not first.is_empty()
 book_grid.visible=not first.is_empty()
 if first.is_empty():
  _book_missing.text="这一册都记录好了。" if index==2 else ("还没有备好种子，到小商店补给吧。" if book_tab=="crops" else "暂时没有伙伴入住。")
  _book_filters[index].grab_focus()
  return
 if not _book_cards.has(book_key) or not _book_cards[book_key].button.visible:book_key=first
 _book_pick(book_key)
 if not get_viewport().gui_get_focus_owner():_book_filters[index].grab_focus()

func _book_pick(key: String) -> void:
 book_key=key
 for id in _book_cards:_book_cards[id].button.set_pressed_no_signal(id==key)
 var selecting:=is_instance_valid(_book_select) and _book_select.has_focus()
 _clear(book_detail)
 var crops:=book_tab=="crops"
 var item: Dictionary=Farm.CROP_DATA[key] if crops else Farm.CATALOG[key]
 var info: Dictionary=_book_snapshot.cards[key]
 var hero:=VBoxContainer.new()
 hero.alignment=BoxContainer.ALIGNMENT_CENTER
 hero.size_flags_vertical=Control.SIZE_EXPAND_FILL
 book_detail.add_child(hero)
 _picture(hero,key,76 if crops else 154)
 var title: Label=hud.text(hero,item.name,25)
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 if crops:
  _crop_page(item,info)
  if selecting:_book_select.grab_focus()
 else:_animal_page(item,info)

func _guide_note(value: String,tint: Color=BOOK_MUTED,size:int=17) -> Label:
 var note: Label=hud.text(book_detail,value,size,tint)
 note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 return note

func _animal_page(item: Dictionary,info: Dictionary) -> void:
 if book_key=="goata":
  hud.text(book_detail,"野生 · 溪谷岩坡",18)
  _guide_note("山羊沿着岩坡觅食，渴了会走到溪边。它们不占家养名额，也不能领养或采奶。想留个纪念，步行靠近按 N 写生。")
  return
 var zone: String=Layout.ZONES[Layout.zone_for(book_key)].name
 var capacity: int=Farm.habitat_capacity(book_key)
 var home: String="%s · 已住 %d / %d 位"%[zone,Farm.habitat_count(book_key),capacity] if capacity else "%s · 先建好%s"%[zone,Farm.construction.site_name(Farm.construction.habitat_site(book_key))]
 _guide_pair("陪伴中 %d 位"%info.count,"长大后产蛋" if book_key=="chick" else "产出 · "+Farm.PRODUCTS[item.product].name)
 _divider(book_detail)
 hud.text(book_detail,home,17)
 if book_key in ["chicken","chick","duck"]:
  _guide_note("幼崽跟着家长活动，在线约 %d 小时长大。窝里的蛋可以收取，也可留约 %d 分钟尝试孵化。满员时蛋会留在窝里。"%[Farm.BABY_GROW_SECONDS/3600.,Farm.EGG_HATCH_SECONDS/60.])
 elif book_key=="milk_goat":_guide_note("开垦扩建田后可在小商店领养，和绵羊共住。食水充足时，每天最多产奶 %d 次。"%Farm.DAILY_QUOTA.milk_goat)
 elif book_key in ["cat","dog"]:_guide_note("白天会出门探索，一天带回一份小收获。雨天可以到小屋附近找它。")
 else:_guide_note("饿了会自己走向食槽，渴了就去喝水。下雨时，记得去小屋看看它。")

func _guide_pair(left: String,right: String) -> void:
 var pair:=HBoxContainer.new()
 pair.add_theme_constant_override("separation",14)
 book_detail.add_child(pair)
 var first: Label=hud.text(pair,left,17)
 first.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hud.text(pair,right,17)

func _crop_page(item: Dictionary,info: Dictionary) -> void:
 var cfg: Dictionary=Farm.cultivation.PROFILES[book_key]
 var span: Vector2i=cfg.range
 var mode: int=Farm.cultivation.seed_mode(book_key,Farm.planting_mode)
 _guide_note(item.tip)
 _divider(book_detail)
 _guide_pair("基础 %d 秒"%item.grow_seconds,"产量 %d–%d 份"%[span.x,span.y])
 _guide_pair("湿润生长 +%d%%"%roundi(cfg.bonus*100),"供水约 %d 秒"%cfg.water)
 _guide_pair("今日 %d 金币 / 份"%Farm.unit_price(book_key),"累计收获 %d 份"%int(Farm.harvest_records.get(book_key,0)))
 var budget: String="%s · 每畦 %d 颗"%[Farm.cultivation.MODES[mode].name,info.cost]
 if not info.lock.is_empty():budget+="   ·   待解锁"
 elif not info.ready:budget+="   ·   还差 %d 颗"%(info.cost-Farm.seeds)
 else:budget+="   ·   种子够用"
 hud.text(book_detail,budget,17,hud.INK if info.ready else BOOK_OCHRE)
 if not info.lock.is_empty():_guide_note(info.lock,BOOK_OCHRE)
 _crop_genes(mode)
 var controls:=HBoxContainer.new()
 controls.add_theme_constant_override("separation",7)
 book_detail.add_child(controls)
 _book_select=_field_button(controls,"已设为下次播种" if Farm.selected_crop==book_key else ("预选种子" if not info.lock.is_empty() else "设为下次播种"),_plan_crop,"",Vector2(0,36))
 _book_select.name="PlanNextCrop"
 _book_select.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var sow:=_field_button(controls,"去田区播种",_open_crop_field,"",Vector2(0,36))
 sow.name="OpenCropPlantField"
 sow.disabled=not info.ready
 sow.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 sow.tooltip_text="只切换到该作物和田区。选择一畦并确认后才使用种子。"

func _crop_genes(mode:int) -> void:
 _divider(book_detail)
 var base:Dictionary=Farm.cultivation.gene_profile(book_key,mode)
 _guide_note("种植路线 · "+str(base.role),hud.INK,16)
 var boosted:Dictionary=Farm.cultivation.gene_profile(book_key,mode,true)
 var mutation:="异色变异 %s  ·  施堆肥后 %s"%[_percent(int(base.mutation_bp)),_percent(int(boosted.mutation_bp))]
 var odds:=_guide_note(mutation,hud.INK,17)
 odds.name="CropGuideMutation"
 odds.mouse_filter=Control.MOUSE_FILTER_PASS
 var palette:Dictionary=base.variant_bp_by_tag
 odds.tooltip_text="%s · 金色 %s / 象牙白 %s / 紫色 %s（未施肥）。生长至 65%% 时确定；保存后不会重抽。"%[base.title,_percent(int(palette.gold)),_percent(int(palette.ivory)),_percent(int(palette.violet))]
 var recipes:=PackedStringArray()
 for i:int in Farm.cultivation.MODES.size():
  var method:Dictionary=Farm.cultivation.gene_profile(book_key,i)
  if int(method.mode)!=i:continue
  recipes.append("%s %s"%[Farm.cultivation.MODES[i].name,_percent(int(method.mutation_bp))])
 var routes:=_guide_note("各档异色： "+" · ".join(recipes),BOOK_MUTED,15)
 routes.name="CropGuidePlan"
 var one_liner:="巨果另判：水分与田区育种影响结果。" if base.supports_giant else "此作物没有巨果形态，仍可收获异色。"
 _guide_note("生长至 65% 时确定异色。"+one_liner,BOOK_MUTED,15)

func _open_crop_field() -> void:
 if not Farm.crop_lock_reason(book_key).is_empty():return
 Farm.selected_crop=book_key
 open_fields()

func _plan_crop() -> void:
 Farm.selected_crop=book_key
 _refresh_guide()
