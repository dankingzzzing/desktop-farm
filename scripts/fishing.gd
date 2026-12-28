extends Node3D

const Wilds=preload("res://scripts/wilds_terrain.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const Gear=preload("res://scripts/fishing_progress.gd")
const Catalog=preload("res://scripts/fish_catalog.gd")
const Creel=preload("res://scripts/fishing_creel.gd")
const FishModel=preload("res://scripts/fishing_fish_model.gd")
const Lure=preload("res://assets/fishing/lure_cc0.glb")
const Ecology=preload("res://scripts/fishing_ecology.gd")
const PRECISE_METRES:=.22
const GREEN_METRES:=.45
const FIRST_BITE:=1.90
const KING_COUNTERS:=2
const WINDOW:=.192
const CAST_RAMP:=1.10
const COUNTER_TIME:=.62
const ENERGY_GATE:=.22
const REEL_LIMIT:=.94
const PUMP_HOLD:=.38
const MIN_CAST_RANGE:=.64
enum Stage {IDLE, PREP, CAST, WAIT, BITE, FIGHT, LAND, RESULT}

var game: Node3D
var farmer: Node3D
var ui: Control
var stage:=Stage.IDLE
var spots: Array[Dictionary]=[]
var spot: Dictionary={}
var cast_points: Array[Dictionary]=[]
var method: String="float"
var bait_choice: String="none"
var catch_data: Dictionary={}
# The outing owns the input preference; no save schema or fishing tables change.
var simple_mode:=true
var assisted_round:=false
var _toss_origin:=Vector3.ZERO
var _toss_released:=false
var _land_yaw:=0.0
var casting:=false
var cast_power:=0.
var cast_accuracy:=0.
var _entry: Dictionary={}
var _profile: Dictionary={}
var _hook_seconds:=2.45
var _jig_ready:=0.
var tension:=.45
var window:=WINDOW
var line_wear:=0.
var burst:=0.
const DIRECTIONS:=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
var pull_direction:=Vector2.ZERO
var pull_offset:=Vector2.ZERO
var countering:=false
var _previous_pull:=-1
var _natural_run:=INF
var _run_start:=0.
var _rod_velocity:=0.
var _tip_velocity:=0.
var _side_velocity:=0.
var _tip_load:=0.
const HUNT_BEGIN:=.95
const HUNT_END:=2.45
var pursuing:=""
var follower: Node3D
var _size_roll:=0.
var _track_in:=0.
var _deck:=Rect2()
var _reel_drive:=0.
var counter_feedback:=0.
const RUN_WARNING:=.48
var _next_pull:=0.
var _steady_for:=0.
var _interrupted_for:=0.
var _can_struggle:=false
var _counter_for:=0.
# Short sideways rod gesture while a fish runs across the angler's view.
# The gesture supplies a direction only; fatigue, gains and receipt stay in _step_pull.
var _brace_travel:=0.
var _brace_last_motion:=-1.
var _brace_axis:=Vector2.ZERO
var _brace_until:=-1.
var _brace_from_mouse:=false
var _brace_hud_press:=false
var _pull_until:=0.
var _pull_grace_until:=0.
var _release_cd:=0.
var _bait:="none"
var _fight_power:=1.
var _stability:=0.
var _fight_rate:=.235
var target:=.45
var progress:=0.
var fish_energy:=1.
var elapsed:=0.
var holding:=false
var _pointer_reel:=false
var bobber: Node3D
var _float_body: Node3D
var _sinker: Node3D
var _lure_body: Node3D
var _lure_finish: StandardMaterial3D
var aim_ring: MeshInstance3D
var school_rings: Array[MeshInstance3D]=[]
var school_time:=0.
var school_id:=""
var school_zone:=""
var school_center:=Vector3.ZERO
var school_hit:=false
var king_fight:=false
var king_counters:=0
var cast_error:=0.
var preview_ring: MeshInstance3D
var catch_model: Node3D
var cast_wake:=preload("res://scripts/fishing_cast_wake.gd").new()
var line: ImmediateMesh
var rng:=RandomNumberGenerator.new()
var fish: String
var length_cm: float
var wait_time: float
var seed_phase: float
var cast_origin:=Vector3.ZERO
var view: Dictionary={}
var first_person:=false
var _hook_audio: AudioStreamPlayer
var framing=preload("res://scripts/fishing_camera.gd").new()
var _base_yaw:=0.
var _splash: Array[MeshInstance3D]=[]
var _entry_drops: Array[MeshInstance3D]=[]
var _impact:=1.
var _splash_age:=1.
var _entry_age:=1.
var _entry_at:=Vector3.ZERO
var _entry_heading:=Vector2.ZERO
var _splash_at:=Vector3.ZERO
var _splash_tangent:=Vector2.RIGHT
var _fish_was_clear:=false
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

func setup(host: Node3D) -> void:
 game=host;farmer=game.field_control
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
 _float_body=Node3D.new();bobber.add_child(_float_body)
 # The targeting anchor sits above the authored water. Only the float model
 # takes a draft so the white bulb still displaces water at rest.
 _float_body.position.y=-.034
 var lower:=_sphere(_float_body,Vector3(0,.012,0),.045,Color("fcf0d0"))
 lower.scale=Vector3(.9,.87,.9)
 _sphere(_float_body,Vector3(0,.060,0),.041,Color("d56a4d"))
 var antenna:=_sphere(_float_body,Vector3(0,.114,0),.012,Color("f7b96e"))
 antenna.scale.y=2.1
 _sinker=Node3D.new();bobber.add_child(_sinker)
 _sphere(_sinker,Vector3.ZERO,.046,Color("72827d")).scale=Vector3(.71,.85,1.20)
 _sphere(_sinker,Vector3(0,0,-.055),.028,Color("c39661"))
 _lure_body=Node3D.new();bobber.add_child(_lure_body)
 var lure:=Lure.instantiate() as Node3D
 _lure_body.add_child(lure)
 var shell:=lure.find_child("Lure_3",true,false) as MeshInstance3D
 if shell and shell.mesh:
  var bounds: AABB=(_lure_body.global_transform.affine_inverse()*shell.global_transform)*shell.get_aabb()
  lure.scale=Vector3.ONE*(.17/maxf(.01,bounds.get_longest_axis_size()))
  lure.position=-bounds.get_center()*lure.scale
  shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for index in shell.mesh.get_surface_count():
   var material:=shell.mesh.surface_get_material(index) as StandardMaterial3D
   if material and material.resource_name.contains("Grey"):
    _lure_finish=material.duplicate() as StandardMaterial3D
    shell.set_surface_override_material(index,_lure_finish)
 # Explicit aiming/feeding indicators only. Physical contact is rendered by the water.
 var ring:=TorusMesh.new();ring.inner_radius=.22;ring.outer_radius=.238;ring.rings=36;ring.ring_segments=6
 add_child(cast_wake);cast_wake.setup()
 aim_ring=MeshInstance3D.new()
 aim_ring.mesh=ring
 aim_ring.material_override=_paint(Color("e6ed9c"),true)
 aim_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(aim_ring)
 preview_ring=MeshInstance3D.new()
 preview_ring.name="LandingPreview"
 preview_ring.mesh=ring
 preview_ring.scale=Vector3.ONE*.57
 preview_ring.material_override=_paint(Color.WHITE,true)
 preview_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(preview_ring)
 # Three pooled glints travel outwards above the active feeding patch.
 for i in 3:
  var wake:=MeshInstance3D.new()
  wake.mesh=ring
  wake.material_override=_paint(Color(.72,1.,.92,.55),true)
  wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  wake.hide()
  add_child(wake)
  school_rings.append(wake)
 _hook_audio=AudioStreamPlayer.new();_hook_audio.stream=preload("res://assets/audio/water_soft.wav");_hook_audio.volume_db=-13
 add_child(_hook_audio)
 game.get_window().focus_exited.connect(_clear_mouse_brace)
 framing.setup(game.world)
 _find_spots()
 _hide_tackle()

func _lake_camera(lift: float=.51,extent: float=5.75) -> void:
 var water: Vector3=spot["water"]
 _shot(farmer.position.lerp(water,.46)+Vector3.UP*lift,extent,11.,stage in [Stage.PREP,Stage.FIGHT])

func _bank_camera(water_weight: float,lift: float,extent: float,pitch: float,reserve_ui: bool=false) -> void:
 var water: Vector3=spot["water"]
 _shot(farmer.position.lerp(water,water_weight)+Vector3.UP*lift,extent,pitch,reserve_ui)

# Brief ballistic spray from a real re-entry, anchored to the water the fish
# crossed. Never attach a moving fountain to submerged fish or waiting tackle.
func _fish_reentry(before: Vector3,after: Vector3,kind: String,dt: float=1./60.) -> void:
 var xz:=Vector2(after.x,after.z)
 var y:=_water_height(kind,xz)-.006
 if after.y>y+.035:
  _fish_was_clear=true
  return
 if not _fish_was_clear or after.y>y:return
 _fish_was_clear=false
 var old_xz:=Vector2(before.x,before.z)
 var old_depth:=before.y-(_water_height(kind,old_xz)-.006)
 var depth:=after.y-y
 var fraction:=clampf(old_depth/maxf(.0001,old_depth-depth),0.,1.)
 var hit:=old_xz.lerp(xz,fraction)
 if _shore(kind,hit)>=0.:return
 _splash_at=Vector3(hit.x,_water_height(kind,hit)-.006,hit.y)
 var travel:=xz-old_xz
 _splash_tangent=travel.normalized() if travel.length_squared()>.000001 else Vector2.RIGHT
 _splash_age=0.
 # Velocity normal to the local water plane and displaced body size govern
 # the spray. Use the real frame interval so low FPS does not enlarge a splash.
 var speed:=maxf(0.,old_depth-depth)/maxf(.001,dt)
 _impact=clampf(.54+.23*sqrt(speed)+.006*length_cm,.70,1.45)
 _tackle_contact(_splash_at,minf(1.,.76*_impact),true,_splash_tangent)
 _pool_drops(_splash,5)

func _trail(at: Vector3,before: Vector3,dt: float) -> void:
 var p:=Vector2(at.x,at.z)
 var speed:=Vector2(at.x-before.x,at.z-before.z)/maxf(.001,dt)
 var depth:=_water_height(spot.kind,p)-at.y
 var strength:=smoothstep(.18,1.7,speed.length())*(1.-smoothstep(.06,.24,absf(depth)))
 if strength<.01:
  cast_wake.release_trail()
  return
 cast_wake.trail(p,speed,minf(.86,-_shore(spot.kind,p)*.73),strength)

func _pool_drops(pool: Array[MeshInstance3D],count: int) -> void:
 if pool.is_empty():
  for i in count:
   var bead:=_sphere(self,Vector3.ZERO,.011,Color("91b9ba"))
   bead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   bead.hide()
   pool.append(bead)

func _start_entry(at: Vector3) -> void:
 _entry_age=0.
 _entry_at=at
 _entry_heading=Vector2(at.x-farmer.position.x,at.z-farmer.position.z).normalized()
 _pool_drops(_entry_drops,6)

func _step_entry(delta: float) -> void:
 if _entry_age>=.32:return
 _entry_age+=delta
 var impact:=lerpf(.65,1.,cast_power)*(.85 if method=="float" else 1.)
 for i in _entry_drops.size():
  var drop:=_entry_drops[i]
  var t:=_entry_age-.008*(i%3)
  var h:=t*((.89+.16*(i%3))*impact-4.9*t)
  drop.visible=t>0. and h>.002
  if not drop.visible:continue
  var spread:=_entry_heading.rotated((i-2.5)*.86)*(.37+.14*(i%2))
  var xz:=(spread+_entry_heading*.17)*t*impact
  drop.global_position=_entry_at+Vector3(xz.x,h,xz.y)
  drop.scale=Vector3(.70,1.3,.70)*impact*clampf(h/.012,.18,1.)

func _step_drops(seconds: float) -> void:
 _step_entry(seconds)
 if _splash_age>=.41:return
 _splash_age+=maxf(0.,seconds)
 for i in _splash.size():
  var drop:=_splash[i]
  var t:=_splash_age-.009*float(i%3)
  var vy:=(.78+.10*float((i*3)%5))*_impact
  var h:=vy*t-4.9*t*t
  drop.visible=t>0. and h>.003
  if not drop.visible:continue
  var lateral:=_splash_tangent.rotated(float(i-2)*.91)*(.22+.095*float((i*2)%5))
  var travel:=(lateral+_splash_tangent*.23)*t*_impact
  drop.global_position=_splash_at+Vector3(travel.x,h,travel.y)
  var width:=clampf(h/.035,.32,1.)*_impact
  drop.scale=Vector3(width,width*1.35,width)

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
   spots.append({"stand":stand,"water":Vector3(pool.x,water.y+.026,pool.y),"kind":"creek","id":"creek_%d"%index})
   break
 var boards:=game.world.get_node_or_null("PondDeckPlanks") as MeshInstance3D
 if boards:
  var bounds:=boards.global_transform*boards.get_aabb()
  _deck=Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
 var deck:=Vector2(-12.20,9.24)
 var pond:=Vector2(-11.95,6.88)
 if farmer._clear(deck,deck+Vector2(.12,0)):
  spots.append({"stand":game.world.ground_position(deck),"water":Vector3(pond.x,Layout.POND_WATER_Y+.022,pond.y),"kind":"pond","id":"pond"})

func nearby() -> Dictionary:
 var bank:=Vector2(farmer.position.x,farmer.position.z)
 var edge:=Layout.pond_distance(bank)
 # The distance texture ends before the south deck. Keep its authored spot below.
 if edge>=.10 and edge<=1.45 and absf(farmer.position.y-Layout.POND_WATER_Y)<.85:
  var aim:=bank.move_toward(Layout.POND_CENTRE,edge+1.65)
  if _shore("pond",aim)<-.25:
   return {"stand":farmer.position,"water":Vector3(aim.x,Layout.POND_WATER_Y+.022,aim.y),"kind":"pond","id":"pond"}
 var best:=1.60
 var selected: Dictionary={}
 for entry in spots:
  var at: Vector3=entry["stand"]
  var distance:=Vector2(farmer.position.x-at.x,farmer.position.z-at.z).length()
  if distance<best and absf(farmer.position.y-at.y)<.52:
   best=distance
   selected=entry
 return selected

func start(entry: Dictionary,repeat_cast: bool=false) -> void:
 if stage!=Stage.IDLE or entry.is_empty() or Farm.paused:return
 _entry=entry
 assisted_round=false
 king_fight=false
 king_counters=0
 casting=false
 cast_power=0.
 cast_points=_points(entry)
 if cast_points.is_empty():
  game.hud.show_toast("这附近没有落点，往水边再走一些。")
  return
 # Release free look before drawing the tackle UI. It needs a real pointer;
 # unlike walking, the rod camera never captures the mouse, including recasts.
 game.hud.close_modals()
 game.hud.toast.hide()
 farmer.resource_work.cancel()
 farmer.velocity=Vector2.ZERO
 farmer.avatar.reset_feet()
 view=game.frame_snapshot()
 # The rod uses the already-selected play view. Neither a recast nor a
 # work-session key can choose another first/third-person camera.
 first_person=game.selected_view==game.PlayView.FIRST
 farmer.avatar.show()
 framing.set_angler(farmer.avatar,first_person)
 var previous_zone: String=spot.get("zone","open") if repeat_cast else "open"
 if not repeat_cast:bait_choice=Gear.data()["selected"]
 _check_bait()
 var initial: Dictionary=cast_points[0]
 for point in cast_points:
  if point["zone"]==previous_zone:initial=point
  if point["zone"]==previous_zone and can_reach(point) and Creel.available(point)>0:break
 if not can_reach(initial) or Creel.available(initial)<1:
  for point in cast_points:
   if can_reach(point) and Creel.available(point)>0:
    initial=point
    break
 spot=initial
 _choose_school()
 _advance(Stage.PREP)
 # The walking camera remains selected. Stow its boat-only hands explicitly;
 # restore_frame() reattaches them to the moving oars when tackle closes.
 if game.world.lake_harbor.field==farmer:game.world.lake_harbor.hide_row_gloves()
 farmer.first_person.update_pointer()
 ui.show_session()
 if simple_mode:
  farmer.avatar.configure_rod(Gear.rod())
  farmer.avatar.rod_aim=Vector3(spot.water)-farmer.position
  farmer.avatar.animate(0.,Vector3.ZERO,false,"fish_wait",.10,game.world)
 select_point(spot)

func _points(entry: Dictionary) -> Array[Dictionary]:
 var output: Array[Dictionary]=[]
 var kind: String=entry["kind"]
 var base: Vector3=entry["water"]
 var stand: Vector3=entry["stand"]
 var water:=Vector2(base.x,base.z)
 var bank:=Vector2(stand.x,stand.z)
 var heading:=bank.direction_to(water)
 var side:=heading.orthogonal()
 var offsets: Dictionary
 match kind:
  "lake":
   # Cast beside the hull for the short spot, not straight through the prow.
   # Keep the original 2.2 m reach and try the other side near the bank.
   var bow:=Vector2(sin(game.world.lake_harbor.heading),cos(game.world.lake_harbor.heading))
   var near:=bank-water+bow*.94
   var across:=bow.orthogonal()*sqrt(2.2*2.2-.94*.94)
   offsets={"shore":[near+across,near-across,-heading*.85],"open":[Vector2.ZERO],"deep":[heading*2.85,heading*2.15,side*2.65,-side*2.65]}
  # Aim alongside the timber landing, clear of the planks even in eye view.
  "pond":offsets={"shore":[-side*.87+heading*.52,-side*.79+heading*.23,side*.81+heading*.26],"open":[Vector2.ZERO],"deep":[heading*1.44,heading*.86,side*1.41]}
  _:offsets={"shore":[-heading*.50,-heading*.33,side*.65],"open":[Vector2.ZERO],"deep":[side*1.30,-side*1.30,side*.85,-side*.85]}
 for zone in offsets:
  for offset in offsets[zone]:
   var loc: Vector2=water+offset
   if _shore(kind,loc)>=-.16:continue
   if output.any(func(point):return Vector2(point["water"].x,point["water"].z).distance_to(loc)<.30):continue
   var region: String=entry.get("id",kind)
   if kind=="lake":region="lake_%d_%d"%[floori(loc.x/10.),floori(loc.y/10.)]
   output.append({"kind":kind,"zone":zone,"water":Vector3(loc.x,_water_height(kind,loc),loc.y),"id":region+"/"+zone})
   break
 return output

func can_reach(point: Dictionary) -> bool:
 var at: Vector3=point["water"]
 var distance:=Vector2(at.x-farmer.position.x,at.z-farmer.position.z).length()
 return distance<=float(Gear.rod()["reach"])+.00001

func select_point(point: Dictionary) -> void:
 if stage!=Stage.PREP:return
 casting=false
 cast_power=0.
 spot=point
 var water: Vector3=point["water"]
 var camera_side:=Vector2(farmer.position.x-water.x,farmer.position.z-water.z).normalized()
 var lake: bool=point["kind"]=="lake"
 _base_yaw=rad_to_deg(atan2(camera_side.x,camera_side.y))-(58. if lake else 67.)
 farmer._face(water)
 var extent:=maxf(5.15,farmer.position.distance_to(water)*.76+2.5)
 if lake:_lake_camera(.52,extent)
 else:_bank_camera(.58,.41,extent,23.,true)
 aim_ring.position=water+Vector3.UP*.015
 aim_ring.scale=Vector3.ONE*(1.34 if lake else 1.0)
 aim_ring.visible=not simple_mode
 ui.update_tackle()
 if first_person:update_framing()

func select_method(key: String) -> void:
 if stage!=Stage.PREP or not Gear.METHODS.has(key):return
 method=key
 _check_bait()
 ui.update_tackle()

func _check_bait() -> void:
 if not Gear.compatible(bait_choice,method) or (bait_choice!="none" and int(Gear.data()["bait"].get(bait_choice,0))<=0):
  bait_choice="none"

func _choose_school() -> void:
 school_id=""
 school_hit=false
 school_time=0.
 for ring in school_rings:ring.hide()
 var patch:=Ecology.school(cast_points)
 if not patch.is_empty():
  school_zone=patch.zone
  school_id=patch.id
  school_center=patch.water

func _disturb_school(at: Vector3,feeding: bool) -> void:
 var school: RefCounted
 if spot.kind=="pond":school=game.world.pond_school
 elif spot.kind=="creek":school=game.world.details.stream_school
 if school:school.react(Vector2(at.x,at.z),feeding)

func scatter_bait() -> void:
 if stage!=Stage.PREP or Farm.paused or casting or not can_reach(spot) or not Ecology.patch().is_empty():return
 if bait_choice not in Ecology.CHUM_TYPES:
  ui.update_forecast("选用谷香团、果蜜饵、赤土蚯蚓或发酵谷糟打窝。")
  return
 if not Ecology.scatter(spot,bait_choice,method):
  ui.update_forecast("打窝失败，检查鱼饵余量与存档。")
  return
 _check_bait()
 _choose_school()
 _disturb_school(spot.water,true)
 ui.update_tackle()

func _school_pulse(delta: float) -> void:
 if simple_mode or school_id=="":return
 var pace:=Ecology.activity(school_zone)
 school_time=fposmod(school_time+delta*pace,2.4)
 for i in school_rings.size():
  var ring:=school_rings[i]
  var t:=fposmod(school_time/2.4+float(i)/3.,1.)
  var angle:=i*2.4+school_time*TAU/2.4
  ring.position=school_center+Vector3(.118*cos(angle),.024+.002*i,.095*sin(angle))
  ring.scale=Vector3.ONE*(.21+1.38*t)
  ring.material_override.albedo_color=Color(.69,1.,.93,.76*sin(PI*t))
  ring.show()

func _catch_table(point: Dictionary,precision: float) -> Dictionary:
 if precision>=1. and Ecology.royal_ready(point,method):return {"king":1.}
 var table:=Catalog.weights(point.kind,point.zone,method,bait_choice,Farm.is_night(),Farm.weather=="rain")
 Ecology.adjust(table,point,precision,point.id==school_id and precision>=.70)
 for key in table:
  var spec: Dictionary=Catalog.SPECIES[key]
  if point.zone in spec.zones and spec.method==method:
   table[key]*=1.+precision*.24
   if point.id==school_id and precision>=.70 and int(spec.stars)>=2:table[key]*=1.85
 return table

func forecast() -> Dictionary:
 return _catch_table(spot,1.)

func target_power() -> float:
 var target_water: Vector3=spot["water"]
 var distance:=Vector2(target_water.x-farmer.position.x,target_water.z-farmer.position.z).length()
 return clampf(inverse_lerp(MIN_CAST_RANGE,float(Gear.rod()["reach"]),distance),0.,1.)

func power_tolerance() -> float:
 return GREEN_METRES/(float(Gear.rod()["reach"])-MIN_CAST_RANGE)

func set_simple_mode(enabled: bool) -> void:
 if stage!=Stage.PREP:return
 ui._cancel_input()
 simple_mode=enabled
 for ring in school_rings:ring.hide()
 select_point(spot)

func easy_cast() -> void:
 if stage!=Stage.PREP or not simple_mode or Farm.paused:return
 if not can_reach(spot) or Creel.available(spot)<1:
  ui.update_tackle()
  return
 # Same projection, collision/water/hull, bait debit and species roll as a
 # manual cast. This casts to the selected point, not a guaranteed catch.
 casting=true
 cast_power=target_power()
 assisted_round=true
 farmer.avatar.configure_rod(Gear.rod())
 release_cast()
 if stage==Stage.PREP:assisted_round=false

func begin_charge() -> void:
 if stage!=Stage.PREP or casting or Farm.paused or not can_reach(spot) or Creel.available(spot)<1:return
 assisted_round=false
 ui.update_forecast()
 casting=true
 cast_power=0.
 farmer.avatar.configure_rod(Gear.rod())

# Preview and release share the same water, hull and distance checks.
func cast_sample() -> Dictionary:
 var water: Vector3=spot.water
 var aimed:=Vector2(water.x,water.z)
 var feet:=Vector2(farmer.position.x,farmer.position.z)
 var distance:=lerpf(MIN_CAST_RANGE,float(Gear.rod().reach),cast_power)
 var landed:=feet+feet.direction_to(aimed)*distance
 var kind: String=spot.kind
 var miss:=landed.distance_to(aimed)
 var info:={"distance":distance,"miss":miss,"error":"","point":spot,
  "at":Vector3(landed.x,_water_height(kind,landed),landed.y)}
 if kind=="lake" and distance<1.68:
  info.error="离船太近"
 elif _shore(kind,landed)>=-.13:
  info.error="落点在岸上"
 else:
  var separation:=miss
  for candidate in cast_points:
   var point: Vector3=candidate.water
   var gap:=landed.distance_to(Vector2(point.x,point.z))
   if gap+.16<separation:
    info.point=candidate
    separation=gap
  if Creel.available(info.point)<1:info.error="落点已钓空"
 return info

func release_cast() -> void:
 if not casting:return
 casting=false
 preview_ring.hide()
 if stage!=Stage.PREP or Farm.paused:return
 var sample:=cast_sample()
 if sample.error!="":
  var help: String="，请加力抛过船头或换到船侧。" if sample.error=="离船太近" else "，请调整力度或换个落点。"
  ui.update_tackle(sample.error+help)
  return
 cast_error=sample.miss
 cast_accuracy=1.-smoothstep(PRECISE_METRES,.86,cast_error)
 var destination: Dictionary=sample.point.duplicate()
 destination.water=sample.at
 _cast_to(destination)

func _cast_to(destination: Dictionary) -> void:
 if not can_reach(destination) or Creel.available(destination)<1:
  ui.update_tackle()
  return
 var table:=_catch_table(destination,cast_accuracy)
 if table.is_empty():return
 if not Gear.use_bait(bait_choice,method):
  _check_bait()
  ui.update_tackle("鱼饵无法取用，请重新选择。")
  return
 king_fight=cast_accuracy>=1. and Ecology.royal_ready(destination,method)
 spot=destination
 farmer._face(spot["water"])
 school_hit=spot.id==school_id and cast_accuracy>=.70
 for ring in school_rings:ring.hide()
 _bait=bait_choice
 aim_ring.hide()
 cast_wake.clear()
 _float_body.rotation=Vector3.ZERO
 _float_body.visible=method=="float"
 _sinker.visible=method=="bottom"
 _lure_body.visible=method=="lure"
 if _lure_finish:
  _lure_finish.albedo_color=Color("c39348") if _bait=="spinner" else Color("9cb3a5")
 tension=.43;target=.45;progress=0.;fish_energy=1.;holding=false
 line_wear=0.;burst=0.;_release_cd=0.
 strain=0.;chase=0.;hook_pull=Vector3.ZERO
 bait_nudged=false
 nudge_feedback=0.
 pump_feedback=0.
 _pump_ready_time=0.
 _pump_cd=0.
 _jig_ready=.85
 var technique: Dictionary=Gear.METHODS[method]
 var specialised: bool=Gear.rod().favours==method
 farmer.avatar.configure_rod(Gear.rod())
 var ordinary:=Catalog.draw_species(rng,table)
 _size_roll=rng.randf()
 seed_phase=rng.randf()*TAU
 _set_fish(ordinary)
 wait_time=rng.randf_range(2.6,5.5)*float(technique["wait"])*float(Gear.BAITS[_bait]["wait"])*(1.-cast_accuracy*.17)
 if specialised and method=="lure":wait_time*=.84
 if school_hit:wait_time*=.72
 wait_time/=Ecology.activity(spot.zone)
 if school_hit and Ecology.chum_at(spot)!="":wait_time*=.82
 if cast_accuracy<.35:wait_time+=.6
 # Finish the 0.72 s entry/rebound before the first testing tap.
 wait_time=maxf(wait_time,FIRST_BITE)
 pursuing=hunt_candidate() if cast_accuracy>=1. else ""
 if pursuing!="":wait_time=maxf(wait_time,HUNT_END+1.16)
 _track_in=0.
 _toss_released=false
 _advance(Stage.CAST)

func _length_for(spec: Dictionary) -> float:
 var technique: Dictionary=Gear.METHODS[method]
 var size_roll:=_size_roll
 size_roll=lerpf(size_roll,sqrt(size_roll),float(technique["size"])*2.2+(.22 if _bait=="mash" else 0.))
 var cm:=snappedf(lerpf(spec["length"].x,spec["length"].y,size_roll),.1)
 if king_fight:cm=snappedf(lerpf(76.,82.,size_roll),.1)
 return cm

func _set_fish(id: String) -> void:
 var lake: bool=spot.kind=="lake"
 var skill:=Gear.level()
 var equipment:=Gear.rod()
 var technique: Dictionary=Gear.METHODS[method]
 var specialised: bool=equipment["favours"]==method
 fish=id
 var spec: Dictionary=Catalog.SPECIES[fish]
 _profile=Catalog.PROFILES[spec["fight"]]
 length_cm=_length_for(spec)
 var size_factor:=Catalog.size_ratio(fish,length_cm)
 _fight_power=float(spec["force"])+size_factor*.34+(.16 if lake else 0.)
 _stability=float(equipment["drag"])+.08*(skill-1)
 if _bait in ["clear","focus"]:_stability+=.25
 window=clampf(WINDOW-(.012 if lake else 0.)-.038*maxf(0.,_fight_power-1.)+float(equipment["window"])+float(technique["window"])+(.013 if specialised else 0.)+(.020 if _bait=="focus" else 0.),.10,.29)
 _fight_rate=clampf((.288 if lake else .34)/(_fight_power*.49+.63)+.007*(skill-1),.149,.33)
 _hook_seconds=float(technique["hook"])+(.20 if specialised else 0.)
 # Preserve the beginner window. Larger fish give slightly less warning.
 var challenge:=clampf((_fight_power-1.)/1.4,0.,1.)
 if assisted_round:_hook_seconds=maxf(_hook_seconds,3.8)
 _hook_seconds*=1.-.12*challenge
 window*=1.-.05*challenge

func hunt_candidate() -> String:
 return Catalog.pursuit(spot.kind,spot.zone,method,bait_choice,Farm.minute,Farm.weather=="rain")

func in_pursuit() -> bool:
 return pursuing!="" and stage==Stage.WAIT and elapsed>=HUNT_BEGIN and elapsed<HUNT_END

func _let_go() -> void:
 pursuing=""
 if is_instance_valid(follower):
  follower.queue_free()
  follower=null

func _follow_bait(delta: float) -> void:
 # Quietly retarget the nearest school at 5 Hz, never teleport a free swimmer.
 _track_in-=delta
 if _track_in<=0. and method!="bottom" and (method=="lure" or bait_nudged or pursuing!=""):
  _track_in=.2
  var school: RefCounted
  if spot.kind=="pond":school=game.world.pond_school
  elif spot.kind=="creek":school=game.world.details.stream_school
  if school:school.follow(Vector2(bobber.position.x,bobber.position.z),nudge_feedback>0.)
 if not is_instance_valid(follower):return
 var missed:=pursuing!="" and elapsed>=HUNT_END
 var side:=Vector3(spot.water-farmer.position)
 side.y=0.
 side=side.normalized().cross(Vector3.UP)
 # At the east bank the reeds conceal an approach from the shore.
 if spot.kind=="pond" and side.dot(Vector3(Layout.POND_CENTRE.x,spot.water.y,Layout.POND_CENTRE.y)-spot.water)<0.:
  side=-side
 var distance:=lerpf(1.25,.38,smoothstep(0.,HUNT_BEGIN,elapsed)) if pursuing!="" else .11
 var depth:=-.115
 if missed:
  var retreat:=smoothstep(HUNT_END,HUNT_END+.65,elapsed)
  distance+=.73*retreat
  depth-=.24*retreat
  if retreat>=1.:
   cast_wake.clear_trail()
   _let_go()
   return
 var offset:=side*distance+Vector3.UP*depth+side.cross(Vector3.UP)*sin(elapsed*5.)*.095
 var dst:=_water_clamped(Vector3(bobber.position.x,spot.water.y,bobber.position.z),offset)
 var direction:=dst-bobber.position if missed else bobber.position-dst
 if not follower.visible:
  follower.position=dst
  follower.rotation.y=atan2(direction.x,direction.z)
  follower.show()
 var before:=follower.position
 follower.position=follower.position.lerp(dst,1.-exp(-delta*8.))
 _trail(follower.position,before,delta)
 follower.rotation.y=lerp_angle(follower.rotation.y,atan2(direction.x,direction.z),1.-exp(-delta*9.))

func _advance(next: Stage) -> void:
 var arrived:=stage==Stage.CAST and next==Stage.WAIT
 _clear_mouse_brace()
 if next!=Stage.WAIT:cast_wake.clear_skim()
 stage=next;elapsed=0.
 ui.show_stage(next)
 if next==Stage.BITE:
  cast_wake.clear_trail()
  if pursuing!="":_let_go()
  var water: Vector3=spot["water"]
  var out:=water-farmer.position
  out.y=0.
  hook_pull=out.normalized()*.74+game.world.camera.global_basis.x*.29
  # The rod/audio/UI still signal every bite. Only submerging tackle already
  # near the surface can disturb it; a bottom rig does not mark a hidden fish.
  if method!="bottom":_tackle_contact(bobber.global_position,.70,true,Vector2(hook_pull.x,hook_pull.z))
  bobber.position.y=water.y-.09
  if spot["kind"]!="lake":_bank_camera(.55,.40,5.04,19.)
  if not Farm.muted:_hook_audio.play()
 if next==Stage.WAIT:
  cast_origin=bobber.position
  if arrived:
   if pursuing!="":
    follower=FishModel.new()
    add_child(follower)
    var rare: Dictionary=Catalog.SPECIES[pursuing]
    follower.setup(rare,maxf(.24,_length_for(rare)*.0145))
    follower.move(false,1.36)
    follower.hide()
   _tackle_contact(bobber.global_position,1.,false,_xz_from_bank(bobber.global_position))
   _disturb_school(bobber.global_position,cast_accuracy>=.70)
   if cast_wake.visible:_start_entry(cast_wake.global_position)
  if spot["kind"]=="lake":_lake_camera(.51,maxf(5.75,farmer.position.distance_to(spot["water"])*.85+2.))
  else:_bank_camera(.53,.40,5.12,24.)
 if next==Stage.FIGHT:
  # The fish now carries the hook. A second lure at the surface would
  # float in midair while the fish dives or leaps away from that anchor.
  _lure_body.hide()
  _sinker.hide()
  _fish_was_clear=false
  pull_direction=Vector2.ZERO
  pull_offset=Vector2.ZERO
  countering=false
  _previous_pull=-1
  _disturb_school(bobber.global_position,false)
  _natural_run=1.55 if king_fight else 1.65/float(_profile["tempo"])+.30
  _run_start=0.
  counter_feedback=0.
  _reel_drive=0.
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
  cast_wake.clear_trail()
  holding=false
  if spot["kind"]=="lake":_lake_camera(.64,5.45)
  else:_bank_camera(.36,.58,4.9,23.)
  if not is_instance_valid(catch_model):_show_hooked_fish()
  catch_model.position=bobber.position-Vector3.UP*.12
  catch_model.move(true,1.24)
  _land_yaw=catch_model.rotation.y
  cast_origin=catch_model.position
  if not Farm.muted:_hook_audio.play()

func _show_hooked_fish() -> void:
 # A successful chase keeps the same skinned fish through the hook and fight.
 if is_instance_valid(follower):
  catch_model=follower
  follower=null
  catch_model.move(false,1.18)
  return
 var spec: Dictionary=Catalog.SPECIES[fish]
 catch_model=FishModel.new()
 add_child(catch_model)
 catch_model.setup(spec,maxf(.24,length_cm*.0145))
 catch_model.position=bobber.position-Vector3.UP*.15
 catch_model.move(false,1.18)

func _shot(focus: Vector3,extent: float,pitch: float,reserve_ui: bool=false) -> void:
 var water: Vector3=spot["water"]+Vector3.UP*.11
 var person: Vector3=farmer.position+Vector3.UP*.94
 var shot:=framing.choose(focus,water,person,_base_yaw,pitch,extent)
 if reserve_ui:
  var yaw:=deg_to_rad(shot.x)
  var space:=.30 if spot["kind"]=="lake" else .175
  focus+=Vector3(cos(yaw),0.,-sin(yaw))*extent*space
 game._pan=Vector3.ZERO
 game._camera_target=focus
 game._camera_size=extent
 game._camera_yaw=shot.x
 game._camera_pitch=shot.y
 game._camera_dirty=true

func update_framing() -> void:
 if stage==Stage.IDLE:return
 if first_person:framing.angler_view(self)
 var aim:=Vector3(spot["water"])+Vector3.UP*.11
 if stage==Stage.FIGHT:aim=bobber.position+Vector3.UP*.15
 framing.reveal(game.world.camera.global_position,aim,farmer.position+Vector3.UP*.94)

func handle_pointer(down:bool,viewport_at:Vector2) -> void:
 if not assisted_round:
  handle_mouse(down,viewport_at)
  return
 if down:
  var from_key:bool=not ui._reel_keys.is_empty() and holding
  handle_mouse(true,viewport_at)
  _pointer_reel=holding
  holding=holding or from_key
 else:
  _pointer_reel=false
  if ui._reel_keys.is_empty():handle_mouse(false)

func handle_mouse(down: bool,viewport_at: Variant=null) -> void:
 _brace_hud_press=false
 # Releases must stop reeling even if the pointer is now over a HUD panel.
 if Farm.paused or not down:
  holding=false
  return
 if first_person and (stage==Stage.BITE or stage==Stage.FIGHT) and viewport_at is Vector2:
  var local: Vector2=ui.get_global_transform_with_canvas().affine_inverse()*viewport_at
  # Only the actual passive HUD blocks a press. The bite banner explicitly
  # invites a left-click and the gap between the dashboard panels is play space.
  _brace_hud_press=game.hud.modal_open() or _over_fishing_dashboard(viewport_at) or (stage==Stage.FIGHT and ui.fight_bounds().has_point(local))
  if _brace_hud_press:
   _clear_mouse_brace()
   holding=false
   return
 if stage==Stage.BITE:
  _advance(Stage.FIGHT)
  holding=true
 elif stage==Stage.FIGHT:
  holding=true

func _over_fishing_dashboard(viewport_at: Vector2) -> bool:
 var dashboard: Control=game.hud.dashboard
 for name_path in ["PastureClock","FarmStock"]:
  var panel:=dashboard.get_node_or_null(name_path) as Control
  if not panel or not panel.is_visible_in_tree():continue
  var local: Vector2=panel.get_global_transform_with_canvas().affine_inverse()*viewport_at
  if Rect2(Vector2.ZERO,panel.size).has_point(local):return true
 return false

func nudge_bait() -> void:
 if stage!=Stage.WAIT or Farm.paused or method=="bottom":return
 if pursuing!="" and elapsed<HUNT_BEGIN:return
 if in_pursuit():
  _set_fish(pursuing)
  pursuing=""
  # Give both taps time to finish; a successful twitch is not itself a bite.
  wait_time=elapsed+1.26
  _jig_ready=wait_time
  bait_nudged=true
  nudge_feedback=.61
  _tackle_contact(bobber.global_position,.55,true,-_xz_from_bank(bobber.global_position))
  ui.update_signal()
  return
 if method=="lure":
  if elapsed<_jig_ready:return
  _jig_ready=elapsed+1.15
  wait_time=minf(wait_time,maxf(maxf(FIRST_BITE,elapsed+.40),wait_time-(.76 if Gear.rod()["favours"]=="lure" else .59)))
 else:
  if bait_nudged:return
  wait_time=minf(wait_time,maxf(maxf(FIRST_BITE,elapsed+.48),wait_time-1.23))
 bait_nudged=true
 _tackle_contact(bobber.global_position,.40,true,-_xz_from_bank(bobber.global_position))
 nudge_feedback=.61
 ui.show_stage(Stage.WAIT)

func hook_left() -> float:
 return maxf(0.,_hook_seconds-elapsed)

func fight_left() -> float:
 return maxf(0.,36.+_stability*4.-elapsed)

func tension_danger() -> bool:
 return tension>.90 or (burst>.55 and tension>.78)

func ready_to_pump() -> bool:
 return stage==Stage.FIGHT and _pump_ready_time>PUMP_HOLD and _pump_cd<=0. and pull_direction==Vector2.ZERO

func pump_rod() -> void:
 if Farm.paused or not ready_to_pump():return
 _pump_cd=2.25
 _pump_ready_time=0.
 pump_feedback=.67
 progress=minf(1.,progress+(.075 if spot["kind"]=="lake" else .114))
 fish_energy=maxf(_energy_reserve(),fish_energy-.079)
 tension=minf(.82,tension+.13)
 if not Farm.muted:_hook_audio.play()

func pay_out() -> void:
 if stage!=Stage.FIGHT or Farm.paused or _release_cd>0.:return
 tension=maxf(.04,tension-.24)
 line_wear=maxf(0.,line_wear-.11)
 progress=maxf(0.,progress-.018)
 _release_cd=1.30

func _clear_mouse_brace() -> void:
 if _brace_from_mouse:
  _counter_for=0.
  countering=false
 _brace_from_mouse=false
 _brace_axis=Vector2.ZERO
 _brace_until=-1.
 _brace_last_motion=-1.
 _brace_travel=0.

func rod_motion(event: InputEventMouseMotion) -> bool:
 # No pointer capture, camera pan or click emulation. Keys remain the only
 # vertical counter; all four original key directions still take precedence.
 if stage!=Stage.FIGHT or not first_person or is_zero_approx(pull_direction.x) or Farm.paused:
  return false
 if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):_brace_hud_press=false
 if _brace_hud_press:
  _clear_mouse_brace()
  return false
 var viewport_size: Vector2=ui.size
 var inv: Transform2D=ui.get_global_transform_with_canvas().affine_inverse()
 var at: Vector2=inv*event.position
 var movement: Vector2=at-inv*(event.position-event.relative)
 var play_area:=Rect2(Vector2(0.,94.),Vector2(viewport_size.x,maxf(0.,viewport_size.y-94.)))
 var blocked: Rect2=ui.fight_bounds()
 if game.hud.modal_open() or not play_area.has_point(at) or not play_area.has_point(at-movement) or blocked.has_point(at) or blocked.has_point(at-movement):
  _clear_mouse_brace()
  return false
 # Ignore cursor warps/re-entry jumps and vertical motion; a stationary mouse
 # cannot counter the next run even when it goes in exactly the same direction.
 var short_edge:=minf(viewport_size.x,viewport_size.y)
 if movement.length()>short_edge*.29:
  _clear_mouse_brace()
  return false
 if absf(movement.x)<=absf(movement.y)*1.25:return false
 if _brace_last_motion<0. or elapsed-_brace_last_motion>.24:_brace_travel=0.
 _brace_last_motion=elapsed
 _brace_travel+=movement.x
 if absf(_brace_travel)>=clampf(short_edge*.034,18.,38.):
  _brace_axis=Vector2(signf(_brace_travel),0.)
  _brace_until=elapsed+COUNTER_TIME+.13
  _brace_travel=0.
 return true

