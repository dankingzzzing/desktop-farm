extends Node

const Catalog=preload("res://scripts/market_catalog.gd")
const Art=preload("res://scripts/cartoon_art.gd")
const MoonLetter=preload("res://scripts/moon_letter.gd")
const INK=Color("242424")
const GREY=Color("5b5b5b")
var hud: CanvasLayer
var panel: PanelContainer
var market_panel: PanelContainer
var paper_content: VBoxContainer
var market_content: VBoxContainer
var content: VBoxContainer
var tab="daily"
var commodity="carrot"
var category="vegetables"
var chart_span="21"
var trade_amount=10
var print_zoom=1.0
var headline_font: Font
var issue_id=""
var dish_id: String=""
var dish_tab: Button
var dish_clock: Label
var moon_tab: Button
var newspaper_tools: HBoxContainer
var moon_letter := MoonLetter.new()
var _stamp=""
var _rendering=false
var serif: Font

func build(owner_hud: CanvasLayer):
 hud=owner_hud;serif=load("res://assets/ui/fonts/LXGWWenKaiScreen.ttf");headline_font=load("res://assets/ui/fonts/ZCOOLKuaiLe-Regular.ttf")
 panel=_window("NewspaperReader","溪谷市 · 信箱与报纸")
 var body=panel.get_child(0)
 moon_letter.setup(hud)
 var tabs=HBoxContainer.new();tabs.add_theme_constant_override("separation",10);body.add_child(tabs)
 moon_tab=hud.button(tabs,"月亮来信",func():tab="moon";refresh(true),"",Vector2(188,40))
 moon_tab.name="MoonLetterTab"
 dish_tab=hud.button(tabs,"料理委托",func():tab="dish";dish_id="";refresh(true),"",Vector2(188,40))
 for spec in [["daily","每日晨报"],["weekly","经营周刊"],["archive","往期报纸"]]:
  var key: String=spec[0]
  hud.button(tabs,spec[1],func():tab=key;issue_id="";refresh(true),"",Vector2(178,40))
 newspaper_tools=HBoxContainer.new();body.add_child(newspaper_tools)
 hud.text(newspaper_tools,"黑白手绘 · 慢慢读今天的荒唐事",17,hud.MUTED).size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hud.button(newspaper_tools,"字大一点",func():print_zoom=minf(1.25,print_zoom+.1);refresh(true),"",Vector2(128,32))
 hud.button(newspaper_tools,"字小一点",func():print_zoom=maxf(.95,print_zoom-.1);refresh(true),"",Vector2(128,32))
 paper_content=_scroll(body)
 market_panel=_window("CommodityMarket","溪谷市集 · 每日行情")
 market_panel.custom_minimum_size=Vector2(1180,750);market_panel.offset_left=-590;market_panel.offset_right=590;market_panel.offset_top=-375;market_panel.offset_bottom=375
 market_content=_scroll(market_panel.get_child(0));market_content.custom_minimum_size.x=1128
 panel.hide();market_panel.hide();Farm.changed.connect(refresh)

func _window(label: String,title: String) -> PanelContainer:
 var p=hud.panel(hud.root,Vector2(1040,720));p.name=label;p.set_anchors_and_offsets_preset(Control.PRESET_CENTER);p.offset_left=-520;p.offset_right=520;p.offset_top=-360;p.offset_bottom=360
 var body=VBoxContainer.new();body.add_theme_constant_override("separation",12);p.add_child(body)
 var row=HBoxContainer.new();body.add_child(row);var heading=hud.text(row,title,25);heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL;hud.button(row,"",hud.close_modals,"close",Vector2(36,36))
 return p

func _scroll(parent: Node) -> VBoxContainer:
 var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;parent.add_child(scroll)
 var box=VBoxContainer.new();box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;box.custom_minimum_size.x=984;box.add_theme_constant_override("separation",12);scroll.add_child(box);return box

func open_mailbox() -> void:
 open("moon" if not Farm.moon_story.shortcut_text(Farm).is_empty() else "daily")

func open_bulk_order() -> void:
 if not Farm.dish_mail.open_bulk(Farm):return
 dish_id=Farm.dish_mail.FEAST_ID if Farm.construction.level("kitchen")>=3 else Farm.dish_mail.BULK_ID
 open("dish")

func open(which: String="daily"):
 hud.close_modals();hud.toast.hide();tab=which;issue_id=""
 if which=="market":market_panel.show();hud.present_panel(market_panel)
 else:panel.show();hud.present_panel(panel)
 hud.call_deferred("_fit_layout")
 hud._modal_backdrop.show();refresh(true)

