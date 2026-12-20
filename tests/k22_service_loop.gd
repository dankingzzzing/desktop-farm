extends SceneTree

# Current scene routes receive the real key/mouse events. Fixture-only operations
# move the camera/player between stations, supply pantry stock and advance online
# clocks; none call the new collect/fertilize or cooking-result handlers.
var farm:Node
var game:Node3D
var field:Node3D
var camera:Camera3D
var checks:=0
var failures:=0
var capture:=false

func _initialize()->void:
 create_timer(200.).timeout.connect(func():quit(90))
 call_deferred("run")

func ck(value:bool,note:String)->bool:
 checks+=1
 if not value:failures+=1;push_error(note)
 print("K22_CHECK ",value," ",note)
 return value

func press(code:Key)->void:
 var e:=InputEventKey.new()
 e.pressed=true;e.keycode=code;e.physical_keycode=code
 game._input(e)

func button(button_index:MouseButton)->void:
 var e:=InputEventMouseButton.new()
 e.pressed=true;e.button_index=button_index
 game._input(e)

func frames(count:=3)->void:
 for i in count:await process_frame

func advance_field()->void:
 for i in 45:field.step(Vector2.ZERO,1./60.)

func stand(at:Vector2)->void:
 field.position=Vector3(at.x,field.floor_height(at),at.y)
 field.velocity=Vector2.ZERO;field._follow_y=field.position.y;field.avatar.reset_feet()
 game._update_camera()

func point(at:Vector3,refresh:=true)->void:
 var ray:=camera.global_position.direction_to(at)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()
 if refresh:field._update_prompt()

func aim(at:Vector3,kind:String,id:Variant=null)->bool:
 for radius:float in [1.14,.90,1.30,.67]:
  for ix in 16:
   var vec:=Vector2.from_angle(TAU*ix/16.+PI*.5)
   var p:=Vector2(at.x,at.z)+vec*radius
   if not field._clear(p,p+vec*.32,field.floor_height(p)):continue
   stand(p);point(at)
   var candidate:Dictionary=field._interactable
   if candidate.get("kind")==kind and (id==null or candidate.get("id")==id):return true
 print("K22_MISSING aim=",kind," id=",id," at=",at," last=",field._interactable)
 return false

func snap(tag:String)->void:
 if not capture:return
 await frames()
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 ck(image.get_size()==Vector2i(1920,1080) and image.save_jpg(farm.save_dir.path_join("k22_"+tag+".jpg"),.90)==OK,"native frame "+tag)

func bytes()->PackedByteArray:
 return FileAccess.get_file_as_bytes(farm.save_dir.path_join("farm.json"))

func economic()->Array:
 return [farm.compost.settings(),farm.plots.duplicate(true),farm.coins,farm.inventory.duplicate(true)]

func input_fault(action:Callable,label:String)->void:
 var old:=economic().duplicate(true)
 var disk:=bytes()
 var path:String=farm.save_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
 if not ck(DirAccess.make_dir_absolute(path)==OK,"isolated blocker "+label):return
 action.call();advance_field()
 var clear:=DirAccess.remove_absolute(path)==OK
 ck(clear and old==economic() and disk==bytes(),"write failure keeps old resource, field and slot: "+label)