func _steering() -> Vector2:
 var right:=Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
 var left:=Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
 var down:=Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
 var up:=Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
 var keys:=Vector2(int(right)-int(left),int(down)-int(up))
 _brace_from_mouse=false
 if left or right or up or down:return keys
 if first_person and not is_zero_approx(pull_direction.x) and _brace_until>elapsed:
  if game.hud.modal_open():
   _clear_mouse_brace()
   return Vector2.ZERO
  _brace_from_mouse=true
  return _brace_axis
 return Vector2.ZERO

# The line telegraphs a run before the fish accelerates. Slack can provoke
# an earlier run, but a tired fish no longer starts one on its own.
func _energy_reserve() -> float:
 # Each unopposed run preserves a small reserve of the carp's strength.
 return .09*(KING_COUNTERS-king_counters) if king_fight else 0.

func is_diving() -> bool:
 return _profile==Catalog.PROFILES["dive"] and not (king_fight and pull_direction.x!=0.)

func needs_counter() -> bool:
 return king_fight and king_counters<KING_COUNTERS

func run_warning() -> float:
 if stage!=Stage.FIGHT or pull_direction!=Vector2.ZERO or (fish_energy<=ENERGY_GATE and not needs_counter()) or not is_finite(_natural_run):return 0.
 return smoothstep(_natural_run-RUN_WARNING,_natural_run,elapsed)

