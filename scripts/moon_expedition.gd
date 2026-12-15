extends Node3D

const Cues := preload("res://combat/topdown_prototype/combat_cues.gd")
const CoreBoss := preload("res://combat/topdown_prototype/moon_core_boss.tscn")
const Site=preload("res://scripts/moon_route_site.gd")
const Avatar=preload("res://scripts/field_avatar.gd")
const WALK_SPEED:=3.85
const DASH_TIME:=.23
const STRIKE_TIME:=.38
const INTERACT_RADIUS:=1.56
const CHARGE_HIT_RADIUS:=.74
const PULSE_RADIUS:=2.76
const TABLETS:=["tablet_0","tablet_1","tablet_2"]
const LINKS:=["link_0","link_1","link_2"]
const INSCRIPTIONS:={
 "tablet_0":"石碑一：拦下的是驶向月亮的货物。守卫在保护它。",
 "tablet_1":"石碑二：吞掉那么多饭的，是依附在核心旁的饕影。",
 "tablet_2":"石碑三：先让食物的能量流回月亮，再切开连接。"
}
const TITLES:={"bridge":"旧桥 · 拦路的守卫","ruins":"封印遗迹 · 旧日记录",
 "escort":"传送门 · 月亮的晚饭","core":"月心 · 饕影"}
const RESULTS:={
 "bridge":["古印到手","守卫停下来时，你在它的胸口发现一枚古印。这个记号，也出现在外婆留下的灌渠图上。"],
 "ruins":["谁在吃饭","守护者确认，傀儡重启是为了阻止饕影复活。他交给你样本和备料，请回实验台找到一条安全的送餐路线。"],
 "escort":["月亮吃到了送来的饭","月牙蜜派抵达了月亮，古印切断了通往饕影的能量支路。失去食物的饕影正在争夺核心。"],
 "core":["饕影已封印","核心重新亮了起来，夜空里的月亮恢复了原来的大小。回到农场后，信箱还会收到它的晚饭订单。"]
}

enum Enemy { APPROACH, WARN, CHARGE, RECOVER, DOWN, STUN, EVADE }
class GroundedPlayer extends Node3D:
 func floor_height(_point: Vector2) -> float:return 0.

var owner_game: Node3D
var active:=false
var route: String
var provision: String
var site: Node3D
var player: Node3D
var avatar: Node3D
var position_xz: Vector2
var facing:=Vector2(0,-1)
var hearts:=3
var foe_hp:=0
var foe_max:=0
var foe_state:=Enemy.APPROACH
var _enemy_clock:=0.
var _phase_age:=0.
var _attacks:=0
var _charge_end:=Vector2.ZERO
var _aim:=Vector2(0,1)
var _pulse:=false
var _echo:=false
var _charge_hit:=false
var core_boss: Node3D
var _core_audio: AudioStreamPlayer
var _core_life: ProgressBar
var _core_poise: ProgressBar
var _core_stage: Label
var _tell: MeshInstance3D
var _front: MeshInstance3D
var _body_parts: Array[Node] = []
var _circle: MeshInstance3D
var _dash_left:=0.
var _dash_speed:=8.4
var _dash_cooldown:=0.
var _invulnerable:=0.
var _swing_left:=0.
var _attack_buffer:=0.
var _impact_pending:=false
var _soup_ready:=false
var _element:=""
var _element_left:=0
var _element_used:=0
var _shield_ready:=false
var _element_ring: MeshInstance3D
var _element_flash:=0.
var _element_meter: Label
var _last_flash:=0.
var _read: Dictionary={}
var _severed: Dictionary={}
var _stabilized:=false
var _arrived:=false
var _victory:=false
var _overlay: CanvasLayer
var _hint: Label
var _objective: Label
var _health: Label
var _notice: Label
var _notice_time:=0.
var _result: Control
var _saved_pause: bool
var _saved_world: bool
var _saved_residents: bool
var _saved_field: bool
var _saved_hud: bool
var _saved_weather_fx: bool
var _saved_rain_pause: bool

func setup(game: Node3D) -> void:
 owner_game=game
 name="MoonExpedition"
 set_physics_process(false)
 if DisplayServer.get_name()!="headless":
  _prepare_surface()

