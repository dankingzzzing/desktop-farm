extends CanvasLayer
## A separate local 3D world: visiting never replaces/reloads the farm.
signal returned

const Art := preload("res://scripts/casino_art.gd")
const Economy := preload("res://scripts/casino_economy.gd")
const Side := preload("res://scripts/casino_side.gd")
const SECONDARY := Vector3(6.5,0,-3.0)
const Screen := preload("res://scripts/casino_hud.gd")
const Pickup := preload("res://scripts/pickup_visual.gd")
const ENTRY := Vector3(0,0,6)
const PARK := Vector3(0,0,13)
const EXIT := Vector3(-9,0,9)
const LIFT := Vector3(9,0,9)
# Keep lift arrivals in the same east-wall foyer on every floor.
const LIFT_LANDING := LIFT + Vector3(-.55,.02,.34)
const LiftControl := preload("res://scripts/casino_lift_control.gd")
const Speech := preload("res://scripts/casino_speech.gd")
const DialogueBubble := preload("res://scripts/casino_dialogue_bubble.gd")
const DOORMAN_DELAY := .62
const DOORMAN_NUDGE := .29
const ROLE_DIALOGUE := {
 "dice_dealer":["骰桌荷官","骰盅已经放好。你可以先看台面。"],
 "cashier":["前台收银员","金币兑筹码是一比一。需要会员卡也可以来找我。"],
 "mechanic":["弹珠技师","四道木槽刚检查过，弹珠落在哪里都看得见。"],
 "card_dealer":["牌桌荷官","两张牌都在桌上，等翻开就知道了。"],
 "tea_server":["茶侍","茶盏可以先免费观察，不必急着选。"],
 "usher":["迎宾","二楼的茶席在右边。想下楼就按电梯。"],
 "croupier":["轮盘荷官","轮盘上的格子就是结果，别只看珠子转了几圈。"],
 "steward":["赛务员","木驹都站好了，过来看台面也行。"],
 "curator":["观星讲解员","往窗边看，桥灯已经点起来了。"],
 "arcade_helper":["街机勤务员","长凳刚擦过，可以在这里歇一歇。"],
 "bench_visitor":["折耳兔","我先坐一会儿，等它们把机器修好。"],
 "coatroom_attendant":["衣帽勤务员","这里是茶座，牌桌在大厅里面。"],
 "salon_visitor":["折耳兔","大厅那盏奶油色的灯真好看。"],
 "lounge_attendant":["观景勤务员","窗边能看见河。坐久一点也没关系。"],
 "window_visitor":["观景狐","你听，外面比大厅安静多了。"],
 "lift_concierge":["电梯门卫","要上哪层？先看卡，后开门。"],
}
const WorldCamera := preload("res://scripts/casino_world_camera.gd")
const TABLE := Vector3(0,0,0)
const CASHIER := Vector3(-9,0,3)
const REACH := 2.7
const DICE_PICK_LAYER := 1 << 6
const DICE_CONTROL_REACH := 2.35
const DICE_STAKE_STEP := 5

var active := false
var floor_index := 0
var stage := ""
var art: Node3D
var set_piece: Node3D
var soundscape: Node
var _table_target := ""
var _world_actor: Node3D
var _pre_table_view := Transform3D.IDENTITY
var _table_view_active := false
var _last_world_frame: Array = []
var _dice_spatial := false
var _dice_input_suspended := false
var _dice_choice := ""
var _dice_stake := 0
var _dice_receipt := ""
var _dice_receipt_left := 0.0
var _lift_menu := false
var _exchange_menu := false
var _counter_view_active := false
var _pre_counter_view := Transform3D.IDENTITY
var _speech: Node
var _dialogue_bubble: CanvasLayer
var _pending_floor := 0
var _pending_gate_time := 0.
var _gate_cooldown := 0.
var _pending_nudge := Vector3.ZERO
var _lift_wallet: Array = []
var _lift_reticle: Label
var _cup: Dictionary = {}
var room: SubViewport
var screen: CanvasLayer
var body: CharacterBody3D
var view: Camera3D
var vehicle: Node3D
var _ride := 0.0
var _steer := 0.0
var _ended := false
var _pitch := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
 layer=140
 _rng.randomize()
 var container:=SubViewportContainer.new()
 container.name="CasinoViewportHost"
 container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 container.stretch=true
 container.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(container)
 room=SubViewport.new()
 room.name="CasinoWorld"
 room.own_world_3d=true
 room.handle_input_locally=false
 room.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 room.msaa_3d=get_viewport().msaa_3d
 container.add_child(room)
 art=Art.new()
 room.add_child(art)
 screen=Screen.new()
 add_child(screen)
 screen.layer=layer+1
 screen.action.connect(_action)
 _lift_reticle=Label.new()
 _lift_reticle.name="LiftAim"
 _lift_reticle.text="+"
 _lift_reticle.add_theme_font_size_override("font_size",20)
 _lift_reticle.add_theme_color_override("font_color",Color("f3dab0"))
 _lift_reticle.add_theme_color_override("font_outline_color",Color("252224"))
 _lift_reticle.add_theme_constant_override("outline_size",5)
 _lift_reticle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _lift_reticle.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 _lift_reticle.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(_lift_reticle)
 _lift_reticle.set_anchors_preset(Control.PRESET_CENTER)
 _lift_reticle.offset_left=-12.
 _lift_reticle.offset_top=-12.
 _lift_reticle.offset_right=12.
 _lift_reticle.offset_bottom=12.
 _lift_reticle.hide()
 body=CharacterBody3D.new()
 body.name="Visitor"
 body.floor_snap_length=.25
 var shape:=CollisionShape3D.new()
 var capsule:=CapsuleShape3D.new()
 capsule.radius=.28
 capsule.height=1.46
 shape.shape=capsule
 shape.position.y=.75
 body.add_child(shape)
 view=Camera3D.new()
 view.name="VisitorCamera"
 view.position.y=1.33
 view.fov=68.
 view.near=.05
 body.add_child(view)
 room.add_child(body)
 view.make_current()
 _speech=Speech.new()
 add_child(_speech)
 _dialogue_bubble=DialogueBubble.new()
 add_child(_dialogue_bubble)
 soundscape=preload("res://scripts/casino_sound.gd").new()
 add_child(soundscape)
 screen.table_cue.connect(_table_sound)
 _switch_room(0)
 active=true
 stage="drive"
 vehicle=Pickup.new()
 vehicle.name="ArrivalCar"
 set_piece.add_child(vehicle)
 var own_pickup:bool=Farm.pickup.owned() and Farm.delivery.is_empty()
 var paint:Dictionary=Farm.pickup.appearance() if own_pickup else {"body":"527267","roof":"e8d3a7"}
 vehicle.configure(paint,0,0,2)
 vehicle.position=Vector3(0,0,28)
 vehicle.rotation.y=PI
 body.position=Vector3(2.4,1.0,32)
 view.look_at(Vector3(0,1.1,12))
 _capture(false)
 screen.show_arrival("金穗会馆",("自家皮卡" if own_pickup else "会馆接驳车")+" · W 加速 · A/D 微调方向",true)

