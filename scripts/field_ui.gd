extends Node
const Layout=preload("res://scripts/ranch_layout.gd")
const ElementPrep=preload("res://scripts/element_prep_ui.gd")
var hud: CanvasLayer
var plot_panel: PanelContainer
var book_panel: PanelContainer
var field_panel: PanelContainer
var field_scroll: ScrollContainer
var field_index:=0
var field_tabs: Array[Button]=[]
var field_plots: Array[Button]=[]
var field_title: Label
var field_total: Label
var field_detail: Label
var field_open_content: VBoxContainer
var field_upgrade_hint: Label
var field_notice: Label
var field_actions: Dictionary={}
var _upgrades: Dictionary={}
var _element_prep: VBoxContainer
var plot_index := -1
var plot_title: Label
var plot_state: Label
var moisture: ProgressBar
var modes: HBoxContainer
var growth: ProgressBar
var choose: OptionButton
var actions: Dictionary = {}
var crop_keys: Array = []
var book_grid: GridContainer
var book_detail: VBoxContainer
var crop_art: TextureRect
var forecast: Label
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
 plot_panel=hud.panel(hud.root,Vector2(820,760));plot_panel.name="FieldCare"
 plot_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 plot_panel.offset_left=-410;plot_panel.offset_right=410;plot_panel.offset_top=-380;plot_panel.offset_bottom=380
 var body:=VBoxContainer.new();body.add_theme_constant_override("separation",12);plot_panel.add_child(body)
 var top:=HBoxContainer.new();body.add_child(top);hud.icon(top,"seed",32)
 plot_title=hud.text(top,"我的小菜园",25);plot_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hud.button(top,"回到田区",func():open_fields(Layout.field_for_plot(plot_index)),"seed",Vector2(112,38))
 hud.button(top,"",hud.close_modals,"close",Vector2(38,38))
 var summary:=HBoxContainer.new();summary.add_theme_constant_override("separation",16);body.add_child(summary)
 crop_art=hud.icon(summary,"carrot",82);crop_art.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var details:=VBoxContainer.new();details.size_flags_horizontal=Control.SIZE_EXPAND_FILL;summary.add_child(details)
 plot_state=hud.text(details,"",18);plot_state.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;plot_state.custom_minimum_size=Vector2(640,46)
 forecast=hud.text(details,"",14,hud.MUTED);forecast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;forecast.custom_minimum_size.x=640
 growth=ProgressBar.new();growth.custom_minimum_size=Vector2(760,14);growth.show_percentage=false
 growth.add_theme_stylebox_override("background",hud.style(Color("e9e5d2"),8));growth.add_theme_stylebox_override("fill",hud.style(Color("a1bc7d"),8));body.add_child(growth)
 moisture=ProgressBar.new();moisture.show_percentage=false;moisture.custom_minimum_size=Vector2(760,8);body.add_child(moisture)
 moisture.add_theme_stylebox_override("background",hud.style(Color("e9eee7"),4));moisture.add_theme_stylebox_override("fill",hud.style(Color("91b9b5"),4))
 hud.text(body,"种子手账  /  菜园日常与幻想种植",18)
 var seed_scroll:=ScrollContainer.new();seed_scroll.custom_minimum_size.y=170;seed_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;body.add_child(seed_scroll)
 var seed_row:=GridContainer.new();seed_row.columns=6;seed_row.add_theme_constant_override("h_separation",12);seed_row.add_theme_constant_override("v_separation",6);seed_scroll.add_child(seed_row)
 choose=OptionButton.new();choose.hide();body.add_child(choose)
 for key in crop_keys:
  choose.add_item(Farm.CROP_DATA[key]["name"])
  var card:=VBoxContainer.new();seed_row.add_child(card);card.add_theme_constant_override("separation",3)
  var pick:=Button.new();pick.custom_minimum_size=Vector2(112,52);pick.tooltip_text=Farm.CROP_DATA[key]["tip"];card.add_child(pick)
  var icon:=TextureRect.new();icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.texture=hud.Cartoon.texture(key);icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);icon.offset_left=18;icon.offset_right=-18;icon.offset_top=6;icon.offset_bottom=-6;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;pick.add_child(icon)
  pick.pressed.connect(func():Farm.selected_crop=key;refresh())
  seed_cards[key]=pick
  var crop_label: Label=hud.text(card,Farm.CROP_DATA[key]["name"],13);crop_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 choose.item_selected.connect(func(i):Farm.selected_crop=crop_keys[i];refresh())
 modes=HBoxContainer.new();modes.add_theme_constant_override("separation",10);body.add_child(modes)
 for i in Farm.cultivation.MODES.size():
  var mode_index: int=i;var spec: Dictionary=Farm.cultivation.MODES[i]
  var pick=hud.button(modes,spec["name"],func():Farm.planting_mode=mode_index;refresh(),"",Vector2(245,40));pick.name="CultivationMode%d"%i;pick.tooltip_text=spec["tip"]
 var grid:=GridContainer.new();grid.columns=2;grid.add_theme_constant_override("h_separation",12);grid.add_theme_constant_override("v_separation",10);body.add_child(grid)
 for spec in [["plant","种下这一畦","seed"],["water","给菜苗喝水","water"],["weed","拔除杂草","leaf"],["pest","捉走小虫","paw"],["harvest","收下成熟蔬菜","basket"],["all","本区空田播同种","seed"]]:
  var action: String=spec[0]
  actions[action]=hud.button(grid,spec[1],func():act(action),spec[2],Vector2(375,44))
 var spacer:=Control.new();spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(spacer)
 hud.text(body,"杂草与小虫也可直接点击清理。雨天会自动浇水。",13,hud.MUTED)
 hud.button(body,"打开作物手帐 · 查看种植与今日价格",func():open_book("crops"),"leaf",Vector2(760,40))
 plot_panel.hide()
 book_panel=hud.panel(hud.root,Vector2(1060,680));book_panel.name="FieldGuide"
 book_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 book_panel.offset_left=-530;book_panel.offset_right=530;book_panel.offset_top=-340;book_panel.offset_bottom=340
 book_panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
 book_panel.grow_vertical=Control.GROW_DIRECTION_BOTH
 var book:=VBoxContainer.new();book.add_theme_constant_override("separation",12);book_panel.add_child(book)
 var title:=HBoxContainer.new();book.add_child(title)
 var label: Label=hud.text(title,"牧场图鉴",28);label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _book_summary=hud.text(title,"",17,BOOK_MUTED)
 title.add_theme_constant_override("separation",20)
 _guide_button(title,"",hud.close_modals,"close",38).tooltip_text="关闭图鉴 · Esc"
 var tabs:=HBoxContainer.new();tabs.add_theme_constant_override("separation",10);book.add_child(tabs)
 _book_tabs.animals=_guide_button(tabs,"动物 · %d 种"%Farm.CATALOG.size(),_book_switch.bind("animals"),"paw")
 _guide_button(tabs,"异色手帐",func():hud.actions.open_guide(),"heart")
 _book_tabs.crops=_guide_button(tabs,"作物 · %d 种"%Farm.CROP_DATA.size(),_book_switch.bind("crops"),"seed")
 _sketch_tab=_guide_button(tabs,"溪谷写生",_book_switch.bind("sketches"),"leaf")
 _sketch_tab.name="ValleySketchTab"
 _book_tabs.sketches=_sketch_tab
 for tab in _book_tabs.values():tab.toggle_mode=true
 _book_pages=HBoxContainer.new()
 _book_pages.add_theme_constant_override("separation",18)
 _book_pages.size_flags_vertical=Control.SIZE_EXPAND_FILL
 book.add_child(_book_pages)
 var index:=VBoxContainer.new()
 index.custom_minimum_size.x=612
 index.add_theme_constant_override("separation",10)
 _book_pages.add_child(index)
 var filters:=HBoxContainer.new()
 filters.add_theme_constant_override("separation",8)
 index.add_child(filters)
 for i in 3:
  var chip:=_guide_button(filters,"",_book_filter_changed.bind(i),"",38)
  chip.toggle_mode=true
  _book_filters.append(chip)
 book_grid=GridContainer.new()
 book_grid.columns=4
 book_grid.add_theme_constant_override("h_separation",8)
 book_grid.add_theme_constant_override("v_separation",8)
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
 _book_hint=hud.text(book,"",16,BOOK_MUTED)
 book_panel.hide();Farm.changed.connect(refresh)