# Compile the route material and lighting pipeline during the first farm draw.
# This preview never attaches actors, HUD or a camera to the farm world.
func _prepare_surface() -> void:
 var view:=SubViewport.new()
 view.size=Vector2i(64,64)
 view.own_world_3d=true
 view.render_target_update_mode=SubViewport.UPDATE_ONCE
 add_child(view)
 var preview:=Site.new()
 view.add_child(preview)
 preview.build("core")
 var model:=Avatar.new()
 preview.add_child(model)
 model.build()
 preview.equip(model.hands[1],true)
 RenderingServer.frame_post_draw.connect(view.queue_free,CONNECT_ONE_SHOT)

func enter(destination: String,meal: String="") -> bool:
 if active or not Farm.moon_story.can_travel(Farm,destination):return false
 var field: Node3D=owner_game.field_control
 if field.airborne or owner_game.fishing.stage!=owner_game.fishing.Stage.IDLE or field.riding.busy() or owner_game.world.lake_harbor.field==field or is_instance_valid(field.held) or field._pending.is_valid():
  owner_game.hud.show_toast("先回到陆地并结束当前动作，再开皮卡。")
  return false
 route=destination
 provision=meal if meal in ["pumpkin_soup","pan_fish"] and int(Farm.inventory.get(meal,0))>0 else ""
 _element=Farm.elements.selected() if route in Farm.elements.COMBAT_ROUTES else ""
 owner_game.hud.close_modals()
 owner_game.hud.toast.hide()
 _saved_pause=Farm.paused
 _saved_world=owner_game.world.visible
 _saved_residents=owner_game.residents.visible
 _saved_field=owner_game.field_control.visible
 _saved_hud=owner_game.hud.root.visible
 var weather_fx: Node3D=owner_game.weather_fx
 _saved_weather_fx=weather_fx.visible
 _saved_rain_pause=weather_fx.rain_audio.stream_paused
 weather_fx.hide()
 weather_fx.rain_audio.stream_paused=true
 weather_fx.ripple_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
 Farm.paused=true
 owner_game.world.hide()
 owner_game.residents.hide()
 owner_game.field_control.hide()
 owner_game.hud.root.hide()
 active=true
 _create_attempt()
 set_physics_process(true)
 return true

func _create_attempt() -> void:
 hearts=3
 _soup_ready=provision=="pumpkin_soup"
 _element_left=Farm.elements.charges(_element)
 _element_used=0;_shield_ready=false;_element_flash=0.
 _element_ring=null;_element_meter=null
 facing=Vector2(0,-1)
 _dash_left=0.;_dash_cooldown=0.;_invulnerable=0.;_swing_left=0.;_attack_buffer=0.
 _impact_pending=false
 _read.clear();_severed.clear()
 _stabilized=false
 _victory=false;_arrived=false
 _notice_time=0.;_last_flash=0.
 _result=null
 core_boss=null
 _charge_hit=false
 foe_max=int({"bridge":3,"escort":4,"core":6}.get(route,0))
 foe_hp=foe_max
 foe_state=Enemy.APPROACH
 _enemy_clock=.60
 _phase_age=0.
 _attacks=0
 _echo=false
 _body_parts.clear()
 site=Site.new()
 add_child(site)
 site.build(route)
 if route=="core":
  core_boss=CoreBoss.instantiate()
  site.add_child(core_boss)
  _core_audio=Cues.new()
  core_boss.add_child(_core_audio)
  site.foe.reparent(core_boss)
  _body_parts=site.foe.find_children("*","MeshInstance3D",true,false)
  _front=site.ring(Vector3.ZERO,PULSE_RADIUS,Color("ffda86"))
  _front.hide()
  foe_max=core_boss.MAX_HEALTH
  foe_hp=foe_max
 site.camera.make_current()
 position_xz=site.spawn
 player=GroundedPlayer.new()
 site.add_child(player)
 player.position=site.at(position_xz)
 player.rotation.y=PI
 avatar=Avatar.new()
 player.add_child(avatar)
 avatar.build()
 if foe_max>0:site.equip(avatar.hands[1],route=="core")
 if foe_max>0:
  _tell=site.box(site,Vector3.ZERO,Vector3(1,.014,1),Color("db7760"),true)
  _tell.hide()
  _circle=site.ring(Vector3.ZERO,PULSE_RADIUS,Color("f6a97b"))
  _circle.hide()
 if _element_left>0:
  _element_ring=site.ring(Vector3.ZERO,.82,Color(Farm.elements.TYPES[_element].color))
  _element_ring.hide()
 _build_overlay()
 _update_hud()