func compost_loop()->void:
 var ranch:Node3D=game.world.homestead
 farm.advance(30.05,false);farm.advance(30.05,false)
 await frames()
 var engine:Variant=ranch.get("pen_litter")
 if not ck(engine!=null,"main has ready animal-yard piles"):return
 var stock:Dictionary=farm.compost.settings()
 if not ck(stock.pens.poultry.ready==2 and stock.manure==0,"two honest active-time poultry transitions, nothing auto-collected"):return
 var pile:Node3D=engine.piles.poultry
 var pen_at:Vector3=pile.global_position+Vector3.UP*.10
 if not ck(aim(pen_at,"pen_litter","poultry"),"C → real pen pile plus live prompt"):return
 await snap("01_pen")
 var purse_before:=economic().duplicate(true)
 var file_before:=bytes()
 game.hud.kitchen_ui.open();press(KEY_E);advance_field()
 ck(game.hud.modal_open() and economic()==purse_before and bytes()==file_before,"modal focus consumes E; neither resources nor file change")
 press(KEY_ESCAPE);await frames(2)
 if not field.first_person.active:press(KEY_C)
 point(pen_at)
 var conserved:=economic().duplicate(true)
 point(pen_at+Vector3(3.,2.,0.),false);press(KEY_E);advance_field()
 ck(conserved==economic(),"look away between draw and input does not collect old pen")
 if not ck(aim(pen_at,"pen_litter","poultry"),"re-aim at same pile"):return
 input_fault(func():press(KEY_E),"field pen")
 point(pen_at)
 press(KEY_E);advance_field()
 if not ck(farm.compost.settings().manure==2 and farm.compost.settings().pens.poultry.ready==0 and field.first_person.active,"E collected exactly two real portions and kept eye view"):return
 var after:=economic().duplicate(true)
 press(KEY_E);advance_field()
 ck(after==economic(),"no second pen receipt or stock")
 var bin:Node3D=ranch.compost_yard
 var bin_at:=bin.to_global(Vector3(0,.45,.28))
 if not ck(aim(bin_at,"compost_yard","idle"),"reticle finds the physical compost bin"):return
 input_fault(func():press(KEY_E),"field loading")
 point(bin_at);press(KEY_E);advance_field()
 if not ck(farm.compost_status().stage=="processing" and farm.compost_status().manure==0,"actual bin commits exactly one batch"):return
 await snap("02_bin_filled")
 var remainder:float=farm.compost_status().remaining
 field._update_prompt();press(KEY_E);advance_field()
 ck(farm.compost_status().fertilizer==0 and farm.compost_status().remaining==remainder,"mid-cure key cannot payout")
 farm.paused=true;farm.advance(20.,false);farm.paused=false
 ck(farm.compost_status().remaining==remainder,"paused wall time does not cure")
 farm.advance(17.,false)
 var partial:float=farm.compost_status().remaining
 ck(partial>0. and partial<remainder and farm.save_game() and farm.load_game(false,false) and is_equal_approx(farm.compost_status().remaining,partial),"partial cure survives isolated saved reload")
 farm.advance(partial+.1,false);await frames()
 if not ck(aim(bin_at,"compost_yard","ready"),"finished bin is a new state and target"):return
 await snap("03_bin_ready")
 input_fault(func():press(KEY_E),"field cured batch")
 point(bin_at);press(KEY_E);advance_field()
 if not ck(farm.compost_status().fertilizer==2 and farm.compost_status().stage=="idle","player receives two fertilizer and bin resets"):return
 after=economic().duplicate(true)
 press(KEY_E);advance_field()
 ck(after==economic(),"double input cannot collect or spontaneously reload")
 var ix:=2
 farm.plots[ix].crop="";farm.plots[ix].progress=0.
 if not ck(farm.plant_plot(ix,"carrot"),"newly planted real crop fixture"):return
 farm.advance(32.,false);await frames(3)
 var at:Vector3=game.world.plot_position(ix)+Vector3.UP*.12
 if not ck(aim(at,"plot",ix),"reticle finds correct planted bed"):return
 var moisture:float=farm.plots[ix].moisture
 var progress:float=farm.plots[ix].progress
 await snap("04_bed_prompt")
 input_fault(func():button(MOUSE_BUTTON_RIGHT),"field dressing")
 point(at);button(MOUSE_BUTTON_RIGHT);advance_field()
 if not ck(farm.compost_status(ix).applied and farm.compost_status().fertilizer==1 and farm.plots[ix].progress==progress and farm.plots[ix].moisture==moisture,"right click treats this crop once, not watering or growth"):return
 await snap("05_fertilized")
 var fertilizer:int=farm.compost_status().fertilizer
 button(MOUSE_BUTTON_RIGHT);advance_field()
 ck(farm.compost_status().fertilizer==fertilizer,"repeat dressing does not spend another portion")
 ck(farm.save_game() and farm.load_game(false,false) and farm.compost_status(ix).applied and farm.compost_status().fertilizer==fertilizer,"completed crop cycle persists without duplicate batch")