func _step_pull(delta: float,steering: Vector2,steady: bool) -> void:
 counter_feedback=maxf(0.,counter_feedback-delta)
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
 var rested:=(fish_energy>ENERGY_GATE or needs_counter()) and elapsed>=_natural_run
 if pull_direction==Vector2.ZERO and (interrupted or rested) and elapsed>=_next_pull:
  _clear_mouse_brace()
  _can_struggle=false
  _steady_for=0.
  _interrupted_for=0.
  _counter_for=0.
  var choices: Array=_profile["directions"]
  var direction: int=choices[rng.randi_range(0,choices.size()-1)]
  if direction==_previous_pull:direction=choices[rng.randi_range(0,choices.size()-1)]
  # First a deep dive, then a dash across the angler. Missed counters
  # leave a fresh opportunity even when the fish is already exhausted.
  if needs_counter():
   direction=2 if king_counters==0 else (1 if _previous_pull!=1 else 3)
  _previous_pull=direction
  pull_direction=DIRECTIONS[direction]
  _pull_grace_until=elapsed+lerpf(1.10,.78,difficulty)+minf(_stability*.12,.18)
  _run_start=elapsed
  var duration:=lerpf(2.7,2.1,difficulty)
  if not interrupted:
   duration=lerpf(1.48,2.27,clampf((float(_profile.run)-.79)*2.,0.,1.))*lerpf(.84,1.,fish_energy)
  if needs_counter():
   duration=2.32
   _pull_grace_until=elapsed+1.22
  _pull_until=maxf(_pull_grace_until+.42,elapsed+duration)
 if pull_direction!=Vector2.ZERO and (elapsed>=_pull_until or _counter_for>=COUNTER_TIME):
  if _counter_for>=COUNTER_TIME:
   counter_feedback=.72
   if needs_counter():king_counters+=1
  _clear_mouse_brace()
  pull_direction=Vector2.ZERO
  _next_pull=elapsed+1.3
  _natural_run=elapsed+lerpf(4.1,2.55,fish_energy)/float(_profile.tempo)+counter_feedback
  if needs_counter():_natural_run=elapsed+1.94
 countering=pull_direction!=Vector2.ZERO and steering==-pull_direction
 _counter_for=_counter_for+delta if countering else 0.
 var effort:=lerpf(.66,1.,fish_energy)
 var desired:=Vector2.ZERO if countering else pull_direction*(.47+_fight_power*.31)*effort
 pull_offset=pull_offset.lerp(desired,1.-exp(-delta*(6.8 if countering else 4.3)))

