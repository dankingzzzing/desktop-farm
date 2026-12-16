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
 print("F4 GUIDE ",checks-failed,"/",checks)
 quit(0 if failed==0 else 1)
