extends SceneTree

const Layout=preload("res://scripts/ranch_layout.gd")
const OUTPOST:="warehouse_pasture"
var farm: Node
var game: Node3D
var layout: RefCounted
var checks:=0
var failures:=0

func _initialize() -> void:
 create_timer(108.).timeout.connect(func():quit(3))
 call_deferred("run")

func check(ok: bool,caption: String) -> void:
 checks+=1
 if ok:return
 failures+=1
 push_error(caption)

func _load_scene() -> void:
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 layout=game.world.buildings

func _key(code: Key) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.physical_keycode=code
 event.pressed=true
 Input.parse_input_event(event)
 var released:=event.duplicate() as InputEventKey
 released.pressed=false
 Input.parse_input_event(released)
 Input.flush_buffered_events()

func _mouse(point: Vector2,pressed: bool) -> void:
 var event:=InputEventMouseButton.new()
 event.position=point
 event.global_position=point
 event.button_index=MOUSE_BUTTON_LEFT
 event.pressed=pressed
 event.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
 root.push_input(event,true)

func _move_pointer(from: Vector2,to: Vector2) -> void:
 var event:=InputEventMouseMotion.new()
 event.position=to
 event.global_position=to
 event.relative=to-from
 event.button_mask=MOUSE_BUTTON_MASK_LEFT
 root.push_input(event,true)

func _check_position(id: String,delta: Vector2) -> bool:
 return layout.check(id,delta,game.residents).has("shift")

