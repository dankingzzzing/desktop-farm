extends "res://tests/cooking_workflow.gd"


func photo(id:String)->void:
 if DisplayServer.get_name()=="headless" or "--mortar-images" not in OS.get_cmdline_user_args():return
 await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 check(frame!=null and not frame.is_empty() and frame.save_jpg(root.get_node("Farm").save_dir.path_join(id+".jpg"),.96)==OK,"actual viewport "+id)

func run()->void:
 var farm:=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(v):return str(v).begins_with("--save-dir=") and str(v).length()>11) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
  push_error("Use --test and empty --save-dir")
  quit(2)
  return
 print("K22_MORTAR_PID ",OS.get_process_id())
 farm.new_farm(false)
 farm.muted=true
 farm.minute=680.
 farm.construction.data()["levels"]["kitchen"]=2
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 var game=current_scene
 while not game._world_ready:await process_frame
 game.hud.close_modals()
 game.hud.kitchen_ui.open()
 var steps=game.hud.kitchen_ui.steps
 var stock:Dictionary=farm.inventory.duplicate(true)
 check(steps.begin_practice({"starberry":1,"moonpumpkin":1},"mortar"),"real free kitchen starts with two actual ingredients")
 if steps.sequence[steps.stage].kind=="prep":tap(steps,KEY_S)
 await process_frame
 var stove=steps.game
 tap(steps,KEY_A)
 await settle(stove)
 var art=stove.tools
 var cam:Camera3D=stove.worktop.camera
 check(-cam.global_basis.z.dot(Vector3.UP)<-.95,"operator looks into the deep stone vessel")
 for p:Vector3 in [Vector3(0.,.36,-1.64),Vector3(-.85,.52,.46),Vector3(2.94,.26,.61)]:
  var screen:Vector2=stove.worktop.screen(p)
  check(Rect2(Vector2.ZERO,stove.view.size).has_point(screen) and stove.worktop.surface(screen,p.y).distance_to(p)<.001,"spice / mortar / prep board remain visible and pickable")
 check(art.installed.size()==2 and art._ground_shapes.is_empty(),"zero strokes: two distinct intact pieces")
 await photo("mortar-01-whole")
 for i in range(1,7):
  advance(stove,.51)
  tap(steps,KEY_SPACE)
  await settle(stove)
  check(stove.state.moves==i,"real stroke "+str(i))
  for slot:int in art.installed:
   var id:String=art.ingredient_ids[slot]
   var stage_id:=2 if i>=5 else (1 if i>=3 else 0)
   check(art.ingredients[slot].visible==(stage_id==0),"whole only until broken "+id)
   if stage_id>0:
    var shape:Node3D=art._ground_shapes[slot]
    check(shape.get_meta("produce")==id and shape.get_meta("grind_stage")==stage_id,"right crop & grind "+id)
    check(shape.get_child_count()==1 and shape.get_child(0).mesh.get_surface_count()==1,"one rendered batch "+id)
  if i==3:await photo("mortar-02-coarse")
  if i==6:await photo("mortar-03-ground")
 tap(steps,KEY_ENTER)
 check(steps.waiting and steps.visual_finish.starberry.mash==1. and steps.visual_finish.moonpumpkin.mash==1.,"both presses carried through actual station receipt")
 tap(steps,KEY_ENTER)
 await process_frame
 var plate=steps.game
 var places:=[Vector2(-.32,.13),Vector2(.34,.10),Vector2(-.08,-.35)]
 for i in plate.items.size():
  var id:String=plate.items[i]
  if id!="leaf":
   check(plate.dishes[i].get_meta("produce")==id and plate.dishes[i].get_meta("grind_stage")==2,"actual plated geometry for "+id)
  var target:=Vector3(plate.DISH.x+places[i].x,plate._plate_floor(),plate.DISH.z+places[i].y)
  plate._pick(plate.spot(i))
  plate._drop(plate.worktop.screen(target))
  await create_timer(.14).timeout
  check(plate.landed.has(i),"manual placement on plate "+id)
 tap(steps,KEY_ENTER)
 await create_timer(1.1).timeout
 check(steps.waiting and plate._closeup,"actual service camera")
 await photo("mortar-04-served")
 steps.cancel()
 # Test a new portion entering after a previous portion is fully mashed.
 check(steps.begin_practice({"carrot":1,"tomato":1},"mortar"),"second working practice kitchen")
 if steps.sequence[steps.stage].kind=="prep":tap(steps,KEY_S)
 await process_frame
 stove=steps.game
 stove._seat_ingredient(0)
 for i in 6:
  advance(stove,.51)
  tap(steps,KEY_SPACE)
  await settle(stove)
 stove._seat_ingredient(1)
 stove.tools.update(stove.state)
 var states:Dictionary=stove.tools.finish_states(stove.state)
 check(states[stove.tools.ingredient_ids[0]].mash==1. and states[stove.tools.ingredient_ids[1]].mash==0.,"late ingredient never inherits six previous strokes")
 check(stove.tools._ground_shapes.size()==1 and stove.tools.ingredients[1].visible,"fresh piece remains intact beside older paste")
 steps.cancel()
 check(farm.inventory==stock and farm.kitchen_data.is_empty(),"no payout or ingredients reserved on a practice save")
 print("K22_MORTAR ",total-failed,"/",total)
 quit(int(failed>0))
