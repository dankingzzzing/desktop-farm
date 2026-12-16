extends SceneTree

# --headless --script res://tests/aquatic_sampling.gd -- --test --save-dir=<new-empty-dir>
# Omit --headless to validate GPU-backed MultiMesh buffers too. Timings are
# descriptive CPU samples, never an FPS assertion or a platform-specific gate.
const Stream=preload("res://scripts/valley_stream.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
var world: Node3D
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 checks+=1
 if ok:return
 failures+=1
 if failures<=5:push_error("AQUATIC "+label)

func verify_school(school: RefCounted,expected: int) -> void:
 var slots:=0
 for species in school.species_schools:slots+=species.multimesh.instance_count
 check(slots==expected and school.fish.size()==expected,"one draw slot for each fish")
 for i in school.fish.size():
  var fish: Dictionary=school.fish[i]
  var p: Vector2=fish.p
  var row:=Stream.sample(p)
  var pond:=Layout.pond_distance(p)
  var bed: float=world.height_at(p.x,p.y)
  check(world.height_at(p.x,p.y,row,pond)==bed,"shared terrain sample")
  var surface:=row.y if school.river else Layout.POND_WATER_Y
  var shore:=row.x if school.river else pond
  for margin in [.2,.34,.4]:
   check(school._clear(p,margin)==(shore< -margin and surface-bed>.35),"shore and depth both constrain motion")
  if DisplayServer.get_name()=="headless":continue
  var mm: MultiMesh=school.species_schools[i%3].multimesh
  var slot:=floori(i/3.)
  var instance:=mm.get_instance_transform(slot)
  var paint:=mm.get_instance_custom_data(slot)
  check(instance.origin.is_equal_approx(Vector3(p.x,fish.y,p.y)),"species slot follows fish")
  check(is_equal_approx(paint.r,i*.137) and is_equal_approx(paint.b,(i%3)/2.),"tail phase and species")
  var hidden: bool=school.river and not world.background_land.visible and (p.x< -16.5 or p.y< -13.2)
  check(is_equal_approx(instance.basis.x.length(),0. if hidden else fish.scale),"desktop visibility")

func run() -> void:
 var farm:=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(x):return x.begins_with("--save-dir=") and x.length()>11) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Requires --test and an empty --save-dir")
  quit(2)
  return
 print("AQUATIC_PID ",OS.get_process_id())
 seed(529075)
 world=load("res://scripts/world_builder.gd").new()
 root.add_child(world)
 await world.build(false)
 var pond=world.pond_school
 var river=world.details.stream_school
 var turtles=world.details.turtles
 # Same-engine diagnostics for comparisons across revisions, not golden hashes.
 var heights:=PackedFloat64Array()
 for z in range(-320,100):
  for x in range(-270,-60):
   heights.append(world.height_at(.1*x,.1*z))
 var time:=0.
 var elapsed:Array[int]=[]
 var fish_hash:=0
 var turtle_hash:=0
 for i in 2500:
  time+=[.01,.016,.0333,.04,.01][i%5]
  if i==880:world.background_land.visible=false
  if i==1150:world.background_land.visible=true
  if i==1500:farm.weather="rain"
  if i==2000:farm.weather="sun"
  var start:=Time.get_ticks_usec()
  river.advance_to(time)
  pond.advance_to(time)
  turtles.advance_to(time)
  var cost:=Time.get_ticks_usec()-start
  if i>=100:elapsed.append(cost)
  fish_hash=hash([fish_hash,river.fish,pond.fish])
  for a in turtles.animals:
   turtle_hash=hash([turtle_hash,a.p,a.heading,a.path,a.state,a.node.transform])
  if i%100==0:
   verify_school(river,18)
   verify_school(pond,6)
 check(turtles.bask_visits>0 and turtles.swim_visits>0,"turtles bask and return")
 for fish in river.fish+pond.fish:
  check(fish.travel>0. and fish.goals>1,"fish move and choose new goals")
 elapsed.sort()
 var n:=elapsed.size()
 print("AQUATIC_SIGNATURE terrain/trajectories/turtles ",hash(Array(heights))," ",fish_hash," ",turtle_hash)
 print("AQUATIC_CPU n=",n," median/p95/p99 us ",elapsed[floori(.5*n)]," ",elapsed[floori(.95*n)]," ",elapsed[floori(.99*n)])
 print("AQUATIC_RESULT ",checks-failures,"/",checks)
 quit(int(failures>0))
