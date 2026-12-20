extends "res://tests/farm_automation_loop.gd"
## Full project entry, synthetic field layouts, production mutations and save.
var event_receipts:Array[Dictionary] = []
const HandoffLayout:=preload("res://scripts/ranch_layout.gd")

func two_fields() -> bool:
	restore_fixture()
	var build=farm.construction
	build.operations.grant_materials(500,500)
	farm.coins=9000
	if not check(build.start("fields"),"raise initial crop beds using the normal construction path"):return false
	build.tick(100.)
	farm.campaign.state().chapter=1
	if not check(build.start("fields"),"connect the second field using the normal construction path"):return false
	build.tick(100.)
	if not check(farm.fields.is_open(0) and farm.fields.is_open(1) and not farm.fields.is_open(2),
		"two real fields open while the third is locked"):return false
	for i in range(12):stage_plot(i,"",0.,0.)
	return true

func mode(section:int,kind:String) -> bool:
	return farm.set_automation_option(section,kind,true)

func held(section:int,takeover:bool) -> bool:
	return farm.automation.set_manual_hold(section,takeover)

func why(section:int,kind:String,code:String,can_work:bool) -> bool:
	var s:Dictionary=farm.automation_status(section)
	var have_reason:bool=not str(s.get(kind+"_reason","")).strip_edges().is_empty()
	var hint:String=str(s.get(kind+"_hint","")).strip_edges()
	return s.get(kind+"_code")==code and bool(s.get(kind+"_available",false))==can_work and have_reason and not hint.is_empty()

func observe_action(kind:String,index:int) -> void:
	on_action(kind,index)
	event_receipts.append(farm.automation_receipt(HandoffLayout.field_for_plot(index),kind))

func test_takeover() -> void:
	if not two_fields():return
	stage_plot(0,"carrot",1.,100.)
	stage_plot(1,"tomato",.02,0.)
	stage_plot(2,"",0.,0.,"carrot",1)
	stage_plot(6,"cabbage",1.,100.)
	if not check(mode(0,"water") and mode(0,"harvest") and mode(0,"sow") and mode(1,"harvest"),
		"set explicit different policies for the two fields"):return
	var flags:Dictionary=farm.automation_settings()
	var before:=FileAccess.get_file_as_string(slot.path_join("farm.json"))
	check(not held(2,true) and not farm.automation.manual_hold(2),"manual takeover cannot unlock a field")
	check(held(0,true) and farm.automation.manual_hold(0) and not farm.automation.manual_hold(1)
		and farm.automation_settings()==flags and FileAccess.get_file_as_string(slot.path_join("farm.json"))==before,
		"manual takeover is scoped session state, not a saved policy change")
	check(why(0,"water","manual_hold",false) and why(0,"harvest","manual_hold",false) and why(0,"sow","manual_hold",false)
		and why(1,"harvest","ready",true),"held operations explain the takeover while a neighbor remains ready")
	var seeds_before:int=farm.seeds
	farm_tick(4.)
	check(report==[["harvest",6]] and amount("cabbage")>0 and farm.plots[6].crop=="",
		"another field can work normally during takeover")
	check(farm.plots[0].crop=="carrot" and farm.plots[1].moisture==0. and farm.plots[2].crop==""
		and amount("carrot")==0 and farm.seeds==seeds_before,"held field does not water, harvest or sow during a long interval")
	check(farm.harvest_field(0)>0 and farm.water_field(0)>0 and farm.plant_plot(2,"carrot") and farm.automation.manual_hold(0)
		and report==[["harvest",6]],"manual cultivation remains available and emits no worker transaction")
	stage_plot(0,"",0.,0.)
	stage_plot(1,"tomato",.02,100.)
	stage_plot(2,"",0.,0.,"carrot",1)
	var resumed_seed_stock:int=farm.seeds
	report.clear()
	farm.advance(period()-.10,false)
	check(held(0,false) and not farm.automation.manual_hold(0) and farm.automation_settings()==flags
		and why(0,"sow","resume_wait",false),
		"resume restores the exact prior switches")
	farm.advance(.13,false)
	check(report.is_empty() and farm.plots[2].crop=="" and farm.seeds==resumed_seed_stock,
		"nearly due global clock cannot release a catch-up job on resume")
	farm_tick()
	if report.is_empty():farm_tick()
	check(report==[["sow",2]] and farm.plots[2].crop=="carrot"
		and farm.seeds==resumed_seed_stock-farm.cultivation.seed_cost("carrot",1),
		"after a fresh cadence the old policy executes one real sow, not a backlog")

