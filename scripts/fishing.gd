extends Node3D

const Wilds=preload("res://scripts/wilds_terrain.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
const Gear=preload("res://scripts/fishing_progress.gd")
const Catalog=preload("res://scripts/fish_catalog.gd")
const Creel=preload("res://scripts/fishing_creel.gd")
const FishModel=preload("res://scripts/fishing_fish_model.gd")
const Lure=preload("res://assets/fishing/lure_cc0.glb")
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
var bobber: Node3D
var _float_body: Node3D
var _sinker: Node3D
var _lure_body: Node3D
var _lure_finish: StandardMaterial3D
var aim_ring: MeshInstance3D
var school_rings: Array[MeshInstance3D]=[]
var school_time:=0.
var school_id:=""
var school_center:=Vector3.ZERO
var school_hit:=false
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
var _splash_age:=1.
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
  lure.scale=Vector3.ONE*(.23/maxf(.01,bounds.size.z))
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
func _fish_reentry(before: Vector3,after: Vector3,kind: String) -> void:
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
 _tackle_contact(_splash_at,.82,true)
 if _splash.is_empty():
  for i in 5:
   var bead:=_sphere(self,Vector3.ZERO,.011,Color("91b9ba"))
   bead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   bead.hide()
   _splash.append(bead)

func _step_drops(seconds: float) -> void:
 if _splash_age>=.34:return
 _splash_age+=maxf(0.,seconds)
 for i in _splash.size():
  var drop:=_splash[i]
  var t:=_splash_age-.009*float(i%3)
  var vy:=.78+.10*float((i*3)%5)
  var h:=vy*t-4.9*t*t
  drop.visible=t>0. and h>.003
  if not drop.visible:continue
  var lateral:=_splash_tangent.rotated(float(i-2)*.91)*(.22+.095*float((i*2)%5))
  drop.global_position=_splash_at+Vector3(lateral.x*t,h,lateral.y*t)
  var width:=clampf(h/.035,.32,1.)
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
 var deck:=Vector2(-12.20,9.24)
 var pond:=Vector2(-11.95,6.88)
 if farmer._clear(deck,deck+Vector2(.12,0)):
  spots.append({"stand":game.world.ground_position(deck),"water":Vector3(pond.x,Layout.POND_WATER_Y+.022,pond.y),"kind":"pond","id":"pond"})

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

func start(entry: Dictionary,repeat_cast: bool=false,repeat_view: bool=false) -> void:
 if stage!=Stage.IDLE or entry.is_empty() or Farm.paused:return
 _entry=entry
 casting=false
 cast_power=0.
 cast_points=_points(entry)
 if cast_points.is_empty():
  game.hud.show_toast("这附近没有落点，往水边再走一些。")
  return
 # Release free look before drawing the tackle UI. It needs a real pointer;
 # unlike walking, the rod camera never captures the mouse, including recasts.
 var eye_view: bool=farmer.first_person.active or (repeat_cast and repeat_view)
 if farmer.first_person.active:farmer.first_person.leave()
 game.hud.close_modals()
 game.hud.toast.hide()
 farmer.resource_work.cancel()
 farmer.velocity=Vector2.ZERO
 farmer.avatar.reset_feet()
 view={"size":game._camera_size,"pitch":game._camera_pitch,"yaw":game._camera_yaw,"near":game.world.camera.near}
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
 ui.show_session()
 select_point(spot)
 if eye_view:toggle_view()

func toggle_view() -> void:
 if stage in [Stage.IDLE,Stage.RESULT]:return
 _clear_mouse_brace()
 first_person=not first_person
 framing.set_angler(farmer.avatar,first_person)
 ui.view_button.text="C · 全景" if first_person else "C · 第一人称"
 if not first_person:
  game.world.camera.near=view.near
  game._update_camera()
 update_framing()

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
  "pond":offsets={"shore":[-heading*.94,-heading*.48],"open":[Vector2.ZERO],"deep":[heading*1.44,heading*.86,side*1.41]}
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
 return distance<=float(Gear.rod()["reach"])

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
 aim_ring.show()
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
 var best:=-1
 # Hold the same patch through a session. Reopening cannot reroll the shoal.
 for point in cast_points:
  if Creel.available(point)<=0:continue
  var score:=posmod(hash(str(point.id))+Farm.day*7919+int(Farm.minute/240.)*179+Farm.market_seed,997)
  if score>best:
   school_id=point.id
   school_center=point.water
   best=score

func _school_pulse(delta: float) -> void:
 if school_id=="":return
 school_time=fposmod(school_time+delta,2.4)
 for i in school_rings.size():
  var ring:=school_rings[i]
  var t:=fposmod(school_time/2.4+float(i)/3.,1.)
  var angle:=i*2.4+school_time*TAU/2.4
  ring.position=school_center+Vector3(.118*cos(angle),.024+.002*i,.095*sin(angle))
  ring.scale=Vector3.ONE*(.21+1.38*t)
  ring.material_override.albedo_color=Color(.69,1.,.93,.76*sin(PI*t))
  ring.show()

func _catch_table(point: Dictionary,precision: float) -> Dictionary:
 var table:=Catalog.weights(point.kind,point.zone,method,bait_choice,Farm.is_night(),Farm.weather=="rain")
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
 return clampf(.48/(float(Gear.rod()["reach"])-MIN_CAST_RANGE),.065,.13)

func begin_charge() -> void:
 if stage!=Stage.PREP or casting or Farm.paused or not can_reach(spot) or Creel.available(spot)<1:return
 ui.update_forecast()
 casting=true
 cast_power=0.
 farmer.avatar.configure_rod(Gear.rod())

func release_cast() -> void:
 if not casting:return
 casting=false
 if stage!=Stage.PREP or Farm.paused:return
 var water: Vector3=spot["water"]
 var aimed:=Vector2(water.x,water.z)
 var feet:=Vector2(farmer.position.x,farmer.position.z)
 var direction:=feet.direction_to(aimed)
 var distance:=lerpf(MIN_CAST_RANGE,float(Gear.rod()["reach"]),cast_power)
 var landed:=feet+direction*distance
 var kind: String=spot["kind"]
 if kind=="lake" and distance<1.68:
  ui.update_tackle("落点太近，蓄力让鱼线越过船头。")
  return
 if _shore(kind,landed)>=-.13:
  ui.update_tackle("线落在岸上，松手前让力度接近绿区。")
  return
 var nearest: Dictionary=spot
 var miss:=landed.distance_to(aimed)
 var separation:=miss
 for candidate in cast_points:
  var point: Vector3=candidate["water"]
  var gap:=landed.distance_to(Vector2(point.x,point.z))
  if gap+.16<separation:
   nearest=candidate
   separation=gap
 if Creel.available(nearest)<1:
  ui.update_tackle("这个落点今天已钓空。换个位置或力度。")
  return
 cast_accuracy=1.-smoothstep(.19,.86,miss)
 var destination:=nearest.duplicate()
 destination["water"]=Vector3(landed.x,_water_height(kind,landed),landed.y)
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
 var lake: bool=spot["kind"]=="lake"
 tension=.43;target=.45;progress=0.;fish_energy=1.;holding=false
 line_wear=0.;burst=0.;_release_cd=0.
 strain=0.;chase=0.;hook_pull=Vector3.ZERO
 bait_nudged=false
 nudge_feedback=0.
 pump_feedback=0.
 _pump_ready_time=0.
 _pump_cd=0.
 _jig_ready=.85
 var skill:=Gear.level()
 var equipment:=Gear.rod()
 var technique: Dictionary=Gear.METHODS[method]
 var specialised: bool=equipment["favours"]==method
 farmer.avatar.configure_rod(equipment)
 fish=Catalog.draw_species(rng,table)
 var spec: Dictionary=Catalog.SPECIES[fish]
 _profile=Catalog.PROFILES[spec["fight"]]
 var size_roll:=rng.randf()
 size_roll=lerpf(size_roll,sqrt(size_roll),float(technique["size"])*2.2+(.22 if _bait=="mash" else 0.))
 length_cm=snappedf(lerpf(spec["length"].x,spec["length"].y,size_roll),.1)
 seed_phase=rng.randf()*TAU
 var size_factor:=Catalog.size_ratio(fish,length_cm)
 _fight_power=float(spec["force"])+size_factor*.34+(.16 if lake else 0.)
 _stability=float(equipment["drag"])+.08*(skill-1)
 if _bait in ["clear","focus"]:_stability+=.25
 window=clampf(WINDOW-(.012 if lake else 0.)-.038*maxf(0.,_fight_power-1.)+float(equipment["window"])+float(technique["window"])+(.013 if specialised else 0.)+(.020 if _bait=="focus" else 0.),.10,.29)
 _fight_rate=clampf((.288 if lake else .34)/(_fight_power*.49+.63)+.007*(skill-1),.149,.33)
 _hook_seconds=float(technique["hook"])+(.20 if specialised else 0.)
 wait_time=rng.randf_range(2.6,5.5)*float(technique["wait"])*float(Gear.BAITS[_bait]["wait"])*(1.-cast_accuracy*.17)
 if specialised and method=="lure":wait_time*=.84
 if school_hit:wait_time*=.72
 _advance(Stage.CAST)

func _advance(next: Stage) -> void:
 var arrived:=stage==Stage.CAST and next==Stage.WAIT
 _clear_mouse_brace()
 stage=next;elapsed=0.
 ui.show_stage(next)
 if next==Stage.BITE:
  var water: Vector3=spot["water"]
  var out:=water-farmer.position
  out.y=0.
  hook_pull=out.normalized()*.74+game.world.camera.global_basis.x*.29
  # The rod/audio/UI still signal every bite. Only submerging tackle already
  # near the surface can disturb it; a bottom rig does not mark a hidden fish.
  if method!="bottom":_tackle_contact(bobber.global_position,.70,true)
  bobber.position.y=water.y-.09
  if spot["kind"]!="lake":_bank_camera(.55,.40,5.04,19.)
  if not Farm.muted:_hook_audio.play()
 if next==Stage.WAIT:
  cast_origin=bobber.position
  if arrived:_tackle_contact(bobber.global_position,1.)
  if spot["kind"]=="lake":_lake_camera(.51,maxf(5.75,farmer.position.distance_to(spot["water"])*.85+2.))
  else:_bank_camera(.53,.40,5.12,24.)
 if next==Stage.FIGHT:
  _fish_was_clear=false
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
  catch_model.move(true,1.24)
  cast_origin=catch_model.position
  if not Farm.muted:_hook_audio.play()

func _show_hooked_fish() -> void:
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
 if method=="lure":
  if elapsed<_jig_ready:return
  _jig_ready=elapsed+1.15
  wait_time=maxf(elapsed+.40,wait_time-(.76 if Gear.rod()["favours"]=="lure" else .59))
 else:
  if bait_nudged:return
  wait_time=maxf(elapsed+.48,wait_time-1.23)
 bait_nudged=true
 _tackle_contact(bobber.global_position,.40,true)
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
 fish_energy=maxf(0.,fish_energy-.079)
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
  _clear_mouse_brace()
  _can_struggle=false
  _interrupted_for=0.
  _counter_for=0.
  var choices: Array=_profile["directions"]
  var direction: int=choices[rng.randi_range(0,choices.size()-1)]
  if direction==_previous_pull:direction=choices[rng.randi_range(0,choices.size()-1)]
  _previous_pull=direction
  pull_direction=DIRECTIONS[direction]
  _pull_grace_until=elapsed+lerpf(1.10,.78,difficulty)+minf(_stability*.12,.18)
  _pull_until=elapsed+lerpf(2.7,2.1,difficulty)
  _next_pull=_pull_until+1.3
 if pull_direction!=Vector2.ZERO and (elapsed>=_pull_until or _counter_for>=COUNTER_TIME):
  _clear_mouse_brace()
  pull_direction=Vector2.ZERO
 countering=pull_direction!=Vector2.ZERO and steering==-pull_direction
 _counter_for=_counter_for+delta if countering else 0.
 var desired:=Vector2.ZERO if countering else pull_direction*(.47+_fight_power*.31)
 pull_offset=pull_offset.lerp(desired,1.-exp(-delta*(6.8 if countering else 4.3)))

func _run_position(water: Vector3) -> Vector3:
 var run:=sin(elapsed*(1.72+_fight_power*.23)*float(_profile["tempo"])+seed_phase)
 var distance: float=(.21+_fight_power*.20+burst*.62)*_profile["run"]
 var heading:=Vector3(water.x-farmer.position.x,0.,water.z-farmer.position.z).normalized()
 var sideways:=Vector3(-heading.z,0.,heading.x)
 var offset:=heading*run*distance+sideways*(sin(elapsed*2.9)*minf(.42,distance*.48))
 offset.y=-.085+sin(elapsed*(8.+_fight_power*2.))*lerpf(.037,.105,burst)
 if _profile==Catalog.PROFILES["dive"]:offset.y-=burst*.125
 var camera_basis: Basis=game.world.camera.global_transform.basis
 var right:=Vector3(camera_basis.x.x,0.,camera_basis.x.z).normalized()
 var up:=Vector3(camera_basis.y.x,0.,camera_basis.y.z).normalized()
 offset+=right*pull_offset.x-up*pull_offset.y
 return _water_clamped(water,offset)

func _shore(kind: String,point: Vector2) -> float:
 match kind:
  "lake":return Wilds.signed_shore(point)
  "pond":return Layout.pond_distance(point)
  _:return Stream.sample(point).x

func _water_height(kind: String,point: Vector2) -> float:
 match kind:
  "lake":return Wilds.level(point)+.025
  "pond":return Layout.POND_WATER_Y+.022
  _:return Stream.sample(point).y+.026

# A one-shot contact, never a per-frame ring. Samples the actual landing / tug
# in world space and only affects that body's existing water material.
func _tackle_contact(source: Vector3,strength: float,surface_only: bool=false) -> void:
 var kind:=String(spot["kind"])
 var at:=Vector2(source.x,source.z)
 var waterline:=_water_height(kind,at)-.006
 if surface_only and absf(source.y-waterline)>.065:return
 var inside:=-_shore(kind,at)
 if inside<=0.:return
 var flow:=_creek_contact_flow(at) if kind=="creek" else Vector2.ZERO
 cast_wake.bind_surface(game.world.lake_water_material if kind=="lake" else game.world.water_material)
 cast_wake.touch(Vector3(at.x,waterline,at.y),inside,Vector2.ZERO,flow,strength)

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

func step(delta: float) -> void:
 if stage==Stage.PREP:
  _school_pulse(delta)
  if casting and game.get_window().has_focus():
   cast_power=minf(1.,cast_power+delta/CAST_RAMP)
   farmer.avatar.rod_aim=Vector3(spot["water"])-farmer.position
   farmer.avatar.rod_load=.16*cast_power
   farmer.avatar.animate(delta,Vector3.ZERO,false,"fish_cast",.20+.27*cast_power,game.world)
  else:
   casting=false
   farmer.avatar.rod.hide()
  ui.update_cast_strength()
  return
 if stage in [Stage.IDLE,Stage.RESULT]:return
 if Farm.paused:
  _clear_mouse_brace()
  return
 if not game.get_window().has_focus():
  _clear_mouse_brace()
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
   pose=lerpf(.20+.27*cast_power,1.,clampf(elapsed/1.03,0.,1.))
   # A landing must still carry downward speed at the waterline. Easing both
   # ends of the flight previously made the float hover before contact.
   var flight:=clampf((elapsed-.49)/.54,0.,1.)
   bobber.visible=elapsed>.49
   bobber.position=farmer.avatar.rod_tip.global_position.lerp(water,flight)+Vector3.UP*(4.*flight*(1.-flight))*(.58+.74*cast_power)
   if elapsed>=1.03:_advance(Stage.WAIT)
  Stage.WAIT:
   nudge_feedback=maxf(0.,nudge_feedback-delta)
   var nibble:=smoothstep(wait_time-.43,wait_time,elapsed)*sin(elapsed*31.)
   var offset:=Vector3(sin(elapsed*1.54)*.08,sin(elapsed*4.1)*.019+nudge_feedback*.16*sin(elapsed*22.),sin(elapsed*1.23)*.11)
   if method=="bottom":
    offset.y=-smoothstep(0.,1.12,elapsed)*.35
   elif method=="lure":
    offset.y-=.09*smoothstep(0.,.20,elapsed)
    offset+=(-cast_origin+farmer.position).normalized()*nudge_feedback*.36
    _lure_body.rotation.x=sin(elapsed*4.)*.15+nudge_feedback*.65
    _lure_body.rotation.y=sin(elapsed*5.)*.28
   else:
    var dip:=_float_entry_dip(elapsed,cast_power)
    offset.y+=dip-nibble*.049
    # Tiny tilt in the plane of travel; it returns exactly upright at rest.
    var incoming:=Vector2(water.x-farmer.position.x,water.z-farmer.position.z).normalized()
    _float_body.rotation=Vector3(-dip*incoming.y*3.8,0.,dip*incoming.x*3.8)
   bobber.position=_water_clamped(water,offset)
   farmer.avatar.rod_load=.28*nudge_feedback+absf(nibble)*(.34 if method=="bottom" else .13)
   if elapsed>=wait_time:_advance(Stage.BITE)
  Stage.BITE:
   var lunge:=smoothstep(0.,.39,elapsed)
   bobber.position=_water_clamped(water,hook_pull*lunge+Vector3(0.,-.13+sin(elapsed*18.)*.053,0.))
   farmer.avatar.reel_effort=.17+lunge*.25
   farmer.avatar.rod_load=lerpf(farmer.avatar.rod_load,.45+lunge*.44,1.-exp(-delta*15.))
   gesture="fish_bite"
   pose=.12+lunge*.19
   # The bite is visible in the float/line. No floating spray at submerged tackle.
   if hook_left()<=0.:
    stop("鱼脱钩了。看到感叹号时，马上左键提竿。")
    return
  Stage.FIGHT:
   _step_pull(delta,_steering(),absf(target-tension)<window+.035)
   burst=move_toward(burst,.79 if pull_direction!=Vector2.ZERO else 0.,delta*4.2)
   var struggling:=pull_direction!=Vector2.ZERO
   var missed:=struggling and not countering and elapsed>_pull_grace_until
   if struggling:burst=maxf(burst,.70)
   _release_cd=maxf(0.,_release_cd-delta)
   var rhythm: float=elapsed*_profile["tempo"]
   var gust:=sin(rhythm*(2.1+_fight_power*.62)+seed_phase)*.53+sin(rhythm*(4.4+_fight_power)+seed_phase)*.27+sin(rhythm*9.1)*.10
   var energy_factor:=lerpf(.62,1.,fish_energy)
   target=clampf(.48+gust*(.18+_fight_power*.095)*float(_profile["swing"])*energy_factor+burst*.11,.10,.91)
   var pull:=.80 if holding else -.72
   tension=clampf(tension+delta*(pull+burst*(.17+_fight_power*.11)*(1.-minf(.70,_stability*.49))),0.,1.)
   var matched:=absf(target-tension)<window
   var fatigue:=.26/lerpf(.85,1.6,clampf((_fight_power-.75)/1.7,0.,1.))
   var surge:=fatigue if matched and not missed else -.055 if tension<target-window else 0.
   if countering:surge+=.11
   fish_energy=clampf(fish_energy-delta*surge,0.,1.)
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
   if missed:gain=-.035-_fight_power*.018
   if countering:gain=_fight_rate*1.06 if matched else _fight_rate*.40
   progress=clampf(progress+delta*gain,0.,REEL_LIMIT if fish_energy>ENERGY_GATE else 1.)
   strain=lerpf(strain,(.60 if dangerous else .16)*burst+.61*line_wear,1.-exp(-delta*11.))
   chase=lerpf(chase,progress*.65,1.-exp(-delta*4.))
   gesture="fish_reel"
   pose=maxf(lerpf(.22,.76,tension),smoothstep(.08,.66,pump_feedback)*.89)
   var old_position:=bobber.position
   var closing: Vector3=farmer.position-water
   closing.y=0.
   var line_anchor:=_water_clamped(water,closing*chase*.86)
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
   var jump_power:=maxf(maxf(burst,pump_feedback),.20*fish_energy if _profile==Catalog.PROFILES["roll"] else 0.)
   var leap:=pow(wave,1.50 if lake else 2.15)*jump_power*(.84 if lake else .62)
   if _profile==Catalog.PROFILES["dive"]:leap*=.47
   breach=leap
   var previous_fish:=catch_model.global_position
   catch_model.position=bobber.position+Vector3.UP*(leap-.084)
   catch_model.move(leap>.18,1.+burst*.87)
   if leap>.12:catch_model.rotation.x-=wave*.72
   _fish_reentry(previous_fish,catch_model.global_position,String(spot["kind"]))
   var brace: Vector2=-pull_direction if countering else pull_direction*.44
   farmer.avatar.reel_brace=farmer.avatar.reel_brace.lerp(brace,1.-exp(-delta*10.))
   var lift:=.33 if countering else .23*jump_power
   farmer.avatar.reel_effort=lerpf(farmer.avatar.reel_effort,.24+tension*.36+lift,1.-exp(-delta*11.))
   if line_wear>=1.:
    stop("鱼线磨断了。松开左键减力，按 R 放线护线。")
    return
   if fight_left()<=0.:
    stop("鱼游远了。保持张力在绿带内，等提示出现按空格提竿。")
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
   if elapsed>=1.14:
    catch_data=Creel.landed(fish,length_cm)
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
 line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
 for guide in farmer.avatar.rod_guides:
  line.surface_add_vertex(guide.global_position)
 for index in 9:
  var t:=index/8.
  var slack:=.04 if stage==Stage.BITE else lerpf(.21,.012,tension) if stage==Stage.FIGHT else .12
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
 var eye_view:=first_person
 stop()
 start(_entry,true,eye_view)

func stop(message: String="") -> void:
 if stage==Stage.IDLE:return
 if stage==Stage.RESULT and not decide(true):return
 _clear_mouse_brace()
 stage=Stage.IDLE;holding=false
 casting=false
 if first_person:
  first_person=false
  framing.set_angler(farmer.avatar,false)
  game.world.camera.near=view.near
 framing.restore()
 _hide_tackle()
 farmer.avatar.rod.hide()
 ui.hide_session()
 game._camera_target=farmer.position+Vector3.UP*.52
 game._camera_size=view["size"];game._camera_pitch=view["pitch"];game._camera_yaw=view["yaw"]
 game._update_camera()
 if message!="":game.hud.show_toast(message)

func _hide_tackle(show_catch: bool=false) -> void:
 line.clear_surfaces()
 bobber.hide();aim_ring.hide();cast_wake.clear()
 for ring in school_rings:ring.hide()
 breach=0.
 _splash_age=1.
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
