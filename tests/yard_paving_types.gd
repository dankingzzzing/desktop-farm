extends "res://tests/yard_studio.gd"
## R2 contract and optional actual framebuffers. Entry is the real F9 toolbar.
const Surface=preload("res://scripts/yard_paving.gd")
const TYPES:=["stone","bluestone","cobble"]
const NO_TILE:=Vector2i(1000,1000)

func _initialize() -> void:
 print("PAVING_TYPES_PID ",OS.get_process_id())
 super()

func _clear_tile(at:Vector2i) -> bool:
 return farm.yard.road_error(at).is_empty()

func _site_for_board() -> Vector2i:
 for origin:Vector2i in [Vector2i(-4,21),Vector2i(8,15),Vector2i(13,20),Vector2i(-22,20),Vector2i(24,14)]:
  for z in range(-5,6):
   for x in range(-5,6):
    var at:=origin+Vector2i(x,z)
    var use:=true
    for row in 5:
     for col in 5:
      if not _clear_tile(at+Vector2i(col,row)):
       use=false
       break
     if not use:break
    if use:return at
 return NO_TILE

func _button_named(key:String) -> bool:
 var target:=studio.find_child("Pave_"+key,true,false) as Button
 if target==null or target.disabled:return false
 target.pressed.emit()
 return studio.tool==key

func _stroke(start:Vector2i,end:Vector2i) -> void:
 _mouse(_screen(Yard.center(start)),true)
 _mouse(_screen(Yard.center(end)),false)

func _bounds_shapes() -> void:
 var maker:=Surface.new()
 var signatures:=PackedStringArray()
 var pebble_counts:=PackedInt32Array()
 for kind:String in TYPES:
  for pattern in 3:
   var mesh:ArrayMesh=maker._template(kind,pattern)
   var shape:=mesh.get_aabb()
   var raw:=mesh.surface_get_arrays(0)
   var pts:PackedVector3Array=raw[Mesh.ARRAY_VERTEX]
   var idx:PackedInt32Array=raw[Mesh.ARRAY_INDEX]
   var valid:=true
   var bevel_vertices:=0
   for p in pts:
    if not p.is_finite():valid=false
    bevel_vertices+=int(p.y>.019)
   for i in range(0,idx.size(),3):
    if (pts[idx[i+1]]-pts[idx[i]]).cross(pts[idx[i+2]]-pts[idx[i]]).length_squared()<1e-14:valid=false
   check(valid and bevel_vertices>20 and idx.size()>210 and idx.size()<2100 and shape.position.y<-.01 and shape.end.y>.040
    and shape.position.x>=-.375 and shape.position.z>=-.375 and shape.end.x<=.375 and shape.end.z<=.375,
    "real buried 3-D bevels inside tile, bounded tris: "+kind+" "+str(pattern))
   if kind=="cobble":pebble_counts.append(idx.size())
   if pattern==0:signatures.append(str(idx.size()))
   print("PAVING_MESH ",kind,"/",pattern," verts=",pts.size()," tris=",idx.size()/3.," bounds=",shape)
 check(signatures[0]!=signatures[1] and signatures[1]!=signatures[2] and signatures[0]!=signatures[2],"three physical topology families (no palette recolor)")
 check(pebble_counts[0]==pebble_counts[2] and pebble_counts[1]>pebble_counts[0],"staggered cobble bands vary in genuine topology and stone count")
 var strip:Dictionary={Vector2i.ZERO:"bluestone",Vector2i.UP:"stone",Vector2i.DOWN:"bluestone",Vector2i.RIGHT:"cobble"}
 check(maker._turn(strip,Vector2i.ZERO)==1,"the thin slabs follow the length of a mixed route")
 check(maker._turn({Vector2i.ZERO:"bluestone",Vector2i.LEFT:"stone",Vector2i.RIGHT:"bluestone"},Vector2i.ZERO)==0,"same bluestone aligns horizontal at its other axis")

