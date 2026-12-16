extends Node

const NewsComic=preload("res://scripts/news_comic.gd")

const Catalog=preload("res://scripts/market_catalog.gd")
const Art=preload("res://scripts/cartoon_art.gd")
const MoonLetter=preload("res://scripts/moon_letter.gd")
const INK := Color("302b24")
const GREY := Color("655e52")
const SEAL := Color("9b4935")
const FOLIO := Color("f9f3df")
const BOARD := Color("42614f")
const TITLES := {"daily":"溪谷晨报","weekly":"溪谷经营周刊","extra":"丰收号外"}

# A tiny, two-ink weather engraving. Its sky belongs to the issue, not today's
# scene, so yesterday's rain doesn't disappear when a player opens the archive.
class ValleyPrint extends Control:
 var has_sky := true
 var rainy := false
 func _draw() -> void:
  var dark := Color("454536")
  var pale := Color("989173")
  if rainy:
   for i in 6:
    var p:=Vector2(54.+i*10.,10.+posmod(i,3)*3)
    draw_line(p,p+Vector2(-6,9),pale,1.6,true)
  elif has_sky:
   draw_circle(Vector2(81,19),11.,Color("b26245"),true,-1.,true)
   for i in 7:
    var ray:=Vector2.RIGHT.rotated(-PI*i/6.)
    draw_line(Vector2(81,19)+ray*14.,Vector2(81,19)+ray*17.,Color("b26245"),1.25,true)
  draw_polyline(PackedVector2Array([Vector2(1,30),Vector2(19,20),Vector2(43,28),Vector2(69,22),Vector2(90,29),Vector2(116,18),Vector2(139,28)]),dark,1.7,true)
  draw_colored_polygon(PackedVector2Array([Vector2(16,30),Vector2(32,16),Vector2(47,30),Vector2(47,39),Vector2(16,39)]),FOLIO)
  draw_polyline(PackedVector2Array([Vector2(16,38),Vector2(16,30),Vector2(32,16),Vector2(47,30),Vector2(47,38)]),dark,2.,true)
  draw_polyline(PackedVector2Array([Vector2(11,31),Vector2(32,13),Vector2(52,31)]),dark,2.,true)
  draw_rect(Rect2(29,29,6,9),dark)
  for x in [59,111,122]:
   var h:=float(15+x%7)
   draw_colored_polygon(PackedVector2Array([Vector2(x,38-h),Vector2(x-5,35),Vector2(x+5,35)]),dark)
   draw_line(Vector2(x,33),Vector2(x,39),dark,1.6,true)
  draw_line(Vector2(1,39),Vector2(139,39),dark,2.,true)
  for i in 11:
   draw_line(Vector2(70.+(i-5)*8.,42),Vector2(70.+(i-5)*13.,54),pale,1.25,true)

var _tabs: Dictionary={}
var _market_tabs: Dictionary={}
var _zoom_value: Label
var _sections: Dictionary={}
var _story_starts: Dictionary={}
var _jumpbar: HBoxContainer
var _zoom_in: Button
var _zoom_out: Button
var _selected_day := -1
var _linked_headline := ""
var _news_button: Button
var _item_scroll: ScrollContainer
var _shelf: VBoxContainer
var _shelf_category: String=""
var _shelf_title: Label
var _price_day: int=-1
var _period_tabs: Dictionary={}
var _chart: Control
var _portrait: TextureRect
var _product_name: Label
var _today_quote: Label
var _trend: Label
var _stock: Label
var _lot_note: Label
var _buy: Button
var _sell: Button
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
 hud=owner_hud
 serif=hud.root.get_theme_default_font()
 var newspaper_face:=load("res://assets/ui/fonts/ZCOOLKuaiLe-Regular.ttf").duplicate() as FontFile
 newspaper_face.oversampling=1.5
 headline_font=newspaper_face
 panel=_window("NewspaperReader","溪谷信箱",Vector2(1040,720))
 var body=panel.get_child(0)
 moon_letter.setup(hud)
 var tabs: HBoxContainer=body.get_node("Mast/Tabs")
 for spec in [["moon","月亮来信"],["dish","料理委托"],["daily","每日晨报"],["weekly","经营周刊"],["archive","往期报纸"]]:
  var key: String=spec[0]
  var b:=_button(tabs,spec[1],func():_read_tab(key),104.,false,true)
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  b.name="Read_"+key
  _tabs[key]=b
 moon_tab=_tabs.moon
 moon_tab.name="MoonLetterTab"
 dish_tab=_tabs.dish
 newspaper_tools=HBoxContainer.new()
 body.add_child(newspaper_tools)
 newspaper_tools.add_theme_constant_override("separation",6)
 hud.text(newspaper_tools,"版面",16,GREY).size_flags_vertical=Control.SIZE_SHRINK_CENTER
 _jumpbar=HBoxContainer.new()
 _jumpbar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _jumpbar.add_theme_constant_override("separation",7)
 newspaper_tools.add_child(_jumpbar)
 _zoom_out=_button(newspaper_tools,"缩小",func():_zoom(-.1),60.)
 _zoom_out.tooltip_text="缩小报纸字号"
 _zoom_value=hud.text(newspaper_tools,"100%",16,GREY)
 _zoom_value.custom_minimum_size.x=50
 _zoom_value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _zoom_value.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 _zoom_in=_button(newspaper_tools,"放大",func():_zoom(.1),60.)
 _zoom_in.tooltip_text="放大报纸字号"
 paper_content=_scroll(body)
 market_panel=_window("CommodityMarket","溪谷市集",Vector2(1144,704))
 var market_body:=market_panel.get_child(0)
 var categories: HBoxContainer=market_body.get_node("Mast/Tabs")
 for group in Catalog.GROUPS:
  var id: String=group.id
  var first: String=group["keys"][0]
  var b:=_button(categories,group.name,func():_pick_item(first),104.,false,true)
  b.name="MarketCategory_"+id
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  _market_tabs[id]=b
 market_content=_scroll(market_body)
 market_content.size_flags_vertical=Control.SIZE_EXPAND_FILL
 panel.hide()
 market_panel.hide()
 Farm.changed.connect(refresh)