func _build_overlay() -> void:
 var hud: CanvasLayer=owner_game.hud
 _overlay=CanvasLayer.new()
 _overlay.layer=30
 add_child(_overlay)
 var screen:=Control.new()
 screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
 screen.theme=hud.root.theme
 _overlay.add_child(screen)
 screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var header: PanelContainer=hud.panel(screen,Vector2(480,108))
 header.position=Vector2(32,28)
 var column:=VBoxContainer.new()
 column.add_theme_constant_override("separation",6)
 header.add_child(column)
 hud.text(column,TITLES[route],26)
 _objective=hud.text(column,"",17)
 _health=hud.text(column,"",17,Color("865a44"))
 if _element_left>0:
  _element_meter=hud.text(column,"",17,Color(Farm.elements.TYPES[_element].color).darkened(.29))
  _element_meter.name="MoonElementMeter"
 if core_boss:
  var boss_panel: PanelContainer=hud.panel(screen,Vector2(420,100))
  boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
  boss_panel.offset_left=-210.
  boss_panel.offset_right=210.
  boss_panel.offset_top=26.
  var gauges:=VBoxContainer.new()
  boss_panel.add_child(gauges)
  _core_stage=hud.text(gauges,"",21)
  _core_life=_core_bar(gauges,Color("#c16a82"),foe_max)
  _core_poise=_core_bar(gauges,Color("#68a7af"),core_boss.MAX_POISE)
 var actions:=HBoxContainer.new()
 actions.add_theme_constant_override("separation",10)
 screen.add_child(actions)
 actions.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 actions.offset_left=-223.;actions.offset_right=-34.;actions.offset_top=31.
 hud.button(actions,"返回农场 · Esc",leave,"",Vector2(188,45)).name="LeaveMoonExpedition"
 var foot: PanelContainer=hud.panel(screen,Vector2(750,111))
 foot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
 foot.offset_left=-375.;foot.offset_right=375.;foot.offset_top=-144.;foot.offset_bottom=-29.
 var info:=VBoxContainer.new()
 info.add_theme_constant_override("separation",7)
 foot.add_child(info)
 var controls_copy:="WASD 移动   ·   E 交互"
 if foe_max>0:controls_copy+="   ·   左键 / 空格 攻击   ·   WASD + Shift 闪避"
 var controls: Label=hud.text(info,controls_copy,18,hud.MUTED)
 controls.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _hint=hud.text(info,"",20)
 _hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _notice=hud.text(info,"",17,Color("845941"))
 _notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func _core_bar(parent: Node,color: Color,limit: float) -> ProgressBar:
 var gauge:=ProgressBar.new()
 gauge.max_value=limit
 gauge.step=0.0
 gauge.show_percentage=false
 gauge.custom_minimum_size.y=11
 var fill:=StyleBoxFlat.new()
 fill.bg_color=color
 fill.set_corner_radius_all(4)
 gauge.add_theme_stylebox_override("fill",fill)
 parent.add_child(gauge)
 return gauge

func handle_input(event: InputEvent) -> void:
 if not active:return
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_ESCAPE:
   if _victory:_complete()
   else:leave()
   get_viewport().set_input_as_handled()
   return
  if event.keycode==KEY_F11:
   owner_game.toggle_fullscreen()
   get_viewport().set_input_as_handled()
   return
  if _result:return
  match event.physical_keycode if event.physical_keycode!=0 else event.keycode:
   KEY_E:_interact()
   KEY_SHIFT:
    if _dash_cooldown<=0. and _dash_left<=0.:_dash(DASH_TIME,8.4)
   KEY_SPACE:_attack_buffer=.17
   KEY_Q:_cast_element()
  get_viewport().set_input_as_handled()
 elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not _result:
  _attack_buffer=.17

func _physics_process(delta: float) -> void:
 if not active or _result or (not get_window().has_focus() and DisplayServer.get_name() != "headless"):return
 _phase_age+=delta
 _invulnerable=maxf(0.,_invulnerable-delta)
 _dash_cooldown=maxf(0.,_dash_cooldown-delta)
 _notice_time=maxf(0.,_notice_time-delta)
 _last_flash=maxf(0.,_last_flash-delta)
 if _element_flash>0.:
  _element_flash=maxf(0.,_element_flash-delta)
  _element_ring.visible=_element_flash>0.
  _element_ring.scale=Vector3.ONE*lerpf(.54,1.6,1.-_element_flash/.44)
 _step_player(delta)
 if _combat_live():_step_enemy(delta)
 if _result:return
 if route=="escort" and foe_state==Enemy.DOWN:_advance_freight(delta)
 var duel:=_combat_live() and position_xz.distance_to(_foe_position())<5.8
 var focus:=position_xz.lerp(_foe_position(),.45) if duel else position_xz
 site.frame(delta,focus,duel)
 _update_hud()

