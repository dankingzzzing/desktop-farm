extends "res://tests/first_person_walk.gd"

# The fixture changes only an empty --test slot. Inputs are delivered through the
# normal game handler, not by directly invoking gestures or simulating receipts.
var before_version:=false
var pictures:=false
var movie:=false
var folder:=""
var frames_written:=0
var watched:Array[String]=[]

func _initialize()->void:
 create_timer(160.).timeout.connect(func():quit(90))
 call_deferred("run")

func snap(label:String)->void:
 if not pictures:return
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 check(image!=null and not image.is_empty() and image.save_png(folder.path_join(label+".png"))==OK,"render "+label)

func series(label:String,total:int,shot:int)->void:
 var initial_camera:=camera.global_transform
 for tick in total:
  field.step(Vector2.ZERO,1./60.)
  if movie:
   game.action_feedback._process(1./60.)
   game.harvest_fx._process(1./60.)
  if tick==shot:
   if not before_version:work_frame(label)
   await snap(label)
  if movie and tick%3==0:
   await RenderingServer.frame_post_draw
   var image:=root.get_texture().get_image()
   if not image or image.save_png(folder.path_join("frame-%04d.png"%frames_written))!=OK:
    check(false,"movie frame")
   frames_written+=1
 check(camera.global_transform.is_equal_approx(initial_camera),"no camera movement on "+label)

func target_plot()->void:
 aim(game.world.plot_position(0)+Vector3.UP*.18)

func target_action(kind:String)->bool:
 var garden:Node3D=game.world.garden
 for slot:Dictionary in garden.care_targets[0]:
  if slot.kind!=kind:continue
  var target:AABB=slot.box
  var at:Vector3=target.get_center()+game.world.buildings.displacement(preload("res://scripts/ranch_layout.gd").field_building(0))
  aim(at)
  if field._interactable.get("kind")=="care" and field._interactable.get("hazard")==kind:return true
 return false

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(x):return str(x).begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")) or FileAccess.file_exists(farm.save_dir.path_join("farm.backup.json")):
  quit(2);return
 before_version="--work-baseline" in args
 pictures="--photos" in args and DisplayServer.get_name()!="headless"
 movie=pictures and "--movie" in args
 folder=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and folder.is_empty():quit(4);return
 print("WORK_FIXTURE_PID ",OS.get_process_id()," baseline=",before_version)
 farm.muted=true
 farm.weather="sun"
 farm.weather_mode="sun"
 farm.minute=670.
 var comp:Dictionary=farm.compost.settings()
 comp.fertilizer=2
 farm.compost.setup(farm,comp)
 game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
 root.add_child(game);current_scene=game
 while not game._world_ready:await process_frame
 game.set_process(false)
 farm.set_process(false)
 game.set_process_input(false)
 if movie:
  game.action_feedback.set_process(false)
  game.harvest_fx.set_process(false)
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1280,800)
 for i in 4:await process_frame
 field=game.field_control;camera=game.world.camera
 game._update_camera()
 press(KEY_C)
 stand(11.20,-2.)
 target_plot()
 check(field.first_person.active and field._interactable.get("id")==0,"normal first-person plot reticle")
 var gestures=field.avatar.gestures
 var inv:int=farm.inventory.get("carrot",0)
 click(MOUSE_BUTTON_LEFT)
 check(gestures.kind=="harvest" and field._pending.is_valid(),"left click begins delayed harvest")
 stepping(Vector2.ZERO,10)
 check(farm.inventory.get("carrot",0)==inv,"reach does not invent a reward")
 click(MOUSE_BUTTON_LEFT)
 await series("01-harvest",31,14)
 check(farm.inventory.get("carrot",0)>inv and farm.plots[0].crop=="" and not field._pending.is_valid(),"only original harvest committed")
 var seeds:int=farm.seeds
 target_plot();press(KEY_E)
 check(gestures.kind=="seed" and farm.plots[0].crop==farm.selected_crop and farm.seeds==seeds-1,"E uses one selected seed")
 await series("02-sow",38,19)
 target_plot();click(MOUSE_BUTTON_RIGHT)
 check(farm.plots[0].get("gene_compost",false) and farm.compost.settings().fertilizer==1,"real compost spent once")
 check(gestures.kind==("gather" if before_version else "compost"),"compost gesture follows receipt")
 await series("03-dress",46,22)
 target_plot()
 check(not field.first_person._dress_plot() and farm.compost.settings().fertilizer==1,"failed repeat dressing cannot spend or animate")
 press(KEY_E)
 check(gestures.kind=="water" and farm.plots[0].watered,"actual water")
 await series("04-pour",50,24)
 for hazard:String in ["weed","pest"]:
  farm.plots[0]["weeds" if hazard=="weed" else "pests"]=true
  farm.plots[0][hazard+"_mask"]=1
  farm.changed.emit()
  game.world.garden.refresh()
  var hit:=target_action(hazard)
  check(hit,"actual "+hazard+" under reticle")
  if hit:
   press(KEY_E)
   check(gestures.kind==("gather" if before_version else hazard) and farm.plots[0][hazard+"_mask"]==0,"real "+hazard+" cleared")
   await series("05-"+hazard,46,25)
 check(gestures.kind.is_empty(),"hands settle")
 if not before_version:
  await extra()
 game.queue_free()
 await process_frame
 await process_frame
 print("J14_HANDWORK ",checks-failures,"/",checks," FRAME_COUNT ",frames_written)
 quit(int(failures>0))