func _button(parent: Node,label: String,action: Callable,width: float,active:=false,quiet:=false) -> Button:
 var b: Button=hud.button(parent,label,action,"",Vector2(width,36))
 b.focus_mode=Control.FOCUS_ALL
 b.set_meta("fixed_hit_area",true)
 b.add_theme_font_size_override("font_size",17)
 _tint(b,active,quiet)
 return b

# Keep the two navigation levels distinct: ink tabs in the masthead, plain
# links for a page, and solid ink only for actions, not every navigation item.
func _tint(b: Button,active: bool,quiet:=false) -> void:
 for state in ["normal","hover","pressed","focus","disabled"]:
  var fill: Color={"normal":BOARD if active else (Color.TRANSPARENT if quiet else Color("f8f4e7")),"hover":Color("e3ead7"),"pressed":Color("d6e1cd"),"focus":Color.TRANSPARENT,"disabled":Color("efefdf")}[state]
  var frame: StyleBoxFlat=hud.style(fill,8,Color("ab623f") if state=="focus" else Color("dbdbc9"))
  frame.shadow_size=0
  frame.set_border_width_all(2 if state=="focus" else (0 if quiet or active else 1))
  frame.content_margin_left=10
  frame.content_margin_right=10
  frame.content_margin_top=5
  frame.content_margin_bottom=5
  b.add_theme_stylebox_override(state,frame)
 b.add_theme_color_override("font_color",FOLIO if active else BOARD)
 b.add_theme_color_override("font_focus_color",FOLIO if active else BOARD)
 b.add_theme_color_override("font_hover_color",BOARD)
 b.add_theme_color_override("font_hover_pressed_color",BOARD)
 b.add_theme_color_override("font_pressed_color",BOARD)
 b.add_theme_color_override("font_disabled_color",Color("737967"))

func _mark_tab(b: Button,selected: bool) -> void:
 for state in ["normal","hover","pressed"]:
  var skin:=b.get_theme_stylebox(state) as StyleBoxFlat
  skin.set_corner_radius_all(0)
  skin.border_width_bottom=3 if selected else 1
  skin.border_color=BOARD if selected else Color("d6d8bf")
 b.add_theme_color_override("font_color",BOARD if selected else GREY)
 b.add_theme_font_size_override("font_size",18)

func _zoom(amount: float) -> void:
 print_zoom=clampf(print_zoom+amount,.95,1.25)
 refresh(true)

func _read_tab(which: String,id: String="") -> void:
 tab=which
 dish_id=""
 issue_id=id
 _reset_scroll(paper_content)
 refresh(true)

func _reset_scroll(box: Control) -> void:
 var scroll:=box.get_parent() as ScrollContainer
 scroll.scroll_vertical=0

func _window(label: String,title: String,dimensions: Vector2) -> PanelContainer:
 var p: PanelContainer=hud.panel(hud.root,dimensions)
 p.name=label
 p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 p.size=dimensions
 p.position=(hud.root.size-dimensions)*.5
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",10)
 p.add_child(body)
 var row:=HBoxContainer.new()
 row.name="Mast"
 row.add_theme_constant_override("separation",24)
 body.add_child(row)
 var heading: Label=hud.text(row,title,26,BOARD)
 heading.add_theme_font_override("font",headline_font)
 heading.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var tabs:=HBoxContainer.new()
 tabs.name="Tabs"
 tabs.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 tabs.add_theme_constant_override("separation",5)
 row.add_child(tabs)
 var close: Button=hud.button(row,"",hud.close_modals,"close",Vector2(44,42))
 close.tooltip_text="关闭"
 close.focus_mode=Control.FOCUS_ALL
 _tint(close,false,true)
 return p

func _scroll(parent: Node) -> VBoxContainer:
 var scroll=ScrollContainer.new();scroll.follow_focus=true;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;parent.add_child(scroll)
 var box=VBoxContainer.new();box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;box.add_theme_constant_override("separation",12);scroll.add_child(box);return box

func open_mailbox() -> void:
 open("moon" if not Farm.moon_story.shortcut_text(Farm).is_empty() else "daily")

func open_bulk_order() -> void:
 if not Farm.dish_mail.open_bulk(Farm):return
 dish_id=Farm.dish_mail.FEAST_ID if Farm.construction.level("kitchen")>=3 else Farm.dish_mail.BULK_ID
 open("dish")

