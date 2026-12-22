extends "res://tests/farm_grow_cycle_review.gd"
## Real farm, OS framebuffer, actual user-visible controls. Never opens a player slot.
## --k33-photos: save the lens-locked comparison and real UI in the runner's private directory.
const LAYOUT := preload("res://scripts/ranch_layout.gd")
var pictures := false
var private_dir := ""
var world_lens:Camera3D
var reference_pose:Transform3D
var field:Node3D
var studio:PanelContainer

func _initialize()->void:
 print("K33_INTEGRATION_PID ",OS.get_process_id())
 create_timer(145.).timeout.connect(func():quit(90))
 call_deferred("run")

func checked(test:bool,label:String)->bool:
 check(test,label)
 return test

func click_named(parent:Node,id:String)->bool:
 var b:=node(parent,id) as BaseButton
 if not checked(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled,"visible enabled UI: "+id):return false
 var ancestor:=b.get_parent()
 var scroll:ScrollContainer=null
 while ancestor!=null:
  if ancestor is ScrollContainer:
   scroll=ancestor
   break
  ancestor=ancestor.get_parent()
 if scroll!=null:
  scroll.ensure_control_visible(b)
  await settle(4)
 var p:=bounds(b).get_center()
 if not checked(root.get_visible_rect().has_point(p) and (scroll==null or bounds(scroll).has_point(p)),"button center inside active viewport: "+id):return false
 click(b)
 await settle(4)
 return true

func shot(id:String)->void:
 if not pictures:return
 await RenderingServer.frame_post_draw
 var im:=root.get_texture().get_image()
 if not checked(im!=null and not im.is_empty(),"native drawing buffer "+id):return
 var sm:=im.duplicate() as Image
 sm.resize(22,14,Image.INTERPOLATE_BILINEAR)
 var palette:Dictionary={}
 for y in sm.get_height():
  for x in sm.get_width():palette[sm.get_pixel(x,y).to_rgba32()]=true
 check(palette.size()>35 and im.save_webp(private_dir.path_join(id+".webp"),false,.95)==OK,"nonempty actual frame "+id)

func styleshot(id:String)->void:
 if not pictures:return
 hud.hide()
 world_lens.make_current()
 await settle(3)
 check(reference_pose.is_equal_approx(world_lens.global_transform),"locked comparison camera "+id)
 await shot(id)
 game.world.camera.make_current()
 hud.show()
 await settle(2)

func visible_skin()->bool:
 var variants:Node3D=game.world.homestead.sites.house.variants
 var mesh:=variants.find_child("FireflyWindowSkin",true,false) as Node3D
 return is_instance_valid(mesh) and mesh.is_visible_in_tree()

func town_skin()->bool:
 key(KEY_G)
 await settle(4)
 if not checked(game.building_editor.active and studio.visible,"G enters actual garden studio"):return false
 for id in ["GardenTab2","Finish_house","OpenHouseSkins","PreviewFireflySkin"]:
  if not await click_named(studio,id):return false
 if not checked(farm.yard.house_skin()=="base" and not farm.yard.owns_house_skin() and farm.coins==340,"live preview is reversible and does not charge"):return false
 await shot("02-skin-shop")
 if not await click_named(studio,"ConfirmHouseSkin"):return false
 if not checked(farm.yard.house_skin()=="firefly" and farm.coins==220 and farm.yard.owns_house_skin(),"one explicit purchase debits exactly 120 farm coins"):return false
 if not await click_named(studio,"ExitGardenStudio"):return false
 return checked(not game.building_editor.active and visible_skin(),"closing studio retains the installed real exterior")

func enter_station(station:Node3D)->bool:
 var approach:Vector3=station.approach_point()
 var point:Vector3=station.interaction_point()
 var p:=Vector2(approach.x,approach.z)
 if not checked(approach.is_finite() and point.is_finite(),"station publishes a materialized entrance and target"):return false
 # Follow actual foot controls from F7's normal spawn; never teleport to the desk.
 game._camera_yaw=0.
 field.first_person.pitch=0
 game._update_camera()
 var start:=Vector2(field.position.x,field.position.z)
 var walked:=0.0
 var path:Array[Vector2]=preload("res://tests/lapidary_walk_route.gd").to_workshop(station)
 for target:Vector2 in path:
  for i in 320:
   var curr:=Vector2(field.position.x,field.position.z)
   var drift:=target-curr
   if drift.length()<.07:break
   var axis:=Vector2(drift.x,-drift.y).normalized()
   field.step(axis,.035)
   walked+=curr.distance_to(Vector2(field.position.x,field.position.z))
  for i in 5:field.step(Vector2.ZERO,.025)
  print("K33_WALK target=",target," actual=",field.position," total=",walked)
  if not checked(Vector2(field.position.x,field.position.z).distance_to(target)<.25,"walked to waypoint using world collision solver "+str(target)):return false
 if not checked(walked>9.0,"walked continuous path from real first-person spawn to the workbench"):return false
 var cam:Camera3D=game.world.camera
 var dir:=cam.global_position.direction_to(point)
 game._camera_yaw=rad_to_deg(atan2(-dir.x,-dir.z))
 field.first_person.pitch=-rad_to_deg(asin(dir.y))
 game._update_camera();field._update_prompt()
 print("K33_STATION_APPROACH ",start," > ",field.position," target=",point," v=",field._interactable)
 key(KEY_E)
 await settle(4)
 return true

