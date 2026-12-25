extends "res://tests/farm_ui_layers.gd"
const Layout:=preload("res://scripts/ranch_layout.gd")
var field:Node3D
var garden:Node3D
var ui:Node
var pictures:=false
var baseline:=false

func _initialize()->void:
 print("J13_FIELD_PID ",OS.get_process_id())
 create_timer(180.).timeout.connect(func():quit(90))
 call_deferred("run")

func aim_plot(index:int)->void:
 var centre:Vector2=Layout.plot_center(index)+game.world.buildings.horizontal(Layout.field_building(Layout.field_for_plot(index)))
 var row:=index%6
 var p:=centre+Vector2(.99,1.26 if row<3 else -1.26)
 field.position=Vector3(p.x,field.floor_height(p),p.y)
 field.velocity=Vector2.ZERO
 field.avatar.reset_feet()
 var look:=field.position+Vector3.UP*1.12
 var target:Vector3=game.world.plot_position(index)+Vector3.UP*.20
 var direction:=look.direction_to(target)
 game._camera_yaw=rad_to_deg(atan2(-direction.x,-direction.z))
 field.first_person.pitch=-rad_to_deg(asin(direction.y))
 field.first_person.sync_camera()
 field._update_prompt()

func capture(name:String)->void:
 if not pictures:return
 await settle(5)
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 if not image or image.is_empty():
  check(false,"native readback "+name)
  return
 var sample:=image.duplicate() as Image
 sample.resize(20,14,Image.INTERPOLATE_BILINEAR)
 var colors:Dictionary={}
 for y in sample.get_height():
  for x in sample.get_width():colors[sample.get_pixel(x,y).to_rgba32()]=true
 check(colors.size()>35 and image.save_png(farm.save_dir.path_join(name+".png"))==OK,"real rendered "+name+" "+str(image.get_size()))

func button(name:String)->Button:
 return ui.field_panel.find_child(name,true,false) as Button

func press(b:Button)->bool:
 if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree():return false
 if ui.field_scroll.is_ancestor_of(b):
  ui.field_scroll.ensure_control_visible(b)
  await settle(4)
  if not bounds(ui.field_scroll).grow(2.).encloses(bounds(b)):return false
 elif not root.get_visible_rect().encloses(bounds(b)):return false
 click(b)
 await settle(4)
 return true

func fixture()->void:
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=1000
 farm.seeds=60
 farm.muted=true
 farm.weather="sun"
 farm.weather_mode="sun"
 farm.minute=670.
 farm.fields.state().upgrades["0"]={"level":3,"specialty":"quality"}
 farm.fields.state().upgrades["1"]={"level":5,"specialty":"giant"}
 for i in farm.plots.size():
  if i<Layout.STARTING_PLOTS:
   farm.plots[i].merge({"crop":"","progress":0.,"moisture":55.,"watered":false,"weeds":false,"pests":false,"weed_mask":0,"pest_mask":0,"giant":false,"variant":"plain"},true)
 for i in [1,4,7,10]:
  farm.plots[i].merge({"crop":"cabbage","progress":.8,"moisture":61.,"watered":true},true)

func verify_geometry()->void:
 var trim:RefCounted=garden.field_trim
 var names:=["QualityBedDetails","GiantBedDetails"]
 for section in 2:
  var group:Node3D=trim.models[section]
  var mesh:=group.get_node_or_null(names[section]) as MeshInstance3D
  check(mesh!=null and not group.has_node(names[1-section]),"distinct structural specialty geometry "+str(section))
  if not mesh:continue
  var max_rise:float=0.
  var inside:=true
  for m:MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
   for v in (garden._sections[Layout.field_building(section)].global_transform.affine_inverse()*m.global_transform)*m.mesh.get_faces():
    var closest:int=-1
    var distance:=INF
    for index in Layout.field_plots(section):
     var pos:Vector2=Layout.plot_center(index)
     var dist:=pos.distance_squared_to(Vector2(v.x,v.z))
     if dist<distance:distance=dist;closest=index
    var center:=Layout.plot_center(closest)
    var y:float=game.world.ground_position(center).y
    inside=inside and absf(v.x-center.x)<.894 and absf(v.z-center.y)<.901 and is_finite(v.y) and v.y-y<.36
    if m==mesh:max_rise=maxf(max_rise,v.y-y)
  check(inside,"all visible added mesh vertices remain inside actual beds and below .36 m")
  check(max_rise>.19 and max_rise<.25 if section==0 else max_rise>.28 and max_rise<.35,"specialty silhouette height "+str(max_rise))
 check(trim.models[1].has_node("Crystal") and garden.soil_materials[6].get_shader_parameter("enriched"),"original level V crystal and soil semantics")

