extends "res://tests/farm_automation_upgrade_ui.gd"
## End-to-end regression for navigation vs execution, conditional preview vs receipt,
## and the live scheduler. Run only in an explicitly named, empty private save.
var fields: Node
var panel: Control
var path: String
var actions: Array = []
var save_states: Array = []

func _initialize() -> void:
 print("AUTOMATION_SETTINGS_CONTRACT_PID ",OS.get_process_id())
 create_timer(120.).timeout.connect(func():quit(90))
 call_deferred("run")

func query(kind: String, section := 0) -> Dictionary:
 return farm.automation.preview_batch(section,kind)

func dry(id: int, crop: String, progress: float, last := "", style := 0) -> void:
 var p: Dictionary=farm.plots[id]
 p.merge({"crop":crop,"progress":progress,"last_crop":last,"last_style":style,"style":style,"waters":0,"reserve":0,"moisture":0.,"watered":false,"weeds":false,"pests":false},true)
 p.erase("result")

func label(node_name: String) -> Label:
 return panel.find_child(node_name,true,false) as Label

func raw() -> PackedByteArray:
 return FileAccess.get_file_as_bytes(path)

func wait_for_action() -> void:
 farm.automation.tick(farm.automation.INTERVAL)
 fields.refresh()

func notice(kind: String, index: int) -> void:
 actions.append([kind,index])
 var disk: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
 var p: Dictionary=disk.plots[index]
 save_states.append({"kind":kind,"crop":p.crop,"waters":int(p.waters),"seeds":int(disk.seeds),"preview":query(kind).code})

func assert_empty(kind: String, expected_code: String) -> void:
 var q:=query(kind)
 check(q.code==expected_code and q.indices.is_empty() and q.seed_cost==0,"%s is %s, no speculative targets/cost (%s)"%[kind,expected_code,str(q)])

func verify_landmarks() -> void:
 var disclosure:=panel.find_child("AutomationDisclosure",true,false) as Button
 await reveal(fields.field_scroll,disclosure)
 click(disclosure)
 await settle()
 for pair in [["AutomationJumpPipe","AutomationIrrigationHeading"],["AutomationJumpUpgrade","AutomationWorkbenchLevel"],["AutomationJumpJobs","AutomationWater"]]:
  var nav:=panel.find_child(pair[0],true,false) as Button
  var target:=panel.find_child(pair[1],true,false) as Control
  if not is_instance_valid(nav) or not is_instance_valid(target):
   check(false,"shipping landmark nodes: "+str(pair))
   return
  var money: int=farm.coins
  var before:=raw()
  var prefs: Dictionary=farm.automation_settings()
  var net: Dictionary=farm.irrigation_status(0)
  await reveal(fields.field_scroll,nav)
  nav.grab_focus()
  key(KEY_SPACE)
  await settle()
  check(root.gui_get_focus_owner()==target and bounds(fields.field_scroll).encloses(bounds(target)),"%s keyboard navigation lands on exact visible control (%s / %s)"%[pair[0],bounds(target),bounds(fields.field_scroll)])
  if pair[0]=="AutomationJumpJobs":
   var switches: Array=[]
   for role in ["AutomationWater","AutomationHarvest","AutomationSow","AutomationCare"]:
    var control:=panel.find_child(role,true,false) as Control
    switches.append(bounds(control))
   check(switches.all(func(rect):return bounds(fields.field_scroll).encloses(rect)),"all four default job switches fit after the jobs landmark (%s / %s)"%[switches,bounds(fields.field_scroll)])
  check(prefs==farm.automation_settings() and net==farm.irrigation_status(0) and money==farm.coins and not game.pipe_editor.active and actions.is_empty() and before==raw(),"jump never builds, buys, toggles, advances or writes: "+str(pair[0]))

