extends Node
signal placement_requested(key: String)
var hud: CanvasLayer
var panel: PanelContainer
var content: VBoxContainer
var title: Label
var progress: ProgressBar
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
 for spec in [["邻里订单","basket"],["成长与陪伴","heart"],["布置","leaf"],["溪谷复兴","app"]]:
  var index =tabs.get_child_count();hud.button(tabs,spec[0],func():tab=index;refresh(true),spec[1],Vector2(204,44))
 var scroll =ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;body.add_child(scroll)
 content=VBoxContainer.new();content.custom_minimum_size.x=862;content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_theme_constant_override("separation",13);scroll.add_child(content)
 hud.text(body,"不赶时间。种下一点期待，收回一份陪伴。",13,hud.MUTED)
 panel.hide();Farm.changed.connect(refresh)

func open() -> void:
 hud.close_modals();panel.show();hud.present_panel(panel);hud._modal_backdrop.show();refresh(true)

func open_campaign() -> void:
 tab=3
 open()

func refresh(force: bool=false) -> void:
 if not panel or not panel.visible:return
 var d: Dictionary=Farm.progress_data
 var revision =JSON.stringify([d,Farm.inventory,Farm.coins,Farm.day,not Farm.delivery.is_empty(),Farm.paused,Farm.inventory_lots if tab==3 else {}])
 if not force and revision==_revision:return
 _revision=revision
 title.text="牧场小日记 · Lv.%d · %d 经验"%[Farm.journey.level(),int(d["xp"])]
 var level: int=Farm.journey.level();progress.min_value=Farm.journey.THRESHOLDS[level-1];progress.max_value=maxf(progress.min_value+1,Farm.journey.next_xp());progress.value=d["xp"]
 for child in content.get_children():content.remove_child(child);child.queue_free()
 match tab:
  0:_orders()
  1:_growth()
  2:_decor()
  3:_campaign()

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
  hud.text(info,"+%d 金币（溢价 %d%%） · +%d 经验"%[order.get("locked_value",Farm.journey.order_value(order)),order["premium"],order["xp"]],14,hud.GREEN)
  var label: String="装车送给邻居" if Farm.journey.can_deliver(i) else ("已完成，明天再来" if order["status"]=="done" else "皮卡正在运送" if order["status"]=="shipping" or not Farm.delivery.is_empty() else "等收获备齐")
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
   if Farm.journey.DECOR[key]["level"]==level:names.append(Farm.journey.DECOR[key]["name"])
  hud.text(content,"Lv.%d · %d 经验 · %s"%[level,Farm.journey.THRESHOLDS[level-1],"、".join(names) if not names.is_empty() else "牧场成长纪念"],16,hud.INK if level<=Farm.journey.level() else hud.MUTED)

func _decor() -> void:
 hud.text(content,"把牧场慢慢布置成喜欢的样子",22)
 hud.text(content,"选择装饰后，在果园后侧、林间空地或农田南侧的绿色区域点击摆放。",14)
 hud.text(content,"R 旋转 · 右键 / Esc 取消 · 摆好后才能扣款；收起全额退回金币。",13,hud.MUTED)
 for key in Farm.journey.DECOR:
  var spec: Dictionary=Farm.journey.DECOR[key]
  var row =HBoxContainer.new();row.add_theme_constant_override("separation",14);content.add_child(row)
  hud.icon(row,"leaf" if key=="flowers" else "warehouse",36)
  var text: Label=hud.text(row,"%s · %d 金币 · Lv.%d"%[spec["name"],spec["price"],spec["level"]],17);text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var button =hud.button(row,"选好，去摆放",func():hud.close_modals();placement_requested.emit(key),"leaf",Vector2(170,40));button.disabled=Farm.journey.level()<spec["level"] or Farm.coins<spec["price"]
 if not Farm.progress_data["decor"].is_empty():
  hud.text(content,"已经摆好的小角落",18)
  for placed in Farm.progress_data["decor"]:
   hud.button(content,"收起 %s #%d · 全额退回金币"%[Farm.journey.DECOR[placed["key"]]["name"],placed["id"]],func():Farm.journey.remove_decor(int(placed["id"])),"basket",Vector2(820,38))

