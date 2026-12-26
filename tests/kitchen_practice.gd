extends SceneTree

# --script res://tests/kitchen_practice.gd -- --test --save-dir=<empty directory> [--kitchen-review]
const Methods:=preload("res://scripts/cooking_methods.gd")
var farm: Node
var hud: CanvasLayer
var ui: Node
var steps: Control
var checks:=0
var failed:=0
var review:=false

func _initialize() -> void:
 print("KITCHEN_PRACTICE_PID ",OS.get_process_id())
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  push_error(label)
  failed+=1

func settle(n:=6) -> void:
 for i in n:await process_frame

func rect(c: Control) -> Rect2:
 var transform:=c.get_global_transform_with_canvas()
 return Rect2(transform*Vector2.ZERO,transform*c.size-transform*Vector2.ZERO)

func click(c: Control) -> void:
 check(c.is_visible_in_tree(),"visible target "+str(c.name))
 var p:=rect(c).get_center()
 for down in [true,false]:
  var e:=InputEventMouseButton.new()
  e.position=p
  e.pressed=down
  e.button_index=MOUSE_BUTTON_LEFT
  root.push_input(e,true)

func key(code: Key) -> void:
 for down in [true,false]:
  var e:=InputEventKey.new()
  e.keycode=code
  e.physical_keycode=code
  e.pressed=down
  root.push_input(e,true)

func photo(label: String) -> void:
 if not review:return
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(farm.save_dir.path_join(label+".png"))==OK,"photo "+label)

func snapshot() -> Array:
 return [farm.inventory,farm.inventory_lots,farm.kitchen_data,farm.progress_data.get("xp",0),farm.recipe_book,farm.recipe_mastery,farm.cooking_trials,farm.tasks,farm.coins].duplicate(true)

func wait_stove() -> void:
 var end:=Time.get_ticks_msec()+6000
 while Time.get_ticks_msec()<end:
  if not steps.game._loading_food and not steps.game._pouring() and not steps.game.tools.is_moving():return
  await process_frame
 check(false,"stove did not settle")

func check_layout(label: String) -> void:
 check(rect(hud.root).grow(1.).encloses(rect(ui.panel)),label+" fits")
 check(ui.panel.size.x<=1085. and ui.panel.size.y<=731.,label+" stable "+str(ui.panel.size))
 check(not rect(ui.service_button).intersects(rect(ui.practice_button)),label+" separate modes")
 check(rect(ui.panel).encloses(rect(ui.cook_button)),label+" start reachable")
 check(rect(ui.panel).encloses(rect(ui.result_text)),label+" review reachable")
 print("KITCHEN_LAYOUT ",root.size," ",label," ",ui.panel.size)