func _slope_for_eye() -> Vector2i:
 var first:=NO_TILE
 var best:=.052
 # The former southern freight ring was removed. Sample the playable farm,
 # retaining the original real gradient and three legal adjacent cells.
 for x in range(-56,49):
  for z in range(-38,47):
   var at:=Vector2i(x,z)
   var p:=Yard.center(at)
   var h:float=game.world.walk_height_at(p.x,p.y)
   var right:float=game.world.walk_height_at(p.x+.72,p.y)
   var grade:=absf(right-h)
   if grade<=best or grade>=.225 or not _clear_tile(at) or not _clear_tile(at+Vector2i.RIGHT) or not _clear_tile(at+Vector2i.LEFT):continue
   best=grade
   first=at
 return first

func _fill_limit() -> void:
 # Same wire shape and price when the maximum spans different templates.
 var live:Dictionary=farm.yard.cells.duplicate()
 var original_count:=live.size()
 var original_space:Callable=farm.yard.check_space
 farm.yard.check_space=func(_p:Vector2,_r:float,_road:bool)->String:return ""
 var lot:Dictionary={}
 for i in 384-original_count:
  var at:=Vector2i(49+i%30,15+floori(i/30.))
  lot[at]=TYPES[i%3]
 var result:Dictionary=farm.yard.pave(lot)
 check(not result.has("error") and farm.yard.cells.size()==384,"new types still fit in 384 global places")
 var over:Dictionary=farm.yard.quote({Vector2i(92,15):"cobble"})
 check(over.get("error","").contains("384"),"385th place rejected without mutation")
 if not result.has("error"):farm.yard.pave(result.before)
 farm.yard.check_space=original_space
 check(farm.yard.cells==live,"return to measured in-world roads")

func _r0_plan_roundtrip(anchor:Vector2i,expected:Dictionary) -> void:
 if not farm.yard.has_method("save_plan"):return
 var pivot:=anchor+Vector2i(2,2)
 check(farm.yard.save_plan("garden1",anchor,anchor+Vector2i(4,4))=="","R0 layout library records a new mixed road")
 var before_gold:int=farm.coins
 var rotated:Dictionary={}
 var erase:Dictionary={}
 for at:Vector2i in expected:
  var q:=at-pivot
  rotated[pivot+Vector2i(q.y,-q.x)]=expected[at]
  erase[at]=""
 var check_id:Dictionary=Yard.Plans.layout(farm.yard,"garden1",pivot,1)
 check(check_id.paths==rotated and check_id.paths.values().has("bluestone") and check_id.paths.values().has("cobble"),
  "rotation preserves both new wire material keys and all original cells")
 if farm.yard.pave(erase).has("error"):check(false,"release full reserved fixture");return
 var build:Dictionary=farm.yard.build_plan("garden1",pivot,1)
 if build.has("error"):check(false,"place rotated mixed layout: "+str(build.error));return
 check(farm.coins==before_gold and farm.yard.cells==rotated,"actual R0 rotated replay consumes exactly the refunded value")
 check(farm.load_game(false) and farm.yard.cells==rotated and farm.yard.state().plans.has("garden1"),
  "both new material types reload in real world and saved layout")

