extends SceneTree
## Standalone production R10 contract: authored pipes, real viewport input,
## durable water dispatch, physical valve and non-focus private screenshots.
const Grid=preload("res://scripts/farm_pipe_grid.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const Flow=preload("res://scripts/farm_irrigation_flow.gd")
const READY_BED:=2
const DRY_BED:=0
const HEAD:=Vector2i(5,0)
const FAR_HEAD:=Vector2i(1,0)
var game:Node3D
var farm:Node
var walk:Node3D
var live:Camera3D
var photo:Camera3D
var editor:Node3D
var devices:Node3D
var save_path:=""
var photos:=false
var baseline:=false
var checks:=0
var failures:=0
var events:Array[Array]=[]
var receipts:Array[int]=[]

func _initialize()->void:
 print("PIPE_LIVE_PID ",OS.get_process_id())
 create_timer(172.).timeout.connect(func():quit(90))
 call_deferred("run")

func verify(ok:bool,label:String)->bool:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 return ok

func frames(n:=2)->void:
 for i in n:await process_frame

func snap(name:String)->void:
 if not photos:return
 await frames(3)
 await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image()
 verify(im!=null and not im.is_empty() and im.get_width()>=900 and im.save_jpg(save_path.path_join("pipe-live-"+name+".jpg"),.92)==OK,"native evidence "+name)

func key(code:Key)->void:
 var e:=InputEventKey.new()
 e.keycode=code;e.physical_keycode=code;e.pressed=true
 game._input(e)

func xy(cell:Vector2i)->Vector2:
 return editor.camera.unproject_position(Grid.point(game.world,0,cell))

func hover(cell:Vector2i)->void:
 var e:=InputEventMouseMotion.new()
 e.position=xy(cell)
 game._input(e)

func click(cell:Vector2i)->void:
 var e:=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT;e.position=xy(cell);e.pressed=true
 game._input(e)

func bytes()->PackedByteArray:
 return FileAccess.get_file_as_bytes(save_path.path_join("farm.json"))

func network()->Dictionary:
 return farm.irrigation_network_state(0)

func stand(at:Vector2)->void:
 walk.position=Vector3(at.x,walk.floor_height(at),at.y)
 walk.velocity=Vector2.ZERO;walk.airborne=false
 walk.avatar.reset_feet()
 walk.step(Vector2.ZERO,1./60.)
 if walk.first_person.active:walk.first_person.sync_camera()

func dry(index:int)->void:
 var plot:Dictionary=farm.plots[index]
 plot.merge({"crop":"carrot","progress":.31,"moisture":0.,"waters":0,"watered":false,"style":0,"reserve":0,"weeds":false,"pests":false},true)
 plot.erase("result")
 plot.erase("planted_at")

func tick()->void:
 farm.advance(farm.automation.INTERVAL+.2,false)

func aim_valve(point:Vector3)->bool:
 for angle in range(0,360,30):
  var foot:=Vector2(point.x,point.z)+Vector2.from_angle(deg_to_rad(float(angle)))*1.65
  var level:float=walk.floor_height(foot)
  if not walk._clear(foot,foot+Vector2(.1,.03),level):continue
  stand(foot)
  var ray:=live.global_position.direction_to(point)
  game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
  walk.first_person.pitch=-rad_to_deg(asin(ray.y))
  walk.first_person.sync_camera()
  walk._update_prompt()
  if walk._interactable.get("kind")=="irrigation_valve" and walk._interactable.get("id")==0 and walk.prompt.visible:return true
 return false

func replay_now(fx:Node3D)->void:
 if not is_instance_valid(fx):return
 fx.set_process(false)
 fx._process(maxf(0.,fx._arrive+Flow.JET_TRAVEL*.66-fx._elapsed))

func visible_count(fx:Node3D)->int:
 if not is_instance_valid(fx):return 0
 var n:=0
 for label in ["PipeFlow","JetStrands","WaterBeads","WetSplash"]:
  var mesh:=fx.get_node_or_null(label) as MultiMeshInstance3D
  if mesh:n+=mesh.multimesh.visible_instance_count
 return n

func camera_plants()->void:
 if not photos:return
 var a:=Grid.nozzle(game.world,0,FAR_HEAD)
 var b:=Grid.nozzle(game.world,0,HEAD)
 var target:Vector3=(a+b)*.5+Vector3(0,.16,.40)
 if not is_instance_valid(photo):
  photo=Camera3D.new()
  photo.cull_mask=live.cull_mask
  photo.near=.04;photo.fov=51.
  game.add_child(photo)
 # From the open dividing lane south of the two nozzles. The north side
 # would put the lens behind a service building's roof.
 photo.look_at_from_position(target+Vector3(-.58,3.80,4.32),target)
 game.hud.hide();walk.prompt.hide();walk.first_person._reticle.hide()
 photo.make_current()

func restore_lens()->void:
 live.make_current()
 game.hud.show()
 if walk.first_person.active:walk.first_person.sync_camera()

func visually_distinct(tool:String,allowed:bool)->bool:
 var ghost:=editor.preview.get_node_or_null("PipeConstructionGhost") as MeshInstance3D
 return is_instance_valid(ghost) and ghost.is_visible_in_tree() and ghost.mesh!=null and ghost.get_meta("proposal_tool","")==tool and bool(ghost.get_meta("proposal_legal",not allowed))==allowed

func exclusive_branch(role:String)->bool:
 var art:=editor.get_node_or_null("PipeRoutePreview") as MeshInstance3D
 if not is_instance_valid(art):return false
 var edges:Dictionary=art.get_meta("route_edges",{})
 return art.is_visible_in_tree() and art.mesh!=null and edges.get("1:0>2:0","")==role and not edges.has("5:0>6:0") and not edges.has("6:0>6:1") and edges.values().all(func(v):return v==role)

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 save_path=farm.save_dir
 if not farm.test_mode or not save_path.is_absolute_path() or save_path==OS.get_user_data_dir() or not args.has("--save-dir="+save_path) or not DirAccess.dir_exists_absolute(save_path) or not DirAccess.get_files_at(save_path).is_empty() or not DirAccess.get_directories_at(save_path).is_empty():quit(2);return
 photos=args.has("--pipe-live-photos") and DisplayServer.get_name()!="headless"
 baseline=args.has("--pipe-live-baseline")
 if args.has("--pipe-live-photos") and not photos:quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=350;farm.weather="sun";farm.weather_mode="sun";farm.minute=675.
 farm.automation_action.connect(func(kind:String,index:int):events.append([kind,index]))
 farm.irrigation_changed.connect(func(section:int):receipts.append(section))
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1440,900) if photos else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 walk=game.field_control;live=game.world.camera;editor=game.pipe_editor
 devices=game.world.garden.automation_world
 for id in range(3):dry(id)
 verify(farm.save_game(),"isolated, existing dry crops saved explicitly")
 var original:=bytes()
 var pose:=live.global_transform
 var player_at:=walk.global_position
 if not verify(game.open_pipe_editor(0),"open real pipe editor"):quit(4);return
 await frames()
 hover(Vector2i(6,1))
 verify(editor.preview._last_cells.has(Grid.SOURCE) and editor.preview._last_cells.has(Vector2i(6,1)) and editor.preview._last_valid,"viewport hover shows real inlet coupling, before paying")
 if not baseline:verify(visually_distinct("pipe",true),"actual legal preview mesh declares pipe shape and legal state")
 await snap("01-legal-hover")
 hover(Vector2i(3,1))
 verify(not editor.preview._last_valid and editor.cell==Vector2i(3,1),"actual viewport hover on crop produces invalid state")
 if not baseline:verify(visually_distinct("pipe",false),"actual blocked crop renders a separate invalid marker")
 await snap("02-blocked-hover")
 click(Vector2i(3,1));click(Grid.SOURCE)
 verify(farm.coins==350 and bytes()==original and not network().active and events.is_empty() and receipts.is_empty(),"hover and invalid clicks cannot spend, persist, water, or switch away from stock network")
 for at in [Vector2i(6,1),Vector2i(6,0),HEAD,FAR_HEAD]:
  click(at)
 key(KEY_2);hover(HEAD)
 if not baseline:verify(visually_distinct("nozzle",true),"legal nozzle preview is its own tool shape")
 click(HEAD);click(FAR_HEAD)
 verify(farm.coins==310 and network().pipes.size()==4 and network().nozzles.size()==2 and bytes()!=original,"four paid pipes and two paid nozzles written once by real viewport")
 verify(network().wet==[READY_BED] and not network().open and not network().connected.has("1:0"),"one joined and one physically disconnected outlet; first authored line stays closed")
 await snap("03-built-split")
 key(KEY_ESCAPE)
 verify(not editor.active and root.get_camera_3d()==live and live.global_transform.is_equal_approx(pose) and walk.global_position==player_at,"close restores original scene and game position")
 verify(farm.set_automation_option(0,"water",true),"enable normal scheduled watering")
 tick();await frames()
 verify(events.is_empty() and not is_instance_valid(devices.irrigation_target_flow(0,READY_BED)),"closed joined hose produces neither receipt nor particle actor")
 if not walk.active:game.toggle_field_mode()
 key(KEY_C)
 var handle:Vector3=devices.irrigation_valve_position(0)
 if not verify(walk.first_person.active and handle.is_finite() and aim_valve(handle),"first-person ray actually finds the custom brass valve"):quit(5);return
 await snap("04-valve-closed")
 key(KEY_E)
 verify(network().open and walk.first_person.active and not game.hud.modal_open() and events.is_empty(),"E opens custom handle only; no imaginary immediate watering")
 tick();await frames()
 var fx:Node3D=devices.irrigation_target_flow(0,READY_BED)
 var actor:Node3D=devices.irrigation_pipe(0)
 if not verify(is_instance_valid(fx) and fx.is_playing() and actor.get_meta("last_work_indices",PackedInt32Array())==PackedInt32Array([READY_BED]),"only real committed connected outlet starts"):quit(5);return
 replay_now(fx)
 verify(events==[["water",READY_BED]] and visible_count(fx)>0 and not is_instance_valid(devices.irrigation_target_flow(0,DRY_BED)) and int(farm.plots[DRY_BED].waters)==0,"same scheduler cannot wet or render disconnected head")
 var settled:Array=Array(fx.target_points())
 var bed:=Layout.plot_center(READY_BED)
 verify(settled.size()==1 and Vector2(settled[0].x,settled[0].z).distance_to(bed)<.12,"first visible jet lands at exact planted bed")
 camera_plants();await snap("05-connected-flow")
 restore_lens()
 verify(aim_valve(handle),"same physical valve still targetable during active spray")
 var crop_after:Dictionary=farm.plots[READY_BED].duplicate(true)
 key(KEY_E)
 verify(not network().open and not fx.is_playing() and visible_count(fx)==0 and fx.target_points().is_empty() and farm.plots[READY_BED]==crop_after,"close flushes the actual custom jet pools immediately, retains committed moisture")
 camera_plants();await snap("06-closed-no-flow")
 restore_lens()
 var before_buy:=bytes()
 verify(game.open_pipe_editor(0),"reopen the same built field from actual dry walk")
 key(KEY_1)
 for at in [Vector2i(4,0),Vector2i(3,0),Vector2i(2,0)]:
  hover(at)
  if at==Vector2i(2,0):
   verify(network().wet==[READY_BED] and editor._diagnostic.gained.has(DRY_BED),"terminal hover predicts newly linked head but has not changed the pipe")
   if not baseline:verify(exclusive_branch("gain"),"only the newly supplied branch gains a route; shared healthy sections do not")
   await snap("07-connect-ghost")
  click(at)
 verify(farm.coins==292 and network().wet==[0,2] and bytes()!=before_buy,"committed completion changes topology and bills only three actual parts")
 var stable:=bytes()
 key(KEY_3);hover(Vector2i(2,0))
 verify(editor._diagnostic.lost.has(DRY_BED) and network().wet==[0,2] and stable==bytes(),"demolition hover predicts only the bed it would disconnect")
 if not baseline:verify(exclusive_branch("loss") and visually_distinct("remove",true),"only the lost branch gets dashed loss paint and a separate safe removal silhouette")
 await snap("08-cut-ghost")
 click(Vector2i(2,0))
 verify(network().wet==[READY_BED] and network().nozzles.size()==2 and farm.coins==292 and bytes()!=stable,"committed cut keeps nozzle but changes coverage, never invents refund")
 key(KEY_ESCAPE)
 await water_entry()
 live.make_current()
 print("PIPE_LIVE_RESULT ",checks-failures,"/",checks)
 game.queue_free();await frames();quit(int(failures>0))