func practice_lesson() -> void:
 var before:=snapshot()
 click(ui.practice_button)
 await settle()
 check(ui.practice and ui.practice_button.button_pressed and not ui.service_button.button_pressed,"practice selected")
 check(not ui.quality_toggle.visible and not ui.batch_row.visible,"practice hides real stock controls")
 for spec in ui.LESSONS:
  click(ui.panel.find_child("PracticeIdea_"+spec.tool,true,false))
  await settle()
  check(ui.method==spec.tool and ui.selected==spec.items,"replace practice stack "+spec.tool)
  check_layout(spec.title)
  if spec.tool=="wok":await photo("practice-wok")
 click(ui.clear_pot)
 await settle()
 click(ui.rack.labels["mix"])
 await settle()
 click(ui.panel.find_child("AddIngredient_carrot",true,false))
 await settle()
 check(ui.selected=={"carrot":1} and not ui.cook_button.disabled,"one ingredient with empty pantry")
 check_layout("single")
 await photo("practice")
 click(ui.cook_button)
 await settle()
 check(steps.visible and steps.practice and steps.skip_button.visible,"practice starts on cutting board")
 if not steps.visible:return
 var ticket: RefCounted=steps.ticket
 var marks:={"done":100,"flavor":100,"handling":100,"plate":100}
 check(not farm.kitchen.submit_manual_score(farm,ticket,100).accepted,"no mastery via score")
 check(not farm.kitchen.submit_manual_result(farm,ticket,marks).accepted,"no dishes via player ticket")
 check(farm.kitchen.begin_practice(farm,{"corn":2},"pot")==null,"exclusive stove")
 key(KEY_P)
 key(KEY_S)
 check(farm.paused and steps.stage==0 and steps.sequence[0].kind=="prep","paused skip ignored")
 key(KEY_P)
 click(steps.skip_button)
 await settle()
 check(steps.sequence.size()==2 and not steps.marks.has("prep"),"optional board leaves no points")
 key(KEY_T)
 check(steps.game.view_note.text.contains("尝味") and not rect(steps.game.taste_button).intersects(rect(steps.game.view_note)),"tasting display")
 await photo("stove")
 key(KEY_A)
 await wait_stove()
 key(KEY_ENTER)
 await settle()
 check(steps.waiting and steps.marks.get("done")==0,"first try undercooked")
 key(KEY_R)
 await settle()
 check(not steps.waiting and steps.marks.is_empty() and not steps.game.state.loaded,"stove restarted clean")
 check(steps.ticket==ticket,"same session")
 key(KEY_A)
 await wait_stove()
 for i in 5:
  steps.game.state.update(.51)
  key(KEY_SPACE)
  await wait_stove()
 key(KEY_ENTER)
 check(steps.marks.get("done")==100,"second try mixed")
 key(KEY_ENTER)
 await settle()
 key(KEY_SPACE)
 key(KEY_SPACE)
 key(KEY_ENTER)
 await create_timer(1.05).timeout
 check(steps.waiting and steps.marks.get("plate")==100 and steps.reheat_button.visible,"served")
 check(rect(steps).grow(1.).encloses(rect(steps.card)),"review fits")
 check(steps.result_label.text.contains("不入仓") and not steps.result_label.text.contains("大杂烩"),"no failed-recipe penalty")
 await create_timer(.34).timeout
 await photo("review")
 key(KEY_R)
 await settle()
 check(not steps.marks.has("plate") and steps.marks.get("done")==100 and steps.game.landed.is_empty(),"retry plating only")
 key(KEY_SPACE)
 key(KEY_SPACE)
 key(KEY_ENTER)
 await create_timer(1.05).timeout
 key(KEY_H)
 await settle()
 check(steps.sequence[steps.stage].kind=="stove" and steps.marks.is_empty(),"return from plated dish to stove")
 key(KEY_A)
 await wait_stove()
 key(KEY_ENTER)
 key(KEY_ENTER)
 await settle()
 key(KEY_SPACE)
 key(KEY_SPACE)
 key(KEY_ENTER)
 await create_timer(1.05).timeout
 key(KEY_ENTER)
 await settle()
 check(not steps.visible and not farm.kitchen.manual_active(ticket),"practice closed")
 check(ui.selected=={"carrot":1} and ui.result_text.text.contains("上次练习"),"practice keeps recipe and review")
 check(snapshot()==before,"practice economy untouched")
 click(ui.service_button)
 await settle()
 check(not ui.practice and ui.cook_button.disabled,"return to stock rules")
 click(ui.practice_button)
 ui.adjust("carrot",8)
 for item in ["moonpumpkin","bread_tree","milk_tea_tree","chicken_meat","duck_egg","flour"]:ui.adjust(item,9)
 await settle()
 check(ui.selected.size()==6 and not ui.selected.has("flour"),"six ingredient cap")
 check_layout("full")
 await photo("practice-full")
 click(ui.service_button)
 await settle()
 check(ui.cook_button.disabled and ui.pot_hint.text.contains("还缺"),"stock shortage restored")
 check_layout("missing")
 ui.selected.clear()
 ui.refresh(true)

