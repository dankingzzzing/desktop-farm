extends SceneTree

var farm: Node
var game: Node
var hud: CanvasLayer
var comic: Control
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(72.).timeout.connect(func():
  push_error("Meadow dispatch test timed out")
  quit(2))
 call_deferred("_run")

func check(ok: bool,what: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(what)

func _run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Use --test and an empty --save-dir.")
  quit(2)
  return
 check(change_scene_to_file("res://scenes/main.tscn")==OK,"launch production scene")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 await process_frame
 hud=game.hud
 comic=hud.root.find_child("MeadowDispatch",true,false)
 check(comic!=null and not comic.visible and comic.enabled(),"no retroactive card")
 check(comic.mouse_filter==Control.MOUSE_FILTER_IGNORE and comic.focus_mode==Control.FOCUS_NONE,"never intercepts a click or focus")
 check(comic._due>=32. and comic._due<=62.,"first visit on day one")
 hud.view_strip.hide()
 hud.toast.hide()
 hud.toast_timer=0.
 if DisplayServer.get_name()=="headless":
  _live()
 else:
  await _stills()
 _catalog()
 _settings()
 print("COMIC checks=",checks," failures=",failures)
 hud.close_modals()
 quit(0 if failures==0 else 1)

func _live() -> void:
 check(not comic._blocked(),"ordinary idle game can show comics")
 # Advance the real world without touching the chosen visit or feeding a fake story.
 var visit_time: float=comic._due
 for i in 20:
  if farm.active_seconds>=visit_time-.5001:break
  farm.advance(minf(5.,visit_time-farm.active_seconds-.5))
  comic._process(.2)
 check(not comic.visible,"no early card")
 farm.advance(.6)
 comic._process(.1)
 check(comic.visible and comic.story.kind=="plot","first scheduled visit spots the actual ripe plot")
 if not comic.visible:return
 check(not farm.paused and not hud.modal_open(),"new visit doesn't pause or open a modal")
 var which: int=comic.story.id
 var key: String=comic.story.product
 var before:=int(farm.inventory.get(key,0))
 comic._harvest({"source":"plot","id":which+1,"product":key,"amount":1})
 check(comic._reply.is_empty(),"ignore wrong plot")
 check(farm.harvest_plot(which),"really harvest the pictured plot")
 var gained:=int(farm.inventory.get(key,0))-before
 check(not comic._reply.is_empty() and comic._echo.is_empty() and gained>0,"one real harvest supplies the answer")
 hud.toast.hide()
 comic._process(.3)
 check(comic.visible and comic.sequel and ("× %d"%gained) in comic.story.caption,"follow-up repeats actual yield")
 comic._process(8.)
 check(not comic.visible and comic._reply.is_empty(),"auto dismiss")
 farm.active_seconds+=850.
 comic._process(.1)
 check(not comic.visible and not comic._waiting and comic._due>farm.active_seconds,"large jump cannot replay earlier windows")
 hud.toggle_watch()
 check(comic._blocked(),"V")
 hud.toggle_watch()
 hud.root.hide()
 check(comic._blocked(),"Tab")
 hud.root.show()
 hud.set_field_mode(true,true)
 check(comic._blocked(),"C")
 hud.set_field_mode(true,false)
 game.desktop_mode=true
 check(comic._blocked(),"F8")
 game.desktop_mode=false
 game.fishing.stage=game.fishing.Stage.FIGHT
 check(comic._blocked(),"fishing")
 game.fishing.stage=game.fishing.Stage.IDLE
 game.field_control.resource_work._source="wood"
 check(comic._blocked(),"gathering")
 game.field_control.resource_work._source=""
 hud.kitchen_ui.steps.show()
 check(comic._blocked(),"cooking")
 hud.kitchen_ui.steps.hide()
 hud.set_management(true)
 check(comic._blocked(),"ledger")
 hud.set_management(false)
 hud.detail.show()
 check(comic._blocked(),"portrait")
 hud.detail.hide()
 farm.paused=true
 check(comic._blocked(),"pause")
 farm.paused=false
 game.forge_station.active=true
 check(comic._blocked(),"workshop")
 game.forge_station.active=false
 game.moon_expedition.active=true
 check(comic._blocked(),"expedition")
 game.moon_expedition.active=false
 game.recipe_discovery.show()
 check(comic._blocked(),"recipe discovery")
 game.recipe_discovery.hide()
 # The second seedling may have matured too; isolate the weather change.
 farm.plots[0].crop=""
 farm.plots[1].crop="tomato"
 farm.plots[1].progress=.5
 farm.plots[1].pests=false
 farm.plots[1].weeds=false
 farm.plots[1].moisture=65.
 farm.weather="rain"
 comic._recent["market"]=farm.active_seconds+500.
 hud.toggle_settings()
 comic._due=farm.active_seconds
 comic._process(.1)
 check(comic._waiting and not comic.visible,"one deferred chance under modal")
 farm.weather="sun"
 farm.minute=1330.
 farm.plots[1].moisture=65.
 comic._due=farm.active_seconds+1.
 hud.close_modals()
 comic._process(.1)
 check(comic._due>=farm.active_seconds+105.,"late release cannot trigger a second instant visit")
 check(comic.visible and comic.story.kind=="night" and not comic._waiting,"deferred visit uses fresh facts, not stale rain")
 comic._process(8.)
 check(comic._choose(farm.active_seconds).is_empty(),"no immediate repeat")
 check(not comic._choose(farm.active_seconds+600.).is_empty(),"small pool can recover")
 farm.minute=600.
 farm.plots[1].moisture=8.
 var dry:=_candidate("water")
 if not dry.is_empty():
  comic._show_card(dry)
  farm.care("water")
  check(not comic._reply.is_empty() and farm.plots[1].watered,"watering earns a response only on success")
 comic._reset()

func _candidate(kind: String) -> Dictionary:
 for entry in comic._candidates():
  if entry.kind==kind:return entry
 check(false,"missing candidate: "+kind)
 return {}

func _catalog() -> void:
 farm.plots[0].crop="carrot"
 farm.plots[0].progress=1.
 farm.plots[1].progress=.5
 farm.plots[1].pests=true
 farm.plots[1].weeds=false
 check(_candidate("pests").icon=="tomato","pest portrait")
 farm.plots[1].pests=false
 farm.plots[1].weeds=true
 check(_candidate("weeds").icon=="tomato","weed portrait")
 farm.plots[1].weeds=false
 farm.weather="rain"
 check(_candidate("rain").icon=="rain","rain")
 farm.weather="sun"
 farm.minute=1340.
 check(_candidate("night").icon=="moon","after sunset")
 farm.minute=650.
 var plant: Dictionary=farm.yard.nursery.state()
 plant.flower="daisy"
 plant.ready=farm.active_seconds
 check(not _candidate("flowers").is_empty(),"flower house")
 plant.flower=""
 var today: Dictionary=farm.market_data.days.back()
 var raw: String=""
 for good in today.event.effects:
  if good in farm.PRODUCTS and not farm.kitchen.RECIPES.has(good) and today.prices.has(good):
   raw=good
   break
 check(not raw.is_empty(),"today's headline includes raw goods")
 farm.lots.add(raw,1,{"stars":1})
 var price: int=today.prices[raw]
 check(("%d 金币"%price) in _candidate("market").caption,"current quote only")
 today.prices.erase(raw)
 check(not comic._candidates().any(func(e):return e.kind=="market" and e.icon==raw),"missing bids stay missing")
 today.prices[raw]=price
 var hive: Dictionary=farm.apiary.state(farm,0)
 hive.ready=2
 comic._show_card(_candidate("apiary"))
 check(farm.apiary.collect(farm,0)==2 and ("× 2" in comic._reply.caption),"real honey response")
 comic._reset()
 var hen: Dictionary=farm.make_animal("chicken")
 hen.ready=1
 farm.animals.append(hen)
 comic._show_card(_candidate("animal"))
 check(farm.collect_nest("chicken")==1 and ("× 1" in comic._reply.caption),"aggregated nest response")
 comic._reset()
 hive.ready=1
 comic._show_card(_candidate("apiary"))
 farm.active_seconds+=71.
 farm.apiary.collect(farm,0)
 check(comic._reply.is_empty(),"answer expires")
 comic._reset()
 var market: Dictionary=farm.market_data.duplicate(true)
 var stock: Dictionary=farm.inventory.duplicate(true)
 var coins: int=farm.coins
 seed(9028)
 var expected:=randi()
 seed(9028)
 var topics: Dictionary={}
 for i in 40:
  var visit: Dictionary=comic._choose(i*145.)
  topics[visit.kind]=true
 check(topics.size()>1 and comic._choose(800.)==comic._choose(800.),"seeded subject variety and repeatable observations")
 check(farm.market_data==market and farm.inventory==stock and farm.coins==coins and randi()==expected,"no side effects on market, stock, money or global random stream")

func _settings() -> void:
 if not hud.settings.visible:hud.toggle_settings()
 hud.settings.find_child("FarmSettingsTab1",true,false).pressed.emit()
 var b:=hud.settings.find_child("ToggleMeadowComics",true,false) as Button
 check(b and b.is_visible_in_tree(),"visible preference")
 b.pressed.emit()
 check(not comic.enabled() and not comic.visible,"opt out")
 check(farm.save_game() and farm.load_game(false,false) and not comic.enabled(),"opt-out persists on reload")
 hud.settings.find_child("ToggleMeadowComics",true,false).pressed.emit()
 check(comic.enabled() and not comic.visible and not comic._waiting,"opt back in without a backlog")

func _stills() -> void:
 # For reproducible graphics checks even if the native test window lacks focus,
 # freeze just the notification scheduler and present cards from the live pool.
 comic.set_process(false)
 root.mode=Window.MODE_WINDOWED
 for dims in [Vector2i(1440,900),Vector2i(900,600)]:
  root.size=dims
  for i in 4:await process_frame
  comic._show_card(_candidate("plot"))
  comic.modulate.a=1.
  await process_frame
  await RenderingServer.frame_post_draw
  var rect: Rect2=comic.get_global_rect()
  check(hud.root.get_global_rect().encloses(rect) and not hud.side_tools.get_global_rect().intersects(rect),"safe margin "+str(dims))
  check(not rect.intersects(game.fishing.ui.goal.get_global_rect()),"first fishing goal stays clear")
  check(rect.position.y>hud.supplies.get_parent().get_parent().get_global_rect().end.y,"below the resource panel")
  if "--comic-stills" in OS.get_cmdline_user_args():
   check(root.get_texture().get_image().save_png(farm.save_dir.path_join("visit%d.png"%dims.x))==OK,"native capture")