func test_blocked_reasons() -> void:
	restore_fixture()
	if not check(mode(0,"water") and mode(0,"harvest") and mode(0,"sow"),"set tools to inspect their blocked reasons"):return
	stage_plot(0,"",0.,0.)
	stage_plot(1,"",0.,0.)
	stage_plot(2,"",0.,0.)
	check(why(0,"sow","no_history",false) and status().sow_count==0 and str(status().sow_reason).contains("手"),
		"empty bed without history guides a manual first sow")
	stage_plot(0,"",0.,0.,"carrot",1)
	farm.seeds=farm.cultivation.seed_cost("carrot",1)-1
	check(why(0,"sow","seed_shortage",false) and status().sow_count==0 and str(status().sow_hint).contains("种"),
		"resource shortage takes actual prior style cost into account")
	stage_plot(0,"",0.,0.,"bread_tree",0)
	farm.seeds=99
	check(why(0,"sow","crop_locked",false) and status().sow_count==0,
		"available seeds do not conceal unmet crop unlock")
	stage_plot(0,"carrot",.12,0.)
	farm.weather="rain"
	farm.weather_mode="rain"
	check(why(0,"water","rain",false) and status().water_count==0 and str(status().water_reason).contains("雨"),
		"rain explicitly explains irrigation is unnecessary")
	farm.weather="sun"
	farm.weather_mode="sun"
	farm.plots[0].reserve=farm.cultivation.RESERVE_READY
	check(why(0,"water","reservoir_wait",false) and status().water_count==0,
		"a pending reservoir refill is distinguished from adequately moist soil")
	stage_plot(0,"carrot",.12,85.)
	check(why(0,"water","adequate",false) and status().water_count==0,"actual moisture prevents work")
	stage_plot(0,"carrot",.12,0.)
	check(why(0,"water","ready",true) and status().water_count==1,"dry growing crop is actually ready")
	check(why(1,"sow","locked",false) and not farm.automation_status(1).open,"unopened fields report their lock honestly")
	farm.paused=true
	check(why(0,"water","paused",false) and status().water_count==1,
		"global pause blocks actual work without losing the underlying eligible count")
	farm_tick(3.)
	check(report.is_empty(),"blocked status cannot fabricate actions")
	farm.paused=false

func validate_receipt(kind:String,plots:Array,seq:int,product:String,quantity:int,spent:int) -> bool:
	var row:Dictionary=farm.automation_receipt(0,kind)
	return row.get("section")==0 and row.get("kind")==kind and row.get("plots")==plots and row.get("count")==plots.size() \
		and row.get("sequence")==seq and row.get("day")==farm.day and row.get("minute")==floori(float(farm.minute)) \
		and row.get("product")==product and row.get("amount")==quantity and row.get("seeds_spent")==spent