func _exit_tree() -> void:
 if active:_capture(false)

func _notification(what:int) -> void:
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and active:
  _capture(false)
  _pending_floor=0
  _pending_nudge=Vector3.ZERO
  _dismiss_dialogue()
  if _dice_spatial:
   _dice_input_suspended=true
   _refresh_dice_controls(0.)

func _switch_room(index:int, from_lift:=false) -> void:
 _finish_world_table()
 _dismiss_dialogue()
 _restore_counter_view()
 _exchange_menu=false
 _pending_floor=0
 _pending_nudge=Vector3.ZERO
 _gate_cooldown=0.
 _lift_menu=false
 _lift_wallet=[]
 _table_target=""
 _cup={}
 soundscape.set_room(index)
 if is_instance_valid(set_piece):
  art.remove_child(set_piece)
  set_piece.queue_free()
 floor_index=index
 set_piece=art.build_exterior() if index==0 else art.build_floor(index)
 art.add_child(set_piece)
 soundscape.bind_staff_room(set_piece,view,screen.is_open)
 var lift_arrival:=from_lift and index>0
 body.position=LIFT_LANDING if lift_arrival else PARK + Vector3(0,.02,1.3 if index==0 else 0.)
 body.velocity=Vector3.ZERO
 body.rotation=Vector3(0.,PI*.5,0.) if lift_arrival else Vector3.ZERO
 view.rotation=Vector3.ZERO
 _pitch=0.0
 if index==0:
  _arrival_lanterns()
 _update_hud()

func _arrival_lanterns() -> void:
 const ModelPath := "res://assets/environment/casino_lantern_cc0.glb"
 var model := load(ModelPath) as PackedScene if ResourceLoader.exists(ModelPath) else null
 if model==null:return
 for side in [-1,1]:
  var mount:=MeshInstance3D.new()
  var brace:=BoxMesh.new()
  brace.size=Vector3(.32,.08,.36)
  mount.mesh=brace
  var metal:=StandardMaterial3D.new()
  metal.albedo_color=Color("957649")
  metal.metallic=.58
  mount.material_override=metal
  mount.position=Vector3(side*3.9,1.75,11.)
  set_piece.add_child(mount)
  var lamp:=model.instantiate() as Node3D
  lamp.name="ArrivalLanternLeft" if side<0 else "ArrivalLanternRight"
  lamp.position=mount.position+Vector3(0,.05,0)
  lamp.scale=Vector3.ONE*1.15
  set_piece.add_child(lamp)

func _finish_arrival() -> void:
 if stage not in ["drive","exit_car"]:return
 soundscape.set_arrival_motion(0.)
 stage="walk"
 if is_instance_valid(vehicle):
  vehicle.position=Vector3(0,0,13)
  vehicle.rotation.y=PI
 body.position=Vector3(1.85,.025,12.5)
 body.rotation=Vector3.ZERO
 view.rotation=Vector3.ZERO
 _pitch=0.
 screen.clear_arrival()
 _capture(true)
 _update_hud()

