extends SceneTree

# Run via 启动桌面农场.cmd --script res://tests/farm_immersion_integration.gd
#   -- --test --save-dir=<new, empty directory>.
# Keys and clicks travel through the live viewport. Only test fixtures, walking
# axes, elapsed time and the focus notification are supplied by the harness.
var farm: Node
var game: Node3D
var field: Node3D
var camera: Camera3D
var hud: CanvasLayer
var harbor: Node3D
var fish: Node3D
var checks:=0
var failures:=0
var saves:=0

func _initialize() -> void:
 print("IMMERSION_PID ",OS.get_process_id())
 create_timer(128.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> bool:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 else:print("IMMERSION_CHECK ",label)
 return ok

func key_event(code: Key,down: bool) -> void:
 var e:=InputEventKey.new()
 e.keycode=code
 e.physical_keycode=code
 e.pressed=down
 root.push_input(e,true)

func tap(code: Key) -> void:
 key_event(code,true)
 key_event(code,false)

func bounds(c: Control) -> Rect2:
 var xf:=c.get_global_transform_with_canvas()
 return Rect2(xf*Vector2.ZERO,xf*c.size-xf*Vector2.ZERO)

func click(c: Control) -> void:
 if not check(c!=null and c.is_visible_in_tree() and bounds(hud.root).encloses(bounds(c)),"clickable: "+str(c.name if c else "missing")):return
 var point:=bounds(c).get_center()
 for down in [true,false]:
  var e:=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_LEFT
  e.position=point
  e.pressed=down
  root.push_input(e,true)

func settle(frames:=8) -> void:
 for i in frames:await process_frame

func stand(where: Vector3) -> void:
 field.position=Vector3(where.x,field.floor_height(Vector2(where.x,where.z)),where.z)
 field.velocity=Vector2.ZERO
 field.avatar.reset_feet()
 field.step(Vector2.ZERO,.02)
 game._update_camera()

func aim(point: Vector3) -> void:
 var ray:=camera.global_position.direction_to(point)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()
 field._update_prompt()

func select_view(mode:int) -> void:
 hud.field_toggle.item_selected.emit(mode)

func first_selected() -> bool:
 return field.first_person.active and game.selected_view==game.PlayView.FIRST

func pointer_free() -> bool:
 return first_selected() and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED

func mobile_again() -> bool:
 return not field.first_person.active and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and not field.first_person._reticle.visible and field.avatar.visible

func journey() -> void:
 check(field.active and not game.desktop_mode and mobile_again(),"field starts in third person")
 select_view(game.PlayView.FIRST)
 var walk=field.first_person
 var gestures=field.avatar.gestures
 check(not hud.tutorial.is_visible_in_tree(),"running hands not hidden by daily note")
 var start: Vector3=field.position
 check(walk.active and camera.position.y-start.y>1. and walk._reticle.visible,"raised eye level and visible reticle")
 var rises:=0
 var falls:=0
 for i in 52:
  field.step(Vector2(0.,1.),1./60.,true)
  if i<12 or not gestures._sleeves.is_visible_in_tree():continue
  var a:=camera.unproject_position(gestures._gloves[0].global_position)
  var b:=camera.unproject_position(gestures._gloves[1].global_position)
  if not root.get_visible_rect().has_point(a) or not root.get_visible_rect().has_point(b):continue
  if a.y>b.y+3.:rises+=1
  if b.y>a.y+3.:falls+=1
 check(field.position.distance_to(start)>1.8 and rises>1 and falls>1,"both projected hands alternate through the sprint")
 tap(KEY_P);await settle()
 check(farm.paused and pointer_free() and not walk._reticle.visible,"pause releases mouse, retaining the selected eye")
 check(not hud.tutorial.is_visible_in_tree(),"pause does not surface unrelated walking controls")
 tap(KEY_C)
 check(pointer_free(),"pause blocks recapture")
 tap(KEY_P)
 tap(KEY_C)
 tap(KEY_TAB)
 tap(KEY_F4)
 await settle()
 check(pointer_free() and hud.field_ui.book_panel.is_visible_in_tree() and not hud.dashboard.is_visible_in_tree(),"F4 after hidden FP restores only guide")
 tap(KEY_C)
 tap(KEY_T)
 check(pointer_free() and not hud.actions.dialog.visible,"guide owns keyboard while open")
 tap(KEY_ESCAPE)
 await settle()
 check(hud.dashboard.is_visible_in_tree() and not hud.modal_open(),"guide exits cleanly")
 tap(KEY_C)
 game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 check(pointer_free() and walk.pointer_released,"focus loss releases pointer without exiting first person")
 game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 check(pointer_free() and walk.pointer_released,"regaining focus does not recapture");tap(KEY_ESCAPE)

func garage() -> void:
 var truck: Node3D=field.story_pickup
 farm.pickup.data()["unlocked"]=3
 if farm.pickup.selected()!=3:check(farm.pickup.select_vehicle(3),"garage activates heavy truck")
 await settle()
 var point: Vector3=truck.position
 stand(point+Vector3.LEFT*2.2)
 select_view(game.PlayView.FIRST)
 aim(point+Vector3.UP*.66)
 for i in 72:field.step(Vector2(0.,1.),1./60.,true)
 check(field.position.x<point.x-.4 and field.position.x>point.x-2.1 and not field.avatar.gestures._sleeves.visible,"truck stops the player, not just the camera or animation")
 aim(point+Vector3.UP*.66)
 check(field._interactable.get("kind")=="garage","collision permits a garage target")
 tap(KEY_E)
 await settle()
 check(hud.garage.panel.is_visible_in_tree() and pointer_free(),"E opens garage and releases camera")
 tap(KEY_ESCAPE)
 await settle()
 check(not hud.modal_open() and not game.desktop_mode,"garage closes to farm")

func row_parts_visible(shown: bool) -> bool:
 var parts: Array=harbor.row_arms.gloves+harbor.row_arms.sleeves
 return parts.size()==4 and parts.all(func(g):return g.is_visible_in_tree()==shown)

func boat() -> void:
 var dock: Vector3=harbor.board_point()
 var forward:=Vector3(harbor.inward.x,0.,harbor.inward.y)
 stand(dock)
 select_view(game.PlayView.FIRST)
 aim(harbor.boat.global_position+Vector3.UP*.23)
 check(field._interactable.get("kind")=="boat","aiming at the visible boat permits boarding")
 tap(KEY_E)
 await settle()
 if not check(field.first_person.active and harbor.field==field and not field.first_person._reticle.visible,"E to board directly in first person"):return
 check(row_parts_visible(true),"two gloves visible while seated")
 check((-camera.global_basis.z).dot(forward)>.8 and is_zero_approx(camera.global_basis.x.y),"stable inward heading")
 check(field.prompt.is_visible_in_tree() and "F" in field.prompt_text.text and not field.prompt_text.text.begins_with("E"),"pier prompt names return without advertising unavailable casting")
 tap(KEY_ESCAPE)
 check(pointer_free() and field.first_person.pointer_released and harbor.field==field and row_parts_visible(true),"Esc releases the pointer without swapping the boat lens or limbs")
 tap(KEY_C)
 game._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 check(pointer_free() and harbor.field==field and row_parts_visible(true),"focus loss keeps the selected eye, seat and oar hands")
 game._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 tap(KEY_C)
 tap(KEY_P);await settle()
 check(farm.paused and pointer_free() and harbor.field==field,"pause on a boat keeps the seat")
 tap(KEY_P)
 if field.first_person.pointer_released:tap(KEY_ESCAPE)
 for i in 106:field.step(Vector2(0.,1.),1./60.)
 for i in 65:field.step(Vector2.ZERO,1./60.)
 check("E" in field.prompt_text.text and "F" in field.prompt_text.text,"open water shows both fishing and return inputs")
 check(harbor._point().distance_to(harbor.home)>2.1 and field._interactable.get("kind")=="boat_fish","row into open water and coast to rest")
 tap(KEY_E)
 if not check(fish.stage==fish.Stage.PREP and fish.first_person and pointer_free(),"fish in first person with free UI controls"):return
 var spot_id: String=fish.spot.id
 tap(KEY_C)
 check(fish.first_person and fish.stage==fish.Stage.PREP and fish.spot.id==spot_id,"C during prep keeps inherited lens and target")
 check(not hud.tutorial.visible and not hud.care_dock.visible and fish.ui.tackle.is_visible_in_tree(),"tackle owns the interaction layer")
 key_event(KEY_E,true)
 check(fish.casting,"E starts charging the rod")
 var charge: float=fish.target_power()*fish.CAST_RAMP
 for i in 30:field.step(Vector2.ZERO,charge/30.)
 key_event(KEY_E,false)
 check(fish.stage==fish.Stage.CAST and fish.first_person,"release casts in current view")
 for i in 71:field.step(Vector2.ZERO,1./60.)
 fish.update_framing()
 check(row_parts_visible(false) and fish.framing._arms.gloves.size()==2 and fish.framing._arms.gloves.all(func(g):return g.is_visible_in_tree()),"fishing rig replaces both row sleeves")
 check(fish.stage==fish.Stage.WAIT and fish.bobber.visible and fish.first_person,"cast settles into first-person wait")
 tap(KEY_ESCAPE)
 check(not hud.tutorial.visible and not hud.care_dock.visible and fish.framing._hidden_parts.is_empty() and fish.framing._arms.gloves.all(func(g):return not g.visible),"all field controls and avatar layers return")
 check(fish.stage==fish.Stage.IDLE and first_selected() and harbor.field==field and not fish.bobber.visible,"Esc leaves fishing without disembarking")
 tap(KEY_C)
 tap(KEY_F)
 check(harbor.returning,"F starts assisted return")
 for i in 620:
  field.step(Vector2.ZERO,1./60.)
  if harbor.field==null:break
 check(harbor.field==null and field.first_person.active and field.position.distance_to(dock)<.05 and field.first_person._reticle.visible,"return restores walking camera on pier")
 check(row_parts_visible(false) and field.avatar.oar_grips.is_empty(),"disembark clears oars and gloves")
 tap(KEY_ESCAPE)

func pond() -> void:
 var spots: Array=fish.spots.filter(func(s):return s.kind=="pond")
 if not check(not spots.is_empty(),"pond bank present"):return
 stand(spots[0].stand)
 if field.first_person.pointer_released:tap(KEY_ESCAPE)
 aim(spots[0].water)
 tap(KEY_TAB)
 tap(KEY_E)
 await settle()
 check(fish.stage==fish.Stage.PREP and fish.ui.tackle.is_visible_in_tree(),"shore tackle escapes Tab-hidden HUD")
 tap(KEY_ESCAPE)
 if not hud.root.visible:tap(KEY_TAB)
 tap(KEY_C)
 aim(spots[0].water)
 tap(KEY_E)
 await settle()
 check(fish.stage==fish.Stage.PREP and fish.first_person and fish.ui.lens_status.is_visible_in_tree(),"pond fishing honors the walking lens")
 tap(KEY_C)
 check(fish.first_person and fish.stage==fish.Stage.PREP and game.hud.field_toggle.disabled,"C cannot change the inherited lens; sole selector disabled until return")
 tap(KEY_F8)
 await settle(16)
 check(game.desktop_mode and not field.visible and fish.stage==fish.Stage.IDLE and pointer_free(),"F8 from fishing closes activity and returns to desktop")
 check(camera.projection==Camera3D.PROJECTION_ORTHOGONAL and not fish.aim_ring.visible,"no tackle or residual perspective in desktop mode")
 tap(KEY_F7);await settle(2)
 check(game.desktop_mode and first_selected(),"F7 cannot change the selected lens from desktop overlay")
 tap(KEY_F8);await settle(14)
 check(field.active and not game.desktop_mode and first_selected() and camera.projection==Camera3D.PROJECTION_PERSPECTIVE,"F8 restores field camera")

func encounter() -> void:
 var data: Dictionary=farm.make_animal("cow")
 data.hunger=55.
 data.ready=1
 data.meat_age=farm.PROCESSING.cow.seconds
 data.name="松饼和奶茶都是我的最爱"
 farm.animals.append(data)
 farm.changed.emit()
 var actor: Node3D=game.residents.get_node("Animal_%d"%data.id)
 actor.set_process(false)
 var pen:Rect2=game.world.animal_bounds(actor.habitat_key,actor.radius)
 var site:Vector2=pen.get_center()
 actor.position=Vector3(site.x,game.world.animal_floor_height(actor.habitat_key,site.x,site.y,actor.life_scale)+.025,site.y)
 stand(actor.position+Vector3.BACK*1.24)
 select_view(game.PlayView.FIRST)
 aim(actor.global_position+Vector3.UP*actor.height*.5)
 check("T" in field.prompt_text.text and "右键" in field.prompt_text.text and bounds(hud.root).encloses(bounds(field.prompt)),"ready animal advertises T without losing the pet shortcut")
 tap(KEY_V)
 field._update_prompt()
 tap(KEY_T)
 check(hud.watching() and not hud.actions.dialog.visible and (not field.prompt.is_visible_in_tree() or "T" not in field.prompt_text.text),"watch mode does not offer a blocked T shortcut")
 tap(KEY_V)
 field._update_prompt()
 tap(KEY_TAB)
 tap(KEY_T)
 check(not hud.actions.dialog.visible,"T cannot open an invisible animal dialog")
 tap(KEY_TAB)
 tap(KEY_T)
 await settle()
 if not check(pointer_free() and hud.actions.encounter.is_visible_in_tree() and actor.field_attending and not hud.dashboard.is_visible_in_tree(),"reticle to isolated encounter panel"):return
 check(root.gui_get_focus_owner()==hud.actions.encounter.find_child("Pet",true,false),"keyboard defaults to a reversible greeting")
 farm.message.emit("仓库来信 · 这是牧场的一条正在送达的提醒，记得明天去看看小镇的收购价。")
 await settle()
 check(not hud.toast.is_visible_in_tree() or not bounds(hud.toast).intersects(bounds(hud.actions.dialog)),"incoming notices stay clear of animal choices")
 click(hud.actions.encounter.find_child("Process",true,false))
 await settle()
 check(hud.actions.dialog.visible and hud.actions.kind=="slaughter" and not farm.get_animal(data.id).is_empty(),"eligible livestock requires a separate decision")
 tap(KEY_ESCAPE)
 await settle()
 check(not hud.modal_open() and not actor.field_attending and not farm.get_animal(data.id).is_empty() and not farm.inventory.get("beef",0),"Esc declines without altering stock, resident or bindings")
 field._update_prompt()
 check("T" in field.prompt_text.text,"returning to first person preserves the same interaction hint")
 tap(KEY_T)
 await settle()
 var feed_before: int=farm.feed
 click(hud.actions.encounter.find_child("Feed",true,false))
 check(farm.feed==feed_before-1 and data.hunger>70. and not actor.field_attending,"feeding costs exactly one portion")
 await settle()
 field._update_prompt()
 tap(KEY_T)
 await settle()
 var tomato: Button=hud.actions.encounter.find_child("Toss_tomato",true,false)
 if not check(is_instance_valid(tomato) and not tomato.disabled,"warehouse tomato is available"):return
 click(tomato)
 check(farm.inventory.get("tomato",0)==0 and actor.field_handled and not field.arcs.is_empty(),"toss starts a single interaction")
 tap(KEY_F8)
 await settle(14)
 check(not actor.field_handled and field.arcs.is_empty() and not game.has_node("TossedProduce"),"F8 clears temporary effects without leaving the resident suspended")
 tap(KEY_F8)
 await settle(14)
 select_view(game.PlayView.THIRD)
 check(not hud.actions.dialog.visible and farm.feed==feed_before-1 and farm.inventory.get("tomato",0)==0,"return neither refunds nor debits a second time")

func practice() -> void:
 var ui: Node=hud.kitchen_ui
 var previous: Dictionary=farm.inventory.duplicate(true)
 var coins: int=farm.coins
 var book: Dictionary=farm.recipe_book.duplicate(true)
 var trials: Array=farm.cooking_trials.duplicate(true)
 click(hud.management_toggle)
 await settle(15)
 click(hud.management.find_child("OpenKitchen",true,false))
 await settle(15)
 if not check(ui.panel.is_visible_in_tree() and not hud.dashboard.is_visible_in_tree(),"journal opens kitchen with no HUD bleed"):return
 click(ui.practice_button)
 await settle()
 ui.adjust("tomato",1)
 ui._select_method("mix")
 await settle()
 check(ui.practice and ui.selected.get("tomato")==1 and not ui.cook_button.disabled,"practice permits the tomato already spent outside")
 click(ui.cook_button)
 await settle()
 if not check(ui.steps.is_visible_in_tree() and ui.steps.practice,"start one-ingredient practice"):return
 tap(KEY_S)
 await settle()
 check(ui.steps.sequence[ui.steps.stage].kind=="stove","skip cutting in practice")
 var stove: Control=ui.steps.game
 var deadline:=Time.get_ticks_msec()+4000
 while not stove._can_act() and Time.get_ticks_msec()<deadline:await process_frame
 tap(KEY_T)
 check(stove._tasting and not hud.actions.dialog.visible,"T tastes in kitchen instead of addressing nearby animals")
 tap(KEY_P)
 tap(KEY_F8)
 tap(KEY_T)
 check(farm.paused and stove._tasting and not game.desktop_mode and not hud.actions.dialog.visible,"paused cooking keeps global shortcuts out")
 tap(KEY_ESCAPE)
 await settle()
 check(not farm.paused and not ui.steps.visible and ui.panel.is_visible_in_tree(),"cancel restores the kitchen and unpauses")
 click(ui.service_button)
 await settle()
 check(not ui.practice and ui.cook_button.disabled,"formal cooking enforces stock again")
 tap(KEY_ESCAPE)
 await settle()
 check(farm.inventory==previous and farm.coins==coins and farm.recipe_book==book and farm.cooking_trials==trials,"practice created no stock, payout or unlocks")

func saved() -> void:
 var feed: int=farm.feed
 var settings_button:BaseButton=null
 for b in hud.side_tools.get_children():
  if b is BaseButton and b.tooltip_text=="设置":settings_button=b;break
 if not check(is_instance_valid(settings_button),"named settings action exists"):return
 click(settings_button)
 await settle(16)
 farm.save_status_changed.connect(func():saves+=1)
 click(hud.settings.find_child("SaveGameNow",true,false))
 await settle()
 check(saves>0 and hud.settings.visible and not farm.save_blocked() and farm.last_saved_at>0. and FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")),"save through actual settings button")
 tap(KEY_ESCAPE)
 await settle()
 check(not hud.modal_open() and hud.dashboard.is_visible_in_tree() and mobile_again(),"all panels and camera modes released")
 game.queue_free()
 await settle(3)
 check(farm.load_game(false,false),"read current save without backup recovery")
 check(farm.feed==feed and farm.inventory.get("tomato",0)==0 and farm.kitchen_data.is_empty() and farm.pickup.selected()==3,"animal cost, practice isolation and vehicle survive reload")

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(v):return v.begins_with("--save-dir=") and v.length()>11) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Use --test and a fresh --save-dir")
  quit(2)
  return
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(900,600)
 farm.muted=true
 farm.construction.data()["levels"]["kitchen"]=1
 farm.lots.add("tomato",1)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 field=game.field_control
 hud=game.hud
 harbor=game.world.lake_harbor
 fish=game.fishing
 camera=game.world.camera
 await settle()
 await journey()
 await boat()
 await pond()
 await garage()
 await encounter()
 await practice()
 await saved()
 print("FARM_IMMERSION ",checks-failures,"/",checks)
 quit(int(failures>0))