func refresh(force: bool=false):
 if not panel or not (panel.visible or market_panel.visible) or _rendering:return
 dish_tab.text="料理委托 · 未读" if Farm.dish_mail.unread()>0 else "料理委托"
 moon_tab.text=moon_letter.tab_text()
 newspaper_tools.visible=tab!="moon"
 var stamp: String
 if tab=="moon":
  stamp=JSON.stringify([tab,moon_letter.snapshot()])
 else:
  stamp=JSON.stringify([dish_id,Farm.dish_mail.data if tab=="dish" else {},Farm.inventory_lots if tab=="dish" else {},Farm.delivery.is_empty(),Farm.day,Farm.coins if market_panel.visible else -1,tab,commodity,category,chart_span,issue_id,Farm.market.unread(),Farm.inventory if market_panel.visible else {},Farm.delivery.is_empty() if market_panel.visible else false,print_zoom])
 if not force and stamp==_stamp:return
 dish_clock=null
 _stamp=stamp;_rendering=true;content=market_content if market_panel.visible else paper_content
 for c in content.get_children():content.remove_child(c);c.queue_free()
 if market_panel.visible:_market()
 elif tab=="moon":moon_letter.build(content)
 elif tab=="dish":_dish_mail()
 elif tab=="archive":_archive()
 else:_paper()
 _rendering=false
 hud.call_deferred("_fit_layout")

func _surface(parent: Node,min_size: Vector2,color: Color=Color("f5f1e5")) -> PanelContainer:
 var p=hud.panel(parent,min_size);var frame=hud.style(color,14,Color("dedfd0"));frame.shadow_size=0;frame.content_margin_left=16;frame.content_margin_right=16;frame.content_margin_top=12;frame.content_margin_bottom=12;p.add_theme_stylebox_override("panel",frame);return p

