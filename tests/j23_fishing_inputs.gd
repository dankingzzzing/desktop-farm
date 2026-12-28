extends "res://tests/k25_fishing_interface.gd"
## Exercise normal Window input, real fishing ecology, receipt and reload.
func press_control(control:Control)->void:
 var point:Vector2=rod.ui.get_global_transform_with_canvas().affine_inverse()*(control.get_global_transform_with_canvas()*(control.size*.5))
 var screen:Vector2=rod.ui.get_global_transform_with_canvas()*point
 var motion:=InputEventMouseMotion.new()
 motion.position=screen;motion.global_position=screen
 root.push_input(motion,true)
 for down:bool in [true,false]:
  var ev:=InputEventMouseButton.new()
  ev.position=screen;ev.global_position=screen;ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=down;ev.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
  root.push_input(ev,true)

func enter_bank(bank:Dictionary)->bool:
 stand(bank.stand)
 if not field.first_person.active:game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 aim(bank.water);tap_key(KEY_E);await frames(2)
 return need(rod.stage==rod.Stage.PREP and rod.first_person,"E enters real "+str(bank.kind)+" bank with same first-person lens")

func take_line(keep:bool,keyboard:bool,label:String)->bool:
 var at:Dictionary=rod.spot.duplicate(true)
 var stock:int=rod.Creel.available(at)
 var starting:Dictionary=rod.Creel.records().duplicate(true)
 var area:=Rect2(Vector2.ZERO,rod.ui.size)
 if not need(rod.simple_mode and not rod.ui._details.visible and area.encloses(rod.ui.tackle.get_rect()),label+" compact default panel fits"):return false
 check(not rod.aim_ring.visible and not rod.preview_ring.visible and not rod.ui.power_track.is_visible_in_tree(),label+" no painted target rings or precision meter in ordinary mode")
 check(rod.farmer.avatar.rod.visible,label+" real rod ready before cast")
 if keyboard:tap_key(KEY_E)
 else:press_control(rod.ui.cast_button)
 if not need(rod.stage==rod.Stage.CAST and rod.assisted_round,label+" one real action casts"):return false
 line_frames(80,rod.Stage.CAST)
 var compare:float=rod.elapsed
 tap_key(KEY_SPACE);button(true);button(false)
 check(rod.stage==rod.Stage.WAIT and not rod.holding and rod.elapsed==compare,label+" early press does not hook or reroll")
 line_frames(650,rod.Stage.WAIT)
 if not need(rod.stage==rod.Stage.BITE and rod.hook_left()>3.,label+" natural, accessible bite window"):return false
 if keyboard:key(KEY_SPACE)
 else:button(true)
 if not need(rod.stage==rod.Stage.FIGHT and rod.holding,label+" real strike carries hold across stages"):return false
 line_frames(32,rod.Stage.FIGHT)
 check(rod.progress>0. and rod.farmer.avatar.rod_load>.08,label+" current grip drives fish and flexing rod")
 # Independent held sources survive either button-up; focus loss clears both.
 key(KEY_E);button(true);key(KEY_E,false)
 check(rod.holding,label+" keyboard-up respects held physical pointer")
 key(KEY_SPACE);button(false)
 check(rod.holding,label+" pointer-up respects held keyboard")
 rod.ui._cancel_input()
 check(not rod.holding and not rod._pointer_reel and rod.ui._reel_keys.is_empty(),label+" focus loss cancels all held sources")
 var first:float=rod.progress
 if keyboard:key(KEY_SPACE,false)
 else:button(false)
 line_frames(26,rod.Stage.FIGHT)
 check(not rod.holding and rod.progress<=first+.00001,label+" release does not advance catch")
 farm.paused=true;button(true);var old:float=rod.elapsed;rod.step(.67)
 check(is_equal_approx(old,rod.elapsed) and not rod.holding,label+" pause freezes state/input")
 farm.paused=false
 if keyboard:key(KEY_SPACE)
 else:button(true)
 for i in 880:
  if rod.stage!=rod.Stage.FIGHT:break
  rod._step_line(DT)
 if keyboard:key(KEY_SPACE,false)
 else:button(false)
 if not need(rod.stage==rod.Stage.LAND,label+" one uninterrupted hold lands stock fish"):return false
 line_frames(22,rod.Stage.LAND)
 var f:float=rod.catch_model.rotation.y
 line_frames(13,rod.Stage.LAND)
 check(absf(angle_difference(f,rod.catch_model.rotation.y))<1.19,label+" supported lift rather than constant trophy spin")
 line_frames(80,rod.Stage.LAND);await frames(6)
 if not need(rod.stage==rod.Stage.RESULT and not rod.catch_data.has("xp"),label+" review before disposition"):return false
 var id:String=rod.fish
 var n:int=starting.get(id,{}).get("count",0)
 check(rod.Creel.available(at)==stock,label+" no depleted stock before settlement")
 var decision:Button=rod.ui.find_child("KeepFish" if keep else "ReleaseFish",true,false)
 press_control(decision);await frames(4)
 if not need(rod.catch_data.has("xp") and rod.Creel.record_for(id).count==n+1,label+" selected disposition recorded"):return false
 check(rod.Creel.available(at)==stock-int(keep),label+" only keeping consumes stock")
 var settled:=safety_snapshot()
 rod.decide(keep);tap_key(KEY_ESCAPE)
 return need(rod.stage==rod.Stage.IDLE and safety_snapshot()==settled and field.first_person.active,label+" idempotent settlement, view restored")

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not farm.save_dir.is_absolute_path() or not args.has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():quit(2);return
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(900,600)
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.minute=625.;farm.weather="sun";farm.weather_mode="sun";farm.muted=true
 if not farm.save_game():quit(3);return
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false);await frames(4);game.hud._fit_layout();game.hud._process(7.)
 field=game.field_control;camera=game.world.camera;rod=game.fishing;harbor=game.world.lake_harbor;rod.rng.seed=43871
 var creek:Dictionary=rod.spots[0]
 var pond:Dictionary={}
 for row in rod.spots:
  if row.kind=="pond":pond=row
 # Sample the accessible shoreline independently of the original deck.
 var layout=preload("res://scripts/ranch_layout.gd")
 var banks:=0
 var shore_entry:Dictionary={}
 for i in 24:
  var axis:=Vector2.from_angle(i*TAU/24.)
  for step in range(25,49):
   var pos:Vector2=layout.POND_CENTRE+axis*step*.1
   var dist:float=layout.pond_distance(pos)
   if dist<.4 or dist>1.25 or not field._clear(pos,pos+axis*.12):continue
   stand(game.world.ground_position(pos))
   var bank:Dictionary=rod.nearby()
   check(bank.get("kind")=="pond","pond bank "+str(i))
   if bank.get("kind")=="pond":
    banks+=1
    check(rod._shore("pond",Vector2(bank.water.x,bank.water.z))<-.16 and rod.can_reach(bank),"wet & reachable")
    if shore_entry.is_empty():shore_entry=bank
   break
 print("POND_BANKS ",banks)
 check(banks>=8,"multiple pond approaches")
 stand(game.world.ground_position(layout.POND_CENTRE+Vector2(7.,0.)))
 check(rod.nearby().get("kind")!="pond","no inland pond prompt")
 if not await enter_bank(creek):quit(4);return
 press_control(rod.ui._details_toggle);await frames(4)
 if not need(rod.ui._mode_button.is_visible_in_tree() and rod.ui.rod_select.is_visible_in_tree() and rod.ui.method_buttons.is_visible_in_tree(),"kit drawer exposes all advanced gear without switching mode"):quit(5);return
 press_control(rod.ui._mode_button);await frames(3)
 check(not rod.simple_mode and rod.ui.power_track.is_visible_in_tree(),"explicit precision mode re-enables actual charge track")
 key(KEY_E);check(rod.casting and rod.stage==rod.Stage.PREP,"advanced E still charges")
 rod.cast_power=rod.target_power();key(KEY_E,false)
 check(rod.stage==rod.Stage.CAST and not rod.assisted_round and rod.cast_accuracy>.99,"advanced validated cast remains")
 var untouched:=safety_snapshot()
 tap_key(KEY_ESCAPE);check(rod.stage==rod.Stage.IDLE and safety_snapshot()==untouched,"cancel doesn't settle or change view")
 if not await enter_bank(creek):quit(4);return
 press_control(rod.ui._mode_button);press_control(rod.ui._details_toggle);await frames(3)
 button(true);button(false);line_frames(80,rod.Stage.CAST);line_frames(650,rod.Stage.WAIT)
 line_frames(350,rod.Stage.BITE)
 check(rod.stage==rod.Stage.IDLE and safety_snapshot()==untouched,"unattended missed strike escapes without reward")
 if not await enter_bank(creek) or not await take_line(true,false,"creek"):quit(6);return
 if not shore_entry.is_empty():
  if not await enter_bank(shore_entry):quit(9);return
  tap_key(KEY_ESCAPE);await frames(2)
 if not await enter_bank(pond) or not await take_line(false,true,"pond"):quit(7);return
 stand(harbor.board_point());aim(harbor.boat.global_position+Vector3.UP*.23);tap_key(KEY_E)
 if not need(harbor.field==field,"board real lake boat"):quit(8);return
 for i in 93:field.step(Vector2(0,1),DT)
 for i in 68:field.step(Vector2.ZERO,DT)
 rod.Gear.data()["rods"]["willow"]=true;rod.Gear.equip_rod("willow")
 if not need(field._interactable.get("kind")=="boat_fish","real boat cast point"):quit(8);return
 tap_key(KEY_E);await frames(3)
 if not await take_line(true,false,"lake"):quit(8);return
 var expected:Dictionary=rod.Creel.records().duplicate(true)
 check(farm.load_game(false,false),"isolated save reload source")
 for species in expected:
  var fresh:Dictionary=rod.Creel.record_for(species)
  check(int(fresh.get("count",-1))==int(expected[species].count) and int(fresh.get("released",-1))==int(expected[species].released),str(species)+" persisted catches and releases")
 game.queue_free();await frames(4)
 print("J23_INPUTS ",checks-failures,"/",checks," Window key events=",input_serial)
 quit(int(failures>0))