func water_entry()->void:
 var wallet:int=farm.coins
 var start:=bytes()
 if not walk.first_person.active:key(KEY_C)
 stand(Vector2(-10.5705,-27.9144))
 if not verify(walk.shore.floating() and walk.first_person.active,"wading guard checked from actual buoyant position"):return
 var pose:=live.global_transform
 var position:Vector3=walk.global_position
 var opened:bool=game.open_pipe_editor(0)
 if opened:editor.close()
 if baseline:print("PIPE_LIVE_BASELINE wet opened=",opened)
 verify((baseline or not opened) and root.get_camera_3d()==live and walk.global_position==position and walk.shore.floating() and live.global_transform.is_equal_approx(pose),"wet entry leaves swimming state and main camera untouched")
 walk.shore.return_to_bank()
 var harbor:Node3D=game.world.lake_harbor
 var pier:Vector3=harbor.board_point()
 stand(Vector2(pier.x,pier.z))
 harbor.board(walk)
 if not verify(harbor.field==walk and not walk.shore.wet(),"boat guard tested from genuine seated state"):return
 pose=live.global_transform;position=walk.global_position
 opened=game.open_pipe_editor(0)
 if opened:editor.close()
 if baseline:print("PIPE_LIVE_BASELINE aboard opened=",opened)
 verify((baseline or not opened) and harbor.field==walk and root.get_camera_3d()==live and walk.global_position==position and live.global_transform.is_equal_approx(pose) and wallet==farm.coins and start==bytes(),"seated entry leaves boat/money/save alone")
 harbor.disembark(true)
