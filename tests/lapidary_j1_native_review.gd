extends "res://tests/k35_lapidary_visit.gd"
## Execute in an explicitly empty isolated slot. --j1-baseline captures the K36
## reference with this same driver (external path is supported).
## --j1-legacy loads an old unseeded rough ledger before real field entry.
var baseline:=false
var old_slot:=false
var bench:Node3D
var audit_size:Vector2i

func _initialize()->void:
 print("J1_NATIVE_PID ",OS.get_process_id())
 create_timer(142.).timeout.connect(func():quit(90))
 call_deferred("run")

func mesh_digest(holder:Node3D)->Array:
 var data:Array=[]
 if not is_instance_valid(holder):return data
 for m:MeshInstance3D in holder.find_children("*","MeshInstance3D",true,false):
  if m.mesh==null:continue
  for i in m.mesh.get_surface_count():
   var arr:Array=m.mesh.surface_get_arrays(i)
   var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
   if vertices.is_empty():continue
   var metric:Array=[]
   for v in vertices:
    metric.append(Vector3i(roundi(v.x*1e6),roundi(v.y*1e6),roundi(v.z*1e6)))
   data.append([vertices.size(),hash(metric),hash(arr[Mesh.ARRAY_INDEX])])
 data.sort_custom(func(a,b):return str(a)<str(b))
 return data

func proc_geometry(holder:Node3D)->Array:
 # Select procedural solid meshes rather than any artist marks on their skin.
 var data:Array=[]
 if not is_instance_valid(holder):return data
 for m:MeshInstance3D in holder.find_children("*","MeshInstance3D",true,false):
  if m.mesh is not ArrayMesh:continue
  for i in m.mesh.get_surface_count():
   var arr:Array=m.mesh.surface_get_arrays(i)
   var va:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
   if va.size()>=20:
    data.append([va.size(),hash(va),hash(arr[Mesh.ARRAY_INDEX])])
 data.sort_custom(func(a,b):return str(a)<str(b))
 return data

func disk_state()->Dictionary:
 var parsed:Variant=JSON.parse_string(save_bytes().get_string_from_utf8())
 return parsed if parsed is Dictionary else {}

func same_json(a:Variant,b:Variant)->bool:
 # Godot's JSON parser returns floats for all JSON numbers.
 return JSON.parse_string(JSON.stringify(a))==JSON.parse_string(JSON.stringify(b))

func near_record(id:String)->void:
 await settle(6)
 await record(id)
 var camera:=root.get_camera_3d()
 print("RESULT J1_VIEW ",id," camera=",camera.global_transform," fov=",camera.fov,
  " weather=",farm.weather," minute=",farm.minute," size=",root.size)

func timing(label:String)->void:
 if DisplayServer.get_name()=="headless" or not Array(OS.get_cmdline_user_args()).has("--j1-perf"):return
 var view:RID=root.get_viewport_rid()
 RenderingServer.viewport_set_measure_render_time(view,true)
 for j in 24:await process_frame
 var walls:Array=[];var gp:Array=[];var dr:Array=[];var pr:Array=[]
 var last:=Time.get_ticks_usec()
 for j in 120:
  await process_frame
  var t:=Time.get_ticks_usec()
  walls.append((t-last)/1000.);last=t
  gp.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
  dr.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
  pr.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
 walls.sort();gp.sort();dr.sort();pr.sort()
 print("RESULT J1_PERF ",label," wall50/95/99=",walls[59],"/",walls[113],"/",walls[118],
  " gpu50/95=",gp[59],"/",gp[113]," global_draw50=",dr[59]," global_prim50=",pr[59],
  " fps_cap=",Engine.max_fps," vsync=",DisplayServer.window_get_vsync_mode())

