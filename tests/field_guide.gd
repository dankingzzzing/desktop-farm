extends SceneTree

var farm: Node
var game: Node3D
var ui: Node
var checks:=0
var failed:=0

func _initialize() -> void:
 create_timer(90.).timeout.connect(func():quit(91))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  push_error(label)
  failed+=1

func settle() -> void:
 for i in 4:await process_frame

func press(code: Key) -> void:
 var e:=InputEventKey.new()
 e.keycode=code
 for down in [true,false]:
  e.pressed=down
  root.push_input(e,true)

func click(target: Control,part:=Vector2(.5,.5)) -> void:
 var point:=target.get_global_transform_with_canvas()*(target.size*part)
 var motion:=InputEventMouseMotion.new()
 motion.position=point
 root.push_input(motion,true)
 var mouse:=InputEventMouseButton.new()
 mouse.position=point
 mouse.button_index=MOUSE_BUTTON_LEFT
 for down in [true,false]:
  mouse.pressed=down
  root.push_input(mouse,true)

func bounds(node: Control) -> Rect2:
 return node.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,node.size)

func detail() -> String:
 var words: Array[String]=[]
 for label in ui.book_detail.find_children("*","Label",true,false):words.append(label.text)
 return " ".join(words)

func capture(label: String) -> void:
 await settle()
 var panel:=bounds(ui.book_panel)
 check(root.get_visible_rect().grow(1).encloses(panel),"book outside viewport: "+label)
 if ui._book_frame.is_visible_in_tree():
  check(panel.encloses(bounds(ui._book_frame)) and not bounds(ui.book_grid).intersects(bounds(ui._book_frame)),"index and detail fit: "+label)
 print("F4 GUIDE ",label," ",root.size," book ",panel)
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(farm.save_dir.path_join(label+".png"))==OK,"native capture "+label)

func pages() -> void:
 for key in ui._book_cards:
  var button: Button=ui._book_cards[key].button
  check(button.is_visible_in_tree() and bounds(ui.book_panel).encloses(bounds(button)),"button inside panel "+key)
  click(button,Vector2(.5,.28))
  await process_frame
  await process_frame
  check(ui.book_key==key and button.button_pressed and button.has_focus(),"whole illustration selects and focuses "+key)
  var page:=bounds(ui._book_frame).grow(2.)
  for child in ui.book_detail.get_children():
   check(page.encloses(bounds(child)),"detail overflow "+key+" "+child.name)
  if ui.book_tab=="crops":
   var lock: String=farm.crop_lock_reason(key)
   var cost: int=farm.cultivation.seed_cost(key)
   var mode: int=farm.cultivation.seed_mode(key,farm.planting_mode)
   check((lock.is_empty() or lock in detail()) and ("%s · 每畦 %d 颗"%[farm.cultivation.MODES[mode].name,cost]) in detail(),"real unlock and seed cost "+key)
  elif key=="goata":check("野生" in detail() and "领养或采奶" in detail(),"wild goat is not a production animal")
  elif farm.habitat_capacity(key)>0:
   check(("已住 %d / %d"%[farm.habitat_count(key),farm.habitat_capacity(key)]) in detail(),"live housing "+key)

func field_screen(panel: Control,label: String) -> void:
 await create_timer(.27).timeout
 await settle()
 var area:=bounds(panel)
 check(panel.is_visible_in_tree() and root.get_visible_rect().grow(1).encloses(area),"field panel onscreen: "+label)
 var buttons: Array[Control]=[]
 for button in panel.find_children("*","Button",true,false):
  if not button.is_visible_in_tree():continue
  var rect:=bounds(button)
  if ui.field_scroll.is_ancestor_of(button) and not bounds(ui.field_scroll).encloses(rect):continue
  check(area.grow(1).encloses(rect),"panel contains "+button.name)
  for other in buttons:check(not bounds(other).intersects(rect),"overlap "+other.name+" and "+button.name)
  buttons.append(button)
 print("FIELD ",label," ",root.size," ",area)
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(farm.save_dir.path_join(label+".png"))==OK,"native capture "+label)

