extends "res://tests/farm_field_art_review.gd"
## --automation-settings-photos: photograph real game controls and equipment only.
## Use a fresh --test save, and an unactivated Win32 desktop for native captures.
var devices:Node3D
var screen:Control
var roll:ScrollContainer

func _initialize()->void:
 print("FARM_AUTO_SETTINGS_PROOF_PID ",OS.get_process_id())
 create_timer(150.).timeout.connect(func():quit(90))
 call_deferred("run")

func n(id:String)->Control:
 return node(screen,"Automation"+id)

func press(id:String)->bool:
 return await go(n(id),roll)

func top(id:String)->bool:
 var c:=n(id)
 if not is_instance_valid(c) or not c.is_visible_in_tree():return false
 var page:=roll.get_child(0) as Control
 var local:Vector2=page.get_global_transform().affine_inverse()*c.get_global_transform().origin
 roll.scroll_vertical=roundi(local.y)-10
 await settle(5)
 if not bounds(roll).grow(2.).encloses(bounds(c)):
  print("LANDMARK ",id," ",bounds(c)," viewport ",bounds(roll)," scroll ",roll.scroll_vertical)
  return false
 return true

func focus_card(id:String,target:String)->bool:
 var before:=save_bytes()
 return verify(await press(id) and root.gui_get_focus_owner()==n(target) and before==save_bytes(),"navigation "+id+" changes focus only, never toggles or purchases")

func alert_hidden()->void:
 hud.toast_timer=0
 hud.toast.hide()

func setup_fixture()->void:
 # Six real bed dictionaries in a fresh slot: two early carrots, one dry bed,
 # a pair of ripe carrots, and a previously sown vacant bed.
 for i in 6:
  crop_at(i,"carrot",1.0 if i in [3,4] else .31)
  farm.plots[i].merge({"waters":0,"reserve":0,"weed_mask":0,"pest_mask":0,"last_crop":"carrot","last_style":0},true)
  farm.plots[i].erase("result")
 farm.plots[0].merge({"weeds":true,"pests":true,"weed_mask":1,"pest_mask":2},true)
 farm.plots[2].merge({"moisture":0.,"watered":false},true)
 farm.plots[5].merge({"crop":"","progress":0.,"last_crop":"carrot","last_style":1},true)

func view_rack()->void:
 # Identical transform for all physical states, from the service side.
 var center:Vector2=devices.berth(0,"care")
 if not center.is_finite():return
 var shift:Vector3=game.world.buildings.displacement(Layout.field_building(0))
 var at:Vector3=game.world.to_global(game.world.ground_position(center)+shift)
 hud.hide()
 eye(at+Vector3(0,.37,0),at+Vector3(.54,.88,1.25),40.)
 await settle(2)

func return_panel()->bool:
 main_view.make_current()
 hud.show()
 if screen.is_visible_in_tree():return true
 return await open_auto()