func _market():
 var tabs=HBoxContainer.new();tabs.add_theme_constant_override("separation",7);content.add_child(tabs)
 for group in Catalog.GROUPS:
  var id: String=group["id"]
  var b=hud.button(tabs,group["name"],func():category=id;commodity=Catalog.group(id)["keys"][0];refresh(true),"",Vector2(180,38));b.name="MarketCategory_"+id
  var bg=Color("dbe6d1") if id==category else Color("f7f3e6");var style=hud.style(bg,10,Color("afc0a0") if id==category else Color("e3e2d4"));style.shadow_size=0;style.content_margin_left=12;style.content_margin_right=12;b.add_theme_stylebox_override("normal",style)
 var layout=HBoxContainer.new();layout.add_theme_constant_override("separation",18);content.add_child(layout)
 var side=_surface(layout,Vector2(214,560),Color("f0eee2"));var list=VBoxContainer.new();list.add_theme_constant_override("separation",8);side.add_child(list)
 hud.text(list,Catalog.group(category)["caption"],17,hud.MUTED)
 var scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(180,495);scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;list.add_child(scroll)
 var entries=VBoxContainer.new();entries.size_flags_horizontal=Control.SIZE_EXPAND_FILL;entries.add_theme_constant_override("separation",6);scroll.add_child(entries)
 for key in Catalog.group(category)["keys"]:
  var item: String=key;var button=hud.button(entries,Farm.PRODUCTS[key]["name"],func():commodity=item;refresh(true),"",Vector2(180,43));button.name="MarketItem_"+key;button.alignment=HORIZONTAL_ALIGNMENT_LEFT;button.icon=Art.texture(key);button.add_theme_constant_override("icon_max_width",30);button.add_theme_constant_override("h_separation",10);button.add_theme_font_size_override("font_size",17)
  var frame=hud.style(Color("e0e7d6") if key==commodity else Color("f7f4e9"),9,Color("b5c5a5") if key==commodity else Color("e6e4d9"));frame.shadow_size=0;frame.content_margin_left=10;frame.content_margin_right=9;frame.content_margin_top=6;frame.content_margin_bottom=6;button.add_theme_stylebox_override("normal",frame)
 var main=VBoxContainer.new();main.size_flags_horizontal=Control.SIZE_EXPAND_FILL;main.add_theme_constant_override("separation",10);layout.add_child(main)
 var bid=Farm.unit_price(commodity);var ask=Farm.market.ask(commodity);var change=Farm.market.change(commodity)
 var top=HBoxContainer.new();top.add_theme_constant_override("separation",16);main.add_child(top);Art.picture(top,commodity,Vector2(64,64))
 var name_column=VBoxContainer.new();name_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top.add_child(name_column);hud.text(name_column,Farm.PRODUCTS[commodity]["name"],28);hud.text(name_column,"第 %d 天 · 日结报价"%Farm.day,16,hud.MUTED)
 var quote=VBoxContainer.new();top.add_child(quote)
 hud.text(quote,str(bid)+" 金币",32,Color("415e50")).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 hud.text(quote,"较昨日 %s%.1f%%"%["+" if change>=0 else "",change],16,Color("b97965") if change>0 else Color("6d947c")).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 var row=HBoxContainer.new();row.add_theme_constant_override("separation",8);main.add_child(row)
 for count in [7,21,60]:
  var period=str(count);var b=hud.button(row,"%d 天"%count,func():chart_span=period;refresh(true),"",Vector2(76,30));b.add_theme_font_size_override("font_size",16)
  var frame=hud.style(Color("dde7d2") if chart_span==period else Color("f9f5e9"),8,Color("d5ddc7"));frame.shadow_size=0;frame.content_margin_top=4;frame.content_margin_bottom=4;b.add_theme_stylebox_override("normal",frame)
 hud.text(row,"每天一个点 · 移动鼠标查看",15,hud.MUTED).size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var chart=preload("res://scripts/market_chart.gd").new();chart.name="DailyPriceChart";main.add_child(chart);chart.set_commodity(commodity,chart_span)
 var trading=_surface(main,Vector2(850,132),Color("f1f1e3"));var controls=VBoxContainer.new();controls.add_theme_constant_override("separation",9);trading.add_child(controls)
 var amounts=HBoxContainer.new();amounts.add_theme_constant_override("separation",9);controls.add_child(amounts);hud.text(amounts,"数量",17)
 var number=SpinBox.new();number.name="TradeQuantity";number.min_value=1;number.max_value=999;number.step=1;number.value=trade_amount;number.custom_minimum_size=Vector2(100,36);amounts.add_child(number)
 var editor=number.get_line_edit();editor.add_theme_stylebox_override("normal",hud.style(Color("fffbee"),8));editor.add_theme_color_override("font_color",hud.INK);editor.add_theme_font_size_override("font_size",19)
 for n in [1,10,50,100]:
  var quantity: int=n;hud.button(amounts,str(n),func():number.value=quantity,"",Vector2(48,32))
 var inventory=hud.text(amounts,"仓库 %d 份 · 金币 %d"%[Farm.inventory.get(commodity,0),Farm.coins],16,hud.MUTED);inventory.size_flags_horizontal=Control.SIZE_EXPAND_FILL;inventory.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 var actions=HBoxContainer.new();actions.add_theme_constant_override("separation",10);controls.add_child(actions)
 var buy=hud.button(actions,"",func():Farm.market.buy_goods(commodity,trade_amount);refresh(true),"",Vector2(398,42));buy.name="BuyCommodity"
 var sell=hud.button(actions,"",func():Farm.market.sell_goods(commodity,trade_amount);refresh(true),"",Vector2(398,42));sell.name="SellCommodity"
 var update_quote=func():
  buy.text="买入 %d 份 · %d 金币"%[trade_amount,ask*trade_amount];buy.disabled=Farm.coins<ask*trade_amount
  var cap: int=Farm.pickup.capacity()
  var gross: int=Farm.lots.value(commodity,Farm.lots.preview(commodity,trade_amount))
  var net: int=Farm.pickup.net(gross,trade_amount)
  var fuel: int=Farm.pickup.fuel_units(trade_amount)*Farm.pickup.FUEL_PRICE
  sell.text="每趟最多 %d 份"%cap if trade_amount>cap else "净收 %d 金币 · 油费 %d"%[net,fuel]
  sell.disabled=not Farm.delivery.is_empty() or trade_amount>cap or net<=0 or int(Farm.inventory.get(commodity,0))<trade_amount
 number.value_changed.connect(func(v):trade_amount=int(v);update_quote.call());update_quote.call()
 hud.text(controls,"基价 %d / 买入 %d · 卖出普通批次优先，品质与异色溢价另计。"%[bid,ask],14,hud.MUTED)
 var quality_note=hud.text(main,Farm.lots.note(commodity),14,hud.GREEN);quality_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;quality_note.custom_minimum_size.x=830
 var current: Dictionary=Farm.market_data["days"].back()["event"];var relevant=[]
 for story in current.get("stories",[current]):
  var direct=story.get("effects",{}).has(commodity);var ingredient_effect=false
  if Farm.kitchen.RECIPES.has(commodity):
   for ingredient in Farm.kitchen.RECIPES[commodity]["ingredients"]:
    if story.get("effects",{}).has(ingredient):ingredient_effect=true
  if direct or ingredient_effect:relevant.append(story["title"]+("（食材成本）" if not direct else ""))
 var reason=hud.text(main,"今日影响 / "+("；".join(relevant) if not relevant.is_empty() else "日常到货与近期供需的小幅调整"),16,hud.INK);reason.custom_minimum_size.x=835;reason.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 reason.max_lines_visible=2;reason.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;reason.tooltip_text=reason.text
 hud.text(main,"日常小幅波动，事件改变需求。红涨绿跌；经营存在亏损，买卖有价差。",14,hud.MUTED)