func run() -> void:
 farm=root.get_node("Farm")
 var dir: String=farm.save_dir
 if not farm.test_mode or not dir.is_absolute_path() or dir==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+dir) or not DirAccess.get_files_at(dir).is_empty() or not DirAccess.get_directories_at(dir).is_empty():
  push_error("An explicitly named new private --test save directory is required")
  quit(2);return
 path=dir.path_join("farm.json")
 root.size=Vector2i(900,600)
 change_scene_to_file("res://scenes/main.tscn")
 await scene_changed
 game=current_scene
 while not game._world_ready:await process_frame
 game.set_process(false)
 hud=game.hud
 await settle()
 farm.construction.operations.grant_materials(500,500)
 farm.coins=9000
 check(farm.construction.start("fields"),"construct all six starter-section beds before sowing fixtures")
 farm.construction.tick(100.)
 check(farm.construction.plot_open(5),"six physically available beds, not a virtual second row")
 farm.coins=350
 farm.weather="sun";farm.weather_mode="sun"
 for i in 6:dry(i,"",0.)
 check(farm.save_game(),"fresh actual farm saved once before comparison")
 farm.automation_action.connect(notice)
 click(hud.dashboard.find_child("Plant",true,false))
 await settle()
 fields=hud.field_ui;panel=fields.field_panel
 await verify_landmarks()
 if not farm.automation.has_method("preview_batch") or label("AutomationDispatchSummary")==null:
  check(false,"shipping dispatch API and field readout exist");quit(1);return
 assert_empty("sow","off"); assert_empty("not_a_job","unknown_kind")
 check(query("water",2).code=="locked" and query("water",-1).indices.is_empty(),"closed or invalid field never leaks targets")
 check(farm.upgrade_automation(0) and farm.set_automation_option(0,"water",true) and farm.set_automation_option(0,"sow",true),"set up real workbench and explicit workers")
 dry(0,"tomato",.14);dry(1,"tomato",.18)
 dry(3,"",0.,"carrot",1);dry(4,"",0.,"carrot",1);dry(5,"",0.,"carrot",1)
 var unit: int=farm.cultivation.seed_cost("carrot",1)
 farm.seeds=unit
 check(farm.save_game(),"persist budgets and planting recipes")
 var before:=raw()
 var serial: int=farm.plant_serial
 var water:=query("water")
 var sow:=query("sow")
 check(water.code=="ready" and water.indices==[0,1] and water.seed_cost==0,"actual cart row contains two eligible, not three or six")
 check(sow.code=="ready" and sow.indices==[3] and sow.seed_cost==unit,"three eligible empty beds but actual budget pays one")
 water.indices.clear();sow.indices.append(1000)
 for i in 8:fields.refresh()
 check(query("water").indices==[0,1] and query("sow").indices==[3] and before==raw() and farm.seeds==unit and farm.plant_serial==serial and actions.is_empty(),"refresh and mutated consumer arrays cannot reserve work, consume resources, or touch disk")
 check(label("AutomationDispatchSummary").text.contains("可排班 2 项") and label("AutomationWaterBatch").text.contains("1、2") and label("AutomationSowBatch").text.contains("耗种 %d 颗"%unit),"actual UI distinguishes eligible kinds and single affordable sow batch")
 farm._harvesting[0]=true
 check(query("water").indices==[1],"manually locked watering anchor is excluded from shared dispatch")
 farm._harvesting.erase(0)
 farm._harvesting[1]=true
 check(query("water").indices==[0],"manually locked other bed is excluded from same water batch")
 farm._harvesting.erase(1)
 wait_for_action()
 check(actions==[["water",0],["water",1]] and farm.seeds==unit and farm.automation_receipt(0,"sow").is_empty(),"two simultaneous previews allow one global job, not both jobs")
 check(save_states.size()==2 and save_states.all(func(r):return r.kind=="water" and r.waters==1 and r.preview=="busy"),"each event reads durable water; no speculative next job during publication")
 var pending:=dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
 if DirAccess.make_dir_absolute(pending)==OK:
  before=raw();wait_for_action()
  check(actions.size()==2 and before==raw() and farm.seeds==unit and farm.plots[3].crop=="","failed isolated disk write rolls back both sowing and bill")
  assert_empty("sow","write_retry")
  check(not label("AutomationSowBatch").visible,"failed work does not present a ready batch")
  check(DirAccess.remove_absolute(pending)==OK,"release only test-created empty fault fixture")
 else:check(false,"create isolated disk fault")
 wait_for_action()
 var receipt: Dictionary=farm.automation_receipt(0,"sow")
 check(actions.back()==["sow",4] and receipt.get("plots")==[4] and receipt.get("seeds_spent")==unit and save_states.back().seeds==0,"retry obeys live cursor and commits one affordable batch; never charges twice")
 # New seeds are dry: disable the other legitimate worker before testing the
 # held sow queue's single cadence, rather than assuming sow supersedes water.
 check(farm.set_automation_option(0,"water",false),"isolate sow after first round of global competition")
 farm.seeds=unit*2
 check(query("sow").indices==[5,3] and query("sow").seed_cost==unit*2,"circular field order follows previous anchor, not ascending UI order")
 farm.paused=true
 assert_empty("sow","paused")
 var count:=actions.size()
 wait_for_action()
 check(actions.size()==count and farm.seeds==unit*2 and not label("AutomationSowBatch").visible,"pause stops real tick and hides targets")
 farm.paused=false
 check(farm.automation.set_manual_hold(0,true),"take over field")
 assert_empty("sow","manual_hold")
 check(farm.automation.set_manual_hold(0,false),"return to automation")
 assert_empty("sow","resume_wait")
 farm.automation.tick(farm.automation.INTERVAL*.5)
 assert_empty("sow","resume_wait")
 farm.automation.tick(farm.automation.INTERVAL*.5)
 check(farm.automation_receipt(0,"sow").get("plots")==[5,3] and save_states.back().seeds==0 and farm.plant_serial==serial+3,"after a full interval, only two exact seed bills and three new beds total")
 check(farm.load_game(false,false) and farm.automation_upgrade_status(0).level==2 and farm.automation_receipt(0,"sow").is_empty() and query("sow").indices.is_empty(),"reload preserves opt-ins/seeds and jobs, no stale receipt or replay")
 dry(0,"tomato",.15);dry(1,"tomato",.16)
 check(farm.set_automation_option(0,"water",true) and farm.edit_irrigation_network(0,"pipe","1:0") and farm.edit_irrigation_network(0,"nozzle","1:0") and farm.set_irrigation_valve(0,true),"install disconnected physical nozzle and open its valve")
 count=actions.size()
 assert_empty("water","idle")
 wait_for_action()
 check(farm.automation_status(0).water_code=="unconnected" and actions.size()==count and int(farm.plots[0].waters)==0,"disconnected islands never get previewed water or imaginary cart fallback")
 # Mature and empty beds are not eligible for patrol; two masks on one bed
 # produce one conditional dispatch and one receipt, not two jobs.
 check(farm.set_automation_option(0,"care",true),"enable upgraded patrol explicitly")
 var cared: Dictionary=farm.plots[1]
 cared.merge({"weeds":true,"pests":true,"weed_mask":7,"pest_mask":5,"weed_done":false,"pest_done":false},true)
 fields.refresh()
 check(query("care").indices==[1] and query("care").seed_cost==0 and label("AutomationCareBatch").text.contains("第 2 畦"),"patrol forecasts one exact bed with both actual hazards")
 wait_for_action()
 check(farm.automation_receipt(0,"care").get("resolved",[])==["weed","pest"] and not cared.weeds and not cared.pests and query("care").code=="idle","two resolved hazards yield only one downstream patrol receipt")
 var old: Dictionary=farm.save_snapshot()
 old.erase("automation")
 check(farm._write_save(old,"farm.json") and farm.load_game(false,false) and farm.automation_upgrade_status(0).level==1 and not farm.automation_status(0).water,"legacy slot without settings remains free basic, opted out")
 assert_empty("sow","off")
 # Produce inventory has no warehouse slot cap. A large existing stock must not
 # masquerade as an overflow rejection, force an automatic sale, or lose lots.
 dry(0,"carrot",1.)
 farm.inventory["carrot"]=9000
 farm.inventory_lots["carrot"]=[{"qty":9000,"stars":1,"variant":"plain","giant":false}]
 var harvest: Dictionary=farm.cultivation.result(farm.plots[0])
 check(farm.set_automation_option(0,"harvest",true) and query("harvest").indices==[0],"high existing produce stock does not invent a storage-cap blocker")
 wait_for_action()
 var stocked: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
 check(farm.inventory.carrot==9000+int(harvest.amount) and int(stocked.inventory.carrot)==farm.inventory.carrot and farm.automation_receipt(0,"harvest").get("amount")==int(harvest.amount),"ordinary high-volume inventory and receipt gain exactly the real harvest units")
 # A second physical section uses the same absolute bed numbers as the field
 # cards. Its local first bed is 07, never "1" just because it is first here.
 farm.coins=9000
 farm.campaign.state().chapter=1
 check(farm.construction.start("fields"),"expand through shipping construction to second field")
 farm.construction.tick(100.)
 check(farm.fields.is_open(1) and farm.construction.plot_open(11),"second field physically unlocked")
 for id in range(6,12):dry(id,"",0.)
 dry(6,"carrot",.22)
 farm.plots[6].merge({"weeds":true,"weed_mask":3,"weed_done":false},true)
 check(farm.upgrade_automation(1) and farm.set_automation_option(1,"care",true),"enable independent South-section equipment")
 fields.open_fields(1)
 await settle()
 var disclosure:=panel.find_child("AutomationDisclosure",true,false) as Button
 if not disclosure.button_pressed:
  await reveal(fields.field_scroll,disclosure)
  click(disclosure)
  await settle()
 check(fields.field_index==1 and query("care",1).indices==[6] and label("AutomationCareBatch").is_visible_in_tree() and label("AutomationCareBatch").text.contains("7 畦") and not label("AutomationCareBatch").text.contains("1 畦"),"South field preview names absolute bed 7, not North bed 1")
 wait_for_action()
 var history:=panel.find_child("AutomationHistoryDisclosure",true,false) as Button
 if not history.button_pressed:
  await reveal(fields.field_scroll,history)
  click(history)
  await settle()
 check(farm.automation_receipt(1,"care").get("plots")==[6] and label("AutomationReceipts").text.contains("7 畦") and not label("AutomationReceipts").text.contains("1 畦"),"South patrol receipt names actual global bed 7")
 # Simulate a save from a newer client, only inside this explicitly empty test slot.
 var future:Dictionary=farm.save_snapshot()
 future.schema=int(future.schema)+1
 var faultfile:=FileAccess.open(path,FileAccess.WRITE)
 if faultfile!=null:
  faultfile.store_string(JSON.stringify(future))
  faultfile.close()
  before=raw()
  check(not farm.load_game(false,true) and farm.save_blocked(),"actual newer-format slot loads in read-only protection")
  assert_empty("harvest","save_blocked")
  count=actions.size()
  wait_for_action()
  check(before==raw() and actions.size()==count and not farm.upgrade_automation(0),"reading a forecast cannot overwrite the newer slot, upgrade or emit work")
 else:check(false,"create isolated newer-schema save fixture")
 print("AUTOMATION_SETTINGS_DISPATCH_RESULT ",checks-failures,"/",checks)
 game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