func remix_lesson() -> void:
 var before:=snapshot()
 ui._set_practice(true)
 ui.selected={"tomato":1}
 ui.method="wok"
 ui.refresh(true)
 await settle()
 click(ui.cook_button)
 await settle()
 key(KEY_SPACE)
 await create_timer(.40).timeout
 key(KEY_ENTER)
 key(KEY_ENTER)
 await settle()
 if not steps.visible or not steps.remix_button.is_visible_in_tree():
  check(false,"remix entry on practice stove")
  return
 var ticket: RefCounted=steps.ticket
 var old_cuts: Dictionary=steps.cuts_for_plate.duplicate(true)
 var prep: int=steps.marks.get("prep",-1)
 check(prep==70 and old_cuts.has("tomato"),"practice knife work")
 key(KEY_L)
 check(steps.game._speed()==.5 and steps.slow_practice,"practice half speed")
 check(not rect(steps.game.speed_button).intersects(rect(steps.game.taste_button)) and not rect(steps.game.speed_button).intersects(rect(steps.game.view_note)),"separate practice controls")
 key(KEY_P)
 key(KEY_L)
 check(steps.game._speed()==.5,"pause locks speed")
 key(KEY_M)
 check(steps.remix==null and farm.paused,"no hidden menu while paused")
 key(KEY_P)
 for i in 13:key(KEY_RIGHT)
 check(is_equal_approx(steps.game.state.power,.65),"medium-high wok heat")
 key(KEY_A)
 key(KEY_M)
 check(steps.remix==null and steps.game._loading_food,"no edits during transfer")
 await wait_stove()
 key(KEY_1)
 await wait_stove()
 var state: RefCounted=steps.game.state
 # Window focus legitimately stops the stove. Advance real heat rules in
 # fixed ticks so headless or background runs also test a hot wok.
 for tick in 90:state.update(.02)
 steps.game.tools.update(state,.02)
 check(state.cooked.x>0.,"first portion has cooked before remix")
 await photo("slow-stove")
 click(steps.game.speed_button)
 check(steps.game._speed()==1.,"resume normal speed with mouse")
 var tomato: Node3D=steps.game.tools.ingredients[0]
 var entry: Vector2=steps.game.tools.entered_at[0]
 check(state.loaded and state.doses.salt==1,"prior seasoning")
 click(steps.remix_button)
 await settle()
 if steps.remix==null:
  check(false,"open remix")
  return
 var hold: float=state.clock
 check(steps.remix.confirm.disabled and steps.remix.foods.tomato.disabled,"fixed ingredients and no-op")
 check(steps.remix.foods.size()==23 and steps.remix.cookware.size()==10,"all cooking options")
 check(rect(steps).grow(1.).encloses(rect(steps.card)),"remix fits")
 for b in steps.remix.foods.values()+steps.remix.cookware.values():
  check(rect(steps.card).encloses(rect(b)),"all palette buttons fit "+str(b.name))
 click(steps.remix.foods.egg)
 click(steps.remix.cookware.oven)
 await settle()
 key(KEY_SPACE)
 key(KEY_A)
 key(KEY_1)
 check(steps.remix.note.text.contains("清空") and state.clock==hold and state.doses.salt==1,"switch warning, real pause")
 key(KEY_ESCAPE)
 await settle()
 check(steps.remix==null and steps.game.state==state and steps.method=="wok" and steps.ingredients=={"tomato":1},"discard draft")
 key(KEY_M)
 await settle()
 for id in ["egg","cabbage","corn","beef","carrot"]:click(steps.remix.foods[id])
 check(steps.remix.foods.fish.disabled and steps.remix.selected.size()==6,"limit sixth ingredient")
 click(steps.remix.reset)
 check(steps.remix.selected=={"tomato":1} and steps.remix.confirm.disabled,"undo all additions")
 for id in ["egg","cabbage","corn"]:click(steps.remix.foods[id])
 await settle()
 await photo("remix")
 var retained: Vector2=state.cooked
 var temperature: float=state.temperature
 click(steps.remix.confirm)
 check(steps.remix==null and state==steps.game.state and state.cooked==retained and state.temperature==temperature,"preserve cooking simulation")
 await settle()
 var tools: RefCounted=steps.game.tools
 check(tools.ingredients.size()==4 and tools.installed.size()==1 and tools.ingredients[0]==tomato,"old portion survives tray reflow")
 check(tools.entered_at[0]==entry and state.doses.salt==1 and state.target_spices.vinegar==1,"timing, doses and new seasoning")
 check(steps.game.plate_button.disabled and not steps.game.load_button.disabled,"additions must actually enter pan")
 key(KEY_ENTER)
 check(not steps.waiting,"no serving unseated food")
 key(KEY_A)
 await wait_stove()
 check(tools.installed.size()==4 and tools.egg_results().has("egg"),"A loads only new portions")
 check(tools.entered_at[0]==entry and tools.entered_at[1].x>entry.x,"late addition has its own cooking start")
 key(KEY_M)
 await settle()
 click(steps.remix.cookware.oven)
 key(KEY_ENTER)
 await settle()
 check(steps.game.state!=state and not steps.game.state.loaded and steps.game.state.doses.salt==0 and steps.game.state.cooked==Vector2.ZERO,"switch resets stove")
 check(steps.method=="oven" and steps.game.tools.profile=="oven" and ui.method=="oven","new cookware")
 check(steps.marks=={"prep":prep} and steps.cuts_for_plate==old_cuts,"keep knife work on switch")
 check(steps.ticket==ticket and farm.kitchen.manual_active(ticket) and ui.selected==steps.ingredients,"one session retains revised selection")
 check(not farm.kitchen.submit_manual_score(farm,ticket,100).accepted,"no reward on revised practice")
 check(not farm.kitchen.submit_manual_result(farm,ticket,{"done":100,"flavor":100,"handling":100,"plate":100}).accepted,"no revised dish claim")
 key(KEY_A)
 await wait_stove()
 key(KEY_ENTER)
 key(KEY_ENTER)
 await settle()
 check(steps.sequence[steps.stage].kind=="plate" and steps.game.items.has("cabbage") and steps.game.cooked_eggs.has("egg") and steps.game.visual_finish.has("corn"),"revised ingredients reach plating")
 key(KEY_ESCAPE)
 await settle()
 check(not steps.visible and not farm.kitchen.manual_active(ticket) and snapshot()==before,"no practice ledger changes")
 click(ui.cook_button)
 await settle()
 key(KEY_S)
 await settle()
 key(KEY_M)
 await settle()
 check(steps.remix!=null and steps.ticket!=ticket,"reopen a new practice lock")
 farm.kitchen.cancel_manual(steps.ticket)
 await settle()
 check(not steps.visible and steps.remix==null and snapshot()==before,"expired draft released")
 ui.selected.clear()
 ui._set_practice(false)

