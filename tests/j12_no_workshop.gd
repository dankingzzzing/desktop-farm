extends SceneTree
## Real main scene plus inactive old-save archive. Only explicit empty QA save.
var checks:=0
var failures:=0
func check(ok:bool,note:String)->void:
 checks+=1
 if not ok:
  failures+=1;push_error(note)
 else:print("J12_CHECK ",note)
func _initialize()->void:
 print("J12_RETIREMENT_PID ",OS.get_process_id())
 create_timer(95.).timeout.connect(func():quit(90))
 call_deferred("run")
func run()->void:
 var f:Node=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 if not f.test_mode or not String(f.save_dir).is_absolute_path() or f.save_dir==OS.get_user_data_dir() or not flags.has("--save-dir="+f.save_dir) or not DirAccess.get_files_at(f.save_dir).is_empty():quit(2);return
 preload("res://tests/established_farm.gd").prepare(f)
 f.coins=555;f.muted=true
 var snapshot:Dictionary=f.save_snapshot()
 check(not snapshot.has("lapidary"),"new save does not invent a retired balance, receipt or entitlement")
 var old:Dictionary=snapshot.duplicate(true)
 # JSON receipt representative of an older archive, deliberately not active domain state.
 old["lapidary"]={"samples":[{"seed":37,"piece":"historical"}],"phase":"cut","value":23,"archive":[{"held":true,"seq":3}]}
 old.progress_data["lapidary_site"]=7
 check(f._write_save(old,"farm.json",false) and f.load_game(false,false),"old workshop payload loads without requiring deleted model/domain")
 var clean:Dictionary=f.save_snapshot()
 var want:Variant=JSON.parse_string(JSON.stringify(old.lapidary))
 check(JSON.parse_string(JSON.stringify(clean.lapidary))==want,"historical archive preserved exactly as JSON")
 check(f.coins==555 and clean.progress_data.lapidary_site==7,"no automatic grant, deletion of historical placement or charge")
 check(f.save_game() and f.load_game(false,false) and f.coins==555 and JSON.parse_string(JSON.stringify(f.save_snapshot().lapidary))==want,"one round trip preserves exact archive and wallet")
 check(f.save_snapshot().inventory==clean.inventory and f.save_snapshot().plots==clean.plots and f.save_snapshot().animals==clean.animals,"ordinary inventory, crops and animals survive")
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 var game:Node3D=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 var world:Node3D=game.world
 var player:Node3D=game.field_control
 check(world.find_child("*Lapidary*",true,false)==null and game.find_child("*Lapidary*",true,false)==null,"no workshop model, station, UI or collider nodes are instantiated")
 check(not ResourceLoader.exists("res://scripts/lapidary_domain.gd") and not ResourceLoader.exists("res://scripts/lapidary_workshop.gd"),"retired game source no longer exists")
 check(not player.has_method("active_lapidary_station"),"retired input path no longer exists")
 var spot:=Vector2(4.15,14.45)
 print("J12_SITE actual floor ",player.floor_height(spot)," terrain ",world.walk_height_at(spot.x,spot.y))
 check(absf(player.floor_height(spot)-world.walk_height_at(spot.x,spot.y))<.05,"former shop site has natural floor, not elevated shop deck")
 check(player._clear(spot,spot+Vector2(.42,0)),"former shop centre has no ghost collision")
 check(world.forge_workshop!=null and world.kitchen!=null and world.pickup_model!=null and world.service_roads!=null,"remaining workshop, kitchen, truck and route systems retained")
 f.weather="rain";f.weather_mode="rain";game.weather_fx.tick(.5)
 var retired_drips:=0
 for e:Dictionary in game.weather_fx.roof_drips.edges:
  if e.role=="j8_lapidary":retired_drips+=1
 check(retired_drips==0,"no former workshop roof runoff or weather receiver registration")
 check(f.coins==555 and JSON.parse_string(JSON.stringify(f.save_snapshot().lapidary))==want,"building the world and changing weather do not reactivate or alter the archive")
 game.queue_free();await process_frame;await process_frame
 f.new_farm(false,true)
 check(not f.save_snapshot().has("lapidary"),"resetting a genuinely new game drops inactive history rather than cloning old payload into a new slot")
 print("J12_RETIREMENT_RESULT ",checks-failures,"/",checks)
 quit(int(failures>0))
