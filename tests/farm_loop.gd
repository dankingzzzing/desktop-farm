extends SceneTree

const Layout := preload("res://scripts/ranch_layout.gd")
var game: Node3D
var player: Node3D
var farm: Node
var total := 0
var failed := 0

func _initialize() -> void:
 call_deferred("run")

func check(label: String, result: bool) -> bool:
 total += 1
 failed += int(not result)
 print("FARM_CHECK ",result," ",label)
 return result

func until(test: Callable, seconds: float=6.) -> bool:
 var deadline:=Time.get_ticks_msec()+int(seconds*1000.)
 while not test.call() and Time.get_ticks_msec()<deadline:
  await process_frame
 return bool(test.call())

func verify_loop() -> void:
 var build=farm.construction
 var world=game.world
 var scene=world.homestead
 var map=world.buildings
 var fields=farm.fields
 var fish=game.fishing
 check("three usable plots",build.field_count()==3 and fields.status(0).empty==1 and not fields.is_open(1))
 check("no unbuilt field bypass",not farm.plant_plot(6) and not fields.can_unlock(2))
 var units: Array=[]
 game._camera_yaw=0.
 for hz in [30,60,120]:
  player.position=Vector3(-.50,player.floor_height(Vector2(-.50,6.3)),6.30)
  player.velocity=Vector2.ZERO
  player.avatar.reset_feet()
  for i in hz/2:player.step(Vector2(0.,1.),1./hz)
  units.append(6.30-player.position.z)
  for i in hz/3:player.step(Vector2.RIGHT,1./hz)
  for i in hz/3:player.step(Vector2.ZERO,1./hz)
  check("stop and turn "+str(hz),player.velocity.is_zero_approx() and player.position.is_finite() and player.avatar.feet[0].is_finite() and game._camera_yaw==0.)
 print("DISTANCES ",units)
 check("walking consistent across refresh rates",units.min()>.75 and units.max()-units.min()<.025)
 build.operations.grant_materials(500,500)
 farm.coins=9000
 check("build first rows",build.start("fields"))
 build.tick(100.)
 check("6 beds before sluice",build.field_count()==6 and not fields.is_open(1))
 farm.campaign.state().chapter=1
 check("first basket permits new channel",build.start("fields"))
 build.tick(100.)
 check("12 beds open",build.field_count()==12 and fields.is_open(1))
 check("18 beds after opening extension",fields.unlock(2) and farm.plots.size()==18 and build.plot_open(17))
 check("extension plants",farm.plant_plot(17,"carrot"))
 farm.plots[17].progress=1.
 check("extension harvest",farm.harvest_plot(17))
 check("build farmhouse",build.start("house") and build.deliver_materials())
 build.tick(100.)
 for id in ["warehouse","house","warehouse","house","fields","coop","coop","coop","barns","barns","barns","kitchen","kitchen","kitchen"]:
  var worked: bool=build.start(id)
  if not worked:print("BLOCK ",id," ",build.get_block_reason(id))
  check("construct "+id,worked)
  if worked:
   build.tick(100.)
   scene.refresh()
 await create_timer(.78).timeout
 player.refresh_homestead_bounds()
 var door:=Layout.field_gate_point(1)+Vector2(world.buildings.horizontal("farm"))
 check("automatic opening of second starter court",player._gate_clear("field_link",door))
 var cross:=door-Vector2(.65,0)
 player.position=Vector3(cross.x,player.floor_height(cross),cross.y)
 for frame in 39:player._move_on_foot(Vector2(.045,0.),.01667)
 print("GATE ",player.position)
 check("walk through independent starter gate",player.position.x>door.x+.60)
 check("house tier 3",scene.sites.house.variants.find_child("WorkshopAnnex",true,false)!=null)
 check("farmhouse canvas",scene.sites.house.variants.find_child("Canvas",true,false)!=null)
 check("coop brooder",scene.sites.coop.variants.find_child("InsulatedBrooder",true,false)!=null)
 var best:=Vector2.ZERO
 for z in range(-28,30,2):
  for x in range(-32,32,2):
   if not map.check("warehouse",Vector2(x,z),game.residents).has("error"):
    best=Vector2(x,z)
    break
  if best!=Vector2.ZERO:break
 var marker: Vector3=scene.point("warehouse")
 var packing: Vector3=scene.point("packing")
 var moved: Dictionary=map.commit("warehouse",best,game)
 print("MOVE ",best," ",moved)
 if check("valid F9 warehouse move",moved.has("shift")):
  check("plan follows",scene.point("warehouse").is_equal_approx(marker+moved.shift))
  check("table follows",scene.point("packing").is_equal_approx(packing+moved.shift))
  check("obstacle follows",scene.obstacles.any(func(row):return row.rect.has_point(Vector2(packing.x,packing.z)+best)))
  check("upgrade after moving",build.start("warehouse"))
  build.tick(110.)
  scene.refresh()
  check("annex follows",scene.sites.warehouse.variants.position.is_equal_approx(moved.shift))
  print("BACK ",map.check("warehouse",Vector2.ZERO,game.residents))
  check("moved building can return to base",map.commit("warehouse",Vector2.ZERO,game).has("shift"))
 var release=load("res://scripts/fishing_creel.gd")
 var wood: int=build.stock("wood")
 var stone: int=build.stock("stone")
 for key in ["minnow","minnow","crucian","dace"]:
  var data: Dictionary=release.landed(key,15.)
  check("release "+key,release.settle(data,{"id":"test/shore","kind":"pond"},false,Vector3.ZERO))
  if key=="minnow":check("no duplicate reward",build.stock("wood")==wood)
 check("once daily",build.stock("wood")==wood+2 and build.stock("stone")==stone+2 and release.releases_today().size()==2)
 var smith=farm.smithy
 # Iron now stops at +9. Use a forgeable +15 blade for the 100 / 1000
 # shatter tier so this regression reaches the fishing and save checks below.
 var job: Dictionary=smith._new_job("streamfish_blade")
 job.hits=15
 job.strain=99
 job.frenzy=1.5
 check("rainbow high stress",smith.odds(job).shatter==0 and smith.preview(job,"chip").strain==99)
 job.frenzy=0.
 check("after timer normal risk",smith.odds(job).shatter==100)
 var a: Dictionary={"id":"test/shore","kind":"pond","zone":"shore","water":Vector3.ZERO}
 fish.method="float"
 fish.bait_choice="dough"
 fish.school_id=a.id
 var accurate: Dictionary=fish._catch_table(a,1.)
 var miss: Dictionary=fish._catch_table(a,0.)
 check("shoal favors matching trophy",accurate.crucian/miss.crucian>accurate.minnow/miss.minnow)
 var snapshot: Dictionary=farm.save_snapshot()
 var migrated: Dictionary=snapshot.duplicate(true)
 migrated.progress_data.erase("homestead")
 check("remote save format accepted",farm._saved_data_valid(migrated))
 check("load remote fields and default buildings",farm._write_save(migrated,"farm.json") and farm.load_game(false,false) and build.field_count()==12 and build.plot_open(17))
 check("restore local annexes",farm._write_save(snapshot,"farm.json") and farm.load_game(false,false) and build.level("warehouse")==3)
 check("round trip",farm.save_game() and farm.load_game(false) and build.level("house")==3 and farm.plots.size()==18 and release.releases_today().size()==2)
 farm.day+=1
 check("new day clears survey",release.releases_today().is_empty())
 var weather=game.weather_fx
 check("dry days keep rain stream idle",not weather.rain_audio.playing)
 farm.muted=false
 farm.weather="rain"
 weather.tick(.05)
 check("rain starts ambience",weather.rain_audio.playing)
 farm.weather="sun"
 weather.tick(.02)
 check("rain fades before stopping",weather.rain_audio.playing)
 weather.tick(.1)
 check("silent loop released",not weather.rain_audio.playing)

func run() -> void:
 var opts:=Array(OS.get_cmdline_user_args())
 if "--test" not in opts or not opts.any(func(value):return value.begins_with("--save-dir=")):
  quit(2)
  return
 create_timer(122.).timeout.connect(func():quit(90))
 print("GAME_PID ",OS.get_process_id())
 farm=root.get_node("Farm")
 if FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  push_error("Use an empty --save-dir for this test.")
  quit(2)
  return
 farm.new_farm()
 farm.coins=4200
 farm.minute=680.
 farm.weather="sun"
 farm.weather_mode="sun"
 farm.frame_limit=60
 var main:=load("res://scenes/main.tscn").instantiate() as Node3D
 root.add_child(main)
 current_scene=main
 game=main
 if check("actual game scene starts",await until(func():return game._world_ready,55.)):
  await create_timer(.18).timeout
  player=game.field_control
  await verify_loop()
 main.queue_free()
 await process_frame
 await create_timer(.35).timeout
 print("FARM_LOOP ",total-failed,"/",total)
 quit(int(failed>0))
