extends SceneTree

# 启动桌面农场.cmd --script res://tests/farm_foreground.gd -- --test --save-dir=<empty directory> [--foreground-stills]
const Layout=preload("res://scripts/ranch_layout.gd")
const BEDS:=["FallowCattle","FallowPigs","FallowSheep","FallowCoop","FallowKitchen","FallowFields0","FallowFields1"]
const BORDERS:=["RibbonCattle","RibbonSheep","RibbonPigs","RibbonPoultry"]
var farm: Node
var game: Node3D
var home: Node3D
var checks:=0
var failures:=0

func _initialize() -> void:
 print("FOREGROUND_PID ",OS.get_process_id())
 create_timer(110.).timeout.connect(func():quit(90))
 call_deferred("_run")

func check(ok: bool,label: String) -> bool:
 checks+=1
 if not ok:
  failures+=1
  push_error("FOREGROUND "+label)
 return ok

func patch(label: String) -> MeshInstance3D:
 return home.find_child(label,true,false) as MeshInstance3D

func _inspect() -> void:
 var faces:=PackedVector3Array()
 var errors:=0
 var road_gap:=INF
 var cross_gap:=INF
 for key in BEDS+BORDERS:
  var node:=patch(key)
  if not check(node!=null and node.is_visible_in_tree() and node.mesh.get_surface_count()==1,key+" is a single visible batch"):continue
  check(game.world._foliage_materials.has(node.material_override),key+" shares the farm's wind")
  var verts: PackedVector3Array=node.global_transform*node.mesh.get_faces()
  faces.append_array(verts)
  for i in range(0,verts.size(),3):
   var a:=verts[i]
   if not a.is_finite() or (verts[i+1]-a).cross(verts[i+2]-a).length_squared()<1.e-16:errors+=1
  for v in verts:
   road_gap=minf(road_gap,absf(v.x-Layout.MAIN_ROAD[0].x)-Layout.ROAD_WIDTH*.5)
   var point:=Vector2(v.x,v.z)
   var cross:=Geometry2D.get_closest_point_to_segment(point,Layout.CROSS_ROAD.front(),Layout.CROSS_ROAD.back())
   cross_gap=minf(cross_gap,point.distance_to(cross)-Layout.CROSS_ROAD_WIDTH*.5)
 print("FOREGROUND_BATCH triangles=",faces.size()/3," main_margin=",road_gap," cross_margin=",cross_gap," invalid=",errors)
 check(errors==0 and faces.size()<75000,"no collapsed triangles, below 25k total")
 check(road_gap>.10 and cross_gap>.10,"clear both shoulders including wind")
 var tri:=TriangleMesh.new()
 if not check(tri.create_from_faces(faces),"indexed geometry"):return
 for zone in ["cattle","sheep","pigs","poultry"]:
  var def: Dictionary=Layout.ZONES[zone]
  var blocked:=0
  for offset in [0.,-.36,.36]:
   for i in 25:
    var t:=float(i)/24.
    var x:=lerpf(-.5,(-3. if zone in ["cattle","sheep"] else 2.1),t)
    var a: Vector3=game.world.walk_position(Vector2(x,def.gate_z+offset))
    if not tri.intersect_segment(a+Vector3.UP*.12,a+Vector3.UP*1.12).is_empty():blocked+=1
  check(blocked==0,"open approach "+zone)

func _compare(label: String) -> void:
 var calls:=0
 for enabled in [false,true]:
  for key in BEDS+BORDERS:patch(key).visible=enabled
  for i in 16:await RenderingServer.frame_post_draw
  var n:=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
  if enabled:
   print("FOREGROUND_DRAW ",label," before=",calls," after=",n)
   check(n>calls and n-calls<=BEDS.size()+BORDERS.size(),"one call per visible mesh: "+label)
  calls=n
  if "--foreground-stills" in OS.get_cmdline_user_args():
   var frame:=root.get_texture().get_image()
   var file:=label+("_after.png" if enabled else "_before.png")
   check(frame.get_size()==root.size and frame.save_png(farm.save_dir.path_join(file))==OK,"save "+file)

