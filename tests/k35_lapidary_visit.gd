extends "res://tests/k33_integrated_visit.gd"
## K35: same collision-resolved farm walk in both revisions, two native sizes.
## No specimen, camera or save is injected after the established farm starts.
var prior := false
var stages := 0
var prefix := ""
var before_pos:Vector3

func _initialize()->void:
 print("K35_VISIT_PID ",OS.get_process_id())
 create_timer(145.).timeout.connect(func():quit(90))
 call_deferred("run")

func record(name_:String)->void:
 var camera:=root.get_camera_3d()
 print("K35_FRAME ",name_," size=",root.size," pose=",camera.global_transform," fov=",camera.fov)
 await shot(prefix+name_)
 stages+=1

func desk_metrics()->void:
 var card:=node(game,"LapidaryFieldNotes")
 if not checked(card!=null,"desk paper exists"):return
 var scale_:float=float(root.size.x)/root.get_visible_rect().size.x
 var px:float=bounds(card).size.x*scale_
 print("K35_DESK pixels=",px," scale=",scale_)
 if not prior:check(px>=290 and px<=root.size.x*.49,"paper is readable and leaves the physical bench in view")

func no_spoilers()->void:
 var txt:=visible_text(field.lapidary_desk)
 if not prior:check(not ("碧水眼" in txt) and not ("长纹标本" in txt) and not ("纹理鲜明" in txt) and not ("二等" in txt),"no unlocked name or grading before the appraisal")

func rough_framing()->void:
 if prior:return
 var station:Node3D=game.world.find_child("LapidaryWorkshop",true,false)
 var guide:=station.find_child("ManualCutGuide",true,false) as Node3D
 if not checked(guide!=null and guide.is_visible_in_tree(),"player sees a real manual saw on the rough workbench"):return
 var limit:=bounds(node(game,"LapidaryFieldNotes")).position.x
 var viewport_size:=root.get_visible_rect().size
 var screen:=Rect2(Vector2.ZERO,Vector2(limit,viewport_size.y)).grow(-maxf(8.,viewport_size.x*.018))
 var cam:=root.get_camera_3d()
 var meshes:=0
 var corners:=0
 for holder:Node3D in [guide,station.live_piece]:
  for mesh:MeshInstance3D in holder.find_children("*","MeshInstance3D",true,false):
   if mesh.mesh==null or not mesh.is_visible_in_tree():continue
   meshes+=1
   var b:=mesh.get_aabb()
   for j in 8:
    var p:=mesh.to_global(b.get_endpoint(j))
    if not cam.is_position_behind(p) and screen.has_point(cam.unproject_position(p)):corners+=1
 print("K35_SAW_FRAMING ",meshes," objects ",corners,"/",meshes*8," projected corners clear")
 check(meshes>=2 and corners==meshes*8,"complete stone and moving saw project inside unobstructed world area, with margins")

func left_(p:Vector2,down:bool)->void:
 var e:=InputEventMouseButton.new()
 e.position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
 root.push_input(e,true)

func stroke()->bool:
 if prior:return await click_named(game,"CutStone")
 var button:=node(game,"CutStone") as Button
 if not checked(is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled,"working saw button visible after choosing a face"):return false
 var anc:=button.get_parent()
 while anc and not (anc is ScrollContainer):anc=anc.get_parent()
 if anc:anc.ensure_control_visible(button);await settle(4)
 var p:=bounds(button).get_center()
 if not checked(root.get_visible_rect().has_point(p) and (not anc or bounds(anc).has_point(p)),"saw handle can be pressed at its real hit target"):return false
 var before:Dictionary=farm.lapidary.snapshot()
 var wallet:int=farm.coins
 var bytes:=save_bytes()
 left_(p,true);await create_timer(.18).timeout;left_(p,false);await settle(3)
 check(before==farm.lapidary.snapshot() and wallet==farm.coins and save_bytes()==bytes,"release early cancels cutting with original stone, wallet and disk intact")
 left_(p,true)
 await create_timer(.30).timeout
 check(before==farm.lapidary.snapshot() and save_bytes()==bytes,"midstroke rough stone has not settled or published any result")
 rough_framing();await record("03a-hold")
 var t:=Time.get_ticks_msec()
 while farm.lapidary.snapshot().phase=="rough" and Time.get_ticks_msec()-t<3500:await process_frame
 left_(p,false)
 if not checked(farm.lapidary.snapshot().phase=="cut","finishing one continuous stroke commits one cut"):return false
 await create_timer(.30).timeout
 return true

