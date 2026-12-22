extends SceneTree

const Yard=preload("res://scripts/farm_yard.gd")
const Layout=preload("res://scripts/ranch_layout.gd")
var farm: Node
var game: Node3D
var studio: PanelContainer
var total:=0
var failed:=0
var capture_dir:=""

func _initialize() -> void:
 create_timer(140.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok: bool,label: String) -> void:
 total+=1
 if not ok:
  printerr("STUDIO_FAIL ",label)
  failed+=1

func _key(code: Key,ctrl: bool=false) -> void:
 var event:=InputEventKey.new()
 event.keycode=code
 event.physical_keycode=code
 event.pressed=true
 event.ctrl_pressed=ctrl
 root.push_input(event,true)
 var release:=event.duplicate() as InputEventKey
 release.pressed=false
 root.push_input(release,true)

func _mouse(p: Vector2,down: bool) -> void:
 var event:=InputEventMouseButton.new()
 event.button_index=MOUSE_BUTTON_LEFT
 event.position=p
 event.global_position=p
 event.pressed=down
 event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
 root.push_input(event,true)

func _screen(p: Vector2) -> Vector2:
 return game.world.camera.unproject_position(game.world.walk_position(p))

func _click(p: Vector2) -> void:
 _mouse(p,true)
 _mouse(p,false)

func _shot(label: String) -> void:
 if capture_dir.is_empty():return
 for i in 8:await process_frame
 await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 check(frame!=null and frame.save_jpg(capture_dir.path_join(label+".jpg"),.93)==OK,"capture "+label)

func _space() -> Vector2i:
 for origin in [Vector2i(-1,21),Vector2i(10,12),Vector2i(14,-25),Vector2i(9,25),Vector2i(25,17)]:
  for z in range(-4,5):
   for x in range(-4,5):
    var start: Vector2i=origin+Vector2i(x,z)
    var ok:=true
    for i in 7:
     if farm.yard.check_space.call(Yard.center(start+Vector2i(i,0)),Yard.TILE*.5,true)!="":
      ok=false
      break
    if ok:return start
 return Vector2i(999,999)

func _prop(at: Vector2,key: String,avoid: Vector2=Vector2.INF) -> Vector2:
 for radius in range(1,14):
  for i in 16:
   var point: Vector2=(at+Vector2.RIGHT.rotated(i*PI*.125)*radius*.625).snapped(Vector2.ONE*.125)
   if point.distance_to(avoid)>1. and farm.journey.placement_reason(key,point)=="":return point
 return Vector2.INF

