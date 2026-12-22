extends "res://tests/k23_fishing_visit.gd"
## First-person fishing keyboard, focus, HUD, and passive pointer controls.
## Real Window.push_input only; no OS input, emitted button signals or reward injection.
## -- --test --save-dir=<fresh absolute path> [--k25-compact] [--k25-shots]
var input_serial:=0
var proofs:Dictionary={}

func key(code: Key,down: bool=true) -> void:
 route_key(code,down,false)

func route_key(code: Key,down: bool,shift: bool) -> void:
 var ev:=InputEventKey.new()
 ev.keycode=code;ev.physical_keycode=code;ev.pressed=down;ev.shift_pressed=shift
 root.push_input(ev,true)
 input_serial+=1

func tap_key(code: Key,shift: bool=false) -> void:
 route_key(code,true,shift);route_key(code,false,shift)

func click_local(point: Vector2,down: bool) -> void:
 var ev:=InputEventMouseButton.new()
 ev.position=rod.ui.get_global_transform_with_canvas()*point
 ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=down
 ev.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
 root.push_input(ev,true)

func button(down: bool) -> void:
 click_local(rod.ui.size*Vector2(.45,.54),down)

func focus_named(panel:Control,wanted:Control,context:String)->bool:
 if not wanted or not wanted.is_visible_in_tree():return need(false,context+" target button is visible")
 for i in 22:
  if root.gui_get_focus_owner()==wanted:return true
  tap_key(KEY_TAB)
  await frames(1)
  var focused:=root.gui_get_focus_owner()
  if focused and not panel.is_ancestor_of(focused):return need(false,context+" focus escaped to "+str(focused.name))
 return need(false,context+" Tab could not reach "+str(wanted.name))

func stage_picture(tag:String)->void:
 if not capture:return
 rod.update_framing();rod.ui.queue_redraw();await frames(4)
 var clip:=Rect2(Vector2.ZERO,rod.ui.size)
 for panel:Control in [rod.ui.tackle,rod.ui.banner,rod.ui.result]:
  if panel.is_visible_in_tree():
   check(clip.encloses(panel.get_rect()),tag+" UI panel inside canvas")
   for child:Control in panel.find_children("*","Label",true,false):
    if not child.is_visible_in_tree():continue
    var actual:Rect2=child.get_global_rect()
    check(panel.get_global_rect().grow(1.).encloses(actual),tag+" visible text is inside panel: "+str(child.name))
 await RenderingServer.frame_post_draw
 var im:Image=root.get_texture().get_image()
 if need(im!=null and im.get_size()==root.size,tag+" capture native output"):
  check(im.save_png(farm.save_dir.path_join(tag+".png"))==OK,tag+" writes proof")

func open_pond(shore:Dictionary,hidden:bool)->bool:
 stand(shore.stand)
 if hidden:
  if field.first_person.active:tap_key(KEY_C)
 else:
  if not game.hud.root.visible:tap_key(KEY_TAB)
  if not field.first_person.active:tap_key(KEY_C)
  aim(shore.water)
 if game.hud.root.visible==hidden:tap_key(KEY_TAB)
 field._update_prompt()
 if not need(game.hud.root.visible!=hidden,"Tab establishes the requested pre-entry HUD"):return false
 tap_key(KEY_E);await frames(3)
 if hidden and rod.stage==rod.Stage.PREP and not rod.first_person:tap_key(KEY_C)
 return need(rod.stage==rod.Stage.PREP and rod.first_person and rod.ui.tackle.is_visible_in_tree(),"real pond and first-person rod from the applicable entry, prior hidden="+str(hidden))

# Side trials exercise real method selectors and preserve actual fish, bait, and clock.
func method_trial(shore:Dictionary,method_id:String)->bool:
 if not await open_pond(shore,false):return false
 var picker:=rod.ui.method_buttons.get_node(method_id) as Button
 if not await focus_named(rod.ui.tackle,picker,method_id):return false
 tap_key(KEY_SPACE);await frames(1)
 if not need(rod.method==method_id and rod.stage==rod.Stage.PREP and not rod.casting,method_id+" focused method activates without casting"):return false
 key(KEY_E)
 if not need(rod.casting,method_id+" E still starts charge from a focused control"):return false
 rod.cast_power=rod.target_power();key(KEY_E,false);line_frames(90,rod.Stage.CAST)
 if not need(rod.stage==rod.Stage.WAIT,method_id+" real cast reaches water"):return false
 await stage_picture("06-wait-"+method_id)
 check("V 看漂" not in rod.ui.hint.text,method_id+" no non-functional observation prompt")
 line_frames(1000,rod.Stage.WAIT)
 check(rod.stage==rod.Stage.BITE,method_id+" genuine bite, not a targeted fish flag")
 if method_id=="bottom":await stage_picture("07-bite-bottom")
 tap_key(KEY_ESCAPE);await frames(2)
 return need(rod.stage==rod.Stage.IDLE and game.hud.root.visible,"Esc cancels without awarding "+method_id+" catch")

