extends SceneTree

# --script res://tests/kitchen_finish.gd -- --test --save-dir=<empty folder> [--art-review]
class Room extends Node3D:
 var fishing: Node3D
 var world: Dictionary={"lapidary_workshop":null}

var count:=0
var failed:=0

func _initialize() -> void:
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 count+=1
 if not ok:
  failed+=1
  push_error(label)

func capture(label: String) -> void:
 if DisplayServer.get_name()=="headless" or "--art-review" not in OS.get_cmdline_user_args():return
 await RenderingServer.frame_post_draw
 var path: String=root.get_node("Farm").save_dir.path_join(label+".png")
 check(root.get_texture().get_image().save_png(path)==OK,"saved "+label)

func run() -> void:
 var farm:=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.any(func(v):return v.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Use --test with a fresh --save-dir.")
  quit(2)
  return
 create_timer(36.).timeout.connect(func():quit(90))
 print("KITCHEN_FINISH_PID ",OS.get_process_id())
 farm.muted=true
 farm.construction.data()["levels"]["kitchen"]=3
 var room:=Room.new()
 root.add_child(room)
 var hud=load("res://scripts/hud.gd").new()
 room.add_child(hud)
 hud.build()
 hud.plot_bubbles.set_process(false)
 hud.plot_bubbles.hide()
 hud.kitchen_ui.open()
 var steps=hud.kitchen_ui.steps
 var before: Dictionary=farm.inventory.duplicate(true)
 check(steps.begin_practice({"tomato":1,"egg":1},"wok"),"tomato practice starts")
 var prep=steps.game
 prep.strike()
 await create_timer(.4).timeout
 check(prep.count==1,"actual knife divides tomato")
 prep._finish()
 steps._next()
 await create_timer(.25).timeout
 var station=steps.game
 var tools=station.tools
 var state=station.state
 var tomato: Node3D=tools.ingredients[0]
 check(tomato.get_child_count()==2 and tools.coatings[0].size()==2,"both real cut surfaces in one tray slot")
 var shader: ShaderMaterial=tools.coatings[0][0].shader
 check(is_zero_approx(shader.get_shader_parameter("toast")),"raw cut")
 await capture("tray")
 state.temperature=state.band.x+4.
 for spice in state.target_spices:
  for dose in state.target_spices[spice]:state.add_spice(spice)
 tools.pour_oil(state.doses.oil)
 station._seat_ingredient(0)
 station._seat_ingredient(1)
 state.active_time=6.
 state.heat_quality=5.2
 state.clock=6.
 state.cooked.x=.93
 state.moves=4
 tools.update(state)
 station._refresh()
 var toast: float=shader.get_shader_parameter("toast")
 check(toast>.55 and tomato.scale.y<tomato.scale.x,"tomato softens and sears")
 check(tools.egg_results().egg.mixed,"egg changed with stirring")
 station.set_process(false)
 await create_timer(.28).timeout
 await capture("stove")
 station.set_process(true)
 var grade: Dictionary=state.grade()
 station._finish()
 check(steps.visual_finish.tomato.toast==toast and steps.visual_finish.tomato.heat>.90,"finish captured at stove")
 check(state.grade()==grade,"visuals do not mutate score")
 steps._next()
 await create_timer(.27).timeout
 var plate=steps.game
 check(plate.sliced.size()==2,"both slices carried to plate")
 check(plate.worktop.world.has_node("HarvestLinen"),"linen under vessel")
 for i in 2:
  var surface: ShaderMaterial=plate.dishes[i].get_child(0).material_override
  check(is_equal_approx(surface.get_shader_parameter("toast"),toast),"same finish on served slice %d"%i)
  check(is_equal_approx(plate.dishes[i].scale.y/plate.dishes[i].scale.x,1.-float(steps.visual_finish.tomato.squeeze)),"slice keeps softness")
 var places:=[Vector2(-.41,.17),Vector2(.30,.24),Vector2(.01,-.31),Vector2(-.28,-.18)]
 for i in places.size():
  plate._pick(plate.spot(i))
  check(plate.held==i,"pick portion %d"%i)
  var target:=Vector3(plate.DISH.x+places[i].x,plate._plate_floor(),plate.DISH.z+places[i].y)
  plate._drop(plate.worktop.screen(target))
  check(plate.landed.has(i),"drop portion %d"%i)
  await create_timer(.14).timeout
 check(plate._score()==100,"all food types, no geometry scoring changes")
 await create_timer(.21).timeout
 await capture("setting")
 plate.confirm()
 await create_timer(1.10).timeout
 await capture("dish")
 steps.cancel()
 check(steps.begin_practice({"beef":1,"carrot":1,"egg":1},"pan"),"fresh pan")
 check(steps.visual_finish.is_empty() and steps.cuts_for_plate.is_empty(),"no stale effects or cuts")
 steps.stage=steps.sequence.size()-2
 steps._show_stage()
 station=steps.game
 state=station.state
 tools=station.tools
 station._seat_ingredient(0)
 state.cooked.x=.82
 state.scorch=.53
 tools.update(state)
 check(tools.steaks.get_node("FaceA").visible and not tools.steaks.get_node("FaceB").visible,"single cooked face")
 station._seat_ingredient(1)
 station._seat_ingredient(2)
 tools.update(state)
 var late: Dictionary=tools.finish_states(state)
 check(is_zero_approx(late.carrot.heat) and is_zero_approx(late.carrot.charred),"new food starts raw")
 check(is_zero_approx(tools.egg_results().egg.charred),"egg does not inherit pre-existing scorch")
 check(late.beef.charred>0.,"first portion keeps scorch")
 state.cooked.y=.43
 tools.update(state)
 check(tools.steaks.get_node("FaceB").visible,"second side updates independently below first")
 check(tools.finish_states(state).carrot.heat>0.,"new carrot cooks on second side")
 steps.cancel()
 check(steps.begin_practice({"tomato":1,"duck_egg":1},"mix"),"cold mixing starts")
 steps.stage=steps.sequence.size()-2
 steps._show_stage()
 station=steps.game
 station._seat_ingredient(0)
 station._seat_ingredient(1)
 state=station.state
 state.moves=5
 state.cooked.x=1.
 station.tools.update(state)
 var egg: Dictionary=station.tools.egg_results().duck_egg
 check(egg.mixed and is_zero_approx(egg.readiness),"cold stirring mixes egg without setting it")
 var cold: Dictionary=station.tools.finish_states(state).tomato
 check(is_zero_approx(cold.toast) and cold.glaze>.6 and is_zero_approx(cold.squeeze),"cold dressing gives gloss, not browning")
 steps.cancel()
 check(before==farm.inventory,"no inventory mutation")
 room.queue_free()
 await process_frame
 print("KITCHEN_FINISH ",count-failed,"/",count)
 quit(int(failed>0))