func open(which: String="daily",id: String="",date: int=-1,headline: String=""):
 _linked_headline=headline
 hud.close_modals();hud.toast.hide();tab=which;issue_id=id
 _selected_day=date
 _reset_scroll(market_content if which=="market" else paper_content)
 if which=="market":market_panel.show();hud.present_panel(market_panel)
 else:panel.show();hud.present_panel(panel)
 hud.call_deferred("_fit_layout")
 hud._modal_backdrop.show();refresh(true)
 if which=="market":_reveal_item()

func refresh(force: bool=false):
 if not panel or not (panel.visible or market_panel.visible) or _rendering:return
 dish_tab.text="料理委托 · 未读" if Farm.dish_mail.unread()>0 else "料理委托"
 moon_tab.text=moon_letter.tab_text()
 newspaper_tools.visible=TITLES.has(tab)
 var stamp: String
 if market_panel.visible:
  # Only the selected product's stock, lots and transport affect its quote.
  stamp=JSON.stringify([tab,commodity,category,chart_span,Farm.day,Farm.coins,
   Farm.inventory.get(commodity,0),Farm.inventory_lots.get(commodity,[]),
   Farm.delivery.is_empty(),Farm.pickup.selected(),Farm.pickup.capacity()])
 elif tab=="moon":
  stamp=JSON.stringify([tab,moon_letter.snapshot()])
 else:
  stamp=JSON.stringify([dish_id,Farm.dish_mail.data if tab=="dish" else {},Farm.inventory_lots if tab=="dish" else {},Farm.delivery.is_empty(),Farm.day,tab,issue_id,Farm.market.unread() if tab=="archive" else -1,print_zoom])
 if not force and stamp==_stamp:return
 if market_panel.visible:
  for key in _market_tabs:_mark_tab(_market_tabs[key],key==category)
 else:
  for key in _tabs:_mark_tab(_tabs[key],tab==key or (key=="archive" and tab=="extra"))
 _zoom_value.text="%d%%"%roundi(print_zoom*100.)
 _zoom_out.disabled=print_zoom<=.95
 _zoom_in.disabled=print_zoom>=1.25
 _sections.clear()
 _story_starts.clear()
 for item in _jumpbar.get_children():
  _jumpbar.remove_child(item)
  item.queue_free()
 dish_clock=null
 _stamp=stamp;_rendering=true;content=market_content if market_panel.visible else paper_content
 if market_panel.visible:_market(force)
 else:
  content.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
  for c in content.get_children():content.remove_child(c);c.queue_free()
  if tab=="moon":moon_letter.build(content)
  elif tab=="dish":_dish_mail()
  elif tab=="archive":_archive()
  else:_paper()
 _rendering=false
 hud.call_deferred("_fit_layout")

func _surface(parent: Node,min_size: Vector2,color: Color=Color("f5f1e5")) -> PanelContainer:
 var p=hud.panel(parent,min_size);var frame=hud.style(color,14,Color("dedfd0"));frame.shadow_size=0;frame.content_margin_left=16;frame.content_margin_right=16;frame.content_margin_top=12;frame.content_margin_bottom=12;p.add_theme_stylebox_override("panel",frame);return p

func _show_quotes(key: String,date: int,headline: String="") -> void:
 if not Farm.market.has_chart_point(key,date):return
 category=Catalog.group_for(key)
 commodity=key
 var age:=int(Farm.day)-date
 if age>=int(chart_span):chart_span="21" if age<21 else "60"
 open("market","",date,headline)

func _set_day(date: int) -> void:
 _selected_day=date
 var id:="daily/%d"%date
 var available: bool=Farm.market_data.issues.any(func(issue):return issue.id==id)
 _news_button.disabled=not available
 _news_button.text="翻第 %d 天晨报"%date if available else "这天的报纸未留存"

func _pick_item(key: String) -> void:
 if commodity!=key:_linked_headline=""
 category=Catalog.group_for(key)
 commodity=key
 refresh()
 _reveal_item()

func _reveal_item() -> void:
 # Only a direct navigation request should move the shelf. A passive
 # refresh must not drag someone browsing elsewhere back to the selection.
 var item:=_shelf.get_node("MarketItem_"+commodity) as Button
 await get_tree().process_frame
 if not is_instance_valid(item) or not item.is_visible_in_tree() or item.name!="MarketItem_"+commodity:return
 # Work in the shelf's own units. A scaled canvas can otherwise round the
 # newspaper's final row one pixel past the bottom of the visible shelf.
 var first:=floori(item.position.y)
 var last:=ceili(item.position.y+item.size.y-_item_scroll.size.y)
 _item_scroll.scroll_vertical=clampi(_item_scroll.scroll_vertical,last,first)

func _market(force: bool) -> void:
 if not _item_scroll:_build_market()
 var new_group: bool=_shelf_category!=category
 if new_group:_replace_shelf()
 if force or new_group or _price_day!=Farm.day or _chart.commodity!=commodity or _chart.span!=chart_span:
  _refresh_board(force or new_group or _price_day!=Farm.day)
 _stock.text="仓库 %d 份 · 金币 %d"%[Farm.inventory.get(commodity,0),Farm.coins]
 var note:=str(Farm.lots.note(commodity))
 _lot_note.text="库存批次    "+note if not note.is_empty() else "仓库里还没有%s。"%Farm.PRODUCTS[commodity].name
 _update_quote()