func _axis() -> Vector2:
 if not get_window().has_focus():return Vector2.ZERO
 return Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
  float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length()

func _dash(duration: float,speed: float) -> void:
 var direction:=_axis()
 if direction.length_squared()>.001:facing=direction.normalized()
 _dash_left=duration;_dash_speed=speed
 _dash_cooldown=.60 if provision=="pan_fish" else 1.0
 _invulnerable=maxf(_invulnerable,duration+.06)
 _attack_buffer=0.;_swing_left=0.;_impact_pending=false

func _cast_element() -> bool:
 if not active or _result or _element=="" or not _combat_live():return false
 if _element_left<=0:
  _say("这次带来的元素力已用完。",1.6)
  return false
 var origin:=position_xz
 match _element:
  "fire":
   if (core_boss and (core_boss.transition_pending or core_boss.counter_pending)) or not _can_punish() or position_xz.distance_to(_foe_position())>Farm.elements.FIRE_REACH:
    _say("对手停顿时，靠近一些再用炽火斩。",1.8)
    return false
   origin=_foe_position()
   var damage: int=Farm.elements.FIRE_DAMAGE
   if core_boss:
    # Fire breaks guard early but preserves the following attack openings.
    damage=mini(damage,foe_hp-((2-core_boss.phase)*3+maxi(0,3-core_boss.sequence)))
   _say("炽火斩 · %d 点伤害"%damage,1.0)
   _damage_enemy(damage,2.0)
  "water":
   if _shield_ready:
    _say("露水护盾仍在。",1.5)
    return false
   _shield_ready=true
   _say("露水护盾已展开。",1.7)
  "wind":
   if _dash_left>0.:return false
   _dash(.36,10.5)
   _say("清风步",1.3)
 _element_left-=1;_element_used+=1
 _element_ring.position=site.at(origin,.052)
 _element_ring.scale=Vector3.ONE*.54
 _element_ring.show();_element_flash=.44
 _update_hud()
 return true

func _step_player(delta: float) -> void:
 var motion:=_axis()
 var prior:=position_xz
 if motion.length_squared()>.001 and _dash_left<=0.:facing=motion.normalized()
 var speed:=WALK_SPEED*(.48 if _swing_left>0. else 1.)
 if _dash_left>0.:
  motion=facing
  speed=_dash_speed
 _dash_left=maxf(0.,_dash_left-delta)
 var next: Vector2=site.move_actor(position_xz,motion*speed*delta)
 if foe_hp>0 and _combat_live():
  var enemy := _foe_position()
  var radius:=1.00 if route=="core" else .68
  if next.distance_squared_to(enemy)<radius*radius and next.distance_squared_to(enemy)<prior.distance_squared_to(enemy):
   next=prior
 position_xz=next
 player.position=site.at(position_xz)
 if _attack_buffer>0. and _swing_left<=0. and _dash_left<=0. and _combat_live():
  var to_enemy:=_foe_position()-position_xz
  if to_enemy.length_squared()<7. and to_enemy.length_squared()>.001:facing=to_enemy.normalized()
  _swing_left=STRIKE_TIME
  _attack_buffer=0.
  _impact_pending=true
 _attack_buffer=maxf(0.,_attack_buffer-delta)
 _swing_left=maxf(0.,_swing_left-delta)
 var progress:=1.-_swing_left/STRIKE_TIME if _swing_left>0. else 0.
 if _impact_pending and progress>=.28:
  _impact_pending=false
  if not core_boss or not (core_boss.transition_pending or core_boss.counter_pending):_hit_enemy()
 player.rotation.y=lerp_angle(player.rotation.y,atan2(facing.x,facing.y),1.-exp(-delta*19.))
 avatar.animate(delta,site.at(position_xz-prior),false,"expedition_swing" if _swing_left>0. else "",progress,site)

func _combat_live() -> bool:
 return foe_hp>0 and (route!="core" or (_stabilized and _severed.size()==LINKS.size()))

func _foe_position() -> Vector2:
 return Vector2(site.foe.position.x,site.foe.position.z)

