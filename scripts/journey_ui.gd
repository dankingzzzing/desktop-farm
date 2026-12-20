extends Node

signal placement_requested(key: String)
const StoryJournal=preload("res://scripts/story_journal.gd")
const Paper=preload("res://scripts/ledger_paper.gd")
const OrderFieldPlan=preload("res://scripts/order_field_plan.gd")
const STORY_TAB:=3

var hud: CanvasLayer
var panel: PanelContainer
var content: VBoxContainer
var title: Label
var progress: ProgressBar
var milestone: Label
var notes: Label
var scroll: ScrollContainer
var story_journal: VBoxContainer
var _tabs: Array[Button]=[]
var tab:=0
var _revision:=""
var _tip:=""
var _notice_timer: Timer
var _page:=-1
var _field_badges: Dictionary[int,Label]={}
var _field_revision: Array=[]

func build(owner_hud: CanvasLayer) -> void:
 hud=owner_hud
 panel=hud.panel(hud.root,Vector2(966,642))
 panel.name="RanchJournal"
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
 panel.grow_vertical=Control.GROW_DIRECTION_BOTH
 panel.offset_left=-483;panel.offset_right=483;panel.offset_top=-321;panel.offset_bottom=321
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",14)
 panel.add_child(body)
 var top:=HBoxContainer.new()
 top.add_theme_constant_override("separation",14)
 body.add_child(top)
 hud.icon(top,"app",47)
 title=hud.text(top,"牧场小日记",29,Paper.INK)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var level:=VBoxContainer.new()
 level.custom_minimum_size.x=268
 level.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 level.add_theme_constant_override("separation",6)
 top.add_child(level)
 milestone=hud.text(level,"",17,Paper.INK)
 milestone.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 progress=Paper.meter()
 level.add_child(progress)
 var close:=Paper.button(hud.button(top,"",hud.close_modals,"close",Vector2(46,44)))
 close.name="CloseRanchJournal"
 close.tooltip_text="关闭日记"
 var tabs:=HBoxContainer.new()
 tabs.add_theme_constant_override("separation",5)
 Paper.group(body,Paper.LINEN,4,4).add_child(tabs)
 for spec in [["邻里订单","basket"],["成长与陪伴","heart"],["庭院布置","leaf"],["溪谷复兴","app"]]:
  var index:=_tabs.size()
  var button:=Paper.button(hud.button(tabs,spec[0],_switch_tab.bind(index),spec[1],Vector2(0,44)))
  button.name="RanchPage_%d"%index
  button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  button.toggle_mode=true
  _tabs.append(button)
 _tabs[STORY_TAB].name="StoryJournalTab"
 scroll=ScrollContainer.new()
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.follow_focus=true
 body.add_child(scroll)
 content=VBoxContainer.new()
 content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 content.add_theme_constant_override("separation",12)
 scroll.add_child(content)
 story_journal=StoryJournal.new()
 body.add_child(story_journal)
 story_journal.build(hud)
 story_journal.hide()
 notes=hud.text(body,"",16,Paper.MUTED)
 notes.name="RanchJournalNotice"
 notes.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _notice_timer=Timer.new()
 _notice_timer.one_shot=true
 _notice_timer.wait_time=4.
 _notice_timer.timeout.connect(func():notes.text=_tip)
 panel.add_child(_notice_timer)
 panel.hide()
 Farm.changed.connect(refresh)

func open() -> void:
 hud.close_modals()
 hud.toast.hide()
 _notice_timer.stop()
 panel.show()
 hud.present_panel(panel)
 hud._modal_backdrop.show()
 refresh(true)

func notice(value: String) -> void:
 if tab==STORY_TAB:
  story_journal.notice(value)
  return
 notes.text=value
 _notice_timer.start()

func open_orders() -> void:
 tab=0
 open()

func return_from_field_plan(index:int,order_id:String) -> void:
 open_orders()
 _restore_order_action.call_deferred(index,order_id)

