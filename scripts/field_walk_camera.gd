extends RefCounted

# Keep the production camera: grass, weather and aiming all read this same pose.
# The eyes are anchored to the feet, never the animated leaf crown or gait.
const EYE_HEIGHT:=1.12
const FOV:=63.
const SENSITIVITY:=.105
const Target=preload("res://scripts/field_walk_target.gd")

class DewPoint extends Control:
 var ready_to_use:=false
 func _draw() -> void:
  var p:=size*.5
  draw_circle(p,4.2,Color("233529ac"),true,-1.,true)
  draw_circle(p,2.55,Color("fff9dc"),true,-1.,true)
  if ready_to_use:
   draw_arc(p,9.,0.,TAU,36,Color("294636b0"),3.4,true)
   draw_arc(p,9.,0.,TAU,36,Color("e3f6c9"),1.65,true)

var field: Node3D
var game: Node3D
var camera: Camera3D
var active:=false
var pitch:=0.
var target:=Target.new()
var animal_pose:=preload("res://scripts/field_animal_pose.gd").new()
var _reticle: DewPoint
var _saved: Dictionary={}
var pointer_released:=false

func _pointer_blocked() -> bool:
 return game.desktop_mode or game.view_modal() or Farm.paused or game.hud.watching() or not game.hud.root.visible

func update_pointer() -> void:
 if not active:return
 # The private cottage viewport owns its own free-look pointer until departure.
 if game.farmhouse_visit.active:return
 if pointer_released or _pointer_blocked():_reticle.hide()
 if DisplayServer.get_name()=="headless":return
 if pointer_released or _pointer_blocked() or not game.get_window().has_focus():
  if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 elif Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
  game.get_viewport().gui_release_focus()
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func release_pointer() -> void:
 pointer_released=true
 update_pointer()

func resume_pointer() -> void:
 if not active or _pointer_blocked():return
 if not game.get_window().has_focus() and not game.qa_mode:return
 pointer_released=false
 update_pointer()

func focus_lost() -> void:
 if active:
  pointer_released=true
  if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE


func setup(player: Node3D) -> void:
 field=player
 game=field.game
 camera=field.world.camera
 target.setup(field,EYE_HEIGHT)
 _reticle=DewPoint.new()
 _reticle.name="WalkReticle"
 _reticle.z_index=77
 _reticle.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _reticle.size=Vector2(24.,24.)
 game.hud.root.add_child(_reticle)
 _reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
 _reticle.hide()

# Camera retention may allow a carried friend; tool/seat/house callers
# use the default empty-hands contract.
func can_walk(while_carrying:bool=false) -> bool:
 return (field.active and not game.desktop_mode and not Farm.paused and not field.riding.busy()
  and ((active and while_carrying) or not is_instance_valid(field.held)) and not field.resource_work.active()
  and game.fishing.stage==game.fishing.Stage.IDLE
  and not game.hud.modal_open() and not game.hud.management_scroll.visible
  and not game.decorating.active and not game.building_editor.active and not game.forge_station.active
  and not (game.intro and game.intro.active))

func toggle(force: bool=false) -> void:
 if active:
  leave()
  return
 if not force and (not can_walk() or field.airborne or field._pending.is_valid()):return
 if not force and not game.get_window().has_focus() and not game.qa_mode:return
 _saved={"yaw":game._camera_yaw,"pitch":game._camera_pitch,"size":game._camera_size,
  "near":camera.near,"mouse":Input.mouse_mode}
 game._select(null)
 # At the default doorstep the straight north lane just grazes the post.
 # Face the open path, but preserve any heading chosen by the player.
 if is_zero_approx(game._camera_yaw) and Vector2(field.position.x,field.position.z).is_equal_approx(field.SPAWN):
  game._camera_yaw=-3.
 game.get_viewport().gui_release_focus()
 pitch=10.
 active=true
 pointer_released=not game.get_window().has_focus() and not game.qa_mode
 field.world.forge_workshop.update_walk_view(field.position,true,true)
 field.velocity=Vector2.ZERO
 field.avatar.hide()
 field.avatar.set_walk_camera(camera)
 game.hud.set_field_mode(true,true)
 update_pointer()
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.fov=FOV
 camera.near=.045
 # 'size' drives proximity LOD even for perspective cameras.
 camera.size=field.FOLLOW_SIZE
 if field.world.lake_harbor.field==field:enter_boat()
 _reticle.show()
 sync_camera()
 field._update_prompt()