func _run_position(water: Vector3) -> Vector3:
 var run:=sin(elapsed*(1.72+_fight_power*.23)*float(_profile["tempo"])+seed_phase)
 var distance: float=(.21+_fight_power*.20+burst*.62)*_profile["run"]*lerpf(.53,1.,fish_energy)
 var heading:=Vector3(water.x-farmer.position.x,0.,water.z-farmer.position.z).normalized()
 var sideways:=Vector3(-heading.z,0.,heading.x)
 var offset:=heading*run*distance+sideways*(sin(elapsed*2.9)*minf(.42,distance*.48))
 offset.y=-.085+sin(elapsed*(8.+_fight_power*2.))*lerpf(.037,.105,burst)
 if is_diving():offset.y-=burst*.125
 var camera_basis: Basis=game.world.camera.global_transform.basis
 var right:=Vector3(camera_basis.x.x,0.,camera_basis.x.z).normalized()
 var up:=Vector3(camera_basis.y.x,0.,camera_basis.y.z).normalized()
 offset+=right*pull_offset.x-up*pull_offset.y
 return _water_clamped(water,offset)

func _shore(kind: String,point: Vector2) -> float:
 match kind:
  "lake":return Wilds.signed_shore(point)
  "pond":
   var clearance:=Layout.pond_distance(point)
   if not _deck.has_area():return clearance
   var nearest:=point.clamp(_deck.position,_deck.end)
   return maxf(clearance,-nearest.distance_to(point))
  _:return Stream.sample(point).x