func work_frame(label:String)->void:
 var gesture=field.avatar.gestures
 if label=="04-pour":
  check(gesture.watering and gesture.watering.is_visible_in_tree(),"original teapot and real droplets retained")
  return
 var w=gesture.work
 check(is_instance_valid(w) and w.is_visible_in_tree() and w._tool.is_visible_in_tree(),"held physical tool: "+label)
 if not is_instance_valid(w):return
 var nearest:=100.
 var min_centre:=100.
 var meshes:=0
 var half_fov:=tan(deg_to_rad(camera.fov*.5))
 for mesh:MeshInstance3D in w._tool.find_children("*","MeshInstance3D",true,false):
  if not mesh.is_visible_in_tree() or not mesh.mesh:continue
  meshes+=1
  var bound:=mesh.get_aabb()
  var x0:=INF;var x1:=-INF;var y0:=INF;var y1:=-INF
  for c in 8:
   var p:Vector3=camera.to_local(mesh.to_global(bound.get_endpoint(c)))
   nearest=minf(nearest,-p.z)
   var denom:=maxf(.0001,-p.z*half_fov)
   x0=minf(x0,p.x/denom);x1=maxf(x1,p.x/denom)
   y0=minf(y0,p.y/denom);y1=maxf(y1,p.y/denom)
  var clearance:=Vector2(maxf(0,maxf(x0,-x1)),maxf(0,maxf(y0,-y1))).length()
  min_centre=minf(min_centre,clearance)
  if clearance<.065:print("CENTRE_MARGIN ",label," ",mesh.name," x ",Vector2(x0,x1)," y ",Vector2(y0,y1)," wrist ",gesture._gloves[1].position," part ",mesh.get_aabb())
 check(meshes>0 and nearest>camera.near,"renderable, beyond near clip: "+label)
 check(min_centre>.065,"solid tools keep central aim clear: "+label)
 if w.mode in ["seed","compost"]:
  check(w._emitted>=3 and w._flecks.multimesh.visible_instance_count in range(1,10),"bounded stream from tool to bed: "+label)
  var stable:=true
  for i in w._emitted:stable=stable and w._starts[i].distance_to(w._land[i])>.35 and Vector2(w._land[i].x-w._goal.x,w._land[i].z-w._goal.z).length()<.25
  check(stable,"particles anchored to chosen soil: "+label)
 if w.mode=="harvest":
  check(w._confirmed and w._cargo.is_visible_in_tree() and w._cargo.get_child_count()==1,"produce shown only after harvest receipt")
  check(game.action_feedback.plucks.is_empty(),"hand harvest never launches whole bed into the eye")
 if w.mode in ["compost","weed","pest"]:
  var blobs:=0
  for e:Dictionary in game.action_feedback.effects:
   if e.node.material_override is StandardMaterial3D and e.node.material_override.albedo_color.is_equal_approx(Color("88a95d")):blobs+=1
  check(blobs==0,"hand care has no generic green blobs: "+w.mode)
 if w.mode=="pest":check(w._tool.get_node("CaughtFieldBeetle").is_visible_in_tree(),"caught asset matches field beetle")
 if w.mode=="weed":check(w._held.is_visible_in_tree(),"pulled weed uses the plot model")
 if w.mode=="seed":
  var crop_key:=str(farm.plots[0].crop)
  var ink:=w._label.material_override as StandardMaterial3D
  check(ink.albedo_color.is_equal_approx(Color(farm.CROP_DATA[crop_key].color)),"seed envelope identifies the planted crop")
  var effect_count:int=0
  for e:Dictionary in game.action_feedback.effects:
   if e.node.material_override is StandardMaterial3D and e.node.material_override.albedo_color.is_equal_approx(Color("c7a365")):effect_count+=1
  check(effect_count==0,"no duplicate generic orbital seed rain")

