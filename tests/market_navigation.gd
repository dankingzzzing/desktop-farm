extends "res://tests/farm_ui_layers.gd"

# --script res://tests/market_navigation.gd -- --test --save-dir=<empty folder>
# Add --market-review for native small and large frames.
var ui: Node
const Catalog=preload("res://scripts/market_catalog.gd")

func _initialize() -> void:
 print("MARKET_NAV_PID ",OS.get_process_id())
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("run")

func entry(id: String) -> Control:
 return ui.market_panel.find_child(id,true,false) as Control

func _exercise(size: Vector2i) -> void:
 root.size=size
 await settle()
 hud.set_management(true)
 await settle()
 click(hud.management.get_node("OpenMarketQuotes"))
 await create_timer(.30).timeout
 check(ui.market_panel.visible and bounds(hud.root).encloses(bounds(ui.market_panel)),"market fits "+str(size))
 click(entry("MarketCategory_meals"))
 await settle()
 var shelf: ScrollContainer=ui._item_scroll
 var rows:=shelf.get_child(0)
 var chart:=entry("DailyPriceChart")
 var amount:=entry("TradeQuantity") as SpinBox
 check(rows.get_child_count()==Catalog.group("meals")["keys"].size(),"complete recipe shelf")
 var zoom: float=game._camera_size
 for i in 9:mouse(bounds(shelf).get_center(),MOUSE_BUTTON_WHEEL_DOWN)
 await settle()
 check(shelf.scroll_vertical>0 and game._camera_size==zoom,"wheel scrolls only market")
 var anchor:=shelf.scroll_vertical
 var item: Button
 for row in rows.get_children():
  if bounds(shelf).encloses(bounds(row)) and bounds(row).get_center().y>=bounds(shelf).get_center().y:
   item=row
   break
 check(item!=null,"a middle row is reachable")
 if not item:return
 var id:=String(item.name).trim_prefix("MarketItem_")
 var original:=bounds(item)
 click(item)
 await settle()
 check(ui.commodity==id and entry("DailyPriceChart").commodity==id,"actual row click changes quote")
 print("MARKET_ANCHOR ",anchor," -> ",ui._item_scroll.scroll_vertical)
 check(is_instance_valid(item) and item.has_focus() and original.is_equal_approx(bounds(item)),"row focus and geometry survive click")
 check(ui._item_scroll.scroll_vertical==anchor,"no scroll jump when picking a recipe")
 if not is_instance_valid(item):return
 var next:=rows.get_child(item.get_index()+1) as Button
 key(KEY_DOWN)
 check(next.has_focus(),"arrow moves to next recipe")
 key(KEY_ENTER)
 await settle()
 check(ui.commodity==String(next.name).trim_prefix("MarketItem_") and next.has_focus(),"keyboard activation keeps focus")
 var period:=entry("ChartSpan_7")
 click(period)
 await settle()
 check(period.has_focus() and ui.chart_span=="7" and chart.rows.size()==7,"period button remains focused")
 check(shelf.scroll_vertical==anchor and bounds(item).is_equal_approx(original),"period preserves shelf")
 click(entry("ChartSpan_21"))
 await settle()
 click(chart)
 key(KEY_LEFT)
 var day: int=ui._selected_day
 check(chart.has_focus() and int(chart.rows[chart.selected].day)==day and day<farm.day,"pin a real past date")
 farm.coins+=1
 farm.changed.emit()
 await settle()
 check(chart.has_focus() and ui._selected_day==day and chart.rows[chart.selected].day==day,"inventory refresh keeps the pinned day and graph focus")
 amount.value=1
 var editor:=amount.get_line_edit()
 click(editor)
 await settle(3)
 editor.text="12"
 editor.caret_column=1
 farm.coins+=1
 farm.changed.emit()
 await settle()
 print("MARKET_EDIT ",editor.has_focus()," ",editor.text," ",editor.caret_column)
 check(editor.has_focus() and editor.text=="12" and editor.caret_column==1,"unsent quantity and caret survive refresh")
 editor.text="1"
 key(KEY_ENTER)
 await settle()
 var buy:=entry("BuyCommodity") as Button
 var price:=int(farm.market.ask(ui.commodity))
 var coins:=int(farm.coins)
 var stock:=int(farm.inventory.get(ui.commodity,0))
 var box:=bounds(buy)
 click(buy)
 await settle()
 check(farm.coins==coins-price and farm.inventory.get(ui.commodity,0)==stock+1,"one click buys once at today's ask")
 check(is_instance_valid(buy) and buy.has_focus() and box.is_equal_approx(bounds(buy)) and shelf.scroll_vertical==anchor,"no transaction reflow")
 check(ui._selected_day==day and chart.rows[chart.selected].day==day,"trade does not shift history")
 hud.toast_timer=0.
 hud.toast.hide()
 await settle()
 await photo("market-"+str(size.x))
 if size.x==1440:
  # The pinned date stays historical. The shelf and trade buttons must now
  # show the next day's live quotes, even while browsing other recipes.
  for i in 12:mouse(bounds(shelf).get_center(),MOUSE_BUTTON_WHEEL_DOWN)
  await settle()
  var browsing:=shelf.scroll_vertical
  check(not bounds(shelf).intersects(bounds(next)),"scroll away from the selected quote")
  farm.day+=1
  farm.market.sync()
  farm.changed.emit()
  await settle()
  check(shelf.scroll_vertical==browsing and ui._selected_day==day,"midnight never pulls the list back")
  check(chart.rows.back().day==farm.day and chart.rows[chart.selected].day==day,"new day appears without changing selected history")
  check(next.get_node("Quote").text==str(farm.unit_price(ui.commodity)) and buy.text.contains("· %d 金币"%farm.market.ask(ui.commodity)),"live prices use the new day")
  var sell:=entry("SellCommodity") as Button
  click(sell)
  await settle()
  check(not farm.delivery.is_empty() and farm.inventory.get(ui.commodity,0)==stock,"one click dispatches one lot")
  check(sell.disabled and shelf.scroll_vertical==browsing and ui._selected_day==day,"delivery updates controls but not navigation")
 click(entry("MarketCategory_vegetables"))
 await settle()
 check(ui._item_scroll.scroll_vertical==0 and ui.commodity=="carrot" and entry("MarketItem_"+id)==null,"new category replaces old rows")
 ui._show_quotes("hodgepodge",farm.day-1)
 await create_timer(.30).timeout
 await settle()
 print("MARKET_END ",bounds(ui._item_scroll)," ",bounds(entry("MarketItem_hodgepodge"))," ", ui._selected_day)
 check(bounds(ui._item_scroll).grow(1.).encloses(bounds(entry("MarketItem_hodgepodge"))) and ui._selected_day==farm.day-1,"newspaper deep link reveals the final recipe")
 click(entry("ReadQuoteIssue"))
 await settle()
 check(ui.panel.visible and ui.issue_id=="daily/%d"%(farm.day-1),"return to pinned issue")
 hud.close_modals()
 await settle()

func run() -> void:
 farm=root.get_node("Farm")
 var dir: String=farm.save_dir
 if not farm.test_mode or not dir.is_absolute_path() or not OS.get_cmdline_user_args().has("--save-dir="+dir) or not DirAccess.dir_exists_absolute(dir) or not DirAccess.get_files_at(dir).is_empty() or not DirAccess.get_directories_at(dir).is_empty():
  push_error("Use --test and a fresh isolated --save-dir")
  quit(2)
  return
 review="--market-review" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 if change_scene_to_file("res://scenes/main.tscn")!=OK:
  quit(3)
  return
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 farm.paused=true
 farm.coins=5000
 for date in range(2,39):
  farm.day=date
  farm.market.sync()
 hud=game.hud
 ui=hud.town_ui
 for size in [Vector2i(900,600),Vector2i(1440,900)]:
  hud.toast_timer=0.
  hud.toast.hide()
  await _exercise(size)
  hud.close_modals()
 print("MARKET_NAV ",checks-failures,"/",checks)
 quit(int(failures>0))
