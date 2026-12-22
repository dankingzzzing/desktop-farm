extends "res://tests/yard_studio.gd"

# Drive the same G palette, world cursor and button-release transaction as a player.
func run() -> void:
 print("ROAD_WIDTH_PID ", OS.get_process_id())
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  quit(2);return
 if DisplayServer.get_name()!="headless":capture_dir=OS.get_environment("FARM_YARD_DIR")
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=5000
 farm.minute=700.
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 studio=game.building_editor.yard
 _key(KEY_G)
 await process_frame
 await process_frame
 check(studio.visible and studio.road_width==2,"G opens planner in two-tile walking-lane mode")
 var a:=Vector2i(999,999)
 for origin:Vector2i in [Vector2i(-1,21),Vector2i(-1,25),Vector2i(10,12),Vector2i(9,25),Vector2i(-20,14)]:
  for z in range(-4,5):
   for x in range(-4,5):
    var at:=origin+Vector2i(x,z)
    var drawn: Dictionary={}
    for i in 5:studio.route.stamp(drawn,at+Vector2i(i,0),"stone",3)
    if not farm.yard.quote(drawn).has("error"):a=at;break
   if a.x!=999:break
  if a.x!=999:break
 check(a.x!=999,"a real seven by three legal clearing exists")
 if a.x==999:quit(3);return
 studio.focus(Yard.center(a+Vector2i(2,0)),10.)
 await process_frame
 var begin:=_screen(Yard.center(a))
 var end:=_screen(Yard.center(a+Vector2i(4,0)))
 var balance:int=farm.coins
 for span in [1,2,3]:
  var button:Button=studio.find_child("RoadWidth%d"%span,true,false)
  button.pressed.emit()
  check(studio.road_width==span,"select width in rendered control")
  _mouse(begin,true)
  check(studio.painting,"cursor starts a road away from palette")
  _mouse(end,false)
  var count:int=(4+span)*span
  check(farm.yard.cells.size()==count and farm.coins==balance-2*count,"deduplicated resolved brush and exact coin cost %d"%span)
  var objects:=0
  for mesh:MultiMeshInstance3D in game.decorating.roads.find_children("*","MultiMeshInstance3D",true,false):objects+=mesh.multimesh.instance_count
  check(objects==count,"all paid tiles represented in the world")
  if span!=2:await _shot("road-%d"%span)
  _key(KEY_Z,true)
  check(farm.coins==balance and farm.yard.cells.is_empty(),"undo whole stroke by keyboard")
  _key(KEY_Y,true)
  check(farm.yard.cells.size()==count and farm.coins==balance-2*count,"redo identical shape")
  if span<3:_key(KEY_Z,true)
 var persisted:Dictionary=farm.yard.cells.duplicate()
 check(farm.load_game(false) and farm.yard.cells==persisted and farm.coins==balance-42,"reload preserves exactly all 21 tiles and paid balance")
 _key(KEY_G)
 var path:=preload("res://scripts/yard_route.gd").new()
 var y:RefCounted=farm.yard
 var blocked:Dictionary={Vector2i(2,1):true}
 var real:=Callable(y.check_space)
 y.check_space=func(p:Vector2,_r:float,_road:bool):return "edge blocked" if blocked.has(Yard.cell(p)) else ""
 path.begin(Vector2i(-3,0),true,3)
 var broad:=path.connect_to(y,Vector2i(6,0),"brick")
 check(path.error=="" and not broad.has(Vector2i(2,1)) and broad.size()>36,"auto route steers around an obstacle touching only a far shoulder")
 blocked[Vector2i(6,1)]=true
 path.begin(Vector2i(-3,0),true,3)
 path.connect_to(y,Vector2i(6,0),"brick")
 check(path.error=="edge blocked","endpoint checks every side of the wide brush")
 y.check_space=real
 print("ROAD_WIDTH ",total-failed,"/",total," actual_site=",a)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failed!=0))