func _replace_shelf() -> void:
 _shelf_category=category
 _shelf_title.text=Catalog.group(category).caption
 _item_scroll.scroll_vertical=0
 for child in _shelf.get_children():
  _shelf.remove_child(child)
  child.queue_free()
 for key in Catalog.group(category)["keys"]:
  var item: String=key
  var label: String=Farm.PRODUCTS[key].name
  var b:=_button(_shelf,label,func():_pick_item(item),178.,false,true)
  b.name="MarketItem_"+key
  b.custom_minimum_size.y=44
  b.alignment=HORIZONTAL_ALIGNMENT_LEFT
  b.icon=Art.texture(key)
  b.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  b.add_theme_constant_override("icon_max_width",29)
  b.add_theme_constant_override("h_separation",8)
  var cost: Label=hud.text(b,"",17,BOARD)
  cost.name="Quote"
  cost.mouse_filter=Control.MOUSE_FILTER_IGNORE
  cost.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
  cost.grow_horizontal=Control.GROW_DIRECTION_BEGIN
  cost.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  cost.offset_right=-10

func _refresh_board(reprice: bool) -> void:
 _price_day=Farm.day
 for item in Catalog.group(category)["keys"]:
  var b:=_shelf.get_node("MarketItem_"+item) as Button
  if reprice:
   var cost:=b.get_node("Quote") as Label
   cost.text=str(Farm.unit_price(item))
   b.tooltip_text=b.text+" · 今日收购 "+cost.text+" 金币 / 份"
   cost.offset_left=-10-cost.get_minimum_size().x
   for state in ["normal","hover","pressed","disabled"]:
    var skin:=b.get_theme_stylebox(state) as StyleBoxFlat
    skin.content_margin_right=22+cost.get_minimum_size().x
  for state in ["normal","hover","pressed"]:
   var face:=b.get_theme_stylebox(state) as StyleBoxFlat
   face.border_width_left=3 if item==commodity else 0
   face.border_color=BOARD
   if state=="normal":face.bg_color=Color("dce7ce") if item==commodity else Color.TRANSPARENT
 _portrait.texture=Art.texture(commodity)
 _product_name.text=Farm.PRODUCTS[commodity].name
 _today_quote.text="第 %d 天    收购 %d 金币 / 份    买入 %d 金币 / 份"%[Farm.day,Farm.unit_price(commodity),Farm.market.ask(commodity)]
 var history: Array=Farm.market.history(commodity,2)
 _trend.text="开市首日" if Farm.day==1 else "暂无前价"
 var tone:=BOARD
 if history.size()==2 and int(history[0].day)==int(Farm.day)-1:
  var change:=float(Farm.market.change(commodity))
  _trend.text="较昨日 %+.1f%%"%change if change!=0 else "较昨日持平"
  tone=SEAL if change>0 else BOARD
 _trend.add_theme_color_override("font_color",tone)
 for period in _period_tabs:_mark_tab(_period_tabs[period],chart_span==period)
 _chart.set_commodity(commodity,chart_span,_selected_day,_linked_headline)
 if _chart.selected>=0:_set_day(int(_chart.rows[_chart.selected].day))
 else:_news_button.disabled=true

# One persistent market spread: keep the shelf, chart and quantity editor alive
# through pointer/keyboard selection, changing periods and inventory signals.
func _build_market() -> void:
 var layout:=HBoxContainer.new()
 layout.add_theme_constant_override("separation",18)
 layout.size_flags_vertical=Control.SIZE_EXPAND_FILL
 content.add_child(layout)
 var side:=_surface(layout,Vector2(250,576),Color("f2eddd"))
 var list:=VBoxContainer.new()
 list.add_theme_constant_override("separation",10)
 side.add_child(list)
 var caption:=HBoxContainer.new()
 list.add_child(caption)
 _shelf_title=hud.text(caption,"",17,BOARD)
 _shelf_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var quote_heading: Label=hud.text(caption,"今价",16,GREY)
 quote_heading.custom_minimum_size.x=54.
 quote_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _item_scroll=ScrollContainer.new()
 _item_scroll.custom_minimum_size=Vector2(192,475)
 _item_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 _item_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 _item_scroll.follow_focus=true
 list.add_child(_item_scroll)
 var bar:=_item_scroll.get_v_scroll_bar()
 var tones:={"scroll":Color("e3decd"),"grabber":Color("88a28c"),"grabber_highlight":BOARD,"grabber_pressed":INK}
 for state in tones:
  var skin:=StyleBoxFlat.new()
  skin.bg_color=tones[state]
  skin.set_corner_radius_all(5)
  skin.content_margin_left=5.
  skin.content_margin_right=5.
  bar.add_theme_stylebox_override(state,skin)
 _shelf=VBoxContainer.new()
 _shelf.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _shelf.add_theme_constant_override("separation",4)
 _item_scroll.add_child(_shelf)
 var main:=VBoxContainer.new()
 main.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 main.add_theme_constant_override("separation",9)
 layout.add_child(main)
 var top:=HBoxContainer.new()
 top.add_theme_constant_override("separation",14)
 main.add_child(top)
 _portrait=Art.picture(top,commodity,Vector2(60,60))
 var name_column:=VBoxContainer.new()
 name_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 top.add_child(name_column)
 _product_name=hud.text(name_column,"",26)
 _today_quote=hud.text(name_column,"",17,BOARD)
 _trend=hud.text(top,"",21,BOARD)
 _trend.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",7)
 main.add_child(row)
 for count in [7,21,60]:
  var period:=str(count)
  var b:=_button(row,"近 %d 天"%count,func():chart_span=period;refresh(),88.,false,true)
  _period_tabs[period]=b
  b.name="ChartSpan_"+period
 var hint: Label=hud.text(row,"悬停读价 · 点选后用左右键翻日",16,GREY)
 hint.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _news_button=_button(row,"翻晨报",func():open("daily","daily/%d"%_selected_day),170.)
 _news_button.name="ReadQuoteIssue"
 _chart=preload("res://scripts/market_chart.gd").new()
 _chart.name="DailyPriceChart"
 _chart.size_flags_vertical=Control.SIZE_EXPAND_FILL
 main.add_child(_chart)
 _chart.day_selected.connect(_set_day)
 hud.text(main,"收购价    红涨 · 绿跌      虚线是均价，三角是相关报道。价格也受供需影响。",16,GREY)
 _trade(main)