func cast_and_land(shot:bool)->bool:
 var block:=rod.ui.tackle as Control
 var confirm:=rod.ui.cast_button as Button
 if not await focus_named(block,confirm,"PREP"):return false
 if shot:await stage_picture("01-prep-keyboard")
 var old_focus:=root.gui_get_focus_owner()
 tap_key(KEY_TAB,true);await frames(1)
 check(root.gui_get_focus_owner()!=old_focus and root.gui_get_focus_owner()!=null and block.is_ancestor_of(root.gui_get_focus_owner()),"reverse traversal stays inside tackle")
 tap_key(KEY_TAB);await frames(1)
 if not need(root.gui_get_focus_owner()==confirm,"reverse and forward restore the focused cast control"):return false
 # Navigating away mid-charge is not consent to cast onto the water.
 var before_input:=safety_snapshot()
 var original_bait:Dictionary=rod.Gear.data().bait.duplicate(true)
 key(KEY_ENTER)
 if not need(rod.casting,"Enter begins an interruptible charge"):return false
 tap_key(KEY_TAB,true);key(KEY_ENTER,false);await frames(1)
 if not need(rod.stage==rod.Stage.PREP and not rod.casting and safety_snapshot()==before_input and rod.Gear.data().bait==original_bait,"moving keyboard focus cancels charge without spending bait or settling"):return false
 if not await focus_named(block,confirm,"after interrupted charge"):return false
 key(KEY_ENTER)
 if not need(rod.casting,"Enter on the cast button genuinely starts charging"):return false
 # No active OS input/focus in isolated renders: establish the charge sample only.
 rod.cast_power=rod.target_power()
 key(KEY_ENTER,false)
 if not need(rod.stage==rod.Stage.CAST and rod.cast_accuracy>.9,"releasing the button casts once"):return false
 line_frames(90,rod.Stage.CAST)
 if not need(rod.stage==rod.Stage.WAIT,"cast reaches wait"):return false
 if shot:
  tap_key(KEY_V);await fov_settle()
  check(rod.framing.observing_float,"observing the actual float")
  await stage_picture("02-wait-interface")
 line_frames(1000,rod.Stage.WAIT)
 if not need(rod.stage==rod.Stage.BITE,"simulated time reaches genuine bite"):return false
 if shot:await stage_picture("03-bite-interface")
 button(true);button(false)
 if not need(rod.stage==rod.Stage.FIGHT and not rod.holding,"strike enters FIGHT, release clears tension input"):return false
 var card:Rect2=rod.ui.fight_bounds()
 var clock_panel:=game.hud.dashboard.get_node("PastureClock") as Control
 var clock_at:Vector2=rod.ui.get_global_transform_with_canvas().affine_inverse()*(clock_panel.get_global_transform_with_canvas()*(clock_panel.size*.5))
 for p:Vector2 in [card.get_center(),clock_at]:
  click_local(p,true)
  check(not rod.holding,"first-person click on passive HUD cannot reel at "+str(p))
  click_local(p,false)
 button(true);check(rod.holding,"clear water still reels")
 click_local(card.get_center(),false);check(not rod.holding,"release over fight card still releases line")
 if shot:await stage_picture("04-fight-interface")
 # Same held/released tension loop as K23; never synthesize landed fish, stats or receipts.
 for i in 2500:
  if rod.stage!=rod.Stage.FIGHT:break
  var action:PackedStringArray=rod.ui.fight_action()
  var variant:=""
  if rod.tension_danger():
   variant="hot"
   if not proofs.has(variant):check("松开" in action[0],"hot tension takes immediate priority")
  elif not rod.countering and not rod.pull_direction.is_zero_approx():
   if rod.pull_direction.x!=0.:
    variant="horizontal"
    if not proofs.has(variant):check("鼠标" in action[0] and "按住" in action[1],"horizontal pull offers mouse and keyboard")
   else:
    variant="vertical"
    if not proofs.has(variant):check("按住" in action[0] and "鼠标" not in action[0],"vertical pull offers an actual supported key")
  if not variant.is_empty() and not proofs.has(variant):
   proofs[variant]=true
   await stage_picture("08-fight-"+variant)
  var want:bool=rod.tension<rod.target
  if want!=rod.holding:button(want)
  if rod.ready_to_pump():tap_key(KEY_SPACE)
  rod._step_line(DT)
 if not need(rod.stage==rod.Stage.LAND,"real tension/energy loop lands the fish"):return false
 line_frames(90,rod.Stage.LAND);await frames(4)
 return need(rod.stage==rod.Stage.RESULT and not rod.catch_data.has("xp"),"decision remains pending")

