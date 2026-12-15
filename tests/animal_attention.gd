extends SceneTree

# Real animal rigs, controlled idle windows, no inputs or production save.
var checks:=0
var failures:=0
var farm: Node
var field: Node3D
var game: Node3D

func _initialize() -> void:
 call_deferred("_run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func _run() -> void:
 print("GAME_PID ",OS.get_process_id())
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2)
  return
 create_timer(116.).timeout.connect(func():quit(90))
 farm.new_farm(false)
 preload("res://tests/established_farm.gd").prepare(farm)
 for key in ["duck","chick","pig","rabbit","cat","dog","alpaca","milk_goat"]:
  farm.animals.append(farm.make_animal(key))
 farm.weather_mode="sun"
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 field=game.field_control
 var animals: Array=game.residents.get_children()
 check(animals.size()==11,"one animal per local rig")
 for a in animals:
  a.set_process(false)
  check(a.attention!=null and a.attention._head>=0,"head rig "+a.data.type)
 var a: Node3D=animals.front()
 # Keep the standard spawn timer and let normal simulation count it down.
 a.set_process(true)
 var pose=a.attention
 var original: Dictionary=a.data.duplicate(true)
 var seed_before: int=a._rng.state
 var body: Transform3D=a.visual.transform
 var destination: Vector3=a.target
 var initial_time: float=a.state_time
 var found:=false
 for i in 16:
  var angle: float=a.visual.rotation.y+(.4 if i%2==0 else -.4)*(1.+i*.18)
  field.position=a.position+Vector3(sin(angle),0.,cos(angle))*1.9
  var at:=Vector2(field.position.x,field.position.z)
  if pose._can_notice(field) and field._clear(at,Vector2(-60.,-50.)):
   found=true
   break
 check(found,"clear line to farmer")
 print("FIELD ",field.position," found=",found," initial=",initial_time)
 # First approach goes through the engine's actual SkeletonModifier3D callback.
 var peak:=0.
 var deadline:=Time.get_ticks_msec()+2200
 while Time.get_ticks_msec()<deadline:
  await process_frame
  peak=maxf(peak,pose._offset.length())
  if peak>.2:break
 check(pose.greeting and peak>.2,"approach turns a live head")
 print("FIRST PEAK ",peak," idle left=",a.state_time)
 check(a.state=="idle" and a.state_time>0. and a.state_time<initial_time,"normal idle window")
 a.set_process(false)
 var still: float=a.state_time
 var before: Vector3=pose._offset
 farm.paused=true
 await process_frame
 await process_frame
 check(pose._offset==before,"pause freezes the look")
 farm.paused=false
 for i in 240:pose._tick(.05)
 check(not pose.greeting and pose._offset.is_zero_approx(),"standing nearby does not loop")
 check(a.data==original and a._rng.state==seed_before and a.visual.transform==body and a.target==destination and a.state_time==still,"no simulation side effects")
 var here:=field.position
 var cattle: Rect2=field.pens["cattle"]
 field.position=Vector3(cattle.end.x+.50,a.position.y,a.position.z)
 check(not pose._can_notice(field),"closed pen side prevents greeting")
 field.position=a.position-Vector3.FORWARD*8.
 pose._tick(.1)
 field.position=here
 for i in 10:pose._tick(.1)
 check(pose.greeting,"leaving the radius rearms a later visit")
 farm.weather="rain"
 pose._tick(.05)
 check(not pose.greeting and pose._offset==Vector3.ZERO,"rain cancels an active look")
 farm.weather="sun"
 farm.minute=1300.
 check(not pose._relaxed(),"night before a bed is free")
 farm.minute=700.
 for state in ["feed_walk","water_walk","eat","drink","forage","rain_walk","rain_rest","sleep_walk","sleep","walk","fishing","digging"]:
  a.state=state
  check(not pose._relaxed(),state+" retains priority")
 a.state="idle"
 a.begin_field_action()
 check(not pose._relaxed(),"hands-on action")
 a.end_field_action(a.position)
 a.react()
 check(not pose._relaxed(),"pet reaction")
 var keep: Dictionary=a.data.duplicate(true)
 var fixed:=a.transform
 var before_target: Vector3=a.target
 field.avatar.farm_gesture("pet",a.global_position,a)
 pose._tick(.42)
 check(pose._offset.length()>.08 and not pose.greeting,"a field stroke gets a separate head response")
 check(a.data==keep and a.transform==fixed and a.target==before_target,"nuzzling cannot touch gameplay data or navigation")
 pose._tick(.57)
 check(pose._offset.is_zero_approx(),"the head settles after the stroke")
 pose.nuzzle(field.global_position)
 a.begin_field_action()
 pose._tick(.12)
 check(pose._touch_left==0. and pose._offset.is_zero_approx(),"being carried cancels the reaction")
 a.end_field_action(a.position)
 # Two alert companions facing the same visitor should not greet in unison.
 var partners:=animals.filter(func(node):return node.data.type in ["cat","dog"])
 field.position=Vector3(-.85,.12,-5.82)
 for friend in partners:
  friend.visual.rotation.y=0.
  friend.state_time=4.
  check(friend.attention._can_notice(field),"unobstructed companion "+friend.data.type)
 var simultaneous:=0
 for i in 72:
  var active:=0
  for friend in partners:
   friend.attention._tick(1./60.)
   active+=int(friend.attention.greeting)
  simultaneous=maxi(simultaneous,active)
 check(simultaneous==1,"only one companion turns")
 field.hide()
 for other in animals.slice(1):
  var quiet=other.attention
  other.state_time=4.
  quiet._next_look=0.
  quiet._cooldown=0.
  quiet._duration=0.
  quiet.greeting=false
  var peak_idle:=0.
  for frame in 180:
   quiet._tick(1./60.)
   peak_idle=maxf(peak_idle,quiet._offset.length())
  check(not quiet.greeting and peak_idle>.1 and quiet._offset.is_zero_approx(),"one ambient look settles: "+other.data.type)
 game.queue_free()
 await process_frame
 await process_frame
 print("ANIMAL ATTENTION checks=",checks," failures=",failures)
 quit(int(failures>0))