func _step_enemy(delta: float) -> void:
 var foe: Node3D=site.foe
 var at:=_foe_position()
 var toward:=position_xz-at
 var distance:=toward.length()
 _enemy_clock-=delta
 if core_boss:
  var obscured:=toward.y < 0. and absf(toward.x)<1.26 and distance<2.45
  for part in _body_parts:
   part.transparency=move_toward(part.transparency,.67 if obscured else 0.,delta*6.)
  if core_boss.counter_pending:
   core_boss.counter_pending=false
   if foe_state==Enemy.RECOVER and not core_boss.transition_pending:
    foe_state=Enemy.EVADE
    _enemy_clock=.52
  if core_boss.transition_pending and foe_state==Enemy.RECOVER:
   foe_state=Enemy.APPROACH
   _enemy_clock=.12
  if foe_state==Enemy.WARN and _pulse:
   var progress:=clampf(1.-_enemy_clock/(1.12 if _echo else core_boss.windup(true)),.06,1.)
   _front.scale=_circle.scale*progress
 if core_boss and foe_state==Enemy.STUN:
  if _enemy_clock<=0.:
   core_boss.restore_poise()
   foe_state=Enemy.APPROACH
   foe.rotation.x=0.
   _enemy_clock=.12 if core_boss.transition_pending else .62
  return
 match foe_state:
  Enemy.EVADE:
   # Arc towards the centre rather than backing into the rim.
   var side:=toward.normalized().orthogonal()
   if side.dot(at)>0.:side=-side
   var escape: Vector2=(side-toward.normalized()*.66-at*.34).normalized()
   var trial: Vector2=site.move_actor(at,escape*delta*4.8)
   if trial.distance_to(position_xz)>1.05:foe.position=site.at(trial)
   foe.rotation.y=atan2(toward.x,toward.y)
   foe.rotation.x=.21*sin(PI*clampf(_enemy_clock/.52,0.,1.))
   if _enemy_clock<=0.:
    foe_state=Enemy.APPROACH
    _enemy_clock=.28
  Enemy.APPROACH:
   if distance>6.7 and route=="bridge":return
   if distance>2.3:
    var step: Vector2=site.move_actor(at,toward.normalized()*minf(distance-2.3,delta*(1.78 if route=="core" else 1.48)))
    foe.position=site.at(step)
   if distance>.1:foe.rotation.y=atan2(toward.x,toward.y)
   if _enemy_clock<=0. and (distance<4.25 or (core_boss and core_boss.transition_pending)):_windup(at,toward)
  Enemy.WARN:
   foe.rotation.x=-.10+sin(_phase_age*22.)*.045
   if _enemy_clock<=0.:
    _tell.hide();_circle.hide()
    if _pulse:
     if distance <= _pulse_radius():_hurt()
     if core_boss and core_boss.phase==2 and not _echo:
      _echo=true
      _enemy_clock=1.12
      _front.scale=_circle.scale*.06
      _circle.show()
      _core_audio.cue(&"boss_cast")
     else:
      _echo=false
      _recover()
    else:foe_state=Enemy.CHARGE
  Enemy.CHARGE:
   var finish:=at.move_toward(_charge_end,delta*13.5)
   foe.position=site.at(finish)
   if not _charge_hit and Geometry2D.get_closest_point_to_segment(position_xz,at,finish).distance_to(position_xz)<=CHARGE_HIT_RADIUS:
    _charge_hit=true
    _hurt()
   if finish.is_equal_approx(_charge_end):
    if core_boss and core_boss.phase>=1 and not core_boss.returning:
     core_boss.returning=true
     _windup(finish,position_xz-finish)
    else:
     _recover()
  Enemy.RECOVER:
   foe.rotation.x=lerpf(foe.rotation.x,.25,delta*7.)
   if _enemy_clock<=0.:
    foe_state=Enemy.APPROACH
    _enemy_clock=.55
    foe.rotation.x=0.
 site.foe_eye.emission_energy_multiplier=2.1 if _last_flash>0. else (1.4 if foe_state==Enemy.WARN else .75)

func _windup(at: Vector2,toward: Vector2) -> void:
 foe_state=Enemy.WARN
 _attacks+=1
 _pulse=route!="bridge" and _attacks%2==0
 _enemy_clock=.94 if route=="bridge" else .76
 _charge_hit=false
 if core_boss:
  _pulse=core_boss.next_is_pulse(_attacks)
  _enemy_clock=core_boss.windup(_pulse)
  _core_audio.cue(&"boss_cast")
 if _pulse:
  _circle.position=site.at(at,.034)
  var ratio:=_pulse_radius()/PULSE_RADIUS
  _circle.scale=Vector3(ratio,1.0,ratio)
  if core_boss:
   _front.position=_circle.position+Vector3.UP*.028
   _front.scale=_circle.scale*.06
   _front.show()
  _circle.show()
  return
 _aim=toward.normalized() if toward.length_squared()>.001 else Vector2(0,1)
 _charge_end=at
 for i in 22:
  var point:=_charge_end+_aim*.23
  if not site.walkable(point):break
  _charge_end=point
 var length:=maxf(.14,at.distance_to(_charge_end))
 _tell.position=site.at((at+_charge_end)*.5,.03)
 _tell.rotation.y=atan2(_aim.x,_aim.y)
 _tell.scale=Vector3.ONE
 _tell.mesh=_charge_warning(length)
 _tell.show()

