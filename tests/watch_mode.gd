extends SceneTree

# --script res://tests/watch_mode.gd -- --test --save-dir=<empty folder>
# Add --watch-review after -- to exercise F8 and capture small-window frames.
var checks:=0
var failures:=0
var farm: Node
var review:=false

func _initialize() -> void:
 print("WATCH_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(3))
 call_deferred("run")

func check(ok: bool,case_name: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(case_name)

func key(code: Key,ctrl:=false) -> void:
 for pressed in [true,false]:
  var event:=InputEventKey.new()
  event.keycode=code
  event.physical_keycode=code
  event.pressed=pressed
  event.ctrl_pressed=ctrl
  root.push_input(event,true)

func click(button: Button) -> void:
 var centre:=button.get_global_transform_with_canvas()*(button.size*.5)
 check(button.is_visible_in_tree() and root.get_visible_rect().has_point(centre),"reachable "+button.name)
 for pressed in [true,false]:
  var event:=InputEventMouseButton.new()
  event.position=centre
  event.button_index=MOUSE_BUTTON_LEFT
  event.pressed=pressed
  root.push_input(event,true)

func frame(label: String) -> void:
 for i in 4:await process_frame
 if not review:return
 await create_timer(.3).timeout
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image.save_png(farm.save_dir.path_join(label+".png"))==OK,label+" image")
 print("WATCH_FRAME ",label," ",image.get_size())

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Requires --test and an empty save folder")
  quit(2)
  return
 review="--watch-review" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 farm.animals.append(farm.make_animal("cow"))
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game=current_scene
 while not game._world_ready:await process_frame
 var hud=game.hud
 var fishing=game.fishing
 var bar: Control=hud._watch_bar
 check(is_instance_valid(fishing.ui.tackle),"fishing UI initialized")
 await process_frame
 key(KEY_V,true)
 check(not hud.watching() and not bar.visible,"not on by default; Ctrl-V is not a shortcut")
 var edit:=LineEdit.new()
 hud.root.add_child(edit)
 edit.grab_focus()
 key(KEY_V)
 check(not hud.watching(),"typing does not enter")
 edit.release_focus()
 edit.queue_free()
 if not hud.view_strip.visible:click(hud.view_toggle)
 hud.toast_timer=0.
 hud.toast.hide()
 await frame("tools")
 check(not hud.tutorial.get_global_rect().intersects(hud.care_dock.get_global_rect()),"starter task stays above care bar")
 check(not hud.view_strip.get_global_rect().intersects(fishing.ui.goal.get_global_rect()),"first fishing tip clear of camera buttons")
 check(not hud.view_strip.get_global_rect().intersects(hud.management_toggle.get_global_rect()),"camera buttons clear of journal")
 if not hud.view_strip.visible:click(hud.view_toggle)
 var now: float=farm.minute
 var target: Vector3=game._camera_target
 var coins: int=farm.coins
 var stock: Dictionary=farm.pen_supplies.duplicate()
 click(hud.view_strip.get_node("EnterWatch"))
 check(hud.watching() and bar.is_visible_in_tree(),"mouse entry")
 check(not farm.paused and farm.minute==now and farm.pen_supplies==stock and farm.coins==coins and game._camera_target==target and game.field_control.active,"no camera, time, stock or mode mutation")
 await frame("watch")
 check(not hud.view_toggle.is_visible_in_tree() and not hud.care_dock.is_visible_in_tree() and not fishing.ui.goal.is_visible_in_tree(),"dashboard off")
 check(not hud.plot_bubbles.is_visible_in_tree() and hud.plot_bubbles.targets.is_empty(),"no invisible crop targets")
 check(hud._watch_weather.texture==hud.weather_icon.texture and hud._watch_clock.text==hud.clock_label.text.replace(" ",""),"current weather and time")
 check(hud.root.get_global_rect().encloses(bar.get_global_rect()),"watch bar inside safe bounds")
 hud.show_toast("互动反馈")
 check(hud.toast.is_visible_in_tree(),"real feedback retained")
 key(KEY_P)
 check(farm.paused and hud._watch_notice.text.contains("已暂停"),"explicit pause shown")
 farm.pen_supplies["cattle/feed"]=0.
 hud.refresh()
 check(hud._watch_notice.text.contains("缺牧草") and not hud._watch_notice.text.contains("点击"),"warning without hidden call to action")
 farm.pen_supplies["cattle/feed"]=50.
 farm.pen_supplies["cattle/water"]=0.
 hud.refresh()
 hud.toast_timer=0.
 hud.toast.hide()
 await frame("alert")
 check(hud._watch_notice.text.contains("缺水") and hud._watch_notice.text.contains("已暂停"),"water alert coexists with pause")
 check(hud.root.get_global_rect().encloses(bar.get_global_rect()),"expanded bar inside safe bounds")
 click(hud.root.find_child("ExitWatch",true,false))
 check(not hud.watching() and hud.care_dock.is_visible_in_tree() and farm.paused,"click returns without unpausing")
 farm.pen_supplies["cattle/water"]=50.
 key(KEY_P)
 key(KEY_V)
 check(hud.watching() and not hud._watch_notice.visible,"keyboard entry, notice cleared")
 key(KEY_B)
 await process_frame
 await process_frame
 key(KEY_V)
 key(KEY_TAB)
 check(hud.buildings.panel.is_visible_in_tree() and hud.watching() and not bar.is_visible_in_tree(),"modal takes priority over V and Tab")
 key(KEY_ESCAPE)
 await process_frame
 await process_frame
 check(not hud.modal_open() and bar.is_visible_in_tree(),"first Esc dismisses modal only")
 if not fishing.spots.is_empty():
  var spot: Dictionary=fishing.spots[0]
  game.field_control.position=spot.stand
  fishing.start(spot)
  await process_frame
  await process_frame
  key(KEY_V)
  check(fishing.stage==fishing.Stage.PREP and fishing.ui.tackle.is_visible_in_tree() and not bar.is_visible_in_tree(),"fishing prep wins")
  key(KEY_ESCAPE)
  await process_frame
  await process_frame
  check(fishing.stage==fishing.Stage.IDLE and hud.watching() and bar.is_visible_in_tree(),"watch returns after fishing")
 else:check(false,"missing fishing spot")
 key(KEY_ESCAPE)
 check(not hud.watching() and hud.side_tools.is_visible_in_tree(),"Esc returns")
 key(KEY_TAB)
 check(not hud.root.visible,"normal Tab still fully hides")
 key(KEY_V)
 check(not hud.watching(),"no invisible V entry")
 key(KEY_TAB)
 key(KEY_V)
 key(KEY_TAB)
 check(hud.root.visible and not hud.watching(),"Tab restores from quiet mode")
 if review:
  key(KEY_F8)
  key(KEY_V)
  hud.toast_timer=0.
  hud.toast.hide()
  await frame("desktop")
  check(game.desktop_mode and bar.is_visible_in_tree() and hud.root.get_global_rect().encloses(bar.get_global_rect()),"desktop bar in bounds")
  key(KEY_ESCAPE)
  check(game.desktop_mode and not hud.watching(),"Esc preserves desktop when leaving watch")
  key(KEY_ESCAPE)
  check(not game.desktop_mode and hud.care_dock.is_visible_in_tree(),"second Esc returns to normal")
 print("WATCH checks=",checks," failures=",failures)
 quit(1 if failures else 0)