func _process(delta:float) -> void:
 if not active:return
 if _table_view_active:
  _sync_world_frame()
  _refresh_dice_controls(delta)
 if stage=="drive":
  _ride+=delta*(1.65 if get_window().has_focus() and Input.is_physical_key_pressed(KEY_W) else 1.)
  var t:=clampf(_ride/3.8,0.,1.)
  soundscape.set_arrival_motion(sin(PI*t))
  var eased:=smoothstep(0.,1.,t)
  var steer_input:=0.
  if get_window().has_focus():
   steer_input=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
  _steer=move_toward(_steer,steer_input*1.25*(1.-smoothstep(.62,.98,t)),delta*2.4)
  vehicle.position=Vector3(_steer,0,lerpf(28.,13.,eased))
  vehicle.rotation.y=lerp_angle(vehicle.rotation.y,PI-steer_input*.11*(1.-t),minf(delta*8.,1.))
  var next:=vehicle.position+Vector3(lerpf(3.8,2.1,eased),lerpf(1.0,.15,eased),lerpf(4.6,1.35,eased))
  body.position=next
  view.look_at(Vector3(0,1.32,6.8))
  if t>=1.:
   soundscape.set_arrival_motion(0.)
   soundscape.play_transition("park")
   vehicle.position=Vector3(0,0,13)
   vehicle.rotation.y=PI
   stage="exit_car"
   _ride=0.
   screen.show_arrival("已抵达金穗会馆","停靠 · 下车",true)
 elif stage=="exit_car":
  _ride+=delta
  var t:=smoothstep(0.,1.,clampf(_ride/.85,0.,1.))
  body.position=Vector3(lerpf(2.1,1.85,t),lerpf(.15,.025,t),lerpf(14.35,12.5,t))
  view.look_at(Vector3(0,1.6,6.))
  if _ride>=.85:_finish_arrival()

func _physics_process(delta:float) -> void:
 if not active or stage!="walk":return
 _advance_doorman(delta)
 _apply_doorman_nudge()
 if not body.is_on_floor():body.velocity.y-=19.*delta
 else:body.velocity.y=-.2
 var direction:=Vector2.ZERO
 if _walking_input():
  direction=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
   float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
 var speed:=4.8 if Input.is_physical_key_pressed(KEY_SHIFT) else 3.45
 var wanted:=body.basis*Vector3(direction.x,0,direction.y).limit_length()*speed
 body.velocity.x=move_toward(body.velocity.x,wanted.x,delta*23.)
 body.velocity.z=move_toward(body.velocity.z,wanted.z,delta*23.)
 body.move_and_slide()
 if body.position.y < -4.:
  body.position=PARK+Vector3(0,.06,0)
  body.velocity=Vector3.ZERO
 _update_hud()

func _walking_input() -> bool:
 return _pending_floor==0 and get_window().has_focus() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not screen.is_open()

func handle_input(event:InputEvent) -> bool:
 if not active:return false
 if event is InputEventKey and event.pressed and not event.echo:
  var key:Key=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
  if stage in ["drive","exit_car"] and key in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE]:
   _finish_arrival()
   return true
  if stage!="walk":return false
  if key==KEY_ESCAPE:
   _pending_floor=0
   _pending_nudge=Vector3.ZERO
   _dismiss_dialogue()
   if screen.is_open():_close_panel()
   elif Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:_capture(false)
   else:_leave()
   return true
  if _pending_floor>0:return true
  var command_chord:bool=event.alt_pressed or event.ctrl_pressed or event.meta_pressed
  if _dice_table_open():
   if not command_chord and (key==KEY_F1 or (key==KEY_TAB and _dice_spatial)):
    _set_dice_spatial(not _dice_spatial)
    return true
   if _dice_spatial and key==KEY_E:
    if not command_chord:_activate_dice_control()
    return true
  if not screen.is_open() and key==KEY_R:
   _receipts()
   return true
  if not screen.is_open() and key==KEY_E:
   if command_chord:return false
   if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:_capture(true)
   else:
    var aim:=_looked_lift_floor()
    if aim>0:_press_lift_button(aim)
    elif not _enter_aimed_dice() and not _talk_to_looked_actor():_interact(_target())
   return true
  if _walking_input() and key==KEY_SPACE:
   if body.is_on_floor():body.velocity.y=5.1
   return true
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and stage=="walk" and _dice_spatial and _dice_table_open():
  if not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed:_activate_dice_control()
  return true
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and stage=="walk" and _walking_input():
  var aim:=_looked_lift_floor()
  if aim>0:
   _press_lift_button(aim)
   return true
  if not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed and _enter_aimed_dice():return true
 if event is InputEventMouseMotion and _dice_spatial and _dice_table_open() and _dice_can_point():
  _turn_table_view(event.screen_relative)
  return true
 if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and (
  (not _dice_spatial and _table_view_active and screen.world_pointer_available(event.position))
  or (_exchange_menu and screen.counter_pointer_available(event.position))):
  _turn_table_view(event.screen_relative)
  return true
 if event is InputEventMouseMotion and _walking_input():
  body.rotate_y(-event.screen_relative.x*.0021)
  _pitch=clampf(_pitch-event.screen_relative.y*.0021,-1.22,1.22)
  view.rotation.x=_pitch
  return true
 return false

func _turn_table_view(motion:Vector2) -> void:
 var angle:=view.rotation
 angle.y=wrapf(angle.y-motion.x*.0021,-PI,PI)
 angle.x=clampf(angle.x-motion.y*.0021,-1.22,1.22)
 view.rotation=angle

func _capture(want:bool) -> void:
 if DisplayServer.get_name()!="headless":
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if want else Input.MOUSE_MODE_VISIBLE