func _charge_warning(length: float) -> ImmediateMesh:
 var surface:=ImmediateMesh.new()
 surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 var previous:=Vector3(-CHARGE_HIT_RADIUS,0.,length*.5)
 for end in [1.0,-1.0]:
  for index in range(13):
   var angle:=float(index)*PI/12.0
   var point:=Vector3(-cos(angle)*CHARGE_HIT_RADIUS*end,0.,
    (length*.5+sin(angle)*CHARGE_HIT_RADIUS)*end)
   surface.surface_add_vertex(Vector3.ZERO)
   surface.surface_add_vertex(previous)
   surface.surface_add_vertex(point)
   previous=point
 surface.surface_add_vertex(Vector3.ZERO)
 surface.surface_add_vertex(previous)
 surface.surface_add_vertex(Vector3(-CHARGE_HIT_RADIUS,0.,length*.5))
 surface.surface_end()
 return surface

func _recover() -> void:
 if core_boss:
  _front.hide()
  core_boss.returning=false
 foe_state=Enemy.RECOVER
 _enemy_clock=1.82 if route=="bridge" else 1.47
 if core_boss:_enemy_clock=1.42-.10*core_boss.phase
 _tell.hide()
 _circle.hide()

func _pulse_radius() -> float:
 return float(core_boss.pulse_radius()) if core_boss else PULSE_RADIUS

func _can_punish() -> bool:
 # Early elemental breaks buy space before the next telegraph.
 if core_boss and foe_state==Enemy.STUN and not core_boss.transition_pending and core_boss.sequence<3:
  return false
 return foe_state in [Enemy.RECOVER,Enemy.STUN]

func _hit_enemy() -> void:
 var reach:=2.02 if route=="core" else 1.59
 if not _can_punish() or position_xz.distance_to(_foe_position())>reach:
  if position_xz.distance_to(_foe_position())<reach:_say("等它冲过头，再趁停顿出手。",1.6)
  return
 _damage_enemy(1)

func _damage_enemy(amount: int, poise_damage := 1.0) -> void:
 var prior_phase: int=core_boss.phase if core_boss else 0
 foe_hp=core_boss.strike(foe_hp,amount,poise_damage) if core_boss else maxi(0,foe_hp-amount)
 _last_flash=.23
 if core_boss and foe_hp>0:
  core_boss.counter_pending=true
  if core_boss.phase!=prior_phase:
   _say("饕影改变攻势 · "+core_boss.phase_label(),2.3)
  if core_boss.broken and foe_state!=Enemy.STUN:
   foe_state=Enemy.STUN
   _enemy_clock=core_boss.STUN_SECONDS
   site.foe.rotation.x=.32
   _tell.hide()
   _circle.hide()
   _core_audio.cue(&"boss_break")
   if core_boss.transition_pending:
    _say("破韧 · 拉开距离，准备躲避震波",.82)
   else:
    _say("饕影破韧 · 趁现在攻击" if _can_punish() else "饕影失衡 · 调整站位",.82)
 if not core_boss and foe_state!=Enemy.STUN:_enemy_clock=maxf(_enemy_clock,.48)
 if foe_hp==0:
  if core_boss:
   _front.hide()
   _core_audio.cue(&"boss_break")
   for part in _body_parts:part.transparency=0.
  foe_state=Enemy.DOWN
  site.foe.rotation.x=.63
  site.foe_eye.emission_energy_multiplier=.18
  _tell.hide()
  _circle.hide()
  _say("古印露出来了。" if route=="bridge" else ("饕影离开了核心。靠近它完成封印。" if route=="core" else "通路清开了。走到皮卡旁，送它到传送门。"),3.5)