func planner_test()->void:
 var start_seeds:int=farm.seeds
 var old_coins:int=farm.coins
 var original:=farm.plots.duplicate(true) as Array
 var plan:RefCounted=ui.planner
 var tag:Button=button("PlanSowing")
 check(await press(tag),"open shipped sowing planner")
 var select:Button=button("Sow_carrot")
 check(await press(select),"select existing carrot crop")
 if baseline:
  await capture("planner")
  return
 var row0:=button("PlanSowRow0")
 var row1:=button("PlanSowRow1")
 if not is_instance_valid(row0) or not is_instance_valid(row1):
  check(false,"row buttons present")
  return
 check(await press(row0),"first row: actual button")
 check(plan.draft.keys().size()==2 and plan.draft.has(0) and plan.draft.has(2) and not plan.draft.has(1),"only vacant first row, not planted neighbor")
 check(farm.seeds==start_seeds and farm.plots==original,"draft does not mutate crops or seeds")
 check(await press(row1),"second row: actual button")
 check(plan.draft.size()==4 and plan.draft.has(3) and plan.draft.has(5),"second row independent")
 check(row0.disabled and row1.disabled,"filled rows unavailable")
 await capture("planner")
 var apply:=button("SowAllPlanned")
 var quote:Dictionary=farm.fields.seed_quote(plan.draft.values())
 var required:int=quote.cost
 farm.seeds=required-1
 plan.refresh()
 check(apply.disabled and plan.draft.size()==4,"insufficient seeds disables commit while retaining plan")
 farm.seeds=start_seeds
 plan.refresh()
 check(await press(tag),"cancel draft using actual toggle")
 check(plan.draft.is_empty() and farm.seeds==start_seeds and farm.plots==original,"cancelled drafts stay transient")
 check(await press(tag) and await press(select) and await press(row0),"reopen then plan just first row")
 var first_cost:int=farm.fields.seed_quote(plan.draft.values()).cost
 check(await press(apply),"normal confirmation uses existing transaction")
 check(farm.plots[0].crop=="carrot" and farm.plots[2].crop=="carrot" and farm.plots[1]==original[1] and farm.plots[3]==original[3] and farm.seeds==start_seeds-first_cost and farm.coins==old_coins,"only two intended beds planted; real seeds debited; other beds preserved")
 check(plan.draft.is_empty(),"committed plan cleared")
 check(farm.load_game(false,false) and farm.plots[0].crop=="carrot" and farm.plots[2].crop=="carrot" and farm.seeds==start_seeds-first_cost,"reload retains purchased work only")
 check(farm.fields.level(0)==3 and farm.fields.specialty(0)=="quality" and farm.fields.level(1)==5 and farm.fields.specialty(1)=="giant","existing level and specialties retained")

func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
  quit(2)
  return
 baseline=args.has("--baseline")
 pictures=args.has("--field-shots")
 if pictures and DisplayServer.get_name()=="headless":quit(3);return
 root.mode=Window.MODE_WINDOWED
 root.size=Vector2i(1360,900)
 fixture()
 check(farm.save_game(),"isolated fixture saved")
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 field=game.field_control
 garden=game.world.garden
 hud=game.hud
 ui=hud.field_ui
 if not field.active:game.toggle_field_mode()
 if not field.first_person.active:field.first_person.toggle()
 check(field.first_person.active and root.get_camera_3d()==game.world.camera,"production eye camera")
 garden.tick(Vector4.ZERO)
 if not baseline:verify_geometry()
 for pair in [[0,"quality"],[6,"giant"],[7,"giant-planted"]]:
  aim_plot(pair[0])
  await capture(pair[1])
 if field.first_person.active:field.first_person.leave()
 hud.close_modals()
 ui.open_fields(0)
 await settle(5)
 await planner_test()
 print("J13_FIELD_RESULT ",checks-failures,"/",checks)
 game.queue_free()
 await process_frame
 await process_frame
 quit(int(failures>0))
