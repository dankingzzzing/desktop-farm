extends SceneTree

# A real scene and its shipping HUD selector. Only deterministic placement,
# clock advancement and focus events are supplied by this test.
var farm:Node
var game:Node3D
var field:Node3D
var walk
var camera:Camera3D
var n:=0
var fail:=0

func _initialize()->void:
 create_timer(180.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String)->bool:
 n+=1
 if not ok:
  fail+=1
  push_error("VIEW_LOCK_FAIL "+label)
 else:print("VIEW_LOCK_OK "+label)
 return ok

func key(code:Key)->void:
 for down in [true,false]:
  var ev:=InputEventKey.new()
  ev.keycode=code;ev.physical_keycode=code;ev.pressed=down
  root.push_input(ev,true)

func settle(frames:int=5)->void:
 for i in frames:await process_frame

func choose(mode:int)->void:
 # The actual OptionButton dispatch, not a direct mutation of view fields.
 game.hud.field_toggle.item_selected.emit(mode)

func stand(at:Vector3)->void:
 field.position=Vector3(at.x,field.floor_height(Vector2(at.x,at.z)),at.z)
 field.velocity=Vector2.ZERO;field.avatar.reset_feet()
 field.step(Vector2.ZERO,.001)
 game._update_camera()

func aim(at:Vector3)->void:
 var dir:=camera.global_position.direction_to(at)
 game._camera_yaw=rad_to_deg(atan2(-dir.x,-dir.z))
 walk.pitch=-rad_to_deg(asin(dir.y))
 game._update_camera();field._update_prompt()

func first(label:String,check_eye:bool=true)->bool:
 var ok:bool=game.selected_view==game.PlayView.FIRST and field.active and walk.active
 if check_eye:ok=ok and root.get_camera_3d()==camera and is_equal_approx(camera.fov,walk.FOV) and absf(camera.global_position.y-field.global_position.y-walk.EYE_HEIGHT)<.025 and not field.avatar.visible
 return check(ok,label)

