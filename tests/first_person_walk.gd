extends SceneTree
const Layout=preload("res://scripts/ranch_layout.gd")

var farm: Node
var game: Node3D
var field: Node3D
var camera: Camera3D
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(64.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
 print("WALK_CHECK ",ok," ",label)

func press(code: Key,shift:bool=false) -> void:
 if code==KEY_C:
  if field.active:game.hud.field_toggle.item_selected.emit(game.PlayView.THIRD if field.first_person.active else game.PlayView.FIRST)
  return
 if code==KEY_F7:
  game.hud.field_toggle.item_selected.emit(game.PlayView.OVERVIEW if field.active else game.PlayView.THIRD)
  return
 var key:=InputEventKey.new()
 key.keycode=code
 key.pressed=true
 key.shift_pressed=shift
 game._input(key)

func click(button: MouseButton) -> void:
 var event:=InputEventMouseButton.new()
 event.button_index=button
 event.pressed=true
 game._input(event)

func stand(x: float,z: float) -> void:
 field.position=Vector3(x,field.floor_height(Vector2(x,z)),z)
 field.velocity=Vector2.ZERO
 field.avatar.reset_feet()
 field.step(Vector2.ZERO,.02)

func aim(point: Vector3,show_prompt: bool=true) -> void:
 var ray:=camera.global_position.direction_to(point)
 game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z))
 field.first_person.pitch=-rad_to_deg(asin(ray.y))
 game._update_camera()
 if show_prompt:field._update_prompt()

func stepping(axis: Vector2,frames: int) -> void:
 for i in frames:field.step(axis,1./60.)

# Script the same input vectors and sprint flag as the field controller.
func run_lane() -> void:
 var filming:=OS.get_cmdline_user_args().has("--stride-stills") and DisplayServer.get_name()!="headless"
 var poses: Dictionary={}
 var heading:=camera.global_basis
 var stable:=true
 var gloves: Array=field.avatar.gestures._gloves
 for i in 52:
  field.step(Vector2(0.,1.),1./60.,i>=18)
  stable=stable and camera.global_basis.is_equal_approx(heading) and absf(camera.global_position.y-field.global_position.y-1.12)<.001
  if i<35 or not gloves[0].is_visible_in_tree() or not gloves[1].is_visible_in_tree():continue
  var lead: float=gloves[1].position.y/gloves[1].position.z-gloves[0].position.y/gloves[0].position.z
  if absf(lead)<.14:continue
  var side: String="left" if lead>0. else "right"
  if poses.has(side):continue
  poses[side]=true
  if filming:
   await RenderingServer.frame_post_draw
   check(root.get_texture().get_image().save_png(farm.save_dir.path_join(side+".png"))==OK,"native sprint "+side)
 check(stable,"raised 1.12m sightline with no artificial sprint bob")
 check(poses.size()==2,"both mittens visibly alternate on the farm path")