func real_retry() -> void:
 ui.open_order_recipe("mortar_jam",2)
 await settle()
 var economy:=snapshot()
 click(ui.cook_button)
 await settle()
 check(steps.supper!=null and steps.visible and not steps.practice,"order opens the new scored round")
 key(KEY_ESCAPE)
 await settle()
 check(not steps.visible and snapshot()==economy,"new order cancellation preserves ingredients")
 # Exercise the legacy step controller directly to retain its retry coverage.
 check(steps.begin_experiment(ui.selected,ui.batch,ui.method),"old step controller still starts")
 await settle()
 if not steps.visible:
  check(false,"real two-portion start")
  return
 check(not steps.practice and not steps.skip_button.visible,"real recipe cannot skip cut")
 key(KEY_S)
 check(steps.sequence[steps.stage].kind=="prep","S ignored in service")
 key(KEY_SPACE)
 await create_timer(.4).timeout
 key(KEY_ENTER)
 check(steps.waiting and steps.marks.get("prep")==70,"real cut score")
 key(KEY_R)
 await settle()
 check(not steps.waiting and steps.game.count==0 and steps.cuts_for_plate.is_empty(),"restart cut")
 key(KEY_SPACE)
 await create_timer(.4).timeout
 key(KEY_ENTER)
 key(KEY_ENTER)
 await settle()
 var old_cuts: Dictionary=steps.cuts_for_plate.duplicate()
 key(KEY_M)
 check(not steps.remix_button.is_visible_in_tree() and steps.remix==null,"no remix in service")
 check(not farm.kitchen.revise_practice(steps.ticket,steps.ingredients,"pot"),"service ticket cannot switch tools")
 key(KEY_A)
 await wait_stove()
 key(KEY_ENTER)
 await settle()
 click(steps.retry_button)
 await settle()
 check(steps.marks=={"prep":70} and steps.cuts_for_plate==old_cuts,"real stove retry keeps cuts")
 key(KEY_ESCAPE)
 check(not steps.visible and snapshot()==economy,"real cancel after retry keeps stock")
 key(KEY_ESCAPE)