func _build_field_panel() -> void:
 field_panel=hud.panel(hud.root,Vector2(940,590));field_panel.name="FieldManagement"
 field_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 field_panel.offset_left=-470;field_panel.offset_right=470
 field_panel.offset_top=-295;field_panel.offset_bottom=295
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",12)
 field_panel.add_child(body)
 var heading:=HBoxContainer.new()
 body.add_child(heading);hud.icon(heading,"seed",30)
 var title: Label=hud.text(heading,"田区管理",25)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 field_total=hud.text(heading,"",15,hud.MUTED)
 hud.button(heading,"",hud.close_modals,"close",Vector2(38,38))
 var sections:=HBoxContainer.new()
 sections.add_theme_constant_override("separation",8)
 body.add_child(sections)
 for index in Layout.FIELD_SECTIONS.size():
  var tab: Button=hud.button(sections,Layout.FIELD_SECTIONS[index].name,_select_field.bind(index),"",Vector2(130,52))
  tab.name="FieldSection%d"%index
  tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  field_tabs.append(tab)
 field_scroll=ScrollContainer.new()
 field_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 field_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 body.add_child(field_scroll)
 var details:=VBoxContainer.new()
 details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 details.add_theme_constant_override("separation",12)
 field_scroll.add_child(details)
 field_title=hud.text(details,"",20)
 field_detail=hud.text(details,"",16,hud.MUTED)
 field_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var opening:=HBoxContainer.new()
 details.add_child(opening)
 field_actions["unlock"]=hud.button(opening,"开垦田地",func():
  if field_index==1:hud.buildings.open("fields")
  else:Farm.fields.unlock(field_index),"seed",Vector2(225,42))
 field_actions["unlock"].name="UnlockField"
 field_actions["story"]=hud.button(opening,"查看溪谷复兴第 1 章",func():hud.journal_ui.open_campaign(1 if field_index==Farm.fields.DEW else 0),"app",Vector2(245,42))
 field_actions["story"].name="OpenFieldStory"
 field_open_content=VBoxContainer.new()
 field_open_content.add_theme_constant_override("separation",10)
 details.add_child(field_open_content)
 var grid:=GridContainer.new()
 grid.columns=3
 grid.add_theme_constant_override("h_separation",8);grid.add_theme_constant_override("v_separation",8)
 field_open_content.add_child(grid)
 for offset in Layout.PLOTS_PER_FIELD:
  var plot: Button=hud.button(grid,"",_open_field_plot.bind(offset),"",Vector2(220,42))
  plot.name="FieldPlot%d"%offset
  plot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  field_plots.append(plot)
 var care:=HBoxContainer.new()
 field_open_content.add_child(care)
 field_actions["harvest"]=hud.button(care,"收获本区",func():Farm.harvest_field(field_index),"basket",Vector2(156,42))
 field_actions["harvest"].name="HarvestField"
 field_actions["water"]=hud.button(care,"浇水本区",func():Farm.water_field(field_index),"water",Vector2(156,42))
 field_actions["replant"]=hud.button(care,"按上轮补种",func():Farm.replant_field(field_index),"seed",Vector2(280,42))
 field_actions["replant"].name="ReplantField"
 field_upgrade_hint=hud.text(field_open_content,"",15,hud.MUTED)
 field_upgrade_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var upgrades:=HBoxContainer.new()
 field_open_content.add_child(upgrades)
 for row in [["","UpgradeFieldReservoir","water"],["quality","SpecializeFieldQuality","leaf"],["giant","SpecializeFieldGiant","seed"],["soil","UpgradeFieldSoil","leaf"],["conduit","UpgradeFieldConduit","seed"]]:
  var choice: String=row[0]
  var spec: Dictionary=Farm.fields.UPGRADES[choice]
  var button: Button=hud.button(upgrades,"%s · %d 金币"%[spec.name,spec.coins],func():Farm.fields.upgrade(field_index,choice),row[2],Vector2(235,42))
  button.name=row[1]
  button.tooltip_text=spec.effect
  _upgrades[choice]=button
 details.add_child(HSeparator.new())
 _element_prep=ElementPrep.new()
 details.add_child(_element_prep);_element_prep.build(hud)
 field_notice=hud.text(body,"",15,hud.GREEN)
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