func _hurt() -> void:
 if _invulnerable>0. or _result:return
 _invulnerable=1.0
 if _shield_ready:
  _shield_ready=false
  _say("露水护盾挡下了这一击。",2.0)
  return
 if _soup_ready:
  _soup_ready=false
  _say("南瓜浓汤抵住了这一下。",2.1)
  return
 hearts-=1
 if core_boss:_core_audio.cue(&"hurt")
 _say("受击了。盯住地上的预警，侧向闪避。",1.9)
 if hearts<=0:_show_result(false)

func _advance_freight(delta: float) -> void:
 var at:=Vector2(site.freight.position.x,site.freight.position.z)
 var finish: Vector2=site.landmarks["receiver"]+Vector2(0,1.37)
 if at.distance_to(position_xz)<2.68 and not _arrived:
  var next:=at.move_toward(finish,delta*2.08)
  site.freight.position=site.at(next)
  _arrived=next.is_equal_approx(finish)

func _nearest(ids: Array) -> String:
 var best:=""
 var distance:=INTERACT_RADIUS*INTERACT_RADIUS
 for id in ids:
  var there: Vector2=site.landmarks[id]
  var range_sq:=position_xz.distance_squared_to(there)
  if range_sq<=distance:
   distance=range_sq
   best=id
 return best

func _interact() -> void:
 if _result:return
 match route:
  "bridge":
   if foe_state==Enemy.DOWN and position_xz.distance_to(_foe_position())<INTERACT_RADIUS:_show_result(true)
  "ruins":_read_tablet()
  "escort":
   if _arrived and _nearest(["receiver"])!="":_show_result(true)
  "core":_core_step()

func _read_tablet() -> void:
 var id:=_nearest(TABLETS+["guardian"])
 if id=="":return
 if id=="guardian":
  if _read.size()==TABLETS.size():_show_result(true)
  else:_say("守护者正在等你读完三块石碑。",2.3)
  return
 _read[id]=true
 site.turn_off(id)
 _say(INSCRIPTIONS[id],4.5)

func _core_step() -> void:
 if not _stabilized:
  if _nearest(["stabilizer"])=="":return
  _stabilized=true
  site.turn_off("stabilizer")
  _say("月亮的供餐回路稳定了。用封印剑切断三处紫色连接。",3.)
  return
 if _severed.size()<LINKS.size():
  var id:=_nearest(LINKS)
  if id=="" or _severed.has(id):return
  _severed[id]=true
  site.turn_off(id)
  _swing_left=STRIKE_TIME
  if _severed.size()==LINKS.size():_say("饕影分离了。小心冲撞和圆形震波。",3.)
  return
 if foe_state==Enemy.DOWN and position_xz.distance_to(_foe_position())<INTERACT_RADIUS:_show_result(true)

func _say(text: String,seconds: float) -> void:
 _notice.text=text
 _notice_time=seconds

func _update_hud() -> void:
 _notice.visible=_notice_time>0.
 var text: String
 var prompt: String="走近发光标记"
 match route:
  "bridge":
   text="跨过旧桥，躲开守卫的冲撞"
   prompt="E 收起古印" if foe_state==Enemy.DOWN else _fight_hint()
  "ruins":
   text="阅读石碑  %d / 3"%_read.size()
   prompt="E 与守护者交谈" if _read.size()==3 else "E 阅读石碑"
  "escort":
   text="把月牙蜜派送到传送门"
   prompt="E 把晚饭送进传送门" if _arrived else ("靠近皮卡，一路陪它到传送门" if foe_state==Enemy.DOWN else _fight_hint())
  "core":
   if not _stabilized:
    text="用安全配送的回路稳定核心"
    prompt="E 稳定月核"
   elif _severed.size()<3:
    text="切断寄生连接  %d / 3"%_severed.size()
    prompt="E 切断发紫光的连接"
   else:
    text="击败脱离核心的饕影"
    prompt="E 完成封印" if foe_state==Enemy.DOWN else _fight_hint()
 if _objective.text!=text:_objective.text=text
 if _hint.text!=prompt:_hint.text=prompt
 var health:="体力  "+"♥ ".repeat(hearts)+"◇ ".repeat(3-hearts)
 if core_boss:
  var live: bool=_stabilized and _severed.size()==LINKS.size()
  _core_stage.get_parent().get_parent().visible=live
  _core_life.value=foe_hp
  _core_poise.value=core_boss.poise
  var move_name: String=core_boss.phase_label()
  if foe_state==Enemy.WARN:move_name=("余震" if _echo else "震波") if _pulse else "冲撞"
  if core_boss.returning:move_name="折返"
  if foe_state==Enemy.EVADE:move_name="撤步"
  if foe_state==Enemy.DOWN:move_name="可封印"
  _core_stage.text="饕影 · %d阶  %d/%d  ·  韧性 %d/%d  ·  %s" % [
   core_boss.phase+1,foe_hp,foe_max,roundi(core_boss.poise),core_boss.MAX_POISE,move_name]
 elif foe_max>0:health+="     守卫  %d / %d"%[foe_hp,foe_max] if route=="bridge" else "     对手  %d / %d"%[foe_hp,foe_max]
 if _soup_ready:health+="  ·  浓汤"
 if _health.text!=health:_health.text=health
 if _element_meter:
  var gauge:="Q · %s · %d 次"%[Farm.elements.TYPES[_element].skill,_element_left]
  if _shield_ready:gauge+=" · 护盾生效"
  if _element_meter.text!=gauge:_element_meter.text=gauge