func _trade(main: Control) -> void:
 var trading=_surface(main,Vector2(810,132),Color("f1f1e3"));var controls=VBoxContainer.new();controls.add_theme_constant_override("separation",9);trading.add_child(controls)
 var amounts=HBoxContainer.new();amounts.add_theme_constant_override("separation",9);controls.add_child(amounts);hud.text(amounts,"今日交易 · 数量",17)
 var number=SpinBox.new();number.name="TradeQuantity";number.min_value=1;number.max_value=999;number.step=1;number.value=trade_amount;number.custom_minimum_size=Vector2(100,36);amounts.add_child(number)
 for side in ["up","down"]:
  number.add_theme_color_override(side+"_icon_modulate",BOARD)
  number.add_theme_color_override(side+"_hover_icon_modulate",SEAL)
  number.add_theme_color_override(side+"_pressed_icon_modulate",INK)
  number.add_theme_color_override(side+"_disabled_icon_modulate",Color("acb8a2"))
 var editor=number.get_line_edit();editor.add_theme_stylebox_override("normal",hud.style(Color("fffbee"),8));editor.add_theme_color_override("font_color",hud.INK);editor.add_theme_font_size_override("font_size",19)
 for n in [1,10,50,100]:
  var quantity: int=n;_button(amounts,str(n),func():number.value=quantity,50.)
 _stock=hud.text(amounts,"",16,BOARD)
 _stock.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _stock.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 var actions=HBoxContainer.new();actions.add_theme_constant_override("separation",10);controls.add_child(actions)
 _buy=_button(actions,"",func():Farm.market.buy_goods(commodity,trade_amount),365.,true)
 _buy.name="BuyCommodity"
 _sell=_button(actions,"",func():Farm.market.sell_goods(commodity,trade_amount),365.,true)
 _sell.name="SellCommodity"
 _buy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _sell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 number.value_changed.connect(func(v):trade_amount=int(v);_update_quote())
 hud.text(controls,"按今日价格成交，与图表选中日期无关。卖出先发普通批次，净收已扣油费。",16,GREY)
 _lot_note=hud.text(main,"",16,BOARD)
 _lot_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _lot_note.custom_minimum_size=Vector2(830,22)

func _update_quote() -> void:
 var ask:=int(Farm.market.ask(commodity))
 _buy.text="买入 %d 份 · %d 金币"%[trade_amount,ask*trade_amount]
 _buy.disabled=Farm.coins<ask*trade_amount
 var cap: int=Farm.pickup.capacity()
 var gross: int=Farm.lots.value(commodity,Farm.lots.preview(commodity,trade_amount))
 var net: int=Farm.pickup.net(gross,trade_amount)
 var fuel: int=Farm.pickup.fuel_units(trade_amount)*Farm.pickup.FUEL_PRICE
 _sell.text="每趟最多 %d 份"%cap if trade_amount>cap else "出售 %d 份 · 净收 %d 金币 · 油费 %d"%[trade_amount,net,fuel]
 if not Farm.delivery.is_empty():_sell.text="皮卡正在送货"
 elif int(Farm.inventory.get(commodity,0))<trade_amount:_sell.text="出售还差 %d 份"%(trade_amount-int(Farm.inventory.get(commodity,0)))
 elif net<=0:_sell.text="货款不足以抵扣油费"
 _sell.disabled=not Farm.delivery.is_empty() or trade_amount>cap or net<=0 or int(Farm.inventory.get(commodity,0))<trade_amount

