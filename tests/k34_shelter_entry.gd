extends SceneTree
## Regression on the original farm. Attach to either checkout with --test --save-dir=<fresh absolute folder>.
## K33 and K34 print the same path/clearance signature; exterior triangle changes are checked separately.
const L := preload("res://scripts/ranch_layout.gd")
const ZONES := {"rabbits":"rabbit", "cattle":"cow", "poultry":"chicken"}
var checks:=0
var errors:=0
var tracked:=PackedStringArray()
var distance_walked:=0.
var slots:=0
var game:Node3D
var farm:Node
var field:Node3D

func _initialize()->void:
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func verify(ok:bool,why:String)->bool:
 checks+=1
 if not ok:
  errors+=1
  push_error("K34_ENTRY "+why)
 return ok

func key(k:Key)->void:
 var ev:=InputEventKey.new()
 ev.keycode=k
 ev.pressed=true
 game._input(ev)

func mm_vec(p:Vector3)->String:
 return "%d,%d,%d"%[roundi(p.x*1000.),roundi(p.y*1000.),roundi(p.z*1000.)]

func entry(zone:String,tier:int)->void:
 var home:Vector2=L.SHELTERS[zone].position
 var depth:=float(L.SHELTERS[zone].depth)
 var species:String=ZONES[zone]
 var radius:=float(farm.CATALOG[species].radius)
 var start2:=home+Vector2(0,depth+1.0)
 var start3:Vector3=game.world.walk_position(start2)
 var shell:Node3D=game.world.shelter_nodes[zone]
 tracked.append("S:"+zone+":"+str(tier)+":"+mm_vec(shell.global_position))
 # Every named bed, not just the first. Poultry has eight (not the six slots in a barn).
 var count:=8 if zone=="poultry" else 6
 for i in count:
  var dest:Vector3=game.world.rain_shelters.target(species,i,radius)
  var route:Array[Vector3]=game.world.animal_route(species,start3,dest,radius)
  var label:="%s/%d/%d"%[zone,tier,i]
  verify(game.world.rain_shelters.covered(species,dest),"covered bed "+label)
  verify(game.world.animal_point_clear(species,Vector2(dest.x,dest.z),radius),"bed legal "+label)
  var reached:=not route.is_empty() and Vector2(route.back().x-dest.x,route.back().z-dest.z).length()<.012
  verify(reached,"rest route reaches bed "+label)
  tracked.append("B:"+label+":"+mm_vec(dest))
  for pt in route:tracked.append(mm_vec(pt))
  slots+=1
 # Sample the actual field controller collision oracle at both jambs and the centre.
 # Each direction is tested from outside the sampled point; capture the full bitset,
 # rather than asserting all openings pass (hen ramps have real closed side jambs).
 var bits:=""
 for side in 11:
  for k in 9:
   var at:=home+Vector2(float(L.SHELTERS[zone].width)*(side-5)*.11,depth+.56-.14*k)
   bits+=("1" if field._clear(at,at+Vector2(0,.20),field.floor_height(at)) else "0")
 tracked.append("C:"+bits)
 # A short actual W approach toward the doorway in eye view. Do not claim an adult
 # avatar fits all livestock shelters: compare legal stopping position to baseline.
 # Offset the cow approach from the occupied central spawn in an established save.
 if zone=="cattle":start2.x-=1.2
 field.position=Vector3(start2.x,field.floor_height(start2),start2.y)
 field.velocity=Vector2.ZERO
 field._follow_y=field.position.y
 field.avatar.reset_feet()
 game._camera_yaw=0.
 field.first_person.pitch=0.
 game._update_camera()
 for frame in 40:field.step(Vector2(0,1),1./60.)
 for frame in 10:field.step(Vector2.ZERO,1./60.)
 var stop:=Vector2(field.position.x,field.position.z)
 var meters:=stop.distance_to(start2)
 distance_walked+=meters
 verify(meters>.24 and field.first_person.active and not field.airborne,"first-person approach "+zone+" tier "+str(tier)+" d="+str(meters))
 verify(absf(game.world.camera.global_position.y-field.position.y-field.first_person.EYE_HEIGHT)<.005,"unmodified standing eye at "+zone)
 tracked.append("P:"+mm_vec(field.position))
 print("K34_APPROACH ",zone," tier=",tier," horizontal=",snappedf(meters,.001)," end=",mm_vec(field.position))

func run()->void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not farm.save_dir.is_absolute_path() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():quit(2);return
 print("K34_ENTRY_PID ",OS.get_process_id())
 preload("res://tests/established_farm.gd").prepare(farm)
 game=load("res://scenes/main.tscn").instantiate()
 root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 farm.set_process(false)
 game.set_process(false)
 field=game.field_control
 key(KEY_C)
 if not verify(field.first_person.active,"enter real field camera"):quit(3);return
 var levels:Dictionary=farm.construction.data().levels
 var coins:int=farm.coins
 var flock:Array=farm.animals.map(func(a):return a.id)
 for tier in 4:
  levels["coop"]=tier
  levels["barns"]=tier
  game.world.homestead.refresh()
  for zone:String in ZONES:entry(zone,tier)
 verify(farm.animals.map(func(a):return a.id)==flock and farm.coins==coins,"testing exterior/routing does not add residents or debit currency")
 var digest:=("\n".join(tracked)).sha256_text()
 # Strict replay is opt-in for the pinned K33 Godot 4.7.2 Windows baseline; normal
 # builds still verify all invariants and report their signature without cross-platform rounding assumptions.
 if OS.get_cmdline_user_args().has("--k34-strict-baseline"):
  verify(digest=="bbcd265b0b9370bf7818e4838c0e7e86da66560b1adda6bf664ee3f542c5678b","old and new routes / slots / collision masks / walk endpoints all match at 1 mm")
 print("K34_ENTRY_SIGNATURE ",digest," entries=",tracked.size()," slots=",slots," approach_m=",snappedf(distance_walked,.001))
 print("K34_ENTRY_RESULT ",checks-errors,"/",checks," PID ",OS.get_process_id())
 quit(int(errors>0))