func _target() -> String:
 var p:=Vector2(body.position.x,body.position.z)
 var entries:Dictionary={"entrance":ENTRY,"farm":Vector3(5,0,14)} if floor_index==0 else {"lift":LIFT,"exit":EXIT,"table":TABLE,"secondary":SECONDARY}
 if floor_index==1:entries["cashier"]=CASHIER
 var best:=REACH
 var target:=""
 for key in entries:
  var spot:Vector3=entries[key]
  var d:=p.distance_to(Vector2(spot.x,spot.z))
  # The threshold is an open vestibule, not a prompt floating in front of a wall.
  if key=="entrance" and p.y<spot.z:
   d=p.distance_to(Vector2(0.,clampf(p.y,0.,spot.z)))
  if d<best:
   best=d
   target=key
 return target

func _looked_actor() -> Node3D:
 if floor_index<1 or screen.is_open() or _pending_floor>0:return null
 var eye:=view.global_position
 var trace:=PhysicsRayQueryParameters3D.create(eye,eye-view.global_basis.z*REACH,1,[body.get_rid()])
 var hit:=view.get_world_3d().direct_space_state.intersect_ray(trace)
 if hit.is_empty() or not hit.collider is StaticBody3D:return null
 var actor: Node3D=hit.collider.get_parent() as Node3D
 return actor if actor!=null and ROLE_DIALOGUE.has(str(actor.get_meta("role",""))) else null

func _talk_to_looked_actor() -> bool:
 var actor:=_looked_actor()
 if actor==null:return false
 var role:=str(actor.get_meta("role",""))
 var words:Array=ROLE_DIALOGUE[role]
 if role=="cashier" and _target()=="cashier":
  # Looking directly at the front-desk clerk still opens the actual service.
  _exchange()
 _talk(actor,role,words[0],words[1])
 return true

func _looked_lift_floor() -> int:
 if stage!="walk" or floor_index<1 or _target()!="lift" or screen.is_open():return 0
 var eye:=view.global_position
 var ray:=PhysicsRayQueryParameters3D.create(eye,eye-view.global_basis.z*3.45,1|LiftControl.PICK_LAYER)
 ray.collide_with_areas=true
 ray.exclude=[body.get_rid()]
 var hit:=view.get_world_3d().direct_space_state.intersect_ray(ray)
 if hit.is_empty() or not hit.collider is Area3D:return 0
 return int(hit.collider.get_meta("lift_floor",0))

func _press_lift_button(level:int) -> void:
 if stage!="walk" or _pending_floor>0 or _target()!="lift" or screen.is_open() or level not in [1,2,3]:return
 if level==floor_index:
  screen.notice("已在 %dF。"%level)
 elif not _lift_access(level):
  _report_lift_lock(level)
 else:
  _travel_floor(level)

func _lift_access(level:int) -> bool:
 return level in [1,2,3] and (level<=floor_index or _qualified(level))

func _qualified(level:int) -> bool:
 return Economy.has_floor_membership(level,Farm.coins,Farm.casino_chips,Farm.casino_membership_tier)

func _doorman() -> Node3D:
 return set_piece.get_node_or_null("CasinoGatekeeper") as Node3D if is_instance_valid(set_piece) else null

func _talk(actor:Node3D, voice:String, speaker:String, line:String, stern:=false) -> void:
 if not is_instance_valid(actor) or not is_instance_valid(_dialogue_bubble):return
 var anchor:=actor.get_node_or_null("TalkAnchor") as Node3D
 if anchor==null:anchor=actor.get_node_or_null("MotionCrown") as Node3D
 if anchor==null:anchor=actor
 if _exchange_menu and screen.is_open():
  # Keep the checkout controls unobscured, including at narrow window sizes.
  screen.show_counter_line(speaker,line)
 else:_dialogue_bubble.show_line(view,anchor,speaker,line,stern)
 _speech.play_voice(voice,stern)

func _staff_talk(station:String, line:String) -> void:
 var cast:=set_piece.get_node_or_null("CasinoStaff")
 if cast==null:return
 for child in cast.get_children():
  if child is Node3D and str(child.get_meta("station",""))==station:
   var role:=str(child.get_meta("role",""))
   var speaker: String={"cashier":"前台收银员","dice_dealer":"骰桌荷官","card_dealer":"牌桌荷官","croupier":"轮盘荷官","mechanic":"弹珠技师","tea_server":"茶侍","steward":"赛务员"}.get(role,"会馆职员")
   _talk(child,role,speaker,line)
   return

func _dismiss_dialogue() -> void:
 if is_instance_valid(_speech):_speech.stop()
 if is_instance_valid(_dialogue_bubble):_dialogue_bubble.clear()

func _report_lift_lock(level:int) -> void:
 var reason:=Economy.floor_access_reason(level,Farm.coins,Farm.casino_chips,Farm.casino_membership_tier)
 var minimum: String="1 万" if level==2 else "10 万"
 var membership: String="银穗卡" if level==2 else "金穗卡"
 var line: String="站住。%dF 要有 %s 可用资产。"%[level,minimum] if reason=="insufficient_assets" else "站住。没带%s？先去一楼前台办。"%membership
 if _gate_cooldown>0.:return
 _gate_cooldown=.83
 var guard:=_doorman()
 if is_instance_valid(guard):
  guard.react(true)
  _talk(guard,"lift_concierge","电梯门卫",line,true)
  if _target()=="lift":
   var away:=body.global_position-guard.global_position
   away.y=0.
   if away.length_squared()>.001:_pending_nudge=away.normalized()*DOORMAN_NUDGE
 else:screen.notice(line)

