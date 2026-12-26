extends SceneTree
## Native-only material A/B. Supply the K23 water.gdshader from revision
## 601466e via --surface-control=<absolute file>, and an empty test save.
var passes:=0
var checks:=0
func test(v:bool,n:String)->void:
 checks+=1
 if v:passes+=1
 else:push_error(n)

func _initialize()->void:
 call_deferred("run")

func snap(label:String,folder:String)->Image:
 for i in 6:await process_frame
 await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image()
 test(im!=null and not im.is_empty() and im.save_png(folder.path_join(label+".png"))==OK,label+" saved actual game frame")
 return im

func run()->void:
 var farm:Node=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 var old:=""
 for a:String in args:
  if a.begins_with("--surface-control="):old=a.trim_prefix("--surface-control=")
 if not farm.test_mode or not args.has("--save-dir="+farm.save_dir) or not farm.save_dir.is_absolute_path() or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty() or DisplayServer.get_name()=="headless" or not old.is_absolute_path():quit(2);return
 var code:=FileAccess.get_file_as_string(old)
 if not code.contains("float brush_crest=") or code.contains("fishing_contact"):quit(3);return
 var game:Node3D=load("res://scenes/main.tscn").instantiate();root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 var rod:Node3D=game.fishing
 var shore:Dictionary=rod.spots[0]
 var field:Node3D=game.field_control
 field.position=shore.stand;field.avatar.reset_feet()
 rod.rng.seed=339113
 game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 rod.start(shore);rod.select_method("float")
 rod.begin_charge();rod.cast_power=rod.target_power();rod.release_cast()
 for i in 132:rod._step_line(1./60.)
 rod.update_framing()
 test(rod.first_person and rod.stage==rod.Stage.WAIT and not rod.cast_wake.visible and is_zero_approx(rod.cast_wake.surface_radius),"real quiet first-person waiting camera")
 var world:Node3D=game.world
 world._clock=8.2;world.tick(0.)
 var pipe:MeshInstance3D=world.pond_surface
 var live:ShaderMaterial=world.water_material
 var control:=ShaderMaterial.new();var sh:=Shader.new();sh.code=code;control.shader=sh
 for uniform_item:Dictionary in sh.get_shader_uniform_list():
  var value:Variant=live.get_shader_parameter(uniform_item.name)
  if value!=null:control.set_shader_parameter(uniform_item.name,value)
 var cam:Transform3D=world.camera.global_transform
 var time:float=live.get_shader_parameter("breeze_time")
 paused=true
 pipe.material_override=control
 await snap("01-k23-quiet",farm.save_dir)
 pipe.material_override=live
 await snap("02-k24-quiet",farm.save_dir)
 pipe.material_override=control
 await snap("03-control-repeat",farm.save_dir)
 pipe.material_override=live
 test(live.get_shader_parameter("breeze_time")==time and cam.is_equal_approx(world.camera.global_transform),"camera, lighting clock and gameplay held across A/B/A")
 print("K24_CREEK_AB ",passes,"/",checks," PID ",OS.get_process_id()," CAM ",cam.origin," SIZE ",root.get_texture().get_size())
 paused=false;game.queue_free();await process_frame;await process_frame
 quit(int(checks!=passes))
