extends SceneTree
## Real input paths for the first-person and orbit irrigation valve.
var farm: Node
var game: Node3D
var field: Node3D
var camera: Camera3D
var checks:=0
var failures:=0

func _initialize() -> void:
 print("IRRIGATION_INPUT_PID ",OS.get_process_id())
 create_timer(85.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool, label: String) -> bool:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 else:
  print("IRRIGATION_INPUT_OK ",label)
 return ok

func press(code: Key) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.pressed=true
 game._input(event)

func aim_from(point: Vector3,distance:float) -> bool:
 for angle in range(0,360,30):
  var stand:=Vector2(point.x,point.z)+Vector2.from_angle(deg_to_rad(float(angle)))*distance
  var y: float=field.floor_height(stand)
  if not field._clear(stand,stand+Vector2(.12,0),y):continue
  field.position=Vector3(stand.x,y,stand.y)
  field.airborne=false
  field.velocity=Vector2.ZERO
  field.first_person.sync_camera()
  var direction:=camera.global_position.direction_to(point)
  game._camera_yaw=rad_to_deg(atan2(-direction.x,-direction.z))
  field.first_person.pitch=-rad_to_deg(asin(direction.y))
  game._update_camera()
  field._update_prompt()
  if field._interactable.get("kind")=="irrigation_valve" and field._interactable.get("id")==0 and field.prompt.visible:
   return true
 return false

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2)
  return
 var scene:=load("res://scenes/main.tscn") as PackedScene
 game=scene.instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 game.set_process_input(false)
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1280,800)
 await process_frame
 field=game.field_control
 camera=game.world.camera
 var bridge: Node3D=game.world.garden.automation_world
 var absent: Vector3=bridge.irrigation_valve_position(0)
 check(not absent.is_finite(),"unbuilt field has no clickable valve")
 if not check(farm.build_irrigation(0) and not farm.irrigation_status(0).open,"build starts closed"):
  quit(1)
  return
 await process_frame
 var point: Vector3=bridge.irrigation_valve_position(0)
 if not check(point.is_finite(),"built field has an actual valve target"):
  quit(1)
  return
 if not field.active:game.toggle_field_mode()
 press(KEY_C)
 if not check(field.first_person.active,"real first-person field mode"):
  quit(1)
  return
 check(aim_from(point,1.75) and "开喷灌水阀" in field.prompt_text.text,"crosshair finds the closed valve from the side")
 press(KEY_E)
 check(farm.irrigation_status(0).open and field.first_person.active and not game.hud.modal_open(),"E opens and stays in first-person with no extra window")
 check(aim_from(point,1.75) and "关喷灌水阀" in field.prompt_text.text,"open changes the same handle prompt to close")
 check(not aim_from(point,3.40),"standing out of range does not make the valve reachable")
 field.first_person.leave()
 if field.active:game.toggle_field_mode()
 var orbit_ray_clear:=false
 for angle in range(0,360,45):
  var side:=Vector2.from_angle(deg_to_rad(float(angle)))*2.05
  camera.global_position=point+Vector3(side.x,4.8,side.y)
  camera.look_at(point,Vector3.UP)
  var screen:=camera.unproject_position(point)
  if not root.get_visible_rect().has_point(screen):continue
  var click:=InputEventMouseButton.new()
  click.button_index=MOUSE_BUTTON_LEFT
  click.pressed=true
  click.position=screen
  game._unhandled_input(click)
  if not farm.irrigation_status(0).open:
   orbit_ray_clear=true
   break
 check(orbit_ray_clear and not game.hud.modal_open(),"orbit input clicks the installed valve without an overlay")
 check(farm.load_game(false,false) and not farm.irrigation_status(0).open and not farm.automation_status(0).water,"valve clicks persist but never change the auto-water switch")
 print("FARM_IRRIGATION_INPUT_RESULT ",checks-failures,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
