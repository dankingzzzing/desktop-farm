extends "res://tests/farm_field_art_review.gd"
## J14: production camera on authentic upgraded beds, then same-lens visual
## atlas across the 14 true crop meshes. Only isolated fixtures are modified.
const J14_STAGES:Array[float]=[.12,.63,1.]
var player:Node3D

func _initialize()->void:
 print("J14_CROP_PID ",OS.get_process_id())
 create_timer(310.).timeout.connect(func():quit(90))
 call_deferred("run")

func study(index:int,label:String)->void:
 var centre:=Layout.plot_center(index)
 var p:=centre+Vector2(.99,1.26 if index%6<3 else -1.26)
 player.position=Vector3(p.x,player.floor_height(p),p.y)
 player.velocity=Vector2.ZERO
 player.avatar.reset_feet()
 var target:Vector3=game.world.ground_position(centre)+Vector3.UP*.20
 var direction:Vector3=(player.position+Vector3.UP*1.12).direction_to(target)
 game._camera_yaw=rad_to_deg(atan2(-direction.x,-direction.z))
 player.first_person.pitch=-rad_to_deg(asin(direction.y))
 player.first_person.sync_camera()
 player._update_prompt()
 await settle(4)
 await snap(label)

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 photos=args.has("--j14-crop-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 tag="j14-"
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000;farm.seeds=60;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 farm.fields.state().upgrades["0"]={"level":3,"specialty":"quality"}
 farm.fields.state().upgrades["1"]={"level":5,"specialty":"giant"}
 for i in farm.plots.size():
  crop_at(i,"",0.)
 for i in [1,4,7,10]:crop_at(i,"cabbage",.80)
 if not farm.save_game():quit(4);return
 root.mode=Window.MODE_WINDOWED
 root.size=LENS
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);hud=game.hud;garden=game.world.garden
 player=game.field_control
 if not player.active:game.toggle_field_mode()
 if not player.first_person.active:player.first_person.toggle()
 main_view=root.get_camera_3d()
 check(player.first_person.active and main_view==game.world.camera,"production first-person camera")
 garden.tick(Vector4.ZERO)
 await study(0,"quality")
 await study(7,"cabbage")
 if player.first_person.active:player.first_person.leave()
 hud.hide()
 lens=Camera3D.new();lens.cull_mask=main_view.cull_mask
 game.add_child(lens)
 check((lens.cull_mask&128)==0,"same production render layers")
 await test_composition(J14_STAGES)
 main_view.make_current()
 print("J14_CROP_RESULT ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame
 quit(int(failures>0))