func settle_tools(stove:Control)->void:
 var end:=Time.get_ticks_msec()+5500
 while Time.get_ticks_msec()<end:
  if not stove._loading_food and not stove.tools.is_moving() and not stove._pouring():return
  await process_frame
 ck(false,"kitchen tool motion settles")

func kitchen_key(steps:Control,code:Key)->void:
 var e:=InputEventKey.new();e.pressed=true;e.keycode=code;e.physical_keycode=code
 steps.handle_key(e)

func dish(ui:Node,accent:String)->bool:
 if not ui.practice and ui.selected.size()>0:ui.clear_pot.pressed.emit()
 ui._select_method("mix")
 var ingredient:Dictionary={"cabbage":2,"tomato":1,"corn":1};ingredient[accent]=1
 var before:Dictionary=farm.inventory.duplicate(true)
 var trials:int=farm.cooking_trials.size()
 var dishes:int=farm.inventory.get("veggie_salad",0)
 for id in ingredient:
  for i in int(ingredient[id]):
   var add:=ui.panel.find_child("AddIngredient_"+str(id),true,false) as Button
   if not ck(add!=null and not add.disabled,"pantry "+id):return false
   add.pressed.emit()
 if not ck(ui.selected==ingredient and not ui.practice and not ui.cook_button.disabled,"real service pantry + accent, not practice "+accent):return false
 ui.cook_button.pressed.emit();await frames()
 var steps:Control=ui.steps
 if not ck(steps.visible and not steps.practice and steps.recipe=="veggie_salad","free pot recognizes salad plus "+accent):return false
 if steps.sequence[steps.stage].kind=="prep":
  kitchen_key(steps,KEY_TAB);kitchen_key(steps,KEY_LEFT);kitchen_key(steps,KEY_SPACE)
  await create_timer(.38).timeout
  kitchen_key(steps,KEY_ENTER)
  if not ck(steps.waiting,"actual cutting board completes"):return false
  kitchen_key(steps,KEY_ENTER);await frames()
 var stove:Control=steps.game
 kitchen_key(steps,KEY_1);await settle_tools(stove)
 kitchen_key(steps,KEY_A);await settle_tools(stove)
 for j in 5:
  for jdt in 26:stove.state.update(.02)
  stove.tools.update(stove.state,.02);stove._refresh()
  kitchen_key(steps,KEY_SPACE);await settle_tools(stove)
 kitchen_key(steps,KEY_ENTER)
 if not ck(steps.waiting and steps.marks.get("done")==100,"real mixing reaches 100%"):return false
 kitchen_key(steps,KEY_ENTER);await frames()
 var plate:Control=steps.game
 var layout:=[Vector2i(-3,-2),Vector2i(2,-2),Vector2i(-3,1),Vector2i(3,1),Vector2i(0,2),Vector2i(0,0)]
 for p in plate.items.size():
  kitchen_key(steps,KEY_TAB);kitchen_key(steps,KEY_SPACE)
  var position:Vector2i=layout[p%layout.size()]
  for i in absi(position.x):kitchen_key(steps,KEY_LEFT if position.x<0 else KEY_RIGHT)
  for i in absi(position.y):kitchen_key(steps,KEY_UP if position.y<0 else KEY_DOWN)
  if not plate.aimed.is_finite():
   for i in absi(position.y):kitchen_key(steps,KEY_DOWN if position.y<0 else KEY_UP)
   for i in absi(position.x):kitchen_key(steps,KEY_RIGHT if position.x<0 else KEY_LEFT)
  kitchen_key(steps,KEY_SPACE)
  if not ck(plate.landed.has(p),"manual portion on dish "+str(plate.items[p])):return false
 if not ck(plate.items.has(accent) and plate.landed.size()==plate.items.size(),"complete serving includes selected accent "+accent):return false
 kitchen_key(steps,KEY_ENTER)
 await create_timer(1.10).timeout
 if not ck(steps.waiting and farm.inventory==before and farm.cooking_trials.size()==trials,"plate ready; stock not prematurely charged or discovered"):return false
 await snap("06_salad_"+accent)
 kitchen_key(steps,KEY_ENTER);await frames()
 if not ck(not steps.visible and farm.kitchen_data.get("recipe")=="veggie_salad" and farm.kitchen_data.get("accent")==accent,"accepted manual reservation carries "+accent):return false
 for id in ingredient:ck(int(farm.inventory.get(id,0))==int(before.get(id,0))-int(ingredient[id]),"once-only debit "+id)
 var left:float=farm.kitchen_data.remaining
 farm.kitchen.tick(farm,left+.1)
 var book:Dictionary=farm.recipe_book.get("veggie_salad",{})
 if not ck(farm.cooking_trials.size()==trials+1 and farm.cooking_trials.back().get("accent")==accent and book.get("accents",{}).has(accent),"book and trial both record chosen accent"):return false
 ck(int(farm.inventory.get("veggie_salad",0))==dishes+1,"one finished dish, no accent bonus payout")
 farm.kitchen.tick(farm,10.)
 ck(farm.cooking_trials.size()==trials+1 and int(farm.inventory.get("veggie_salad",0))==dishes+1,"empty stove produces no duplicate")
 return true