func _water_height(kind: String,point: Vector2) -> float:
 match kind:
  "lake":return Wilds.level(point)+.025
  "pond":return Layout.POND_WATER_Y+.022
  _:return Stream.sample(point).y+.026

# A one-shot contact, never a per-frame ring. Samples the actual landing / tug
# in world space and only affects that body's existing water material.
func _xz_from_bank(point: Vector3) -> Vector2:
 return Vector2(point.x-farmer.position.x,point.z-farmer.position.z).normalized()

func _tackle_contact(source: Vector3,strength: float,surface_only: bool=false,heading: Vector2=Vector2.ZERO) -> void:
 var kind:=String(spot["kind"])
 var at:=Vector2(source.x,source.z)
 var waterline:=_water_height(kind,at)-.006
 if surface_only and absf(source.y-waterline)>.065:return
 var inside:=-_shore(kind,at)
 if inside<=0.:return
 var flow:=_creek_contact_flow(at) if kind=="creek" else Vector2.ZERO
 cast_wake.bind_surface(game.world.lake_water_material if kind=="lake" else game.world.water_material)
 cast_wake.touch(Vector3(at.x,waterline,at.y),inside,heading,flow,strength)

# Authored stream samples run from the hills to the pond. Halfway down a bend,
# the nearest local tangent matters more than a constant world-axis drift.
static func _creek_contact_flow(at: Vector2) -> Vector2:
 var rows: Array=Stream.data()["samples"]
 if rows.size()<2:return Vector2.ZERO
 var closest:=0
 var gap:=INF
 for i in rows.size():
  var row: Dictionary=rows[i]
  var squared:=at.distance_squared_to(Vector2(row.x,row.z))
  if squared<gap:gap=squared;closest=i
 var a: Dictionary=rows[maxi(0,closest-1)]
 var b: Dictionary=rows[mini(rows.size()-1,closest+1)]
 return Vector2(a.x,a.z).direction_to(Vector2(b.x,b.z))*.065