func _archive() -> void:
 hud.text(content,"往期合订本    /    标注「未读」的各期，还没拆封。",20,BOARD)
 var issues: Array=Farm.market_data.issues.duplicate()
 issues.reverse()
 for issue in issues:
  var kind:=str(issue.kind)
  var id:=str(issue.id)
  var read:=bool(Farm.market_data.read.get(id,false))
  var headline:=str(issue.event.get("title",""))
  if kind=="weekly" and issue.has("revenue"):
   headline="账房回信 · 过去七日到账 %d 金币"%int(issue.revenue) if int(issue.day)>1 else "账房开张 · 第一页账本"
  var label:="%s    %s    %s    %s"%["已读" if read else "未读",Farm.market.calendar(issue.day),TITLES.get(kind,"号外"),headline]
  var b:=_button(content,label,func():_read_tab(kind,id),950.,false,true)
  var rule:=b.get_theme_stylebox("normal") as StyleBoxFlat
  rule.set_corner_radius_all(0)
  rule.border_width_bottom=1
  b.name="BackIssue_"+kind+"_"+str(issue.day)
  b.clip_text=true
  b.tooltip_text=label
  b.alignment=HORIZONTAL_ALIGNMENT_LEFT
  b.custom_minimum_size.y=44
  b.add_theme_color_override("font_color",GREY if read else SEAL)

func _print(parent: Node,value: String,size: int=18,color: Color=INK,width: float=0.) -> Label:
 var label: Label=hud.text(parent,value,roundi(size*print_zoom),color);label.add_theme_font_override("font",headline_font if size>=25 else serif)
 if width>0:label.custom_minimum_size.x=width;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 return label

func _rule(parent: Node,heavy: bool=false):
 var line=HSeparator.new();var ink=StyleBoxLine.new();ink.color=INK;ink.thickness=3 if heavy else 1;line.add_theme_stylebox_override("separator",ink);parent.add_child(line)

func _drawing(parent: Node,index: int,width: float,height: float):
 var atlas:=Art.news_illustration(index) as AtlasTexture
 # The neighbouring plate protrudes 8 pixels into the jam maker’s margin.
 if index==7:atlas.region=atlas.region.grow_side(SIDE_LEFT,-9.)
 var art=TextureRect.new();art.name="NewsInkIllustration";art.texture=atlas;art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;art.custom_minimum_size=Vector2(width,height);art.mouse_filter=Control.MOUSE_FILTER_IGNORE
 art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 var ink=ShaderMaterial.new();ink.shader=load("res://shaders/newspaper_ink.gdshader");art.material=ink;parent.add_child(art)

func fit_paper():
 var height:=650. if tab=="moon" else (880. if get_window().size.y>=900 else 720.)
 panel.custom_minimum_size.y=height;panel.offset_top=-height*.5;panel.offset_bottom=height*.5

func _jump_to(section: String) -> void:
 if not _sections.has(section):return
 _scroll_to(_sections[section])

func _scroll_to(marker: Control) -> void:
 var scroll:=paper_content.get_parent() as ScrollContainer
 var offset: Vector2=paper_content.get_global_transform().affine_inverse()*marker.get_global_transform().origin
 scroll.scroll_vertical=maxi(0,roundi(offset.y)-8)

func _section(title: String,anchor: Control) -> void:
 _sections[title]=anchor
 var b:=_button(_jumpbar,title,func():_jump_to(title),78.,false,true)
 b.name="PaperSection_"+str(_sections.size())

func _mast(page: VBoxContainer,issue: Dictionary) -> void:
 var mast:=HBoxContainer.new()
 mast.add_theme_constant_override("separation",12)
 page.add_child(mast)
 var engraving:=ValleyPrint.new()
 engraving.name="ValleyWoodcut"
 engraving.has_sky=issue.has("weather")
 engraving.rainy=issue.get("weather","")=="rain"
 engraving.custom_minimum_size=Vector2(144,56)
 engraving.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 engraving.mouse_filter=Control.MOUSE_FILTER_IGNORE
 mast.add_child(engraving)
 var nameplate:=_print(mast,TITLES[issue.kind],47)
 nameplate.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 nameplate.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var desk:=_print(mast,"%s\n第 %d 天   /   %s"%[Farm.market.calendar(issue.day),issue.day,"天气未留存" if not engraving.has_sky else ("雨" if engraving.rainy else "晴")],16,GREY)
 desk.name="PrintedWeather"
 desk.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 desk.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 _rule(page,true)

func _open_article(id: String,index: int) -> void:
 _read_tab("daily",id)
 # Let the two nested containers finish laying out the new edition first.
 for i in 3:await get_tree().process_frame
 if tab=="daily" and panel.visible and issue_id==id and _story_starts.has(index):
  _scroll_to(_story_starts[index])

func _story_prices(words: VBoxContainer,issue: Dictionary,story: Dictionary,brief: Dictionary,index: int) -> void:
 var prices: Array=brief.get("quotes",[])
 if prices.is_empty():return
 _rule(words)
 _print(words,"收购价   /   金币每份    ·    点品名看第 %d 天走势"%int(issue.day),16,GREY,560)
 var ribbon:=HFlowContainer.new()
 ribbon.name="IssueBids_"+str(index)
 ribbon.add_theme_constant_override("h_separation",7)
 ribbon.add_theme_constant_override("v_separation",6)
 words.add_child(ribbon)
 for bid in prices:
  var key:=str(bid.key)
  var amount:=str(bid.get("price","未刊价"))
  if bid.has("previous") and bid.has("price"):amount="%d → %d"%[bid.previous,bid.price]
  var title:=str(Farm.PRODUCTS[key].name)
  var valid: bool=bid.has("price") and Farm.market.has_chart_point(key,int(issue.day))
  var label:=title+"   "+amount+(" · 无走势" if not valid and bid.has("price") else "")
  var b:=_button(ribbon,label,func():_show_quotes(key,int(issue.day),story.title),145.)
  b.name="StoryQuote_"+str(index)+("" if key==brief.key else "_"+key)
  b.add_theme_font_override("font",serif)
  b.add_theme_font_size_override("font_size",roundi(17*print_zoom))
  b.disabled=not valid
  b.add_theme_color_override("font_disabled_color",GREY)
  b.tooltip_text="第 %d 天 · %s"%[issue.day,story.title] if valid else "旧报不补价，也不会跳到今天。"

