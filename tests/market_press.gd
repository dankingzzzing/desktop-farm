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

func story_links(issue: Dictionary) -> void:
 var date:=int(issue.day)
 var story: Dictionary=issue.stories[0]
 var brief: Dictionary=farm.market.story_brief(issue,story)
 var comic:=find("PressComic_0")
 check(comic!=null and comic.rainy==(issue.weather=="rain") and comic.sequel==story.tag.ends_with("·回访"),"scene and speech plate use the archived weather and chapter")
 check(find("IssueBids_0").get_child_count()==story.effects.size(),"every affected good has a bid stub")
 for slot in brief.quotes.size():
  var bid: Dictionary=brief.quotes[slot]
  var id:="StoryQuote_0"+("" if slot==0 else "_"+str(bid.key))
  var button:=find(id) as Button
  check(button!=null and not button.disabled and ("%d → %d"%[issue.story_quotes[bid.key].previous,issue.story_quotes[bid.key].price]) in button.text,"quotes reflect the printed evidence")
 if brief.quotes.size()>1:
  var second: String=brief.quotes[1].key
  check(press("StoryQuote_0_"+second),"open a secondary good from the story")
  var chart:=find("DailyPriceChart")
  check(chart and ui.commodity==second and chart._linked_headline==story.title and int(chart.rows[chart.selected].day)==date,"secondary good also pins the source day and headline")
  check(press("ReadQuoteIssue") and ui.issue_id==issue.id,"return to the same date")
 var chapter: Dictionary=farm.market.story_partner(issue,story)
 check(not chapter.is_empty() and press("StoryPair_0"),"follow published companion chapter")
 if not chapter.is_empty():
  farm.changed.emit()
  await shot("follow")
  check(ui.issue_id==chapter.id and find("PressComic_"+str(chapter.index)).sequel!=story.tag.ends_with("·回访"),"right issue, right narrative phase")
  var anchor: Control=ui._story_starts[chapter.index]
  var scroll: ScrollContainer=ui.paper_content.get_parent()
  var shift: Vector2=scroll.get_global_transform().affine_inverse()*anchor.get_global_transform().origin
  check(absf(shift.y-8.)<2.,"jump to exact column, not just to top of paper")
  check(press("StoryPair_"+str(chapter.index)) and ui.issue_id==issue.id,"companion points back to the same column")
  for i in 4:await process_frame

func old_issue() -> void:
 # An actual abbreviated archive shape before weather, ledgers and chapters.
 var story:={"title":"第一张收购单","body":"只收胡萝卜","effects":{"carrot":.2,"milk":.1}}
 var edition:={"day":1,"id":"daily/1","kind":"daily","table":[{"key":"carrot","price":33}],"event":story}
 farm.market_data={"days":[{"day":1,"close":{"carrot":33},"event":story}],"issues":[edition],"last_day":1}
 farm.day=2
 farm.market.setup(farm)
 ui.open("daily","daily/1")
 for i in 4:await process_frame
 check("天气未留存" in (find("PrintedWeather") as Label).text and "未留存" in (find("PrintedLedger") as Label).text,"legacy metadata cannot imply sun or zero income")
 check(find("StoryPair_0")==null and find("PressComic_0")!=null,"legacy story renders without generating a future issue")
 check(find("StoryQuote_0_milk").disabled and "未刊价" in find("StoryQuote_0_milk").text and not press("StoryQuote_0_milk"),"no navigation for a missing bid")
 check(not find("StoryQuote_0").disabled and "33" in find("StoryQuote_0").text,"real historical bid survives")
 farm.day=100
 farm.market.sync()
 ui.refresh(true)
 var snapshot: Dictionary=farm.market_data.duplicate(true)
 check(find("IssueQuote_carrot").disabled and find("StoryQuote_0").disabled and "33" in find("StoryQuote_0").text,"retired series preserves printed number and disables both links")
 ui._show_quotes("carrot",1)
 check(ui.panel.visible and not ui.market_panel.visible and ui.issue_id==edition.id,"stale click never selects today's point")
 check(farm.market_data==snapshot,"rendering a gap does not backfill it")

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
 if stills:
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1440,960)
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
 var sample:=-1
 for day in range(2,39):
  farm.day=day
  farm.market.sync()
 # Select a published first chapter with a reachable second chapter.
 for entry in farm.market_data.issues:
  if entry.kind!="daily" or int(entry.day)<18:continue
  var partner: Dictionary=farm.market.story_partner(entry,entry.stories[0])
  if not partner.is_empty() and not partner.previous:
   sample=int(entry.day)
   if entry.stories[0].tag=="码头·夜炉":break
 check(sample>0,"retained daily lead has a matching follow-up")
 if sample<=0:
  quit(2)
  return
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
 await story_links(issue)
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
 if stills:
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(900,600)
 await shot("flat")
 check(find("DailyPriceChart")._minimum==1 and find("DailyPriceChart")._maximum==1,"stable product has a flat chart")
 check(press("ReadQuoteIssue"),"last day still pinned")
 await shot("large_type")
 await old_issue()
 print("PRESS checks=",checks," failures=",failures)
 game.hud.close_modals()
 await process_frame
 quit(0 if failures==0 else 1)
