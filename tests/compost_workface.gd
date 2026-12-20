extends SceneTree
const Guide:=preload("res://tests/established_farm.gd")
var farm:Node
var game:Node3D
var walk:Node3D
var bin:Node3D
var face:Node3D
var folder:=""
var photos:=false
var ok:=0
var bad:=0
func _initialize()->void:
 print("WORKFACE_PID ",OS.get_process_id())
 create_timer(100.).timeout.connect(func():quit(91))
 call_deferred("run")
func ck(value:bool,label:String)->bool:
 if value:ok+=1
 else:bad+=1;push_error("WORKFACE "+label)
 return value
func pause_frames()->void:
 for i in 4:await process_frame
func shoot(tag:String)->void:
 if not photos:return
 await pause_frames()
 await RenderingServer.frame_post_draw
 var picture:=root.get_texture().get_image()
 ck(not picture.is_empty() and picture.get_size()==root.size and picture.save_jpg(folder.path_join("workface-"+tag+".jpg"),.94)==OK,tag+" real frame")
func stocked()->int:
 var n:=0
 for item in face._scoops:
  n+=int(item.visible)
 return n
func aim(pos:Vector3)->void:
 var cam:Camera3D=game.world.camera
 var d:=cam.global_position.direction_to(pos)
 game._camera_yaw=rad_to_deg(atan2(-d.x,-d.z))
 walk.first_person.pitch=-rad_to_deg(asin(d.y))
 walk.first_person.sync_camera();walk._update_prompt()
func run()->void:
 farm=root.get_node("Farm")
 folder=farm.save_dir
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not folder.is_absolute_path() or not args.has("--save-dir="+folder) or folder==OS.get_user_data_dir() or not DirAccess.get_files_at(folder).is_empty() or not DirAccess.get_directories_at(folder).is_empty():quit(2);return
 photos=args.has("--workface-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 Guide.prepare(farm)
 farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=650.
 if photos:root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1280,800)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);farm.set_process(false)
 bin=game.world.homestead.compost_yard
 face=bin.get_node_or_null("CompostWorkface")
 if not ck(is_instance_valid(face),"attached readout"):quit(1);return
 ck(bin.get_meta("uses_cc0_shell",false),"uses the existing CC0 slatted bin")
 ck(face.find_children("*","CollisionObject3D",true,false).is_empty(),"no interaction/collision duplicates")
 var tissue:=face.get_node("FittedPailAndTrug") as MeshInstance3D
 ck(tissue.mesh.get_surface_count()==1,"single batched fixed surface")
 var outside:=0
 for leaf in face.find_children("*","MeshInstance3D",true,false):
  for p:Vector3 in leaf.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
   var d:Vector3=leaf.to_global(p)-bin.global_position
   if absf(d.x)>bin.DRESSING_HALF.x+.004 or absf(d.z)>bin.DRESSING_HALF.y+.004:outside+=1
 print("WORKFACE_OUTSIDE ",outside)
 ck(outside==0,"no added vertices outside reserved footprint")
 walk=game.field_control
 if not walk.active:game.toggle_field_mode()
 if not walk.first_person.active:
  var key:=InputEventKey.new();key.keycode=KEY_C;key.physical_keycode=KEY_C;key.pressed=true;game._input(key)
 var from:Vector3=bin.to_global(Vector3(.14,.0,1.92))
 var at:=Vector2(from.x,from.z)
 walk.position=Vector3(at.x,walk.floor_height(at),at.y)
 walk.airborne=false;walk.velocity=Vector2.ZERO;walk.avatar.reset_feet()
 walk.first_person.sync_camera()
 aim(bin.to_global(Vector3(0,.51,.23)))
 var camera:Camera3D=game.world.camera
 ck(walk.first_person.active and root.get_camera_3d()==camera,"ordinary first-person lens")
 ck(camera.is_position_in_frustum(face.to_global(face.PAIL)) and camera.is_position_in_frustum(face.to_global(face.TRUG)),"containers visible from service side")
 var px:=camera.unproject_position(face.to_global(face.PAIL+Vector3(-.10,.17,0))).distance_to(camera.unproject_position(face.to_global(face.PAIL+Vector3(.10,.17,0))))
 print("WORKFACE width of 20cm rim in pixels ",px)
 face.hide();await shoot("01-before");face.show()
 ck(not face._load.visible and stocked()==0,"empty means empty")
 await shoot("02-empty")
 farm.advance(30.1,false);farm.advance(30.1,false)
 ck(farm.collect_manure("poultry"),"real pen collection")
 await pause_frames()
 ck(face._raw_units==int(farm.compost_status().manure) and face._raw_units==2 and face._load.visible,"committed manure updates even when stage stays idle")
 await shoot("03-input")
 ck(farm.start_compost(),"real start")
 await pause_frames()
 ck(not face._load.visible and stocked()==0 and bin.visual_stage=="processing","paid cost removes only raw load")
 farm.advance(40.1,false)
 ck(bin.visual_stage=="ready" and stocked()==0,"maturity receipt visible synchronously without global changed or a render tick")
 await pause_frames()
 ck(stocked()==0 and bin.visual_stage=="ready","ready but unclaimed is not inventory")
 ck(farm.collect_compost(),"collect real ready batch");await pause_frames()
 ck(stocked()==2 and int(farm.compost_status().fertilizer)==2,"only after collection two portions show")
 await shoot("04-output")
 ck(not farm.collect_compost() and stocked()==2,"duplicate collection doesn't duplicate props")
 ck(farm.save_game() and farm.load_game(false,false),"can save/reload fixture")
 bin.update_from_farm()
 ck(stocked()==2 and face._raw_units==0,"restores stock from loaded farm")
 var prev_y:=-INF
 for n in range(1,9):
  face.apply_stock(n,mini(6,n))
  ck(face._load.position.y>prev_y and stocked()==mini(6,n),"capacity "+str(n))
  prev_y=face._load.position.y
 bin.update_from_farm()
 ck(stocked()==2 and face._raw_units==0 and farm.compost_status().fertilizer==2,"drawing alone cannot mint inventory")
 print("WORKFACE_RESULT ",ok,"/",ok+bad)
 game.queue_free();await process_frame;await process_frame
 quit(int(bad>0))