func _archive():
 hud.text(content,"信箱里的旧报纸",27)
 var issues=Farm.market_data["issues"].duplicate();issues.reverse()
 for issue in issues:
  var label="%s · %s%s"%[Farm.market.calendar(issue["day"]),{"daily":"溪谷晨报","weekly":"经营周刊","extra":"丰收号外"}[issue["kind"]]," · 未读" if not Farm.market_data["read"].get(issue["id"],false) else ""]
  hud.button(content,label,func():tab=issue["kind"];issue_id=issue["id"];refresh(true),"",Vector2(950,42))

func _print(parent: Node,value: String,size: int=18,color: Color=INK,width: float=0.) -> Label:
 var label: Label=hud.text(parent,value,roundi(size*print_zoom),color);label.add_theme_font_override("font",headline_font if size>=25 else serif)
 if width>0:label.custom_minimum_size.x=width;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 return label

func _rule(parent: Node,heavy: bool=false):
 var line=HSeparator.new();var ink=StyleBoxLine.new();ink.color=INK;ink.thickness=3 if heavy else 1;line.add_theme_stylebox_override("separator",ink);parent.add_child(line)

func _drawing(parent: Node,index: int,width: float,height: float):
 var atlas=preload("res://scripts/cartoon_art.gd").news_illustration(index)
 var art=TextureRect.new();art.name="NewsInkIllustration";art.texture=atlas;art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;art.custom_minimum_size=Vector2(width,height);art.mouse_filter=Control.MOUSE_FILTER_IGNORE
 art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 var ink=ShaderMaterial.new();ink.shader=load("res://shaders/newspaper_ink.gdshader");art.material=ink;parent.add_child(art)

func fit_paper():
 var height:=650. if tab=="moon" else (880. if get_window().size.y>=900 else 720.)
 panel.custom_minimum_size.y=height;panel.offset_top=-height*.5;panel.offset_bottom=height*.5

func _article(parent: Node,story: Dictionary,number: int):
 _print(parent,"%02d  /  %s"%[number,story.get("tag","街坊奇闻")],17,GREY)
 _print(parent,story["title"],30,INK,914)
 var columns=HBoxContainer.new();columns.add_theme_constant_override("separation",24);parent.add_child(columns)
 var words=VBoxContainer.new();words.custom_minimum_size.x=606;words.add_theme_constant_override("separation",10);columns.add_child(words)
 _print(words,story["body"],20,INK,606)
 var affected=[]
 for key in story.get("effects",{}):
  if Farm.PRODUCTS.has(key):affected.append(Farm.PRODUCTS[key]["name"]+("需求增" if story["effects"][key]>0 else "供应宽松"))
 if not affected.is_empty():_print(words,"商情笔记 / "+" · ".join(affected)+"。实际日价还会随库存与近期成交缓慢调整。",17,GREY,606)
 var art=VBoxContainer.new();art.custom_minimum_size.x=280;columns.add_child(art);_drawing(art,Art.news_index(story),280,220)
 _print(art,"本报手绘 / 溪谷现场",16,GREY,280);_rule(parent)