func _campaign() -> void:
 var story=Farm.campaign
 var stage: int=story.chapter()
 var heading:=HBoxContainer.new()
 content.add_child(heading)
 var headline: Label=hud.text(heading,"溪谷复兴 · %d / %d 章"%[stage,story.CHAPTERS.size()],23)
 headline.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 if stage>=1:hud.text(content,"已通水渠 · 湿润时间 +25%"+("  /  风车工坊 · 烹饪时间 −20%" if stage>=2 else ""),14,hud.GREEN)
 if stage==story.CHAPTERS.size():
  _festival()
  return
 var chapter: Dictionary=story.CHAPTERS[stage]
 hud.text(content,"第 %d 章 · %s"%[stage+1,chapter["title"]],21)
 var description: Label=hud.text(content,chapter["story"],16)
 description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 hud.text(content,"完成任意一篮 · 奖励 %d 金币与 %d 经验"%[chapter["coins"],chapter["xp"]],15,hud.GREEN)
 for index in chapter["choices"].size():
  var cargo: Dictionary=chapter["choices"][index]
  var card=hud.panel(content,Vector2(850,72))
  var row:=HBoxContainer.new();card.add_child(row)
  row.add_theme_constant_override("separation",14)
  var first: String=cargo.keys()[0]
  hud.icon(row,first,38)
  var details:=VBoxContainer.new();row.add_child(details);details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  for key in cargo:
   var stars: int=story.minimum(key,stage)
   hud.text(details,"%s%s  %d / %d"%[Farm.PRODUCTS[key]["name"]," · "+str(stars)+" 星起" if stars>1 else "",Farm.lots.eligible(key,stars),cargo[key]],15)
  var button=hud.button(row,"交付这一篮",func():story.finish(stage,index),"basket",Vector2(150,42))
  button.name="CampaignDeliver_%d"%index
  button.disabled=not story.can_finish(stage,index)
 hud.text(content,chapter["perk"],15,hud.GREEN)
 if Farm.paused:hud.text(content,"继续游戏后即可交付。",14,hud.MUTED)

func _festival() -> void:
 var story=Farm.campaign
 var scores: Array=story.rival_scores()
 var favorite: String=story.favorite()
 hud.text(content,"溪谷丰收祭",22)
 hud.text(content,"今日主题 · "+Farm.PRODUCTS[favorite]["name"]+"  +12 分",17,hud.GREEN)
 var rivals: Array[String]=[]
 for i in scores.size():rivals.append("%s %d 分"%[story.RIVALS[i],scores[i]])
 hud.text(content,"对手 · "+"  /  ".join(rivals),15)
 hud.text(content,"每星 18 分 · 特制料理 +9 分 · 同分由对手领先。每日可提交一份。",14,hud.MUTED)
 var last: Dictionary=story.state().get("last",{})
 if not last.is_empty():
  hud.text(content,"上次 · 第 %d 天 · 第 %d 名 · %d 分 · +%d 金币"%[last["day"],last["rank"],last["score"],last["coins"]],15,hud.GREEN)
 if int(story.state()["best_rank"])==1:hud.text(content,"金奖已收入纪念册 · 首冠奖 230 金币已到账",16,hud.GREEN)
 else:hud.text(content,"目标 · 赢得一次冠军，记录金奖并获得额外 230 金币",16,hud.GREEN)
 var available:=false
 for key in Farm.kitchen.RECIPES:
  var result: Dictionary=story.preview(key)
  if result.is_empty():continue
  available=true
  var row:=HBoxContainer.new();content.add_child(row)
  hud.icon(row,key,40)
  var label: Label=hud.text(row,"%s · %d 星 · %d 分 · 预计第 %d 名"%[Farm.PRODUCTS[key]["name"],result["stars"],result["score"],result["rank"]],16)
  label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var button=hud.button(row,"提交 1 份",func():story.enter(key),"basket",Vector2(147,40))
  button.name="FestivalSubmit_"+key
  button.disabled=not story.can_enter()
 if not available:hud.text(content,"厨房里的正式料理都能参赛。用高星原料，或挑选符合今日主题的菜。",15,hud.MUTED)