# Centimetre-scale entry dip and rebound of the physical float, not a cue
# for a hidden bite. Analytic active-time evaluation is frame-rate independent.
static func _float_entry_dip(seconds: float,power: float) -> float:
 if seconds<0. or seconds>=.72:return 0.
 return -lerpf(.042,.063,clampf(power,0.,1.))*sin(seconds*17.)*exp(-seconds*6.5)*(1.-smoothstep(.50,.72,seconds))

func _water_clamped(water: Vector3,offset: Vector3) -> Vector3:
 for multiplier in [1.,.68,.36,0.]:
  var point:=Vector2(water.x+offset.x*multiplier,water.z+offset.z*multiplier)
  if spot["kind"]=="lake" and point.distance_squared_to(Vector2(farmer.position.x,farmer.position.z))<1.68*1.68:continue
  if _shore(spot["kind"],point)<-.13:
   return Vector3(point.x,_water_height(spot["kind"],point)+offset.y,point.y)
 return water+Vector3.UP*offset.y

# Two short tests of the bait. They move the actual tackle but do not
# open a hook window or draw from the species/size RNG.
func testing_bait() -> bool:
 return stage==Stage.WAIT and elapsed>=.74 and elapsed<wait_time and wait_time-elapsed<=1.08

func nibble_strength() -> float:
 if not testing_bait():return 0.
 var until:=wait_time-elapsed
 var first:=maxf(0.,1.-absf(until-.92)/.16)
 var last:=maxf(0.,1.-absf(until-.34)/.19)
 return smoothstep(0.,1.,first)*.56+smoothstep(0.,1.,last)

func _burst_goal() -> float:
 if pull_direction==Vector2.ZERO:return .19*run_warning()
 var age:=maxf(0.,elapsed-_run_start)
 var force:=lerpf(.70,1.,fish_energy)*(.58 if countering else 1.)
 if king_fight and pull_direction.x!=0.:return force*(.84+.16*cos(age*9.))
 if _profile==Catalog.PROFILES["dart"]:return force*(.59+.39*pow(cos(age*8.),2.))
 if _profile==Catalog.PROFILES["dive"]:return force*lerpf(.60,1.,smoothstep(0.,.65,age))
 if _profile==Catalog.PROFILES["roll"]:return force*(.70+.25*sin(age*7.))
 return force*(.93-.17*smoothstep(.85,2.,age))

func _step_tension(delta: float) -> void:
 # A loaded spool takes a short moment to start winding. Letting go or
 # paying out breaks the drive immediately, even during a fast run.
 var winding:=holding and _release_cd<=1.08
 _reel_drive=move_toward(_reel_drive,1. if winding else 0.,delta*6.)
 var effort:=lerpf(.55,.86,_reel_drive) if winding else -.72
 var drag:=burst*(.17+_fight_power*.11)*(1.-minf(.70,_stability*.49))
 tension=clampf(tension+delta*(effort+drag),0.,1.)

