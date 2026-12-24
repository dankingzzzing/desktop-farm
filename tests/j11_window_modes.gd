extends SceneTree

# Real window transitions on a private desktop, with an empty isolated test save.
var checks := 0
var failures := 0
var game: Node3D
func _initialize() -> void:
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("run")
func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(label)
func settle(n: int=15) -> void:
 for i in n: await process_frame
func key(k: Key) -> void:
 for pressed in [true,false]:
  var e := InputEventKey.new()
  e.keycode=k; e.physical_keycode=k; e.pressed=pressed
  root.push_input(e,true)
func run() -> void:
 var farm := root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or DisplayServer.get_name()=="headless":
  quit(8);return
 farm.skip_next_intro=true
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready: await process_frame
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1280,800)
 await settle()
 print("J11_WINDOW_DRIVER ",RenderingServer.get_current_rendering_driver_name()," PID ",OS.get_process_id())
 for i in 3:
  key(KEY_F11);await settle(30)
  check(root.mode==Window.MODE_FULLSCREEN,"F11 enters nonexclusive fullscreen")
  key(KEY_F11);await settle(30)
  check(root.mode==Window.MODE_WINDOWED,"F11 restores window")
  check(root.size==Vector2i(1280,800),"F11 restores original size")
 key(KEY_F8);await settle(30)
 check(game.desktop_mode and root.transparent and root.mode==Window.MODE_WINDOWED,"F8 enters desktop mode")
 key(KEY_F8);await settle(30)
 check(not game.desktop_mode and not root.transparent,"F8 restores opaque game")
 await settle(60)
 check(game._world_ready and is_instance_valid(game.world),"world remains valid after mode transitions")
 print("J11_WINDOW_MODES ",checks-failures,"/",checks)
 quit(0 if failures==0 else 1)
