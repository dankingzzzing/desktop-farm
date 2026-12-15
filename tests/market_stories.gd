extends SceneTree

const Events=preload("res://scripts/market_events.gd")
var farm
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(15.).timeout.connect(func():quit(2))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Pass --test and an empty --save-dir.")
  quit(2)
  return
 var market=farm.market
 var first: Dictionary=farm.market_data.issues[0]
 check(first.retrospective.is_empty(),"the opening paper has no pre-game news")
 check(market.calendar(1)=="溪谷历 · 4月15日" and market.calendar(239)=="溪谷历 · 第2年 1月1日","28-day calendar rolls into year two")
 var followups:={}
 # Complete two decks. Deliveries before publication affect the brief,
 # not any later stock changes, reads, or repeated calls to sync.
 for date in range(1,21):
  if date>1:
   farm.market_data.revenue[str(date-1)]=date-1
   farm.market_data.sold[str(date-1)]={"carrot":5}
   farm.day=date
   market.sync()
  var bundle:=Events.bundle(int(farm.market_seed),date)
  var issue: Dictionary=farm.market_data.issues.back()
  check(issue.stories==bundle.stories and issue.stories.size()==3,"seeded stories match the paper on day %d"%date)
  for story in issue.stories:
   if "回访" in story.tag:followups[story.title]=true
   check(not story.has("follow"),"the unused chapter is not serialized")
   var brief: Dictionary=market.story_brief(issue,story)
   if story.effects.is_empty():
    check(brief.key=="" and brief.impact=="","a local anecdote is not a price signal")
    continue
   check(story.effects.has(brief.key) and not brief.action.is_empty(),"stories have a relevant destination")
   for key in story.effects:
    var point: Dictionary=market.history(key,7).back()
    check(point.price==market.price(key) and story.title in point.events,"the graph links the real price and story")
    check(int(issue.story_quotes[key].price)==market.price(key),"the paper prints the actual sale quote, including meals")
    check(is_equal_approx(point.effect,bundle.effects[key]),"a coefficient is not the displayed price delta")
    if date==1:
     check("→" not in brief.impact,"opening day has no simulated prior quote")
    else:
     check(("%d→%d"%[market.price(key,date-1),point.price]) in brief.impact,"the prior daily quote is exact")
    if key=="carrot" and brief.key==key and date>=4:
     check("送达 15 份" in brief.action,"three complete days of farm deliveries")
  if date==10:
   for edition in farm.market_data.issues.slice(-2):
    check(edition.day==10 and edition.revenue==42 and edition.retrospective.size()==7,"daily and extra include days 3–9")
 check(followups.size()==6,"six local reports continue with a second chapter")
 var linked:=0
 var stubs:=0
 for candidate in farm.market_data.issues:
  if candidate.kind!="daily":continue
  for i in candidate.stories.size():
   var lead_story: Dictionary=candidate.stories[i]
   var ref: Dictionary=market.story_partner(candidate,lead_story)
   if not ref.is_empty():
    var mate: Dictionary=farm.market_data.issues.filter(func(item):return item.id==ref.id)[0]
    var article: Dictionary=mate.stories[ref.index]
    var back: Dictionary=market.story_partner(mate,article)
    check(article.tag.trim_suffix("·回访")==lead_story.tag.trim_suffix("·回访") and ref.previous==(mate.day<candidate.day),"published links have the same topic and opposite phases")
    check(back.id==candidate.id and back.index==i and back.title==lead_story.title,"chapter pairing is bidirectional")
    linked+=1
   var copy: Dictionary=market.story_brief(candidate,lead_story)
   for line in copy.quotes:
    check(line.price==candidate.story_quotes[line.key].price and market.has_chart_point(line.key,candidate.day),"secondary stubs match frozen issue data")
    stubs+=1
 check(linked==12 and stubs>60,"six original stories, six published follow-ups and multi-good quotes")
 var count: int=farm.market_data.issues.size()
 market.sync()
 check(farm.market_data.issues.size()==count,"reopening a day does not issue duplicate news")
 var related: Dictionary=market._headline_context({"effects":{"fish":.12},"stories":[
  {"title":"渡口","effects":{"fish":.23}},{"title":"丰收","effects":{"fish":-.11}}]},"pan_fish")
 check(related.events==["渡口（食材）","丰收（食材）"] and is_zero_approx(related.effect),"ingredient headlines are distinct from direct meal demand")
 var archived: Dictionary=JSON.parse_string(JSON.stringify(farm.market_data.issues.back()))
 var story: Dictionary=archived.stories[0] if not archived.stories[0].effects.is_empty() else archived.stories[1]
 var frozen: Dictionary=market.story_brief(archived,story)
 farm.day=100
 market.sync()
 check(market.history("carrot",60).size()==60 and market.history("carrot",7).size()==7,"bounded histories")
 check(market.story_brief(archived,story)==frozen,"printed evidence survives a time jump and JSON roundtrip")
 var old:={"day":2,"table":[],"stories":[]}
 var legacy: Dictionary=market.story_brief(old,{"title":"旧报纸","effects":{"carrot":.22}})
 check(legacy.impact.is_empty(),"a missing archive price is not invented")
 var preview: Dictionary=market.story_brief(old,{"tag":"明日采购预告 · 小镇","effects":{}})
 check(preview.key=="" and preview.impact.is_empty() and "预告" in preview.action,"old forecasts have no quoted influence")
 # A very old publication need not have every commodity, each factor,
 # or even three story slots. Preserve what was there, including its wording.
 var lead:={"title":"第一张收购单","body":"只收胡萝卜","effects":{"carrot":.2,"milk":.1}}
 var table:=[{"key":"carrot","price":33,"change":.03}]
 var prior_issue:={"day":1,"id":"daily/1","kind":"daily","table":table.duplicate(true),"event":lead}
 farm.market_data={"days":[{"day":1,"close":{"carrot":33},"event":lead}],"issues":[prior_issue],"last_day":1}
 farm.day=2
 market.setup(farm)
 check(market.history("carrot",2).front().price==33,"a missing factor never reprices an older close")
 check(market.history("milk",2).size()==1,"missing old goods are not seeded retroactively")
 check(prior_issue.stories.size()==1 and prior_issue.table==table,"no new stories or prices inserted in vintage papers")
 check(market.story_brief(prior_issue,lead).impact=="胡萝卜 33","the brief only cites recorded prices")
 var now: Dictionary=farm.market_data.issues.back()
 var milk_row: Dictionary=now.table.filter(func(r):return r.key=="milk")[0]
 check(milk_row.get("no_previous",false),"a missing previous quote is not a zero-percent move")
 var raw: Dictionary=farm.market_data.duplicate(true)
 for key in ["milk","carrot","veg_soup"]:market.history(key,60)
 market.story_brief(prior_issue,lead)
 market.story_brief(now,now.stories.front())
 check(farm.market_data==raw and not FileAccess.file_exists(farm.save_dir.path_join("farm.json")),"chart and briefing reads neither alter market state nor write a save")
 var quotes: Dictionary=farm.market_data.days[-1].prices.duplicate(true)
 var snapshot: Dictionary=market.story_brief(now,now.stories[0])
 check(farm.save_game() and farm.load_game(false,false),"a real isolated farm save reloads")
 var saved: String=farm.save_dir.path_join("farm.json")
 var digest:=FileAccess.get_sha256(saved)
 var reloaded: Dictionary=farm.market_data.issues.back()
 check(market.story_brief(reloaded,reloaded.stories[0])==snapshot,"the printed brief survives a save and reopen")
 for key in quotes:
  check(int(farm.market_data.days[-1].prices[key])==int(quotes[key]),"reload preserves the locked quote for "+key)
 check(market.history("carrot",2).front().price==33 and market.history("milk",2).size()==1,"old quotes and gaps survive a reload")
 check(digest==FileAccess.get_sha256(saved) and not FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")),"chart and brief views keep the saved file unchanged")
 var shared:={"title":"收菜","effects":{"carrot":.2}}
 var other:={"title":"菜园丰收","effects":{"carrot":-.25}}
 var reports:=[shared,other]
 var supply: Dictionary=market._headline_context({"effects":{"carrot":-.05},"stories":reports},"carrot")
 check(supply.event=="菜园丰收" and supply.events.size()==2,"the strongest direct story leads without dropping concurrent events")
 var mixed: Dictionary=market.story_brief({"day":1,"stories":reports,"table":table},shared)
 check("反向" in mixed.cause and "33" in mixed.impact,"a conflicting event is distinct from the actual bid")
 print("MARKET STORIES CHECKS=",checks," FAILURES=",failures)
 quit(0 if failures==0 else 1)
