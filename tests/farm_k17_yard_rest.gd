extends SceneTree
## South meadow tests normal paid Yard construction, actual foot traversal
## and player-requested sitting, not spawned furniture or a manipulated save.
const Yard=preload("res://scripts/farm_yard.gd")
const Land=preload("res://scripts/compact_land.gd")
# The J8 enlarged lapidary hall now occupies the old first suggestion (0,22).
const SLOT:=Vector2i(-6,22)
const START:=Vector2(-.50,11.6)
var farm:Node
var game:Node3D
var walk:Node3D
var camera:Camera3D
var studio:Control
var lens:Camera3D
var directory:=""
var photos:=false
var ok:=0
var bad:=0

func _initialize()->void:
 print("YARD_REST_PID ",OS.get_process_id())
 create_timer(160.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(value:bool,label:String)->bool:
 if value:ok+=1
 else:
  bad+=1
  push_error(label)
 return value

func key(code:Key)->void:
 var e:=InputEventKey.new()
 e.keycode=code;e.physical_keycode=code;e.pressed=true
 game._input(e)

func frames(n:=2)->void:
 for i in n:await process_frame

func snap(name:String)->void:
 if not photos:return
 await frames(4)
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 check(img!=null and not img.is_empty() and img.get_width()>850 and img.save_jpg(directory.path_join("yard-rest-"+name+".jpg"),.93)==OK,"saved actual "+name)

func review(show_review:bool)->void:
 if not photos:return
 if not show_review:
  camera.make_current()
  game.hud.show()
  return
 if lens==null:
  lens=Camera3D.new();lens.cull_mask=camera.cull_mask;lens.near=.04;lens.fov=48.
  game.add_child(lens)
 var at:Vector3=game.world.ground_position(Yard.center(SLOT))
 lens.look_at_from_position(at+Vector3(-3.20,3.65,4.90),at+Vector3(0,.08,-.72))
 lens.make_current()
 game.hud.hide()

func disk()->PackedByteArray:return FileAccess.get_file_as_bytes(directory.path_join("farm.json"))

func stand(at:Vector2)->void:
 walk.position=Vector3(at.x,walk.floor_height(at),at.y)
 walk.airborne=false;walk.velocity=Vector2.ZERO;walk.avatar.reset_feet()
 walk.step(Vector2.ZERO,1./60.)
 if walk.first_person.active:walk.first_person.sync_camera()

func flat()->Vector2:
 return Vector2(walk.position.x,walk.position.z)

func move(at:Vector2,dt:=1./60.)->void:
 var dx:=at-flat()
 var axis:=dx.normalized().rotated(deg_to_rad(game._camera_yaw))*clampf(dx.length()/.30,.08,1.)
 walk.step(Vector2(axis.x,-axis.y),dt)

func travel(at:Vector2)->bool:
 for i in 330:
  if flat().distance_to(at)<.06:
   for settle in 8:walk.step(Vector2.ZERO,1./60.)
   return flat().distance_to(at)<.12
  move(at)
 return false

func look(actual:Vector3)->void:
 var dir:=camera.global_position.direction_to(actual)
 game._camera_yaw=rad_to_deg(atan2(-dir.x,-dir.z))
 walk.first_person.pitch=-rad_to_deg(asin(dir.y))
 walk.first_person.sync_camera()
 walk._update_prompt()

func settle_rest()->void:
 for i in 34:walk.step(Vector2.ZERO,1./60.)

func run()->void:
 farm=root.get_node("Farm")
 directory=farm.save_dir
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not directory.is_absolute_path() or directory==OS.get_user_data_dir() or not args.has("--save-dir="+directory) or not DirAccess.dir_exists_absolute(directory) or not DirAccess.get_files_at(directory).is_empty() or not DirAccess.get_directories_at(directory).is_empty():quit(2);return
 photos=args.has("--yard-rest-photos") and DisplayServer.get_name()!="headless"
 if args.has("--yard-rest-photos") and not photos:quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1050
 farm.progress_data.xp=140
 farm.weather="sun";farm.weather_mode="sun";farm.minute=710.
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1440,900) if photos else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 walk=game.field_control;camera=game.world.camera;studio=game.building_editor.yard
 var footprint:=Yard.center(SLOT)
 check(footprint==Vector2(-4.5,16.5) and not Land.contains(footprint),"actual south meadow candidate is outside the desktop-only island")
 check(farm.yard.check_space.call(footprint,.375,true)=="" and farm.save_game(),"empty southern grass exists in the shipped world")
 review(true);await snap("01-empty-meadow");review(false)
 var cost:int=Yard.Plans.layout(farm.yard,"seat",SLOT,0).cost
 check(farm.yard.pave({SLOT:"stone"}).get("cost",-1)==2,"set up an ordinary legacy self-paved road")
 var wallet:int=farm.coins
 var road_state:=disk()
 check(farm.yard.build_plan("seat",SLOT,0).has("error") and farm.coins==wallet and disk()==road_state and farm.yard.cells.get(SLOT)=="stone","suggested spot does not overwrite an existing road or charge")
 check(farm.yard.pave({SLOT:""}).get("cost",0)==-2,"remove our disposable legacy obstruction using the actual refund rule")
 var unbuilt:=disk()
 key(KEY_G)
 if not check(studio.visible,"enter real Yard control from the game"):quit(4);return
 studio.catalog.tabs[5].pressed.emit()
 studio.select_plan("seat")
 await studio.stamp.suggest(studio)
 if not check(studio.stamp.pinned and studio.stamp.anchor==SLOT and studio.stamp.problem=="" and disk()==unbuilt and farm.coins==1050,"find true feasible south meadow without committing"):quit(4);return
 key(KEY_ENTER);await frames()
 if not check(farm.coins==1050-cost and farm.yard.cells.has(SLOT),"the normal blueprint is committed once and pays exact price"):quit(5);return
 key(KEY_G);await frames()
 if studio.visible:studio.close()
 var bought:Dictionary={}
 for row:Dictionary in farm.progress_data.decor:
  if row.key=="bench":bought=row;break
 if not check(not bought.is_empty(),"actual paid plan produced the legitimate movable bench"):quit(5);return
 var bench:Node3D=game.decorating.nodes[bought.id]
 var bpos:=Vector2(bought.x,bought.z)
 check(bench.is_visible_in_tree() and bench.get_meta("outer",false),"purchased bench is an actual outdoors prop on the extended terrain")
 review(true);await snap("02-built-meadow");review(false)
 var after_build:=disk()
 var after_buy:int=farm.coins
 if not walk.active:game.toggle_field_mode()
 stand(START);key(KEY_C)
 if not check(walk.first_person.active,"first person enters near the real approach from the old spine"):quit(5);return
 look(bench.global_position+Vector3.UP*.60)
 check(walk._interactable.get("kind","")!="yard_rest","not offered from the back or distant road")
 if not check(travel(Vector2(-.53,16.48)) and travel(footprint) and travel(bpos+Vector2(0.,1.34)),"walk from old path around bench and flowers without a jump: "+str(flat())):quit(5);return
 var stance:=walk.global_position
 look(bench.to_global(Vector3(0.,.60,.13)))
 if not check(walk._interactable.get("kind","")=="yard_rest" and walk._interactable.get("id",-1)==bought.id,"target the actual placed bench, not set dressing"):quit(5);return
 await snap("03-approach")
 var standing_eye:=camera.global_position
 var old_yaw:float=game._camera_yaw
 key(KEY_E);settle_rest()
 check(walk.rest.active() and not walk.first_person._reticle.visible and walk.global_position==stance and not walk._can_accept_jump(),"E sits without teleporting or allowing ground jump")
 check(camera.global_position.distance_to(bench.to_global(walk.rest.SEAT_EYE))<.006 and (-camera.global_basis.z).dot(bench.global_basis.z)> .99,"the seated lens uses the actual bench and faces its open front")
 check(camera.global_position.distance_to(standing_eye)>.8 and walk.prompt_text.text.contains("起身"),"seated pose has its own meaningful viewpoint and clear exit")
 check(game.hud.control_hint.text.contains("庭院休憩") and not game.hud.control_hint.text.contains("漫步") and not (game.hud.toast.visible and game.hud.toast_label.text.contains("空格跳跃")),"rest HUD no longer advertises walking/jumping")
 await snap("04-view-from-seat")
 key(KEY_E)
 check(not walk.rest.active() and walk.first_person._reticle.visible and camera.global_position.distance_to(standing_eye)<.006 and absf(angle_difference(deg_to_rad(game._camera_yaw),deg_to_rad(old_yaw)))<.007 and game.hud.control_hint.text.contains("漫步"),"E stands up and restores exact previous eye/aim and controls")
 key(KEY_E);settle_rest()
 walk.step(Vector2(.8,0.),1./60.)
 check(not walk.rest.active() and flat().distance_to(Vector2(stance.x,stance.z))>.0001,"moving gets up without an input lock")
 stand(Vector2(stance.x,stance.z));look(bench.to_global(Vector3(0.,.60,.13)))
 key(KEY_E);settle_rest();key(KEY_C)
 check(not walk.first_person.active and not walk.rest.active(),"changing view clears sitting")
 key(KEY_C);look(bench.to_global(Vector3(0.,.60,.13)));key(KEY_E);settle_rest()
 check(walk.rest.active() and farm.coins==after_buy and disk()==after_build,"sitting/walking and view switching are free and session-local")
 key(KEY_F7)
 check(not walk.active and not walk.first_person.active and not walk.rest.active(),"F7 releases camera and seating before observation")
 key(KEY_F7);key(KEY_C);look(bench.to_global(Vector3(0.,.60,.13)));key(KEY_E);settle_rest()
 check(walk.rest.active(),"re-entering returns to a genuinely usable seat")
 key(KEY_F8);await frames()
 check(game.desktop_mode and not walk.rest.active() and not bench.is_visible_in_tree(),"F8 leaves the seat and hides the outer bench with its actual terrain")
 key(KEY_F8);await frames()
 if not walk.active:key(KEY_F7)
 if not walk.first_person.active:key(KEY_C)
 stand(Vector2(stance.x,stance.z));look(bench.to_global(Vector3(0.,.60,.13)));key(KEY_E);settle_rest()
 check(not game.desktop_mode and walk.rest.active(),"return to full farm restores ordinary sit at the existing bench")
 check(farm.journey.remove_decor(bought.id),"remove the placed bench through ordinary Yard logic")
 walk.step(Vector2.ZERO,1./60.);await frames()
 check(not walk.rest.active() and walk.first_person._reticle.visible and not game.decorating.nodes.has(bought.id),"removing the active bench recovers normal lens without a ghost")
 stand(Vector2(-10.5705,-27.9144))
 check(walk.shore.floating() and not walk.rest.allowed() and not walk.rest.active(),"a real wet-state body cannot sit")
 walk.shore.return_to_bank()
 print("YARD_REST_RESULT ",ok,"/",ok+bad)
 game.queue_free();await frames();quit(int(bad>0))