func _restore_order_action(index:int,order_id:String) -> void:
 if not panel.visible or tab!=0:return
 var orders: Array=Farm.progress_data["orders"]
 if index>=0 and index<orders.size() and orders[index].get("id","")==order_id:
  var button:=content.find_child("OrderFieldPlan_%d"%index,true,false) as Button
  if is_instance_valid(button):
   button.grab_focus()
   return
 _tabs[0].grab_focus()

func open_story() -> void:
 tab=STORY_TAB
 open()

func open_campaign(chapter: int=-1) -> void:
 story_journal.show_campaign(chapter)
 open_story()

func _switch_tab(index: int) -> void:
 tab=index
 refresh(true)

func refresh(force: bool=false) -> void:
 if not panel or not panel.visible:return
 var is_story:=tab==STORY_TAB
 if _page!=tab:
  _page=tab
  _notice_timer.stop()
  scroll.scroll_vertical=0
 for index in _tabs.size():_tabs[index].set_pressed_no_signal(index==tab)
 story_journal.visible=is_story
 progress.visible=not is_story
 milestone.visible=not is_story
 scroll.visible=not is_story
 notes.visible=not is_story
 if is_story:
  title.text="溪谷复兴"
  story_journal.refresh(force)
  return
 var d: Dictionary=Farm.progress_data
 # Background timers must not replace an order button between press and release.
 var data: Array=[tab,d.xp]
 match tab:
  0:
   data.append_array([d.orders,Farm.day,Farm.pickup.data(),not Farm.delivery.is_empty()])
   for order in d.orders:
    for key in order.cargo:data.append_array([Farm.inventory.get(key,0),Farm.inventory_lots.get(key,[])])
  1:data.append_array([d.completed,d.harvests,d.cared_harvests,d.decor.size()])
  2:data.append_array([d.decor,Farm.coins])
 var revision:=JSON.stringify(data)
 if not force and revision==_revision:
  if tab==0:_refresh_field_badges()
  return
 _revision=revision
 title.text="牧场小日记"
 var level: int=Farm.journey.level()
 var xp:=int(d["xp"])
 var full: bool=level==Farm.journey.THRESHOLDS.size()
 var goal: int=Farm.journey.next_xp()
 milestone.text="Lv.%d     %d 经验  ·  已满级"%[level,xp] if full else "Lv.%d     %d / %d 经验"%[level,xp,goal]
 progress.max_value=maxi(1,goal-Farm.journey.THRESHOLDS[level-1])
 progress.value=progress.max_value if full else xp-Farm.journey.THRESHOLDS[level-1]
 _field_badges.clear()
 _field_revision.clear()
 for child in content.get_children():
  content.remove_child(child)
  child.queue_free()
 match tab:
  0:_orders()
  1:_growth()
  2:_decor()
 if _notice_timer.is_stopped():notes.text=_tip

func _heading(heading: String,caption: String) -> HBoxContainer:
 var row:=HBoxContainer.new()
 row.custom_minimum_size.y=42
 content.add_child(row)
 var lead: Label=hud.text(row,heading,23,Paper.INK)
 lead.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hud.text(row,caption,17,Paper.MUTED)
 return row

func _column(parent: Control,width: int=0) -> VBoxContainer:
 var col:=VBoxContainer.new()
 col.add_theme_constant_override("separation",6)
 col.custom_minimum_size.x=width
 col.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 if width==0:col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 parent.add_child(col)
 return col