func _select_field(section: int) -> void:
 field_index=section
 field_scroll.scroll_vertical=0
 field_notice.hide()
 for i in field_tabs.size():
  field_tabs[i].add_theme_stylebox_override("normal",hud.style(Color("dde8d2") if i==section else Color("f6efd9"),10))
 _refresh_field_panel()

func notice(value: String) -> void:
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
 field_total.text="已开垦 %d / %d 畦"%[Farm.construction.field_count()+Farm.plots.size()-Layout.STARTING_PLOTS,Layout.MAX_PLOTS]
 for i in field_tabs.size():
  field_tabs[i].text="%s\n%s"%[Layout.FIELD_SECTIONS[i].name,"Lv.%d"%Farm.fields.level(i) if Farm.fields.is_open(i) else "待解锁"]
 field_title.text=field_name+(" · Lv.%d"%level if unlocked else " · 新增 %d 畦"%Layout.PLOTS_PER_FIELD)
 field_actions["unlock"].visible=not unlocked
 field_actions["story"].visible=not unlocked and field_index in [Farm.fields.EXTENSION,Farm.fields.DEW]
 field_actions["story"].text="查看溪谷复兴第 %d 章"%[2 if field_index==Farm.fields.DEW else 1]
 field_open_content.visible=unlocked
 _element_prep.refresh()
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
 var status: Dictionary=Farm.fields.status(field_index)
 field_detail.text="成熟 %d 畦 · 空闲 %d 畦 · 生长 %d 畦"%[status.ripe,status.empty,mini(Layout.PLOTS_PER_FIELD,Farm.construction.field_count())-int(status.ripe)-int(status.empty)]
 if level>=2:field_detail.text+=" · 已蓄水 %d 畦"%status.reserve
 field_detail.text+=affinity
 var can_water:=false
 for index in Layout.field_plots(field_index):
  var plot: Dictionary=Farm.plots[index]
  var label: String="空闲 · 选种" if Farm.construction.plot_open(index) else "待整地"
  if plot.crop!="":
   var grown: float=float(plot.progress)
   label=Farm.CROP_DATA[plot.crop].name+(" · 成熟" if grown>=1. else " · %d%%"%int(grown*100.))
   can_water=can_water or (grown<1. and float(plot.moisture)<=82.)
  field_plots[index%Layout.PLOTS_PER_FIELD].text="%02d  %s"%[index+1,label]
 field_actions["harvest"].disabled=Farm.paused or int(status.ripe)==0
 field_actions["water"].disabled=Farm.paused or not can_water
 var plan: Dictionary=Farm.fields.replant_plan(field_index)
 field_actions["replant"].text="按上轮补种 %d 畦 · %d 种子"%[plan.rows.size(),plan.cost] if not plan.rows.is_empty() else "按上轮补种"
 field_actions["replant"].disabled=Farm.paused or plan.rows.is_empty() or Farm.seeds<int(plan.cost)
 field_actions["replant"].tooltip_text="记住每畦上次的作物与培育方式" if not plan.rows.is_empty() else "种过一轮后，即可在空畦沿用上一轮布局"
 _refresh_upgrades(level)

