extends "res://tests/farm_ui_layers.gd"

# 启动桌面农场.cmd --script res://tests/forge_ui.gd -- --test --save-dir=<empty> --forge-review
var station: CanvasLayer

func _initialize() -> void:
 print("FORGE_UI_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func _still(label: String) -> void:
 await create_timer(.53).timeout
 await settle()
 await photo(str(root.size.x)+"-"+label)

func _inside(controls: Array) -> void:
 var room:=root.get_visible_rect().grow(1.)
 for i in controls.size():
  var item: Control=controls[i]
  check(item.is_visible_in_tree() and room.encloses(bounds(item)),String(item.name)+" fits viewport")
  for j in i:
   check(not bounds(item).intersects(bounds(controls[j])),"no overlap: %s vs %s"%[item.name,controls[j].name])

func _catalog() -> void:
 _inside([station.stock_panel,station.tour_button,station.guild_button,station.exit_button,station.bench_panel])
 check(station.pick.iron.visible and not station.pick.iron.disabled,"starting item is available")
 check(station.pick.iron.get_node("Title").text==station.Rules.STOCK.iron.name,"card reads real design name")
 check(station.pick.iron.get_node("Cost").text.contains(str(station.Rules.STOCK.iron.cost)),"card reads real cost")
 click(station.ready_filter)
 await settle()
 for id in station.pick:
  check(station.pick[id].visible==farm.smithy.can_begin(farm,id),"affordable filter: "+id)
 farm.coins=0
 station._refresh()
 await settle()
 check(station.reset_stock.is_visible_in_tree() and station.stock_hint.visible,"empty result has a reset")
 click(station.reset_stock)
 await settle()
 check(not station.ready_filter.button_pressed and station.pick.iron.visible and station.pick.iron.disabled,"reset does not bypass price")
 farm.coins=500
 station._refresh()
 await settle()

func _room() -> void:
 var before: Dictionary=farm.smithy.draft(farm).duplicate(true)
 var coins: int=farm.coins
 click(station.tour_button)
 await settle()
 check(station._tour_view==0 and not station.bench_panel.visible and not station.stock_panel.visible,"tour isolates workbench")
 _inside([station.room_strip])
 check(bounds(station.room_strip).position.y>=root.get_visible_rect().size.y*.82,"tour leaves room unobstructed")
 await _still("room")
 key(KEY_LEFT)
 check(station._tour_view==2 and station.room_tabs[2].button_pressed,"wrap left")
 key(KEY_RIGHT)
 check(station._tour_view==0 and station.room_tabs[0].button_pressed,"wrap right")
 click(station.room_tabs[1])
 check(station._tour_view==1 and station.room_tabs[1].button_pressed,"visit bench")
 key(KEY_SPACE)
 key(KEY_E)
 mouse(root.get_visible_rect().get_center())
 station._request_swing()
 await settle()
 check(not station._locked and not station._queued and not station._pointer,"tour ignores work commands")
 key(KEY_ESCAPE)
 await settle()
 check(station._tour_view<0 and station.bench_panel.visible and station.active,"escape returns to work")
 check(farm.smithy.draft(farm)==before and farm.coins==coins,"tour has no inventory effects")

func run() -> void:
 farm=root.get_node("Farm")
 var folder: String=farm.save_dir
 if not farm.test_mode or not OS.get_cmdline_user_args().has("--save-dir="+folder) or not folder.is_absolute_path() or not DirAccess.dir_exists_absolute(folder) or not DirAccess.get_files_at(folder).is_empty() or not DirAccess.get_directories_at(folder).is_empty():
  push_error("Use --test and a new empty absolute --save-dir")
  quit(2)
  return
 review="--forge-review" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 farm.new_farm()
 farm.muted=true
 farm.coins=500
 farm.minute=672.
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 if game.field_control.active:game.toggle_field_mode()
 station=game.forge_station
 if not station.enter(true):
  check(false,"enter from panorama")
  quit(1)
  return
 for extent in [Vector2i(900,600),Vector2i(1440,900)]:
  root.size=extent
  await _still("catalog")
  await _catalog()
  await _room()
  click(station.guild_button)
  await _still("guild")
  check(station.guild_ledger.visible,"guild opens")
  check(bounds(station.guild_ledger).size.distance_to(root.get_visible_rect().size)<1.,"guild backdrop covers scene")
  check(bounds(station.guild_ledger.get_child(0)).get_center().distance_to(root.get_visible_rect().get_center())<1.,"guild centered even with excess height")
  key(KEY_I)
  check(station._tour_view<0,"cannot tour while guild is open")
  key(KEY_ESCAPE)
  await settle()
  check(not station.guild_ledger.visible and station.active,"guild Escape does not leave the shop")
 click(station.pick.iron)
 await create_timer(.95).timeout
 check(farm.smithy.draft(farm).get("id")=="iron" and farm.coins==500-station.Rules.STOCK.iron.cost,"card click debits once")
 for extent in [Vector2i(1440,900),Vector2i(900,600)]:
  root.size=extent
  await _still("work")
  _inside([station.bench_panel,station.tour_button,station.guild_button,station.exit_button,station.supply_toggle])
  check(station.work_strip.is_visible_in_tree() and station.work_title.text.contains(farm.smithy.title(farm.smithy.draft(farm))),"active title matches save")
  check(station.morph_progress.max_value==farm.smithy.next_morph(farm.smithy.draft(farm)),"progress uses active target")
  click(station.supply_toggle)
  await settle()
  _inside([station.supply_panel,station.bench_panel,station.supply_toggle])
  await _room()
  check(station.supply_toggle.button_pressed and station.supply_panel.visible,"restores supply view")
  click(station.supply_toggle)
  key(KEY_I)
  await settle()
  check(station._tour_view==0,"I enters tour")
  click(station.room_strip.find_child("ForgeRoomBack",true,false))
  await settle()
  check(station._tour_view<0 and station.work_strip.visible and not station.supply_panel.visible,"back button keeps work")
 key(KEY_ESCAPE)
 await settle()
 check(not station.active and not station.room_strip.visible,"workbench escapes to farm")
 print("FORGE_UI ",checks-failures,"/",checks," failures=",failures)
 quit(1 if failures else 0)