func _step_easy_reel(delta: float) -> void:
 # The drag slips under a running fish. Grip is still required for every
 # centimetre: no unattended catches, free counter rewards or mid-pause gains.
 var bracing:Vector2=-pull_direction if holding and elapsed-_run_start>.30 else Vector2.ZERO
 _step_pull(delta,bracing,holding)
 burst=lerpf(burst,_burst_goal(),1.-exp(-delta*10.))
 _release_cd=maxf(0.,_release_cd-delta)
 var drive_goal:=1. if holding and _release_cd<=1.08 else 0.
 _reel_drive=move_toward(_reel_drive,drive_goal,delta*5.)
 var pressure:=.30+.24*_reel_drive+burst*(.14+.050*_fight_power)
 tension=lerpf(tension,clampf(pressure,.22,.84),1.-exp(-delta*5.))
 target=tension
 if holding and drive_goal>0.:
  var resilience:=clampf(_fight_power*.24+.70,.72,1.48)
  var effort:=_reel_drive*(1.-burst*(.47+.09*clampf(_fight_power-1.,0.,1.)))
  fish_energy=maxf(_energy_reserve(),fish_energy-delta*.31*effort/resilience)
  progress=clampf(progress+delta*_fight_rate*.88*effort,0.,REEL_LIMIT if fish_energy>ENERGY_GATE or needs_counter() else 1.)
 else:
  fish_energy=minf(1.,fish_energy+delta*.027)
  progress=maxf(0.,progress-delta*.018*burst)
 line_wear=move_toward(line_wear,0.,delta*.22)
 strain=lerpf(strain,burst*.36,1.-exp(-delta*8.))

func _load_rod(delta: float,load_goal: float,side_goal: float=0.) -> void:
 # Damped spring, substepped to keep the tip stable on long frames.
 var avatar: Node3D=farmer.avatar
 var count:=clampi(ceili(delta*120.),1,15)
 var dt:=minf(delta,.125)/count
 var load_now: float=avatar.rod_load
 var flex: float=avatar._rod_flex
 var side_axis: float=avatar.rod.global_basis.x.dot(game.world.camera.global_basis.x)
 var side: float=avatar.rod_side_load
 var stiffness:=485./flex
 for i in count:
  _rod_velocity+=((load_goal-load_now)*stiffness-_rod_velocity*29.)*dt
  load_now+=_rod_velocity*dt
  _tip_velocity+=((load_now-_tip_load)*710./flex-_tip_velocity*19.)*dt
  _tip_load+=_tip_velocity*dt
  _side_velocity+=((side_goal*side_axis-side)*370./flex-_side_velocity*24.)*dt
  side+=_side_velocity*dt
 avatar.rod_load=clampf(load_now,0.,1.)
 avatar.tip_recoil=clampf((_tip_load-load_now)*flex,-.23,.23)
 avatar.rod_side_load=clampf(side,-1.,1.)


func step(delta: float) -> void:
 if stage==Stage.PREP:
  if Farm.paused:
   if casting:ui._cancel_input()
   return
  _school_pulse(delta)
  if casting and game.get_window().has_focus():
   cast_power=minf(1.,cast_power+delta/CAST_RAMP)
   farmer.avatar.rod_aim=Vector3(spot["water"])-farmer.position
   farmer.avatar.rod_load=.16*cast_power
   farmer.avatar.animate(delta,Vector3.ZERO,false,"fish_cast",.20+.27*cast_power,game.world)
  else:
   casting=false
   if simple_mode:
    farmer.avatar.rod_aim=Vector3(spot["water"])-farmer.position
    farmer.avatar.rod_load=.025
    farmer.avatar.animate(delta,Vector3.ZERO,false,"fish_wait",.10,game.world)
   else:farmer.avatar.rod.hide()
  ui.update_cast_strength()
  return
 if stage in [Stage.IDLE,Stage.RESULT]:return
 if Farm.paused:
  _clear_mouse_brace()
  return
 if not game.get_window().has_focus():
  _clear_mouse_brace()
  _pointer_reel=false
  ui._reel_keys.clear()
  holding=false
  return
 _step_line(delta)