func _refresh_upgrades(level: int) -> void:
 var installed:=PackedStringArray()
 if level>=2:installed.append("蓄水补浇")
 if level>=3:installed.append(Farm.fields.SPECIALTIES[Farm.fields.specialty(field_index)]+"专精")
 if level>=4:installed.append("生长速度 +20%")
 if level>=5:installed.append("元素收成 +1")
 var options: Array=Farm.fields.available_upgrades(field_index)
 var hint: String="已建 · "+"、".join(installed) if not installed.is_empty() else ""
 for choice in _upgrades:
  _upgrades[choice].visible=choice in options
  _upgrades[choice].disabled=not Farm.fields.can_upgrade(field_index,choice)
 if not options.is_empty():
  var spec: Dictionary=Farm.fields.UPGRADES[options[0]]
  var supplies:=PackedStringArray()
  for key in spec.cargo:
   supplies.append("%s %d / %d"%[Farm.PRODUCTS[key].name,mini(Farm.inventory.get(key,0),spec.cargo[key]),spec.cargo[key]])
  var next: String=spec.effect if level!=2 else "金星牌为精品，果实牌为育种。任选一项，从下一轮播种生效。"
  if not supplies.is_empty():next+="  所需材料 · "+"、".join(supplies)
  hint+="\n"+next if not hint.is_empty() else next
 field_upgrade_hint.text=hint