func leave() -> void:
 if not active:return
 field.rest.stop(false)
 if is_instance_valid(field.held):field.release(true)
 animal_pose.clear()
 active=false
 pointer_released=false
 field.world.forge_workshop.update_walk_view(field.position,field.active,false)
 if field.world.lake_harbor.field==field:field.world.lake_harbor.hide_row_gloves()
 release_mouse()
 _reticle.hide()
 field.prompt.hide()
 field._interactable={}
 field.avatar.set_walk_camera(null)
 field.avatar.show()
 field.velocity=Vector2.ZERO
 game._camera_yaw=_saved.yaw
 game._camera_pitch=_saved.pitch
 game._camera_size=_saved.size
 camera.near=_saved.near
 game.hud.set_field_mode(field.active)
 game._update_camera()
 _saved.clear()

func release_mouse() -> void:
 if _saved.has("mouse") and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  Input.mouse_mode=_saved.mouse

func enter_boat() -> void:
 field.avatar.clear_farm_gesture()
 game._camera_yaw=wrapf(rad_to_deg(field.world.lake_harbor.heading)+180.,-180.,180.)
 pitch=19.

func sync_camera() -> void:
 if game.view_override():return
 game._camera_dirty=false
 # Keep the actual aiming eye, without repeatedly dirtying the renderer when
 # there is no head motion. A temporary tool lens is restored on the next sync.
 if camera.projection!=Camera3D.PROJECTION_PERSPECTIVE:camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 if not is_equal_approx(camera.fov,FOV):camera.fov=FOV
 if not is_equal_approx(camera.near,.045):camera.near=.045
 var seated: bool=field.world.lake_harbor.field==field
 _reticle.visible=not seated and not field.rest.active() and not _pointer_blocked() and not pointer_released
 if seated:
  animal_pose.clear()
  field.world.lake_harbor.sync_row_camera(self)
  return
 var standing_eye:=field.global_position+Vector3.UP*EYE_HEIGHT
 var pose:=Transform3D(Basis(Vector3.UP,deg_to_rad(game._camera_yaw))*Basis(Vector3.RIGHT,-deg_to_rad(pitch)),field.rest.eye(standing_eye))
 if camera.global_transform!=pose:camera.global_transform=pose
 if is_instance_valid(field.held):field._update_held()
 var phase:=-1.
 for arc in field.arcs:
  if arc.get("impact","") in ["step_aside","kick"]:
   phase=clampf(float(arc.age)/.55,0.,1.)
   break
 animal_pose.update(camera,field.avatar,field.held,phase,field.held_age)

# Never let a stale reticle pick a newly-nearer animal or fire through a gate.
func animal_action(verb:String)->bool:
 if not active or not can_walk(true) or field.shore.wet() or field.rest.active():return false
 if is_instance_valid(field.held):
  if verb=="lift":return field.release()
  return false
 if not field.game.hud.root.is_visible_in_tree() or not field.encounter.can_offer() or not field.prompt.is_visible_in_tree():return false
 var item:Dictionary=target.find()
 if item.get("kind") not in ["animal","pet"] or not target.same(item,field._interactable):return false
 var actor:Node3D=game.residents.get_node_or_null("Animal_%d"%item.id)
 if not field.encounter.available(actor):return false
 if verb=="lift":
  if actor.data.type not in field.SMALL:
   game.hud.show_toast("这位伙伴太重，抱不起来")
   return false
  if not field.pickup(actor):return false
  sync_camera()
  field._update_prompt()
  return true
 if verb=="step_aside":
  if field.arcs.any(func(a):return a.get("impact","")=="step_aside"):return false
  field.encounter.bump(actor,verb)
  return actor.field_handled
 return false

