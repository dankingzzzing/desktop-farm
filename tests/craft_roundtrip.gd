extends "res://tests/farm_immersion_integration.gd"

# 启动桌面农场.cmd --script res://tests/craft_roundtrip.gd -- --test --save-dir=<empty dir>
# Use the real ledger, world picking and keyboard dispatch. Only pantry fixtures,
# an order handoff and the stove's elapsed time are supplied by this test.
func _snapshot() -> Array:
 return [farm.inventory,farm.inventory_lots,farm.coins,farm.smithy.draft(farm),farm.kitchen_data,
  farm.recipe_book,farm.recipe_mastery,farm.cooking_trials].duplicate(true)

func _route(id: String) -> void:
 click(hud.management_toggle)
 await settle()
 var target: Control=hud.management.get_node(id)
 hud.management_scroll.ensure_control_visible(target)
 await settle()
 check(bounds(hud.management_scroll).grow(1.).encloses(bounds(target)),"visible ledger route "+id)
 click(target)
 await settle()

func _desktop_return(size: Vector2i) -> void:
 tap(KEY_F8)
 await settle(12)
 check(game.desktop_mode and root.transparent_bg and not hud.modal_open() and not hud.navigation_open(),"F8 returns to clean desktop")
 tap(KEY_F7)
 await settle(12)
 check(not game.desktop_mode and not root.transparent_bg and field.active and mobile_again() and camera.current,"F7 returns to walking")
 if DisplayServer.get_name()!="headless":check(root.size==size,"restored window "+str(size))

func _visit_forge() -> void:
 await _route("LocateForgeWorkshop")
 var station: CanvasLayer=game.forge_station
 var room: Node3D=game.world.forge_workshop
 var weather: bool=game.weather_fx.visible
 if not check(not field.active and room._roof.visible and camera.current,"ledger locates the closed workshop"):return
 for down in [true,false]:
  var press:=InputEventMouseButton.new()
  press.position=camera.unproject_position(room.to_global(Vector3(0.,1.1,.73)))
  press.pressed=down
  press.button_index=MOUSE_BUTTON_LEFT
  root.push_input(press,true)
 await settle()
 if not check(station.active and room.camera.current and not room._roof.visible and farm.paused and not hud.root.visible,"picked the real building; interior owns the camera"):return
 click(station.tour_button)
 await settle()
 if not check(station._tour_view==0 and station.room_strip.is_visible_in_tree(),"tour opens from workbench"):return
 click(station.room_tabs[2])
 await settle()
 tap(KEY_F8)
 tap(KEY_F7)
 tap(KEY_P)
 check(station._tour_view==2 and room.camera.current and not game.desktop_mode and not field.active and farm.paused,"room controls isolate farm shortcuts")
 tap(KEY_ESCAPE)
 await create_timer(.55).timeout
 check(station.active and station._tour_view==-1 and room.camera.current and room.camera.position.distance_to(room.CLOSE_VIEW)<.01,"first Escape restores bench")
 tap(KEY_ESCAPE)
 await settle()
 check(not station.active and room._roof.visible and camera.current and hud.dashboard.is_visible_in_tree() and not farm.paused and game.weather_fx.visible==weather,"second Escape restores panorama, roof, weather and dashboard")

func _heat_tomato(stove: Control) -> void:
 tap(KEY_A)
 var end:=Time.get_ticks_msec()+6000
 while stove._loading_food and Time.get_ticks_msec()<end:await process_frame
 if not check(stove.state.loaded and not stove._loading_food,"practice wok receives ingredients"):return
 stove.heating.value=80.
 for i in 40:stove.state.update(.08)
 stove.tools.update(stove.state)
 var tomato: int=stove.tools.ingredient_ids.find("tomato")
 var finish: Dictionary=stove.tools.finish_states(stove.state)
 if not check(tomato>=0 and finish.get("tomato",{}).get("heat",0.)>0.,"tomato develops heat in actual wok"):return
 var piece: Node3D=stove.tools.ingredients[tomato]
 check(piece.scale.y<piece.scale.x,"tomato softens at the stove")