func _article(page: VBoxContainer,issue: Dictionary,story: Dictionary,index: int) -> void:
 var lead:=index==0
 var section:=HBoxContainer.new()
 page.add_child(section)
 _story_starts[index]=section
 var kicker:=_print(section,"%02d    /    %s"%[index+1,story.get("tag","街坊奇闻")],17,SEAL)
 kicker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 kicker.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 if not lead or issue.kind!="daily":_section("第%d则"%(index+1),section)
 var partner: Dictionary=Farm.market.story_partner(issue,story)
 if not partner.is_empty():
  var jump:=_button(section,"%s    /    第 %d 天    ›"%["读前篇" if partner.previous else "看回访",partner.day],func():_open_article(partner.id,int(partner.index)),175.,true)
  jump.name="StoryPair_"+str(index)
  jump.tooltip_text=partner.title
 _print(page,story.title,31 if lead else 26,INK,880)
 var spread:=HBoxContainer.new()
 spread.add_theme_constant_override("separation",22)
 page.add_child(spread)
 var words:=VBoxContainer.new()
 words.add_theme_constant_override("separation",9)
 words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 spread.add_child(words)
 var body:=_print(words,story.body,19,INK,572)
 body.add_theme_constant_override("line_spacing",4)
 var brief: Dictionary=Farm.market.story_brief(issue,story)
 var art:=NewsComic.new()
 art.name="PressComic_"+str(index)
 spread.add_child(art)
 if index%2==1:spread.move_child(art,0)
 _drawing(art,Art.news_index(story),254,158)
 var caption:=Label.new()
 caption.name="SparrowAside"
 caption.add_theme_font_override("font",serif)
 caption.add_theme_font_size_override("font_size",roundi(17*print_zoom))
 caption.add_theme_color_override("font_color",INK)
 caption.text=str(brief.cause).get_slice(" · ",0)+"。"
 art.compose(story,issue.get("weather","")=="rain",caption)
 var cue:=str(brief.get("action",""))
 if not cue.is_empty():
  _rule(words)
  var cause:=str(brief.cause)
  var lead_in:=cause+"。 " if cause!="" and not caption.text.begins_with(cause) else ""
  _print(words,"编者按   /   "+lead_in+cue,17,BOARD,572)
 _story_prices(words,issue,story,brief,index)
 _rule(page)

func _prices(page: VBoxContainer,issue: Dictionary) -> void:
 var title:=_print(page,"市集价目表",27)
 _section("物价表",title)
 _print(page,"第 %d 天实物收购价，金币 / 份。点品名查走势；涨跌按前一日收购价计算。"%issue.day,17,GREY,880)
 _rule(page,true)
 var tables:=GridContainer.new()
 tables.columns=2
 tables.add_theme_constant_override("h_separation",24)
 tables.add_theme_constant_override("v_separation",18)
 page.add_child(tables)
 var quotes: Dictionary={}
 for entry in issue.get("table",[]):
  if entry.has("price"):quotes[entry.key]=entry
 for group in Catalog.GROUPS.slice(0,4):
  var desk:=VBoxContainer.new()
  desk.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  desk.add_theme_constant_override("separation",2)
  tables.add_child(desk)
  _print(desk,group.name,21,INK)
  _rule(desk)
  for key in group["keys"]:
   if not quotes.has(key):continue
   var item: Dictionary=quotes[key]
   var product:=str(key)
   var line:=HBoxContainer.new()
   line.add_theme_constant_override("separation",8)
   desk.add_child(line)
   var b:=_button(line,Farm.PRODUCTS[key].name,func():_show_quotes(product,int(issue.day)),178.)
   b.name="IssueQuote_"+product
   b.disabled=not Farm.market.has_chart_point(product,int(issue.day))
   if b.disabled:
    b.text+=" · 无走势"
    b.tooltip_text="该日走势未留存"
    b.add_theme_color_override("font_disabled_color",GREY)
   b.add_theme_font_size_override("font_size",roundi(17*print_zoom))
   b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   b.alignment=HORIZONTAL_ALIGNMENT_LEFT
   b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
   var value:=_print(line,str(item.price),18)
   value.size_flags_vertical=Control.SIZE_SHRINK_CENTER
   var delta:=float(item.get("change",0.))
   var no_prior: bool=item.get("no_previous",false) or not item.has("change")
   var movement:="开市" if int(issue.day)==1 else ("持平" if is_zero_approx(delta) else "%+.1f%%"%delta)
   if int(issue.day)>1 and no_prior:movement="暂无前价"
   var change:=_print(line,movement,17,GREY if int(issue.day)==1 or no_prior or is_zero_approx(delta) else (SEAL if delta>0 else BOARD))
   change.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
   change.custom_minimum_size.x=104
   change.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 _rule(page,true)