func _find_space(id: String) -> Vector2:
 var center: Vector2=layout.footprint(id).get_center()
 for point in [Vector2(39.,8.),Vector2(29.,20.),Vector2(4.,19.),Vector2(1.,-18.)]:
  var delta: Vector2=(point-center).snapped(Vector2.ONE*.5)
  if _check_position(id,delta):return delta
 for x in range(36,-28,-2):
  for z in range(21,-25,-2):
   var delta: Vector2=(Vector2(x,z)-center).snapped(Vector2.ONE*.5)
   if delta.length()>4. and _check_position(id,delta):return delta
 return Vector2.INF

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  push_error("Pass --test and an empty --save-dir.")
  quit(2)
  return
 preload("res://tests/established_farm.gd").prepare(farm)
 var old: Dictionary=farm.save_snapshot()
 old.progress_data.erase("building_offsets")
 check(farm._write_save(old,"farm.json") and farm.load_game(false),"load a save created before building positions existed")
 farm.coins=6500
 farm.lots.add("wheat",9)
 farm.lots.add("carrot",4)
 check(farm.campaign.finish(0,0) and farm.fields.unlock(farm.fields.EXTENSION) and farm.outposts.develop(OUTPOST),"prepare the field and the goat outpost")
 check(farm.buy("milk_goat"),"adopt a goat for the outpost")
 var goat_id: int=farm.animals.back().id
 check(farm.outposts.move(goat_id,OUTPOST),"assign the goat to the outpost")
 var plot: Dictionary=farm.plots[0]
 plot.merge({"crop":"carrot","progress":.54,"watered":false,"moisture":0.,"weeds":true,"weed_mask":1},true)
 var decor_point:=Layout.FARM_RECT.get_center()
 farm.progress_data.decor=[{"id":770,"key":"flowers","x":decor_point.x,"z":decor_point.y,"yaw":.2}]
 await _load_scene()
 check(layout.sites.size()==15 and layout.displacement("farm")==Vector3.ZERO,"the original world has 15 movable groups and uses the authored coordinates")
 var editor: CanvasLayer=game.building_editor
 var entry: Dictionary=game.world.gates.entries.filter(func(gate):return gate.zone=="farm")[0]
 var gate_at: Vector3=entry.centre
 var start_plot: Vector3=game.world.plot_position(0)
 var original_soil: Vector3=game.world.garden._soil_beds[0].global_position
 var plot_state: Dictionary=farm.plots[0].duplicate(true)
 var hazard: Dictionary=game.world.garden.care_targets[0][0]
 var care_box: AABB=hazard.box
 var original_decor: Vector3=game.decorating.nodes[770].position

 _key(KEY_F9)
 check(editor.active and farm.paused and not game.field_control.active,"the shortcut starts the editor and pauses farming")
 editor._locate(1)
 check(editor.selected=="farm" and editor.ghost.get_child_count()>12,"a garden blueprint uses the live fence and crop geometry")
 for i in 5:_key(KEY_D)
 check(editor.placement.has("error") and editor._shape.get_shader_parameter("tint")==editor.RED,"an obstructed keyboard destination renders red")
 _key(KEY_ENTER)
 check(layout.displacement("farm")==Vector3.ZERO and game.world.plot_position(0)==start_plot and farm.plots[0]==plot_state,"committing a red destination leaves the garden in place")
 var restored_soil:=game.world.garden._soil_beds[0] as MeshInstance3D
 check(restored_soil!=null and restored_soil.mesh!=null and restored_soil.is_visible_in_tree(),"failed placement restores the source soil mesh")
 _key(KEY_D)
 check(editor.placement.has("shift") and editor._shape.get_shader_parameter("tint")==editor.BLUE,"a clear keyboard destination renders blue")
 _key(KEY_ESCAPE)
 check(editor.active and layout.displacement("farm")==Vector3.ZERO,"Escape cancels the preview")
 _key(KEY_D)
 var save_path: String=farm.save_dir
 farm.save_dir=save_path.path_join("missing/path")
 _key(KEY_ENTER)
 check(layout.displacement("farm")==Vector3.ZERO and game.decorating.nodes[770].position==original_decor and not farm.progress_data.has(layout.SAVE_KEY),"failed save rolls back building and decoration state")
 farm.save_dir=save_path
 _key(KEY_D)
 _key(KEY_ENTER)
 var garden_shift: Vector3=layout.displacement("farm")
 check(is_equal_approx(garden_shift.x,.5) and farm.plots[0]==plot_state,"valid keyboard placement keeps crop, growth and care data")
 check(game.world.plot_position(0).is_equal_approx(start_plot+garden_shift) and game.world.garden._soil_beds[0].global_position.is_equal_approx(original_soil+garden_shift),"both the visual bed and the usable plot position move")
 check(entry.centre.is_equal_approx(gate_at+garden_shift) and game.field_control.pens.farm.position.is_equal_approx(Layout.FARM_RECT.position+Vector2(garden_shift.x,garden_shift.z)),"the gate and fencing collision follow the garden")
 check(game.world.garden.care_hit(care_box.get_center()+garden_shift+Vector3.UP*2.,Vector3.DOWN).get("plot")==0,"crop hazards can be picked at the new location")
 check(is_equal_approx(game.decorating.nodes[770].position.x,original_decor.x+garden_shift.x),"a placed decoration travels inside the garden")

 var goat: Node3D=game.residents.get_node("Animal_%d"%goat_id)
 var goat_at:=goat.position
 var goat_goal: Vector3=goat._goal
 var trough: Dictionary=game.world.facility_footprints(OUTPOST)[0]
 var trough_at: Vector2=trough.position
 var sign_at: Vector3=game.world.outpost_view.service_position(OUTPOST)
 var outpost_center: Vector2=layout.footprint(OUTPOST).get_center()
 game._camera_target=game.world.walk_position(outpost_center)
 game._camera_size=21.
 game._pan=Vector3.ZERO
 game._update_camera()
 await process_frame
 var camera: Camera3D=game.world.camera
 var mouse_start:=camera.unproject_position(game.world.walk_position(outpost_center))
 var mouse_blocked:=camera.unproject_position(game.world.walk_position(outpost_center+Vector2(2.5,0)))
 var mouse_end:=camera.unproject_position(game.world.walk_position(outpost_center+Vector2(.5,0)))
 check(editor._pick(mouse_start)==OUTPOST,"the projected outpost footprint can be picked")
 _mouse(mouse_start,true)
 check(editor.selected==OUTPOST,"mouse picks the outpost from the world")
 await create_timer(editor.HOLD_SECONDS+.12).timeout
 check(editor._dragging,"holding the mouse starts drag mode")
 _move_pointer(mouse_start,mouse_blocked)
 check(editor.placement.has("error") and editor._shape.get_shader_parameter("tint")==editor.RED,"dragging over the next pasture turns the blueprint red")
 _mouse(mouse_blocked,false)
 check(layout.displacement(OUTPOST)==Vector3.ZERO and goat.position==goat_at,"releasing the mouse on a conflict leaves the pasture and goat in place")
 _mouse(mouse_start,true)
 await create_timer(editor.HOLD_SECONDS+.12).timeout
 _move_pointer(mouse_start,mouse_end)
 _mouse(mouse_end,false)
 var outpost_shift: Vector3=layout.displacement(OUTPOST)
 check(is_equal_approx(outpost_shift.x,.5) and goat.position.is_equal_approx(goat_at+outpost_shift) and goat._goal.is_equal_approx(goat_goal+outpost_shift),"release moves the outpost, goat and its current goal")
 check(goat.pasture==game.world.animal_bounds(OUTPOST,goat.radius) and trough.position.is_equal_approx(trough_at+Vector2(outpost_shift.x,outpost_shift.z)),"the goat's enclosure and trough follow the pasture")
 check(game.world.outpost_view.service_position(OUTPOST).is_equal_approx(sign_at+outpost_shift) and farm.outposts.habitat(goat.data)==OUTPOST,"the developed site keeps its care chest, unlock and assigned animal")
 var new_trough_position: Vector3=trough.node.global_position
 check(game.world.care_at(new_trough_position)=="feed","the relocated trough is interactable")

 var eggs: Dictionary=game.world.nests.slots.filter(func(slot):return slot.type=="chicken")[0]
 var nest_hit: Vector3=eggs.position
 var hen: Node3D=game.residents.get_children().filter(func(actor):return actor.data.type=="chicken")[0]
 var hen_at:=hen.position
 check(layout.commit("poultry",Vector2(-.5,-.5),game).has("shift"),"the main chicken enclosure can also move")
 var chicken_shift: Vector3=layout.displacement("poultry")
 check(hen.position.is_equal_approx(hen_at+chicken_shift) and game.world.nests.hit(nest_hit+chicken_shift+Vector3.UP*3.,Vector3.DOWN).get("type")=="chicken","chickens and egg collection move together")

 var site:="east_pasture"
 check(layout.commit(site,Vector2(.5,0),game).has("shift") and not farm.outposts.is_developed(site) and game.world.outpost_view.sites[site].brush.visible,"moving an undeveloped ranch preserves its unlock and brush")
 var pond: Vector2=Layout.POND_CENTRE
 var pond_shift: Vector2=pond-layout.sites.warehouse.rect.get_center()
 check(layout.check("warehouse",pond_shift,game.residents).has("error") and layout.check("warehouse",Vector2(116.,0),game.residents).has("error"),"water and off-map placements are rejected")
 for id in ["warehouse","farmhouse"]:
  var target:=_find_space(id)
  check(target.is_finite(),"a usable relocation exists for "+id)
  if target.is_finite():check(layout.commit(id,target,game).has("shift"),"place "+id+" on the full map")
 var warehouse_shift: Vector3=layout.displacement("warehouse")
 check(warehouse_shift!=Vector3.ZERO and game.world.get_node("FarmWarehouse").position.is_equal_approx(game.world.ground_position(Layout.WAREHOUSE)+warehouse_shift),"the warehouse uses the relocated structure")

 _key(KEY_F9)
 check(not editor.active and game.field_control.active and not farm.paused,"closing edit mode restores normal controls and time")
 game.field_control.position=game.world.plot_position(0)+Vector3(.32,0,0)
 check(game.field_control.tend(0,"water"),"normal field controls can water the relocated crop")
 check(farm.save_game() and farm.load_game(false),"save and load moved groups")
 await _load_scene()
 check(layout.displacement("farm").is_equal_approx(garden_shift) and game.world.plot_position(0).is_equal_approx(start_plot+garden_shift) and farm.plots[0].watered,"the garden, crop state and watering survive a scene rebuild")
 check(layout.displacement(OUTPOST).is_equal_approx(outpost_shift) and farm.outposts.habitat(farm.get_animal(goat_id))==OUTPOST,"the outpost and resident assignment survive a scene rebuild")
 check(game.world.get_node("FarmWarehouse").position.is_equal_approx(game.world.ground_position(Layout.WAREHOUSE)+warehouse_shift),"the warehouse location survives reopening")
 print("BUILDING MOVES checks=",checks," failures=",failures)
 await create_timer(.35).timeout
 quit(0 if failures==0 else 1)