func _move() -> void:
 var layout=game.world.buildings
 var moved:=0
 for id in ["farm","poultry","pigs","sheep","cattle"]:
  var keys:=["FallowFields0","FallowFields1"] if id=="farm" else ["Ribbon"+id.capitalize(),"Fallow"+("Coop" if id=="poultry" else id.capitalize())]
  var target:=Vector2.ZERO
  for candidate in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
   if layout.check(id,candidate*.5,game.residents).has("shift"):
    target=candidate*.5
    break
  if target.is_zero_approx():
   # Paddocks can be blocked on all four sides by their original neighbours.
   var center: Vector2=layout.footprint(id).get_center()
   for x in range(36,-28,-2):
    for z in range(21,-25,-2):
     var delta: Vector2=(Vector2(x,z)-center).snapped(Vector2.ONE*.5)
     if delta.length()>4. and layout.check(id,delta,game.residents).has("shift"):
      target=delta
      break
    if not target.is_zero_approx():break
  if target.is_zero_approx():continue
  var result: Dictionary=layout.commit(id,target,game)
  if not check(result.has("shift"),"F9 placement "+id):continue
  print("FOREGROUND_MOVED ",id," by ",result.shift)
  for key in keys:
   check(patch(key).global_position.is_equal_approx(result.shift),"F9 carries "+key)
  var restored: Dictionary=layout.commit(id,Vector2.ZERO,game)
  check(restored.has("shift") and patch(keys[0]).global_position.is_zero_approx(),"restore "+id)
  moved+=1
  if moved>=2:break
 check(moved>=2,"garden and enclosure can move")

func _build(id: String,removed: Array) -> void:
 var rules=farm.construction
 var tier: int=rules.level(id)
 var obstacles: Array=home.sites[id].blockers.duplicate(true)
 home.try_finish(id,tier)
 check(removed.all(func(key):return patch(key)==null) and rules.level(id)==tier and home.sites[id].blockers==obstacles,"preview "+id)
 home.try_finish()
 check(removed.all(func(key):return patch(key)!=null),"cancel "+id)
 if not check(rules.start(id),"start "+id+": "+rules.get_block_reason(id)):return
 if rules.awaiting_materials():check(rules.deliver_materials(),"first delivery")
 var duration: float=rules.active_job().duration
 for phase in 3:
  if phase>0:rules.tick(duration*.36)
  home.refresh()
  check(removed.all(func(key):return patch(key)==null),"clear while building "+id+" phase "+str(phase))
 rules.tick(duration)
 home.refresh()
 check(removed.all(func(key):return patch(key)==null) and rules.level(id)==tier+1,"clear after completion "+id)

func _run() -> void:
 farm=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 if (not farm.test_mode or not args.has("--save-dir="+farm.save_dir) or not farm.save_dir.is_absolute_path()
  or not DirAccess.dir_exists_absolute(farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty()
  or not DirAccess.get_directories_at(farm.save_dir).is_empty()):
  quit(2)
  return
 seed(530725)
 farm.new_farm(false)
 farm.coins=5000
 farm.construction.operations.grant_materials(500,500)
 farm.campaign.state().chapter=2
 farm.minute=680.
 farm.weather="sun"
 farm.muted=true
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1440,900)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 home=game.world.homestead
 game.set_process(false)
 farm.minute=680.
 game.world.tick(.125)
 _inspect()
 if DisplayServer.get_name()!="headless" and not failures:
  game.hud.hide()
  game._update_camera()
  await _compare("spawn")
  game.set_view(0)
  await _compare("overview")
  game.toggle_field_mode()
  game.field_control.first_person.toggle()
  game.hud.hide()
  game._update_camera()
  await _compare("walk")
 game.set_view(0)
 _move()
 _build("house",[])
 _build("fields",["FallowFields0"])
 check(patch("FallowFields1")!=null,"southern beds remain wild")
 _build("fields",["FallowFields1"])
 _build("coop",["FallowCoop"])
 _build("barns",["FallowCattle","FallowPigs","FallowSheep"])
 _build("kitchen",["FallowKitchen"])
 check(BORDERS.all(func(key):return patch(key).is_visible_in_tree()) and BEDS.all(func(key):return patch(key)==null),"only fence borders after construction")
 print("FOREGROUND_DONE ",checks-failures,"/",checks)
 quit(int(failures>0))