func stone_loop()->bool:
 var station:=game.world.find_child("LapidaryWorkshop",true,false) as Node3D
 if not checked(is_instance_valid(station) and station.has_method("approach_point") and station.has_method("interaction_point"),"real farm has a reachable 3D lapidary facility"):return false
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 if not checked(field.active and field.first_person.active,"F7/C first-person farm input"):return false
 var was_hud:bool=hud.visible
 if not await enter_station(station):return false
 if not checked(not hud.visible and field.lapidary_desk.is_open(),"workshop exclusively owns the screen (outside movement hints hidden)"):return false
 var inherited:int=farm.coins
 if not await click_named(game,"LotDew"):return false
 if not await click_named(game,"BuyStone"):return false
 if not checked(farm.coins==inherited-8 and farm.lapidary.snapshot().phase=="rough","purchase from the real station creates one stone and debits precisely 8"):return false
 if not await click_named(game,"FaceAcross"):return false
 # The K35 saw commits only a complete physical stroke, not a short click.
 var cutter:=node(game,"CutStone") as Button
 if not checked(is_instance_valid(cutter) and cutter.is_visible_in_tree() and not cutter.disabled,"visible enabled UI: CutStone"):return false
 var container:=cutter.get_parent()
 while container and not (container is ScrollContainer):container=container.get_parent()
 if container:container.ensure_control_visible(cutter);await settle(4)
 var contact:=bounds(cutter).get_center()
 if not checked(root.get_visible_rect().has_point(contact) and (not container or bounds(container).has_point(contact)),"saw button center inside the actual scroll viewport"):return false
 for down in [true,false]:
  var ev:=InputEventMouseButton.new()
  ev.button_index=MOUSE_BUTTON_LEFT;ev.position=contact;ev.pressed=down
  root.push_input(ev,true)
  if down:await create_timer(1.1).timeout
 await settle(2)
 if not checked(farm.lapidary.snapshot().phase=="cut" and farm.coins==inherited-8,"selected face is saved before appraisal without a second charge"):return false
 if not await click_named(game,"AppraiseStone"):return false
 var v:Dictionary=farm.lapidary.snapshot()
 if not checked(v.phase=="empty" and v.last=={"lot":"dew","face":"across"} and v.album.get("dew",{}).has("across"),"certificate records the exact specimen and selected face"):return false
 await shot("04-workshop-certificate")
 key(KEY_ESCAPE);await settle(5)
 if not checked(field.first_person.active and not field.lapidary_desk.is_open() and hud.visible==was_hud and farm.yard.house_skin()=="firefly" and farm.load_game(false,false),"exit returns and both features reload safely"):return false
 return checked(farm.yard.house_skin()=="firefly" and farm.lapidary.snapshot()==v and farm.coins==inherited-8,"both systems persist together without second payout")

func finish()->void:
 print("K33_INTEGRATION_RESULT ",checks-failures,"/",checks)
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func run()->void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 pictures=flags.has("--k33-photos")
 if pictures and (DisplayServer.get_name()=="headless" or not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=340;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 farm.construction.data().levels.house=1
 # Simulate an existing K32 slot with neither K33 subsystem. Read/write only the isolated slot checked above.
 var old:Dictionary=farm.save_snapshot().duplicate(true)
 old.erase("lapidary");old.progress_data.erase("lapidary_site")
 old.progress_data.yard.erase("house_skin");old.progress_data.yard.erase("firefly_owned")
 var legacy:=FileAccess.open(slot.path_join("farm.json"),FileAccess.WRITE)
 if legacy==null:quit(4);return
 legacy.store_string(JSON.stringify(old));legacy.close()
 if not checked(farm.load_game(false,false) and farm.coins==340 and farm.construction.level("house")==1 and farm.lapidary.snapshot().phase=="empty" and not farm.yard.owns_house_skin(),"on-disk pre-K33 fixture loads existing wallet and house without awarding new features"):quit(4);return
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1200,760) if pictures and not flags.has("--compact") else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud;studio=game.building_editor.yard;await settle(4)
 if not checked(farm.yard.house_skin()=="base" and not farm.yard.owns_house_skin() and not visible_skin(),"established game starts with old house and no entitlement"):await finish();return
 if pictures:
  world_lens=Camera3D.new();world_lens.cull_mask=game.world.camera.cull_mask;game.add_child(world_lens)
  world_lens.projection=Camera3D.PROJECTION_ORTHOGONAL;world_lens.size=7.85
  var at:Vector3=game.world.ground_position(LAYOUT.HOUSE)
  world_lens.look_at_from_position(at+Vector3(3.95,5.95,4.95),at+Vector3(0,2.19,.08),Vector3.UP)
  reference_pose=world_lens.global_transform
 await styleshot("01-house-I-before")
 if not await town_skin():await finish();return
 await styleshot("03-house-I-firefly")
 for tier:int in [2,3]:
  farm.construction.data().levels.house=tier;farm.changed.emit();game.world.homestead.refresh()
  await settle(4)
  if not checked(visible_skin() and farm.yard.house_skin()=="firefly" and farm.coins==220,"skin persists unchanged after fixture house upgrade to "+str(tier)):await finish();return
  await styleshot("03-house-%d-firefly"%tier)
  var a:String=farm.yard.equip_house_skin("base")
  if not checked(a=="" and not visible_skin() and farm.coins==220,"restoring base is free on tier "+str(tier)):await finish();return
  await styleshot("01-house-%d-base"%tier)
  var b:String=farm.yard.equip_house_skin("firefly")
  if not checked(b=="" and visible_skin() and farm.coins==220,"owned skin changes freely, independent of tier "+str(tier)):await finish();return
 if not flags.has("--house-only"):await stone_loop()
 await finish()