func run() -> void:
 farm=root.get_node("Farm")
 if not farm.test_mode or not Array(OS.get_cmdline_user_args()).any(func(s):return s.begins_with("--save-dir=")) or FileAccess.file_exists(farm.save_dir.path_join("farm.json")):
  quit(2)
  return
 if DisplayServer.get_name()!="headless":capture_dir=OS.get_environment("FARM_YARD_DIR")
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=20000
 farm.progress_data.xp=800
 farm.minute=700.
 for id in Yard.FINISHES:farm.construction.data().levels[id]=3
 farm.lots.add("carrot",4)
 farm.lots.add("wheat",12)
 for item in ["ember_pepper","dew_mint","wind_bell"]:farm.lots.add(item,2)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 var deadline:=Time.get_ticks_msec()+40000
 while not game._world_ready:
  if Time.get_ticks_msec()>deadline:
   quit(3)
   return
  await process_frame
 var editor: CanvasLayer=game.building_editor
 var sites: Node3D=game.world.homestead
 var map: RefCounted=game.world.buildings
 var garden: Node3D=game.world.garden
 for section in 2:
  for action in ["","quality" if section==0 else "giant","soil","conduit"]:
   check(farm.fields.upgrade(section,action),"field %d %s"%[section,action])
   check(garden.field_trim.models.has(section),"field attachment")
  check(garden.field_trim.models[section].has_node("Crystal") and garden.soil_materials[section*6].get_shader_parameter("enriched"),"crystal and soil "+str(section))
 studio=editor.yard
 _key(KEY_G)
 await process_frame
 await process_frame
 check(editor.active and studio.visible and farm.paused and not editor.toolbar.visible,"G opens yard only")
 check(root.get_visible_rect().encloses(studio.get_global_rect()),"palette fits")
 check(farm.yard.quote({Yard.cell(Layout.FARM_RECT.get_center()):"stone"}).has("error"),"cannot pave the field")
 check(farm.yard.quote({Yard.cell(Layout.POND_CENTRE):"stone"}).has("error"),"cannot pave the pond")
 check(not farm.journey.place("flowers",Layout.HOUSE),"cannot furnish inside the house")
 studio.find_child("RoadWidth1",true,false).pressed.emit() # Existing single-track fixture.
 var start:=_space()
 print("STUDIO_SPACE ",start)
 if start.x==999:quit(4);return
 var p:=Yard.center(start+Vector2i(3,0))
 studio.focus(p,9.)
 await process_frame
 var from:=_screen(Yard.center(start))
 var to:=_screen(Yard.center(start+Vector2i(6,0)))
 _mouse(from,true)
 check(studio.painting and studio.ghost!=null,"blueprint starts")
 _mouse(Vector2(60,90),false)
 check(not studio.painting and farm.yard.cells.is_empty(),"panel release cancels")
 _mouse(from,true)
 _key(KEY_ESCAPE)
 _mouse(to,false)
 check(studio.visible and not studio.painting and farm.yard.cells.is_empty(),"escape stroke")
 var before: int=farm.coins
 _mouse(from,true)
 _mouse(to,false)
 check(farm.yard.cells.size()==7 and farm.coins==before-14,"sparse drag fills seven cells")
 var layers: Dictionary={}
 for tile in farm.yard.cells:layers[preload("res://scripts/compact_land.gd").contains(Yard.center(tile))]=true
 check(game.decorating.roads.get_child_count()==layers.size(),"one batch per visible land layer")
 var rendered:=0
 for mesh in game.decorating.roads.find_children("*","MultiMeshInstance3D",true,false):
  rendered+=mesh.multimesh.instance_count
  check(mesh.multimesh.use_custom_data,"per-corner slope data")
 check(rendered==7,"one surface per tile")
 game.world.background_land.hide()
 game.decorating._update_visibility()
 for mesh in game.decorating.roads.get_children():check(mesh.visible==(mesh.name=="Island"),"desktop layer "+mesh.name)
 game.world.background_land.show()
 game.decorating._update_visibility()
 _key(KEY_Z,true)
 check(farm.yard.cells.is_empty() and farm.coins==before,"Ctrl+Z restores path and wallet")
 _key(KEY_Y,true)
 check(farm.yard.cells.size()==7 and farm.coins==before-14,"redo sparse stroke")
 _key(KEY_Z,true)
 studio.catalog._route(true)
 _mouse(from,true)
 _mouse(to,false)
 check(farm.yard.review().path==7 and farm.coins==before-14,"auto route")
 check(studio.future.is_empty(),"fresh stroke drops redo branch")
 studio.undo_road()
 studio.catalog._route(false)
 var line: Dictionary={}
 for i in 7:line[start+Vector2i(i,0)]=["stone","timber","brick"][i/3]
 studio.commit(line)
 check(farm.yard.review().path==7 and not farm.journey.place("flowers",p),"mixed connected path excludes decor")
 check(map.check("farm",p-Layout.FARM_RECT.get_center()).get("error","").contains("道路"),"road blocks relocation")
 await _shot("yard-path")
 var tab: Button=studio.catalog.tabs[1]
 _click(tab.get_global_rect().get_center())
 await process_frame
 check(studio.tab==1,"click catalog tab")
 var a:=_prop(p,"flowers")
 check(a.is_finite(),"find open ground")
 studio.focus(a,7.)
 _click(_screen(a))
 check(farm.progress_data.decor.size()==1 and game.decorating.nodes.size()==1,"click buys flowers")
 var b:=_prop(p,"lamp",a)
 studio.choose("lamp")
 studio.focus(b,7.)
 _key(KEY_R)
 _click(_screen(b))
 check(farm.progress_data.decor.size()==2 and is_equal_approx(farm.progress_data.decor[1].yaw,PI*.25),"R rotation saved")
 var id: int=farm.progress_data.decor[1].id
 var lamp: Node3D=game.decorating.nodes[id]
 var old:=lamp.position
 var funds: int=farm.coins
 studio.choose("move")
 _click(_screen(b))
 check(studio.moving==id and not lamp.visible,"pick up existing item")
 _key(KEY_ESCAPE)
 check(lamp.visible and lamp.position==old and farm.coins==funds,"cancel move preserves item")
 studio.edit_decor(id,false)
 _key(KEY_R)
 var c:=_prop(p,"lamp",b)
 studio.focus(c,8.)
 _click(_screen(c))
 check(lamp.visible and lamp.position!=old and is_equal_approx(lamp.rotation.y,PI*.5) and farm.coins==funds,"move and rotate without charge")
 _key(KEY_Z,true)
 check(lamp.position==old and is_equal_approx(lamp.rotation.y,PI*.25) and farm.coins==funds,"undo relocation")
 _key(KEY_Y,true)
 check(lamp.position!=old and farm.coins==funds,"redo relocation")
 studio.edit_decor(id,true)
 check(not game.decorating.nodes.has(id) and farm.coins>funds,"sell")
 studio.catalog.undo.pressed.emit()
 check(game.decorating.nodes.has(id) and farm.coins==funds,"restore sold lamp by id")
 studio.catalog.redo.pressed.emit()
 check(not game.decorating.nodes.has(id) and farm.coins>funds,"resell lamp")
 var cash: int=farm.coins
 farm.coins=0
 _key(KEY_Z,true)
 check(not game.decorating.nodes.has(id) and farm.coins==0,"undo sale blocked if refund already spent")
 farm.coins=cash
 _key(KEY_Z,true)
 check(game.decorating.nodes.has(id) and farm.coins==funds,"retry after blocked undo")
 for key in ["bench","cart","mushrooms","fern","watch","tree"]:
  var loc:=_prop(p,key)
  if loc.is_finite():check(farm.journey.place(key,loc),"place "+key)
 studio.focus(p,11.)
 await _shot("yard-decor")
 studio.switch(2)
 var price: int=farm.coins
 check(sites.sites.house.variants.has_node("GardenTrim") and farm.yard.finish("house").tier==0,"preview on real building")
 var hold:=InputEventKey.new()
 hold.physical_keycode=KEY_SPACE
 hold.keycode=KEY_SPACE
 hold.pressed=true
 root.push_input(hold,true)
 check(studio.comparing and not sites.sites.house.variants.has_node("GardenTrim") and farm.paused,"hold space compares without unpausing")
 hold.pressed=false
 root.push_input(hold,true)
 check(not studio.comparing and sites.sites.house.variants.has_node("GardenTrim") and farm.coins==price,"release restores preview")
 studio.catalog._swatch("wisteria")
 check(studio.find_child("ConfirmYardFinish",true,false).disabled and studio.palette=="wisteria","locked swatch previews only")
 studio.buy_finish()
 check(farm.coins==price and farm.yard.finish("house").tier==0,"locked colour cannot bypass disabled button")
 studio.catalog._swatch("sage")
 await process_frame
 var swatch: Button=studio.find_child("Swatch_wisteria",true,false)
 check(studio.get_global_rect().encloses(swatch.get_global_rect()),"all five swatches fit")
 studio.switch(3)
 check(not sites.sites.house.variants.has_node("GardenTrim") and farm.coins==price,"leaving preview removes trim")
 studio.switch(2)
 for id_key in Yard.FINISHES:
  studio.pick_site(id_key)
  studio.buy_finish()
  check(farm.yard.finish(id_key).tier==1,"first "+id_key)
  studio.catalog._select_finish(2)
  studio.catalog._swatch("rose" if id_key in ["fields","kitchen"] else "sage")
  studio.buy_finish()
  check(farm.yard.finish(id_key).tier==2,"second "+id_key)
  var model: Node3D=sites.upgrade_model(sites.building_id(id_key))
  check(model.has_node("GardenTrim") and model.get_node("GardenTrim").get_child_count()>1,"trim and light geometry "+id_key)
  if id_key in ["house","fields","barns","kitchen","warehouse","mill","coop"]:await _shot("yard-"+id_key)
 check(price-farm.coins==7*395,"all construction priced once")
 studio.switch(3)
 await process_frame
 check(farm.yard.visitor().ready and farm.yard.visitor().open,"visitor eligible")
 await _shot("yard-guest")
 studio.host()
 check(farm.yard.visitor().done and farm.inventory.carrot==3,"visitor consumes correct quantity")
 await _house(p)
 _key(KEY_F9)
 check(not studio.visible and editor.toolbar.visible and editor.active,"switch back to movement")
 editor._select("farm")
 check(editor.ghost!=null,"upgraded field can be previewed")
 editor._cancel_preview()
 _key(KEY_F9)
 check(not editor.active and game.field_control.active and not farm.paused,"exit returns to farmer")
 var parcel: Dictionary=farm.yard.nursery.parcel()
 if not parcel.is_empty():
  var house: Node3D=game.decorating.greenhouse
  game.field_control.position=game.world.walk_position(Vector2(parcel.x,parcel.z+1.85))
  check(game.decorating.flower_hit(house.position+Vector3.UP*5.,Vector3.DOWN,12.),"pick flower house")
  _key(KEY_E)
  check(studio.visible and studio.tab==4,"farmer can enter nursery with E")
  if editor.active:_key(KEY_G)
  var field: Node3D=game.field_control
  _key(KEY_C)
  check(field.first_person.active,"enter walk at the greenhouse")
  game._camera_yaw=0.
  field.first_person.pitch=0.
  game._update_camera()
  field._update_prompt()
  check(field._interactable.get("kind")=="flowers","greenhouse centre ray")
  _key(KEY_E)
  check(studio.visible and studio.tab==4 and not field.first_person.active,"walk opens flower care")
  if editor.active:_key(KEY_G)
  _key(KEY_C)
  _key(KEY_G)
  check(studio.visible and not field.first_person.active and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED,"G returns mouse control to construction")
  if editor.active:_key(KEY_G)
 _key(KEY_B)
 await process_frame
 var button: Button=game.hud.buildings.panel.find_child("OpenYardFinish",true,false)
 check(button!=null and button.is_visible_in_tree(),"B journal entry")
 button.pressed.emit()
 check(studio.visible and studio.tab==2 and not game.hud.buildings.panel.visible,"journal opens finish")
 _key(KEY_G)
 check(farm.save_game() and farm.load_game(false) and farm.yard.review().finish==14 and farm.yard.cells.size()==7 and farm.yard.visitor().done,"round trip")
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 var end:=Time.get_ticks_msec()+40000
 while not game._world_ready and Time.get_ticks_msec()<end:await process_frame
 check(game._world_ready and is_instance_valid(game.decorating.greenhouse) and game.decorating.roads.get_child_count()>0,"reconstruct buildings and paths")
 check(game.world.garden.field_trim.models.size()==2 and game.world.homestead.sites.house.variants.has_node("GardenTrim"),"reconstruct upgraded fields and home")
 await _plans()
 print("YARD_STUDIO ",total-failed,"/",total)
 quit(int(failed>0))