func _apply_doorman_nudge() -> void:
 if _pending_nudge.is_zero_approx():return
 var motion:=_pending_nudge
 _pending_nudge=Vector3.ZERO
 if not body.is_on_floor() or _target()!="lift":return
 # Sample the same floor under the intended landing. In a jump, at an edge,
 # or against walls, the guard never teleports or imparts velocity.
 var end:=body.global_position+motion
 var probe:=PhysicsRayQueryParameters3D.create(end+Vector3.UP*.13,end-Vector3.UP*.26,1,[body.get_rid()])
 var floor_hit:=view.get_world_3d().direct_space_state.intersect_ray(probe)
 if floor_hit.is_empty() or (floor_hit.normal as Vector3).y<.78:return
 body.move_and_collide(motion)
 body.velocity.x=0.
 body.velocity.z=0.

func _advance_doorman(delta:float) -> void:
 _gate_cooldown=maxf(0.,_gate_cooldown-delta)
 if _pending_floor==0:return
 if _target()!="lift":
  _pending_floor=0
  _dismiss_dialogue()
  return
 _pending_gate_time-=delta
 if _pending_gate_time>0.:return
 var level:=_pending_floor
 _pending_floor=0
 if _lift_access(level):_arrive_floor(level)
 else:
  _gate_cooldown=0.
  _report_lift_lock(level)

func _travel_floor(level:int) -> void:
 if level==floor_index or not _lift_access(level) or _pending_floor>0:return
 if level<floor_index:
  _arrive_floor(level)
  return
 var guard:=_doorman()
 if not is_instance_valid(guard):
  _arrive_floor(level)
  return
 if screen.is_open():_close_panel()
 _pending_floor=level
 _pending_gate_time=DOORMAN_DELAY
 body.velocity.x=0.
 body.velocity.z=0.
 guard.react(false)
 _talk(guard,"lift_concierge","电梯门卫","贵宾，卡验过了。里面请！")

func _arrive_floor(level:int) -> void:
 _switch_room(level,true)
 _close_panel()
 soundscape.play_transition("lift")
 screen.notice("已到达 %dF · %s"%[level,LiftControl.FLOOR_TITLE[level-1]])

func _update_hud() -> void:
 if floor_index>0:
  var wallet: Array=[floor_index,Farm.coins,Farm.casino_chips,Farm.casino_membership_tier]
  if wallet!=_lift_wallet:
   _lift_wallet=wallet
   var control:=set_piece.get_node_or_null("LiftControl")
   if control:
    var access: Array[bool]=[_lift_access(1),_lift_access(2),_lift_access(3)]
    control.set_access(floor_index,access)
 _lift_reticle.visible=_pending_floor==0 and floor_index>0 and stage=="walk" and not screen.is_open() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and _target()=="lift"
 var copy:="WASD 移动 · 空格跳跃 · E 互动 · R 收据"
 if stage=="walk":
  if not screen.is_open() and DisplayServer.get_name()!="headless" and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
   copy="E 继续探索 · Esc 返回农场"
  else:
   var texts:={"entrance":"E 进入会馆","farm":"E 上车返回农场","exit":"E 兑换筹码" if floor_index==1 else "E 返回一楼",
    "cashier":"E 前台 · 会员与筹码","lift":"E 打开电梯","table":"E 查看本桌规则","secondary":"E 入座 · "+str(Side.TABLES.get(floor_index,{}).get("title","小游戏"))}
   var station:=_target()
   copy=texts.get(station,copy)
   if station=="table" and _dice_controls()!=null:copy="E 使用骰桌 · 对准按钮也可点击"
   if not screen.is_open() and (station!="lift" or _looked_lift_floor()==0):
    var hovered:=_looked_actor()
    if hovered!=null:
     copy="E 前台 · 会员与筹码" if str(hovered.get_meta("role",""))=="cashier" else "E 与 %s 交谈"%ROLE_DIALOGUE[str(hovered.get_meta("role",""))][0]
   if station=="lift" and not screen.is_open():
    var selected:=_looked_lift_floor()
    if selected>0:
     if selected==floor_index:copy="%dF · 当前楼层"%selected
     elif _lift_access(selected):copy="E / 左键 · 前往 %dF"%selected
     else:copy="E / 左键 · 向门卫问 %dF 通行"%selected
 screen.set_hud(floor_index,Farm.coins,Farm.casino_chips,copy)

func _interact(target:String) -> void:
 if _pending_floor>0:return
 _dismiss_dialogue()
 var cast:=set_piece.get_node_or_null("CasinoStaff")
 if target!="cashier" and cast and cast.has_method("cue_for"):cast.cue_for(target)
 match target:
  "entrance":
   _switch_room(1)
   soundscape.play_transition("entry")
   _capture(true)
  "farm":_leave()
  "exit":
   if floor_index>1:
    _switch_room(1)
    _capture(true)
   else:_exchange()
  "cashier":
   _exchange()
   _staff_talk("cashier","办卡不扣金币，前台也能兑换筹码。")
  "lift":
   var floors:Array=[]
   for i in range(1,4):
    var rules:=Economy.floor_rules(i)
    rules["unlocked"]=_lift_access(i)
    rules["asset_min"]=Economy.membership_minimum(i)
    if i>floor_index and i>1:rules["membership"]=("银穗卡" if i==2 else "金穗卡")
    if i>1:rules["has_card"]=Farm.casino_membership_tier>=i
    floors.append(rules)
   _capture(false)
   _lift_menu=true
   screen.show_lift(floor_index,Farm.coins,Farm.casino_chips,floors)
  "table","secondary":
   _table(target)
   if not _dice_spatial:_staff_talk(target,"慢慢看。台面准备好了。")