func decision(keep:bool,code:Key,hidden:bool,shot:bool)->void:
 var target:=rod.ui.result.find_child("KeepFish" if keep else "ReleaseFish",true,false) as Button
 tap_key(KEY_F8);await frames(1)
 if not need(rod.stage==rod.Stage.RESULT and not rod.catch_data.has("xp"),"F8 cannot settle a pending choice"):return
 if not await focus_named(rod.ui.result,target,"RESULT"):return
 var size_before:int=rod.Creel.available(rod.spot)
 var inventory_before:int=farm.inventory.get("fish",0)
 var old:Dictionary=rod.Creel.record_for(rod.fish).duplicate(true)
 if shot:await stage_picture("05-release-focus")
 tap_key(code);await frames(2)
 var cur:Dictionary=rod.Creel.record_for(rod.fish)
 if not need(rod.catch_data.has("xp") and int(cur.get("count",0))==int(old.get("count",0))+1,"keyboard explicit choice writes one catch"):return
 check(int(cur.get("released",0))==int(old.get("released",0))+int(not keep),"release tally matches actual focused choice")
 check(int(farm.inventory.get("fish",0))==inventory_before+int(keep),"inventory changes for keep only")
 check(rod.Creel.available(rod.spot)==size_before-int(keep),"fishery stock changes for keep only")
 var persisted:=safety_snapshot()
 tap_key(KEY_ESCAPE);await frames(2)
 check(rod.stage==rod.Stage.IDLE and safety_snapshot()==persisted,"settled result exits without second receipt")
 check(game.hud.root.visible!=hidden,"restores user's original Tab HUD preference on exit")

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not farm.save_dir.is_absolute_path() or not args.has("--save-dir="+farm.save_dir) or not DirAccess.dir_exists_absolute(farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("K25 requires a fresh empty absolute test save directory")
  quit(2);return
 native=DisplayServer.get_name()!="headless";capture=args.has("--k25-shots") and native
 var resolution:=Vector2i(900,600) if args.has("--k25-compact") else Vector2i(1920,1080)
 root.mode=Window.MODE_WINDOWED;root.size=resolution
 print("K25_FISH_INTERFACE_PID ",OS.get_process_id()," render=",native," requested=",resolution)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.minute=625.;farm.weather="sun";farm.weather_mode="sun";farm.muted=true
 if not farm.save_game():quit(3);return
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false);await frames(4);game.hud._fit_layout();game.hud._process(7.)
 field=game.field_control;camera=game.world.camera;rod=game.fishing;harbor=game.world.lake_harbor
 if native:check(root.size==resolution,"native interface window has actual requested size")
 var ponds:Array=rod.spots.filter(func(s):return s.kind=="pond")
 if not need(not ponds.is_empty(),"real pond bank exists"):quit(1);return
 var shore:Dictionary=ponds[0]
 for pass_index in 2:
  var hidden:=pass_index==0
  rod.rng.seed=43871
  if not await open_pond(shore,hidden):break
  if pass_index==0:
   var before:=safety_snapshot()
   tap_key(KEY_ESCAPE);await frames(2)
   check(rod.stage==rod.Stage.IDLE and not game.hud.root.visible and safety_snapshot()==before,"cancel from Tab-hidden HUD restores it without saving a catch")
   if not await open_pond(shore,hidden):break
  if not await cast_and_land(pass_index==0):break
  await decision(not hidden,KEY_ENTER if hidden else KEY_SPACE,hidden,pass_index==0)
  if rod.stage!=rod.Stage.IDLE:break
 if failures==0:
  for method_id:String in ["bottom","lure"]:
   if not await method_trial(shore,method_id):break
 var desired:Dictionary=rod.Creel.records().duplicate(true)
 check(farm.load_game(false,false),"read isolated primary save")
 for species in desired:
  var fresh:Dictionary=rod.Creel.record_for(species)
  check(int(fresh.get("count",-1))==int(desired[species].count) and int(fresh.get("released",-1))==int(desired[species].released),"persisted disposition for "+str(species))
 game.queue_free();await frames(4)
 print("K25_FISHING_INTERFACE ",checks-failures,"/",checks," real input key events=",input_serial)
 quit(int(failures>0))
