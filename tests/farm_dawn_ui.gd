extends "res://tests/farm_ui_layers.gd"

# --test --intro-test --save-dir=<fresh dir> [--cover-review] [--compact]
func _initialize() -> void:
 print("FARM_DAWN_UI_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or "--intro-test" not in OS.get_cmdline_user_args() or not (String(farm.save_dir).is_absolute_path() and "--save-dir="+String(farm.save_dir) in OS.get_cmdline_user_args()) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Use --test --intro-test and a fresh isolated save directory")
  quit(2)
  return
 review="--cover-review" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600) if "--compact" in OS.get_cmdline_user_args() else Vector2i(1280,800)
 if change_scene_to_file("res://scenes/main.tscn")!=OK:
  quit(3)
  return
 await scene_changed
 game=current_scene
 if "--paced-test" in OS.get_cmdline_user_args():
  var cover: Control=game._loading.find_child("FarmLoadingCover",true,false) if game._loading else null
  check(is_instance_valid(cover) and cover.is_visible_in_tree() and cover.loading_page,"real loader uses the painted arrival")
  if "--require-cover" in OS.get_cmdline_user_args() and cover:check(cover.used_cover,"loader uses the supplied original illustration")
  await photo("loading")
 while not game._world_ready:await process_frame
 hud=game.hud
 check(is_instance_valid(game.world.forge_workshop) and is_instance_valid(game.world.forge_workshop.collection_wall),"forge assets ready before play")
 check(is_instance_valid(game.fishing) and not game.fishing.spots.is_empty(),"live fishing spots registered")
 await settle(3)
 var opening: CanvasLayer=game.intro
 check(opening.active and not opening.menu_ready,"real opening runs")
 key(KEY_ESCAPE)
 await create_timer(.3).timeout
 check(opening.menu_ready and opening.start_button.is_visible_in_tree() and not opening.enter_button.is_visible_in_tree(),"skip resolves into the held title")
 check(opening.film.manga.illustration!=null,"art or deliberate fallback bound")
 if "--require-cover" in OS.get_cmdline_user_args():
  check(opening.film.manga.used_cover,"imported commissioned landscape is used")
 check(root.get_visible_rect().encloses(bounds(opening.start_button)),"action stays on screen")
 await photo("opening")
 click(opening.start_button)
 await create_timer(1.55).timeout
 check(not opening.active and hud.root.is_visible_in_tree(),"native title button enters actual farm")
 farm.coins=2000198;farm.feed=999910;farm.seeds=999992
 hud.refresh()
 await settle(2)
 check(hud.money.text=="2,000,198" and hud.supplies.text=="999,910" and hud.seed_stock.text=="999,992","three exact readable counters")
 check(bounds(hud.root).encloses(bounds(hud.dashboard.get_node("FarmStock"))) and not bounds(hud.money).intersects(bounds(hud.supplies)) and not bounds(hud.seed_stock).intersects(bounds(hud.supplies)),"debug-sized balances fit without overlapping")
 click(hud.management_toggle)
 await create_timer(.20).timeout
 var routes:=0
 var count:=0
 for entry in hud.management.get_children():
  if entry is Button and entry.is_visible_in_tree():
   routes+=1
   if entry.text=="溪谷复兴":count+=1
 check(routes>=14 and count==1 and not hud.management.has_node("OpenStoryJournal"),"all menu routes present, one valley campaign")
 check(bounds(hud.root).encloses(bounds(hud.management_scroll)),"ledger fits safe area")
 check(hud.management.get_child(2).name=="OpenRoadPlanner","road planner first in construction column")
 await photo("ledger")
 click(hud.management.get_node("OpenValleyStory"))
 await settle()
 check(hud.journal_ui.panel.is_visible_in_tree() and hud.journal_ui.tab==hud.journal_ui.STORY_TAB,"single story shortcut opens the campaign tab")
 hud.close_modals()
 hud.set_management(true)
 await settle()
 click(hud.management.get_node("OpenRoadPlanner"))
 await settle()
 check(game.building_editor.active and game.building_editor.yard.visible and game.building_editor.yard.tab==game.building_editor.yard.ROAD,"road shortcut opens live placement editor")
 print("FARM_DAWN_UI ",checks-failures,"/",checks)
 quit(int(failures>0))