func review_actions()->void:
 if not verify(await open_auto(),"dock -> Plant -> active field's automation disclosure"):return
 for id:String in ["Water","Harvest","Sow"]:
  if not verify(await press(id),"player selects "+id):return
 var balance:int=farm.coins
 var pipe_nav:=n("JumpPipe") as BaseButton
 if not verify(await reveal(pipe_nav,roll),"keyboard link reachable"):return
 pipe_nav.grab_focus()
 var stable:=save_bytes()
 key(KEY_SPACE);await settle(5)
 if not verify(root.gui_get_focus_owner()==n("IrrigationHeading") and stable==save_bytes(),"Space activates only the pipeline navigation link"):return
 key(KEY_TAB);await settle(3)
 if not verify(root.gui_get_focus_owner()==n("IrrigationAction"),"Tab from pipe heading reaches construction action without running it: "+str(root.gui_get_focus_owner())):return
 if not await focus_card("JumpPipe","IrrigationHeading"):return
 if not verify(farm.coins==balance and not farm.irrigation_status(0).open and not game.pipe_editor.active,"jumping to water line preserves closed valve and current mode"):return
 alert_hidden();await snap("03-pipeline")
 if not await focus_card("JumpUpgrade","WorkbenchLevel"):return
 var at_level:=n("WorkbenchLevel") as Label
 if not verify(farm.automation_upgrade_status(0).level==1 and at_level.text.contains(" I") and farm.coins==balance,"shown price is a quote, level I until purchase"):return
 alert_hidden();await snap("04-upgrade-I")
 if not verify(devices.worker(0,"care")==null,"workshop I has no care worker"):return
 await view_rack();await snap("06-station-I")
 if not await return_panel():return
 if not verify(await press("WorkbenchUpgrade") and farm.automation_upgrade_status(0).level==2 and farm.coins==balance-120,"purchase II once from the normal field panel"):return
 if not await focus_card("JumpUpgrade","WorkbenchLevel"):return
 alert_hidden();await snap("05-upgrade-II")
 check(not farm.automation_status(0).care and devices.worker(0,"care")==null,"upgrade alone does not install the care station")
 await view_rack();await snap("07-station-II-off")
 if not await return_panel():return
 if not verify(await press("Care") and farm.automation_status(0).care,"turn care on by the production switch"):return
 var station:Node3D=devices.worker(0,"care")
 if not verify(is_instance_valid(station) and station.is_visible_in_tree(),"opt-in physically installs a real rack in the service lane"):return
 var summary:=n("DispatchSummary") as Label
 if not verify(summary!=null and summary.text.contains("已启用 4 项") and summary.text.contains("可排班 4 项"),"four deliberately enabled settings currently have four eligible job types: "+(summary.text if summary!=null else "absent")):return
 if not verify(await top("Disclosure"),"section title, handoff, navigation and settings readable without changing state"):return
 alert_hidden();await snap("01-settings")
 if not await focus_card("JumpJobs","Water"):return
 for pair:Array in [["Water",[2]],["Harvest",[3,4]],["Sow",[5]],["Care",[0]]]:
  var b:=n(str(pair[0])+"Batch") as Label
  var p:Dictionary=farm.automation.preview_batch(0,str(pair[0]).to_lower())
  if not verify(b!=null and b.is_visible_in_tree() and p.indices==pair[1] and "若轮到本项" in b.text and (pair[0]!="Sow" or str(p.seed_cost) in b.text),"read-only per-kind preview matches actual eligibility: "+str(pair[0])+" "+str(p)):return
 alert_hidden();await snap("02-batches")
 if "--compact-photos" in OS.get_cmdline_user_args():
  # Show the same live inputs at desktop minimum size, not a downscaled full-size capture.
  await top("JumpJobs")
  await snap("14-compact")
 await view_rack();await snap("08-station-II-ready")
 if not await return_panel():return
 if not verify(await press("ManualHold"),"manual handoff for this field"):return
 if not verify(summary.text.contains("可排班 0 项") and farm.automation_status(0).manual_hold and not n("CareBatch").is_visible_in_tree(),"hand-off does not imply a scheduled job"):return
 if not verify(await top("ManualHold"),"hand-off message stays visible"):return
 alert_hidden();await snap("09-manual")
 await view_rack();await snap("12-station-manual")
 if not verify(await return_panel(),"manual handoff keeps the same four configured jobs"):return
 if not verify(await press("ManualHold"),"release manual hold"):return
 key(KEY_ESCAPE);await settle(4)
 await view_rack()
 # Leave all configured work enabled for visually comparable hardware shots;
 # let the real global dispatcher choose and commit its own job order.
 for _step in 10:
  farm.automation.tick(farm.automation.INTERVAL)
  await settle(2)
  if not farm.automation_receipt(0,"care").is_empty():break
 var receipt:Dictionary=farm.automation_receipt(0,"care")
 if not verify(receipt.get("plots",[])==[0] and receipt.get("resolved",[])==["weed","pest"] and not farm.plots[0].pests and not farm.plots[0].weeds,"only an actual saved crop operation triggers the physical indicator"):return
 var weed:=station.find_child("WeedReceiptLeaf",true,false) as Node3D
 var pest:=station.find_child("PestReceiptBeetle",true,false) as Node3D
 if not verify(weed!=null and pest!=null,"two separately mounted physical receipt shapes"):return
 if not verify(station.is_processing(),"care rack is playing the committed job"):return
 station.set_process(false)
 station._process(.38)
 check(weed.rotation.z<.02 and pest.rotation.z<.02,"both real committed hazard markers turn out")
 await snap("10-station-working")
 if photos:
  for marker:Node3D in [weed,pest]:
   var pixels:=await visible_marker_pixels(marker)
   check(pixels>=28,"real world visibility of "+marker.name+": "+str(pixels)+" changed pixels in its projected mesh footprint")
 station.set_process(true)
 if not verify(await return_panel(),"back to field's normal work report"):return
 if not verify(await press("HistoryDisclosure") and await top("Receipts"),"open and view the recent-work receipt"):return
 var receipt_label:=n("Receipts") as Label
 check("巡护" in receipt_label.text and "除虫" in receipt_label.text,"onscreen receipt states real service")
 alert_hidden();await snap("11-receipt")
 if not verify(await press("Care") and devices.worker(0,"care")==null,"turn off removes the rack, no additional job"):return
 # Two empty beds share one seed. A standard carrot is affordable, its
 # premium neighbour isn't. This is real state in the isolated fixture only.
 for rest in range(2,6):crop_at(rest,"carrot",.31)
 for ix in [0,1]:
  farm.plots[ix].merge({"crop":"","last_crop":"carrot","last_style":ix,"progress":0.},true)
 farm.seeds=1
 if not verify(farm.save_game(),"save the temporary mixed seed-budget example"):return
 farm.changed.emit();ui.refresh();await settle(4)
 var row:Dictionary=farm.automation_status(0)
 var next:Dictionary=farm.automation.preview_batch(0,"sow")
 if not verify(row.sow_available and int(row.sow_fixable.get("seed_shortage",0))>=1 and next.indices==[0] and int(next.seed_cost)==1,"an affordable sow batch coexists with unmet beds"):return
 if not verify("待处理" in summary.text and "种子不足" in summary.text,"mixed row identifies shortage separately: "+summary.text):return
 if not verify(await top("JumpJobs"),"mixed setting fits"):return
 alert_hidden();await snap("13-mixed")

