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
const WorldCamera := preload("res://scripts/casino_world_camera.gd")
const TABLE := Vector3(0,0,0)
const CASHIER := Vector3(-9,0,3)
const REACH := 2.7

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
var _lift_menu := false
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

func _switch_room(index:int, from_lift:=false) -> void:
 _finish_world_table()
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
 if _table_view_active:_sync_world_frame()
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
 return get_window().has_focus() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not screen.is_open()

func handle_input(event:InputEvent) -> bool:
 if not active:return false
 if event is InputEventKey and event.pressed and not event.echo:
  var key:Key=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
  if stage in ["drive","exit_car"] and key in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE]:
   _finish_arrival()
   return true
  if stage!="walk":return false
  if key==KEY_ESCAPE:
   if screen.is_open():_close_panel()
   elif Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:_capture(false)
   else:_leave()
   return true
  if not screen.is_open() and key==KEY_R:
   _receipts()
   return true
  if not screen.is_open() and key==KEY_E:
   if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:_capture(true)
   else:
    var aim:=_looked_lift_floor()
    if aim>0:_press_lift_button(aim)
    else:_interact(_target())
   return true
  if _walking_input() and key==KEY_SPACE:
   if body.is_on_floor():body.velocity.y=5.1
   return true
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and stage=="walk" and _walking_input():
  var aim:=_looked_lift_floor()
  if aim>0:
   _press_lift_button(aim)
   return true
 if event is InputEventMouseMotion and _table_view_active and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and screen.world_pointer_available(event.position):
  var angle:=view.rotation
  angle.y=wrapf(angle.y-event.screen_relative.x*.0021,-PI,PI)
  angle.x=clampf(angle.x-event.screen_relative.y*.0021,-1.22,1.22)
  view.rotation=angle
  return true
 if event is InputEventMouseMotion and _walking_input():
  body.rotate_y(-event.screen_relative.x*.0021)
  _pitch=clampf(_pitch-event.screen_relative.y*.0021,-1.22,1.22)
  view.rotation.x=_pitch
  return true
 return false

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
 if stage!="walk" or _target()!="lift" or screen.is_open() or level not in [1,2,3]:return
 if level==floor_index:
  screen.notice("已在 %dF。"%level)
 elif not Economy.can_enter(level,Farm.coins,Farm.casino_chips):
  _interact("lift")
  _report_lift_lock(level)
 else:
  _travel_floor(level)

func _report_lift_lock(level:int) -> void:
 screen.notice("%dF 暂未解锁 · 可用资产需达到 %d。"%[level,int(Economy.floor_rules(level).asset_min)])

func _travel_floor(level:int) -> void:
 if level==floor_index or not Economy.can_enter(level,Farm.coins,Farm.casino_chips):return
 _switch_room(level,true)
 _close_panel()
 soundscape.play_transition("lift")
 screen.notice("已到达 %dF · %s"%[level,LiftControl.FLOOR_TITLE[level-1]])

func _update_hud() -> void:
 if floor_index>0:
  var wallet: Array=[floor_index,Farm.coins,Farm.casino_chips]
  if wallet!=_lift_wallet:
   _lift_wallet=wallet
   var control:=set_piece.get_node_or_null("LiftControl")
   if control:
    var access: Array[bool]=[true,Economy.can_enter(2,Farm.coins,Farm.casino_chips),Economy.can_enter(3,Farm.coins,Farm.casino_chips)]
    control.set_access(floor_index,access)
 _lift_reticle.visible=floor_index>0 and stage=="walk" and not screen.is_open() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and _target()=="lift"
 var copy:="WASD 移动 · 空格跳跃 · E 互动 · R 收据"
 if stage=="walk":
  if not screen.is_open() and DisplayServer.get_name()!="headless" and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
   copy="E 继续探索 · Esc 返回农场"
  else:
   var texts:={"entrance":"E 进入会馆","farm":"E 上车返回农场","exit":"E 兑换筹码" if floor_index==1 else "E 返回一楼",
    "cashier":"E 兑换筹码","lift":"E 打开电梯","table":"E 查看本桌规则","secondary":"E 入座 · "+str(Side.TABLES.get(floor_index,{}).get("title","小游戏"))}
   var station:=_target()
   copy=texts.get(station,copy)
   if station=="lift" and not screen.is_open():
    var selected:=_looked_lift_floor()
    if selected>0:
     if selected==floor_index:copy="%dF · 当前楼层"%selected
     elif Economy.can_enter(selected,Farm.coins,Farm.casino_chips):copy="E / 左键 · 前往 %dF"%selected
     else:copy="E / 左键 · 查看 %dF 解锁条件"%selected
 screen.set_hud(floor_index,Farm.coins,Farm.casino_chips,copy)