func mouse(event: InputEventMouse) -> void:
 if event is InputEventMouseMotion:
  var look: Vector2=event.screen_relative
  if field.rest.creek_look(look,SENSITIVITY):
   sync_camera()
   return
  if field.rest.active():field.rest.let_mouse_look()
  game._camera_yaw=wrapf(game._camera_yaw-look.x*SENSITIVITY,-180.,180.)
  pitch=clampf(pitch+look.y*SENSITIVITY,-84.,84.)
  sync_camera()
 elif event is InputEventMouseButton and event.pressed:
  if is_instance_valid(field.held):
   if event.button_index==MOUSE_BUTTON_RIGHT:animal_action("lift")
  elif event.button_index==MOUSE_BUTTON_LEFT:
   if event.shift_pressed:animal_action("step_aside")
   else:field.interact()
  elif event.button_index==MOUSE_BUTTON_RIGHT:
   if not _dress_plot():field.interact(true)

# A dedicated alternative on plots. Watering/harvesting keep E/left click,
# and right-click still pets animals or lowers a carried resident.
func _dress_plot()->bool:
 if not active or not can_walk() or not field.encounter.can_offer() or not field.prompt.is_visible_in_tree():return false
 var shown:Dictionary=field._interactable
 if shown.get("kind")!="plot":return false
 var item:Dictionary=target.find()
 if not target.same(shown,item) or not Farm.compost.can_dress_plot(int(item.id)):return false
 if field.with_hand_work("fertilize",int(item.id),Farm.fertilize_plot.bind(int(item.id))):
  field._play("work")
  field.avatar.farm_gesture("compost",game.world.plot_position(int(item.id)))
  field._update_prompt()
 return true

func _seed_target(item:Dictionary)->bool:
 if item.get("kind")!="plot":return false
 var index:=int(item.get("id",-1))
 return index>=0 and index<Farm.plots.size() and Farm.construction.plot_open(index) and Farm.plots[index].crop==""

# Selection alone is free. E/left click still performs the normal planting transaction.
func cycle_seed(direction:int)->bool:
 if not active or not can_walk() or not field.prompt.is_visible_in_tree():return false
 var item:Dictionary=target.find()
 if not _seed_target(item) or not target.same(field._interactable,item):return false
 var crops:Array=Farm.CROP_DATA.keys()
 var start:=crops.find(Farm.selected_crop)
 for step in range(1,crops.size()+1):
  var next:String=crops[posmod(start+direction*step,crops.size())]
  if not Farm.crop_lock_reason(next).is_empty():continue
  Farm.selected_crop=next
  field._update_prompt()
  return true
 return false

func prompt(item: Dictionary) -> void:
 var found:=not item.is_empty()
 var usable: bool=found and item.get("enabled",true)
 var dress:bool=found and item.kind=="plot" and field.encounter.can_offer() and Farm.compost.can_dress_plot(int(item.id))
 if _reticle.ready_to_use!=(usable or dress):
  _reticle.ready_to_use=usable or dress
  _reticle.queue_redraw()
 if not found:
  field.prompt.hide()
  return
 var caption: String=("E   " if usable else "")+item.label
 if _seed_target(item):caption+="   ·   Q / Shift+Q 换种"
 if dress:caption+="   ·   右键施肥"
 if item.kind=="animal":caption+="    ·    右键摸摸"
 if item.kind in ["animal","pet"] and field.encounter.can_offer():
  var actor:Node3D=game.residents.get_node_or_null("Animal_%d"%item.id)
  if actor and actor.data.type in field.SMALL:caption+="   ·   F 抱起"
  caption+="   ·   Shift+左键让路   ·   T 互动"
 if field.prompt_text.text!=caption:field.prompt_text.text=caption
 var fit: Vector2=field.prompt.get_combined_minimum_size()
 field.prompt.size=fit
 # Cradling lives in the lower half of the actual first-person view; never
 # put the helper chip over the resident or the two supporting hands.
 var position:Vector2=game.hud.root.size*Vector2(.5,.30 if item.kind=="cradle" else .755)-fit*.5
 var notice: Control=game.hud.toast
 if notice.is_visible_in_tree() and Rect2(position,fit).intersects(Rect2(notice.position,notice.size).grow(9.)):
  position.y=maxf(12.,notice.position.y-fit.y-10.)
 field.prompt.position=position
 field.prompt.show()
