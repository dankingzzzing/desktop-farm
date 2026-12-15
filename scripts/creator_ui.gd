extends Node

const Mode=preload("res://scripts/creator_mode.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const DATA_NAMES:={"coins":"金币","feed":"牧草","seeds":"种子","day":"游戏日","minute":"当天分钟","weather":"当前天气","weather_mode":"天气模式","animals":"动物与亲密度","plots":"田畦与作物","inventory":"库存数量","inventory_lots":"库存批次与品质","tasks":"每日任务","progress_data":"全部经营与剧情进度","dish_mail":"料理委托","delivery":"运输单","kitchen_data":"当前烹饪","recipe_book":"菜谱图鉴","recipe_mastery":"菜谱熟练度","market_data":"行情与报纸","apiary_data":"蜂箱","food":"食槽总储量","water":"水槽总储量","pen_supplies":"栏舍补给","decorations":"庭院装饰","coat_samples":"毛色样本","gates":"栏门","discovered_crops":"作物图鉴","discovered_animals":"动物图鉴"}
const PROGRESS_SECTIONS:={"moon_story":"月亮主线","valley_story":"溪谷复兴","orders":"邻里订单","fields":"田区升级","outposts":"外围牧场","smithy":"铸剑与装备","valley_lab":"实验室","fishing_gear":"钓鱼装备","fish_records":"鱼类图鉴","decor":"庭院摆放","yard":"道路与精修"}
const WEATHER:=["sun","rain","auto"]
const TAB_DATA:=2

var hud: CanvasLayer
var panel: PanelContainer
var _pages: Array[Control]=[]
var _tabs: Array[Button]=[]
var _notice: Label
var _restore: Button
var _numbers: Dictionary={}
var _weather: OptionButton
var _valley: OptionButton
var _moon: OptionButton
var _fields: OptionButton
var _tasks: Dictionary={}
var _items: OptionButton
var _amount: SpinBox
var _sections: ItemList
var _filter: LineEdit
var _path_label: Label
var _editor: CodeEdit
var _initial: Dictionary={}
var _draft: Dictionary={}
var _editor_source:=""
var _path: Array=[]
var _tab:=0
var _previous_pause:=false

func build(owner: CanvasLayer) -> void:
 hud=owner
 panel=hud.panel(hud.root,Vector2(1110,690))
 panel.name="CreatorPanel"
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.offset_left=-555;panel.offset_right=555
 panel.offset_top=-345;panel.offset_bottom=345
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",12)
 panel.add_child(body)
 var header:=HBoxContainer.new()
 body.add_child(header)
 var title: Label=hud.text(header,"创建者模式",27)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var location: Label=hud.text(header,Farm.save_dir,13,hud.MUTED)
 location.custom_minimum_size.x=346
 location.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 location.tooltip_text=Farm.save_dir
 hud.button(header,"",hud.close_modals,"close",Vector2(40,40))
 var tabs:=HBoxContainer.new()
 body.add_child(tabs)
 for index in 3:
  var tab: Button=hud.button(tabs,["常用数据","任务进度","完整存档"][index],_switch_tab.bind(index),"",Vector2(160,40))
  tab.name=["CreatorValues","CreatorTasks","CreatorRaw"][index]
  tab.toggle_mode=true
  _tabs.append(tab)
  var page:=VBoxContainer.new()
  page.size_flags_vertical=Control.SIZE_EXPAND_FILL
  page.add_theme_constant_override("separation",12)
  body.add_child(page)
  _pages.append(page)
 _build_values(_pages[0])
 _build_tasks(_pages[1])
 _build_data(_pages[2])
 _notice=hud.text(body,"",15,hud.MUTED)
 _notice.custom_minimum_size.y=42
 _notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var footer:=HBoxContainer.new()
 body.add_child(footer)
 hud.button(footer,"重置草稿",_reset,"",Vector2(132,44)).name="CreatorReset"
 _restore=hud.button(footer,"读取上次备份",_read_backup,"",Vector2(160,44))
 _restore.name="CreatorRestore"
 var spacer:=Control.new()
 spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 footer.add_child(spacer)
 hud.button(footer,"应用并保存",_apply,"basket",Vector2(170,44)).name="CreatorApply"
 panel.hide()

func _build_values(page: Control) -> void:
 var grid:=GridContainer.new()
 grid.columns=4
 grid.add_theme_constant_override("h_separation",14)
 grid.add_theme_constant_override("v_separation",12)
 page.add_child(grid)
 for spec in [["coins","金币",0.,Mode.MAX_EXACT_INTEGER],["feed","牧草",0.,Mode.MAX_EXACT_INTEGER],["seeds","种子",0.,Mode.MAX_EXACT_INTEGER],["xp","牧场经验",0.,Mode.MAX_EXACT_INTEGER],["day","游戏日",1.,Mode.MAX_EXACT_INTEGER],["minute","当天分钟",0.,1439.99]]:
  hud.text(grid,spec[1],17)
  var spin:=_spin(grid,float(spec[2]),float(spec[3]),.01 if spec[0]=="minute" else 1.)
  var key: String=spec[0]
  spin.name="CreatorNumber_"+key
  spin.value_changed.connect(_set_number.bind(key))
  _numbers[key]=spin
 hud.text(grid,"天气模式",17)
 _weather=OptionButton.new()
 _weather.custom_minimum_size=Vector2(170,40)
 grid.add_child(_weather)
 for label in ["晴天","下雨","自动变化"]:_weather.add_item(label)
 _weather.item_selected.connect(func(index):
  _draft.weather_mode=WEATHER[index]
  if index<2:_draft.weather=WEATHER[index])
 page.add_child(HSeparator.new())
 var stock:=HBoxContainer.new()
 page.add_child(stock)
 hud.text(stock,"库存数量",17)
 _items=OptionButton.new()
 _items.name="CreatorInventoryItem"
 _items.custom_minimum_size=Vector2(250,42)
 stock.add_child(_items)
 for key in Farm.PRODUCTS:
  _items.add_item(Farm.PRODUCTS[key].name)
  _items.set_item_metadata(_items.item_count-1,key)
 _items.item_selected.connect(func(_index):_refresh_amount())
 _amount=_spin(stock,0.,Mode.MAX_EXACT_INTEGER)
 _amount.name="CreatorInventoryAmount"
 _amount.value_changed.connect(func(value):
  var key: String=_items.get_selected_metadata()
  if value>0.:_draft.inventory[key]=int(value)
  else:_draft.inventory.erase(key))

func _spin(parent: Control,minimum: float,maximum: float,step: float=1.) -> SpinBox:
 var spin:=SpinBox.new()
 spin.min_value=minimum;spin.max_value=maximum;spin.step=step
 spin.custom_minimum_size=Vector2(170,42)
 parent.add_child(spin)
 return spin

func _set_number(value: float,key: String) -> void:
 if key=="xp":_draft.progress_data["xp"]=int(value)
 elif key=="minute":_draft[key]=value
 else:_draft[key]=int(value)

func _build_tasks(page: Control) -> void:
 var grid:=GridContainer.new()
 grid.columns=2
 grid.add_theme_constant_override("h_separation",18)
 grid.add_theme_constant_override("v_separation",10)
 page.add_child(grid)
 _valley=_option(grid,"溪谷复兴","CreatorValleyChapter")
 _valley.add_item("尚未完成第一章")
 for index in range(Farm.campaign.CHAPTERS.size()-1):
  _valley.add_item("已完成第 %d 章 · %s"%[index+1,Farm.campaign.CHAPTERS[index].title])
 _valley.add_item("全部完成 · 丰收祭开启")
 _valley.item_selected.connect(func(index):
  var data: Dictionary=_draft.progress_data.get("valley_story",{})
  data["chapter"]=index
  _draft.progress_data["valley_story"]=data)
 _moon=_option(grid,"月亮主线","CreatorMoonPhase")
 for phase in Mode.MOON_PHASES:_moon.add_item(phase)
 _moon.item_selected.connect(func(index):
  var error:=Mode.set_moon_phase(_draft,index)
  if error.is_empty():return
  _moon.select(int(_draft.progress_data.get(Mode.Moon.SAVE_KEY,{}).get("stage",0)))
  _status(error,true))
 _fields=_option(grid,"已开垦田畦","CreatorPlotCount")
 for count in range(Layout.STARTING_PLOTS,Layout.MAX_PLOTS+1,Layout.PLOTS_PER_FIELD):
  _fields.add_item("%d 畦"%count,count)
 _fields.item_selected.connect(func(index):Mode.set_plot_count(_draft,_fields.get_item_id(index)))
 var daily:=HBoxContainer.new()
 page.add_child(daily)
 hud.text(daily,"每日任务",17)
 for spec in [["feed","添粮"],["water","加水"],["harvest","收获"],["reward","奖励已领"]]:
  var key: String=spec[0]
  var checkbox:=CheckBox.new()
  checkbox.text=spec[1];checkbox.custom_minimum_size=Vector2(132,44)
  daily.add_child(checkbox)
  checkbox.toggled.connect(func(checked):_draft.tasks[key]=checked)
  _tasks[key]=checkbox
 var orders:=HBoxContainer.new()
 page.add_child(orders)
 hud.button(orders,"编辑邻里订单",_jump_to.bind(["progress_data","orders"]),"",Vector2(152,42))
 hud.button(orders,"编辑料理委托",_jump_to.bind(["dish_mail","orders"]),"",Vector2(152,42))
 hud.button(orders,"编辑田区升级",_jump_to.bind(["progress_data","fields"]),"",Vector2(152,42))

func _option(grid: Control,label: String,node_name: String) -> OptionButton:
 hud.text(grid,label,17)
 var choices:=OptionButton.new()
 choices.name=node_name;choices.custom_minimum_size=Vector2(300,42)
 grid.add_child(choices)
 return choices

func _build_data(page: Control) -> void:
 var split:=HBoxContainer.new()
 split.add_theme_constant_override("separation",12)
 split.size_flags_vertical=Control.SIZE_EXPAND_FILL
 page.add_child(split)
 var list:=VBoxContainer.new()
 list.custom_minimum_size.x=280
 split.add_child(list)
 var surface: StyleBoxFlat=hud.style(Color("f6f4e9"),9)
 surface.shadow_size=0
 var selection: StyleBoxFlat=hud.style(Color("dce7cf"),7,Color("cbd8b9"))
 selection.shadow_size=0
 _filter=LineEdit.new()
 _filter.placeholder_text="筛选数据区或字段名"
 _filter.add_theme_stylebox_override("normal",surface)
 _filter.add_theme_color_override("font_color",hud.INK)
 _filter.add_theme_color_override("font_placeholder_color",hud.MUTED)
 _filter.add_theme_color_override("caret_color",hud.INK)
 _filter.text_changed.connect(func(_query):_list_sections())
 list.add_child(_filter)
 _sections=ItemList.new()
 _sections.size_flags_vertical=Control.SIZE_EXPAND_FILL
 _sections.add_theme_stylebox_override("panel",surface)
 _sections.add_theme_stylebox_override("selected",selection)
 _sections.add_theme_stylebox_override("selected_focus",selection)
 _sections.add_theme_color_override("font_color",hud.INK)
 _sections.add_theme_color_override("font_selected_color",hud.INK)
 _sections.add_theme_constant_override("v_separation",8)
 _sections.item_selected.connect(_select_section)
 list.add_child(_sections)
 var data:=VBoxContainer.new()
 data.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 split.add_child(data)
 _path_label=hud.text(data,"",15,hud.MUTED)
 _editor=CodeEdit.new()
 _editor.name="CreatorRawText"
 _editor.gutters_draw_line_numbers=true
 _editor.indent_automatic=true
 _editor.size_flags_vertical=Control.SIZE_EXPAND_FILL
 _editor.custom_minimum_size.y=360
 _editor.add_theme_stylebox_override("normal",surface)
 _editor.add_theme_color_override("font_color",hud.INK)
 _editor.add_theme_color_override("line_number_color",hud.MUTED)
 _editor.add_theme_color_override("caret_color",hud.INK)
 var font:=SystemFont.new()
 font.font_names=PackedStringArray(["Cascadia Mono","Consolas","Menlo","Monospace"])
 _editor.add_theme_font_override("font",font)
 var json_colors:=CodeHighlighter.new()
 json_colors.number_color=Color("97543d")
 json_colors.symbol_color=hud.MUTED
 json_colors.add_color_region('"','"',Color("477147"))
 _editor.syntax_highlighter=json_colors
 data.add_child(_editor)

func is_open() -> bool:
 return panel.visible

func open() -> void:
 if not Mode.enabled() or is_open():return
 hud.close_modals()
 _previous_pause=Farm.paused
 Farm.paused=true
 _initial=Farm.save_snapshot()
 _draft=_initial.duplicate(true)
 _path=[];_tab=0
 _filter.clear()
 _restore.disabled=not Mode.backup_exists(Farm)
 hud.toast.hide()
 panel.show()
 hud._modal_backdrop.show()
 hud.present_panel(panel)
 _show_tab(0)
 _status("编辑期间暂停农场。点「应用并保存」后重载场景。")

func close() -> void:
 if not is_open():return
 panel.hide()
 Farm.paused=_previous_pause
 _draft.clear();_initial.clear()
 _editor.clear();_editor_source=""

func _status(value: String,warning: bool=false) -> void:
 _notice.text=value
 _notice.add_theme_color_override("font_color",Color("a65a42") if warning else hud.MUTED)

func _commit_spin() -> void:
 var focus:=get_viewport().gui_get_focus_owner()
 for spin in _numbers.values()+[_amount]:
  if spin.get_line_edit()==focus:spin.apply()

func _switch_tab(index: int) -> void:
 _commit_spin()
 for i in _tabs.size():_tabs[i].set_pressed_no_signal(i==_tab)
 if not _stage_text():return
 if index!=TAB_DATA:
  if not _draft.has_all(_initial.keys()):
   _status("完整存档缺少字段。请补齐字段或重置草稿。",true)
   return
  var error:=Mode._shape(_draft,_initial,"")
  if not error.is_empty():_status(error,true);return
 _show_tab(index)

func _show_tab(index: int) -> void:
 _tab=index
 for i in _pages.size():
  _pages[i].visible=i==index
  _tabs[i].set_pressed_no_signal(i==index)
 if index==TAB_DATA:
  _list_sections()
  _display_value()
 else:_refresh_forms()

func _refresh_forms() -> void:
 for key in _numbers:
  var value: Variant=_draft.progress_data.get("xp",0) if key=="xp" else _draft[key]
  _numbers[key].set_value_no_signal(float(value) if Mode._number(value) else 0.)
 _weather.select(maxi(0,WEATHER.find(_draft.weather_mode)))
 _valley.select(clampi(int(_draft.progress_data.get("valley_story",{}).get("chapter",0)),0,_valley.item_count-1))
 _moon.select(clampi(int(_draft.progress_data.get(Mode.Moon.SAVE_KEY,{}).get("stage",0)),0,_moon.item_count-1))
 _fields.select(clampi((int(_draft.plots.size())-Layout.STARTING_PLOTS)/Layout.PLOTS_PER_FIELD,0,_fields.item_count-1))
 for key in _tasks:_tasks[key].set_pressed_no_signal(bool(_draft.tasks.get(key,false)))
 _refresh_amount()

func _refresh_amount() -> void:
 _amount.set_value_no_signal(float(_draft.inventory.get(_items.get_selected_metadata(),0)))

func _rows_for_sections() -> Array:
 var rows: Array=[["完整存档",[]]]
 for key in PROGRESS_SECTIONS:rows.append([PROGRESS_SECTIONS[key],["progress_data",key]])
 rows.append(["料理委托列表",["dish_mail","orders"]])
 var keys:=_draft.keys()
 keys.sort()
 for key in keys:rows.append([DATA_NAMES.get(key,key),[key]])
 return rows

func _list_sections() -> void:
 _sections.clear()
 var query:=_filter.text.strip_edges().to_lower()
 for row in _rows_for_sections():
  var path:=_path_string(row[1])
  var caption: String=row[0]
  if not query.is_empty() and not (caption+" "+path).to_lower().contains(query):continue
  var index:=_sections.item_count
  _sections.add_item(caption)
  _sections.set_item_metadata(index,row[1])
  _sections.set_item_tooltip(index,path)
  if row[1]==_path:_sections.select(index)

func _path_string(path: Array) -> String:
 return "/" if path.is_empty() else "/"+"/".join(PackedStringArray(path))

func _select_section(index: int) -> void:
 if not _stage_text():
  _list_sections()
  return
 _path=_sections.get_item_metadata(index)
 _display_value()

func _jump_to(path: Array) -> void:
 _path=path
 _filter.clear()
 _show_tab(TAB_DATA)

func _display_value() -> void:
 var data: Variant=_draft
 for key in _path:
  if not data is Dictionary:
   data=null
   break
  data=data.get(key,[] if _path==["progress_data","orders"] else {})
 _path_label.text=_path_string(_path)
 _editor_source=JSON.stringify(data,"  ",true,true)
 _editor.text=_editor_source

func _stage_text() -> bool:
 if _tab!=TAB_DATA or _editor.text==_editor_source:return true
 var parser:=JSON.new()
 if parser.parse(_editor.text)!=OK:
  _status("JSON 第 %d 行 · %s"%[parser.get_error_line()+1,parser.get_error_message()],true)
  return false
 if _path.is_empty():
  if not parser.data is Dictionary:_status("完整存档需要 JSON 对象。",true);return false
  _draft=parser.data
 else:
  var parent:=_draft
  for i in _path.size()-1:
   var next: Variant=parent.get(_path[i],{})
   if not next is Dictionary:
    _status(_path_string(_path.slice(0,i+1))+" 需要对象",true)
    return false
   parent[_path[i]]=next
   parent=next
  parent[_path.back()]=parser.data
 _editor_source=_editor.text
 _status("草稿待应用。")
 return true

func _reset() -> void:
 _draft=_initial.duplicate(true)
 _show_tab(_tab)
 _status("已重置草稿。")

func _read_backup() -> void:
 var data:=Mode.read_backup(Farm)
 if data.is_empty():_status("未能读取备份。",true);return
 var problem:=Mode._validate(Farm,data,_initial)
 if not problem.is_empty():_status(problem,true);return
 _draft=data
 _show_tab(_tab)
 _status("已读取上次备份。点「应用并保存」后恢复。")

func _apply() -> void:
 _commit_spin()
 if not _stage_text():return
 if JSON.stringify(_draft)==JSON.stringify(_initial):
  _status("草稿与当前存档数据相同。")
  return
 var problem:=Mode.apply(Farm,_draft)
 if not problem.is_empty():
  _status(problem,true)
  return
 hud.get_parent().reload_after_creator()
