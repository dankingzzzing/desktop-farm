extends SceneTree
## Use the original Windows launcher with --test and a new isolated save dir.
var farm:Node
var game:Node3D
var casino:CanvasLayer
const Side := preload("res://scripts/casino_side.gd")
var checks:=0
var failures:=0

func _initialize() -> void:
 print("CASINO_VISIT_PID ",OS.get_process_id())
 create_timer(70.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String) -> void:
 checks+=1
 if ok: print("CASINO_VISIT_OK ",label)
 else:
  failures+=1
  push_error(label)

func button(id:String) -> Button:
 return casino.screen.find_child(id,true,false) as Button

func move_to(at:Vector3) -> void:
 casino.body.position=at+Vector3(0,.08,0)
 casino.body.velocity=Vector3.ZERO
 for i in 7:await physics_frame

func show_case(name:String) -> void:
 if DisplayServer.get_name()=="headless" or "--shots" not in OS.get_cmdline_user_args():return
 await create_timer(.12).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(farm.save_dir.path_join(name+".png"))

func click_in_room(control:Control) -> void:
 var scroll:=casino.screen.find_child("CasinoDialogScroll",true,false) as ScrollContainer
 if scroll!=null and scroll.is_ancestor_of(control):
  await process_frame
  scroll.ensure_control_visible(control)
  await process_frame
 var pos:=control.get_global_transform_with_canvas()*(control.size*0.5)
 var motion:=InputEventMouseMotion.new()
 motion.position=pos
 motion.global_position=pos
 root.push_input(motion,true)
 for down in [true,false]:
  var evt:=InputEventMouseButton.new()
  evt.button_index=MOUSE_BUTTON_LEFT
  evt.pressed=down
  evt.position=pos
  evt.global_position=pos
  root.push_input(evt,true)
  await process_frame

func _action(name:String,payload:Variant=null) -> void:
 casino.screen.action.emit(name,payload)
 await process_frame