func open_plot(i: int) -> void:
 if i<0 or i>=Farm.plots.size():return
 if not Farm.construction.plot_open(i):
  hud.buildings.open("fields")
  return
 hud.close_modals();plot_index=i;plot_panel.show();hud._modal_backdrop.show();hud.present_panel(plot_panel);refresh()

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
 else:Farm.tend_plot(plot_index,action)
 refresh()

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
 plot_state.text="选好种子，再种下一轮期待。" if empty else ("成熟了，可以收获。" if mature else "正在生长 · "+("照顾得很好" if notes.is_empty() else " / ".join(notes)))
 var selected: String=Farm.selected_crop if empty else crop
 crop_art.texture=hud.Cartoon.texture(selected)
 if empty and Farm.planting_mode==2 and selected not in Farm.cultivation.GIANT_CROPS:Farm.planting_mode=0
 var info: Dictionary=Farm.CROP_DATA[selected]
 var cfg: Dictionary=Farm.cultivation.PROFILES[selected]
 var remaining:=ceili((1.-float(p["progress"]))*float(info["grow_seconds"])/((1.+float(cfg["bonus"]) if p["watered"] else .58)*float(p.get("soil_growth",1.))))
 var result: Dictionary=Farm.cultivation.result(p) if mature else {}
 var span: Vector2i=cfg["range"]
 forecast.text=("基础 %d 秒 · 产量 %d–%d 份 · 湿润生长 +%d%% · 每次供水约 %d 秒"%[info["grow_seconds"],span.x,span.y,int(cfg["bonus"]*100),cfg["water"]]) if empty else ("进度 %d%% · 水分 %d%% · %s"%[int(p["progress"]*100),int(p.get("moisture",0.)),("★".repeat(int(result["stars"]))+" · %d 份"%int(result["amount"])) if mature else "按当前状态约 %d 秒"%remaining])
 var lock: String=Farm.crop_lock_reason(selected)
 if empty and not lock.is_empty():forecast.text+="\n"+lock
 if empty and info.has("element"):forecast.text+="\n"+Farm.elements.TYPES[info.element].skill+" · "+Farm.elements.TYPES[info.element].effect
 if not empty and p.get("giant",false):plot_title.text+=" · 巨果"
 if not empty and p.get("variant","plain")!="plain":plot_title.text+=" · 异色"
 moisture.value=float(p.get("moisture",0.));moisture.visible=not empty
 modes.visible=empty
 for i in modes.get_child_count():
  var b=modes.get_child(i);b.add_theme_stylebox_override("normal",hud.style(Color("dde8d2") if Farm.planting_mode==i else Color("f5f4e9"),9))
  b.disabled=i==2 and selected not in Farm.cultivation.GIANT_CROPS
 growth.value=0. if empty else float(p["progress"])*100
 choose.select(crop_keys.find(Farm.selected_crop));choose.disabled=not empty
 for key in seed_cards:
  seed_cards[key].disabled=not empty
  seed_cards[key].add_theme_stylebox_override("normal",hud.style(Color("dce8c8") if key==Farm.selected_crop else Color("f6efd9"),12))
 actions["plant"].visible=empty;actions["plant"].disabled=Farm.seeds<Farm.cultivation.seed_cost(selected) or not lock.is_empty()
 actions["plant"].text="种下"+info["name"]+" · 种子 -%d"%Farm.cultivation.seed_cost(selected)
 actions["all"].visible=empty;actions["all"].disabled=actions["plant"].disabled
 actions["water"].visible=not empty;actions["water"].disabled=float(p.get("moisture",0.))>82. or mature
 actions["water"].text="水分 %d%% · 暂时充足"%int(p.get("moisture",0.)) if float(p.get("moisture",0.))>82. else "补浇水 · 湿润生长 +%d%%"%int(cfg["bonus"]*100)
 actions["weed"].visible=p.get("weeds",false);actions["weed"].disabled=false
 actions["pest"].visible=p.get("pests",false);actions["pest"].disabled=false
 actions["harvest"].visible=not empty;actions["harvest"].disabled=not mature
 actions["harvest"].text="收下 %d 份%s"%[int(result["amount"]),info["name"]] if mature else "慢慢长大 · %d%%"%int(p["progress"]*100)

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

