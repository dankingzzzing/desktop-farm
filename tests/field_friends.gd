extends SceneTree

var farm: Node
var game: Node3D
var field: Node3D
var actions: Node
var actor: Node3D
var record: Dictionary
var checks:=0
var failures:=0
var receipts:=0
var announcements:=0
var capture:=false

func _initialize() -> void:
 create_timer(72.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 print("FRIEND ",ok," ",label)

func key(code: Key) -> void:
 var event:=InputEventKey.new()
 event.pressed=true
 event.keycode=code
 game._input(event)

func stand() -> void:
 actor.position=game.world.ground_position(Vector2(2.64,5.16))
 field.position=game.world.ground_position(Vector2(2.64,6.36))
 field.velocity=Vector2.ZERO
 field.heading=PI
 field.rotation.y=PI
 field._follow_y=field.position.y
 game._camera_target=field.position+Vector3.UP*.52
 game._update_camera()
 field._update_prompt()

func menu() -> bool:
 stand()
 key(KEY_T)
 var ok: bool=actions.dialog.visible and actions.encounter.visible and actions.animal_id==record.id
 check(ok,"T opens the actual resident card")
 return ok

func button(id: String) -> Button:
 return actions.encounter.find_child(id,true,false) as Button

func press(id: String) -> void:
 var b:=button(id)
 check(b!=null and not b.disabled,id+" is enabled")
 if b and not b.disabled:b.pressed.emit()

func snap(name: String) -> void:
 if not capture:return
 await RenderingServer.frame_post_draw
 var picture:=root.get_texture().get_image()
 check(picture.get_size()==root.size and picture.save_png(farm.save_dir.path_join(name+".png"))==OK,name+" still")

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Use --test and a new, empty --save-dir")
  quit(2)
  return
 capture=DisplayServer.get_name()!="headless"
 print("FRIEND_PID ",OS.get_process_id())
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 field=game.field_control
 actions=game.hud.actions
 game.set_process(false)
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 farm.animals.clear()
 record=farm.make_animal("chicken")
 record.hunger=62.
 record.meat_age=720.
 farm.animals.append(record)
 farm.inventory.clear()
 farm.inventory_lots.clear()
 farm.lots.add("tomato",1,{"stars":4})
 farm.lots.add("tomato",1,{"stars":1})
 farm.lots.add("carrot",3)
 farm.changed.emit()
 actor=game.residents.get_node("Animal_%d"%record.id)
 actor.set_process(false)
 check(field.active and not field.first_person.active,"normal launch")
 stand()
 check(field._interactable.get("kind")=="pet" and "T 互动" in field.prompt_text.text,"unready chicken offers menu")
 if not menu():
  print("NEAR ",field._interactable)
  quit(1)
  return
 await create_timer(.35).timeout
 check(actor.field_attending and button("Toss_corn").disabled and not button("Lift").disabled and button("Process")!=null,"waits / unavailable produce / pickup / deliberate processing")
 check(game.hud.root.get_global_rect().encloses(actions.dialog.get_global_rect()),"900x600 compact modal inside canvas")
 check(not game.hud.toast.visible or not game.hud.toast.get_global_rect().intersects(actions.dialog.get_global_rect()),"field notices stay outside the card")
 await snap("friends_menu")
 key(KEY_ESCAPE)
 check(not actor.field_attending and not game.hud.modal_open(),"Esc releases only this card")
 key(KEY_C)
 var ray: Vector3=game.world.camera.global_position.direction_to(actor.position+Vector3.UP*actor.height*.5)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()
 field._update_prompt()
 check(field.first_person.active and field._interactable.get("kind")=="pet" and "T 互动" in field.prompt_text.text,"reticle prompt")
 key(KEY_T)
 check(not field.first_person.active and actions.dialog.visible and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED,"T leaves first person before opening panel")
 var food: int=farm.feed
 var feed_button:=button("Feed")
 press("Feed")
 feed_button.pressed.emit()
 check(farm.feed==food-1 and record.hunger==84. and not actions.dialog.visible,"feed once, ignore duplicate callback")
 var saved: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json")))
 check(saved.feed==food-1 and saved.animals[0].hunger==84.,"individual feed persisted")
 menu()
 press("Lift")
 check(field.held==actor and actor.field_handled,"lift")
 var release:=InputEventMouseButton.new()
 release.pressed=true
 release.button_index=MOUSE_BUTTON_RIGHT
 game._unhandled_input(release)
 field.step(Vector2.ZERO,.5)
 check(field.held==null and not actor.field_handled and field.arcs.is_empty(),"right-click places resident back")
 menu()
 var before: Vector3=actor.position
 press("Kick")
 field.step(Vector2.ZERO,.35)
 check(actor.field_handled and actor.position.y>before.y+.40 and field.arcs.size()==1,"kick: delayed airborne feedback")
 await snap("friends_kick")
 field.step(Vector2.ZERO,.24)
 var here:=Vector2(actor.position.x,actor.position.z)
 check(not actor.field_handled and field.arcs.is_empty() and before.distance_to(actor.position)>.25 and game.world.animal_point_clear(actor.habitat_key,here,actor.radius),"kick lands inside habitat")
 menu()
 press("Slap")
 field.step(Vector2.ZERO,.30)
 check(actor.field_handled and actor.position.y>before.y+.16,"tap reaction")
 field.step(Vector2.ZERO,.26)
 menu()
 press("Toss_tomato")
 field.step(Vector2.ZERO,.14)
 check(farm.inventory.tomato==1 and farm.inventory_lots.tomato[0].stars==4 and field.arcs[0].has("fruit"),"throw least valuable actual tomato")
 await snap("friends_toss")
 field.step(Vector2.ZERO,.28)
 check(not field.arcs[0].has("fruit") and field.arcs[0].has("burst") and actor.field_handled,"burst at contact")
 key(KEY_F7)
 check(not field.active and not actor.field_handled and field.arcs.is_empty(),"cancel cleans up")
 key(KEY_F7)
 await process_frame
 check(game.find_child("OrchardPop",true,false)==null and game.find_child("TossedProduce",true,false)==null,"no orphan effects")
 stand()
 field._interactable.id=-1
 key(KEY_T)
 check(not actions.dialog.visible,"stale displayed ID never redirects T")
 stand()
 game.hud.toggle_watch()
 field._update_prompt()
 key(KEY_T)
 check(game.hud.watching() and not actions.dialog.visible and "T 互动" not in field.prompt_text.text,"watch mode hides unavailable T action")
 game.hud.toggle_watch()
 stand()
 farm.paused=true
 key(KEY_T)
 check(not actions.dialog.visible,"no menu during pause")
 farm.paused=false
 menu()
 actor.position.x+=4.
 press("Toss_carrot")
 check(farm.inventory.carrot==3 and field.arcs.is_empty(),"moved out of range: no spend")
 record.meat_age=0.
 menu()
 check(button("Process")==null and farm.slaughter(record.id)==0,"ineligible animal protected")
 key(KEY_ESCAPE)
 record.meat_age=720.
 menu()
 press("Process")
 check(actions.dialog.visible and not actions.encounter.visible and actions.kind=="slaughter" and not farm.get_animal(record.id).is_empty(),"separate destructive confirmation")
 key(KEY_ESCAPE)
 check(not farm.get_animal(record.id).is_empty(),"cancellation leaves animal intact")
 menu()
 press("Process")
 record.ready=1
 actions.accept_button.pressed.emit()
 check(not actions.dialog.visible and not farm.get_animal(record.id).is_empty(),"new uncollected eggs invalidate the old confirmation")
 menu()
 press("Process")
 check("未收的蛋" in actions.note.text,"confirm warns before losing uncollected eggs")
 key(KEY_ESCAPE)
 record.ready=0
 farm.tasks={"feed":true,"water":true,"harvest":false,"reward":false}
 farm.progress_data.xp=44
 farm.harvested.connect(func(_item):receipts+=1)
 farm.message.connect(func(note):
  if note.contains("牧场 Lv.") or note.contains("80 金币") or note.contains("加工完成"):announcements+=1)
 check(farm.save_game(),"fixture saved")
 var old_bytes:=FileAccess.get_file_as_bytes(farm.save_dir.path_join("farm.json"))
 var lock: String=farm.save_dir.path_join("farm.writing")
 var live:=lock.path_join("777_%d"%int(Time.get_unix_time_from_system()))
 check(DirAccess.make_dir_recursive_absolute(live)==OK,"simulate active writer")
 var counts: Dictionary=farm.inventory.duplicate()
 var lots: Dictionary=farm.inventory_lots.duplicate(true)
 var cash: int=farm.coins
 var seeds: int=farm.seeds
 menu()
 press("Feed")
 check(farm.feed==food-1 and record.hunger==84.,"feed rolls back on fault")
 menu()
 press("Toss_carrot")
 check(farm.inventory==counts and farm.inventory_lots==lots and field.arcs.is_empty(),"throw rolls back on fault")
 menu()
 press("Process")
 actions.accept_button.pressed.emit()
 check(receipts==0 and announcements==0 and is_same(record,farm.animals[0]) and farm.inventory==counts and farm.inventory_lots==lots,"failed processing: same animal, no inventory/receipt")
 check(farm.progress_data.xp==44 and farm.coins==cash and farm.seeds==seeds and not farm.tasks.harvest and not farm.tasks.reward and FileAccess.get_file_as_bytes(farm.save_dir.path_join("farm.json"))==old_bytes,"no leaked XP, level seeds, task reward or save write")
 check(DirAccess.remove_absolute(live)==OK and DirAccess.remove_absolute(lock)==OK,"release fixture")
 var result: Dictionary=farm.cultivation.animal_result(record,true)
 menu()
 press("Process")
 actions.accept_button.pressed.emit()
 actions.accept_button.pressed.emit()
 check(farm.slaughter(record.id)==0 and receipts==1 and farm.inventory.get("chicken_meat",0)==result.amount and farm.get_animal(record.id).is_empty(),"confirm exactly once")
 check(farm.progress_data.xp==44+result.amount*5 and farm.coins==cash+80 and farm.seeds==seeds+2 and farm.tasks.harvest and farm.tasks.reward,"success publishes task and level effects once")
 saved=JSON.parse_string(FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json")))
 check(saved.animals.is_empty() and saved.coins==cash+80 and saved.inventory.chicken_meat==result.amount,"transaction persisted")
 game.queue_free()
 await process_frame
 await process_frame
 print("FIELD_FRIENDS ",checks-failures,"/",checks)
 quit(int(failures>0))