func _visit_kitchen() -> void:
 await _route("OpenKitchen")
 var ui: Node=hud.kitchen_ui
 var steps: Control=ui.steps
 if not check(ui.panel.is_visible_in_tree() and not ui.practice,"ordinary kitchen accessible from walking"):return
 click(ui.practice_button)
 await settle()
 click(ui.panel.find_child("PracticeIdea_wok",true,false))
 await settle()
 click(ui.cook_button)
 await settle()
 tap(KEY_S)
 await settle()
 if not check(steps.visible and steps.practice and steps.sequence[steps.stage].kind=="stove","wok practice skips the board"):return
 var original: Dictionary=steps.ingredients.duplicate()
 var ticket: RefCounted=steps.ticket
 var stove: Control=steps.game
 await _heat_tomato(stove)
 click(steps.remix_button)
 await settle()
 if not check(steps.remix!=null and steps.remix.is_visible_in_tree(),"edit the hot pot"):return
 click(steps.remix.foods["egg"])
 click(steps.remix.cookware["griddle"])
 check(steps.remix.selected.has("egg") and steps.remix.method=="griddle","temporary edits visible")
 tap(KEY_F8)
 tap(KEY_F7)
 check(not game.desktop_mode and field.active and steps.remix!=null,"editing isolates desktop shortcuts")
 tap(KEY_ESCAPE)
 await settle()
 if not check(steps.visible and steps.remix==null and steps.ticket==ticket and steps.game==stove and steps.ingredients==original and steps.method=="wok" and stove.state.loaded,"Escape discards edits, not the hot meal"):return
 tap(KEY_M)
 await settle()
 if not check(steps.remix!=null and steps.remix.selected==original and steps.remix.method=="wok","reopening has no stale edits"):return
 tap(KEY_M)
 tap(KEY_ESCAPE)
 await settle()
 if not check(ui.panel.visible and not steps.visible and not farm.kitchen.manual_active(ticket) and not farm.paused,"leaving practice releases the stove"):return
 click(ui.service_button)
 await settle()
 ui.open_order_recipe("bread_pudding",1)
 await settle()
 click(ui.cook_button)
 await settle()
 if not check(steps.visible and not steps.practice and steps.sequence[steps.stage].kind=="stove","formal order starts after cancelled practice"):return
 var formal: RefCounted=steps.ticket
 tap(KEY_M)
 tap(KEY_F8)
 await settle()
 check(not steps.remix_button.is_visible_in_tree() and steps.remix==null and not game.desktop_mode and steps.ticket==formal and steps.visible,"no practice or desktop shortcut leaks into service")
 tap(KEY_ESCAPE)
 await settle()
 check(not farm.kitchen.manual_active(formal) and ui.panel.visible and not steps.visible,"Escape cancels the formal ticket before stock is spent")

func run() -> void:
 farm=root.get_node("Farm")
 var dir: String=farm.save_dir
 if not farm.test_mode or not dir.is_absolute_path() or not OS.get_cmdline_user_args().has("--save-dir="+dir) or not DirAccess.dir_exists_absolute(dir) or not DirAccess.get_files_at(dir).is_empty() or not DirAccess.get_directories_at(dir).is_empty():
  push_error("Use --test and a fresh absolute --save-dir.")
  quit(2)
  return
 root.mode=Window.MODE_WINDOWED
 farm.muted=true
 farm.construction.data().levels["kitchen"]=1
 for item in farm.kitchen.RECIPES.bread_pudding.ingredients:farm.lots.add(item,5,{"stars":3})
 # Restore once before opening either panel: the save reader populates missing
 # per-recipe mastery keys with zeros, even when a fresh farm has no recipes.
 if not check(farm.save_game() and farm.load_game(false,false),"fixture restored from the isolated save"):
  quit(4)
  return
 for item in farm.kitchen.RECIPES.bread_pudding.ingredients:check(farm.inventory[item]==5,"stocked "+item)
 if change_scene_to_file("res://scenes/main.tscn")!=OK:
  quit(3)
  return
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 hud=game.hud
 camera=game.world.camera
 field=game.field_control
 await settle()
 var before:=_snapshot()
 for size in [Vector2i(900,600),Vector2i(1440,900)]:
  root.size=size
  await settle(12)
  print("CRAFT_SIZE ",root.size)
  await _visit_forge()
  if failures:break
  await _desktop_return(size)
  await _visit_kitchen()
  if failures:break
  await _desktop_return(size)
  check(before==_snapshot(),"no net changes to stock, coins, workpiece or recipes")
 if not failures:
  check(farm.save_game() and farm.load_game(false,false),"round-trip isolated save without offline simulation")
  check(_snapshot()==before,"cancellations stay neutral on reload")
 game.queue_free()
 await settle(4)
 print("CRAFT_ROUNDTRIP ",checks-failures,"/",checks)
 quit(int(failures>0))