func inspect_if_present()->bool:
 var inspect:=node(game,"InspectStone") as Button
 if not checked(inspect!=null and inspect.is_visible_in_tree(),"optional inspection is a visible physical-workbench control"):return false
 var snap:Dictionary=farm.lapidary.snapshot()
 var wallet:int=farm.coins
 if not await click_named(game,"InspectStone"):return false
 await create_timer(.75).timeout
 no_spoilers()
 check(snap==farm.lapidary.snapshot() and farm.coins==wallet,"closer examination costs nothing and registers no specimen")
 await record("05-inspect")
 return true

func finish()->void:
 print("K35_VISIT_RESULT ",checks-failures,"/",checks," stages=",stages," baseline=",prior)
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func run()->void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 prior=flags.has("--k34-before")
 var compact:=flags.has("--compact")
 prefix=("before-" if prior else "after-")+("900-" if compact else "1280-")
 pictures=flags.has("--k35-photos")
 private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (DisplayServer.get_name()=="headless" or not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=120;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(900,600) if compact else Vector2i(1280,800)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud;await settle(4)
 var station:=game.world.find_child("LapidaryWorkshop",true,false) as Node3D
 if not checked(is_instance_valid(station) and station.placed,"workshop materialized on a clear established lot"):await finish();return
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 if not checked(field.active and field.first_person.active,"F7/C first-person farm input"):await finish();return
 var hud_was:bool=hud.visible
 var camera_was:Camera3D=game.world.camera
 if not await enter_station(station):await finish();return
 before_pos=field.position
 if not checked(field.lapidary_desk.is_open() and not hud.visible,"actual directional E opens the desk and hides the outside HUD"):await finish();return
 desk_metrics()
 var initial:Dictionary=farm.lapidary.snapshot()
 if not await click_named(game,"LotDew"):await finish();return
 check(farm.coins==120 and farm.lapidary.snapshot()==initial,"looking at the water-vein lot is free")
 no_spoilers();await record("01-select")
 if not await click_named(game,"BuyStone"):await finish();return
 if not checked(farm.coins==112 and farm.lapidary.snapshot().phase=="rough","buying one stone costs eight farm coins once"):await finish();return
 if not await click_named(game,"FaceAcross"):await finish();return
 no_spoilers();rough_framing();await record("02-guide")
 if not await stroke():await finish();return
 if not checked(farm.lapidary.snapshot().phase=="cut" and farm.lapidary.snapshot().face=="across" and farm.coins==112,"persisted horizontal cut; no second charge"):await finish();return
 await record("03-cutting")
 await create_timer(1.1).timeout
 no_spoilers();await record("04-cut")
 if not prior:
  if not await inspect_if_present():await finish();return
 if not await click_named(game,"AppraiseStone"):await finish();return
 var final:Dictionary=farm.lapidary.snapshot()
 check(final.phase=="empty" and final.last=={"lot":"dew","face":"across"} and final.album=={"dew":{"across":true}} and farm.coins==112,"one identified cross-cut stone, no payout")
 check("碧水眼" in visible_text(field.lapidary_desk),"certificate names the actual specimen")
 await record("06-certificate")
 key(KEY_ESCAPE);await settle(5)
 check(not field.lapidary_desk.is_open() and field.first_person.active and hud.visible==hud_was and root.get_camera_3d()==camera_was and field.position.is_equal_approx(before_pos),"Escape restores exact world camera, standing position and HUD")
 check(farm.load_game(false,false) and farm.lapidary.snapshot()==final and farm.coins==112,"actual isolated slot reloads exactly one entry")
 await finish()