func kitchen_loop()->void:
 if not field.first_person.active:press(KEY_C)
 var counter:Vector3=game.world.kitchen.global_position+Vector3(0.,1.10,-.03)
 if not ck(aim(counter,"kitchen","kitchen"),"stand at actual worktop and aim at its usable frontage"):return
 press(KEY_E);await frames(3)
 var ui:Node=game.hud.kitchen_ui
 if not ck(ui.panel.visible,"standard working kitchen opened in shipping scene"):return
 if ui.practice:ui.service_button.pressed.emit()
 for id in ["cabbage","tomato","corn","carrot","egg"]:farm.lots.add(id,5)
 ui.refresh(true)
 if not await dish(ui,"carrot"):return
 if not await dish(ui,"egg"):return
 ui.book_tab.pressed.emit();await frames(3)
 var page:=ui.panel.find_child("RecipePage_veggie_salad",true,false) as Button
 if not ck(page!=null,"published salad has a real cookbook page"):return
 page.pressed.emit();await frames(5)
 await snap("07_recipe_book")
 ck(farm.save_game() and farm.load_game(false,false) and farm.recipe_book.veggie_salad.accents.has("egg") and farm.recipe_book.veggie_salad.accents.has("carrot"),"reload preserves both house variations")

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not farm.save_dir.is_absolute_path() or not flags.has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("K22 requires explicit empty isolated save");quit(2);return
 capture=flags.has("--k22-shots") and DisplayServer.get_name()!="headless"
 if capture:root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1920,1080)
 print("K22_PID ",OS.get_process_id()," render=",capture)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.construction.data().levels.kitchen=1
 farm.minute=625.;farm.weather="sun";farm.weather_mode="sun";farm.muted=true
 if not farm.save_game():quit(3);return
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;camera=game.world.camera
 press(KEY_C)
 ck(field.first_person.active and camera.current,"real first-person controller")
 if not flags.has("--k22-kitchen-only"):await compost_loop()
 if not flags.has("--k22-field-only"):await kitchen_loop()
 game.queue_free();await frames(3)
 print("K22_SERVICE_LOOP_RESULT ",checks-failures,"/",checks)
 quit(int(failures>0))
