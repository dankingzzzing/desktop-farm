extends RefCounted

# Drafts belong to this visit to the management screen. Changing sections
# keeps the draft, closing management discards it, and only Apply spends seeds.
const Layout=preload("res://scripts/ranch_layout.gd")
var ui: Node
var page: VBoxContainer
var details: VBoxContainer
var toggle: Button
var requests: HBoxContainer
var order_buttons: Array[Button]=[]
var hint: Label
var balance: Label
var apply: Button
var clear: Button
var fill: Button
var repeat: Button
var crops: Dictionary={}
var modes: Array[Button]=[]
var cards: Array[Button]=[]
var row_buttons: Array[Button]=[]
var draft: Dictionary={}
var crop: String
var mode: int

func _button(parent: Control,label: String,callback: Callable,height:=38) -> Button:
 var b: Button=ui._field_button(parent,label,callback,"",Vector2(0,height))
 b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 b.add_theme_constant_override("icon_max_width",30)
 return b

func _grid(columns: int) -> GridContainer:
 var grid:=GridContainer.new()
 grid.columns=columns
 grid.add_theme_constant_override("h_separation",8)
 grid.add_theme_constant_override("v_separation",6)
 page.add_child(grid)
 return grid

func build(owner: Node,header: Control,normal: VBoxContainer) -> void:
 ui=owner
 details=normal
 toggle=ui._field_button(header,"播种计划",_toggle,"seed",Vector2(150,40))
 toggle.name="PlanSowing"
 page=VBoxContainer.new()
 page.name="SowingPlan"
 page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 page.add_theme_constant_override("separation",10)
 ui.field_scroll.add_child(page)
 page.hide()
 requests=HBoxContainer.new()
 requests.add_theme_constant_override("separation",8)
 page.add_child(requests)
 ui.hud.text(requests,"订单缺口",16,ui.BOOK_MUTED)
 for i in 3:
  var order_button:=_button(requests,"",plan_order.bind(i),34)
  order_button.name="Request%d"%i
  order_button.add_theme_font_size_override("font_size",16)
  order_buttons.append(order_button)
 var shelf:=_grid(5)
 for key in Farm.CROP_DATA:
  var card:=_button(shelf,Farm.CROP_DATA[key].name,_choose.bind(key))
  card.name="Sow_"+key
  card.icon=ui.hud.Cartoon.texture(key)
  card.toggle_mode=true
  crops[key]=card
 var styles:=_grid(3)
 for i in Farm.cultivation.MODES.size():
  var b:=_button(styles,Farm.cultivation.MODES[i].name,_mode.bind(i))
  b.toggle_mode=true
  b.tooltip_text=Farm.cultivation.MODES[i].tip
  modes.append(b)
 hint=ui.hud.text(page,"",16,ui.BOOK_MUTED)
 hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 # Row actions refer to the same 3×2 tile ordering shown beneath them.
 var row_bar:=_grid(2)
 for row in 2:
  var add_row:=_button(row_bar,"",_fill_row.bind(row),36)
  add_row.name="PlanSowRow%d"%row
  add_row.tooltip_text="只补本排未种、未安排的空畦；不覆盖已有计划"
  row_buttons.append(add_row)
 var grid:=_grid(3)
 for i in Layout.PLOTS_PER_FIELD:
  var card:=_button(grid,"",_mark.bind(i),56)
  card.name="PlanPlot%d"%i
  card.toggle_mode=true
  cards.append(card)
 var tools:=_grid(3)
 fill=_button(tools,"填满本区空位",_fill)
 repeat=_button(tools,"沿用本区上轮",_repeat)
 clear=_button(tools,"清空本区计划",_clear)
 var order:=HBoxContainer.new()
 page.add_child(order)
 balance=ui.hud.text(order,"",18,ui.BOOK_MUTED)
 balance.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 balance.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 apply=_button(order,"确认播种",_apply,44)
 apply.name="SowAllPlanned"
 apply.size_flags_horizontal=Control.SIZE_SHRINK_END
 apply.custom_minimum_size.x=215
 ui.field_panel.hidden.connect(reset)

func reset() -> void:
 draft.clear()
 page.hide()
 details.show()
 toggle.text="播种计划"
 for tab in ui.field_tabs:tab.disabled=false

func _toggle() -> void:
 if page.visible:
  reset()
 else:
  crop=Farm.selected_crop
  mode=Farm.cultivation.seed_mode(crop,Farm.planting_mode)
  if not Farm.crop_lock_reason(crop).is_empty():
   crop="carrot"
   mode=0
  page.show()
  details.hide()
  toggle.text="取消计划"
  if not Farm.fields.is_open(ui.field_index):ui._select_field(0)
 ui.field_notice.hide()
 ui.field_scroll.scroll_vertical=0
 ui._refresh_field_panel()

func plan_order(index: int) -> void:
 var order:=Farm.journey.crop_request(index)
 if order.is_empty():return
 if not page.visible:_toggle()
 crop=order.key
 mode=order.mode
 refresh()
 ui.field_scroll.scroll_vertical=0
 if order.quality!="":
  ui.notice("订单要求%s。已选%s，实际品质要等收获时确认。"%[order.quality,Farm.cultivation.MODES[mode].name])

func _refresh_orders() -> void:
 var any_order:=false
 for i in order_buttons.size():
  var b:=order_buttons[i]
  var order:=Farm.journey.crop_request(i)
  b.visible=not order.is_empty()
  if not b.visible:continue
  any_order=true
  b.text="%s × %d"%[Farm.CROP_DATA[order.key].name,order.amount]
  if order.quality!="":b.text+=" · "+order.quality
  b.tooltip_text=order.name+" · 点击选择种子和培育方式"
  b.icon=ui.hud.Cartoon.texture(order.key)
  b.add_theme_constant_override("icon_max_width",22)
 requests.visible=any_order

