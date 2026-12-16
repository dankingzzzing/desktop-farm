extends SceneTree

# --script res://tests/field_receipt.gd -- --test --save-dir=<empty directory>
const LONG:="装车已确认：这批番茄、草莓、麦穗和南瓜正在运往溪谷市集；这一趟运完就能回来，预留货物先留在仓库里。"
var game: Node3D
var checks:=0
var failures:=0
var review:=false

func _initialize() -> void:
 print("RECEIPT_PID ",OS.get_process_id())
 create_timer(90.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 else:print("RECEIPT_CHECK ",label)

func key(code: Key) -> void:
 for pressed in [true,false]:
  var e:=InputEventKey.new()
  e.keycode=code
  e.physical_keycode=code
  e.pressed=pressed
  root.push_input(e,true)

func click(button: Button) -> void:
 var p:=button.get_global_transform_with_canvas()*(button.size*.5)
 for pressed in [true,false]:
  var e:=InputEventMouseButton.new()
  e.position=p
  e.button_index=MOUSE_BUTTON_LEFT
  e.pressed=pressed
  root.push_input(e,true)

func rect(c: Control) -> Rect2:
 var xf:=c.get_global_transform_with_canvas()
 return Rect2(xf*Vector2.ZERO,(xf*c.size)-(xf*Vector2.ZERO))

func settle(frames:=5) -> void:
 for i in frames:await process_frame

func inside() -> bool:
 var hud: CanvasLayer=game.hud
 var box:=rect(hud.toast)
 var label:=rect(hud.toast_label)
 return rect(hud.root).encloses(box) and box.encloses(label) and is_equal_approx(box.get_center().x,rect(hud.root).get_center().x)

func photo(label: String) -> void:
 if not review:return
 await RenderingServer.frame_post_draw
 var screen:=root.get_texture().get_image()
 var farm: Node=root.get_node("Farm")
 check(screen.save_png(farm.save_dir.path_join(label+".png"))==OK,"native capture "+label)

func run() -> void:
 var farm: Node=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Requires test with isolated empty --save-dir")
  quit(2)
  return
 review="--receipt-review" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 await settle()
 var hud: CanvasLayer=game.hud
 var pet: Button=hud.care_dock.find_child("Pet",true,false)
 click(pet)
 await settle()
 check(hud.toast.is_visible_in_tree() and hud.toast_label.text.begins_with("点击一位小伙伴"),"actual care button dispatch")
 check(inside() and not rect(hud.toast).intersects(rect(hud.care_dock)),"single line fits and clears care bar")
 var short_width: float=hud.toast.size.x
 var short_height: float=hud.toast.size.y
 await photo("01-short-care")
 farm.message.emit(LONG)
 await settle()
 check(hud.toast_label.text==LONG and hud.toast_label.get_visible_line_count()==hud.toast_label.get_line_count() and hud.toast_label.get_line_count()>1,"long line wraps and complete")
 check(hud.toast.size.x>short_width and hud.toast.size.y>short_height and inside(),"long card grows up and remains in safe area")
 check(hud.toast.mouse_filter==Control.MOUSE_FILTER_IGNORE and hud.toast_label.mouse_filter==Control.MOUSE_FILTER_IGNORE,"not a mouse blocker")
 check(hud.toast_timer>4.,"long receipt has additional reading time")
 await photo("02-wrapped-care")
 root.size=Vector2i(1440,900)
 await settle(12)
 check(inside() and hud.toast_label.get_visible_line_count()==hud.toast_label.get_line_count(),"live resize keeps text inside")
 key(KEY_C)
 await settle()
 check(game.field_control.first_person.active,"C at actual field start")
 var field: Node3D=game.field_control
 var gate: Dictionary=game.world.gates.entries.filter(func(entry):return entry.zone=="farm")[0]
 var side:=Vector2(7.96,gate.centre.z)
 field.position=Vector3(side.x,field.floor_height(side),side.y)
 game._update_camera()
 var camera: Camera3D=game.world.camera
 var ray:=camera.global_position.direction_to(gate.centre)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()
 field._update_prompt()
 farm.message.emit(LONG)
 await settle()
 check(field.prompt.is_visible_in_tree() and field._interactable.get("kind")=="gate" and not rect(hud.toast).intersects(rect(field.prompt)),"visible real target and long result stay separate")
 check(inside() and not rect(hud.toast).intersects(rect(hud.control_hint)) and not rect(hud.toast).intersects(rect(field.first_person._reticle)),"first-person stays below target and above instruction")
 await photo("03-first-person")
 key(KEY_ESCAPE)
 await settle()
 check(not game.field_control.first_person.active and inside() and not rect(hud.toast).intersects(rect(hud.care_dock)),"exiting C restores normal anchor")
 key(KEY_V)
 await settle()
 check(hud.watching() and inside() and not rect(hud.toast).intersects(rect(hud._watch_bar)),"live receipt repositions in quiet view")
 key(KEY_P)
 await settle()
 check(farm.paused and hud.toast_label.text.contains("暂停") and hud.toast.size.x<short_width+120.,"pause replaces and shrinks old long notice")
 key(KEY_P)
 key(KEY_V)
 await settle()
 key(KEY_F8)
 await settle(15)
 check(game.desktop_mode,"F8 switches to desktop")
 farm.message.emit(LONG)
 await settle()
 check(inside() and hud.toast_label.get_visible_line_count()==hud.toast_label.get_line_count(),"desktop short viewport wraps fully")
 hud.toast_timer=.01
 await create_timer(.08).timeout
 check(not hud.toast.visible,"expiry hides receipt")
 print("FIELD_RECEIPT ",checks-failures,"/",checks)
 quit(int(failures>0))
