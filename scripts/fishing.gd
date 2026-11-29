extends Node3D

const Wilds=preload("res://scripts/wilds_terrain.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const Gear=preload("res://scripts/fishing_progress.gd")
const Catalog=preload("res://scripts/fish_catalog.gd")
const WINDOW:=.192
const HOOK_SECONDS:=2.2
enum Stage {IDLE, CAST, WAIT, BITE, FIGHT, LAND, RESULT}

var game: Node3D
var farmer: Node3D
var ui: Control
var stage:=Stage.IDLE
var spots: Array[Dictionary]=[]
var spot: Dictionary={}
var tension:=.45
var window:=WINDOW
var line_wear:=0.
var burst:=0.
const DIRECTIONS:=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
var pull_direction:=Vector2.ZERO
var pull_offset:=Vector2.ZERO
var countering:=false
var _previous_pull:=-1
var _next_pull:=0.
var _steady_for:=0.
var _interrupted_for:=0.
var _can_struggle:=false
var _counter_for:=0.
var _pull_until:=0.
var _pull_grace_until:=0.
var _release_cd:=0.
var _bait:="none"
var _fight_power:=1.
var _stability:=0.
var _fight_rate:=.235
var target:=.45
var progress:=0.
var elapsed:=0.
var holding:=false
var bobber: Node3D
var catch_model: Node3D
var ripple: MeshInstance3D
var line: ImmediateMesh
var rng:=RandomNumberGenerator.new()
var fish: String
var length_cm: float
var wait_time: float
var seed_phase: float
var cast_origin:=Vector3.ZERO
var view: Dictionary={}
var _hook_audio: AudioStreamPlayer
var framing=preload("res://scripts/fishing_camera.gd").new()
var _base_yaw:=0.
var _splash: Array[MeshInstance3D]=[]
var breach:=0.
var hook_pull:=Vector3.ZERO
var strain:=0.
var chase:=0.
var fight_focus:=Vector3.ZERO
var bait_nudged:=false
var nudge_feedback:=0.
var pump_feedback:=0.
var _pump_ready_time:=0.
var _pump_cd:=0.

func setup(owner: Node3D) -> void:
 game=owner;farmer=game.field_control
 name="CreekFishing"
 rng.randomize()
 ui=load("res://scripts/fishing_ui.gd").new()
 game.hud.root.add_child(ui)
 ui.setup(self)
 var mesh_node:=MeshInstance3D.new()
 line=ImmediateMesh.new()
 mesh_node.mesh=line
 mesh_node.material_override=_paint(Color("e9ead5"),true)
 mesh_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(mesh_node)
 bobber=Node3D.new();bobber.name="FishingBobber";add_child(bobber)
 var lower:=_sphere(bobber,Vector3(0,.012,0),.045,Color("fcf0d0"))
 lower.scale=Vector3(.9,.87,.9)
 _sphere(bobber,Vector3(0,.060,0),.041,Color("d56a4d"))
 var antenna:=_sphere(bobber,Vector3(0,.114,0),.012,Color("f7b96e"))
 antenna.scale.y=2.1
 ripple=MeshInstance3D.new()
 var ring:=TorusMesh.new();ring.inner_radius=.22;ring.outer_radius=.238;ring.rings=36;ring.ring_segments=6
 ripple.mesh=ring;ripple.material_override=_paint(Color(.91,.97,.84,.54),true)
 ripple.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(ripple)
 _hook_audio=AudioStreamPlayer.new();_hook_audio.stream=preload("res://assets/audio/water_soft.wav");_hook_audio.volume_db=-13
 add_child(_hook_audio)
 framing.setup(game.world)
 _find_spots()
 _hide_tackle()

func _lake_camera(lift: float=.51,extent: float=5.75) -> void:
 var water: Vector3=spot["water"]
 _shot(farmer.position.lerp(water,.46)+Vector3.UP*lift,extent,11.,stage==Stage.FIGHT)

func _bank_camera(water_weight: float,lift: float,extent: float,pitch: float,reserve_ui: bool=false) -> void:
 var water: Vector3=spot["water"]
 _shot(farmer.position.lerp(water,water_weight)+Vector3.UP*lift,extent,pitch,reserve_ui)

func _spray(surface: Vector3,power: float) -> void:
 if _splash.is_empty():
  for i in 12:
   var bead:=_sphere(self,Vector3.ZERO,.028,Color("d3efed"))
   bead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   _splash.append(bead)
 for i in _splash.size():
  var drop:=_splash[i]
  drop.visible=power>.35
  if not drop.visible:continue
  var phase:=fposmod(elapsed*1.95+float(i)*.135,1.)
  var direction:=Vector2.from_angle(float(i)*2.399)
  drop.position=surface+Vector3(direction.x*phase*.54,sin(phase*PI)*power*.52,direction.y*phase*.54)
  drop.scale=Vector3.ONE*((1.-phase)*1.3+.15)

func _find_spots() -> void:
 var samples: Array=Stream.data()["samples"]
 for index in [148,126,100,74,52]:
  var row: Dictionary=samples[index]
  var pool:=Vector2(row["x"],row["z"])
  var water:=Stream.sample(pool)
  for offset in [.72,1.05,1.35,1.68]:
   var bank:=Stream.bank_point(index,offset)
   if Stream.sample(bank).x<.26 or not farmer._clear(bank,bank+Vector2(.12,0)):continue
   var stand: Vector3=game.world.ground_position(bank)
   if absf(stand.y-water.y)>.65:continue
   spots.append({"stand":stand,"water":Vector3(pool.x,water.y+.026,pool.y),"kind":"creek"})
   break
 var deck:=Vector2(-12.20,9.24)
 var pond:=Vector2(-11.95,6.88)
 if farmer._clear(deck,deck+Vector2(.12,0)):
  spots.append({"stand":game.world.ground_position(deck),"water":Vector3(pond.x,Layout.POND_WATER_Y+.022,pond.y),"kind":"pond"})

func nearby() -> Dictionary:
 var best:=1.36
 var selected: Dictionary={}
 for entry in spots:
  var at: Vector3=entry["stand"]
  var distance:=Vector2(farmer.position.x-at.x,farmer.position.z-at.z).length()
  if distance<best and absf(farmer.position.y-at.y)<.52:
   best=distance
   selected=entry
 return selected

func start(entry: Dictionary) -> void:
 if stage!=Stage.IDLE or entry.is_empty() or Farm.paused:return
 spot=entry
 game.hud.close_modals()
 game.hud.toast.hide()
 farmer.velocity=Vector2.ZERO
 farmer._face(spot["water"])
 farmer.avatar.reset_feet()
 var water: Vector3=spot["water"]
 var camera_side:=Vector2(farmer.position.x-water.x,farmer.position.z-water.z).normalized()
 view={"size":game._camera_size,"pitch":game._camera_pitch,"yaw":game._camera_yaw}
 var lake: bool=spot["kind"]=="lake"
 _base_yaw=rad_to_deg(atan2(camera_side.x,camera_side.y))-(58. if lake else 67.)
 if lake:_lake_camera()
 else:_bank_camera(.44,.39,5.2,23.)
 tension=.43;target=.45;progress=0.;holding=false
 line_wear=0.;burst=0.;_release_cd=0.
 strain=0.;chase=0.;hook_pull=Vector3.ZERO
 bait_nudged=false
 nudge_feedback=0.
 pump_feedback=0.
 _pump_ready_time=0.
 _pump_cd=0.
 _bait=Gear.use_bait()
 var skill:=Gear.level()
 var equipment:=Gear.rod()
 fish=Catalog.draw_species(rng,spot["kind"],Farm.is_night(),Farm.weather=="rain",_bait,skill)
 var spec: Dictionary=Catalog.SPECIES[fish]
 length_cm=snappedf(rng.randf_range(spec["length"].x,spec["length"].y),.1)
 seed_phase=rng.randf()*TAU
 var size_factor:=Catalog.size_ratio(fish,length_cm)
 _fight_power=float(spec["strength"])+size_factor*.34+(.21 if lake else 0.)
 _stability=float(equipment["drag"])+.08*(skill-1)
 if _bait in ["clear","focus"]:_stability+=.25
 var depth_penalty:=.022 if lake else 0.
 window=clampf(WINDOW-depth_penalty-.038*maxf(0.,_fight_power-1.)+float(equipment["window"])+.006*(skill-1)+(.022 if _bait=="focus" else 0.),.088,.27)
 _fight_rate=clampf((.275 if lake else .32)/(_fight_power*.49+.63)+.007*(skill-1),.14,.31)
 wait_time=rng.randf_range(2.3,5.3)*(.57 if _bait=="lure" else .71 if _bait=="dough" else .87 if _bait!="none" else 1.)
 _advance(Stage.CAST)
 ui.show_session()

func _advance(next: Stage) -> void:
 stage=next;elapsed=0.
 ui.show_stage(next)
 if next==Stage.BITE:
  var water: Vector3=spot["water"]
  var out:=water-farmer.position
  out.y=0.
  hook_pull=out.normalized()*.74+game.world.camera.global_basis.x*.29
  bobber.position.y=water.y-.09
  if spot["kind"]!="lake":_bank_camera(.55,.40,5.04,19.)
  if not Farm.muted:_hook_audio.play()
 if next==Stage.WAIT:
  cast_origin=bobber.position
  if spot["kind"]=="lake":_lake_camera()
  else:_bank_camera(.53,.40,5.12,24.)
 if next==Stage.FIGHT:
  pull_direction=Vector2.ZERO
  pull_offset=Vector2.ZERO
  countering=false
  _previous_pull=-1
  _next_pull=.8
  _steady_for=0.
  _interrupted_for=0.
  _counter_for=0.
  _can_struggle=false
  _show_hooked_fish()
  if spot["kind"]=="lake":_lake_camera(.48,5.95)
  else:_bank_camera(.53,.39,5.45,19.,true)
  fight_focus=game._camera_target
 if next==Stage.LAND:
  holding=false
  if spot["kind"]=="lake":_lake_camera(.64,5.45)
  else:_bank_camera(.36,.58,4.9,23.)
  if not is_instance_valid(catch_model):_show_hooked_fish()
  catch_model.position=bobber.position-Vector3.UP*.12
  cast_origin=catch_model.position
  if not Farm.muted:_hook_audio.play()

func _show_hooked_fish() -> void:
 var spec: Dictionary=Catalog.SPECIES[fish]
 var mesh_scale:=lerpf(.67,1.33,clampf(length_cm/76.,0.,1.))
 mesh_scale*=1.51 if spot["kind"]=="lake" else 1.2
 catch_model=game.world.model(spec["mesh"],Vector3.ZERO,mesh_scale,0.,self)
 catch_model.position=bobber.position-Vector3.UP*.15
 if spec.has("color"):
  var glaze:=_paint(spec["color"])
  for mesh_node in catch_model.find_children("*","MeshInstance3D",true,false):
   mesh_node.material_overlay=glaze

func _shot(focus: Vector3,extent: float,pitch: float,reserve_ui: bool=false) -> void:
 var water: Vector3=spot["water"]+Vector3.UP*.11
 var person: Vector3=farmer.position+Vector3.UP*.94
 var shot:=framing.choose(focus,water,person,_base_yaw,pitch,extent)
 if reserve_ui:
  var yaw:=deg_to_rad(shot.x)
  focus+=Vector3(cos(yaw),0.,-sin(yaw))*extent*.175
 game._pan=Vector3.ZERO
 game._camera_target=focus
 game._camera_size=extent
 game._camera_yaw=shot.x
 game._camera_pitch=shot.y
 game._camera_dirty=true

func update_framing() -> void:
 if stage==Stage.IDLE:return
 var aim:=Vector3(spot["water"])+Vector3.UP*.11
 if stage==Stage.FIGHT:aim=bobber.position+Vector3.UP*.15
 framing.reveal(game.world.camera.global_position,aim,farmer.position+Vector3.UP*.94)

func handle_mouse(down: bool) -> void:
 if Farm.paused or not down:
  holding=false
  return
 if stage==Stage.BITE:
  _advance(Stage.FIGHT)
  holding=true
 elif stage==Stage.FIGHT:
  holding=true

func nudge_bait() -> void:
 if stage!=Stage.WAIT or Farm.paused or bait_nudged:return
 bait_nudged=true
 nudge_feedback=.60
 wait_time=maxf(elapsed+.48,wait_time-1.32)
 ui.show_stage(Stage.WAIT)

func ready_to_pump() -> bool:
 return stage==Stage.FIGHT and _pump_ready_time>.38 and _pump_cd<=0. and pull_direction==Vector2.ZERO

func pump_rod() -> void:
 if Farm.paused or not ready_to_pump():return
 _pump_cd=2.25
 _pump_ready_time=0.
 pump_feedback=.67
 progress=minf(1.,progress+(.075 if spot["kind"]=="lake" else .114))
 tension=minf(.82,tension+.13)
 if not Farm.muted:_hook_audio.play()

func pay_out() -> void:
 if stage!=Stage.FIGHT or Farm.paused or _release_cd>0.:return
 tension=maxf(.04,tension-.24)
 line_wear=maxf(0.,line_wear-.11)
 _release_cd=1.30

func _steering() -> Vector2:
 var right:=Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
 var left:=Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
 var down:=Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
 var up:=Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
 return Vector2(int(right)-int(left),int(down)-int(up))

func _step_pull(delta: float,steering: Vector2,steady: bool) -> void:
 if pull_direction==Vector2.ZERO:
  if steady:
   _steady_for+=delta
   _interrupted_for=0.
   if _steady_for>.38:_can_struggle=true
  else:
   _steady_for=0.
   if _can_struggle:_interrupted_for+=delta
 var difficulty:=clampf((_fight_power-.85)/1.5,0.,1.)
 var interrupted:=_can_struggle and _interrupted_for>=lerpf(1.15,.72,difficulty)
 if pull_direction==Vector2.ZERO and interrupted and elapsed>=_next_pull:
  _can_struggle=false
  _interrupted_for=0.
  _counter_for=0.
  var direction:=rng.randi_range(0,3)
  if direction==_previous_pull:direction=(direction+1)%4
  _previous_pull=direction
  pull_direction=DIRECTIONS[direction]
  _pull_grace_until=elapsed+lerpf(1.10,.78,difficulty)+minf(_stability*.12,.18)
  _pull_until=elapsed+lerpf(2.7,2.1,difficulty)
  _next_pull=_pull_until+1.3
 if elapsed>=_pull_until or _counter_for>=.62:pull_direction=Vector2.ZERO
 countering=pull_direction!=Vector2.ZERO and steering==-pull_direction
 _counter_for=_counter_for+delta if countering else 0.
 var desired:=Vector2.ZERO if countering else pull_direction*(.47+_fight_power*.31)
 pull_offset=pull_offset.lerp(desired,1.-exp(-delta*(6.8 if countering else 4.3)))

func _run_position(water: Vector3) -> Vector3:
 var run:=sin(elapsed*(1.72+_fight_power*.23)+seed_phase)
 var distance:=.21+_fight_power*.20+burst*.62
 var offset:=Vector3(sin(elapsed*2.9)*minf(.39,distance*.4),-.07+sin(elapsed*(8.+_fight_power*2.))*lerpf(.038,.12,burst),run*distance)
 var camera_basis: Basis=game.world.camera.global_transform.basis
 var right:=Vector3(camera_basis.x.x,0.,camera_basis.x.z).normalized()
 var up:=Vector3(camera_basis.y.x,0.,camera_basis.y.z).normalized()
 offset+=right*pull_offset.x-up*pull_offset.y
 return _water_clamped(water,offset)

func _water_clamped(water: Vector3,offset: Vector3) -> Vector3:
 for multiplier in [1.,.68,.36,0.]:
  var point:=Vector2(water.x+offset.x*multiplier,water.z+offset.z*multiplier)
  var shore: float=Wilds.signed_shore(point) if spot["kind"]=="lake" else (Layout.pond_distance(point) if spot["kind"]=="pond" else Stream.sample(point).x)
  if shore<-.13:
   var surface: float=Wilds.level(point)+.025 if spot["kind"]=="lake" else (water.y if spot["kind"]=="pond" else Stream.sample(point).y+.026)
   return Vector3(point.x,surface+offset.y,point.y)
 return water+Vector3.UP*offset.y

func step(delta: float) -> void:
 if stage==Stage.IDLE or stage==Stage.RESULT or Farm.paused:return
 if not game.get_window().has_focus():
  holding=false
  return
 elapsed+=delta
 var water: Vector3=spot["water"]
 var gesture:="fish_wait"
 var pose:=.08
 var ring:=true
 match stage:
  Stage.CAST:
   gesture="fish_cast"
   pose=clampf(elapsed/1.03,0.,1.)
   var flight:=smoothstep(.49,1.03,elapsed)
   ring=false
   bobber.visible=elapsed>.49
   bobber.position=farmer.avatar.rod_tip.global_position.lerp(water,flight)+Vector3.UP*sin(flight*PI)*.81
   if elapsed>=1.03:_advance(Stage.WAIT)
  Stage.WAIT:
   nudge_feedback=maxf(0.,nudge_feedback-delta)
   bobber.position=water+Vector3(sin(elapsed*1.54)*.08,sin(elapsed*4.1)*.019+nudge_feedback*.16*sin(elapsed*22.),sin(elapsed*1.23)*.11)
   if nudge_feedback>0.:farmer.avatar.rod_load=.21*nudge_feedback
   if elapsed>=wait_time:_advance(Stage.BITE)
  Stage.BITE:
   var lunge:=smoothstep(0.,.39,elapsed)
   bobber.position=_water_clamped(water,hook_pull*lunge+Vector3(0.,-.13+sin(elapsed*18.)*.053,0.))
   farmer.avatar.reel_effort=.17+lunge*.25
   farmer.avatar.rod_load=lerpf(farmer.avatar.rod_load,.45+lunge*.44,1.-exp(-delta*15.))
   gesture="fish_bite"
   pose=.12+lunge*.19
   _spray(Vector3(bobber.position.x,water.y+.03,bobber.position.z),.53*(1.-smoothstep(.43,1.1,elapsed)))
   if elapsed>=HOOK_SECONDS:
    stop("鱼脱钩了。看到感叹号时，马上左键提竿。")
    return
  Stage.FIGHT:
   _step_pull(delta,_steering(),absf(target-tension)<window+.035)
   burst=move_toward(burst,.79 if pull_direction!=Vector2.ZERO else 0.,delta*4.2)
   var struggling:=pull_direction!=Vector2.ZERO
   var missed:=struggling and not countering and elapsed>_pull_grace_until
   if struggling:burst=maxf(burst,.70)
   _release_cd=maxf(0.,_release_cd-delta)
   var gust:=sin(elapsed*(2.1+_fight_power*.62)+seed_phase)*.53+sin(elapsed*(4.4+_fight_power)+seed_phase)*.27+sin(elapsed*9.1)*.10
   target=clampf(.48+gust*(.18+_fight_power*.095)+burst*.11,.10,.91)
   var pull:=.80 if holding else -.72
   tension=clampf(tension+delta*(pull+burst*(.17+_fight_power*.11)*(1.-minf(.70,_stability*.49))),0.,1.)
   var matched:=absf(target-tension)<window
   _pump_cd=maxf(0.,_pump_cd-delta)
   pump_feedback=maxf(0.,pump_feedback-delta)
   if matched and target<.55 and not struggling:
    _pump_ready_time=minf(.90,_pump_ready_time+delta)
   else:_pump_ready_time=maxf(0.,_pump_ready_time-delta*1.7)
   var dangerous:=tension>.90 or (burst>.55 and tension>.78)
   var wear:=.27+_fight_power*.16 if dangerous else -.20
   if missed:wear+=.15+_fight_power*.08
   if countering and not dangerous:wear-=.10
   line_wear=clampf(line_wear+delta*wear*(1.-minf(.56,_stability*.31)),0.,1.)
   var gain:=_fight_rate*(.68 if burst>.50 else 1.) if matched else -(.021+_fight_power*.013)
   if missed:gain=-.035-_fight_power*.018
   if countering:gain=_fight_rate*1.06 if matched else _fight_rate*.40
   progress=clampf(progress+delta*gain,0.,1.)
   strain=lerpf(strain,(.60 if dangerous else .16)*burst+.61*line_wear,1.-exp(-delta*11.))
   chase=lerpf(chase,progress*.65,1.-exp(-delta*4.))
   gesture="fish_reel"
   pose=maxf(lerpf(.22,.76,tension),smoothstep(.08,.66,pump_feedback)*.89)
   var old_position:=bobber.position
   var closing: Vector3=farmer.position-water
   closing.y=0.
   var line_anchor:=_water_clamped(water,closing*chase*.46)
   bobber.position=_run_position(line_anchor)
   farmer.avatar.rod_load=lerpf(farmer.avatar.rod_load,clampf(.19+tension*.53+burst*.32,0.,1.),1.-exp(-delta*14.))
   var focus_offset:=bobber.position-water
   focus_offset.y=0.
   game._camera_target=fight_focus+focus_offset*.17+Vector3.UP*(pump_feedback*.045)
   game._camera_dirty=true
   var change:=bobber.position-old_position
   var turn:=atan2(change.x,change.z)+sin(elapsed*14.)*(.16+burst*.48)
   catch_model.rotation=Vector3(sin(elapsed*12.)*.20,turn,sin(elapsed*18.)*burst*.42)
   var lake: bool=spot["kind"]=="lake"
   var wave:=maxf(0.,sin(elapsed*(6.2+_fight_power)))
   var jump_power:=maxf(burst,pump_feedback)
   var leap:=pow(wave,1.50 if lake else 2.15)*jump_power*(.84 if lake else .62)
   breach=leap
   catch_model.position=bobber.position+Vector3.UP*(leap-.084)
   if leap>.12:catch_model.rotation.x-=wave*.72
   _spray(Vector3(bobber.position.x,water.y+.02,bobber.position.z),maxf(burst*.65,leap*2.))
   var brace: Vector2=-pull_direction if countering else pull_direction*.44
   farmer.avatar.reel_brace=farmer.avatar.reel_brace.lerp(brace,1.-exp(-delta*10.))
   var lift:=.33 if countering else .23*jump_power
   farmer.avatar.reel_effort=lerpf(farmer.avatar.reel_effort,.24+tension*.36+lift,1.-exp(-delta*11.))
   if line_wear>=1. or elapsed>=36.+_stability*4.:
    stop("鱼脱线了。挣扎时按反方向键，鱼线过紧时按 R 放线。")
    return
   if progress>=1.:_advance(Stage.LAND)
  Stage.LAND:
   for drop in _splash:drop.hide()
   gesture="fish_land"
   strain=move_toward(strain,0.,delta*2.)
   farmer.avatar.rod_load=move_toward(farmer.avatar.rod_load,0.,delta*1.5)
   pose=smoothstep(0.,.92,elapsed)
   var hand: Vector3=farmer.avatar.hands[1].global_position
   var t:=smoothstep(0.,1.04,elapsed)
   catch_model.position=cast_origin.lerp(hand+Vector3(0,-.16,0),t)+Vector3.UP*sin(t*PI)*.68
   catch_model.rotation=Vector3(sin(elapsed*24.)*.35,farmer.heading+elapsed*5.,sin(elapsed*19.)*.26)
   bobber.position=catch_model.position+Vector3.UP*.21
   ring=false
   if elapsed>=1.14:
    _advance(Stage.RESULT)
    var result:=Catalog.record(fish,length_cm,farmer.position+Vector3.UP*.90)
    _hide_tackle()
    ui.show_result(result)
    return
 var aim: Vector3=(bobber.position if bobber.visible else water)-farmer.position
 if countering and stage==Stage.FIGHT:
  var body_side: Vector3=game.world.camera.global_basis.x
  aim-=body_side*pull_direction.x*.79
 farmer.avatar.rod_aim=farmer.avatar.rod_aim.lerp(aim,1.-exp(-delta*16.))
 farmer.avatar.animate(delta,Vector3.ZERO,false,gesture,pose,game.world)
 ripple.visible=ring
 if ring:
  ripple.position=Vector3(bobber.position.x,water.y-.006,bobber.position.z)
  ripple.scale=Vector3.ONE*(.40+fposmod(elapsed,1.0)*(.93 if stage==Stage.WAIT else 1.35))
 _draw_line()
 ui.queue_redraw()

func _draw_line() -> void:
 line.clear_surfaces()
 if not bobber.visible:return
 var from: Vector3=farmer.avatar.rod_tip.global_position
 var to:=bobber.position
 line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
 for index in 9:
  var t:=index/8.
  var slack:=.04 if stage==Stage.BITE else lerpf(.21,.012,tension) if stage==Stage.FIGHT else .12
  line.surface_add_vertex(from.lerp(to,t)-Vector3.UP*sin(t*PI)*slack)
 line.surface_end()

func stop(message: String="") -> void:
 if stage==Stage.IDLE:return
 stage=Stage.IDLE;holding=false
 framing.restore()
 _hide_tackle()
 farmer.avatar.rod.hide()
 ui.hide_session()
 game._camera_target=farmer.position+Vector3.UP*.52
 game._camera_size=view["size"];game._camera_pitch=view["pitch"];game._camera_yaw=view["yaw"]
 game._camera_dirty=true
 if message!="":game.hud.show_toast(message)

func _hide_tackle() -> void:
 line.clear_surfaces()
 bobber.hide();ripple.hide()
 breach=0.
 for drop in _splash:drop.hide()
 farmer.avatar.reel_brace=Vector2.ZERO
 farmer.avatar.reel_effort=0.
 farmer.avatar.rod_load=0.
 farmer.avatar.rod_aim=Vector3.ZERO
 if is_instance_valid(catch_model):catch_model.queue_free()
 catch_model=null

func _paint(color: Color,unlit: bool=false) -> StandardMaterial3D:
 var material:=StandardMaterial3D.new()
 material.albedo_color=color;material.roughness=.72
 if unlit:material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 if color.a<1.:material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 return material

func _sphere(parent: Node3D,at: Vector3,radius: float,color: Color) -> MeshInstance3D:
 var mesh:=SphereMesh.new();mesh.radius=radius;mesh.height=radius*2.;mesh.radial_segments=12;mesh.rings=7
 var node:=MeshInstance3D.new();node.mesh=mesh;node.material_override=_paint(color)
 parent.add_child(node);node.position=at
 return node