func _choose(key: String) -> void:
 ui.field_notice.hide()
 crop=key
 mode=Farm.cultivation.seed_mode(crop,mode)
 refresh()

func _mode(value: int) -> void:
 ui.field_notice.hide()
 mode=value
 refresh()

func _mark(offset: int) -> void:
 var index: int=ui.field_index*Layout.PLOTS_PER_FIELD+offset
 var entry:={"index":index,"crop":crop,"mode":mode}
 if draft.get(index)==entry:draft.erase(index)
 else:draft[index]=entry
 refresh()

func _row_empty(row:int)->Array[int]:
 var result:Array[int]=[]
 if row not in [0,1] or not Farm.fields.is_open(ui.field_index):return result
 var first:int=ui.field_index*Layout.PLOTS_PER_FIELD+row*3
 for index in range(first,first+3):
  if Farm.construction.plot_open(index) and Farm.plots[index].crop=="" and not draft.has(index):result.append(index)
 return result

func _fill_row(row:int)->void:
 if not page.visible or Farm.paused or not Farm.crop_lock_reason(crop).is_empty():return
 for index in _row_empty(row):draft[index]={"index":index,"crop":crop,"mode":mode}
 refresh()

func _fill() -> void:
 for index in Layout.field_plots(ui.field_index):
  if Farm.construction.plot_open(index) and Farm.plots[index].crop=="" and not draft.has(index):
   draft[index]={"index":index,"crop":crop,"mode":mode}
 refresh()

func _repeat() -> void:
 for row in Farm.fields.replant_plan(ui.field_index).rows:
  if not draft.has(row.index):draft[row.index]=row
 refresh()

func _clear() -> void:
 for index in Layout.field_plots(ui.field_index):draft.erase(index)
 refresh()

func _apply() -> void:
 if Farm.plant_batch(draft.values())>0:
  reset()
  ui._refresh_field_panel()
  ui.field_tabs[ui.field_index].grab_focus()

func refresh() -> void:
 if not page.visible:return
 _refresh_orders()
 for key in crops:
  var lock:=Farm.crop_lock_reason(key)
  var card: Button=crops[key]
  card.set_pressed_no_signal(key==crop)
  card.disabled=lock!=""
  card.tooltip_text=lock if lock!="" else Farm.CROP_DATA[key].tip
 for i in modes.size():
  modes[i].disabled=Farm.cultivation.seed_mode(crop,i)!=i
  modes[i].set_pressed_no_signal(i==mode)
  modes[i].text="%s  ·  %d 颗"%[Farm.cultivation.MODES[i].name,Farm.cultivation.seed_cost(crop,i)] if not modes[i].disabled else "不支持巨果"
 var affinity: String=Farm.fields.affinity(ui.field_index)
 var spec: Dictionary=Farm.CROP_DATA[crop]
 var bonus:=0
 if spec.has("element"):bonus=int(spec.element==affinity)+int(Farm.fields.level(ui.field_index)>=5)
 hint.text="%s  ·  基础 %d 秒%s     点空畦安排，再点取消。可切换田区一起播种。"%[spec.name,spec.grow_seconds,"  ·  每畦额外 +%d 份"%bonus if bonus else ""]
 for i in ui.field_tabs.size():
  var tab: Button=ui.field_tabs[i]
  tab.disabled=not Farm.fields.is_open(i)
  if tab.disabled:continue
  var count:=0
  for index in Layout.field_plots(i):
   if draft.has(index):count+=1
  tab.text="%s\n计划 %d / %d 畦"%[Layout.FIELD_SECTIONS[i].name,count,Farm.fields.status(i).empty]
 var available:=0
 var planned:=0
 for index in Layout.field_plots(ui.field_index):
  var b:=cards[index%Layout.PLOTS_PER_FIELD]
  var open:=Farm.construction.plot_open(index)
  var key: String=Farm.plots[index].crop if open else ""
  b.disabled=not open or key!=""
  b.set_pressed_no_signal(draft.has(index))
  var title: String="＋  空畦" if open else "待整地"
  if key!="":title=Farm.CROP_DATA[key].name+" · 已种"
  elif draft.has(index):
   var row: Dictionary=draft[index]
   key=row.crop
   title=Farm.CROP_DATA[key].name+" · "+Farm.cultivation.MODES[row.mode].name
   planned+=1
  elif open:available+=1
  b.text="%02d  %s"%[index+1,title]
  b.icon=ui.hud.Cartoon.texture(key) if key!="" else null
 for row in row_buttons.size():
  var count:=_row_empty(row).size()
  row_buttons[row].text=("北排" if row==0 else "南排")+" · 补种 %d 畦"%count
  row_buttons[row].disabled=count==0 or Farm.paused or not Farm.crop_lock_reason(crop).is_empty()
 fill.disabled=available==0
 clear.disabled=planned==0
 repeat.disabled=not Farm.fields.replant_plan(ui.field_index).rows.any(func(row):return not draft.has(row.index))
 var quote:=Farm.fields.seed_quote(draft.values())
 var missing: int=quote.get("shortage",0)
 apply.disabled=draft.is_empty() or quote.has("error") or missing>0 or Farm.paused
 apply.text="确认播种 %d 畦"%draft.size() if not draft.is_empty() else "确认播种"
 balance.text=quote.get("error","合计 %d 颗    ·    持有 %d 颗"%[quote.get("cost",0),Farm.seeds])
 if missing>0:balance.text+="    ·    还差 %d 颗"%missing
 balance.add_theme_color_override("font_color",ui.BOOK_OCHRE if missing>0 or quote.has("error") else ui.BOOK_MUTED)
