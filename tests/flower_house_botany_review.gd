extends SceneTree
## Optional --flower-house-photos writes four fixed-camera stages per plant.
## Always use an empty isolated save. Real G menu, sow, clock, and sell.
var checks:=0
var failures:=0
var farm:Node
var game:Node3D
var studio:PanelContainer
var directory:=""
var lens:Camera3D

func _initialize() -> void:
 print("FLOWER_BOTANY_PID ",OS.get_process_id())
 create_timer(180.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,note:String) -> void:
 checks+=1
 if not ok:
  failures+=1
  push_error(note)
 print("BOTANY ",ok," ",note)

func press(target:String) -> bool:
 var node:=studio.find_child(target,true,false) as Button
 if not is_instance_valid(node) or not node.is_visible_in_tree() or node.disabled:return false
 node.pressed.emit()
 return true

func photo(plant:String,stage:int) -> void:
 if directory.is_empty():return
 for i in 6:await process_frame
 await RenderingServer.frame_post_draw
 var pixels:=root.get_texture().get_image()
 check(pixels.save_jpg(directory.path_join("flower-house-%s-%d.jpg"%[plant,stage]),.93)==OK,"Vulkan photograph %s/%d"%[plant,stage])

func get_batch() -> MeshInstance3D:
 var house:Node3D=game.decorating.greenhouse
 return house.get_node_or_null("NurseryPlants") as MeshInstance3D if is_instance_valid(house) else null

func inspect(batch:MeshInstance3D,kind:String,stage:int) -> Dictionary:
 if not is_instance_valid(batch):
  check(false,"shipping nursery batch exists %s/%d"%[kind,stage])
  return {}
 var mesh:=batch.mesh
 var pts:=mesh.get_faces()
 var bad:=0
 for i in range(0,pts.size(),3):
  if (pts[i+1]-pts[i]).cross(pts[i+2]-pts[i]).length_squared()<1.e-18:bad+=1
 var box:=mesh.get_aabb()
 var work:=int(pts.size()/3.0)
 print("BOTANY_SAMPLE ",kind," stage=",stage," triangles=",work," bounds=",box)
 check(mesh.get_surface_count()==1 and work<=5700 and bad==0,"one bounded non-degenerate draw batch %s/%d"%[kind,stage])
 check(absf(box.position.y-.88)<.004 and box.end.y<1.60 and box.position.z>-.65 and box.end.z<.65,"petals, roots and leaves stay in rack and clear roof %s/%d"%[kind,stage])
 return {"key":hash(pts),"top":box.end.y,"count":work}

func run() -> void:
 farm=root.get_node("Farm")
 var args:=OS.get_cmdline_user_args()
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.dir_exists_absolute(slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2)
  return
 root.size=Vector2i(1360,900)
 if DisplayServer.get_name()!="headless" and args.has("--flower-house-photos"):directory=slot
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.muted=true;farm.coins=9000;farm.seeds=100;farm.minute=680.
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 studio=game.building_editor.yard
 var key:=InputEventKey.new()
 key.keycode=KEY_G
 key.pressed=true
 game._input(key)
 await process_frame
 check(studio.is_visible_in_tree() and game.building_editor.active,"real G opens the production nursery entry")
 studio.switch(4)
 await process_frame
 var garden:=Vector2.INF
 for z in range(12,21):
  for x in range(-13,16):
   var at:=Vector2(x,z)
   if farm.journey.placement_reason("glasshouse",at)=="":
    garden=at
    break
  if garden.is_finite():break
 if not garden.is_finite():
  check(false,"legitimate placement space")
  quit(1)
  return
 var nursery:RefCounted=farm.yard.nursery
 check(farm.journey.place("glasshouse",garden),"place a real single nursery on the world")
 nursery.state().album.daisy=8
 check(nursery.upgrade()=="" and nursery.upgrade()=="" and nursery.state().level==3,"same grade III enclosure for all stages, through existing upgrades")
 studio.catalog.refresh()
 await process_frame
 if not directory.is_empty():
  var source:Camera3D=game.world.camera
  var house:Node3D=game.decorating.greenhouse
  lens=Camera3D.new()
  game.add_child(lens)
  lens.projection=Camera3D.PROJECTION_ORTHOGONAL
  lens.size=2.06
  lens.cull_mask=source.cull_mask
  if args.has("--flower-house-closeup"):
   # Put the documentary camera through the real doorway into the aisle;
   # the glass, rose frame, pots and lighting are never hidden or replaced.
   lens.size=1.13
   lens.look_at_from_position(house.to_global(Vector3(-.33,1.70,.618)),house.to_global(Vector3(.57,1.13,-.09)),Vector3.UP)
  else:lens.look_at_from_position(house.to_global(Vector3(2.02,1.67,1.75)),house.to_global(Vector3(.52,1.09,-.08)),Vector3.UP)
  lens.make_current()
 var identities:Dictionary={}
 var height:Array[float]=[]
 for kind:String in ["daisy","poppy","iris"]:
  check(get_batch()==null and not game.decorating.greenhouse.has_node("ReadyFlowers"),"empty stage shows only soil and shell")
  if lens:game.hud.hide();studio.hide()
  await photo(kind,0)
  if lens:game.hud.show();studio.show()
  var species:Dictionary=nursery.FLOWERS[kind]
  var coins:int=farm.coins
  var seeds:int=farm.seeds
  check(press("Sow_"+kind) and nursery.phase()==1 and farm.seeds==seeds-int(species.seeds) and farm.coins==coins,"real button charges existing seed price "+kind)
  var previous:=0
  for stage in range(1,4):
   if stage>1:
    farm.active_seconds+=float(species.seconds)*.5+.02
    nursery.tick()
   check(nursery.phase()==stage and game.decorating.greenhouse.has_node("ReadyFlowers")== (stage==3),"existing plant phase drives visuals "+kind+"/"+str(stage))
   var shape:=inspect(get_batch(),kind,stage)
   if not shape.is_empty():
    check(shape.key!=previous and not identities.has(shape.key),"true new geometry each stage and cultivar "+kind+"/"+str(stage))
    previous=shape.key
    identities[shape.key]=true
    if stage==3:height.append(shape.top)
   if lens:game.hud.hide();studio.hide()
   await photo(kind,stage)
   if lens:game.hud.show();studio.show()
  studio.catalog.refresh()
  await process_frame
  check(press("PickFlowers") and farm.coins==coins+3*int(species.coins) and nursery.phase()==0,"original mature payout and no leftover plant mesh "+kind)
 if height.size()==3:
  check(height[0]+.20<height[1] and height[1]+.02<height[2],"camera-independent mature silhouettes: low daisy, high poppy, tallest iris")
 print("FLOWER_BOTANY_RESULT ",checks-failures,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