func run()->void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control;walk=field.first_person;camera=game.world.camera
 await settle()
 check(game.selected_view==game.PlayView.THIRD and field.active and not walk.active,"initial chosen third person")
 check(game.hud.field_toggle.item_count==3 and game.hud.field_toggle.is_visible_in_tree(),"single visible selector has three actual options")
 choose(game.PlayView.OVERVIEW);await settle()
 check(not field.active and not walk.active and game.selected_view==game.PlayView.OVERVIEW,"explicit selector enters overview")
 choose(game.PlayView.THIRD);await settle()
 check(field.active and not walk.active and field.avatar.visible,"explicit selector enters third")
 choose(game.PlayView.FIRST);await settle()
 first("explicit selector enters first")
 check(game.hud.field_toggle.is_visible_in_tree(),"selector is still visible during first person")
 var compass:float=game._camera_yaw
 var tilt:float=walk.pitch
 var pose:=camera.global_transform
 for action in [KEY_C,KEY_F7,KEY_HOME,KEY_F1,KEY_F2,KEY_F3,KEY_F5,KEY_F6]:
  key(action);await settle(2);first("unrelated preset / shortcut never chooses another view: "+str(action))
 check(is_equal_approx(game._camera_yaw,compass) and is_equal_approx(walk.pitch,tilt),"unrelated presets do not rotate the retained eye")
 key(KEY_ESCAPE);await settle()
 first("Escape releases pointer rather than changing mode")
 check(walk.pointer_released,"pointer available for selector")
 key(KEY_ESCAPE);await settle()
 first("Escape resumes mouse-look without changing mode")
 key(KEY_B);await settle()
 check(game.hud.buildings.panel.visible,"building ledger opens from actual B input")
 first("ledger leaves base lens selected",false)
 key(KEY_ESCAPE);await settle()
 first("ledger closes back to first person")
 check(is_equal_approx(game._camera_yaw,compass) and is_equal_approx(walk.pitch,tilt),"ledger retained heading and pitch")
 key(KEY_F4);await settle()
 check(game.hud.field_ui.book_panel.visible,"guide opened from first person")
 key(KEY_ESCAPE);await settle();first("guide close preserves eye")
 key(KEY_P);await settle()
 check(farm.paused,"P pauses without selecting another view")
 first("pause retains chosen first",false)
 key(KEY_P);await settle();first("resume retains first")
 game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 await settle();first("focus loss keeps first person")
 check(walk.pointer_released,"focus loss frees capture")
 key(KEY_ESCAPE);await settle()
 var before_edit:=camera.global_transform
 key(KEY_F9);await settle()
 check(game.building_editor.active,"F9 opens actual build editor")
 check(game.selected_view==game.PlayView.FIRST and walk.active,"F9 borrows camera only")
 key(KEY_ESCAPE);await settle()
 check(not game.building_editor.active,"F9 editor actually closed")
 first("construction returns to prior eye")
 check(is_equal_approx(game._camera_yaw,compass) and is_equal_approx(walk.pitch,tilt),"construction restored view compass")
 if game.open_pipe_editor(0):
  await settle()
  check(game.pipe_editor.active and root.get_camera_3d()==game.pipe_editor.camera,"pipe planning owns its temporary camera")
  check(walk.active and game.selected_view==game.PlayView.FIRST,"pipe planning does not mutate selected view")
  key(KEY_ESCAPE);await settle();first("pipe planning returns to eye")
 else:check(false,"pipe editor opens with established farm")
 key(KEY_F8);await settle()
 check(game.desktop_mode and field.active and walk.active and game.selected_view==game.PlayView.FIRST,"desktop is window/temporary lens only")
 key(KEY_F8);await settle();first("desktop restores base eye")
 # Use the actual shipping E target for the garage, searching only reachable flanks.
 var truck:Node3D=field.story_pickup
 if is_instance_valid(truck):
  var found:=false
  for angle in 8:
   stand(truck.position+Vector3(cos(float(angle)*TAU/8.),0.,sin(float(angle)*TAU/8.))*1.42)
   aim(truck.position+Vector3.UP*.66)
   if field._interactable.get("kind")=="garage":found=true;break
  if check(found,"actual garage reachable by gaze"):
   key(KEY_E);await settle()
   check(game.hud.garage.panel.visible,"E opens actual garage")
   first("garage preserves selected first",false)
   var saved_yaw:float=game._camera_yaw;var saved_pitch:float=walk.pitch
   key(KEY_ESCAPE);await settle();first("garage returns to eye")
   check(is_equal_approx(game._camera_yaw,saved_yaw) and is_equal_approx(walk.pitch,saved_pitch),"garage retains exact heading")
 else:check(false,"garage truck fixture")
 var spots:Array=game.fishing.spots.filter(func(s):return s.kind=="pond")
 if check(not spots.is_empty(),"fishing point exists"):
  stand(spots[0].stand);aim(spots[0].water);key(KEY_E);await settle()
  if check(game.fishing.stage!=game.fishing.Stage.IDLE,"E reaches rod mode"):
   check(game.fishing.first_person and walk.active and game.selected_view==game.PlayView.FIRST,"rod inherits first without discarding base preference")
   var rod_pose:=camera.global_transform
   var rod_fov:=camera.fov
   var rod_spot:Dictionary=game.fishing.spot.duplicate(true)
   check(game.fishing.ui.lens_status is Label and game.hud.field_toggle.disabled,"rod displays inherited mode, no second selector")
   for legacy_shortcut in [KEY_C,KEY_F7]:
    key(legacy_shortcut);await settle()
    check(game.selected_view==game.PlayView.FIRST and walk.active and game.fishing.first_person and game.fishing.stage==game.fishing.Stage.PREP and game.fishing.spot==rod_spot and camera.global_transform.is_equal_approx(rod_pose) and is_equal_approx(camera.fov,rod_fov),"legacy shortcut cannot change first-person rod camera "+str(legacy_shortcut))
   key(KEY_ESCAPE);await settle();first("rod cancel restores eye")
   check(not game.hud.field_toggle.disabled,"sole selector enabled again after rod closes")
 # No gameplay or save writing can toggle the selected preference.
 var pref:=ConfigFile.new()
 check(pref.load(game._view_path())==OK and int(pref.get_value("camera","selected",-1))==game.PlayView.FIRST,"separate view preference stored in isolated test profile")
 var h:Vector3=field.position
 choose(game.PlayView.THIRD);await settle()
 check(not walk.active and field.active and field.avatar.visible,"only selector permits exit from first")
 if not spots.is_empty():
  stand(spots[0].stand);field._update_prompt();key(KEY_E);await settle()
  if check(game.fishing.stage==game.fishing.Stage.PREP and not game.fishing.first_person,"third-person rod uses the selected third-person lens"):
   # Third person eases from the walking camera into the selected rod shot.
   # Let that authored motion settle before sampling the effect of the C input.
   for frame in 180:
    if not game._camera_dirty:break
    await process_frame
   var rod_pose:=camera.global_transform
   var rod_fov:=camera.fov
   var rod_target:Vector3=game._camera_target
   var rod_extent:float=game._camera_size
   for legacy_shortcut in [KEY_C,KEY_F7]:
    key(legacy_shortcut);await settle()
    check(game.selected_view==game.PlayView.THIRD and not game.fishing.first_person and game._camera_target.is_equal_approx(rod_target) and is_equal_approx(game._camera_size,rod_extent) and camera.global_transform.is_equal_approx(rod_pose) and is_equal_approx(camera.fov,rod_fov),"legacy shortcut cannot change third-person rod camera "+str(legacy_shortcut))
   key(KEY_ESCAPE);await settle()
   check(game.selected_view==game.PlayView.THIRD and field.active and not walk.active,"third-person rod cancellation returns to third")
 key(KEY_B);await settle();key(KEY_ESCAPE);await settle()
 check(game.selected_view==game.PlayView.THIRD and not walk.active and field.active,"third-person menu return remains third")
 choose(game.PlayView.OVERVIEW);await settle()
 key(KEY_F4);await settle();key(KEY_ESCAPE);await settle()
 check(game.selected_view==game.PlayView.OVERVIEW and not field.active and not walk.active,"overview menu return remains overview")
 choose(game.PlayView.FIRST)
 await settle()
 change_scene_to_file("res://scenes/main.tscn");await scene_changed;game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control;walk=field.first_person;camera=game.world.camera
 await settle()
 first("actual scene reload restores the explicitly chosen first-person mode")
 print("J18_VIEW_LOCK ",n-fail,"/",n)
 quit(int(fail>0))