func run() -> void:
 farm=root.get_node("Farm")
 var slot:String=farm.save_dir
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.has("--save-dir="+slot) or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2);return
 if DisplayServer.get_name()!="headless" and "--paving-shots" in args:capture_dir=slot
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=13000
 farm.weather="sun"
 farm.weather_mode="sun"
 farm.minute=683.
 root.size=Vector2i(1408,900)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 var editor:CanvasLayer=game.building_editor
 studio=editor.yard
 _bounds_shapes()
 _key(KEY_F9)
 await process_frame
 var open_tool:=editor.find_child("OpenGardenStudio",true,false) as Button
 if not is_instance_valid(open_tool):quit(3);return
 _click(open_tool.get_global_rect().get_center())
 await process_frame
 check(editor.active and studio.visible and studio.tab==0,"player F9 → 庭院 → 铺路")
 # This test buys fifteen single tiles: deliberately select the real one-tile
 # brush rather than assuming the newer two-tile planner default.
 studio.set_process(false)
 studio.find_child("RoadWidth1",true,false).pressed.emit()
 var anchor:=_site_for_board()
 if anchor==NO_TILE:push_error("No free 5x5 proof space");quit(3);return
 var center:=Yard.center(anchor+Vector2i(2,2))
 studio.focus(center,9.8)
 await process_frame
 var gold:int=farm.coins
 for i in TYPES.size():
  var material:String=TYPES[i]
  check(_button_named(material),"actual material control: "+material)
  var start:=anchor+Vector2i(0,i*2)
  _stroke(start,start+Vector2i(4,0))
  check(farm.yard.cells.get(start,"")==material and farm.yard.cells.get(start+Vector2i(4,0),"")==material,"visible route held and released: "+material)
 check(farm.yard.cells.size()==15 and farm.coins==gold-50,"15 actual tiles at 2/5/3 prices")
 await _shot("paths-three-materials")
 check(_button_named("bluestone"),"connect with the same UI")
 _stroke(anchor+Vector2i(2,0),anchor+Vector2i(2,4))
 check(farm.yard.cells.size()==17 and farm.yard.review().path==17,"mixed road junction is one connected path")
 var mesh_root:Node3D=game.decorating.roads
 var total_instances:=0
 for mesh:MultiMeshInstance3D in mesh_root.find_children("*","MultiMeshInstance3D",true,false):
  check(mesh.multimesh.use_custom_data and mesh.multimesh.mesh.get_surface_count()==1,"each actual mesh uses per-corner terrain height")
  total_instances+=mesh.multimesh.instance_count
 check(total_instances==17 and mesh_root.find_children("*","CollisionObject3D",true,false).is_empty(),"one surface instance per road, no raised collision")
 await _shot("paths-mixed-junction")
 var target:=anchor+Vector2i(0,0)
 _button_named("cobble")
 var prior:int=farm.coins
 _stroke(target,target)
 check(farm.yard.cells[target]=="cobble" and farm.coins==prior-1,"resurface only the 1 coin difference on legacy stone key")
 _key(KEY_Z,true)
 check(farm.yard.cells[target]=="stone" and farm.coins==prior,"Ctrl+Z restores exact material and balance")
 if studio.has_method("replay"):
  _key(KEY_Y,true)
  check(farm.yard.cells[target]=="cobble" and farm.coins==prior-1,"R0 Ctrl+Y restores the new road and exact difference")
  _key(KEY_Z,true)
 studio.choose("")
 _stroke(target,target)
 check(not farm.yard.cells.has(target) and farm.coins==prior+2,"remove refunds original stone price")
 await _shot("paths-remove-refund")
 studio.undo_road()
 check(farm.yard.cells[target]=="stone" and farm.coins==prior,"restore removed road")
 var expected:Dictionary=farm.yard.cells.duplicate(true)
 var old_slot:String=farm.save_dir
 farm.save_dir=old_slot.path_join("no-such-directory")
 var rolled_back:Dictionary=farm.yard.pave({target:"cobble"})
 farm.save_dir=old_slot
 check(rolled_back.has("error") and farm.yard.cells==expected and farm.coins==prior,"disk rejection rolls the entire proposed resurfacing back")
 check(farm.load_game(false) and farm.yard.cells==expected,"old and two new keys survive actual JSON reloading")
 _r0_plan_roundtrip(anchor,expected)
 _fill_limit()
 var slope:=_slope_for_eye()
 if slope!=NO_TILE:
  var mat:Dictionary={slope+Vector2i.LEFT:"stone",slope:"bluestone",slope+Vector2i.RIGHT:"cobble"}
  check(not farm.yard.pave(mat).has("error"),"three legal real slope cells place")
  if not capture_dir.is_empty():
   studio.hide()
   game.hud.root.hide()
   var camera:=Camera3D.new()
   game.world.add_child(camera)
   camera.cull_mask=game.world.camera.cull_mask
   camera.fov=43.
   var at:Vector2=Yard.center(slope)
   camera.look_at_from_position(game.world.walk_position(at+Vector2(1.3,2.6))+Vector3.UP*.54,
    game.world.walk_position(at)+Vector3.UP*.039)
   camera.make_current()
   await _shot("paths-low-slope")
   camera.queue_free()
 else:check(false,"find a real, nonflat legal grade")
 print("PAVING_TYPES_RESULT ",total-failed,"/",total)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failed>0))
