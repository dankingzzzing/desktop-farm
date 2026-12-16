extends SceneTree

# --script res://tests/settings_save.gd -- --test --save-dir=<empty directory> --intro-test
const FIRST:="恢复提示：已从上一份可读的存档恢复，可在设置查看。"
var checks:=0
var failures:=0

func _initialize() -> void:
 print("SETTINGS_SAVE_PID ",OS.get_process_id())
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if ok:print("SETTINGS_SAVE_CHECK ",label)
 else:
  failures+=1
  push_error(label)

func rect(c: Control) -> Rect2:
 var xf:=c.get_global_transform_with_canvas()
 return Rect2(xf*Vector2.ZERO,(xf*c.size)-(xf*Vector2.ZERO))

func click(button: Button) -> void:
 var p:=rect(button).get_center()
 for pressed in [true,false]:
  var e:=InputEventMouseButton.new()
  e.position=p
  e.button_index=MOUSE_BUTTON_LEFT
  e.pressed=pressed
  root.push_input(e,true)

func press(code: Key) -> void:
 for down in [true,false]:
  var e:=InputEventKey.new()
  e.keycode=code
  e.physical_keycode=code
  e.pressed=down
  root.push_input(e,true)

func settle(frames:=6) -> void:
 for i in frames:await process_frame

func run() -> void:
 var farm: Node=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Requires test with isolated empty --save-dir")
  quit(2)
  return
 if not farm.has_method("save_blocked"):
  push_error("Save recovery interfaces unavailable")
  quit(3)
  return
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 farm.offline_report=FIRST
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game: Node3D=current_scene
 while not game._world_ready:await process_frame
 var hud: CanvasLayer=game.hud
 await settle()
 check(game.intro and game.intro.active and hud.toast_label.text!=FIRST,"arrival notice waits behind intro")
 press(KEY_ESCAPE)
 await settle()
 check(game.intro.menu_ready and game.intro.start_button.is_visible_in_tree(),"actual skip reaches start button")
 click(game.intro.start_button)
 await create_timer(1.55).timeout
 check(not game.intro.active and hud.toast.is_visible_in_tree() and hud.toast_label.text==FIRST,"arrival shows after actual intro exit")
 var gear: Button=hud.side_tools.get_child(5)
 click(gear)
 await settle()
 var save: Button=hud.settings.find_child("SaveGameNow",true,false)
 check(hud.settings.is_visible_in_tree() and rect(hud.root).encloses(rect(hud.settings)),"actual gear opens settings inside small window")
 check(rect(hud.settings).encloses(rect(save)) and not save.disabled and not rect(save).intersects(rect(hud.settings_scroll)),"save pinned outside scroll area")
 check(not hud.toast.visible,"old startup receipt does not cover settings")
 var viewport:=rect(hud.settings_scroll)
 var scroll: VScrollBar=hud.settings_scroll.get_v_scroll_bar()
 hud.settings_scroll.scroll_vertical=roundi(scroll.max_value)
 await settle()
 check(hud.settings_scroll.scroll_vertical>0 and rect(hud.settings_scroll)==viewport and rect(hud.settings).encloses(rect(save)),"lower preferences scroll without losing save button")
 click(save)
 await settle()
 var path: String=farm.save_dir.path_join("farm.json")
 check(FileAccess.file_exists(path) and farm.last_saved_at>0.,"manual click actually persists JSON")
 check(not hud._save_stamp.text.contains("尚无") and hud._save_status.text.contains("保存"),"footer reads actual save status/time")
 var current: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
 var future:=current.duplicate(true)
 future["schema"]=int(farm.SAVE_SCHEMA)+9
 var raw:=JSON.stringify(future)
 var out:=FileAccess.open(path,FileAccess.WRITE)
 out.store_string(raw);out.close()
 check(not farm.load_game() and farm.save_blocked(),"newer JSON is treated as read-only")
 await settle()
 check(save.disabled and hud._save_status.text.contains("只读"),"footer state responds without reopening")
 check(not farm.save_game() and FileAccess.get_file_as_string(path)==raw,"blocked write does not touch newer file")
 if "--settings-review" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(farm.save_dir.path_join("protected-settings.png"))==OK,"native protected state screenshot")
 press(KEY_ESCAPE)
 await settle()
 check(not hud.settings.visible,"Escape dismisses settings")
 print("SETTINGS_SAVE ",checks-failures,"/",checks)
 quit(int(failures>0))