func _receipts() -> void:
 _capture(false)
 screen.show_receipts()

func _exchange() -> void:
 var at_counter:=_target()=="cashier"
 var opening:=not _exchange_menu
 _capture(false)
 _exchange_menu=true
 if at_counter and opening:
  _counter_view_active=true
  _pre_counter_view=view.transform
  var staff:=set_piece.get_node_or_null("CasinoStaff")
  if staff:
   staff.cue_for("cashier")
   _frame_cashier(staff.get_node_or_null("CrewCashier") as Node3D)
 screen.show_exchange(Farm.coins,Farm.casino_chips,Economy.exchange_limit(Farm.coins,Farm.casino_chips),Economy.FARM_RESERVE,Farm.casino_membership_tier if at_counter else 0)

func _frame_cashier(clerk:Node3D) -> void:
 if clerk==null:return
 var eye:=view.global_position
 var crown:=clerk.get_node_or_null("MotionBody/MotionCrown") as Node3D
 var face:=clerk.global_position+Vector3.UP*1.39
 if crown:face=crown.to_global(Vector3(0,.16,.33))
 var to_actor:=face-eye
 if to_actor.length_squared()<.32:return
 # The player stays exactly where they are. Don't turn into a service post;
 # only compose the staffed desk when its face is directly visible.
 var ray:=PhysicsRayQueryParameters3D.create(eye,face,1,[body.get_rid()])
 var hit:=view.get_world_3d().direct_space_state.intersect_ray(ray)
 if not hit.is_empty() and hit.collider.get_parent()!=clerk:return
 var viewport:=view.get_viewport().get_visible_rect()
 if viewport.size.x<1. or viewport.size.y<1.:return
 var ray_local:=view.project_local_ray_normal(viewport.position+viewport.size*Vector2(.33,.47))
 view.global_basis=WorldCamera.upright_aim(to_actor.normalized(),ray_local)
func _restore_counter_view() -> void:
 if not _counter_view_active:return
 view.transform=_pre_counter_view
 _counter_view_active=false

func _cashier_completed(kind:String) -> void:
 if _target()!="cashier":return
 var staff:=set_piece.get_node_or_null("CasinoStaff")
 if staff:staff.service_completed(kind)

func _dice_controls() -> Node3D:
 if floor_index!=1 or not is_instance_valid(set_piece):return null
 return set_piece.get_node_or_null("CasinoLiveTable/DiceControls") as Node3D

func _dice_table_open() -> bool:
 return _table_view_active and _table_target=="table" and screen.is_open() and _dice_controls()!=null

func _dice_can_point() -> bool:
 return not _dice_input_suspended and get_window().has_focus() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED

func _looked_station_control(controls:Node3D,tag:StringName,pick_layer:int,reach:float) -> String:
 # One ray, first collision wins. A wall/solid furniture can hide buttons.
 var eye:=view.global_position
 var ray:=PhysicsRayQueryParameters3D.create(eye,eye-view.global_basis.z*reach,1|pick_layer,[body.get_rid()])
 ray.hit_from_inside=true
 var hit:=view.get_world_3d().direct_space_state.intersect_ray(ray)
 var collider:=hit.get("collider") as StaticBody3D
 if collider==null or not controls.is_ancestor_of(collider):return ""
 return str(collider.get_meta(tag,""))

func _looked_dice_action() -> String:
 if stage!="walk" or _target()!="table" or _pending_floor>0:return ""
 var controls:=_dice_controls()
 if controls==null:return ""
 var aimed:=_looked_station_control(controls,&"casino_dice_action",DICE_PICK_LAYER,DICE_CONTROL_REACH)
 return aimed if aimed in ["low","high","stake","roll"] else ""

func _enter_aimed_dice() -> bool:
 if screen.is_open() or not _dice_can_point():return false
 var aimed:=_looked_dice_action()
 if aimed.is_empty():return false
 _dismiss_dialogue()
 _table("table",true)
 # The click that enters the station is never a roll.
 if aimed!="roll":_activate_dice_control()
 return true

func _set_dice_spatial(spatial:bool) -> void:
 if not _dice_table_open() or _dice_spatial==spatial:return
 if spatial:
  var draft:Dictionary=screen.dice_values()
  _dice_choice=str(draft.get("choice",""))
  _dice_stake=int(draft.get("wager",_dice_stake))
 else:screen.set_dice_values(_dice_choice,_dice_stake)
 _dice_spatial=spatial
 _dice_input_suspended=false
 screen.set_dice_spatial(spatial)
 _capture(spatial)
 _refresh_dice_controls(0.)