func extra()->void:
 var g=field.avatar.gestures
 var w=g.work
 var stock:int=farm.seeds
 var balance:int=farm.coins
 var fertilizer:int=farm.compost.settings().fertilizer
 # A reach interrupted by distance never earns produce or displays a basket prize.
 farm.plots[0].crop="carrot";farm.plots[0].progress=1.;farm.plots[0].watered=true
 farm.changed.emit();target_plot()
 var before:int=farm.inventory.get("carrot",0)
 press(KEY_E)
 stepping(Vector2.ZERO,6)
 check(g.kind=="harvest" and w.mode=="harvest" and not w._confirmed and not w._cargo.visible,"approaching shows empty basket")
 stand(7.96,-2.)
 stepping(Vector2.ZERO,18)
 check(not w._confirmed and not w._cargo.visible and farm.inventory.get("carrot",0)==before and farm.plots[0].crop=="carrot","out-of-reach commit leaves hand and inventory empty")
 stepping(Vector2.ZERO,25)
 stand(11.20,-2.);target_plot();press(KEY_E);stepping(Vector2.ZERO,5)
 press(KEY_C)
 check(not field.first_person.active and not w.is_visible_in_tree() and w._flecks.multimesh.visible_instance_count==0,"C clears all eye-layer models and dust")
 stepping(Vector2.ZERO,45)
 check(farm.inventory.get("carrot",0)>before and not w._confirmed,"switching view retains approved harvest, never resurfaces its model")
 target_plot()
 # This is a third-person transaction. The original bed seed rain remains exactly once.
 var prior:int=game.action_feedback.effects.size()
 check(field.tend(0,"seed") and farm.seeds==stock-1 and game.action_feedback.effects.size()==prior+10,"third-person seed and its original ten grains remain")
 check(not w.is_visible_in_tree() and g.kind=="seed","third-person has no camera prop")
 press(KEY_C);stand(11.20,-2.);target_plot()
 for i in 35:game.action_feedback._process(1./60.)
 farm.plots[1].crop="tomato";farm.plots[1].progress=1.;farm.changed.emit()
 var remote:int=farm.inventory.get("tomato",0)
 check(farm.harvest_plot(1) and farm.inventory.get("tomato",0)>remote and not game.action_feedback.plucks.is_empty() and g.kind.is_empty(),"background harvest keeps original world feedback even with first-person camera")

 var seeds_after:int=farm.seeds
 var read_only:bool=field.tend(0,"seed")
 check(read_only and farm.seeds==seeds_after and not w.is_visible_in_tree() and g.kind.is_empty(),"inspect-only plant result cannot show another packet")
 farm.plots[0].moisture=0.;farm.plots[0].watered=false;target_plot()
 press(KEY_E);stepping(Vector2.ZERO,10)
 check(g.kind=="water" and g.watering.is_visible_in_tree(),"water prop active before interruption")
 farm.paused=true
 game._process(1./60.)
 check(not field.first_person.active and not g.watering.is_visible_in_tree() and not w.is_visible_in_tree(),"real pause clears first-person work; no camera obstruction")
 var crop:String=farm.plots[0].crop
 var at_rest:int=farm.seeds
 press(KEY_E)
 check(farm.seeds==at_rest and farm.coins==balance and farm.compost.settings().fertilizer==fertilizer,"paused input spends nothing")
 farm.paused=false
 var stored:bool=farm.save_game()
 var reloaded:bool=farm.load_game(false,false)
 check(stored and reloaded and farm.plots[0].crop==crop and farm.seeds==at_rest and farm.coins==balance and farm.compost.settings().fertilizer==fertilizer,"isolated save/reload preserves transaction, no visual state serialized")
 check(w._models.size()==5 and not w.visible,"work rigs bounded, hidden at rest")