# Focus/paused guards stay in step(); the active line uses only the elapsed simulation time.
func _step_line(delta: float) -> void:
 cast_wake.step(delta)
 _step_drops(delta)
 elapsed+=delta
 var water: Vector3=spot["water"]
 var gesture:="fish_wait"
 var pose:=.08
 match stage:
  Stage.CAST:
   gesture="fish_cast"
   pose=lerpf(.12 if assisted_round else .20+.27*cast_power,1.,clampf(elapsed/1.03,0.,1.))
   # A landing must still carry downward speed at the waterline. Easing both
   # ends of the flight previously made the float hover before contact.
   var flight:=clampf((elapsed-.49)/.54,0.,1.)
   bobber.visible=elapsed>.49
   # After release the line can flex, but the float cannot follow a moving hand.
   if not _toss_released:
    _toss_origin=farmer.avatar.rod_tip.global_position
    _toss_released=flight>0.
   bobber.position=_toss_origin.lerp(water,flight)+Vector3.UP*(4.*flight*(1.-flight))*(.58+.74*cast_power)
   if elapsed>=1.03:_advance(Stage.WAIT)
  Stage.WAIT:
   nudge_feedback=maxf(0.,nudge_feedback-delta)
   var nibble:=nibble_strength()
   var offset:=Vector3(sin(elapsed*1.54)*.08,sin(elapsed*4.1)*.019+nudge_feedback*.16*sin(elapsed*22.),sin(elapsed*1.23)*.11)
   if method=="bottom":
    offset.y=-smoothstep(0.,1.12,elapsed)*.35
   elif method=="lure":
    offset.y-=.09*smoothstep(0.,.20,elapsed)+.043*nibble
    offset+=(-cast_origin+farmer.position).normalized()*nudge_feedback*.36
    _lure_body.rotation.x=sin(elapsed*4.)*.15+nudge_feedback*.65-.52*nibble
    _lure_body.rotation.y=sin(elapsed*5.)*.28
   else:
    var dip:=_float_entry_dip(elapsed,cast_power)
    offset.y+=dip-nibble*.054
    # Tiny tilt in the plane of travel; it returns exactly upright at rest.
    var incoming:=Vector2(water.x-farmer.position.x,water.z-farmer.position.z).normalized()
    var tilt:=-dip*3.8+nibble*.23
    _float_body.rotation=Vector3(tilt*incoming.y,0.,-tilt*incoming.x)
   var before:=bobber.position
   bobber.position=_water_clamped(water,offset)
   var at:=Vector2(bobber.position.x,bobber.position.z)
   var direction:=(at-Vector2(before.x,before.z))/maxf(.001,delta)
   cast_wake.skim(at,direction,minf(.09,-_shore(spot.kind,at)*.60),method=="float" and absf(bobber.position.y-(_water_height(spot.kind,at)-.006))<.065)
   _follow_bait(delta)
   _load_rod(delta,.28*nudge_feedback+nibble*(.46 if method=="bottom" else .19))
   if elapsed>=wait_time:_advance(Stage.BITE)
  Stage.BITE:
   var lunge:=smoothstep(0.,.39,elapsed)
   bobber.position=_water_clamped(water,hook_pull*lunge+Vector3(0.,-.13+sin(elapsed*18.)*.053,0.))
   if is_instance_valid(follower):
    var towards:=Vector3(hook_pull.x,0.,hook_pull.z).normalized()
    follower.position=follower.position.lerp(bobber.position-towards*length_cm*.005-Vector3.UP*.045,1.-exp(-delta*18.))
    follower.rotation.y=lerp_angle(follower.rotation.y,atan2(towards.x,towards.z),1.-exp(-delta*14.))
   farmer.avatar.reel_effort=.17+lunge*.25
   _load_rod(delta,.45+lunge*.37+.085*sin(elapsed*19.),.21*lunge)
   gesture="fish_bite"
   pose=.12+lunge*.19
   # The bite is visible in the float/line. No floating spray at submerged tackle.
   if hook_left()<=0.:
    stop("鱼脱钩了。看到感叹号时，马上左键提竿。")
    return
  Stage.FIGHT:
   if assisted_round:
    _step_easy_reel(delta)
   else:
    _step_pull(delta,_steering(),absf(target-tension)<window+.035)
    burst=lerpf(burst,_burst_goal(),1.-exp(-delta*13.))
    var struggling:=pull_direction!=Vector2.ZERO
    var missed:=struggling and not countering and elapsed>_pull_grace_until
    _release_cd=maxf(0.,_release_cd-delta)
    var rhythm: float=elapsed*_profile["tempo"]
    var gust:=sin(rhythm*(2.1+_fight_power*.62)+seed_phase)*.53+sin(rhythm*(4.4+_fight_power)+seed_phase)*.27+sin(rhythm*9.1)*.10
    var energy_factor:=lerpf(.62,1.,fish_energy)
    target=clampf(.48+gust*(.18+_fight_power*.095)*float(_profile["swing"])*energy_factor+burst*.11,.10,.91)
    _step_tension(delta)
    var matched:=absf(target-tension)<window
    var fatigue:=.26/lerpf(.85,1.6,clampf((_fight_power-.75)/1.7,0.,1.))
    var surge:=fatigue if matched and not missed else -.055 if tension<target-window else 0.
    if countering:surge+=.11
    fish_energy=clampf(fish_energy-delta*surge,_energy_reserve(),1.)
    _pump_cd=maxf(0.,_pump_cd-delta)
    pump_feedback=maxf(0.,pump_feedback-delta)
    if matched and target<.55 and not struggling:
     _pump_ready_time=minf(.90,_pump_ready_time+delta)
    else:_pump_ready_time=maxf(0.,_pump_ready_time-delta*1.7)
    var dangerous:=tension_danger()
    var wear: float=(.27+_fight_power*.16)*_profile["drag"] if dangerous else -.20
    if missed:wear+=.15+_fight_power*.08
    if countering and not dangerous:wear-=.10
    line_wear=clampf(line_wear+delta*wear*(1.-minf(.56,_stability*.31)),0.,1.)
    var gain:=_fight_rate*(.68 if burst>.50 else 1.) if matched else -(.021+_fight_power*.013)
    if matched:
     gain*=lerpf(.52,1.38,_reel_drive)
    if missed:gain=-.035-_fight_power*.018
    if countering:gain=_fight_rate*1.06 if matched else _fight_rate*.40
    progress=clampf(progress+delta*gain,0.,REEL_LIMIT if fish_energy>ENERGY_GATE or needs_counter() else 1.)
    strain=lerpf(strain,(.60 if dangerous else .16)*burst+.61*line_wear,1.-exp(-delta*11.))
   chase=lerpf(chase,progress*.65,1.-exp(-delta*4.))
   gesture="fish_reel"
   pose=maxf(lerpf(.22,.76,tension),smoothstep(.08,.66,pump_feedback)*.89)
   var old_position:=bobber.position
   var closing: Vector3=farmer.position-water
   closing.y=0.
   var line_anchor:=_water_clamped(water,closing*chase*.86)
   bobber.position=_run_position(line_anchor)
   var pulse:=sin(elapsed*23.)*(.022+.055*burst)*fish_energy
   var side_flex:=pull_direction.x*burst+pull_offset.x*.20
   _load_rod(delta,.11+tension*.64+burst*.28+pulse+run_warning()*.09,clampf(side_flex,-1.,1.))
   var focus_offset:=bobber.position-water
   focus_offset.y=0.
   game._camera_target=fight_focus+focus_offset*.17+Vector3.UP*(pump_feedback*.045)
   game._camera_dirty=true
   var change:=bobber.position-old_position
   var turn:=atan2(change.x,change.z)+sin(elapsed*14.)*(.16+burst*.48)
   if change.length_squared()>.000001:
    catch_model.rotation.y=lerp_angle(catch_model.rotation.y,turn,1.-exp(-delta*13.))
   catch_model.rotation.x=sin(elapsed*12.)*.20
   catch_model.rotation.z=sin(elapsed*18.)*burst*.42
   var lake: bool=spot["kind"]=="lake"
   var wave:=maxf(0.,sin(elapsed*(6.2+_fight_power)))
   var jump_power:=maxf(maxf(burst,pump_feedback),.20*fish_energy if _profile==Catalog.PROFILES["roll"] else 0.)
   var leap:=pow(wave,1.50 if lake else 2.15)*jump_power*(.84 if lake else .62)
   if is_diving():leap*=.47
   breach=leap
   var previous_fish:=catch_model.global_position
   catch_model.position=bobber.position+Vector3.UP*(leap-.084)
   catch_model.move(leap>.18,1.+burst*.87)
   if leap>.12:catch_model.rotation.x-=wave*.72
   _fish_reentry(previous_fish,catch_model.global_position,String(spot["kind"]),delta)
   _trail(catch_model.global_position,previous_fish,delta)
   var brace: Vector2=-pull_direction if countering else pull_direction*.44
   farmer.avatar.reel_brace=farmer.avatar.reel_brace.lerp(brace,1.-exp(-delta*10.))
   var lift:=.33 if countering else .23*jump_power
   farmer.avatar.reel_effort=lerpf(farmer.avatar.reel_effort,.24+tension*.36+lift,1.-exp(-delta*11.))
   if line_wear>=1.:
    stop("鱼线磨断了。松开左键减力，按 R 放线护线。")
    return
   if fight_left()<=0.:
    stop("鱼游远了。下次咬钩时按住左键收线。" if assisted_round else "鱼游远了。保持张力在绿带内，等提示出现按空格提竿。")
    return
   if progress>=1.:_advance(Stage.LAND)
  Stage.LAND:
   for drop in _splash:drop.hide()
   gesture="fish_land"
   strain=move_toward(strain,0.,delta*2.)
   _load_rod(delta,.15*(1.-smoothstep(0.,1.,elapsed)))
   pose=smoothstep(0.,.92,elapsed)
   var hand: Vector3=farmer.avatar.hands[0].global_position
   var t:=smoothstep(0.,1.04,elapsed)
   var palm:=hand+Vector3.DOWN*.090
   catch_model.position=cast_origin.lerp(palm,t)+Vector3.UP*sin(t*PI)*.46
   # The live skinned fish flexes at the tail, then settles crosswise in
   # the support hand. No constant whole-body rotation like a trophy spinner.
   var wriggle:=sin(18.*elapsed+seed_phase)*(1.-.80*t)
   catch_model.rotation=Vector3(-.53*sin(t*PI)+.12*wriggle,lerp_angle(_land_yaw,farmer.heading+PI*.50,t),-.12+.18*wriggle)
   bobber.position=catch_model.position+Vector3.UP*.21
   if elapsed>=1.14:
    catch_data=Creel.landed(fish,length_cm)
    if king_fight:catch_data["crown"]=true
    _advance(Stage.RESULT)
    _hide_tackle(true)
    ui.show_result(catch_data)
    return
 var aim: Vector3=(bobber.position if bobber.visible else water)-farmer.position
 if countering and stage==Stage.FIGHT:
  var body_side: Vector3=game.world.camera.global_basis.x
  aim-=body_side*pull_direction.x*.79
 farmer.avatar.rod_aim=farmer.avatar.rod_aim.lerp(aim,1.-exp(-delta*16.))
 # A pump or the first beat of an accepted line release uses the support
 # hand to brace; the rest of the cooldown is not an animation lockout.
 var winding:=gesture=="fish_reel" and stage==Stage.FIGHT and holding and pump_feedback<=0. and _release_cd<=1.08
 farmer.avatar.set_retrieve_input(delta,winding,tension)
 farmer.avatar.animate(delta,Vector3.ZERO,false,gesture,pose,game.world)
 _draw_line()
 if stage==Stage.WAIT or stage==Stage.BITE:ui.update_signal()
 ui.queue_redraw()

func _draw_line() -> void:
 line.clear_surfaces()
 if not bobber.visible:return
 var from: Vector3=farmer.avatar.rod_tip.global_position
 var to:=bobber.position
 if stage==Stage.FIGHT and is_instance_valid(catch_model):to=catch_model.global_position
 line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
 for guide in farmer.avatar.rod_guides:
  line.surface_add_vertex(guide.global_position)
 for index in 9:
  var t:=index/8.
  var slack:=.04 if stage==Stage.BITE else lerpf(.30,.008,sqrt(tension)) if stage==Stage.FIGHT else .12
  if stage==Stage.WAIT:slack-=nibble_strength()*.09
  if stage==Stage.FIGHT:
   slack+=.15*smoothstep(1.08,1.30,_release_cd)
   slack*=clampf(from.distance_to(to)*.28,.32,1.)
  line.surface_add_vertex(from.lerp(to,t)-Vector3.UP*sin(t*PI)*slack)
 line.surface_end()

func decide(keep: bool) -> bool:
 if stage!=Stage.RESULT:return false
 if catch_data.has("xp"):return true
 if not Creel.settle(catch_data,spot,keep,farmer.position+Vector3.UP*.90):
  ui.result_error()
  return false
 if is_instance_valid(catch_model):
  catch_model.queue_free()
  catch_model=null
 ui.show_disposition(keep,int(catch_data["xp"]))
 return true

func recast() -> void:
 if stage!=Stage.RESULT or not catch_data.has("xp"):return
 stop()
 start(_entry,true)

func stop(message: String="") -> void:
 if stage==Stage.IDLE:return
 if stage==Stage.RESULT and not decide(true):return
 _clear_mouse_brace()
 stage=Stage.IDLE;holding=false;_pointer_reel=false
 casting=false
 if first_person:
  first_person=false
  framing.set_angler(farmer.avatar,false)
  game.world.camera.near=view.near
 framing.restore()
 _hide_tackle()
 farmer.avatar.rod.hide()
 ui.hide_session()
 game.restore_frame(view)
 if message!="":game.hud.show_toast(message)

func _hide_tackle(show_catch: bool=false) -> void:
 line.clear_surfaces()
 bobber.hide();aim_ring.hide();preview_ring.hide();cast_wake.clear()
 for ring in school_rings:ring.hide()
 breach=0.
 _splash_age=1.
 _entry_age=1.
 for drop in _entry_drops:drop.hide()
 _let_go()
 _rod_velocity=0.
 _tip_velocity=0.
 _tip_load=0.
 _side_velocity=0.
 farmer.avatar.tip_recoil=0.
 farmer.avatar.rod_side_load=0.
 _fish_was_clear=false
 for drop in _splash:drop.hide()
 farmer.avatar.reel_brace=Vector2.ZERO
 farmer.avatar.reel_effort=0.
 farmer.avatar.rod_load=0.
 farmer.avatar.rod_aim=Vector3.ZERO
 if not show_catch:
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