func test_tickets() -> void:
 var economy:=snapshot()
 var good:={"done":100,"flavor":100,"handling":100,"plate":100}
 for bad in [{},{"salt":1},{"tomato":-1},{"milk":10},{"milk":1.5},{"milk":NAN},{"milk":"2"},{"milk":1,"carrot":1,"fish":1,"egg":1,"tomato":1,"corn":1,"wheat":1}]:
  check(farm.kitchen.begin_practice(farm,bad,"pan")==null,"invalid selection "+str(bad))
 check(farm.kitchen.begin_practice(farm,{"egg":1},"unknown")==null,"invalid method")
 for method in Methods.ORDER:
  for item in farm.kitchen.INGREDIENTS:
   var ticket: RefCounted=farm.kitchen.begin_practice(farm,{item:9},method)
   check(ticket!=null,"practice "+method+" "+item)
   farm.kitchen.cancel_manual(ticket)
 var recipe: Dictionary=farm.kitchen.RECIPES["mortar_jam"].ingredients
 var session: RefCounted=farm.kitchen.begin_practice(farm,recipe,"mortar")
 check(session!=null and not farm.kitchen.submit_manual_result(farm,session,good).accepted,"known ingredients also blocked")
 for invalid in [{"honey":1},{"honey":1,"strawberry":1},{"honey":1,"strawberry":2,"corn":2},{"honey":1,"strawberry":2,"salt":1},{"honey":1,"strawberry":2,"corn":1,"beef":1,"fish":1,"milk":1,"egg":1}]:
  check(not farm.kitchen.revise_practice(session,invalid,"mix"),"reject illegal remix "+str(invalid))
 check(not farm.kitchen.revise_practice(session,recipe,"bad"),"reject unknown cookware")
 check(not farm.kitchen.revise_practice(session,recipe,"mortar"),"reject unchanged ticket")
 farm.kitchen.cancel_manual(session)
 check(not farm.kitchen.revise_practice(session,recipe,"wok"),"expired ticket cannot edit")
 check(snapshot()==economy,"no practice side effects")
 for item in recipe:farm.lots.add(item,30,{"stars":5})
 await real_retry()
 check(farm.kitchen.begin_experiment(farm,recipe,11,"mortar")==null,"reject eleven portions")
 check(farm.kitchen.begin_experiment(farm,{"tomato":1},1,"mix")==null,"service still requires a valid selection")
 var shortage: RefCounted=farm.kitchen.begin_experiment(farm,recipe,10,"mortar")
 farm.lots.take("honey",22)
 var before:=snapshot()
 check(not farm.kitchen.submit_manual_result(farm,shortage,good).accepted and snapshot()==before,"change in stock aborts whole claim")
 farm.lots.add("honey",22,{"stars":5})
 var real: RefCounted=farm.kitchen.begin_experiment(farm,recipe,10,"mortar")
 check(real!=null and not farm.kitchen.submit_manual_result(farm,session,good).accepted,"stale ticket cannot settle real order")
 check(not farm.kitchen.revise_practice(real,recipe,"mix") and not farm.kitchen.revise_practice(session,recipe,"mix"),"no practice edits in a real batch")
 check(farm.kitchen.submit_manual_result(farm,real,good).accepted,"ordinary high batch works")
 check(not farm.kitchen.submit_manual_result(farm,real,good).accepted,"no duplicate")
 check(farm.inventory["strawberry"]==10 and farm.inventory["honey"]==20 and farm.kitchen_data.amount==10,"high batch exact stock debit")
 check(farm.kitchen.begin_practice(farm,{"egg":1},"wok")==null,"cannot steal occupied station")
 check(farm.kitchen_data.stars==5 and farm.kitchen_data.mastery_reward==45,"ordinary quality and mastery")
 var old_xp: int=farm.progress_data.get("xp",0)
 var save_dir: String=farm.save_dir
 farm.save_dir=save_dir.path_join("missing/path")
 farm.kitchen.tick(farm,500.)
 farm.save_dir=save_dir
 ui.open()
 ui._page(0)
 check(ui.wait_time.text.contains("重试入仓") and ui.progress.value==1. and ui.status.text.contains("等待保存"),"pending save visible")
 check(farm.inventory.get("mortar_jam",0)==0 and farm.progress_data.xp==old_xp,"pending save has no rewards")
 farm.kitchen.tick(farm,500.)
 farm.kitchen.tick(farm,500.)
 check(farm.kitchen_data.is_empty() and farm.inventory.get("mortar_jam",0)==10,"one batch settles once")
 check(farm.kitchen.mastery(farm,"mortar_jam")==45 and farm.progress_data.get("xp",0)==old_xp+30,"award applies once")