func visible_marker_pixels(mark:Node3D)->int:
 var xmin:=INF;var ymin:=INF;var xmax:=-INF;var ymax:=-INF
 for mesh:MeshInstance3D in mark.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null:continue
  var box:=mesh.mesh.get_aabb()
  for i in 8:
   var p:=mesh.to_global(box.get_endpoint(i))
   if lens.is_position_behind(p):continue
   var q:=lens.unproject_position(p)
   xmin=minf(xmin,q.x);ymin=minf(ymin,q.y);xmax=maxf(xmax,q.x);ymax=maxf(ymax,q.y)
 if xmin==INF:return 0
 var a:=await shoot_frame()
 mark.hide()
 var b:=await shoot_frame()
 mark.show()
 await settle(2)
 var scale:=Vector2(a.get_size())/root.get_visible_rect().size
 xmin*=scale.x;xmax*=scale.x;ymin*=scale.y;ymax*=scale.y
 print("TAG_FOOTPRINT ",mark.name," ",Vector4(xmin,ymin,xmax,ymax)," source=",root.get_visible_rect()," framebuffer=",a.get_size())
 var total:=0
 for y in range(clampi(floori(ymin),0,a.get_height()),clampi(ceili(ymax)+1,0,a.get_height())):
  for x in range(clampi(floori(xmin),0,a.get_width()),clampi(ceili(xmax)+1,0,a.get_width())):
   var c:=a.get_pixel(x,y);var d:=b.get_pixel(x,y)
   if maxf(maxf(absf(c.r-d.r),absf(c.g-d.g)),absf(c.b-d.b))>.065:total+=1
 return total

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 photos=flags.has("--automation-settings-photos")
 if photos and DisplayServer.get_name()=="headless":quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=360;farm.seeds=48;farm.weather="sun";farm.weather_mode="sun";farm.minute=675.
 setup_fixture()
 if not farm.save_game():quit(4);return
 root.mode=Window.MODE_WINDOWED;root.size=LENS if photos and not flags.has("--compact-photos") else Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false);hud=game.hud;ui=hud.field_ui;screen=ui.field_panel;roll=ui.field_scroll
 garden=game.world.garden;devices=garden.get_node("FarmAutomationWorld")
 main_view=root.get_camera_3d()
 lens=Camera3D.new();lens.cull_mask=main_view.cull_mask;game.add_child(lens)
 tag="farm-auto-settings-"
 await settle(6)
 await review_actions()
 main_view.make_current()
 print("FARM_AUTO_SETTINGS_PROOF_RESULT ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