func _fight_hint() -> String:
 if foe_state==Enemy.EVADE:return "饕影撤步 · 留意下一次起手"
 if core_boss and core_boss.returning:return "折返冲撞 · 再向侧面闪避"
 if _echo:return "余震将至 · 保持距离"
 if foe_state==Enemy.WARN:return "Shift 向侧面闪避" if not _pulse else "圆形震波 · 离开预警圈"
 if core_boss and core_boss.transition_pending:return "转阶段 · 远离饕影"
 if _can_punish():return "对手停顿了 · 靠近后轻击"
 return "注意对手的动作和地面的预警"

func _show_result(success: bool) -> void:
 if _result:return
 _victory=success
 if core_boss and success:_core_audio.cue(&"seal")
 var hud: CanvasLayer=owner_game.hud
 var backdrop:=ColorRect.new()
 backdrop.color=Color("1b2635a3")
 backdrop.theme=hud.root.theme
 _result=backdrop
 _overlay.add_child(backdrop)
 backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var center:=CenterContainer.new()
 backdrop.add_child(center)
 center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var card: PanelContainer=hud.panel(center,Vector2(580,219))
 var info:=VBoxContainer.new()
 info.add_theme_constant_override("separation",13)
 card.add_child(info)
 hud.text(info,RESULTS[route][0] if success else "先回皮卡歇一会儿",27)
 var note: Label=hud.text(info,RESULTS[route][1] if success else "可以从入口再试一次。带来的菜品与补给还在仓库里。",19)
 note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 if success and _element_used>0:
  hud.text(info,"本次元素消耗 · %s ×%d"%[Farm.PRODUCTS[Farm.elements.TYPES[_element].crop].name,_element_used],16,hud.MUTED)
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",9)
 info.add_child(row)
 if success:hud.button(row,"带回农场",_complete,"",Vector2(210,48)).name="FinishMoonExpedition"
 else:
  hud.button(row,"再试一次",_retry,"",Vector2(184,46)).name="RetryMoonExpedition"
  hud.button(row,"返回农场",leave,"",Vector2(186,46))

func _complete() -> void:
 if not active or not _victory:return
 if not Farm.moon_story.finish_route(Farm,route,provision,_element,_element_used):
  var info: VBoxContainer=_result.find_child("VBoxContainer",true,false)
  if is_instance_valid(info):
   var error: Label=info.get_node_or_null("SaveError")
   if not error:
    error=owner_game.hud.text(info,"存档未写入。点「带回农场」再试一次。",16,Color("a45243"))
    error.name="SaveError"
  return
 var ending:=route=="core"
 leave()
 if ending:owner_game.hud.moonrise.play(true)
 else:owner_game.hud.town_ui.open("moon")

func _retry() -> void:
 _dispose_attempt()
 _create_attempt()

func _dispose_attempt() -> void:
 if is_instance_valid(_overlay):
  remove_child(_overlay)
  _overlay.queue_free()
 if is_instance_valid(site):
  remove_child(site)
  site.queue_free()
 _result=null
 core_boss=null

func leave() -> void:
 if not active:return
 active=false
 set_physics_process(false)
 _dispose_attempt()
 Farm.paused=_saved_pause
 owner_game.world.visible=_saved_world
 owner_game.residents.visible=_saved_residents
 owner_game.field_control.visible=_saved_field
 owner_game.hud.root.visible=_saved_hud
 owner_game.weather_fx.visible=_saved_weather_fx
 owner_game.weather_fx.rain_audio.stream_paused=_saved_rain_pause
 owner_game.world.camera.make_current()
 owner_game.field_control.velocity=Vector2.ZERO
 owner_game.field_control.avatar.reset_feet()
 owner_game.hud.refresh()