func _orders() -> void:
 var orders: Array=Farm.progress_data["orders"]
 var ready:=0
 var plans: Array[Dictionary]=[]
 var ready_flags: Array[bool]=[]
 var truck_available:bool=Farm.delivery.is_empty()
 var capacity:int=Farm.pickup.capacity()
 for i in orders.size():
  var plan:=OrderFieldPlan.read(Farm,i)
  plans.append(plan)
  var can_ship:bool=Farm.journey.can_deliver(i)
  ready_flags.append(can_ship)
  if can_ship:ready+=1
 var choices:=_heading("第 %d 天的委托"%Farm.day,"可装车 %d 单   ·   载量 %d 份"%[ready,capacity] if truck_available else "运货车在路上，回程后再装车")
 choices.add_theme_constant_override("separation",7)
 var market: Button=Paper.button(hud.button(choices,"市集卖货",func():hud.town_ui.open("market"),"",Vector2(108,42)))
 market.name="BusinessOpenMarket"
 var mail: Button=Paper.button(hud.button(choices,"料理委托",hud.town_ui.open_mailbox,"",Vector2(108,42)))
 mail.name="BusinessOpenDishMail"
 _tip="未完成的订单会保留，已完成的次日换新。净收已扣油费，装车时锁定。"
 for i in orders.size():
  var order: Dictionary=orders[i]
  var plan:Dictionary=plans[i]
  var cargo:Array=plan.get("rows",[])
  if cargo.is_empty():continue
  var key: String=cargo[0].key
  var stars:=int(order.get("minimum_stars",1))
  var feature: String=order.get("feature","")
  var need:=0
  var available:=0
  var shortage:=0
  var has_crop:=false
  var goods_names:=PackedStringArray()
  for line:Dictionary in cargo:
   need+=int(line.needed)
   # Match requirements per product rather than offsetting one gap with
   # another product's surplus. The single-product card can show all stock.
   available+=int(line.eligible) if cargo.size()==1 else mini(int(line.eligible),int(line.needed))
   shortage+=int(line.shortage)
   has_crop=has_crop or bool(line.is_crop)
   goods_names.append("%s × %d"%[Farm.PRODUCTS[line.key].name,line.needed])
  var volume: int=Farm.pickup.cargo_units(order["cargo"])
  var net: int=order.locked_value if order.has("locked_value") else Farm.pickup.net(Farm.journey.order_value(order),volume)
  var can_ship:=ready_flags[i]
  var closed: bool=order.status!="open"
  var card:=Paper.group(content,Paper.LEAF if can_ship else Paper.LINEN,16,12)
  card.name="Order_%d"%i
  card.custom_minimum_size.y=111
  var row:=HBoxContainer.new()
  row.add_theme_constant_override("separation",12)
  card.add_child(row)
  var picture:TextureRect=hud.icon(row,key,56)
  picture.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  var info:=_column(row)
  hud.text(info,order.name,20,Paper.INK)
  var quality:String={"giant":"只收巨果","rare":"只收异色","special":"异色或巨果"}.get(feature,"")
  if stars>1:quality=("%s · "%quality if not quality.is_empty() else "")+"至少 %d 星"%stars
  if quality.is_empty():quality="品质不限"
  var what: Label=hud.text(info,"、".join(goods_names)+" · "+quality,15,Paper.MUTED)
  what.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  var stock:=_column(row,243)
  var stock_label:Label=hud.text(stock,"已装车 %d 份"%need if closed else "合格库存 %d / %d 份"%[available,need],17,Paper.INK)
  stock_label.name="OrderInventory_%d"%i
  var meter:=Paper.meter()
  meter.max_value=need
  meter.value=need if closed else need-shortage
  stock.add_child(meter)
  if has_crop and not closed:
   var badge:Label=hud.text(stock,_crop_badge_text(plan),14,Paper.MUTED)
   badge.name="OrderSupply_%d"%i
   _field_badges[i]=badge
  var reward:=_column(row,146)
  hud.text(reward,"净收 %d 金币"%net if closed else "预计净收 %d 金币"%net,16,Paper.INK)
  hud.text(reward,"溢价 %d%% · +%d 经验"%[order.premium,order.xp],14,Paper.MUTED)
  var actions:=_column(row,136)
  actions.add_theme_constant_override("separation",3)
  if can_ship:
   var action:=Paper.button(hud.button(actions,"装车送货",_deliver.bind(i),"",Vector2(0,40)),true)
   action.name="DeliverOrder_%d"%i
   action.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  elif not closed and shortage>0 and has_crop and Farm.crop_lock_reason(key)=="" and volume<=Farm.pickup.capacity():
   var sow:=Paper.button(hud.button(actions,"缺 %d 份 · 选种"%shortage,_plan_order.bind(i),"",Vector2(0,36)))
   sow.name="PlantForOrder_%d"%i
   sow.tooltip_text="打开播种计划，种植前可以调整作物和畦数。"
   sow.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  else:
   var caption: String="还差 %d 份"%shortage
   if order.status=="done":caption="已送达"
   elif order.status=="shipping":caption="运送中"
   elif volume>capacity:caption="需换大车"
   elif shortage==0:caption="等待车辆"
   var state: Label=hud.text(actions,caption,16,Paper.HERB if closed else Paper.RUST)
   state.name="OrderState_%d"%i
   state.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  if has_crop and not closed:
   var go:=Paper.button(hud.button(actions,"去田里看",_open_field_plan.bind(i,str(plan.order_id)),"leaf",Vector2(0,36)))
   go.name="OrderFieldPlan_%d"%i
   go.tooltip_text="查看田畦位置和成熟状态，不消耗金币或种子。"
 if not _field_badges.is_empty():_field_revision=_crop_revision()

