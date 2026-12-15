extends SceneTree

# Run after import with --script res://tests/plating_ideas.gd -- --test --save-dir=<new directory>.
# Add --plate-review after -- with an active renderer for a UI reference frame.
class Room extends Node3D:
 var fishing: Node3D

var total:=0
var failed:=0

func _initialize() -> void:
 call_deferred("run")

func check(value: bool,label: String) -> void:
 total+=1
 if not value:
  failed+=1
  push_error(label)

func choose(button: Button) -> void:
 var location:=button.get_global_transform_with_canvas()*(button.size*.5)
 for pressed in [true,false]:
  var input:=InputEventMouseButton.new()
  input.position=location
  input.button_index=MOUSE_BUTTON_LEFT
  input.pressed=pressed
  root.push_input(input,true)

func mouse(plate: Control,at: Vector2,pressed: bool) -> void:
 var event:=InputEventMouseButton.new()
 event.position=at
 event.button_index=MOUSE_BUTTON_LEFT
 event.pressed=pressed
 plate._gui_input(event)

func place(plate: Control,index: int,where: Vector2) -> void:
 mouse(plate,plate.spot(index),true)
 check(plate.held==index,"picked intended item %d"%index)
 if plate.held!=index:
  plate._cancel_drag()
  return
 var at: Vector2=where*plate.serving_area()
 var target:=Vector3(plate.DISH.x+at.x,plate._plate_floor(),plate.DISH.z+at.y)
 mouse(plate,plate.worktop.screen(target),false)
 check(plate.landed.has(index),"ingredient %d landed"%index)

func run() -> void:
 var args:=Array(OS.get_cmdline_user_args())
 var farm:=root.get_node("Farm")
 if not farm.test_mode or not args.any(func(v):return v.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Use --test and a fresh --save-dir.")
  quit(2)
  return
 create_timer(30.).timeout.connect(func():quit(90))
 print("PLATING_PID ",OS.get_process_id())
 farm.muted=true
 farm.construction.data()["levels"]["kitchen"]=1
 farm.inventory["tomato"]=2
 farm.inventory["egg"]=2
 var room:=Room.new()
 root.add_child(room)
 var hud=load("res://scripts/hud.gd").new()
 room.add_child(hud)
 hud.build()
 hud.plot_bubbles.set_process(false)
 hud.plot_bubbles.hide()
 hud.kitchen_ui.open()
 var steps=hud.kitchen_ui.steps
 check(steps.begin_experiment({"tomato":2,"egg":2},1,"wok"),"real cooking ticket")
 # Focus the actual plating stage without simulating the stove.
 steps.stage=steps.sequence.size()-1
 steps._show_stage()
 await create_timer(.3).timeout
 var info=steps.ideas
 var plate=steps.game
 var buttons: Array=info.choices.get_buttons()
 check(info.is_visible_in_tree() and buttons.size()==2,"both composition choices visible")
 check(info.get_combined_minimum_size().x<=plate.custom_minimum_size.x,"fits original worktop width")
 check(info.coverage.text.contains("0/2") and info.coverage.text.contains("鸡蛋"),"two kinds, not four portions")
 check(not info.choices.get_pressed_button() and steps.next_button.disabled,"starts free with no ingredient placed")
 choose(buttons[0])
 check(buttons[0].button_pressed and info.hint.text.contains("盘心"),"select sprout")
 place(plate,0,Vector2.ZERO)
 place(plate,1,Vector2(-.48,0))
 check(info.coverage.text.contains("1/2") and info.coverage.text.contains("鸡蛋") and plate._score()==50,"duplicate food does not count twice")
 place(plate,4,Vector2(.45,-.22))
 check(info.hint.text.contains("点翠完成") and plate._score()==50,"optional garnish completes only the design")
 place(plate,2,Vector2(.48,.12))
 check(info.coverage.text.contains("已摆齐") and plate._score()==100,"all food types match existing mark")
 await create_timer(.28).timeout
 if "--plate-review" in args and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(farm.save_dir.path_join("plating.png"))==OK,"saved reference frame")
 choose(buttons[1])
 check(buttons[1].button_pressed and not buttons[0].button_pressed and info.hint.text.contains("中间"),"two sides still need a clear center")
 plate._pick(plate.spot(0))
 check(plate.held==0,"center selected")
 if plate.held>=0:plate._drop(plate.worktop.screen(plate.TRAY))
 check(info.hint.text.contains("双月完成") and plate._score()==100,"returning one duplicate opens the center")
 plate._pick(plate.spot(1))
 plate._cancel_drag()
 check(info.hint.text.contains("双月完成") and plate._score()==100,"cancelled drag preserves settled result")
 choose(buttons[1])
 check(not info.choices.get_pressed_button() and plate._score()==100,"click the same choice to return to free arrangement")
 plate._pick(plate.spot(1))
 if plate.held>=0:plate._drop(plate.worktop.screen(plate.TRAY))
 check(info.coverage.text.contains("番茄") and plate._score()==50 and not steps.next_button.disabled,"missing food returns without blocking confirmation")
 plate.confirm()
 await create_timer(1.1).timeout
 check(steps.waiting and not info.visible and steps.marks.get("plate")==50,"same mark on final screen, prompts hidden")
 steps.cancel()
 check(steps.ideas==null and steps.stage_host.get_child_count()==0,"no previous hints remain")
 # Six long names must fit without widening the worktop, even in a mystery recipe.
 var many:={"milk_tea_tree":1,"moonpumpkin":1,"bread_tree":1,"starberry":1,"flour":1,"truffle":1}
 for item in many:farm.inventory[item]=1
 check(steps.begin_experiment(many,1,"mix"),"six-ingredient trial begins")
 steps.stage=steps.sequence.size()-1
 steps._show_stage()
 await create_timer(.2).timeout
 info=steps.ideas
 plate=steps.game
 check(not info.choices.get_pressed_button() and info.coverage.text.contains("0/6"),"fresh session starts in free mode")
 check(info.coverage.tooltip_text.contains("松露") and info.coverage.tooltip_text.contains("树生奶茶"),"all missing names available")
 var label: Label=info.coverage
 var text_width:=label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x
 check(text_width<=label.size.x,"compact ingredient hint fits")
 place(plate,6,Vector2.ZERO)
 check(plate._score()==0 and info.coverage.text.contains("0/6"),"a leaf is never an ingredient")
 steps.cancel()
 room.queue_free()
 await process_frame
 print("PLATING_IDEAS ",total-failed,"/",total)
 quit(int(failed>0))