func field_route() -> void:
 if DisplayServer.get_name()!="headless":root.size=Vector2i(900,600)
 press(KEY_F3)
 await settle()
 var plant: Button=game.hud.care_dock.find_child("Plant",true,false)
 check(game._view_mode==2 and plant.is_visible_in_tree(),"F3 is a view; the sowing tool opens management")
 click(plant)
 await field_screen(ui.field_panel,"field-map")
 check(ui.field_tabs[0].has_focus() and ui.field_tabs[0].button_pressed,"section focus")
 check(bounds(ui.field_scroll).encloses(bounds(ui.field_plots[5])),"all six plots visible")
 click(ui.field_tabs[2])
 await settle()
 check(ui.field_actions.story.is_visible_in_tree() and not ui.field_open_content.visible,"locked expansion opens the chapter link")
 click(ui.field_tabs[0])
 await settle()
 click(ui.field_plots[2])
 await field_screen(ui.plot_panel,"field-plant")
 check(ui._seed_shelf.visible and not ui._gauges.visible and ui.seed_cards.pumpkin.has_focus(),"empty plot starts on the planned seed")
 for key in ui.seed_cards:
  check(bounds(ui.plot_panel).encloses(bounds(ui.seed_cards[key])),"seed in view "+key)
 press(KEY_RIGHT)
 press(KEY_ENTER)
 await settle()
 check(farm.selected_crop=="wheat" and ui.seed_cards.wheat.button_pressed,"keyboard selects the next seed")
 click(ui.seed_cards.moonpumpkin,Vector2(.5,.86))
 await settle()
 check(ui.actions.plant.disabled and ui.actions.all.disabled and farm.crop_lock_reason("moonpumpkin") in ui._plant_note.text,"locked crop explains both disabled actions")
 click(ui.seed_cards.carrot,Vector2(.5,.86))
 click(ui.modes.get_child(1))
 await settle()
 var seeds: int=farm.seeds
 var cost: int=farm.cultivation.seed_cost("carrot")
 check(farm.selected_crop=="carrot" and farm.planting_mode==1 and not ui.actions.plant.disabled,"crop caption picks the card; quality mode still available")
 click(ui.actions.plant)
 await settle()
 check(farm.plots[2].crop=="carrot" and farm.seeds==seeds-cost,"plant once with real seed cost")
 check("胡萝卜" in ui._plot_tip.text and not game.hud.toast.visible,"plant feedback inline")
 check(not ui._seed_shelf.is_visible_in_tree() and ui._gauges.is_visible_in_tree() and not ui.modes.visible,"growing without disabled seed grid")
 await field_screen(ui.plot_panel,"field-growth")
 click(ui._plot_return)
 await settle()
 check(ui.field_panel.visible and ui.field_index==0 and "胡萝卜" in ui.field_plots[2].text,"return to live field section")
 if DisplayServer.get_name()!="headless":root.size=Vector2i(1440,900)
 await field_screen(ui.field_panel,"field-map-wide")
 click(ui.field_plots[0])
 await settle()
 check(ui.actions.harvest.has_focus() and not ui.actions.harvest.disabled,"ripe plot focuses the available harvest")
 press(KEY_ENTER)
 await field_screen(ui.plot_panel,"field-sow-wide")
 check(farm.plots[0].crop=="" and ui._seed_shelf.is_visible_in_tree() and ui.seed_cards.carrot.has_focus(),"harvest returns to planting with focus")
 check("仓库" in ui._plot_tip.text and not game.hud.toast.visible,"harvest does not cover planting actions")
 press(KEY_ESCAPE)
 check(not game.hud.modal_open() and root.gui_get_focus_owner()==null,"Esc closes field and releases focus")

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Use a fresh isolated --test --save-dir=<absolute folder>.")
  quit(2)
  return
 print("GUI_PID ",OS.get_process_id())
 check(change_scene_to_file("res://scenes/main.tscn")==OK,"game scene")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 ui=game.hud.field_ui
 if DisplayServer.get_name()!="headless":
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(900,600)
 await settle()
 farm.paused=true
 var original: String=farm.selected_crop
 var money: int=farm.coins
 var plots: Array=farm.plots.duplicate(true)
 var records: Dictionary=farm.discovered_crops.duplicate(true)
 press(KEY_F4)
 await capture("guide-animals")
 check(ui._book_tabs.animals.has_focus() and ui.book_grid.get_child_count()==farm.CATALOG.size(),"F4 starts on animal tab")
 press(KEY_DOWN)
 check(ui._book_filters[0].has_focus(),"down reaches first filter")
 press(KEY_DOWN)
 press(KEY_RIGHT)
 press(KEY_ENTER)
 check(ui.book_key=="sheep" and ui._book_cards.sheep.button.has_focus(),"keyboard can inspect a card")
 await pages()
 click(ui._book_filters[1])
 await settle()
 for key in ui._book_cards:
  var owned: bool=farm.animals.any(func(a):return a.type==key)
  check(ui._book_cards[key].button.visible==owned,"only resident animals "+key)
 click(ui._book_filters[2])
 await settle()
 check(not ui._book_cards.goata.button.visible,"wild goat cannot leave unreachable missing record")
 click(ui._book_tabs.crops)
 await settle()
 check(ui.book_tab=="crops" and ui.book_key==original,"switch opens currently planned crop")
 farm.planting_mode=2
 farm.seeds=2
 farm.changed.emit()
 await pages()
 var atlas=game.hud.Cartoon
 var old:={"ember_pepper":"tomato","dew_mint":"leaf","wind_bell":"fantasy_seed"}
 for key in old:
  var art: Texture2D=atlas.texture(key)
  check(art!=atlas.texture(old[key]) and art==atlas.texture(key) and art.get_image().get_used_rect().size.x>90,"distinct cached plate "+key)
 await capture("guide-locked")
 click(ui._book_filters[1])
 await settle()
 for key in farm.CROP_DATA:
  var stocked: bool=farm.crop_lock_reason(key).is_empty() and farm.seeds>=farm.cultivation.seed_cost(key)
  check(ui._book_cards[key].button.visible==stocked,"ready filter "+key)
 check(not ui._book_cards.pumpkin.button.visible and ui._book_cards.carrot.button.visible,"giant crop cost and normal mode fallback")
 farm.seeds=0
 farm.changed.emit()
 await settle()
 check(ui._book_empty.is_visible_in_tree() and not ui._book_frame.is_visible_in_tree() and "小商店" in ui._book_missing.text,"seed shortage gives a way back")
 click(ui._book_empty.get_child(-1))
 await settle()
 check(ui._book_filters[0].button_pressed and ui.book_grid.is_visible_in_tree(),"reset filter")
 farm.seeds=18
 farm.changed.emit()
 await settle()
 click(ui._book_cards.pumpkin.button,Vector2(.1,.5))
 await settle()
 click(ui._book_select)
 await settle()
 check(farm.selected_crop=="pumpkin" and "南瓜" in ui._book_summary.text and ui._book_select.has_focus(),"next crop updates without losing keyboard focus")
 var button: Button=ui._book_select
 check(button.get_theme_color("font_focus_color")==game.hud.INK,"visible focus text")
 farm.changed.emit()
 check(button==ui._book_select,"unrelated farm tick keeps focus and controls")
 check(farm.coins==money and farm.seeds==18 and farm.planting_mode==2 and farm.plots==plots and farm.discovered_crops==records,"inspection and planning consume nothing")
 await capture("guide-crops-small")
 if DisplayServer.get_name()!="headless":root.size=Vector2i(1440,900)
 await capture("guide-crops")
 click(ui._sketch_tab)
 await settle()
 check(ui._sketches.is_visible_in_tree() and not ui.book_grid.is_visible_in_tree(),"sketchbook retained")
 click(ui._book_tabs.animals)
 await settle()
 check(not ui._sketches.is_visible_in_tree() and ui.book_grid.is_visible_in_tree(),"return to animals")
 click(ui._book_tabs.animals.get_parent().get_child(1))
 check(game.hud.actions.guide.visible and not ui.book_panel.visible,"coat guide retained")
 press(KEY_ESCAPE)
 press(KEY_F4)
 press(KEY_ESCAPE)
 check(not game.hud.modal_open() and root.gui_get_focus_owner()==null,"Esc releases guide focus")
 await field_route()
 await sowing_route()
 print("F4 GUIDE ",checks-failed,"/",checks)
 quit(0 if failed==0 else 1)

