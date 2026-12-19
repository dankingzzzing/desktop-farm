extends SceneTree
## Real entry and real controller WASD axis; initial stances are setup only.
const W=preload("res://scripts/wilds_terrain.gd")
const R=preload("res://scripts/valley_stream.gd")
const L=preload("res://scripts/ranch_layout.gd")
const A_DRY:=Vector2(-5.406,-26.067)
const A_WADE:=Vector2(-6.494,-28.036)
const A_FLOAT:=Vector2(-7.099,-29.130)
const B_DRY:=Vector2(-10.075,-24.419)
const B_WADE:=Vector2(-10.391,-26.647)
const C_DRY:=Vector2(-14.607,-1.413)
const C_WADE:=Vector2(-15.475,-.747)
var f:Node
var game:Node3D
var walker:Node3D
var camera:Camera3D
var water:RefCounted
var checks:=0
var failures:=0
var folder:=""
var capture:=false
var samples:Array[Vector2]=[]

func _initialize()->void:
 print("SHORE_WALK_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func key(code:Key)->void:
 var event:=InputEventKey.new()
 event.pressed=true
 event.keycode=code
 event.physical_keycode=code
 game._input(event)

func flat()->Vector2:
 return Vector2(walker.position.x,walker.position.z)

func stand(at:Vector2)->void:
 walker.position=Vector3(at.x,walker.floor_height(at),at.y)
 walker.velocity=Vector2.ZERO
 walker.avatar.reset_feet()
 walker.step(Vector2.ZERO,.017)
 if walker.first_person.active:walker.first_person.sync_camera()

func face(direction:Vector2)->void:
 game._camera_yaw=rad_to_deg(atan2(-direction.x,-direction.y))
 walker.first_person.pitch=20.
 if walker.first_person.active:walker.first_person.sync_camera()

func move(dir:Vector2,dt:float,strength:=1.)->void:
 var axis:=dir.normalized().rotated(deg_to_rad(game._camera_yaw))*strength
 walker.step(Vector2(axis.x,-axis.y),dt)

func drive(goal:Vector2,fps:float)->bool:
 var dt:=1./fps
 var delta:=flat().distance_to(goal)
 var remaining:=ceili(8.*fps)
 while delta>.036 and remaining>0:
  var stride:float=clampf(delta/.33,.10,1.)
  var old:=walker.position
  move(goal-flat(),dt,stride)
  if not walker.position.is_finite() or not camera.global_position.is_finite() or absf(walker.position.y-old.y)>.20:return false
  delta=flat().distance_to(goal)
  remaining-=1
 for i in ceili(fps*.22):walker.step(Vector2.ZERO,dt)
 return flat().distance_to(goal)<.093

func shot(name:String)->void:
 if not capture:return
 for i in 9:await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image!=null and not image.is_empty() and image.get_width()>850 and image.save_jpg(folder.path_join(name+".jpg"),.92)==OK,"RTX proof "+name)

func shore_route(id:String,from:Vector2,to:Vector2,fps:float)->void:
 stand(from)
 face(from.direction_to(to))
 check(water.mode==water.DRY and walker.first_person.active,id+" grass entry")
 check(drive(to,fps) and water.mode==water.WADE,id+" enters same shore via actual motion")
 var p:Dictionary=water.state_at(flat())
 check(p.get("depth",0.)>.20 and p.depth<=.32 and absf(walker.position.y-p.bed)<.034,id+" actual feet follow wet bed %s / %s / %s"%[str(flat()),str(walker.position.y),str(p)])
 check(camera.global_position.y>p.surface+.75 and not walker._can_accept_jump(),id+" eyes above water, no ground jump")
 if id=="creek":await shot("shore-03-creek-wade")
 if id=="lake-a-60":await shot("shore-01-lake-wade")
 check(drive(from,fps) and water.mode==water.DRY,id+" returns by walking, not teleporting")
 check(walker._can_accept_jump() and walker.first_person.active and is_equal_approx(camera.global_position.y,walker.position.y+walker.first_person.EYE_HEIGHT),id+" normal lens and controls restore")

