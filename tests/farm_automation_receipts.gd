extends SceneTree
## Verifies the production Farm commit boundary. Run with --test and a fresh,
## explicit --save-dir; this fixture must not reuse a player or other test slot.
const RECEIPTS := preload("res://scripts/farm_automation_receipts.gd")
var farm: Node
var slot := ""
var checks := 0
var failures := 0
var after_commit: Array[bool] = []

func _initialize() -> void:
	print("FARM_AUTOMATION_RECEIPTS_PID ",OS.get_process_id())
	call_deferred("_run")

func verify(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func safe_slot() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if not arg.begins_with("--save-dir="):continue
		var explicit := arg.trim_prefix("--save-dir=")
		return farm.test_mode and explicit.is_absolute_path() and slot==explicit and slot!=OS.get_user_data_dir() 			and DirAccess.get_files_at(slot).is_empty() and DirAccess.get_directories_at(slot).is_empty()
	return false

func bed(index: int, crop: String, progress: float, moisture: float, last_crop := "", last_style := 0) -> void:
	var plot: Dictionary = farm.plots[index]
	plot.merge({"crop":crop,"progress":progress,"moisture":moisture,"watered":moisture>8.,"waters":0,"reserve":0,
		"weeds":false,"pests":false,"last_crop":last_crop,"last_style":last_style,"style":last_style},true)
	plot.erase("result")

func live(kind: String) -> Dictionary:
	return farm.automation_receipt(0,kind)

func disk() -> Dictionary:
	var snapshot: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot.path_join("farm.json")))
	return snapshot if snapshot is Dictionary else {}

func on_action(kind: String, index: int) -> void:
	var receipt := live(kind)
	var saved := disk()
	var recorded: bool = not receipt.is_empty() and index in receipt.plots and not saved.is_empty()
	if recorded and kind=="water":recorded = float(saved.plots[index].moisture)>25.
	if recorded and kind=="harvest":recorded = saved.plots[index].crop=="" and int(saved.inventory.get(receipt.product,0))>0
	if recorded and kind=="sow":recorded = str(saved.plots[index].crop)==str(receipt.product) and int(saved.seeds)==int(farm.seeds)
	after_commit.append(recorded)

func _run() -> void:
	farm = root.get_node("Farm")
	slot = farm.save_dir
	if not safe_slot():
		push_error("Please use an explicit empty private --test --save-dir.")
		quit(2)
		return
	farm.new_farm(false)
	farm.weather_mode = "sun"
	farm.weather = "sun"
	farm.day = 5
	farm.minute = 729.8
	verify(live("water").is_empty() and farm.automation_receipt(-1,"sow").is_empty() and farm.automation_receipt(0,"bad").is_empty(),"new slot and unknown lookups have no receipts")
	farm.automation_action.connect(on_action)
	bed(0,"carrot",.06,0.)
	bed(1,"tomato",.09,90.)
	bed(2,"tomato",.12,0.)
	var water_plots: Array[int] = [0,2]
	verify(farm.set_automation_option(0,"water",true) and farm._commit_automation_job("water",water_plots),"commit two dry beds on one row")
	var water := live("water")
	verify(water.get("sequence",0)==1 and water.get("plots",[])==[0,2] and water.get("count",0)==2 		and water.get("day",0)==5 and water.get("minute",0)==729 and water.get("product","_")=="" 		and water.get("amount",-1)==0 and water.get("seeds_spent",-1)==0,"water receipt shows exact successful coverage and in-game timestamp")
	var alias := live("water")
	if alias.has("plots"):alias.plots.append(300)
	verify(live("water").get("plots",[])==[0,2],"caller cannot edit stored plot list")
	# A valid new irrigation job cannot replace history when its write fails.
	bed(1,"tomato",.09,0.)
	var alternate: Array[int] = [1]
	var blocked := slot.path_join("farm.backup.%d.pending"%OS.get_process_id())
	if DirAccess.make_dir_absolute(blocked)==OK:
		var previous := FileAccess.get_file_as_string(slot.path_join("farm.json"))
		var accepted: bool = farm._commit_automation_job("water",alternate)
		var original_disk := previous==FileAccess.get_file_as_string(slot.path_join("farm.json"))
		verify(DirAccess.remove_absolute(blocked)==OK and not accepted and original_disk and live("water")==water,
			"failed durable write creates no new work or sequence and retains last genuine receipt")
	else:
		verify(false,"create private pending-write fixture")
	verify(farm._commit_automation_job("water",alternate),"healthy retry succeeds")
	verify(live("water").get("sequence",0)==2 and live("water").get("plots",[])==[1],"one latest value replaces the previous job instead of growing history")
	verify(farm.set_automation_option(0,"water",false) and not live("water").is_empty(),"disabling a worker does not erase a completed job")
	bed(0,"carrot",1.,100.)
	var quantity: int = farm.cultivation.result(farm.plots[0]).amount
	var only: Array[int] = [0]
	verify(farm.set_automation_option(0,"harvest",true) and farm._commit_automation_job("harvest",only),"durably harvest mature crop")
	var harvest := live("harvest")
	verify(harvest.get("sequence",0)==3 and harvest.get("plots",[])==[0] and harvest.get("product","")=="carrot" 		and harvest.get("amount",0)==quantity and harvest.get("seeds_spent",-1)==0,"receipt uses harvested units carried into stock")
	bed(0,"",0.,0.,"tomato",1)
	farm.seeds = 20
	var previous_seed: int = farm.seeds
	verify(farm.set_automation_option(0,"sow",true) and farm._commit_automation_job("sow",only),"durably resow one empty historical plot")
	var sow := live("sow")
	verify(sow.get("sequence",0)==4 and sow.get("plots",[])==[0] and sow.get("product","")=="tomato" 		and sow.get("amount",-1)==0 and sow.get("seeds_spent",0)==previous_seed-int(farm.seeds),"receipt shows only the exact saved seed debit")
	verify(after_commit==[true,true,true,true,true],"every action callback sees the durable job and its already-published receipt")
	verify(not disk().has("automation_receipts") and not disk().get("automation",{}).has("receipts"),"receipt is not saved")
	verify(farm.load_game(false,false) and live("water").is_empty() and live("harvest").is_empty() and live("sow").is_empty(),
		"reloading a saved farm clears the session receipts")
	bed(0,"",0.,0.,"tomato",1)
	verify(farm._commit_automation_job("sow",only) and live("sow").get("sequence",0)==1,"a new viewing session begins sequence again")
	farm.new_farm(false)
	verify(live("sow").is_empty(),"new farm also clears the session")
	var pure := RECEIPTS.new()
	var section_one: Array[int] = [6,7]
	var crossed: Array[int] = [5,6]
	pure.publish("water",section_one,1,2.)
	pure.publish("water",crossed,1,3.)
	pure.publish("harvest",only,1,3.,"carrot",0)
	verify(pure.latest(1,"water").get("plots",[])==[6,7] and pure.latest(0,"water").is_empty()
		and pure.latest(0,"harvest").is_empty(),"invalid work cannot jump sections or advertise zero yield")
	print("FARM_AUTOMATION_RECEIPTS_RESULT ",checks-failures,"/",checks)
	quit(1 if failures else 0)