func _crop_badge_text(plan:Dictionary) -> String:
 var planted:=0
 var shortage:=0
 for row:Dictionary in plan.get("rows",[]):
  planted+=int(row.planted)
  shortage+=int(row.shortage)
 return "已种未收 %d 畦 · 还差 %d 份"%[planted,shortage]

func _crop_revision() -> Array:
 # Only the crop identities and unlocked bed count matter for these badges.
 # Never compare growing progress or reset buttons during background ticks.
 var tiles: Array=[Farm.construction.field_count()]
 for plot:Dictionary in Farm.plots:tiles.append(plot.get("crop",""))
 return tiles

func _refresh_field_badges() -> void:
 if _field_badges.is_empty():return
 var latest:=_crop_revision()
 if latest==_field_revision:return
 _field_revision=latest
 for i:int in _field_badges:
  _field_badges[i].text=_crop_badge_text(OrderFieldPlan.read(Farm,i))

func _open_field_plan(index:int,order_id:String) -> void:
 var orders: Array=Farm.progress_data["orders"]
 if index<0 or index>=orders.size() or orders[index].get("id","")!=order_id or orders[index].get("status","")!="open":
  refresh(true)
  notice("这份委托已更新，请重新选择。")
  return
 hud.order_field_planner.open_order(index)

func _plan_order(index: int) -> void:
 if Farm.journey.crop_request(index).is_empty():
  refresh(true)
  return
 hud.field_ui.open_fields()
 hud.field_ui.planner.plan_order(index)

func _deliver(index: int) -> void:
 if not Farm.journey.deliver(index):refresh(true)