func run()->void:
 f=root.get_node("Farm");folder=f.save_dir
 var args:=Array(OS.get_cmdline_user_args())
 if not f.test_mode or not folder.is_absolute_path() or folder==OS.get_user_data_dir() or not args.has("--save-dir="+folder) or not DirAccess.dir_exists_absolute(folder) or not DirAccess.get_files_at(folder).is_empty() or not DirAccess.get_directories_at(folder).is_empty():
  quit(2);return
 capture=DisplayServer.get_name()!="headless" and args.has("--shore-shots")
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 walker=game.field_control
 camera=game.world.camera;water=walker.shore
 f.weather="sun";f.weather_mode="sun";f.minute=690.
 check(f.save_game(),"disposable snapshot before physical traversal")
 var initial:PackedByteArray=FileAccess.get_file_as_bytes(folder.path_join("farm.json"))
 var gold:int=f.coins
 var seeds:int=f.seeds
 if not walker.active:game.toggle_field_mode()
 key(KEY_C)
 for fps:float in [30.,60.,144.]:
  await shore_route("lake-a-%d"%int(fps),A_DRY,A_WADE,fps)
  samples.append(flat())
 check(samples[0].distance_to(samples[1])<=.14 and samples[1].distance_to(samples[2])<=.14,"stable return endpoint at 30/60/144")
 await shore_route("lake-b",B_DRY,B_WADE,60.)
 await shore_route("creek",C_DRY,C_WADE,60.)
 stand(C_DRY)
 face(C_DRY.direction_to(C_WADE))
 check(drive(C_WADE,60.),"legitimate creek foot trail")
 for i in 55:move(C_DRY.direction_to(C_WADE),1./60.)
 check(water.mode==water.WADE and water.state_at(flat()).depth<=water.MAX_CREEK_DEPTH,"creek middle rejected; do not sneak a swimming crossing")
 check(drive(C_DRY,60.) and water.mode==water.DRY,"backtrack after blocked creek route")
 stand(A_DRY)
 face(A_DRY.direction_to(A_FLOAT))
 check(drive(A_FLOAT,60.) and water.mode==water.SWIM and not walker.airborne,"continuous dry → wade → float")
 var afloat:Dictionary=water.state_at(flat())
 check(camera.global_position.y-afloat.surface>=.266 and camera.global_position.y-afloat.surface<.33,"bounded surface eye, no below-water camera")
 var frozen:=walker.position
 f.paused=true
 move(Vector2.RIGHT,0.)
 f.paused=false
 check(walker.position==frozen and water.floating(),"pause does not drain or float away")
 key(KEY_E);key(KEY_F);key(KEY_SPACE);key(KEY_R)
 check(game.fishing.stage==game.fishing.Stage.IDLE and game.world.lake_harbor.field==null and not walker.riding.busy() and not walker.airborne and walker.first_person.active,"no boat, fishing, mount or jump while swimming")
 var gesture=walker.avatar.gestures
 var hand:Node3D=gesture._gloves[0]
 var wrist:=hand.position
 for i in 16:move(A_DRY.direction_to(A_FLOAT),1./60.)
 check(gesture._sleeves.visible and wrist.distance_to(hand.position)>.001,"actual first-person gloves stroke at float height")
 await shot("shore-02-lake-swim")
 for i in 72:move(A_DRY.direction_to(A_FLOAT),1./60.)
 check(water.floating() and water.state_at(flat()).depth<=water.MAX_POOL_DEPTH and W.signed_shore(flat())>=-3.17,"lake route ends before open deep water")
 key(KEY_C)
 check(not walker.first_person.active and water.floating(),"C changes view, not flotation")
 key(KEY_C)
 check(drive(A_DRY,60.) and water.mode==water.DRY,"normal controls can exit the bounded float path")
 await shot("shore-04-returned-bank")
 check(drive(A_FLOAT,60.) and water.floating(),"return-to-view fixture floats")
 key(KEY_F7)
 check(not walker.active and not water.wet() and not W.in_lake_margin(flat(),.48),"F7 goes to previously verified dry shore")
 key(KEY_F7)
 check(walker.active and not water.wet(),"walk view resumes on land")
 stand(A_DRY)
 face(A_DRY.direction_to(A_FLOAT))
 check(drive(A_FLOAT,60.) and water.floating() and water.last_dry.distance_to(A_DRY)<.60,"recent dry support is remembered")
 var last:Vector2=water.last_dry
 # Substitute an ordinary layout blocker through the production collision
 # index. It covers both the recent point and A's nearby reserved anchor.
 var blocked:=Rect2(A_DRY-Vector2(.64,.64),Vector2(1.28,1.28))
 walker._add_solid(blocked)
 check(not water._standable_bank(last),"occupied last dry is rejected, not trusted")
 key(KEY_F8)
 check(game.desktop_mode and not walker.active and not water.wet() and not blocked.has_point(flat()) and water._standable_bank(flat()),"F8 selects another verified dry bank")
 key(KEY_F8)
 if not walker.active:key(KEY_F7)
 walker.refresh_solids()
 check(not game.desktop_mode and walker.active and not water.wet(),"standalone view returns on foot without water state")
 var boat:Vector3=game.world.lake_harbor.board_point()
 stand(Vector2(boat.x,boat.z))
 check(water.mode==water.DRY and is_equal_approx(walker.position.y,boat.y) and water.state_at(flat()).is_empty(),"pier land support is prioritized over deep water beneath")
 check(not walker._clear(L.POND_CENTRE,L.POND_CENTRE+Vector2(.1,0.)),"pond unchanged")
 check(not walker._clear(W.LAKE_CENTRE,W.LAKE_CENTRE+Vector2(.1,0.)),"unapproved lake water remains blocked")
 check(f.coins==gold and f.seeds==seeds and FileAccess.get_file_as_bytes(folder.path_join("farm.json"))==initial,"all water motion is session-local, no balances/seed/save changes")
 print("SHORE_WALK_RESULT ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
