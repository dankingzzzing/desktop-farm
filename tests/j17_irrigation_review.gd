extends SceneTree
## J17: real viewport editor, paid topology / supply conditions, actual pump
## route and passive drawings. Optional photos only in an explicit native QA.
const Grid=preload("res://scripts/farm_pipe_grid.gd")
const Graph=preload("res://scripts/farm_pipe_network.gd")
const Service=preload("res://scripts/field_service_route.gd")
const Cover=preload("res://scripts/field_junction_cover.gd")
var checks:=0
var failed:=0
var game:Node3D
var farm:Node
var edit:Node3D
var photos:=false
func _initialize()->void:
 print("J17_IRRIGATION_PID ",OS.get_process_id())
 create_timer(160.).timeout.connect(func():quit(90))
 call_deferred("run")

func verify(ok:bool,why:String)->bool:
 checks+=1
 if not ok:failed+=1;push_error("J17_WATER "+why)
 return ok

func frames(n:int=2)->void:
 for i in n:await process_frame

func click(pos:Vector2)->void:
 var e:=InputEventMouseButton.new()
 e.position=pos;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true
 root.push_input(e,true)
 var up:=e.duplicate() as InputEventMouseButton
 up.pressed=false
 root.push_input(up,true)

func control_center(control:Control)->Vector2:
 return control.get_global_transform()*(control.size*.5)

func click_popup(menu:PopupMenu)->void:
 # Default project embeds popup windows. Send parent viewport coordinates
 # so Godot forwards through its actual subwindow mouse dispatch.
 if menu.is_embedded():
  click(Vector2(menu.position)+Vector2(menu.size)*.5)
 else:
  var e:=InputEventMouseButton.new()
  e.position=Vector2(menu.size)*.5
  e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true
  menu.push_input(e,true)
  var up:=e.duplicate() as InputEventMouseButton
  up.pressed=false
  menu.push_input(up,true)

func at(cell:Vector2i)->Vector2:
 return edit.camera.unproject_position(Grid.point(game.world,0,cell))

func key(code:Key)->void:
 var e:=InputEventKey.new()
 e.keycode=code;e.pressed=true
 game._input(e)

func label(id:String)->Label:
 return edit.toolbar.find_child(id,true,false) as Label

func net()->Dictionary:
 return farm.irrigation_network_state(0)

func snap(name:String)->void:
 if not photos:return
 await frames(3);await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 verify(image!=null and not image.is_empty() and image.save_jpg(farm.save_dir.path_join("j17-irrigation-"+name+".jpg"),.93)==OK,"actual game screenshot "+name)

func verify_cover(actor:Node3D,label_text:String)->void:
 var covers:Dictionary=actor.get_meta("buried_junction_covers",{})
 var lid:Dictionary=covers.get("4:2",{})
 if not verify(lid.get("mode","")=="rendered_terrain" and int(lid.get("terrain_faces",0))>0,label_text+" real surface selected"):
  return
 var center:Vector3=actor.to_global(lid.center)
 var faces:Array=Cover._points(game.world,Vector2(center.x,center.z))
 var lo:=INF;var hi:=-INF;var total:=0;var area:=0.
 var all_visible:=true
 for name:String in ["JunctionInspectionCover","JunctionInspectionLid","JunctionCoverMarks"]:
  var model:=actor.get_node_or_null("PlayerLaidHardware/"+name) as MeshInstance3D
  if not verify(is_instance_valid(model) and not model.material_override.no_depth_test and model.find_children("*","CollisionObject3D",true,false).is_empty(),label_text+" "+name+" actual depth-tested model"):
   continue
  var mesh:Mesh=model.mesh
  for surface:int in mesh.get_surface_count():
   var arrays:=mesh.surface_get_arrays(surface)
   var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   var count:=indices.size() if not indices.is_empty() else verts.size()
   for i:int in range(0,count-2,3):
    var a:=model.to_global(verts[indices[i] if not indices.is_empty() else i])
    var b:=model.to_global(verts[indices[i+1] if not indices.is_empty() else i+1])
    var c:=model.to_global(verts[indices[i+2] if not indices.is_empty() else i+2])
    var mid:Vector3=(a+b+c)/3.
    if Vector2(mid.x-center.x,mid.z-center.z).length()>.113:continue
    var normal:=(c-a).cross(b-a).normalized()
    if normal.y<.5:continue # cast skirt intentionally enters terrain
    if name=="JunctionInspectionCover":
     area+=absf(Vector2(b.x-a.x,b.z-a.z).cross(Vector2(c.x-a.x,c.z-a.z)))*.5
    # Test the actual emitted facets, including perimeter, axes, seam edges
    # and all barycentric interior samples. No metadata-only crown check.
    for u:int in 5:
     for v:int in range(5-u):
      var p:Vector3=a+(b-a)*(float(u)/4.)+(c-a)*(float(v)/4.)
      var ground:=Cover.height_at(faces,Vector2(p.x,p.z))
      var delta:=p.y-ground
      total+=1
      all_visible=all_visible and is_finite(ground) and delta>=.002 and delta<=.010001
      lo=minf(lo,delta);hi=maxf(hi,delta)
 var expected:=8.*.110*.110*sin(TAU/16.)
 print("J17_COVER_SAMPLE ",label_text," count=",total," min=",lo," max=",hi," area=",area," expected=",expected)
 verify(all_visible and total>=60 and absf(area-expected)<.000012,label_text+" entire16-sided lid area and all surface samples clear true ground by 2–10mm")