func _interact(target:String) -> void:
 var cast:=set_piece.get_node_or_null("CasinoStaff")
 if cast and cast.has_method("cue_for"):cast.cue_for(target)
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
  "cashier":_exchange()
  "lift":
   var floors:Array=[]
   for i in range(1,4):
    var rules:=Economy.floor_rules(i)
    rules["unlocked"]=Economy.can_enter(i,Farm.coins,Farm.casino_chips)
    floors.append(rules)
   _capture(false)
   _lift_menu=true
   screen.show_lift(floor_index,Farm.coins,Farm.casino_chips,floors)
  "table","secondary":_table(target)

func _receipts() -> void:
 _capture(false)
 screen.show_receipts()

func _exchange() -> void:
 _capture(false)
 screen.show_exchange(Farm.coins,Farm.casino_chips,Economy.exchange_limit(Farm.coins,Farm.casino_chips),Economy.FARM_RESERVE)

func _table(target: String) -> void:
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
 _capture(false)
 # E at the physical table takes the first-person standing pose; no teleports.
 var framing:=WorldCamera.plan(view,floor_index,target,Vector2(.42,.48),true)
 if not framing.is_empty():view.transform=framing.transform
 screen.show_table(floor_index,Side.rules(floor_index) if target=="secondary" else Economy.floor_rules(floor_index),Farm.casino_chips,
  Economy.can_enter(floor_index,Farm.coins,Farm.casino_chips),true)
 _sync_world_frame()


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
 soundscape.stop_table()
 _lift_menu=false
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
  "floor":
   if not _lift_menu or not screen.is_open() or _target()!="lift" or not payload is int:return
   var target:int=payload
   if target not in [1,2,3] or target==floor_index:return
   if not Economy.can_enter(target,Farm.coins,Farm.casino_chips):
    _report_lift_lock(target)
    return
   _travel_floor(target)
  "buy","redeem":
   if floor_index!=1 or not screen.is_open() or _target() not in ["exit","cashier"]:return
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
   screen.notice(("已换入 %d 筹码" if kind=="buy" else "已兑回 %d 金币")%amount)
   _update_hud()
  "observe":
   if floor_index!=2 or _target()!="secondary" or _table_target!="secondary" or not screen.is_open() or not _cup.is_empty():return
   _cup=Side.cup_challenge(_rng)
   screen.observe_cups(_cup)
   _sync_world_frame()
  "bet":
   if floor_index==0 or not screen.is_open() or _table_target not in ["table","secondary"] or _target()!=_table_target or not payload is Dictionary:return
   if not screen.can_confirm_round():return
   var stake:=int(payload.get("wager",0))
   var choice:=str(payload.get("choice",""))
   var result:Dictionary
   if _table_target=="secondary":
    result=Side.settle(floor_index,Farm.coins,Farm.casino_chips,stake,choice,_rng,_cup)
   else:result=Economy.settle(floor_index,Farm.coins,Farm.casino_chips,stake,choice,_rng)
   if not result.ok:
    screen.notice(str(result.error))
    return
   if not Farm.set_casino_wallet(Farm.coins,int(result.chips)):
    screen.notice("存档未写入，本局作废，筹码未扣除。")
    return
   _cup={}
   screen.set_table_allowed(Economy.can_enter(floor_index,Farm.coins,Farm.casino_chips))
   screen.show_result(result)
   _sync_world_frame()
   _update_hud()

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