func _paper():
 var matches=Farm.market_data["issues"].filter(func(i):return i["id"]==issue_id if issue_id!="" else i["kind"]==tab)
 if matches.is_empty():hud.text(content,"下一期报纸会在发行日送到门口信箱。",20);return
 var issue: Dictionary=matches.back()
 Farm.market.read_issue(issue["id"])
 var paper=hud.panel(content,Vector2(965,490));paper.name="PrintedNewspaper"
 var stock=StyleBoxFlat.new();stock.bg_color=Color("f5f3ed");stock.border_color=INK;stock.set_border_width_all(1);stock.content_margin_left=25;stock.content_margin_right=25;stock.content_margin_top=20;stock.content_margin_bottom=24;paper.add_theme_stylebox_override("panel",stock)
 var page=VBoxContainer.new();page.add_theme_constant_override("separation",14);paper.add_child(page)
 var mast=HBoxContainer.new();page.add_child(mast)
 var newspaper_name={"daily":"溪谷晨报","weekly":"溪谷经营周刊","extra":"丰收号外"}[issue["kind"]]
 _print(mast,newspaper_name,50).size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _print(mast,"田园 · 物产 · 街坊
一份读得慢的生活报",17,GREY);_rule(page,true)
 _print(page,"%s    第 %d 期    %s    溪谷市新闻编辑部"%[Farm.market.calendar(issue["day"]),issue["day"],"雨天" if issue["weather"]=="rain" else "晴好"],17);_rule(page)
 var stories: Array=issue.get("stories",[issue["event"]])
 for index in stories.size():_article(page,stories[index],index+1)
 _print(page,"市集商情 / 按物产分栏",29);_rule(page,true)
 var tables=HBoxContainer.new();tables.add_theme_constant_override("separation",20);page.add_child(tables)

 for group in Catalog.GROUPS.slice(0,4):
  var desk=VBoxContainer.new();desk.custom_minimum_size.x=212;desk.add_theme_constant_override("separation",7);tables.add_child(desk);_print(desk,group["name"],22);_rule(desk)
  for key in group["keys"]:
   var found=issue["table"].filter(func(entry):return entry["key"]==key)
   if found.is_empty():continue
   var item: Dictionary=found[0];var row=HBoxContainer.new();desk.add_child(row)
   _print(row,Farm.PRODUCTS[key]["name"],18).size_flags_horizontal=Control.SIZE_EXPAND_FILL
   _print(row,"%d  %s%.0f%%"%[item["price"],"+" if item["change"]>=0 else "",item["change"]],18)
 _print(page,"本期保存发行当日的实物收购价，单位：金币／份。旧存档新增的报道若标为明日预告，不追溯修改已经锁定的报价。",16,GREY,914);_rule(page,true)
 var lower=HBoxContainer.new();lower.add_theme_constant_override("separation",26);page.add_child(lower)
 var left=VBoxContainer.new();left.custom_minimum_size.x=440;left.add_theme_constant_override("separation",10);lower.add_child(left)
 _print(left,"沿溪观察",26);_print(left,"鸭群今日上岸觅食，领队走了三步才发现大家跟的是乌龟。观察员建议给龟颁发一面交通指挥小旗，乌龟没有表态，只换了个方向晒太阳。",19,INK,440)
 _rule(left);_print(left,"厨房读者来信",24);_print(left,"自由下锅能发现二十八种正式做法，至少搭配两种食材。失败的一锅会变成像素马赛克，但调整线索仍会留在试做记录。蜂箱里的甜，也能改变一道菜。",19,INK,440)
 var right=VBoxContainer.new();right.custom_minimum_size.x=440;right.add_theme_constant_override("separation",10);lower.add_child(right)
 _print(right,"七日经营札记",26)
 _print(right,"前七日已到账货款：%d 金币。累计完成邻里订单：%d 份。收入以皮卡抵达结算为准，尚在路上的货物留到下一期。"%[issue["revenue"],issue["completed"]],19,INK,440)
 for news in issue.get("retrospective",[]).slice(-4):_print(right,"第 %d 天 / %s"%[news["day"],news["title"]],18,INK,440)
 _rule(page,true);_print(page,"本报所载角色奇闻均为游戏中的虚构小镇故事。今天也请按时吃饭，给动物添水，为蜜蜂留出巢门。",16,GREY,914)

func _dish_mail() -> void:
 var orders: Dictionary=Farm.dish_mail.data.get("orders",{})
 var row: Dictionary=Farm.dish_mail.order(dish_id)
 if row.is_empty():
  hud.text(content,"料理委托 · 每三个游戏日送达",24)
  if orders.is_empty():hud.text(content,"第一封信将在第 3 天到达。",18)
  var ids:=orders.keys()
  ids.reverse()
  for id in ids:
   var mail_id: String=id
   var mail: Dictionary=orders[id]
   hud.button(content,"第 %d 天 · %s · %s"%[mail.issued,Farm.PRODUCTS[mail.recipe].name,_dish_status(mail.state)],func():
    dish_id=mail_id
    Farm.dish_mail.read_mail(Farm,mail_id)
    refresh(true)
   ,"",Vector2(730,42))
  return
 var rule: Dictionary=Farm.dish_mail.LEVELS[int(row.tier)]
 var bulk: bool=Farm.dish_mail.is_serving_order(row.id)
 var feast: bool=row.id==Farm.dish_mail.FEAST_ID
 var header:=HBoxContainer.new()
 content.add_child(header)
 Art.picture(header,["carrot","strawberry","honey"][int(row.tier)],Vector2(58,58))
 hud.text(header,Farm.dish_mail.CUSTOMERS[int(row.tier)],24)
 hud.text(content,"%s · %s"%["溪谷晚宴" if feast else ("暖炉厨房的第一批出餐" if bulk else rule.name),_dish_status(row.state)],22)
 hud.text(content,"晚宴需要四份三星蔬菜汤，备齐后一起出车。" if feast else ("两份蔬菜汤装在一起，送给傍晚来吃饭的邻居。" if bulk else "想请你准备农场风味料理，送到溪谷市。"),18)
 var dish:=HBoxContainer.new()
 content.add_child(dish)
 Art.picture(dish,row.recipe,Vector2(72,72))
 hud.text(dish,"%s ×%d · 最低 %s"%[Farm.PRODUCTS[row.recipe].name,row.quantity,"★".repeat(int(row.stars))],22)
 var stock:=0
 var left: int=Farm.dish_mail.minutes_left(Farm,row)
 hud.text(content,"备齐后可随时交付。" if bulk else "第 %d 天发布 · 第 %d 天 00:00 截止"%[row.issued,row.deadline],18)
 if row.state in ["shipping","done"]:
  hud.text(content,"已装车 %d 份 · 锁定 %d 金币 · %d 经验"%[row.get("locked_quantity",row.quantity),row.get("locked_value",0),row.xp],18)
 elif row.state!="expired":
  stock=Farm.lots.eligible(row.recipe,row.stars)
  var batches: Array=Farm.lots.preview(row.recipe,row.quantity,row.stars,"",false,true)
  var base: int=Farm.lots.value(row.recipe,batches) if not batches.is_empty() else Farm.unit_price(row.recipe)*int(row.quantity)
  hud.text(content,"符合品质 %d/%d · 市集参考 %d 金币 · 委托 +%d%% · 经验 +%d"%[stock,row.quantity,base,row.bonus,row.xp],18)
  dish_clock=hud.text(content,_dish_clock_text(row),18)
 var id:=dish_id
 if row.state in ["unread","pending"]:
  hud.button(content,"接受委托",func():Farm.dish_mail.accept(Farm,id);refresh(true),"",Vector2(240,42))
 elif row.state=="accepted":
  var submit: Button=hud.button(content,"提交菜品并装车",func():Farm.dish_mail.submit(Farm,id);refresh(true),"",Vector2(240,42))
  submit.disabled=stock<int(row.quantity) or not Farm.delivery.is_empty() or left<=0
  if bulk and stock<int(row.quantity):
   var how_many:=int(row.quantity)-stock
   hud.button(content,"去备菜 · %d 份"%how_many,func():hud.kitchen_ui.open_order_recipe(row.recipe,how_many),"basket",Vector2(240,42))
 hud.button(content,"稍后处理" if row.state=="pending" else "返回邮件列表",func():dish_id="";refresh(true),"",Vector2(240,42))

func _process(_delta: float) -> void:
 if tab=="moon":
  if panel.visible:moon_letter.update_clock()
  return
 if not is_instance_valid(dish_clock) or not dish_clock.is_visible_in_tree():return
 var row: Dictionary=Farm.dish_mail.order(dish_id)
 if row.is_empty():return
 var value:=_dish_clock_text(row)
 if dish_clock.text!=value:dish_clock.text=value

func _dish_clock_text(row: Dictionary) -> String:
 if Farm.dish_mail.is_serving_order(row.id):return "出餐台委托 · 等备好再装车"
 return "当前第 %d 天 · 剩余 %s"%[Farm.day,Farm.dish_mail.time_left_text(Farm,row)]

func _dish_status(state: String) -> String:
 return {"unread":"未读","pending":"待接受","accepted":"进行中","shipping":"运输中","done":"已完成","expired":"已超时"}.get(state,"")