func run() -> void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(x):return x.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  push_error("Use --test and an empty --save-dir.")
  quit(2)
  return
 print("WALK_PID ",OS.get_process_id())
 var scene:=load("res://scenes/main.tscn") as PackedScene
 if not scene:
  quit(3)
  return
 game=scene.instantiate()
 root.add_child(game)
 current_scene=game
 if not game.has_method("_update_camera"):
  quit(4)
  return
 while not game._world_ready:await process_frame
 if OS.get_cmdline_user_args().has("--stride-stills"):
  game.set_process(false)
  game.set_process_input(false)
  root.mode=Window.MODE_WINDOWED
  root.size=Vector2i(1440,900)
  for i in 5:await process_frame
 field=game.field_control
 camera=game.world.camera
 game._update_camera()
 check(field.active and not field.first_person.active and field.avatar.visible,"initial F7 third person")
 var previous:=camera.global_transform
 var previous_near:=camera.near
 var note: Control=game.hud.tutorial
 var note_shown:=note.visible
 press(KEY_C)
 check(field.first_person.active and field.visible and not field.avatar.visible and camera.fov==63.,"C enters at eye height, does not remove farmer from world")
 check(not note.visible,"no clickable note behind the left wrist")
 var event:=InputEventMouseMotion.new()
 event.screen_relative=Vector2(65.,-1600.)
 game._input(event)
 check(camera.global_basis.z.y<-.98 and is_zero_approx(camera.global_basis.x.y),"look up without roll")
 press(KEY_ESCAPE)
 check(field.first_person.active and not field.avatar.visible and field.first_person.pointer_released,"Esc only releases the cursor; eye remains")
 press(KEY_ESCAPE)
 # Deliberate selector choice retains the original third-person framing.
 press(KEY_C)
 check(not field.first_person.active and field.avatar.visible and camera.global_transform.is_equal_approx(previous) and camera.near==previous_near,"selector restores prior field lens and framing")
 press(KEY_C)
 var spawn: Vector3=field.position
 await run_lane()
 check(field.position.distance_to(spawn)>2.,"starting view points along the open path")
 var carrot: Vector3=game.world.plot_position(0)+Vector3.UP*.18
 var tomato: Vector3=game.world.plot_position(1)+Vector3.UP*.21
 var before: int=farm.inventory.get("carrot",0)
 stand(Layout.FARM_RECT.position.x-.28,carrot.z-.20)
 aim(carrot)
 check(field._interactable.get("kind")!="plot","rail blocks harvest even when nearby")
 press(KEY_E)
 click(MOUSE_BUTTON_LEFT)
 stepping(Vector2.ZERO,29)
 check(farm.inventory.get("carrot",0)==before and farm.plots[0].crop=="carrot","no hidden E or mouse fallback")
 var gate: Dictionary=game.world.gates.entries.filter(func(entry):return entry.zone=="farm")[0]
 stand(gate.centre.x-.92,gate.centre.z)
 aim(gate.centre)
 check(field._interactable.get("kind")=="gate" and field.prompt.visible,"real garden hinge under reticle")
 press(KEY_E)
 check(farm.gates.get("farm",false) and field.avatar.gestures.kind=="gate","gate reacts to E")
 game.world.gates._process(.72)
 # main._wasd() maps physical W to +Y, not screen-space Vector2.UP.
 stepping(Vector2(0.,1.),48)
 check(field.position.x>gate.centre.x+.3 and camera.global_position.distance_to(field.position+Vector3.UP*field.first_person.EYE_HEIGHT)<.001,"W walks through the opened gate with camera")
 stand((carrot.x+tomato.x)*.5,carrot.z)
 aim(carrot)
 check(field._interactable.get("id")==0 and "收割" in field.prompt_text.text,"carrot targeted between two reachable plots")
 farm.plots[1].watered=false
 farm.plots[1].moisture=0.
 var prev_tomato: Dictionary=farm.plots[1].duplicate(true)
 aim(tomato,false)
 check(field._nearest_interaction().get("id")==1 and field._interactable.id==0,"ray moved from carrot to tomato before UI refreshed")
 press(KEY_E)
 check(not field._pending.is_valid() and farm.plots[0].crop=="carrot" and farm.plots[1]==prev_tomato,"a stale prompt cannot redirect E")
 aim(carrot)
 click(MOUSE_BUTTON_LEFT)
 check(field._pending.is_valid() and field.avatar.gestures.kind=="harvest","left click starts indicated harvest")
 press(KEY_C)
 check(field.first_person.active,"selector cannot interrupt a pending harvest")
 stepping(Vector2.ZERO,41)
 press(KEY_C)
 press(KEY_C)
 aim(carrot)
 check(farm.inventory.get("carrot",0)>before and farm.plots[0].crop=="" and farm.plots[1].crop=="tomato","only the chosen plot is harvested")
 var seeds: int=farm.seeds
 check("换种" in field.prompt_text.text,"empty bed advertises seed selection")
 var original:String=farm.selected_crop
 var pose_before:=camera.global_transform
 press(KEY_Q)
 check(field.first_person.active and farm.selected_crop!=original and farm.seeds==seeds and farm.plots[0].crop=="" and camera.global_transform.is_equal_approx(pose_before),"Q selects another seed in place without planting")
 press(KEY_Q,true)
 check(farm.selected_crop==original,"Shift Q cycles backwards")
 press(KEY_Q)
 var selected:String=farm.selected_crop
 aim(tomato,false)
 press(KEY_Q)
 check(farm.selected_crop==selected and farm.seeds==seeds,"stale empty-bed prompt does not switch seeds")
 aim(carrot)
 press(KEY_E)
 check(farm.plots[0].crop==selected and farm.seeds<seeds and field.avatar.gestures.kind=="seed","E plants the selected seed and consumes real stock")
 field._update_prompt()
 press(KEY_E)
 check(farm.plots[0].watered and field.avatar.gestures.kind=="water","water the new sowing")
 field._update_prompt()
 check("水分充足" in field.prompt_text.text and not field.prompt_text.text.begins_with("E"),"wet soil does not advertise another watering")
 exercise_animal()
 stepping(Vector2.ZERO,30)
 press(KEY_C)
 check(not field.first_person.active and field.avatar.visible,"C returns to third person")
 stand(gate.centre.x-.92,gate.centre.z)
 press(KEY_E)
 check(not farm.gates.get("farm",true) and field.avatar.gestures.kind=="gate","third person shares the gate gesture")
 press(KEY_C)
 press(KEY_TAB)
 press(KEY_ESCAPE)
 check(field.first_person.active and not field.avatar.visible and game.hud.root.visible,"Esc shows the hidden interface without changing view")
 check(not note.visible,"first-person cursor release does not show the blocked tutorial")
 note.hide()
 press(KEY_B)
 check(field.first_person.active and game.hud.buildings.panel.visible,"B opens ledger without discarding first person")
 press(KEY_ESCAPE)
 check(not note.visible and not game.hud.modal_open(),"closing the ledger preserves a previously hidden note")
 note.visible=note_shown
 press(KEY_F7)
 press(KEY_C)
 check(not field.active and not field.first_person.active,"observation mode remains unaffected")
 game.queue_free()
 await process_frame
 await process_frame
 print("FIRST_PERSON_WALK ",checks-failures,"/",checks)
 quit(int(failures>0))