func run()->void:
 farm=root.get_node("Farm")
 var args:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not args.has("--save-dir="+farm.save_dir) or not farm.save_dir.is_absolute_path() or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():
  quit(2);return
 photos=args.has("--j17-irrigation-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=350
 farm.weather="sun";farm.weather_mode="sun";farm.minute=675.
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(1440,900)
 await frames()
 var live:=root.get_camera_3d()
 if not verify(game.open_pipe_editor(0),"shipping planner opens"):quit(4);return
 edit=game.pipe_editor
 await frames()
 verify(edit.toolbar.find_child("PipeToolBranch",true,false).disabled,"direction tool visibly locked until pump is installed")
 var menu_button:=edit.toolbar.supply_menu as MenuButton
 var menu:=menu_button.get_popup()
 click(control_center(menu_button));await frames()
 verify(menu.visible and menu.get_item_count()==1 and menu.is_item_disabled(0) and "先铺第一段管道" in menu.get_item_text(0),"actual fresh pump menu shows disabled prerequisite")
 if menu.visible:click_popup(menu)
 await frames()
 verify(farm.coins==350 and not net().active and net().supply.is_empty(),"disabled menu cannot debit or instantiate headworks")
 menu.hide();await frames()
 verify(edit.toolbar.get_script().bed_role(net(),0,"1:0")=="stock","legacy inspection not mislabeled as a paid grid")
 edit.select_cell(Vector2i(6,1))
 verify(edit.preview._last_valid and edit.preview._last_cells==[Grid.SOURCE,Vector2i(6,1)],"snap identifies the actual first coupling")
 await snap("01-first-coupling")
 var cells:Array[Vector2i]=[Vector2i(6,1),Vector2i(6,0),Vector2i(5,0),Vector2i(4,0),Vector2i(4,1),Vector2i(4,2),Vector2i(5,2),Vector2i(3,2),Vector2i(1,4)]
 click(at(cells[0]))
 click(control_center(menu_button));await frames()
 verify(menu.visible and menu.get_item_count()==1 and not menu.is_item_disabled(0) and "45 金币" in menu.get_item_text(0),"after first actual laid segment install menu becomes actionable")
 menu.hide();await frames()
 for i in range(1,cells.size()):click(at(cells[i]))
 key(KEY_2)
 click(at(Vector2i(5,0)));click(at(Vector2i(1,4)))
 verify(net().pipes.size()==9 and net().nozzles.size()==2 and net().wet==[2] and farm.coins==280,"actual mapped clicks build nine pieces/two outlets at exact original cost")
 verify("○" in label("PipeBed3").text and "×" in label("PipeBed4").text and "总阀关" in label("PipeSupplyConditions").text and "自动浇水关" in label("PipeSupplyConditions").text,"one linked one stranded; closed valve and automation separately visible")
 verify(edit.buried_art.get_meta("service_marks",[]).is_empty(),"without station, no invented service pipe")
 click(control_center(menu_button));await frames()
 verify(menu.visible and not menu.is_item_disabled(0),"installed route opens the real purchase menu")
 click_popup(menu)
 await frames()
 if not verify(farm.coins==235 and not net().supply.is_empty() and not edit.toolbar.find_child("PipeToolBranch",true,false).disabled,"normal pump-install action unlocks branch mode at exact cost"):
  print("J17_POPUP_DIAG ",menu.is_embedded()," ",menu.position," ",menu.size," visible=",menu.visible," coins=",farm.coins)
  game.queue_free();await frames();quit(5);return
 var actor:Node3D=game.world.garden.automation_world.irrigation_pipe(0)
 var plan:=Service.describe(game.world,0)
 var marks:Array=edit.buried_art.get_meta("service_marks",[])
 verify(is_instance_valid(actor) and actor.get_meta("service_route",[])==plan.route and marks==plan.marks and marks.size()>3,"one real geometric centerline drives physical model and survey")
 verify(actor.get_node_or_null("PlayerLaidHardware/JunctionSockets")!=null and actor.get_node_or_null("PlayerLaidHardware/CastJunctions")!=null,"physical T sockets not spherical decoration")
 var lids:Dictionary=actor.get_meta("buried_junction_covers",{})
 var lid:Dictionary=lids.get("4:2",{})
 var ports:Array=lid.get("ports",[])
 verify(ports.size()==3 and Vector2i.LEFT in ports and Vector2i.RIGHT in ports and Vector2i.UP in ports and Vector2i.DOWN not in ports and float(lid.get("crown",1.))<=.010001,"true buried T cover marks only installed cardinal arms at <=10mm")
 verify(actor.get_node_or_null("PlayerLaidHardware/JunctionInspectionCover")!=null and actor.get_node_or_null("PlayerLaidHardware/JunctionCoverMarks")!=null and actor.find_children("*","CollisionObject3D",true,false).is_empty(),"built low-contrast inspection meshes have no movement collider")
 verify_cover(actor,"original plot")
 var rail:Vector3=Grid.rail(game.world,0,Grid.SOURCE)
 verify(marks[-1].distance_to(Grid.point(game.world,0,Grid.SOURCE)+Vector3.UP*.123)<.001 and plan.route[-1].distance_to(rail)<.001,"survey and actual underground route end at same paid source")
 # A draw toggle must never touch coins, graph, save contents or valve.
 var before:=net().duplicate(true)
 var saved:=FileAccess.get_file_as_bytes(farm.save_dir.path_join("farm.json"))
 var toggle:=edit.toolbar.find_child("PipeBuriedToggle",true,false) as Button
 click(toggle.get_global_rect().get_center())
 await frames()
 verify(not edit.buried_art.visible and net()==before and saved==FileAccess.get_file_as_bytes(farm.save_dir.path_join("farm.json")) and farm.coins==235,"hide overlay through actual UI without any mutation")
 click(toggle.get_global_rect().get_center())
 await frames()
 verify(edit.buried_art.visible,"actual survey toggle restores installed-line trace")
 key(KEY_4)
 edit.select_cell(Vector2i(4,2))
 verify(edit.action=="branch" and "向东" in label("PipeCoverageImpact").text,"branch previews exact next direction")
 await snap("02-installed-pump-and-branch")
 key(KEY_1)
 edit.select_cell(Vector2i(2,2))
 await frames()
 await snap("03-linked-and-stranded")
 # Pump stop / shortage / rain status are not claimed as ongoing delivery.
 edit.toolbar.valve_requested.emit()
 edit.toolbar.supply_requested.emit("power")
 verify(net().open and net().supply.stopped and "水泵已停" in label("PipeSupplyConditions").text,"open valve does not misrepresent stopped pump")
 edit.toolbar.supply_requested.emit("power")
 edit.toolbar.supply_requested.emit("intake")
 verify("蓄水不足" in label("PipeSupplyConditions").text,"dry restricted source is not called flowing")
 edit.toolbar.supply_requested.emit("intake")
 farm.weather="rain"
 edit._refresh()
 verify("雨天停灌" in label("PipeSupplyConditions").text,"rain state suppresses irrigation eligibility")
 farm.weather="sun"
 edit._refresh()
 verify("自动浇水关" in label("PipeSupplyConditions").text,"auto disabled independent of hydraulic readiness")
 await snap("04-supply-status")
 for view:Vector2i in [Vector2i(900,600),Vector2i(1440,900),Vector2i(2560,1080)]:
  root.size=view
  await frames(4)
  var all:=root.get_visible_rect().encloses(edit.toolbar.get_global_rect())
  for y:int in 5:
   for x:int in 7:
    var cell:=Vector2i(x,y)
    var point:=at(cell)
    all=all and root.get_visible_rect().has_point(point) and not edit.toolbar.get_global_rect().has_point(point) and Grid.pick(game.world,0,point)==cell
  if not all:
   print("J17_BOUNDS_DIAG shelf=",edit.toolbar.canvas_bounds()," rect=",edit.toolbar.get_global_rect()," min=",edit.toolbar.get_combined_minimum_size()," view=",root.get_visible_rect())
   for kid:Node in edit.toolbar.get_child(0).get_children():
    if kid is Control:print("  ",kid.name," size ",kid.size," min ",kid.get_combined_minimum_size()," shown ",kid.is_visible_in_tree())
  verify(all,"whole tool shelf and all 35 cells visible/selectable at "+str(view))
  var logical:=root.get_visible_rect().size
  var physical:=Vector2(root.size)
  var pixel:=minf(physical.x/logical.x,physical.y/logical.y)
  var font_min:=INF
  var target_min:=INF
  for widget:Node in edit.toolbar.find_children("*","Label",true,false):
   if widget.is_visible_in_tree() and not widget.text.is_empty():
    font_min=minf(font_min,float(widget.get_theme_font_size("font_size"))*widget.get_global_transform().get_scale().y*pixel)
  for id:String in ["FinishPipeConstruction","PipeToolPipe","PipeToolNozzle","PipeToolRemove","PipeToolBranch","FieldWaterworks","PipeEditorValve","PipeBuriedToggle"]:
   var button:=edit.toolbar.find_child(id,true,false) as Button
   if is_instance_valid(button) and button.is_visible_in_tree():
    target_min=minf(target_min,button.size.y*button.get_global_transform().get_scale().y*pixel)
  print("J17_PIPE_PHYSICAL ",view," label=",font_min," target=",target_min," shelf=",edit.toolbar.canvas_bounds().size*pixel)
  verify(font_min>=12. and target_min>=26.,"physical label >=12px and key hit area >=26px "+str(view))
  if view==Vector2i(900,600):await snap("05-responsive-900x600")
 key(KEY_ESCAPE)
 verify(not edit.active and live==root.get_camera_3d() and game.hud.visible and edit.get_node_or_null("BuriedMainSurvey")==null,"normal gameplay lens and HUD fully restored")
 verify(farm.load_game(false,false) and net().pipes.size()==9 and net().wet==[2] and net().nozzles.size()==2 and farm.coins==235,"real purchases and links survive isolated reload")
 var paid_graph:Dictionary=farm.irrigation.settings().duplicate(true)
 # The user's existing +.5m F9 offset predates the compact square. J17
 # migration moves the entire field square together; a new individual
 # +.5 movement may be rejected because adjoining parcels now meet.
 # Model the actual persisted F9 case without reading the formal slot.
 print("J17_NEW_SOLO_MOVE_CHECK ",game.world.buildings.check("farm",Vector2(.5,0.),game.residents))
 var fixture:Dictionary=farm.save_snapshot()
 fixture.progress_data["pasture_layout_version"]=16
 fixture.progress_data["building_offsets"]={"farm":[.5,.020153496,0.]}
 if not verify(str(farm.save_dir).replace("\\","/").contains("/tmp/qa/"),"F9 fixture writes only owned QA slot"):
  game.queue_free();await frames();quit(6);return
 var out:=FileAccess.open(farm.save_dir.path_join("farm.json"),FileAccess.WRITE)
 if out==null:quit(7);return
 out.store_string(JSON.stringify(fixture));out.close()
 if not verify(farm.load_game(false,false) and farm.layout_migration_pending and farm.save_blocked(),"persisted F9 fixture enters actual safe world migration"):
  game.queue_free();await frames();quit(8);return
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);await frames(3)
 verify(game.world.buildings.horizontal("farm").is_equal_approx(Vector2(.5,0.)) and farm.irrigation.settings()==paid_graph,"real F9 restored half-metre field, with every paid pipe and valve preserved")
 var moved_actor:Node3D=game.world.garden.automation_world.irrigation_pipe(0)
 if verify(is_instance_valid(moved_actor),"restored F9 field reconstructs physical pipe actor"):
  verify_cover(moved_actor,"F9 restored +0.5m")
 print("J17_IRRIGATION_RESULT ",checks-failed,"/",checks)
 game.queue_free();await frames(2);quit(int(failed>0))