func _refresh_dice_controls(delta:float) -> void:
 if not _dice_table_open():return
 var controls:=_dice_controls()
 var ready:bool=screen.can_confirm_round()
 var enough:=Farm.casino_chips>=int(Economy.FLOORS[1].min_bet)
 var aimed:=_looked_dice_action() if _dice_spatial and _dice_can_point() else ""
 controls.set_focus(aimed)
 controls.set_state(_dice_choice,_dice_stake,ready and enough and _dice_can_roll(),not ready,enough)
 if not _dice_spatial:return
 _dice_receipt_left=maxf(0.,_dice_receipt_left-delta)
 var copy:="对准小、大或筹码按钮 · E / 左键 · Tab 键盘面板"
 if not _dice_can_point():copy="E / 左键 恢复瞄准 · Tab 键盘面板"
 elif not ready:copy="本局已结算 · 正在回放两颗骰子"
 elif _dice_receipt_left>2.25:copy=_dice_receipt
 elif not enough:copy="筹码不足 · Esc 离桌，到一楼前台兑换"
 elif aimed=="roll":
  if _dice_can_roll():copy="E / 左键 · 掷骰 %d 筹码 · %s"%( [ _dice_stake,"押大" if _dice_choice=="high" else "押小" ] )
  elif _dice_stake>Farm.casino_chips:copy="当前筹码不足此档 · 按筹码按钮降到可用档位"
  else:copy="先按小或大；掷骰前不会扣筹码"
 elif aimed=="stake":copy="E / 左键 · 切换筹码（目前 %d）"%_dice_stake
 elif aimed in ["low","high"]:copy="E / 左键 · 选%s · 不扣筹码"%("大" if aimed=="high" else "小")
 elif _dice_receipt_left>0.:copy=_dice_receipt
 screen.set_dice_hud(copy)

func _dice_can_roll() -> bool:
 var rule:Dictionary=Economy.FLOORS[1]
 return _qualified(1) and _dice_choice in rule.choices and _dice_stake>=int(rule.min_bet) and _dice_stake<=mini(int(rule.max_bet),Farm.casino_chips)

func _activate_dice_control() -> void:
 if not _dice_spatial or not _dice_table_open() or not get_window().has_focus():return
 if not _dice_can_point():
  _dice_input_suspended=false
  _capture(true)
  return
 if not screen.can_confirm_round() or Farm.casino_chips<int(Economy.FLOORS[1].min_bet):return
 var aimed:=_looked_dice_action()
 if aimed.is_empty():return
 var controls:=_dice_controls()
 match aimed:
  "roll":
   if not _dice_can_roll():
    _refresh_dice_controls(0.)
    return
   if not _settle_bet({"wager":_dice_stake,"choice":_dice_choice}):return
   # Disarm until an explicit new side selection, including instant results.
   _dice_choice=""
  "stake":
   var rule:Dictionary=Economy.FLOORS[1]
   var minimum:=int(rule.min_bet)
   var maximum:=mini(int(rule.max_bet),Farm.casino_chips)
   if maximum<minimum:return
   _dice_stake=_dice_stake+DICE_STAKE_STEP if _dice_stake+DICE_STAKE_STEP<=maximum else minimum
  _:_dice_choice=aimed # _looked_dice_action only returns a validated side here.
 controls.press(aimed)
 _refresh_dice_controls(0.)

func _table(target: String, keep_aim:=false) -> void:
 if screen.is_open():return
 _world_actor=set_piece.get_node_or_null("CasinoLiveSecondary" if target=="secondary" else "CasinoLiveTable") as Node3D
 if not is_instance_valid(_world_actor):
  screen.notice("这张桌的实体模型尚未准备好。")
  return
 _cup={}
 _table_target=target
 _pre_table_view=view.transform
 _table_view_active=true
 _last_world_frame=[]
 body.velocity.x=0.
 body.velocity.z=0.
 _dice_spatial=target=="table" and _dice_controls()!=null
 _dice_input_suspended=false
 _dice_choice=""
 _dice_stake=int(Economy.FLOORS[1].min_bet) if _dice_spatial else 0
 _dice_receipt=""
 _dice_receipt_left=0.
 _capture(_dice_spatial)
 # E takes the first-person standing pose without walking the body.
 # An already-aimed physical click deliberately keeps the same sightline.
 if not keep_aim:
  var framing:=WorldCamera.plan(view,floor_index,target,Vector2(.50,.46) if _dice_spatial else Vector2(.42,.48),true)
  if not framing.is_empty():view.transform=framing.transform
 screen.show_table(floor_index,Side.rules(floor_index) if target=="secondary" else Economy.floor_rules(floor_index),Farm.casino_chips,
  _qualified(floor_index),true,_dice_spatial)
 _sync_world_frame()
 _refresh_dice_controls(0.)


func _sync_world_frame() -> void:
 if not is_instance_valid(_world_actor):return
 var frame: Array = screen.world_replay_frame()
 if frame.size()!=3 or frame==_last_world_frame:return
 _world_actor.call("present",frame[1],frame[2])
 _world_actor.set_meta("replay_progress",frame[2])
 _world_actor.set_meta("recorded_play",not frame[1].is_empty() and frame[0]!="observe")
 _last_world_frame=frame


func _finish_world_table() -> void:
 if not _table_view_active:return
 var frame: Array = screen.world_replay_frame()
 if is_instance_valid(_world_actor) and frame.size()==3:
  # A saved round may finish visually off-screen; a free observation is discarded.
  if frame[0]=="observe":_world_actor.call("present",{},1.)
  elif not frame[1].is_empty():_world_actor.call("present",frame[1],1.)
  _world_actor.set_meta("replay_progress",1.0)
  _world_actor.set_meta("recorded_play",not frame[1].is_empty() and frame[0]!="observe")
 var controls:=_dice_controls() if _table_target=="table" else null
 if controls!=null:
  controls.set_focus("")
  controls.set_state("",int(Economy.FLOORS[1].min_bet),false,false,Farm.casino_chips>=int(Economy.FLOORS[1].min_bet))
 _dice_spatial=false
 _dice_input_suspended=false
 _world_actor=null
 _last_world_frame=[]
 view.transform=_pre_table_view
 _table_view_active=false

