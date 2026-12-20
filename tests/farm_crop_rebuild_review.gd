extends "res://tests/farm_field_art_review.gd"
## Deliberately inherits the original gallery's cameras, lighting, plot and
## .38/.63/1.0 crops to make before/after images comparable at the same angle.
## --crop-rebuild-photos captures real frames; omit it for headless validation.
const SAMPLE_STAGES:Array[float]=[.12,.38,.63,1.]
const GIANT_CROPS:=["pumpkin","moonpumpkin","corn","tomato","strawberry"]
const SURFACE_MARGIN:=1.45

func _initialize()->void:
 print("CROP_REBUILD_PID ",OS.get_process_id())
 create_timer(195.).timeout.connect(func():quit(90))
 call_deferred("run")

func draw_contract(crop:String, stage:float, near_mode:bool, alt:=false)->void:
 main_view.size=7. if near_mode else 13.
 garden.tick(Vector4.ZERO)
 var root_bed:Node3D=garden.beds[STUDY_PLOT]
 var visible_pieces:int=0
 var bounds_finite:=true
 var bed:=point(STUDY_PLOT)
 var vertices:int=0
 var read_renderer:=DisplayServer.get_name()!="headless"
 if not read_renderer:
  # The dummy rendering server cannot round-trip transforms. Exercise the
  # shipping placement method in headless and the true batches in Vulkan.
  var poses:Array[Transform3D]=garden._planting(STUDY_PLOT,crop,stage,bool(farm.plots[STUDY_PLOT].giant))
  bounds_finite=not poses.is_empty()
  for tr:Transform3D in poses:
   var center:=root_bed.to_global(tr.origin)
   if not tr.is_finite() or absf(center.x-bed.x)>SURFACE_MARGIN or absf(center.z-bed.z)>SURFACE_MARGIN or absf(center.y-bed.y)>3.:
    bounds_finite=false
 for piece:MultiMeshInstance3D in root_bed.find_children("*","MultiMeshInstance3D",true,false):
  if not piece.is_visible_in_tree():continue
  var batch:=piece.multimesh
  if batch==null or batch.mesh==null or batch.instance_count<=0:
   bounds_finite=false;continue
  var mesh:=batch.mesh
  var aabb:=mesh.get_aabb()
  if (not aabb.position.is_finite() or not aabb.size.is_finite() or
   aabb.size.x<0. or aabb.size.y<0. or aabb.size.z<0. or aabb.size.length_squared()<1e-10):
   bounds_finite=false;continue
  visible_pieces+=1
  for s in mesh.get_surface_count():vertices+=mesh.surface_get_array_len(s)*batch.instance_count
  if not read_renderer:continue
  for i in batch.instance_count:
   var tr:=piece.global_transform*batch.get_instance_transform(i)
   var center:=tr*aabb.get_center()
   if not tr.is_finite() or not center.is_finite() or absf(center.x-bed.x)>SURFACE_MARGIN or absf(center.z-bed.z)>SURFACE_MARGIN or absf(center.y-bed.y)>3.:
    bounds_finite=false
 check(visible_pieces>0 and vertices>0 and bounds_finite,"%s%s %d%% %s has finite instances within actual bed (%d parts, %d vertices)"%[crop," large or colored" if alt else "",roundi(stage*100),"near" if near_mode else "far",visible_pieces,vertices])

func check_lod_gallery()->void:
 for crop:String in CATALOG.DATA:
  for stage:float in SAMPLE_STAGES:
   crop_at(STUDY_PLOT,crop,stage)
   garden.refresh()
   draw_contract(crop,stage,true)
   draw_contract(crop,stage,false)
  crop_at(STUDY_PLOT,crop,1.)
  farm.plots[STUDY_PLOT]["variant"]="ivory"
  farm.plots[STUDY_PLOT]["giant"]=crop in GIANT_CROPS
  garden.refresh()
  draw_contract(crop,1.,true,true)
  draw_contract(crop,1.,false,true)
 crop_at(STUDY_PLOT,"",0.)
 garden.refresh()

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2);return
 photos=flags.has("--crop-rebuild-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 tag="crop-rebuild-"
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=360;farm.seeds=36;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 if not farm.save_game():quit(4);return
 root.mode=Window.MODE_WINDOWED
 root.size=LENS if photos else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);hud=game.hud;hud.hide()
 garden=game.world.garden;bin=game.world.homestead.compost_yard
 main_view=root.get_camera_3d()
 lens=Camera3D.new();lens.cull_mask=main_view.cull_mask;game.add_child(lens)
 check((lens.cull_mask & 128)==0,"copy the player camera's render layers")
 await settle(6)
 # Replay the same preceding test clock and fixtures with photos suppressed,
 # so old and new images show the same light, soil and camera.
 var was_photos:=photos
 photos=false
 await test_bin()
 photos=was_photos
 await test_composition(SAMPLE_STAGES)
 check_lod_gallery()
 main_view.make_current()
 print("CROP_REBUILD_RESULT ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
