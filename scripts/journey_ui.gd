extends Node
signal placement_requested(key: String)
const StoryJournal=preload("res://scripts/story_journal.gd")
const STORY_TAB:=3

var hud: CanvasLayer
var panel: PanelContainer
var content: VBoxContainer
var title: Label
var progress: ProgressBar
var notes: Label
var scroll: ScrollContainer
var story_journal: VBoxContainer
var _tabs: Array[Button]=[]
var tab =0
var _revision =""

func build(owner_hud: CanvasLayer) -> void:
 hud=owner_hud
 panel=hud.panel(hud.root,Vector2(920,650));panel.name="RanchJournal";panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.offset_left=-460;panel.offset_right=460;panel.offset_top=-325;panel.offset_bottom=325
 var body =VBoxContainer.new();body.add_theme_constant_override("separation",14);panel.add_child(body)
 var top =HBoxContainer.new();body.add_child(top);hud.icon(top,"app",44)
 title=hud.text(top,"牧场小日记",26);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hud.button(top,"",hud.close_modals,"close",Vector2(38,38))
 progress=ProgressBar.new();progress.show_percentage=false;progress.custom_minimum_size.y=10;progress.add_theme_stylebox_override("background",hud.style(Color("eae5d2"),5));progress.add_theme_stylebox_override("fill",hud.style(Color("a7bf80"),5));body.add_child(progress)
 var tabs =HBoxContainer.new();tabs.add_theme_constant_override("separation",12);body.add_child(tabs)
 for spec in [["邻里订单","basket"],["成长与陪伴","heart"],["布置","leaf"],["主线记录","app"]]:
  var index:=_tabs.size()
  var button: Button=hud.button(tabs,spec[0],_switch_tab.bind(index),spec[1],Vector2(204,44))
  button.toggle_mode=true
  _tabs.append(button)
 _tabs[STORY_TAB].name="StoryJournalTab"
 scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;body.add_child(scroll)
 content=VBoxContainer.new();content.custom_minimum_size.x=862;content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_theme_constant_override("separation",13);scroll.add_child(content)
 story_journal=StoryJournal.new()
 body.add_child(story_journal);story_journal.build(hud);story_journal.hide()
 notes=hud.text(body,"不赶时间。种下一点期待，收回一份陪伴。",13,hud.MUTED)
 panel.hide();Farm.changed.connect(refresh)

func open() -> void:
 hud.close_modals();panel.show();hud.present_panel(panel);hud._modal_backdrop.show();refresh(true)

func open_story() -> void:
 tab=STORY_TAB
 hud.toast.hide()
 open()

func open_moon_story() -> void:
 story_journal.show_line(StoryJournal.Line.MOON)
 open_story()

func open_campaign(chapter: int=-1) -> void:
 story_journal.show_line(StoryJournal.Line.VALLEY,chapter)
 open_story()

func _switch_tab(index: int) -> void:
 tab=index
 refresh(true)

func refresh(force: bool=false) -> void:
 if not panel or not panel.visible:return
 var is_story: bool=tab==STORY_TAB
 for index in _tabs.size():_tabs[index].set_pressed_no_signal(index==tab)
 story_journal.visible=is_story
 progress.visible=not is_story
 scroll.visible=not is_story
 notes.visible=not is_story
 if is_story:
  title.text="主线记录"
  story_journal.refresh(force)
  return
 var d: Dictionary=Farm.progress_data
 var revision =JSON.stringify([d,Farm.inventory,Farm.coins,Farm.day,not Farm.delivery.is_empty(),Farm.paused])
 if not force and revision==_revision:return
 _revision=revision
 title.text="牧场小日记 · Lv.%d · %d 经验"%[Farm.journey.level(),int(d["xp"])]
 var level: int=Farm.journey.level();progress.min_value=Farm.journey.THRESHOLDS[level-1];progress.max_value=maxf(progress.min_value+1,Farm.journey.next_xp());progress.value=d["xp"]
 for child in content.get_children():content.remove_child(child);child.queue_free()
 match tab:
  0:_orders()
  1:_growth()
  2:_decor()