func wait_floor(wanted:int) -> bool:
 var timer:=create_timer(1.6)
 while casino.floor_index!=wanted and timer.time_left>0.:await process_frame
 return casino.floor_index==wanted

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(arg):return arg.begins_with("--save-dir=")) or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  quit(2)
  return
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 if DisplayServer.get_name()!="headless" and "--compact" in OS.get_cmdline_user_args():
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(900,600)
  await create_timer(.25).timeout
 print("CASINO_WINDOW ",root.size," / ",DisplayServer.get_name()," / DPI ",DisplayServer.screen_get_dpi())
 game.hud.garage.open()
 var entrance:=game.hud.find_child("DriveToCasino",true,false) as Button
 check(entrance!=null and entrance.is_visible_in_tree(),"original farm garage visible exit connect")
 if entrance==null:
  quit(1)
  return
 entrance.pressed.emit()
 await process_frame
 casino=game.casino_visit
 check(is_instance_valid(casino) and casino.stage=="drive","real arrival sequence started")
 if not is_instance_valid(casino):
  quit(1)
  return
 check(casino.room.world_3d!=root.world_3d and not game.hud.visible and not game.world.visible,"visiting has independent world, no old HUD interception")
 check(casino.set_piece.has_node("ArrivalLanternLeft") and casino.set_piece.has_node("ArrivalLanternRight"),"licensed GLB instantiates on both canopy columns")
 var from_z:float=casino.vehicle.position.z
 await create_timer(.5).timeout
 check(casino.vehicle.position.z<from_z and is_equal_approx(casino.vehicle.rotation.y,PI),"pickup drives toward the casino, not in reverse")
 await show_case("casino_arrival")
 casino._ride=3.75
 await create_timer(.22).timeout
 check(casino.stage=="exit_car" and is_equal_approx(casino.vehicle.position.z,13.),"car parks at door before exit animation")
 await create_timer(.90).timeout
 check(casino.stage=="walk" and casino.body.is_on_floor(),"arrive on foot in a physical collision world")
 check(casino.view.current and is_equal_approx(casino.view.position.y,1.33),"active first person view")
 if DisplayServer.get_name()!="headless" and root.has_focus():
  var jump:=InputEventKey.new()
  jump.pressed=true
  jump.physical_keycode=KEY_SPACE
  check(casino.handle_input(jump) and casino.body.velocity.y>4.,"Space initiates real jump")
 await show_case("casino_entrance")
 await move_to(casino.ENTRY)
 check(casino._target()=="entrance","entrance is reachable on foot")
 casino._interact(casino._target())
 await physics_frame
 check(casino.floor_index==1 and casino.set_piece.name=="Salon1","door loads actual first floor")
 check(casino.room.world_3d!=root.world_3d,"floor cannot collide with the farm world")
 await show_case("casino_floor1")
 await move_to(casino.LIFT)
 check(casino._target()=="lift" and casino.body.is_on_floor(),"level route reaches physical elevator")
 casino._interact("lift")
 await process_frame
 check(button("CasinoLiftFloor2").disabled and button("CasinoLiftFloor3").disabled,"initial assets lock both upper physical floors")
 await _action("floor",3)
 check(casino.floor_index==1,"direct floor request cannot bypass asset criterion")
 await _action("close")
 await move_to(casino.CASHIER)
 casino._interact(casino._target())
 await process_frame
 check(button("CasinoBuyChips")!=null,"actual physical cashier opens chip modal")
 await _action("buy",41)
 check(farm.coins==100 and farm.casino_chips==0,"exchange keeps base farm reserve")
 await _action("buy",40)
 check(farm.coins==60 and farm.casino_chips==40,"buy-in conserves the two balances")
 check(farm.load_game(false) and farm.coins==60 and farm.casino_chips==40,"reloading after interruption preserves bought chips")
 await _action("close")
 await move_to(Vector3(0,0,2.45))
 casino._interact(casino._target())
 await process_frame
 check(button("CasinoPlayOneRound")!=null and casino._target()=="table","physical game table opens itself")
 var fallback:=InputEventKey.new()
 fallback.physical_keycode=KEY_TAB
 fallback.pressed=true
 check(casino.handle_input(fallback),"Tab exposes the keyboard fallback for legacy settlement checks")
 await _action("bet",{"wager":35,"choice":"low"})
 check(farm.casino_chips==40,"stake cap applies before any deduction")
 await _action("bet",{"wager":5,"choice":"low"})
 var remaining:int=farm.casino_chips
 check(remaining in [35,40,45] and farm.coins==60,"one voluntary round returns exact accounting")
 var result:=casino.screen.find_child("CasinoBetResult",true,false) as Label
 check(result!=null and not result.text.is_empty(),"committed round visibly reports playback or outcome")
 if casino.screen._tableau.busy:await casino.screen._tableau.finished
 await show_case("casino_game")
 var normal_dir:String=farm.save_dir
 var bad_path:=normal_dir.path_join("bad-save-path")
 var file:=FileAccess.open(bad_path,FileAccess.WRITE)
 file.store_line("not a directory")
 file.close()
 farm.save_dir=bad_path
 await _action("bet",{"wager":5,"choice":"low"})
 check(farm.casino_chips==remaining and farm.coins==60,"write failure rolls back both halves of wallet")
 farm.save_dir=normal_dir
 await _action("close")
 await move_to(casino.SECONDARY+Vector3(0,0,1.6))
 casino._interact(casino._target())
 await process_frame
 check(casino._target()=="secondary" and casino.screen._side_id=="peg","physical side table opens the peg cabinet, not main dice")
 check(not casino.screen._card.is_visible_in_tree() and casino.handle_input(fallback),"peg opens with world controls, Tab opts into the fallback")
 var peg_choices:=casino.screen._table_choices as OptionButton
 check(peg_choices.selected<0 and str(peg_choices.get_item_metadata(0))=="left","peg never guesses the inlet in the fallback")
 peg_choices.select(0)
 peg_choices.item_selected.emit(0)
 await process_frame
 var board:Control=casino.screen._tableau
 var panel:Control=casino.screen._card
 check(not casino.screen._notice_card.visible and not casino.screen._hint_card.visible,"desk clears previous error and suppresses the action hint over its panel")
 check(not board.visible and casino.screen._world_table_active and casino._world_actor!=null,"the actual table is in 3D while the HUD clock is hidden")
 if "--compact" in OS.get_cmdline_user_args():
  var physical_width:float=panel.size.x*casino.screen.transform.get_scale().x*root.size.x/root.get_visible_rect().size.x
  check(physical_width>=240 and physical_width<root.size.x*.62,"compact mode limits the side dock without shrinking table controls")
 var actor_before:Transform3D=casino._world_actor.global_transform
 var opening:int=farm.casino_chips
 var quick:=button("CasinoQuickStake10")
 var fields:=casino.screen.find_child("CasinoBetWager",true,false) as SpinBox
 var preview:=casino.screen.find_child("CasinoStakePreview",true,false) as Label
 check(quick!=null and fields.value==5 and preview.text.contains("最高返还 15") and preview.text.contains("净减 5"),"lowest default with a live preview of total, net gain and downside")
 if DisplayServer.get_name()=="headless":quick.pressed.emit()
 else:await click_in_room(quick)
 check(fields.value==10 and farm.casino_chips==opening and preview.text.contains("最高返还 30"),"quick stakes update previews but never auto-bet")
 if DisplayServer.get_name()=="headless":button("CasinoQuickStake5").pressed.emit()
 else:await click_in_room(button("CasinoQuickStake5"))
 if DisplayServer.get_name()=="headless":await _action("bet",{"wager":5,"choice":"left"})
 else:await click_in_room(button("CasinoPlayOneRound"))
 if DisplayServer.get_name()!="headless" and root.has_focus() and not farm.muted:
  var sound:Node=casino.soundscape
  check(sound._room==1 and sound._beds[1].playing,"native focused room publishes first floor ambience")
  check(sound._table.stream!=null,"actual committed shot plays table foley")
  farm.muted=true
  await process_frame
  await process_frame
  check(not sound._beds.any(func(bed):return bed.playing) and not sound._table.playing,"game mute silences bed and table without moving wallet")
  farm.muted=false
  await process_frame
  await process_frame
 check(casino._world_actor.global_transform.is_equal_approx(actor_before),"button clicks and scrolling never move the world table")
 var peg_receipt:Dictionary=casino.screen._record.duplicate(true)
 check(peg_receipt.get("id","")=="peg" and farm.casino_chips==opening+int(peg_receipt.get("delta",-9999)),"one peg shot commits the displayed payout")
 await _action("bet",{"wager":5,"choice":"left"})
 check(farm.casino_chips==peg_receipt.get("chips",-1),"cannot spend a second time during a recorded drop")
 await show_case("casino_peg")
 await _action("close")
 casino._update_hud()
 check(casino.screen._hint_card.visible and casino.screen._hint.text.begins_with("E "),"one contextual action returns after closing desk")
 check(not casino.screen.is_open() and farm.load_game(false) and farm.casino_chips==peg_receipt.get("chips",-1),"leaving mid-replay cannot void or repeat payout")
 farm.casino_membership_tier=3 # synthetic pre-existing card
 check(farm.set_casino_wallet(99_990,10),"synthetic wealth fixture stored in isolated slot")
 await move_to(casino.LIFT)
 casino._interact("lift")
 await process_frame
 check(not button("CasinoLiftFloor2").disabled and not button("CasinoLiftFloor3").disabled,"assets count coins and chips without double counting")
 if DisplayServer.get_name()=="headless":await _action("floor",2)
 else:await click_in_room(button("CasinoLiftFloor2"))
 check(await wait_floor(2) and casino.set_piece.name=="Salon2","second distinct playable floor")
 await show_case("casino_floor2")
 check(farm.set_casino_wallet(100_000,300),"isolated side-game visit budget")
 await move_to(casino.SECONDARY+Vector3(0,0,1.6))
 casino._interact(casino._target())
 await process_frame
 check(not casino.screen._card.is_visible_in_tree() and casino.handle_input(fallback),"cups opens in-world; Tab opts into the old form")
 check(button("CasinoPlayOneRound").disabled,"cups cannot settle before free observation")
 if DisplayServer.get_name()=="headless":await _action("observe")
 else:await click_in_room(button("CasinoObserveCups"))
 var trial:Dictionary=casino._cup.duplicate(true)
 check(not trial.is_empty() and farm.casino_chips==300,"cup observation has no wallet effect")
 await _action("observe")
 check(casino._cup==trial,"no observation reroll while challenge active")
 await _action("bet",{"wager":25,"choice":"left"})
 check(farm.casino_chips==300,"can't bet during cup reveal")
 await _action("close")
 check(casino._cup.is_empty() and farm.casino_chips==300,"leaving observation clears challenge, no charge")
 casino._interact("secondary")
 check(casino.handle_input(fallback),"keyboard slow observation remains accessible")
 var slow:=casino.screen.find_child("CasinoSlowObservation",true,false) as CheckButton
 slow.button_pressed=true
 await _action("observe")
 trial=casino._cup.duplicate(true)
 check(casino.screen._tableau.length>5.0 and farm.casino_chips==300,"slower observation is free and changes speed only")
 await create_timer(5.9).timeout
 check(button("CasinoPlayOneRound").disabled,"observing does not guess a cup")
 var choice:String=["left","middle","right"][Side.cup_end(trial)]
 var cup_choices:=casino.screen._table_choices as OptionButton
 cup_choices.select(["left","middle","right"].find(choice))
 cup_choices.item_selected.emit(cup_choices.selected)
 check(not button("CasinoPlayOneRound").disabled,"explicit cup selection after observation unlocks one confirmation")
 farm.save_dir=bad_path
 await _action("bet",{"wager":25,"choice":choice})
 check(farm.casino_chips==300 and casino._cup==trial,"disk failure keeps challenge open without spend or revealing a reusable result")
 farm.save_dir=normal_dir
 await _action("bet",{"wager":25,"choice":choice})
 check(farm.casino_chips==305 and casino._cup.is_empty() and button("CasinoPlayOneRound").disabled,"correct cup pays one fifth profit and consumes challenge once")
 await _action("bet",{"wager":25,"choice":choice})
 check(farm.casino_chips==305,"completed cup cannot be replayed for new credits")
 await show_case("casino_cups")
 await _action("close")
 await move_to(casino.LIFT)
 casino._interact("lift")
 await _action("floor",3)
 check(await wait_floor(3) and casino.set_piece.name=="Salon3","third distinct playable floor")
 await show_case("casino_floor3")
 await move_to(casino.SECONDARY+Vector3(0,0,1.6))
 casino._interact(casino._target())
 check(not casino.screen._card.is_visible_in_tree() and casino.handle_input(fallback),"race opens in-world; Tab opts into the three horse fallback")
 var race_choices:=casino.screen._table_choices as OptionButton
 check(race_choices.item_count==3 and race_choices.selected<0 and str(race_choices.get_item_metadata(2))=="gold","standalone race selector has three horses, not wheel numerals")
 await _action("bet",{"wager":60,"choice":"gold"})
 var race:Dictionary=casino.screen._record.duplicate(true)
 check(race.get("id","")=="race" and race.get("values",[]).size()<=10 and farm.casino_chips==int(race.get("chips",-1)),"third floor keeps an actual wood-horse race timeline")
 await show_case("casino_race")
 await _action("close")
 await move_to(Vector3(0,0,2.42))
 casino._interact("table")
 check(not casino.screen._card.is_visible_in_tree() and casino.handle_input(fallback),"wheel opens in-world; Tab opts into the exact-number fallback")
 await process_frame
 var market:=casino.screen.find_child("CasinoWheelMarket",true,false) as OptionButton
 var offered:=casino.screen.find_child("CasinoBetChoice",true,false) as OptionButton
 preview=casino.screen.find_child("CasinoStakePreview",true,false) as Label
 check(market!=null and market.item_count==4 and offered.item_count==3,"third-floor wheel opens grouped markets independent of the race table")
 market.select(2)
 market.item_selected.emit(2)
 offered.select(2)
 offered.item_selected.emit(2)
 check(offered.get_selected_metadata()=="dozen:3" and preview.text.contains("12 / 37") and preview.text.contains("180"),"three-dozen market displays real third-band coverage and gross")
 market.select(3)
 market.item_selected.emit(3)
 check(offered.item_count==37 and offered.selected<0 and button("CasinoPlayOneRound").disabled,"opening exact numbers never picks 0 for the player")
 offered.select(0)
 offered.item_selected.emit(0)
 check(offered.get_selected_metadata()=="number:0" and preview.text.contains("1 / 37") and preview.text.contains("2,160") and preview.text.contains("2,100"),"explicit straight 0 separates gross, profit and chance")
 await show_case("casino_advanced_wheel")
 var wager_chips:int=farm.casino_chips
 if DisplayServer.get_name()=="headless":await _action("bet",{"wager":60,"choice":"number:0"})
 else:await click_in_room(button("CasinoPlayOneRound"))
 var slips:Array=casino.screen._history
 check(not slips.is_empty() and slips[0].wager==60 and slips[0].choice.begins_with("0 号") and slips[0].net==slips[0].gross-60 and farm.casino_chips==wager_chips+slips[0].net,"single mouse/keyboard confirmation records the exact wallet movement and choice")
 check(casino.screen._record.values[0]==0 if slips[0].net>0 else casino.screen._record.values[0]!=0,"no straight number false win")
 var ledger_size:=slips.size()
 if casino.screen._tableau.busy:await casino.screen._tableau.finished
 await _action("bet",{"wager":60,"choice":"number:37"})
 check(slips.size()==ledger_size,"invalid attempts produce no receipt")
 await _action("close")
 var hotkey:=InputEventKey.new()
 hotkey.pressed=true
 hotkey.physical_keycode=KEY_R
 check(casino.handle_input(hotkey) and casino.screen._heading.text=="桌面收据","ledger is reachable without losing the visit, from a keyboard shortcut")
 check(casino.screen._body.get_child_count()>1 and casino.screen._table_floor==0,"ledger shows saved hand history without exposing a spend action")
 await show_case("casino_receipts")
 await _action("close")

 check(farm.set_casino_wallet(80_000,300),"synthetic lower balance while already upstairs")
 await move_to(Vector3(0,0,2.42))
 casino._interact("table")
 await _action("bet",{"wager":60,"choice":"red"})
 check(farm.coins==80_000 and farm.casino_chips==300,"each table checks new asset level again")
 await _action("leave")
 check(game.casino_visit==null and game.hud.visible and game.world.visible,"settled visit returns to unchanged farm scene")
 check(farm.load_game(false) and farm.coins==80_300 and farm.casino_chips==0,"coins settle once and persist")
 check(game.hud.find_child("OpenLab",true,false)==null and not FileAccess.file_exists("res://scripts/lab_ui.gd"),"experiment station removed")
 print("CASINO_VISIT_RESULT ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
