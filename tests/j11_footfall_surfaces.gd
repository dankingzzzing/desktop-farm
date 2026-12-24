extends SceneTree

## J11 regression: durable yard material IDs must always have a safe playback sample.
const Yard=preload("res://scripts/farm_yard.gd")
const DT:=1./60.
const NO_SITE:=Vector2i(999,999)
const EXISTING_FAMILY:={"stone":"stone","bluestone":"stone","cobble":"stone","brick":"brick","timber":"timber"}
var farm:Node
var game:Node3D
var field:Node3D
var sounds:RefCounted
var checks:=0
var errors:=0

func _initialize()->void:
 print("J11_FOOTFALL_PID ",OS.get_process_id())
 create_timer(100.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  errors+=1
  push_error(label)
 print("J11_FOOTFALL_CHECK ",ok," ",label)

func press(code:Key)->void:
 var ev:=InputEventKey.new()
 ev.keycode=code
 ev.pressed=true
 game._input(ev)

func site()->Vector2i:
 for origin:Vector2i in [Vector2i(-4,21),Vector2i(8,15),Vector2i(13,20),Vector2i(-22,20),Vector2i(24,14)]:
  for z in range(-5,6):
   for x in range(-5,6):
    var at:=origin+Vector2i(x,z)
    var valid:=true
    for dz in 3:
     for dx in 3:
      if not farm.yard.road_error(at+Vector2i(dx,dz)).is_empty():valid=false
    if valid:return at
 return NO_SITE

func stand(p:Vector2)->void:
 field.position=Vector3(p.x,field.floor_height(p),p.y)
 field.velocity=Vector2.ZERO
 field.avatar.phase=0.
 field.avatar.reset_feet()
 field.step(Vector2.ZERO,DT)
 game.music._process(DT)
 sounds.stop()

func playing_match(family:String)->bool:
 for voice:AudioStreamPlayer in sounds.voices:
  if voice.has_stream_playback() and voice.stream in sounds.samples[family]:return true
 return false

func landing(p:Vector2,family:String,label:String)->void:
 stand(p)
 press(KEY_SPACE)
 check(field.airborne,label+" actual Space jumps")
 for i in 58:
  field.step(Vector2.ZERO,DT)
  game.music._process(DT)
  if not field.airborne:break
 check(not field.airborne and playing_match(family),label+" actual landing uses existing "+family)
 sounds.stop()

func gait(p:Vector2,family:String,label:String)->void:
 stand(p)
 var initial:Vector3=field.position
 var heard:=false
 for i in 17:
  field.step(Vector2.RIGHT,DT)
  game.music._process(DT)
  if playing_match(family):heard=true
  sounds.stop()
 check(heard and field.position.distance_to(initial)>.08,label+" real movement produces existing "+family)

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.has("--save-dir="+farm.save_dir) or not farm.save_dir.is_absolute_path() or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  quit(2);return
 farm.new_farm()
 farm.coins=10000
 farm.muted=false
 farm.weather="sun"
 farm.weather_mode="sun"
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 game.music.set_process(false)
 field=game.field_control
 sounds=game.music.footfalls
 if not field.first_person.active:press(KEY_C)
 check(field.first_person.active,"real C first-person mode")
 var at:=site()
 if at==NO_SITE:check(false,"find legal 3x3 yard site");quit(3);return
 var p:=Yard.center(at+Vector2i(1,1))
 var baseline:=args.has("--baseline-cobble")
 var materials:Array=["cobble"] if baseline else Yard.PAVING.keys()
 check(baseline or materials.size()==EXISTING_FAMILY.size(),"all legal yard surfaces enumerated")
 for kind:String in materials:
  var patch:Dictionary={}
  for dz in 3:
   for dx in 3:patch[at+Vector2i(dx,dz)]=kind
  var receipt:Dictionary=farm.yard.pave(patch)
  check(not receipt.has("error") and farm.yard.cells.get(at+Vector2i(1,1))==kind,"real paving transaction "+kind)
  check(sounds.surface(game,game.world.ground_position(p))==kind,"surface semantic ID preserved "+kind)
  landing(p,EXISTING_FAMILY[kind],kind)
  if not baseline:gait(p,EXISTING_FAMILY[kind],kind)
 if not baseline:
  var key:Vector2i=farm.yard.cell(p)
  var old:String=farm.yard.cells[key]
  farm.yard.cells[key]="temporary_unknown_material"
  landing(p,"dirt","unknown transient surface")
  farm.yard.cells[key]=old
  check(farm.save_game(),"isolate fixture saved")
  check(farm.load_game(false) and farm.yard.cells.get(key)==old,"material ID persists, no conversion to audio family")
 game.queue_free()
 await process_frame
 await process_frame
 print("J11_FOOTFALL_RESULT ",checks-errors,"/",checks)
 quit(int(errors>0))
