extends SceneTree

# K24: physical float settle + air/water threshold. Isolated real fishing scene.
var total:=0
var passed:=0

func expect(ok: bool,label: String) -> void:
 total+=1
 if ok:passed+=1
 else:push_error("CONTACT_MOTION: "+label)

func _initialize() -> void:
 call_deferred("run")

func run() -> void:
 var farm: Node=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Pass --test --save-dir=<empty>.")
  quit(2)
  return
 var game: Node3D=load("res://scenes/main.tscn").instantiate()
 root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 var rod: Node3D=game.fishing
 var shore: Dictionary=rod.spots[0]
 var field: Node3D=game.field_control
 field.position=shore.stand;field.avatar.reset_feet()
 game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
 rod.start(shore);rod.select_method("float")
 rod.begin_charge();rod.cast_power=rod.target_power();rod.release_cast()
 expect(rod.stage==rod.Stage.CAST,"use actual cast path")
 rod._step_line(1.009)
 var high: float=rod.bobber.position.y
 rod._step_line(.014)
 var low: float=rod.bobber.position.y
 expect(rod.stage==rod.Stage.CAST and high-low>.020 and not rod.cast_wake.visible,"terminal approach descends before any contact")
 rod._step_line(.008)
 expect(rod.stage==rod.Stage.WAIT and rod.cast_wake.visible,"one landing at transition")
 expect(rod._entry_drops.size()==6 and rod._entry_at==rod.cast_wake.global_position,"tackle spray begins at the true impact")
 var rng_state: int=rod.rng.state
 rod._step_line(.075)
 expect(rod._entry_drops.any(func(drop):return drop.visible and drop.global_position.y>rod._entry_at.y),"tackle spray rises above water")
 var float_xz:=Vector2(rod.bobber.position.x,rod.bobber.position.z)
 var surface: float=rod._water_height(shore.kind,float_xz)
 expect(rod.bobber.position.y<surface-.012 and rod.bobber.position.y>surface-.065,"physical float dips just below waterline")
 expect(rod._float_body.rotation.length()>.05,"float pitches with entry")
 var resting_pose: Vector3=rod._float_body.rotation
 farm.paused=true;rod.step(.80);farm.paused=false
 expect(rod._float_body.rotation==resting_pose,"pause freezes float pitch")
 rod._step_line(.195)
 expect(rod._float_entry_dip(.27,.5)>0.,"small rebound after depression")
 rod._step_line(.47)
 expect(rod._float_body.rotation.is_zero_approx(),"stable upright pose after transient")
 expect(rod._entry_drops.all(func(drop):return not drop.visible),"entry droplets settle before next motion")
 # The rig anchor is 2.2–2.6 cm above authored water; at peak 1.9 cm idle heave
 # the white bulb must still enter it and the orange crown must stay readable.
 var bulb_floor: float=rod._float_body.position.y+.012-.045*.87
 expect(.026+.019+bulb_floor<0. and .022-.019+rod._float_body.position.y+.060>0.,"visual draft sits in water; upper crown stays exposed")
 expect(rod._float_entry_dip(.72,1.)==0. and rod._float_entry_dip(3.,1.)==0.,"no looping after settle")
 # Authored bends travel downhill, not toward a global axis.
 for i in [48,96,140]:
  var rows: Array=rod.Stream.data()["samples"]
  var a: Dictionary=rows[i]
  var b: Dictionary=rows[i+1]
  var at:=Vector2(a.x,a.z)
  var downstream:=at.direction_to(Vector2(b.x,b.z))
  var current: Vector2=rod._creek_contact_flow(at)
  expect(downstream.dot(current.normalized())>.98 and is_equal_approx(current.length(),.065),"flow follows local authored tangent %d"%i)
 rod.cast_wake.clear()
 var landed: Vector3=rod.cast_origin
 var pt:=Vector2(landed.x,landed.z)
 var waterline: float=rod._water_height(shore.kind,pt)-.006
 var at:=Vector3(pt.x,waterline,pt.y)
 rod._fish_reentry(at+Vector3.DOWN*.18,at+Vector3.DOWN*.07,shore.kind)
 expect(rod._splash.is_empty() and not rod.cast_wake.visible,"no splash for wholly submerged fish")
 rod._fish_reentry(at+Vector3.UP*.014,at+Vector3.DOWN*.008,shore.kind)
 expect(rod._splash.is_empty() and not rod.cast_wake.visible,"tiny surface jitter does not arm an impact")
 rod._fish_reentry(at,at+Vector3.UP*.10,shore.kind)
 expect(rod._fish_was_clear and not rod.cast_wake.visible,"rising above surface alone does not count as re-entry")
 var drift:=Vector3(.018,0.,.024)
 rod._fish_reentry(at+Vector3.UP*.10,at+drift+Vector3.DOWN*.08,shore.kind)
 expect(rod.cast_wake.visible and not rod._fish_was_clear and rod._splash.size()==5,"one bounded physical splash on return")
 var hit: Vector3=rod.cast_wake.position
 expect(Vector2(hit.x,hit.z).distance_to(pt)>0. and Vector2(hit.x,hit.z).distance_to(pt)<drift.length(),"interpolate true water-plane crossing")
 rod._step_drops(.06)
 expect(rod._splash.all(func(drop):return drop.visible and drop.global_position.y>rod._splash_at.y),"drops rise from crossing")
 var stamp: float=rod._splash_age
 var old_origin: Vector3=rod._splash_at
 rod._fish_reentry(at+Vector3.DOWN*.08,at+Vector3.DOWN*.16,shore.kind)
 expect(is_equal_approx(stamp,rod._splash_age) and old_origin==rod._splash_at,"no respawn while still underwater")
 rod._step_drops(.60)
 expect(rod._splash.all(func(drop):return not drop.visible),"all ballistic droplets expire")
 expect(rng_state==rod.rng.state,"cosmetics do not draw fishing randomness")
 rod.stop()
 expect(not rod.cast_wake.visible and rod._splash.all(func(drop):return not drop.visible),"stop cleans residual effects")
 print("K24_CONTACT_MOTION ",passed,"/",total," PID ",OS.get_process_id())
 quit(0 if passed==total else 1)
