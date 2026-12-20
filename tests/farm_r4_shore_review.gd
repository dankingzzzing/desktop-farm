extends "res://tests/farm_field_art_review.gd"
## Fixed production water viewpoints; a disposable --test save is required.
const StreamQ := preload("res://scripts/valley_stream.gd")
const WildsQ := preload("res://scripts/wilds_terrain.gd")
const RiffleQ := preload("res://scripts/stream_riffle_art.gd")
var scene_world: Node3D

func _initialize() -> void:
 print("R4_SHORE_PID ",OS.get_process_id())
 create_timer(175.).timeout.connect(func():quit(90))
 call_deferred("run")

func _shore_view(id:String,shore:Vector2,at:Vector3,fov:float) -> void:
 var from:Vector3=scene_world.ground_position(shore)+Vector3.UP*1.32
 eye(at,from,fov)
 await snap(id)

func _stills(prefix:String) -> void:
 var start:=StreamQ.bank_point(45,.40)
 var riffle:Dictionary=StreamQ.data().samples[40]
 await _shore_view(prefix+"-creek",start,Vector3(riffle.x,riffle.y+.035,riffle.z),63.)
 var bank:Vector2=WildsQ._lake_bank(4.43,1.57)
 var focus:Vector2=WildsQ._lake_bank(4.43,-3.05)
 await _shore_view(prefix+"-lake",bank,Vector3(focus.x,WildsQ.LAKE_Y+.08,focus.y),61.)
 var near_mouth:=Vector2(-21.30,-23.15)
 var mouth:Vector2=WildsQ.OUTLET
 await _shore_view(prefix+"-outlet",near_mouth,Vector3(mouth.x,WildsQ.LAKE_Y-.20,mouth.y),63.)

func run() -> void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var dir:String=farm.save_dir
 if not farm.test_mode or not dir.is_absolute_path() or dir==OS.get_user_data_dir() or not flags.has("--save-dir="+dir) or not DirAccess.get_files_at(dir).is_empty() or not DirAccess.get_directories_at(dir).is_empty():
  quit(2);return
 photos=flags.has("--r4-shore-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 farm.minute=660.
 farm.weather="sun";farm.weather_mode="sun"
 root.mode=Window.MODE_WINDOWED;root.size=LENS if photos else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 scene_world=game.world
 scene_world.set_wilds_visible(true)
 hud=game.hud;hud.hide()
 main_view=root.get_camera_3d()
 lens=Camera3D.new();lens.cull_mask=main_view.cull_mask;lens.near=.04;game.add_child(lens)
 lens.make_current()
 check((lens.cull_mask&128)==0,"production camera mask avoids reflection proxy")
 var lake:=scene_world.get_node_or_null("WildsLake") as MeshInstance3D
 check(is_instance_valid(lake) and lake.is_visible_in_tree() and lake.material_override==scene_world.lake_water_material,"checked native lake and its actual material")
 check(scene_world.pond_surface.material_override==scene_world.water_material and scene_world.lake_water_material.shader!=scene_world.water_material.shader,"pond, channel, and lake retain existing water implementations")
 var stones:=scene_world.get_node_or_null("ChannelRifflePebbles") as MultiMeshInstance3D
 check(is_instance_valid(stones),"one installed pebble batch")
 if not is_instance_valid(stones):quit(4);return
 scene_world.set_wilds_visible(false)
 check(not stones.visible,"expanded scene dressing is hidden in desktop mode")
 scene_world.set_wilds_visible(true)
 check(stones.is_visible_in_tree(),"batch restores in expanded view")
 var points:=RiffleQ.sampled(scene_world)
 check(points.size()>=15 and points.size()<=27 and stones.multimesh.instance_count==points.size(),"sparse stable budget, all placements in actual batch")
 check(stones.multimesh.mesh.get_surface_count()==1 and stones.multimesh.mesh.get_faces().size()==768,"all 256 author triangles in one material surface")
 check(stones.get_child_count()==0 and stones.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"decorative batch has no obstacle or shadows")
 var extent:=stones.multimesh.mesh.get_aabb().size
 check(extent.y<.09 and extent.x>.22 and extent.z>.22,"original metre-scale pebble shape")
 print("R4_SHORE_MESH stones=",points.size()," tri=",stones.multimesh.mesh.get_faces().size()/3.," metres=",extent)
 var zones:=[0,0,0]
 for point in points:
  var p:=point.origin
  var ch:=StreamQ.sample(Vector2(p.x,p.z))
  check(absf(p.y-scene_world.height_at(p.x,p.z)+.018)<.001 and ch.y-p.y>=RiffleQ.BED_COVER and ch.x<-.13,"foot stays in bed outside main current")
  for i in zones.size():
   if absf(p.z-float([-19.3,-14.1,-9.7][i]))<1.7:zones[i]+=1
 check(zones.all(func(n):return n>=3),"all three hydraulic shelves carry own stone fan")
 scene_world._clock=8.
 scene_world.tick(.20)
 tag="shore-r4-"
 if photos:await _stills("sun")
 farm.weather="rain";farm.weather_mode="rain"
 for j in 10:scene_world.tick(.17)
 check(scene_world.lake_water_material.get_shader_parameter("wind_strength")>1. and scene_world.water_material.get_shader_parameter("wind_strength")>1.,"same session wet-weather material state")
 if photos:await _stills("rain")
 main_view.make_current()
 print("R4_SHORE_RESULT ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame
 quit(int(failures>0))