func _growth() -> void:
 var data: Dictionary=Farm.progress_data
 _heading("牧场足迹","交付 %d 单    ·    收获 %d 畦    ·    摆设 %d 件"%[data.completed,data.harvests,data.decor.size()])
 _tip="每升一级会收到 2 颗种子。新解锁的摆件可以在「庭院布置」里找到。"
 var split:=HBoxContainer.new()
 split.add_theme_constant_override("separation",18)
 content.add_child(split)
 var path:=_column(split)
 for level in range(1,Farm.journey.THRESHOLDS.size()+1):
  var names: Array[String]=[]
  for key in Farm.journey.DECOR:
   var item: Dictionary=Farm.journey.DECOR[key]
   if item.level==level and not item.has("blooms"):names.append(item.name)
  var current: bool=level==Farm.journey.level()
  var line:=HBoxContainer.new()
  line.add_theme_constant_override("separation",8)
  Paper.group(path,Paper.LEAF if current else Paper.LINEN,12,9).add_child(line)
  var grade: Label=hud.text(line,"Lv.%d"%level,18,Paper.HERB)
  grade.custom_minimum_size.x=58
  var threshold: Label=hud.text(line,"%d 经验"%Farm.journey.THRESHOLDS[level-1],17,Paper.MUTED)
  threshold.custom_minimum_size.x=88
  var caption: String="、".join(names) if not names.is_empty() else "牧场成长纪念"
  if names.size()>4:caption="、".join(names.slice(0,3))+"\n"+"、".join(names.slice(3))
  var gifts: Label=hud.text(line,caption,17,Paper.INK)
  gifts.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  gifts.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var care:=Paper.group(split,Paper.LEAF,20,15)
 care.custom_minimum_size.x=322
 var lessons:=_column(care)
 lessons.add_theme_constant_override("separation",10)
 for pair in [["田间照料","种一畦 +2，浇水或清理 +1～2。收获一畦得 8 经验，每份作物再加 2。"],["细心收获","湿润、无草无虫的收获累计 5 次，就能找到 2 颗种子。下次还差 %d 次。"%(5-int(data.cared_harvests)%5)],["动物陪伴","每份产物 +5。每天每只动物前 3 次抚摸各 +3；亲密达到 20、50、80 时有纪念种子。"]]:
  hud.text(lessons,pair[0],20,Paper.INK)
  var copy: Label=hud.text(lessons,pair[1],17,Paper.MUTED)
  copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func _decor() -> void:
 _heading("挑选庭院摆件","持有 %d 金币   ·   合上日记后按 G 打开庭院工坊"%Farm.coins)
 _tip="点空地放置，蓝色可放、红色冲突。R 旋转，右键或 Esc 取消。确认时扣款，移动免费。"
 var grid:=GridContainer.new()
 grid.columns=2
 grid.add_theme_constant_override("h_separation",14)
 grid.add_theme_constant_override("v_separation",9)
 content.add_child(grid)
 grid.name="RanchDecorCatalog"
 var by_level: Array[String]=[]
 for grade in range(1,Farm.journey.THRESHOLDS.size()+1):
  for key in Farm.journey.DECOR:
   var entry: Dictionary=Farm.journey.DECOR[key]
   if entry.level==grade and key!="glasshouse" and not entry.has("blooms"):by_level.append(key)
 for key in by_level:
  var item: Dictionary=Farm.journey.DECOR[key]
  var row:=HBoxContainer.new()
  var tile:=Paper.group(grid,Paper.LINEN,14,7)
  tile.custom_minimum_size.y=54
  tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  tile.add_child(row)
  var heading: Label=hud.text(row,item.name,18,Paper.INK)
  heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var price: Label=hud.text(row,"%d 金币"%item.price,17,Paper.MUTED)
  price.custom_minimum_size.x=102
  if Farm.journey.level()>=item.level and Farm.coins>=item.price:
   var place:=Paper.button(hud.button(row,"去摆放",_place.bind(key),"leaf",Vector2(124,40)))
   place.name="PlaceDecor_"+key
  else:
   var why: Label=hud.text(row,"Lv.%d 解锁"%item.level if Farm.journey.level()<item.level else "缺 %d 金币"%(item.price-Farm.coins),17,Paper.RUST)
   why.custom_minimum_size=Vector2(124,40)
   why.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   why.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 if not Farm.progress_data["decor"].is_empty():
  _heading("已经摆好的小角落","收起时退回原价或地基费")
  for placed in Farm.progress_data["decor"]:
   var spec: Dictionary=Farm.journey.DECOR[placed.key]
   var refund: String="退回地基费 %d 金币"%spec.price if placed.key=="glasshouse" else "退回 %d 金币"%spec.price
   hud.button(content,"收起 %s #%d · %s"%[spec.name,placed.id,refund],Farm.journey.remove_decor.bind(int(placed.id)),"basket",Vector2(0,40))

func _place(key: String) -> void:
 hud.close_modals()
 placement_requested.emit(key)