func enter_new_scene()->bool:
 change_scene_to_file("res://scenes/main.tscn");await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);field=game.field_control;hud=game.hud
 await settle(5)
 bench=game.world.find_child("LapidaryWorkshop",true,false) as Node3D
 if not checked(is_instance_valid(bench) and bench.placed,"workshop materialized on established farm"):return false
 if not field.active:key(KEY_F7);await settle(3)
 if not field.first_person.active:key(KEY_C);await settle(3)
 if not checked(field.active and field.first_person.active,"normal field and first-person input"):return false
 return await enter_station(bench) and checked(field.lapidary_desk.is_open(),"real first-person walk and E target opens bench")

func finish()->void:
 print("RESULT J1_NATIVE ",checks-failures,"/",checks," stages=",stages," baseline=",baseline," legacy=",old_slot," size=",root.size)
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 baseline=flags.has("--j1-baseline")
 old_slot=flags.has("--j1-legacy")
 audit_size=Vector2i(900,600) if flags.has("--compact") else Vector2i(1280,800)
 prefix=("k36-" if baseline else ("legacy-" if old_slot else "j1-"))+str(audit_size.x)+"-"
 pictures=flags.has("--j1-photos")
 private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (DisplayServer.get_name()=="headless" or not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=120;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=audit_size
 var old:Dictionary={"phase":"rough","lot":"dew","face":"","album":{"violet":{"along":true}},"last":{"lot":"violet","face":"along"}}
 if old_slot:
  var fixture:Dictionary=farm.save_snapshot()
  fixture.lapidary=old.duplicate(true)
  var file:=FileAccess.open(slot.path_join("farm.json"),FileAccess.WRITE)
  if not checked(file!=null,"isolated legacy fixture can be serialized"):await finish();return
  file.store_string(JSON.stringify(fixture));file.close()
  check(farm.load_game(false,false) and farm.lapidary.snapshot()==old and farm.coins==120,"legacy active rough and historical specimen load unchanged")
 if not await enter_new_scene():await finish();return
 var first:Dictionary={}
 var bought_geo:Array=[]
 if old_slot:
  first=farm.lapidary.snapshot()
  bought_geo=mesh_digest(bench.live_piece)
  check(not bought_geo.is_empty() and not first.has("specimen"),"legacy rough renders without inventing a seed")
  check(not mesh_digest(bench.cabinet_piece).is_empty(),"older archived specimen still renders")
  await near_record("01-legacy-rough")
 else:
  var initial:Dictionary=farm.lapidary.snapshot()
  var starting_bytes:=save_bytes()
  var shapes:Dictionary={}
  for pair in [["LotApricot","apricot"],["LotViolet","violet"],["LotDew","dew"]]:
   if not await click_named(game,pair[0]):await finish();return
   check(farm.lapidary.snapshot()==initial and farm.coins==120 and save_bytes()==starting_bytes,"look is free "+pair[1])
   shapes[pair[1]]=proc_geometry(bench.sample)
   await near_record("01-selection-"+pair[1])
  if not baseline:
   check(not shapes.dew.is_empty() and not shapes.apricot.is_empty() and not shapes.violet.is_empty(),"all preview lots build procedural mesh")
   check(shapes.dew!=shapes.apricot and shapes.dew!=shapes.violet and shapes.apricot!=shapes.violet,"three preview lots are not one mesh recolored")
  if not await click_named(game,"BuyStone"):await finish();return
  first=farm.lapidary.snapshot()
  bought_geo=mesh_digest(bench.live_piece)
  check(first.phase=="rough" and farm.coins==112 and same_json(disk_state().get("lapidary",{}),first),"native purchase persists rough and debits 8 exactly once")
  if not baseline:
   var spec:Dictionary=first.get("specimen",{})
   check(int(spec.get("version",0))==1 and str(spec.get("id",""))=="j1-1" and int(spec.get("seed",0))>0,"new purchase persists one versioned specimen")
   check(proc_geometry(bench.live_piece)==shapes.dew,"preview and purchased model have identical source geometry")
   print("RESULT J1_FIRST ",spec," meshes=",bought_geo.size())
 if flags.has("--j1-check-rough-reload"):
  await near_record("02-rough-before-reload")
  key(KEY_ESCAPE);await settle(4)
  check(not field.lapidary_desk.is_open(),"esc restores world before rough reload")
  if not checked(farm.load_game(false,false) and same_json(farm.lapidary.snapshot(),first) and farm.coins==112,"purchased rough ledger survives a real reload"):await finish();return
  if not await enter_new_scene():await finish();return
  check(mesh_digest(bench.live_piece)==bought_geo and not bought_geo.is_empty(),"fresh world reconstruction matches all rough mesh geometry")
  await near_record("02-rough-after-reload")
  await finish();return
 if not await click_named(game,"FaceAcross"):await finish();return
 no_spoilers();rough_framing();await near_record("02-guide");await timing("guide")
 if not await stroke():await finish();return
 var cut_data:Dictionary=farm.lapidary.snapshot()
 var pre_coins:=120 if old_slot else 112
 check(cut_data.phase=="cut" and cut_data.face=="across" and farm.coins==pre_coins,"true input commits one fixed cross-cut and no second debit")
 check(cut_data.get("specimen",{})==first.get("specimen",{}) and same_json(disk_state().get("lapidary",{}),cut_data),"cut receipt preserves exact specimen identity")
 await near_record("03-cutting")
 await create_timer(1.1).timeout
 var cut_geo:=mesh_digest(bench.live_piece)
 var stock_geo:=bought_geo
 check(not cut_geo.is_empty() and cut_geo!=stock_geo,"cut mounts changed geometry")
 check(bench.live_piece.get_node_or_null("Slice/LithicCore") is MeshInstance3D,"the actual cut exposes a modeled core on the tray")
 await near_record("04-cut")
 if not await inspect_if_present():await finish();return
 await timing("inspect")
 if not await click_named(game,"AppraiseStone"):await finish();return
 var saved:Dictionary=farm.lapidary.snapshot()
 check(saved.phase=="empty" and saved.last=={"lot":"dew","face":"across"} and farm.coins==pre_coins,"appraise only archives, no payout")
 if not baseline and not old_slot:
  check(saved.get("specimens",{}).get("dew",{}).get("across",{})==first.get("specimen",{}) and not saved.has("specimen"),"archive keeps exact seed and removes active receipt")
 if old_slot:
  check(not saved.get("specimens",{}).get("dew",{}).has("across") and saved.album.violet.along,"no seed retroactively assigned to legacy cut")
 await near_record("06-certificate")
 var archived_geo:=mesh_digest(bench.cabinet_piece)
 key(KEY_ESCAPE);await settle(4)
 check(not field.lapidary_desk.is_open(),"esc restores world before fresh reload")
 if not checked(farm.load_game(false,false) and same_json(farm.lapidary.snapshot(),saved) and farm.coins==pre_coins,"real saved file reloads archive intact"):await finish();return
 if not await enter_new_scene():await finish();return
 check(mesh_digest(bench.cabinet_piece)==archived_geo and not archived_geo.is_empty(),"fresh world reconstructs exact archived geometry")
 # Default after appraising is archive; a lot button switches back to stock.
 if not await click_named(game,"LotDew"):await finish();return
 if not await click_named(game,"BuyStone"):await finish();return
 var second:Dictionary=farm.lapidary.snapshot()
 check(second.phase=="rough" and farm.coins==pre_coins-8 and same_json(disk_state().get("lapidary",{}),second),"new purchase after reload settles through same ledger once")
 if not baseline:
  var a:Dictionary=first.get("specimen",{})
  var b:Dictionary=second.get("specimen",{})
  check(not b.is_empty() and b.get("id")==("j1-3" if old_slot else "j1-2"),"new id after existing archive increments")
  if not old_slot:check(int(a.get("seed",0))!=int(b.get("seed",0)),"same lot gets new per-item seed after reload")
  check(mesh_digest(bench.live_piece)!=bought_geo,"same lot gets materially different rough mesh")
  print("RESULT J1_NEXT ",b)
 await near_record("07-second-rough")
 await finish()