func _house(point: Vector2) -> void:
 var nursery: RefCounted=farm.yard.nursery
 var pos:=_prop(point,"glasshouse")
 check(pos.is_finite(),"flat place for a glasshouse")
 if not pos.is_finite():return
 studio.switch(4)
 await process_frame
 studio.find_child("BuildFlowerHouse",true,false).pressed.emit()
 studio.focus(pos,7.)
 _click(_screen(pos))
 check(studio.tab==4 and not nursery.parcel().is_empty(),"build from catalog at cursor")
 if nursery.parcel().is_empty():return
 farm.seeds=50
 var id: int=nursery.parcel().id
 var sizes: Array[float]=[]
 for tier in range(1,4):
  var key: String=["daisy","poppy","iris"][tier-1]
  var times: int=[2,3,2][tier-1]
  for i in times:
   studio.catalog._act(key)
   check(nursery.phase()==1,"plant "+key)
   if tier==1 and i==0:
    _key(KEY_Z,true)
    check(nursery.parcel().get("id")==id and nursery.phase()==1,"undo cannot erase growing flowers")
   farm.active_seconds+=nursery.FLOWERS[key].seconds
   nursery.tick()
   studio.catalog.refresh()
   studio.say("花已盛开，收花后可继续培育。")
   check(game.decorating.nodes[id].has_node("ReadyFlowers"),"ready sign")
   if i==0:
    var box: AABB=game.world._geometry_bounds(game.decorating.nodes[id])
    sizes.append(box.size.y)
    await _shot("yard-nursery%d"%tier)
   studio.catalog._act("harvest")
  if tier<3:studio.catalog._act("upgrade")
 check(sizes[0]<sizes[1] and sizes[1]<sizes[2],"three progressively taller silhouettes")
 for key in ["garland","fountain"]:
  var spot:=_prop(pos,key)
  check(spot.is_finite() and farm.journey.place(key,spot),"display "+key)
 check(nursery.total()==14,"flower album count")
 studio.focus(pos,9.)
 await _shot("yard-flower-garden")
 farm.minute=1280.
 await _shot("yard-dusk")
 farm.minute=780.

