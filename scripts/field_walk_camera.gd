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
var _reticle: DewPoint
var _saved: Dictionary={}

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

func can_walk() -> bool:
 return (field.active and not game.desktop_mode and not Farm.paused and not field.riding.busy()
  and not is_instance_valid(field.held) and not field.resource_work.active()
  and game.fishing.stage==game.fishing.Stage.IDLE
  and not game.hud.modal_open() and not game.hud.management_scroll.visible
  and not game.decorating.active and not game.building_editor.active and not game.forge_station.active
  and not (game.intro and game.intro.active))

func toggle() -> void:
 if active:
  leave()
  return
 if not can_walk() or field.airborne or field._pending.is_valid():return
 if not game.get_window().has_focus() and not game.qa_mode:return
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
 field.velocity=Vector2.ZERO
 field.avatar.hide()
 field.avatar.set_walk_camera(camera)
 game.hud.set_field_mode(true,true)
 if DisplayServer.get_name()!="headless" and game.get_window().has_focus():
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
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
 active=false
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
 game._camera_dirty=false
 var seated: bool=field.world.lake_harbor.field==field
 _reticle.visible=not seated and not field.rest.active()
 if seated:
  field.world.lake_harbor.sync_row_camera(self)
  return
 var standing_eye:=field.global_position+Vector3.UP*EYE_HEIGHT
 camera.global_transform=Transform3D(Basis(Vector3.UP,deg_to_rad(game._camera_yaw))*Basis(Vector3.RIGHT,-deg_to_rad(pitch)),field.rest.eye(standing_eye))

func mouse(event: InputEventMouse) -> void:
 if event is InputEventMouseMotion:
  if field.rest.active():field.rest.let_mouse_look()
  var look: Vector2=event.screen_relative
  game._camera_yaw=wrapf(game._camera_yaw-look.x*SENSITIVITY,-180.,180.)
  pitch=clampf(pitch+look.y*SENSITIVITY,-84.,84.)
  sync_camera()
 elif event is InputEventMouseButton and event.pressed:
  if event.button_index==MOUSE_BUTTON_LEFT:field.interact()
  elif event.button_index==MOUSE_BUTTON_RIGHT:field.interact(true)

func prompt(item: Dictionary) -> void:
 var found:=not item.is_empty()
 var usable: bool=found and item.get("enabled",true)
 if _reticle.ready_to_use!=usable:
  _reticle.ready_to_use=usable
  _reticle.queue_redraw()
 if not found:
  field.prompt.hide()
  return
 var caption: String=("E   " if usable else "")+item.label
 if item.kind=="animal":caption+="    ·    右键摸摸"
 if item.kind in ["animal","pet"] and field.encounter.can_offer():caption+="    ·    T 互动"
 if field.prompt_text.text!=caption:field.prompt_text.text=caption
 var fit: Vector2=field.prompt.get_combined_minimum_size()
 field.prompt.size=fit
 var position: Vector2=game.hud.root.size*Vector2(.5,.755)-fit*.5
 var notice: Control=game.hud.toast
 if notice.is_visible_in_tree() and Rect2(position,fit).intersects(Rect2(notice.position,notice.size).grow(9.)):
  position.y=maxf(12.,notice.position.y-fit.y-10.)
 field.prompt.position=position
 field.prompt.show()
