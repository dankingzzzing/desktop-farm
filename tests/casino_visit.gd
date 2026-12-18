extends SceneTree
## Use the original Windows launcher with --test and a new isolated save dir.
var farm:Node
var game:Node3D
var casino:CanvasLayer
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
 if scroll!=null:
  await process_frame
  scroll.ensure_control_visible(control)
  await process_frame
 var pos:=control.get_global_rect().get_center()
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

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(arg):return arg.begins_with("--save-dir=")) or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  quit(2)
  return
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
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
 await _action("bet",{"wager":35,"choice":"low"})
 check(farm.casino_chips==40,"stake cap applies before any deduction")
 await _action("bet",{"wager":5,"choice":"low"})
 var remaining:int=farm.casino_chips
 check(remaining in [35,40,45] and farm.coins==60,"one voluntary round returns exact accounting")
 var result:=casino.screen.find_child("CasinoBetResult",true,false) as Label
 check(result!=null and not result.text.is_empty(),"committed round visibly reports outcome")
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
 check(farm.set_casino_wallet(1990,10),"synthetic wealth fixture stored in isolated slot")
 await move_to(casino.LIFT)
 casino._interact("lift")
 await process_frame
 check(not button("CasinoLiftFloor2").disabled and not button("CasinoLiftFloor3").disabled,"assets count coins and chips without double counting")
 if DisplayServer.get_name()=="headless":await _action("floor",2)
 else:await click_in_room(button("CasinoLiftFloor2"))
 check(casino.floor_index==2 and casino.set_piece.name=="Salon2","second distinct playable floor")
 await show_case("casino_floor2")
 await move_to(casino.LIFT)
 casino._interact("lift")
 await _action("floor",3)
 check(casino.floor_index==3 and casino.set_piece.name=="Salon3","third distinct playable floor")
 await show_case("casino_floor3")
 check(farm.set_casino_wallet(1990,5),"synthetic lower balance while already upstairs")
 await move_to(Vector3(0,0,2.42))
 casino._interact("table")
 await _action("bet",{"wager":60,"choice":"red"})
 check(farm.coins==1990 and farm.casino_chips==5,"each table checks new asset level again")
 await _action("leave")
 check(game.casino_visit==null and game.hud.visible and game.world.visible,"settled visit returns to unchanged farm scene")
 check(farm.load_game(false) and farm.coins==1995 and farm.casino_chips==0,"coins settle once and persist")
 check(game.hud.find_child("OpenLab",true,false)==null and not FileAccess.file_exists("res://scripts/lab_ui.gd"),"experiment station removed")
 print("CASINO_VISIT_RESULT ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