func _plans() -> void:
 studio=game.building_editor.yard
 _key(KEY_V)
 _key(KEY_G)
 await process_frame
 await process_frame
 check(game.hud.watching() and studio.visible,"enter studio from watch mode")
 _click(studio.catalog.tabs[5].get_global_rect().get_center())
 check(studio.tab==5,"open plans")
 var balance: int=farm.coins
 var old_count: int=farm.progress_data.decor.size()
 studio.find_child("FindPlanSite",true,false).pressed.emit()
 while studio.stamp.searching:await process_frame
 var point:=Yard.center(studio.stamp.anchor)
 check(studio.stamp.pinned and studio.stamp.problem=="" and farm.coins==balance,"find room for first garden")
 await process_frame
 _click(_screen(point))
 _key(KEY_R)
 check(studio.stamp.pinned and studio.stamp.turn==1 and farm.coins==balance,"rotate without charge")
 _key(KEY_ESCAPE)
 check(not studio.stamp.pinned and studio.visible and farm.coins==balance,"cancel plan")
 studio.select_plan("square")
 await studio.stamp.suggest(studio)
 check(studio.stamp.pinned and studio.stamp.problem=="" and farm.coins==balance,"plaza fits a real site")
 point=Yard.center(studio.stamp.anchor)
 _click(_screen(point))
 check(studio.stamp.pinned and studio.stamp.problem=="","valid footprint "+str(point)+" "+studio.stamp.problem)
 await _shot("yard-plan")
 var cost: int=Yard.Plans.layout(farm.yard,"square",Yard.cell(point),0).cost
 _key(KEY_ENTER)
 _key(KEY_ENTER)
 check(farm.coins==balance-cost and farm.progress_data.decor.size()==old_count+11 and farm.yard.cells.size()==27,"complete plan once")
 var save_dir: String=farm.save_dir
 farm.save_dir=save_dir.path_join("missing")
 _key(KEY_Z,true)
 check(farm.coins==balance-cost and farm.progress_data.decor.size()==old_count+11 and farm.yard.cells.size()==27,"save failure restores entire plaza")
 farm.save_dir=save_dir
 _key(KEY_Z,true)
 check(farm.coins==balance and farm.progress_data.decor.size()==old_count and farm.yard.cells.size()==7,"undo plaza and refund once")
 farm.coins=cost-1
 _key(KEY_Y,true)
 check(farm.coins==cost-1 and farm.progress_data.decor.size()==old_count and farm.yard.cells.size()==7,"deny unfunded plaza redo")
 farm.coins=balance
 _key(KEY_Y,true)
 check(farm.coins==balance-cost and farm.progress_data.decor.size()==old_count+11 and farm.yard.cells.size()==27,"rebuild plaza")
 studio.find_child("NewPlan",true,false).pressed.emit()
 studio.focus(point,12.)
 await process_frame
 var start:=_screen(point-Vector2(3.,3.))
 var end:=_screen(point+Vector2(3.,3.))
 _mouse(end,true)
 _mouse(start,false)
 check(studio.sketch.ready and not studio.sketch.draft.has("error"),"drag rectangle across plaza")
 await _shot("yard-sketch")
 studio.find_child("SaveGardenPlan",true,false).pressed.emit()
 check(studio.stamp.design=="garden1" and farm.coins==balance-cost,"save custom layout without charge")
 check(farm.yard.state().plans.get("garden1",{}).get("items",[]).size()>=11,"copy plaza props")
 studio.find_child("Replace_garden1",true,false).pressed.emit()
 _click(start)
 _click(end)
 check(studio.sketch.ready,"two clicks also select")
 _key(KEY_ESCAPE)
 check(studio.visible and studio.sketch.slot.is_empty() and studio.stamp.design=="garden1","cancel overwriting")
 _key(KEY_R)
 await studio.stamp.suggest(studio)
 check(studio.stamp.pinned and studio.stamp.problem=="" and studio.stamp.turn==1,"find space for rotated custom layout")
 await _shot("yard-copy")
 var quote: int=Yard.Plans.layout(farm.yard,"garden1",Vector2i.ZERO,1).cost
 _key(KEY_ENTER)
 check(farm.coins==balance-cost-quote and farm.yard.cells.size()>=47,"construct copied plaza")
 _key(KEY_Z,true)
 check(farm.coins==balance-cost and farm.yard.cells.size()==27,"undo custom copy leaves original")
 var anchor:=Yard.cell(point)
 for i in range(1,4):
  var left:=anchor-Vector2i(i,4)
  var right:=anchor+Vector2i(i,4)
  check(farm.yard.save_plan(Yard.Plans.SLOTS[i],left,right)=="","save variant "+str(i))
 studio.select_plan("garden1")
 await process_frame
 await process_frame
 check(studio.find_children("GardenDiagram","Control",true,false).size()==4 and studio.find_child("NewPlan",true,false)==null,"all four cards and no fifth slot")
 await _shot("yard-library")
 for i in range(1,4):
  var key: String=Yard.Plans.SLOTS[i]
  studio.find_child("Plan_"+key,true,false).pressed.emit()
  studio.find_child("DeleteGardenPlan",true,false).pressed.emit()
  studio.find_child("ConfirmDeletePlan",true,false).pressed.emit()
  check(not farm.yard.state().plans.has(key) and studio.find_child("NewPlan",true,false)!=null,"recover free slot "+key)
 studio.find_child("DeleteGardenPlan",true,false).pressed.emit()
 _key(KEY_ENTER)
 check(studio.deleting and farm.yard.state().plans.has("garden1"),"enter cannot delete a plan")
 _key(KEY_ESCAPE)
 check(not studio.deleting and farm.yard.state().plans.has("garden1"),"abort delete")
 studio.find_child("DeleteGardenPlan",true,false).pressed.emit()
 studio.find_child("ConfirmDeletePlan",true,false).pressed.emit()
 check(studio.stamp.design=="walk" and farm.yard.state().plans.is_empty() and farm.yard.cells.size()==27 and farm.coins==balance-cost,"delete stored plan only")
 studio.switch(3)
 studio.find_child("GardenThemes",true,false).pressed.emit()
 studio.find_child("Theme_midnight",true,false).pressed.emit()
 var claim: Button=studio.find_child("ClaimGardenColor",true,false)
 check(not claim.disabled and farm.yard.color_reason("midnight")!="","real garden meets night theme requirements")
 await _shot("yard-theme")
 claim.pressed.emit()
 check(farm.yard.color_reason("midnight")=="" and farm.coins==balance-cost,"claim free palette")
 studio.find_child("ClaimGardenColor",true,false).pressed.emit()
 check(studio.tab==2 and studio.palette=="midnight" and studio.finish_tier==2,"earned palette previews built tier")
 studio.buy_finish()
 check(farm.yard.finish(studio.site).color=="midnight" and farm.coins==balance-cost,"free recolor")
 await _shot("yard-midnight")
 _key(KEY_G)
 check(game.hud.watching() and game.hud.root.visible and not game.building_editor.active,"watch restored")
 _key(KEY_V)
 if not capture_dir.is_empty():await _walk_garden(point)

func _walk_garden(point: Vector2) -> void:
 var field: Node3D=game.field_control
 field.position=game.world.walk_position(point+Vector2(.38,4.85))
 _key(KEY_C)
 check(field.first_person.active,"enter plaza on foot")
 _key(KEY_TAB)
 game._camera_yaw=4.5
 field.first_person.pitch=1.
 game._update_camera()
 farm.minute=1020.
 await _shot("yard-plaza")
 farm.minute=1190.
 await _shot("yard-glow")
 var location: Vector3=game.decorating.greenhouse.position
 field.position=game.world.walk_position(Vector2(location.x+2.15,location.z+3.48))
 game._camera_yaw=31.5
 field.first_person.pitch=-4.
 game._update_camera()
 farm.minute=960.
 await _shot("yard-walk")
 _key(KEY_TAB)
 _key(KEY_C)
 check(not field.first_person.active and game.hud.root.visible,"exit first-person garden")