func _guide_button(parent: Node,label: String,action: Callable,icon: String="",height: int=44) -> Button:
 var b: Button=hud.button(parent,label,action,icon,Vector2(height,height))
 b.focus_mode=Control.FOCUS_ALL
 b.add_theme_color_override("font_focus_color",hud.INK)
 b.add_theme_font_size_override("font_size",17)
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
 var selected: StyleBoxFlat=hud.style(Color("e0edd6"),11,Color("608357"))
 selected.shadow_size=0
 selected.set_border_width_all(2)
 selected.set_content_margin_all(5)
 for state in ["normal","hover"]:
  var frame: StyleBoxFlat=b.get_theme_stylebox(state).duplicate()
  frame.set_content_margin_all(5)
  b.add_theme_stylebox_override(state,frame)
 b.add_theme_stylebox_override("pressed",selected)
 b.add_theme_stylebox_override("hover_pressed",selected)
 b.add_theme_color_override("font_hover_pressed_color",hud.INK)
 var ring: StyleBoxFlat=selected.duplicate()
 ring.draw_center=false
 ring.border_color=BOOK_OCHRE
 ring.set_expand_margin_all(3)
 b.add_theme_stylebox_override("focus",ring)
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
  _book_hint.text="方向键移动 · 回车选中 · Esc 返回          散步时近看野生动物、花间蝶或雨中泊舟，按 N 写生。"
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
   var card:=_guide_button(book_grid,"",_book_pick.bind(key),"",104 if crops else 138)
   card.custom_minimum_size.x=147
   card.toggle_mode=true
   var face:=VBoxContainer.new()
   card.add_child(face)
   face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
   face.mouse_filter=Control.MOUSE_FILTER_IGNORE
   face.alignment=BoxContainer.ALIGNMENT_CENTER
   face.add_theme_constant_override("separation",0)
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
 _picture(hero,key,108 if crops else 154)
 var title: Label=hud.text(hero,item.name,25)
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 if crops:
  _crop_page(item,info)
  if selecting:_book_select.grab_focus()
 else:_animal_page(item,info)

