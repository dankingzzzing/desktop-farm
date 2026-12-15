extends SceneTree

# Run with --script res://tests/market_press.gd -- --test --save-dir=<empty>.
# Add --press-stills in a graphical build to inspect the native HUD.
var farm: Node
var game: Node3D
var ui: Node
var checks:=0
var failures:=0
var stills:=false

func _initialize() -> void:
 create_timer(70.).timeout.connect(func():
  push_error("Market and newspaper test timed out")
  quit(2))
 call_deferred("_run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func find(id: String) -> Control:
 return game.hud.root.find_child(id,true,false) as Control

func press(id: String) -> bool:
 var b:=find(id) as Button
 if not b or b.disabled or not b.is_visible_in_tree():return false
 b.pressed.emit()
 return true

func shot(label: String) -> void:
 for i in 4:await process_frame
 var view: Control=ui.market_panel if ui.market_panel.visible else ui.panel
 var box: Control=ui.market_content if ui.market_panel.visible else ui.paper_content
 print(label," panel ",view.size," content ",box.size," visible ",box.get_parent().size)
 check(box.size.x<=box.get_parent().size.x+1.,"reader fits without horizontal scrolling")
 if stills:
  await create_timer(.36).timeout
  await RenderingServer.frame_post_draw
  var picture:=root.get_texture().get_image()
  check(picture.save_png(farm.save_dir.path_join(label+".png"))==OK,"save "+label)

func _run() -> void:
 farm=root.get_node("Farm")
 stills="--press-stills" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 if not farm.test_mode or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Use --test and an empty --save-dir.")
  quit(2)
  return
 check(change_scene_to_file("res://scenes/main.tscn")==OK,"production game")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 farm.paused=true
 await process_frame
 ui=game.hud.town_ui
 game.hud.set_management(true)
 check(press("OpenMarketQuotes"),"open actual market from the ledger")
 var chart=find("DailyPriceChart")
 check(chart and chart.rows.size()==1 and chart._delta(0)=="无前日报价","no pre-opening numbers on day one")
 if not chart:
  quit(2)
  return
 await shot("opening")
 game.hud.close_modals()
 var sample:=30
 for day in range(2,39):
  farm.day=day
  farm.market.sync()
  var event: Dictionary=farm.market_data.days.back().event
  if day>=19 and event.get("tag","") in ["码头·夜炉","花房·新蜜","菜园·互助","厨房·夜课","巷口·换菜"]:
   sample=day
   print("selected candidate ",day," ",event.title)
 game.hud.set_management(true)
 check(press("OpenTownNewspaper"),"reach the mailbox")
 check(press("Read_archive"),"reach the archive")
 check(press("BackIssue_daily_"+str(sample)),"open this dated issue")
 check(find("PrintedNewspaper")!=null and find("ValleyWoodcut")!=null,"reader built")
 await shot("paper")
 check((find("PrintedLedger") as Label).text.begins_with("第 %d 至 %d 天"%[sample-7,sample-1]),"date range ends at previous close, not issue day")
 check(press("PaperSection_2") and ui.paper_content.get_parent().scroll_vertical>0,"section bookmarks scroll to the story")
 check(press("PaperSection_1") and ui.paper_content.get_parent().scroll_vertical==0,"jump back to the masthead")
 var issue: Dictionary=farm.market_data.issues.filter(func(i):return i.id=="daily/%d"%sample).front()
 var key: String=farm.market.story_brief(issue,issue.stories[0]).key
 check(press("StoryQuote_0"),"main article opens the featured commodity")
 chart=find("DailyPriceChart")
 check(chart and ui.commodity==key and int(chart.rows[chart.selected].day)==sample,"matching good and point pinned")
 if not chart:
  quit(2)
  return
 check(chart._linked_headline==issue.stories[0].title and chart._linked_headline in chart.rows[chart.selected].events,"preserve the source story in a multi-story quote")
 await shot("market")
 check(chart.rows[chart.selected].event!="" and int(chart.rows[chart.selected].price)==farm.unit_price(key,sample),"real event attached to real quote")
 var move:=InputEventMouseMotion.new()
 move.position=chart._points[0]
 chart._gui_input(move)
 check(chart.hover_index==0 and int(chart.rows[chart.selected].day)==sample,"hover is temporary")
 var click:=InputEventMouseButton.new()
 click.position=move.position
 click.button_index=MOUSE_BUTTON_LEFT
 click.pressed=true
 chart._gui_input(click)
 check(chart.selected==0 and chart.has_focus(),"click pins a data point")
 var event:=InputEventKey.new()
 event.pressed=true
 event.keycode=KEY_RIGHT
 chart._gui_input(event)
 check(chart.selected==1 and int(chart.rows[1].day)==ui._selected_day,"arrow navigation updates newspaper destination")
 event.keycode=KEY_END
 chart._gui_input(event)
 check(ui._selected_day==farm.day,"end selects latest quote")
 check(press("ReadQuoteIssue") and ui.issue_id=="daily/%d"%farm.day,"chart opens the pinned day's morning edition")
 check(press("Read_weekly"),"weekly tab")
 await shot("weekly")
 check(press("ReviewDay_35") and ui.issue_id=="daily/35","weekly recap opens the original report")
 check(press("Read_archive") and press("BackIssue_extra_35"),"open extra edition")
 ui._zoom(.4)
 await shot("extra")
 check(press("IssueQuote_tomato") and ui.commodity=="tomato" and ui._selected_day==35,"table jump preserves date")
 check(press("ChartSpan_7") and find("DailyPriceChart").rows.size()==7,"short period")
 check(press("ChartSpan_60") and find("DailyPriceChart").rows.size()==38,"long period omits warm-up dates")
 check(press("MarketCategory_meals") and press("MarketItem_hodgepodge"),"full menu reachable")
 if stills:root.size=Vector2i(900,600)
 await shot("flat")
 check(find("DailyPriceChart")._minimum==1 and find("DailyPriceChart")._maximum==1,"stable product has a flat chart")
 check(press("ReadQuoteIssue"),"last day still pinned")
 await shot("large_type")
 print("PRESS checks=",checks," failures=",failures)
 game.hud.close_modals()
 await process_frame
 quit(0 if failures==0 else 1)