func test_receipts() -> void:
	restore_fixture()
	event_receipts.clear()
	stage_plot(0,"tomato",.04,0.)
	stage_plot(1,"pumpkin",.04,0.)
	stage_plot(2,"carrot",1.,100.,"carrot",1)
	if not check(mode(0,"water") and mode(0,"harvest") and mode(0,"sow"),"enable confirmed receipt types"):return
	check(farm.automation_receipt(0,"water").is_empty() and farm.automation_receipt(-1,"sow").is_empty()
		and farm.automation_receipt(0,"fake").is_empty(),"no receipt for unworked or invalid requests")
	farm_tick()
	check(validate_receipt("water",[0,1],1,"",0,0) and report==[["water",0],["water",1]]
		and event_receipts.size()==2 and event_receipts[0]==event_receipts[1]
		and event_receipts[0]==farm.automation_receipt(0,"water"),
		"one durable row job yields one receipt with two actual beds and same snapshot in both events")
	var copy:Dictionary=farm.automation_receipt(0,"water")
	if copy.has("plots"):copy.plots.append(99)
	copy["amount"]=987
	check(validate_receipt("water",[0,1],1,"",0,0),"editing caller receipt cannot alter session data")
	var harvest_expected:Dictionary=farm.cultivation.result(farm.plots[2])
	farm_tick()
	check(validate_receipt("harvest",[2],2,"carrot",int(harvest_expected.amount),0) and amount("carrot")==int(harvest_expected.amount)
		and event_receipts.size()==3 and event_receipts[2]==farm.automation_receipt(0,"harvest"),
		"harvest receipt has exactly the posted crop, plot and durable inventory quantity")
	var actual_seed_cost:int=farm.cultivation.seed_cost("carrot",1)
	var seeds_before:int=farm.seeds
	farm_tick()
	check(validate_receipt("sow",[2],3,"carrot",0,actual_seed_cost) and farm.seeds==seeds_before-actual_seed_cost
		and event_receipts.size()==4 and event_receipts[3]==farm.automation_receipt(0,"sow"),
		"bee receipt shows the exact lasting debit for its historical crop, not a harvest")
	check(durable_notices.size()>=4 and durable_notices.slice(-4).all(func(ok:bool):return ok),
		"actual save state was already durable when each event was delivered")
	check(farm.set_automation_option(0,"water",false) and farm.set_automation_option(0,"sow",false),
		"disable unrelated tools while isolating write failure")
	var world_bridge:Node3D=game.world.garden.get_node_or_null("FarmAutomationWorld")
	var harvester:Node3D=world_bridge.worker(0,"harvest") if world_bridge else null
	await process_frame
	await process_frame
	if not check(harvester!=null and harvester.get_meta("last_work_indices",PackedInt32Array())==PackedInt32Array([2]),
		"world animation acknowledges only the accepted plot"):return
	var old_receipt:Dictionary=farm.automation_receipt(0,"harvest")
	var old_count:int=amount("carrot")
	var old_events:int=event_receipts.size()
	stage_plot(0,"carrot",1.,100.)
	var pending:=slot.path_join("farm.backup.%d.pending"%OS.get_process_id())
	if not check(DirAccess.make_dir_absolute(pending)==OK,"obstruct only isolated backup write path"):return
	farm_tick()
	var removed:=DirAccess.remove_absolute(pending)==OK
	await process_frame
	await process_frame
	check(removed and old_receipt==farm.automation_receipt(0,"harvest") and old_count==amount("carrot")
		and old_events==event_receipts.size() and farm.plots[0].crop=="carrot"
		and why(0,"harvest","write_retry",true) and status().water_code!="write_retry"
		and harvester.get_meta("last_work_indices",PackedInt32Array())==PackedInt32Array([2]),
		"failed save preserves prior receipt, plot, inventory and animation marker")
	farm_tick()
	var did_retry:Dictionary=farm.automation_receipt(0,"harvest")
	check(did_retry.get("plots")==[0] and did_retry.get("sequence")==4 and did_retry.get("amount")==amount("carrot")-old_count,
		"successful retry publishes next sequence without a skipped number or duplicate harvest")
	check(held(0,true) and farm.save_game() and not saved().get("automation",{}).has("manual_hold")
		and not saved().get("automation",{}).has("receipts"),"session hold and receipts are absent from configuration payload")
	var stored:Dictionary=farm.automation_settings()
	report.clear()
	event_receipts.clear()
	check(farm.load_game(false,false) and farm.automation_settings()==stored and not farm.automation.manual_hold(0)
		and farm.automation_receipt(0,"harvest").is_empty() and farm.automation_receipt(0,"water").is_empty()
		and farm.automation_receipt(0,"sow").is_empty() and report.is_empty() and event_receipts.is_empty(),
		"reloading keeps durable switches but clears manual hold, receipts and presentation events")
	stage_plot(0,"carrot",1.,100.)
	farm_tick()
	var fresh:Dictionary=farm.automation_receipt(0,"harvest")
	check(fresh.get("sequence")==1 and fresh.get("plots")==[0],"a new loaded session starts its receipt sequence at 1")

func run() -> void:
	farm=root.get_node("Farm")
	slot=farm.save_dir
	print("FARM_HANDOFF_PID ",OS.get_process_id())
	if not safe_slot():
		push_error("Pass --test with a fresh absolute --save-dir for this suite.")
		quit(2)
		return
	if not farm.has_method("automation_receipt") or not farm.automation.has_method("set_manual_hold"):
		push_error("Farm handoff/receipt APIs unavailable.")
		quit(3)
		return
	farm.automation_action.connect(observe_action)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	if check(await frame_until(func():return game._world_ready,50.),"original world boots headlessly"):
		game.set_process(false)
		test_takeover()
		test_blocked_reasons()
		await test_receipts()
	game.queue_free()
	await process_frame
	await process_frame
	print("FARM_HANDOFF_RESULT ",checks-fails,"/",checks)
	quit(int(fails>0))