func _guide_note(value: String,tint: Color=BOOK_MUTED) -> void:
 var note: Label=hud.text(book_detail,value,17,tint)
 note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func _animal_page(item: Dictionary,info: Dictionary) -> void:
 if book_key=="goata":
  hud.text(book_detail,"野生 · 溪谷岩坡",18)
  _guide_note("山羊沿着岩坡觅食，渴了会走到溪边。它们不占家养名额，也不能领养或采奶。想留个纪念，步行靠近按 N 写生。")
  return
 var zone: String=Layout.ZONES[Layout.zone_for(book_key)].name
 var capacity: int=Farm.habitat_capacity(book_key)
 var home: String="%s · 已住 %d / %d 位"%[zone,Farm.habitat_count(book_key),capacity] if capacity else "%s · 先建好%s"%[zone,Farm.construction.site_name(Farm.construction.habitat_site(book_key))]
 hud.text(book_detail,"陪伴中 %d 位   /   %s"%[info.count,"长大后产蛋" if book_key=="chick" else "产出 · "+Farm.PRODUCTS[item.product].name],18)
 hud.text(book_detail,home,17)
 if book_key in ["chicken","chick","duck"]:
  _guide_note("幼崽跟着家长活动，在线约 %d 小时长大。窝里的蛋可以收取，也可留约 %d 分钟尝试孵化。满员时蛋会留在窝里。"%[Farm.BABY_GROW_SECONDS/3600.,Farm.EGG_HATCH_SECONDS/60.])
 elif book_key=="milk_goat":_guide_note("开垦扩建田后可在小商店领养，和绵羊共住。食水充足时，每天最多产奶 %d 次。"%Farm.DAILY_QUOTA.milk_goat)
 elif book_key in ["cat","dog"]:_guide_note("白天会出门探索，一天带回一份小收获。雨天可以到小屋附近找它。")
 else:_guide_note("饿了会自己走向食槽，渴了就去喝水。下雨时，记得去小屋看看它。")

func _crop_page(item: Dictionary,info: Dictionary) -> void:
 var cfg: Dictionary=Farm.cultivation.PROFILES[book_key]
 var span: Vector2i=cfg.range
 var mode: int=Farm.cultivation.seed_mode(book_key,Farm.planting_mode)
 _guide_note(item.tip)
 hud.text(book_detail,"基础 %d 秒   /   产量 %d–%d 份"%[item.grow_seconds,span.x,span.y],17)
 hud.text(book_detail,"湿润生长 +%d%%   /   供水约 %d 秒"%[roundi(cfg.bonus*100),cfg.water],17)
 hud.text(book_detail,"今日 %d 金币 / 份   /   累计收获 %d 份"%[Farm.unit_price(book_key),int(Farm.harvest_records.get(book_key,0))],17)
 var budget: String="%s · 每畦 %d 颗"%[Farm.cultivation.MODES[mode].name,info.cost]
 if not info.lock.is_empty():budget+="   /   待解锁"
 elif not info.ready:budget+="   /   还差 %d 颗"%(info.cost-Farm.seeds)
 else:budget+="   /   种子够用"
 hud.text(book_detail,budget,17,hud.INK if info.ready else BOOK_OCHRE)
 if not info.lock.is_empty():_guide_note(info.lock,BOOK_OCHRE)
 _book_select=_guide_button(book_detail,"已设为下次播种" if Farm.selected_crop==book_key else ("预选 · 解锁后播种" if not info.lock.is_empty() else "设为下次播种"),_plan_crop,"seed")
 _book_select.name="PlanNextCrop"

func _plan_crop() -> void:
 Farm.selected_crop=book_key
 _refresh_guide()
