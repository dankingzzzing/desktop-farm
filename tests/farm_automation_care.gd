extends "res://tests/farm_automation_loop.gd"
## Additional focused coverage for cooperative station care.
var care_events: Array[int]=[]
var care_is_durable: Array[bool]=[]

func _observe(kind:String,index:int) -> void:
	if kind!="care":return
	care_events.append(index)
	var snap:=saved()
	var p:Dictionary=snap.get("plots",[])[index]
	care_is_durable.append(not p.weeds and not p.pests and int(p.weed_mask)==0 and int(p.pest_mask)==0)

func infestation(index:int,progress:=.30,weeds:=true,pests:=true) -> void:
	stage_plot(index,"carrot",progress,50.)
	farm.plots[index].merge({"weeds":weeds,"pests":pests,"weed_mask":7 if weeds else 0,"pest_mask":5 if pests else 0,
		"weed_done":false,"pest_done":false,"care_clock":0.},true)

func run() -> void:
	farm=root.get_node("Farm")
	slot=farm.save_dir
	if not safe_slot():quit(2);return
	print("FARM_CARE_PID ",OS.get_process_id())
	farm.new_farm(false)
	farm.weather="sun"
	farm.coins=420
	farm.construction.data().levels["fields"]=1
	infestation(0)
	infestation(1,.30,true,false)
	infestation(2,1.)
	infestation(6)
	check(farm.save_game(),"isolate and persist fixture")
	check(status().care_code=="needs_station" and not farm.set_automation_option(0,"care",true),"Level I cannot enable care")
	check(not farm.set_automation_option(1,"care",true) and not farm.set_automation_option(-1,"care",true),"other locked/index scope rejects")
	check(farm.upgrade_automation(0) and farm.automation_upgrade_status(0).care_cap==1 and not status().care,"one purchase unlocks but never turns care on")
	farm.automation.tick(period())
	check(farm.plots[0].weeds and farm.plots[0].pests,"upgrade alone does not heal")
	check(enable("care") and status().care_available and status().care_count>=2,"opt-in exposes actual workload")
	check(status().care_targets==[{"index":0,"weed":true,"pest":true},{"index":1,"weed":true,"pest":false}],"target list uses actual hazards and excludes mature or locked plots")
	farm.automation_action.connect(_observe)
	var before_seeds:int=farm.seeds
	var before_gold:int=farm.coins
	var before_xp:int=farm.progress_data.xp
	farm.automation.tick(period()-.10)
	check(care_events.is_empty(),"normal schedule, not early")
	farm.automation.tick(.11)
	check(care_events.size()==1 and care_is_durable==[true],"both hazards clear in the same already-saved plot, one event")
	if care_events.is_empty():quit(1);return
	var first:int=care_events[0]
	var later:int=1 if first==0 else 0
	check(farm.automation_receipt(0,"care").plots==[first] and farm.automation_receipt(0,"care").count==1,"receipt is exact, not fake capacity")
	var snapshot_receipt:Dictionary=farm.automation_receipt(0,"care")
	check(snapshot_receipt.get("resolved",[])==["weed","pest"],"receipt carries exactly both committed actions")
	snapshot_receipt.resolved.clear()
	check(farm.automation_receipt(0,"care").get("resolved",[])==["weed","pest"],"a caller cannot mutate the actual receipt")
	check(farm.plots[later].weeds and farm.plots[2].weeds and farm.plots[6].weeds,"mature, other team candidate and unopened area not touched")
	check(farm.seeds==before_seeds and farm.coins==before_gold and farm.progress_data.xp==before_xp,"no resources consumed or XP awarded")
	check(farm.automation.set_manual_hold(0,true),"manual takeover")
	farm.automation.tick(period())
	check(care_events.size()==1 and status().care and not status().care_available,"hold preserves toggle; no action")
	check(farm.automation.set_manual_hold(0,false),"hand control back")
	farm.automation.tick(period()*.5)
	check(care_events.size()==1,"release waits fresh cadence")
	farm.automation.tick(period()*.5)
	check(care_events.size()==2 and care_events[1]==later and care_is_durable==[true,true],"eligible work then resumes normally")
	check(farm.automation_receipt(0,"care").get("resolved",[])==["weed"],"weed-only receipt does not fabricate pest work")
	infestation(0,.30,false,true)
	farm.automation.tick(period())
	check(farm.automation_receipt(0,"care").get("resolved",[])==["pest"] and care_events.size()==3,"pest-only receipt does not fabricate weed work")
	infestation(0)
	var pixels:Dictionary=farm.plots[0].duplicate(true)
	var receipt:Dictionary=farm.automation_receipt(0,"care")
	check(farm.save_game(),"persist new hazard for write-failure check")
	var bytes:=FileAccess.get_file_as_bytes(slot.path_join("farm.json"))
	var pending:=slot.path_join("farm.backup.%d.pending"%OS.get_process_id())
	var obstruction:=DirAccess.make_dir_absolute(pending)==OK
	check(obstruction,"block only test backup staging")
	farm.automation.tick(period())
	var cleaned:=DirAccess.remove_absolute(pending)==OK
	check(cleaned and farm.plots[0]==pixels and bytes==FileAccess.get_file_as_bytes(slot.path_join("farm.json"))
		and care_events.size()==3 and farm.automation_receipt(0,"care")==receipt,"write failure rolls back both masks and emits no work")
	check(farm.load_game(false,false) and status().care and farm.automation_receipt(0,"care").is_empty(),"saved opt-in survives reload without replaying receipt")
	print("FARM_AUTOMATION_CARE_RESULT ",checks-fails,"/",checks)
	quit(int(fails>0))