func sowing_route() -> void:
 farm.paused=false
 farm.construction.data().levels.fields=2
 farm.seeds=30
 for index in 12:farm.plots[index].crop=""
 var key: String=farm.selected_crop
 var mode: int=farm.planting_mode
 if DisplayServer.get_name()!="headless":root.size=Vector2i(900,600)
 ui.open_fields(0)
 await create_timer(.35).timeout
 var plan: RefCounted=ui.planner
 click(plan.toggle)
 await settle()
 check(plan.page.is_visible_in_tree() and ui.field_tabs[2].disabled,"open planner and protect locked zones")
 click(plan.crops.pumpkin)
 click(plan.modes[2])
 click(plan.cards[0])
 click(plan.crops.wheat)
 click(plan.modes[1])
 click(plan.cards[1])
 await settle()
 check(plan.draft.size()==2 and farm.seeds==30 and farm.plots[0].crop=="","two crop draft without immediate sowing")
 click(plan.fill)
 await settle()
 check(plan.draft.size()==6 and plan.draft.get(0,{}).get("crop")=="pumpkin","fill preserves a hand-picked plot")
 click(ui.field_tabs[1])
 await settle()
 click(plan.crops.carrot)
 click(plan.modes[0])
 click(plan.cards[4])
 await settle()
 check(plan.draft.size()==7 and plan.draft.has(10),"draft crosses section boundary")
 farm.seeds=12
 farm.changed.emit()
 check(plan.apply.disabled and "还差 2 颗" in plan.balance.text,"live shortage and no partial order")
 farm.seeds=30
 farm.changed.emit()
 click(ui.field_tabs[0])
 await field_screen(ui.field_panel,"sowing-plan")
 check(bounds(ui.field_scroll).grow(1).encloses(bounds(plan.apply)),"commit visible without scrolling")
 click(plan.apply)
 await settle()
 check(not plan.page.visible and farm.seeds==16 and farm.plots[0].style==2 and farm.plots[1].style==1 and farm.plots[10].crop=="carrot","commit visible plan exactly once")
 check(farm.selected_crop==key and farm.planting_mode==mode and "补水" in ui.field_tabs[0].text,"preserve single plot preferences and flag water")
 click(plan.toggle)
 await settle()
 click(ui.field_tabs[1])
 await settle()
 click(plan.fill)
 check(not plan.draft.is_empty(),"start another batch")
 press(KEY_ESCAPE)
 check(plan.draft.is_empty() and farm.seeds==16 and farm.plots[6].crop=="","closing discards only unsown plans")