func _table_sound(kind:String, phase:String) -> void:
 if phase=="start":soundscape.play_table(kind)
 elif phase=="reveal":
  _sync_world_frame()
  soundscape.play_reveal(kind)

func _close_panel() -> void:
 _finish_world_table()
 _restore_counter_view()
 _dismiss_dialogue()
 _pending_floor=0
 _pending_nudge=Vector3.ZERO
 soundscape.stop_table()
 _lift_menu=false
 _exchange_menu=false
 _table_target=""
 _cup={}
 screen.close_panel()
 _capture(true)
 _update_hud()

func _action(kind:String,payload:Variant) -> void:
 if not active or _ended:return
 if kind=="skip":_finish_arrival();return
 if kind=="leave":_leave();return
 if stage!="walk":return
 match kind:
  "receipts":
   if not screen.is_open():_receipts()
  "close":_close_panel()
  "dice_spatial":_set_dice_spatial(true)
  "floor":
   if not _lift_menu or not screen.is_open() or _target()!="lift" or not payload is int:return
   var target:int=payload
   if target not in [1,2,3] or target==floor_index:return
   if not _lift_access(target):
    _report_lift_lock(target)
    return
   _travel_floor(target)
  "membership":
   if not _exchange_menu or floor_index!=1 or not screen.is_open() or _target()!="cashier" or not payload is int or payload not in [2,3]:return
   if Farm.casino_membership_tier>=payload:return
   if not Economy.meets_membership_assets(payload,Farm.coins,Farm.casino_chips):
    screen.notice("可用金币和可兑筹码尚未达到办卡门槛。")
    return
   if not Farm.issue_casino_membership(payload):
    screen.notice("未能保存会员卡，钱包和会员档位均未改。")
    return
   _exchange()
   _cashier_completed("membership")
   screen.notice(("银穗卡" if payload==2 else "金穗卡")+"已办理，未扣款。")
   _staff_talk("cashier","卡办好了。电梯布置在右侧。")
   _update_hud()
  "buy","redeem":
   if not _exchange_menu or floor_index!=1 or not screen.is_open() or _target() not in ["exit","cashier"]:return
   var amount:=int(payload)
   var limit:=Economy.exchange_limit(Farm.coins,Farm.casino_chips) if kind=="buy" else Farm.casino_chips
   if amount<=0 or amount>limit:
    screen.notice("请检查金额和当前余额。")
    return
   var exchange_delta:=amount if kind=="buy" else -amount
   if not Farm.set_casino_wallet(Farm.coins-exchange_delta,Farm.casino_chips+exchange_delta):
    screen.notice("未能保存。余额未变，请稍后再试。")
    return
   _exchange()
   _cashier_completed(kind)
   screen.notice(("已换入 %d 筹码" if kind=="buy" else "已兑回 %d 金币")%amount)
   _update_hud()
  "observe":
   if floor_index!=2 or _target()!="secondary" or _table_target!="secondary" or not screen.is_open() or not _cup.is_empty():return
   _cup=Side.cup_challenge(_rng)
   screen.observe_cups(_cup)
   _sync_world_frame()
  "bet":
   # The hidden keyboard panel cannot confirm an active spatial session.
   if not _dice_spatial and payload is Dictionary:_settle_bet(payload)

func _settle_bet(payload:Dictionary) -> bool:
 if not active or _ended or stage!="walk" or floor_index==0 or not screen.is_open() or _table_target not in ["table","secondary"] or _target()!=_table_target:return false
 if not screen.can_confirm_round():return false
 if not _qualified(floor_index):
  screen.set_table_allowed(false)
  screen.notice("本楼需对应会员卡和可用余额。可随时下楼。")
  return false
 var stake:=int(payload.get("wager",0))
 var choice:=str(payload.get("choice",""))
 var previous_rng_state:=_rng.state
 var result:Dictionary
 if _table_target=="secondary":
  result=Side.settle(floor_index,Farm.coins,Farm.casino_chips,stake,choice,_rng,_cup)
 else:result=Economy.settle(floor_index,Farm.coins,Farm.casino_chips,stake,choice,_rng)
 if not result.ok:
  screen.notice(str(result.error))
  return false
 if not Farm.set_casino_wallet(Farm.coins,int(result.chips)):
  _rng.state=previous_rng_state
  screen.notice("存档未写入，本局作废，筹码未扣除。")
  return false
 _cup={}
 screen.set_table_allowed(_qualified(floor_index))
 screen.show_result(result)
 if _dice_table_open():
  var payout:int=int(result.delta)
  var net:="%+d 筹码"%payout if payout!=0 else "退回本局筹码"
  _dice_receipt="%s · %s"%[str(result.outcome),net]
  _dice_receipt_left=4.
 _sync_world_frame()
 _update_hud()
 return true

func _leave() -> void:
 if _ended:return
 if Farm.casino_chips>0 and not Farm.set_casino_wallet(Farm.coins+Farm.casino_chips,0):
  screen.notice("暂时无法兑回金币。你仍可回农场或稍后重试。")
  # Chips are already persisted in the same save. A second explicit leave
  # is available if the disk remains read-only.
  if not has_meta("cashout_failed"):
   set_meta("cashout_failed",true)
   return
 _ended=true
 active=false
 _capture(false)
 returned.emit()
 queue_free()