func exercise_animal() -> void:
 var cow: Dictionary=farm.make_animal("cow")
 farm.animals.append(cow)
 farm.changed.emit()
 var actor: Node3D=game.residents.get_node("Animal_%d"%cow.id)
 var anchor:Vector2=game.world.animal_bounds(actor.habitat_key,actor.radius).get_center()
 if game.world.animal_point_clear(actor.habitat_key,anchor,actor.radius):actor.position=game.world.ground_position(anchor)
 var found:=false
 for i in 12:
  var at:Vector3=actor.position+Vector3(cos(TAU*float(i)/12.),0.,sin(TAU*float(i)/12.))*1.26
  stand(at.x,at.z)
  aim(actor.position+Vector3.UP*actor.height*.5)
  if field._interactable.get("kind")=="pet" and field._interactable.get("id")==actor.animal_id:
   found=true;break
 check(found,"cow interaction is reachable in its real current pasture")
 check(field._interactable.get("kind")=="pet","pet when there is no milk")
 press(KEY_E)
 check(cow.bond==5 and field.avatar.gestures.kind=="pet","real pet and shared gesture")
 check(game.hud.toast.visible and not game.hud.toast.get_global_rect().intersects(field.prompt.get_global_rect()),"pet result does not cover live gaze prompt")
 var coins: int=farm.coins
 click(MOUSE_BUTTON_RIGHT)
 check(cow.bond==5 and farm.coins==coins,"pet cooldown is unchanged")
 cow.ready=1
 field._update_prompt()
 check(field._interactable.get("kind")=="animal","ready animal offers collection")
 var milk: int=farm.inventory.get("milk",0)
 press(KEY_E)
 var cow_home:=actor.position
 actor.position=field.position+Vector3(3.7,0,0)
 stepping(Vector2.ZERO,40)
 check(farm.inventory.get("milk",0)==milk and cow.ready==1,"no remote gathering at contact")
 actor.position=cow_home
 aim(actor.position+Vector3.UP*actor.height*.5)
 press(KEY_E)
 stepping(Vector2.ZERO,40)
 check(farm.inventory.get("milk",0)>milk and cow.ready==0,"milk from nearby animal exactly once")