func test_stock_book() -> void:
 var before:=snapshot()
 await settle(3)
 var discovery: Control=current_scene.recipe_discovery
 check(discovery.visible,"first dish discovery")
 var previous: Dictionary=ui.selected.duplicate()
 click(discovery.card)
 await settle()
 check(not discovery.visible and ui.selected==previous and not steps.visible,"dismiss discovery without action beneath card")
 click(ui.book_tab)
 await settle()
 click(ui.book_filters[3])
 await settle()
 check(ui.book_key=="mortar_jam" and ui._portions("mortar_jam")==5,"only known recipes and limiting stock")
 check(ui.cookbook.get_child_count()==1 and ui.cookbook.get_child(0).text.contains("×5"),"available portions on card")
 var maximum: Button=ui.book_detail.find_child("BookBatchMax",true,false)
 if not maximum:
  check(false,"max batch button")
  return
 click(maximum)
 await settle()
 check(ui.batch==5 and snapshot()==before,"max button only changes batch")
 check(not ui.book_detail.find_child("ManualCook_mortar_jam",true,false).disabled,"full batch usable")
 check(rect(ui.panel).encloses(rect(ui.book_filters[3])) and rect(ui.panel).encloses(rect(ui.book_detail)),"stock book fits")
 await photo("stock-book")
 farm.lots.take("strawberry",10)
 ui.refresh(true)
 await settle()
 check(ui.book_key.is_empty() and ui.cookbook.get_child_count()==0 and not ui.book_detail.find_child("BookBatchMax",true,false),"out of stock clears stale button")
 click(ui.book_filters[1])
 await settle()
 var no_stock:=snapshot()
 click(ui.book_detail.find_child("PracticeRecipe_mortar_jam",true,false))
 await settle()
 check(steps.visible and steps.practice and steps.method=="mortar" and steps.amount==1,"practice recipe without stock")
 check(steps.heading.text.contains(farm.PRODUCTS.mortar_jam.name),"show recipe name during rehearsal")
 key(KEY_ESCAPE)
 await settle()
 check(not steps.visible and ui.practice and snapshot()==no_stock,"recipe lesson cancel without effects")
 click(ui.book_tab)
 await settle()
 click(ui.book_filters[3])
 await settle()
 farm.lots.add("strawberry",60)
 ui.refresh(true)
 await settle()
 check(ui._portions("mortar_jam")==10 and ui.cookbook.get_child_count()==1,"stock replenishment capped at 10")
 for item in farm.kitchen.INGREDIENTS:farm.lots.add(item,10)
 for id in farm.kitchen.RECIPES:farm.recipe_book[id]={"day":farm.day,"best_stars":5}
 ui.book_key="veg_soup"
 ui.refresh(true)
 await settle()
 check(ui.cookbook.get_child_count()==farm.kitchen.RECIPES.size(),"all recorded and stocked")
 check(ui.book_detail.find_child("TryAccent_corn",true,false)!=null and rect(ui.panel).encloses(rect(ui.book_detail)),"flavor options fit beside batch controls")
 await photo("recipe-library")
 key(KEY_ESCAPE)

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(a):return a.begins_with("--save-dir=") and a.length()>11) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Use --test and a new --save-dir.")
  quit(2)
  return
 review="--kitchen-review" in args and DisplayServer.get_name()!="headless"
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 farm.muted=true
 farm.construction.data().levels["kitchen"]=1
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 while not current_scene._world_ready:await process_frame
 hud=current_scene.hud
 ui=hud.kitchen_ui
 steps=ui.steps
 await settle()
 click(hud.management_toggle)
 await settle()
 click(hud.management_scroll.find_child("OpenKitchen",true,false))
 await settle(12)
 check(ui.panel.visible and not ui.practice,"normal kitchen through menu")
 if not ui.panel.visible:quit(3);return
 click(ui.kitchen_tabs[0])
 await settle()
 await practice_lesson()
 await remix_lesson()
 ui._set_practice(true)
 ui.open_order_recipe("tomato_eggs",3)
 await settle()
 check(ui.batch==3 and ui.order_quantity.visible and not ui.practice,"order amount")
 check_layout("order")
 for i in 7:
  click(ui.batch_row.get_node("CookBatchMore"))
  await settle(2)
  check(ui.batch==4+i,"increment "+str(i))
 await settle()
 check(ui.batch==10 and ui.batch_row.get_node("CookBatchMore").disabled,"ten portions")
 for i in 9:
  click(ui.batch_row.get_node("CookBatchLess"))
  await settle(2)
  check(ui.batch==9-i,"decrement "+str(i))
 await settle()
 check(ui.batch==1 and ui.batch_row.get_node("CookBatchLess").disabled,"one portion")
 root.size=Vector2i(1440,900)
 await settle(12)
 ui._set_practice(true)
 await settle()
 check_layout("larger")
 key(KEY_ESCAPE)
 check(not ui.panel.visible,"dismissed")
 await test_tickets()
 await test_stock_book()
 print("KITCHEN_PRACTICE ",checks-failed,"/",checks)
 quit(int(failed>0))