func _ledger(page: VBoxContainer,issue: Dictionary) -> void:
 var weekly: bool=issue.kind=="weekly"
 var title:=_print(page,"一周回看   /   账房来信" if weekly else "农场账簿",26)
 _section("账簿",title)
 # Legacy dailies included the issue day; current editions close the previous night.
 var through:=int(issue.day)-(1 if weekly or issue.has("story_quotes") else 0)
 var period:="第 %d 至 %d 天"%[maxi(1,through-6),through] if through>1 else "第 1 天"
 var receipt:="本期到账记录未留存。"
 if issue.has("revenue"):
  receipt="%s，截至付印，到账 %d 金币。"%[period,issue.revenue] if through>0 else "今天刚开市，还没有上周账目。"
 if issue.has("completed"):receipt+="累计完成邻里订单 %d 份。"%issue.completed
 _print(page,receipt,20,BOARD,880).name="PrintedLedger"
 _print(page,"货款在皮卡抵达时入账。路上的货不算在内，旧报上的数字也不会随仓库变化。",17,GREY,880)
 var previous: Array=issue.get("retrospective",[]).filter(func(i):return int(i.day)>0)
 if weekly and not previous.is_empty():
  _rule(page)
  for item in previous:
   var date:=int(item.day)
   var id:="daily/%d"%date
   var label:="第 %d 天     %s"%[date,item.title]
   if Farm.market_data.issues.any(func(other):return other.id==id):
    var b:=_button(page,label,func():_read_tab("daily",id),850.)
    b.alignment=HORIZONTAL_ALIGNMENT_LEFT
    b.clip_text=true
    b.tooltip_text=label
    b.name="ReviewDay_"+str(date)
   else:_print(page,label,17,GREY,880)
 _rule(page,true)

func _paper() -> void:
 var matches: Array=Farm.market_data.issues.filter(func(i):return i.id==issue_id if issue_id!="" else i.kind==tab)
 if matches.is_empty():
  hud.text(content,"本期未留存。可从往期报纸查阅其他日期。",20)
  return
 var issue: Dictionary=matches.back()
 Farm.market.read_issue(issue.id)
 var paper: PanelContainer=hud.panel(content,Vector2(957,480))
 paper.name="PrintedNewspaper"
 _section("头版",paper)
 var stock:=StyleBoxFlat.new()
 stock.bg_color=FOLIO
 stock.border_color=Color("a89b7b")
 stock.set_border_width_all(1)
 stock.content_margin_left=24
 stock.content_margin_right=24
 stock.content_margin_top=16
 stock.content_margin_bottom=17
 paper.add_theme_stylebox_override("panel",stock)
 var page:=VBoxContainer.new()
 page.add_theme_constant_override("separation",10)
 paper.add_child(page)
 _mast(page,issue)
 if issue.kind=="weekly":_ledger(page,issue)
 if issue.kind=="extra":_prices(page,issue)
 var stories: Array=issue.get("stories",[issue.event])
 for index in stories.size():_article(page,issue,stories[index],index)
 if issue.kind!="extra":_prices(page,issue)
 if issue.kind!="weekly":_ledger(page,issue)
 _print(page,"溪谷编辑部   /   故事为小镇逸闻，报道不保证涨跌。旧档中的「明日采购预告」不计入当日报价。",16,GREY,880)

func _dish_mail() -> void:
 var orders: Dictionary=Farm.dish_mail.data.get("orders",{})
 var row: Dictionary=Farm.dish_mail.order(dish_id)
 if row.is_empty():
  if orders.is_empty():
   content.size_flags_vertical=Control.SIZE_SHRINK_CENTER
   var art:=CenterContainer.new()
   content.add_child(art)
   Art.picture(art,"veg_soup",Vector2(112,112))
   hud.text(content,"还没有料理委托",25,BOARD).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   hud.text(content,"每 %d 天收一次信。先学会一道菜，备好食材或买菜钱。"%Farm.dish_mail.PERIOD,18,GREY).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
   return
  hud.text(content,"料理委托",24,BOARD)
  var ids:=orders.keys()
  ids.reverse()
  for id in ids:
   var mail_id: String=id
   var mail: Dictionary=orders[id]
   var envelope:=_button(content,"第 %d 天 · %s · %s"%[mail.issued,Farm.PRODUCTS[mail.recipe].name,_dish_status(mail.state)],func():
    dish_id=mail_id
    Farm.dish_mail.read_mail(Farm,mail_id)
    refresh(true)
   ,730.,false,true)
   envelope.alignment=HORIZONTAL_ALIGNMENT_LEFT
   envelope.icon=Art.texture(mail.recipe)
   envelope.add_theme_constant_override("icon_max_width",34)
   envelope.add_theme_constant_override("h_separation",14)
   envelope.custom_minimum_size.y=48
   var rule_line:=envelope.get_theme_stylebox("normal") as StyleBoxFlat
   rule_line.set_corner_radius_all(0)
   rule_line.border_width_bottom=1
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