func _orders() -> void:
 hud.text(content,"直接卖出周转更快；精品与收藏委托有更高溢价，稀有收获也能留给主厨。",15)
 hud.text(content,"订单不催交、不扣分。未完成会保留，已完成的位置次日更新。",13,hud.MUTED)
 for i in Farm.progress_data["orders"].size():
  var order: Dictionary=Farm.progress_data["orders"][i]
  var card =hud.panel(content,Vector2(850,105));card.add_theme_stylebox_override("panel",hud.style(Color("edf0dd") if Farm.journey.can_deliver(i) else Color("f7efdc"),14))
  var row =HBoxContainer.new();row.add_theme_constant_override("separation",16);card.add_child(row)
  var key: String=order["cargo"].keys()[0];hud.icon(row,key,60)
  var info =VBoxContainer.new();info.size_flags_horizontal=Control.SIZE_EXPAND_FILL;info.add_theme_constant_override("separation",7);row.add_child(info)
  hud.text(info,order["name"],19)
  if int(order.get("minimum_stars",1))>1 or order.get("feature","")!="":hud.text(info,"要求："+("至少三星" if int(order.get("minimum_stars",1))>1 else "异色或巨果")+" · 仅统计符合要求的库存",14,hud.GREEN)
  hud.text(info,"%s  %d / %d · 仓库 / 所需"%[Farm.PRODUCTS[key]["name"],Farm.lots.eligible(key,int(order.get("minimum_stars",1)),order.get("feature","")),order["cargo"][key]],15)
  var volume: int=Farm.pickup.cargo_units(order["cargo"])
  var net: int=Farm.pickup.net(Farm.journey.order_value(order),volume)
  hud.text(info,"净收 %d 金币（溢价 %d%%） · +%d 经验"%[order.get("locked_value",net),order["premium"],order["xp"]],14,hud.GREEN)
  var label: String="装车送给邻居" if Farm.journey.can_deliver(i) else ("已完成，明天再来" if order["status"]=="done" else "运货车在路上" if order["status"]=="shipping" or not Farm.delivery.is_empty() else "换载量更大的车" if volume>Farm.pickup.capacity() else "等收获备齐")
  var action =hud.button(row,label,func():Farm.journey.deliver(i);refresh(true),"basket",Vector2(180,46));action.disabled=not Farm.journey.can_deliver(i)

func _growth() -> void:
 hud.text(content,"每一次照料，都在长成你的牧场",23)
 hud.text(content,"种下一畦 +2 · 浇水/清理 +1～2 · 收获一畦 +14～18 · 动物产物每份 +5",15)
 hud.text(content,"摸摸每天每只前 3 次获得经验；亲密 20 / 50 / 80 时送来纪念种子。",15)
 hud.text(content,"细心照料：每第 5 次无草无虫、湿润土壤的收获，可额外找到 2 颗种子。",15)
 hud.text(content,"已完成 %d 份邻里订单 · 收获 %d 畦 · 已摆放 %d 件装饰"%[Farm.progress_data["completed"],Farm.progress_data["harvests"],Farm.progress_data["decor"].size()],17,hud.GREEN)
 for level in range(1,7):
  var names: Array[String]=[]
  for key in Farm.journey.DECOR:
   if Farm.journey.DECOR[key]["level"]==level and not Farm.journey.DECOR[key].has("blooms"):names.append(Farm.journey.DECOR[key]["name"])
  hud.text(content,"Lv.%d · %d 经验 · %s"%[level,Farm.journey.THRESHOLDS[level-1],"、".join(names) if not names.is_empty() else "牧场成长纪念"],16,hud.INK if level<=Farm.journey.level() else hud.MUTED)

func _decor() -> void:
 hud.text(content,"把牧场慢慢布置成喜欢的样子",22)
 hud.text(content,"按 G 打开庭院工坊。选择摆件后点空地放置，蓝色可放，红色表示冲突。",14)
 hud.text(content,"R 旋转 · 右键 / Esc 取消 · 确认后扣款，挪动免费，收起退回金币。",13,hud.MUTED)
 for key in Farm.journey.DECOR:
  var spec: Dictionary=Farm.journey.DECOR[key]
  if spec.has("blooms") or key=="glasshouse":continue
  var row =HBoxContainer.new();row.add_theme_constant_override("separation",14);content.add_child(row)
  hud.icon(row,"leaf" if key=="flowers" else "warehouse",36)
  var text: Label=hud.text(row,"%s · %d 金币 · Lv.%d"%[spec["name"],spec["price"],spec["level"]],17);text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var button =hud.button(row,"选好，去摆放",func():hud.close_modals();placement_requested.emit(key),"leaf",Vector2(170,40));button.disabled=Farm.journey.level()<spec["level"] or Farm.coins<spec["price"]
 if not Farm.progress_data["decor"].is_empty():
  hud.text(content,"已经摆好的小角落",18)
  for placed in Farm.progress_data["decor"]:
   var spec: Dictionary=Farm.journey.DECOR[placed.key]
   var refund: String="退回地基费 %d 金币"%spec.price if placed.key=="glasshouse" else "退回 %d 金币"%spec.price
   hud.button(content,"收起 %s #%d · %s"%[spec.name,placed.id,refund],func():Farm.journey.remove_decor(int(placed.id)),"basket",Vector2(820,38))
