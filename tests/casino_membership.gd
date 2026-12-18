extends SceneTree
## Offline assets and entitlement checks plus atomic round-trip of a disposable slot.
const RULES := preload("res://scripts/casino_economy.gd")
const VISIT := "res://scripts/casino_visit.gd"

var farm
var checks := 0
var failures := 0
var notifications := 0
var statuses: Array[int] = []
var integration_finished := false

func _initialize() -> void:
	print("CASINO_MEMBERSHIP_TEST_PID ", OS.get_process_id())
	create_timer(70.).timeout.connect(func():quit(2))
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _run() -> void:
	farm = root.get_node("Farm")
	var args := OS.get_cmdline_user_args()
	if not farm.test_mode or not Array(args).any(func(a):return a.begins_with("--save-dir=") and not a.trim_prefix("--save-dir=").is_empty()) or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
		push_error("Pass --test and a new, empty --save-dir.")
		quit(2)
		return
	_rules()
	_slot()
	await _visit_membership()
	check(integration_finished,"Visit integration ran to completion")
	print("CASINO_MEMBERSHIP ", checks-failures, "/", checks)
	quit(1 if failures else 0)

func _rules() -> void:
	check(RULES.membership_minimum(1)==0 and RULES.membership_minimum(2)==10000 and RULES.membership_minimum(3)==100000 and RULES.membership_minimum(4)==-1,"one definition of the floor thresholds")
	check(RULES.has_floor_membership(1,0,0,1),"floor one remains public")
	check(RULES.floor_access_reason(4,0,0,1)=="invalid_floor","invalid floor is rejected")
	check(RULES.floor_access_reason(1,-1,100000,1)=="invalid_wallet" and RULES.floor_access_reason(2,20000,-1,2)=="invalid_wallet","negative wallet rejected")
	check(RULES.floor_access_reason(2,10000,0,4)=="invalid_membership","out-of-range tier cannot authorize entry")
	for n in [2,3]:
		var required:=RULES.membership_minimum(n)
		check(RULES.floor_access_reason(n,required-100,99,n)=="insufficient_assets","card alone cannot ascend below the threshold")
		check(RULES.floor_access_reason(n,required-100,100,1)=="membership_required","wealth alone cannot ascend")
		check(RULES.has_floor_membership(n,required-100,100,n),"redeemable chips count 1:1, including exact boundary")
	check(RULES.has_floor_membership(2,0,10000,3),"higher card includes the second floor")
	check(not RULES.has_floor_membership(3,0,100000,2),"lower card cannot borrow higher-tier access")
	check(RULES.has_floor_membership(3,RULES.MAX_INT,RULES.MAX_INT,3),"eligibility never adds amounts that could overflow")

func _slot() -> void:
	var original_dir: String=farm.save_dir
	var main := original_dir.path_join("farm.json")
	var backup := original_dir.path_join("farm.backup.json")
	farm.changed.connect(func():notifications+=1)
	farm.save_status_changed.connect(func():statuses.append(farm.casino_membership_tier))

	check(farm.casino_membership_tier==1 and farm.set_casino_wallet(9000,999),"a new slot starts with no card")
	var prior := FileAccess.get_file_as_string(main)
	var event_count := notifications
	check(not farm.issue_casino_membership(2) and not farm.issue_casino_membership(1) and not farm.issue_casino_membership(4),"denies insufficient assets, public and unknown membership requests")
	check(FileAccess.get_file_as_string(main)==prior and notifications==event_count and farm.casino_membership_tier==1,"denials do not touch disk or published state")
	check(farm.set_casino_wallet(9000,1000) and farm.issue_casino_membership(2),"explicit issue at the exact mixed-balance threshold")
	check(farm.coins==9000 and farm.casino_chips==1000 and farm.casino_membership_tier==2,"issue records membership without charging either balance")
	check(not farm.issue_casino_membership(2) and farm.load_game(false) and farm.casino_membership_tier==2,"duplicate request is a no-op and card survives reload")

	check(farm.set_casino_wallet(99999,0) and not farm.issue_casino_membership(3),"upper card cannot be issued one coin short")
	check(farm.set_casino_wallet(95000,5000),"prepare exact third floor threshold")
	var pending := original_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
	check(DirAccess.make_dir_absolute(pending)==OK,"simulate a persistence error before promotion")
	var old_main := FileAccess.get_file_as_string(main)
	var old_backup := FileAccess.get_file_as_string(backup)
	event_count=notifications
	statuses.clear()
	check(not farm.issue_casino_membership(3),"card is not activated when disk refuses to write")
	check(farm.casino_membership_tier==2 and farm.coins==95000 and farm.casino_chips==5000 and notifications==event_count and not statuses.has(3),"even callbacks never observe an unsaved third-floor card")
	check(FileAccess.get_file_as_string(main)==old_main and FileAccess.get_file_as_string(backup)==old_backup,"failed card issue preserves saved generations byte-for-byte")
	check(DirAccess.remove_absolute(pending)==OK and farm.issue_casino_membership(3),"retry succeeds after the write failure is gone")
	check(not farm.issue_casino_membership(2) and farm.load_game(false) and farm.casino_membership_tier==3 and farm.coins==95000 and farm.casino_chips==5000,"higher card survives actual reload without charging or downgrading")

	var legacy: Dictionary = farm.save_snapshot()
	legacy.erase("casino_membership_tier")
	check(farm._saved_data_valid(legacy),"same-schema legacy save without membership is valid")
	var unsupported: Dictionary=legacy.duplicate(true)
	for value in [0,4,2.4,"3",true,null]:
		unsupported["casino_membership_tier"]=value
		check(not farm._saved_data_valid(unsupported),"malformed membership cannot confer authorization: %s"%[value])
	unsupported["casino_membership_tier"]=3.0
	check(farm._saved_data_valid(unsupported),"round-tripped JSON numbers are accepted as exact tiers")

	farm.save_dir=original_dir.path_join("other_farm")
	check(DirAccess.make_dir_absolute(farm.save_dir)==OK,"second slot fixture")
	var file:=FileAccess.open(farm.save_dir.path_join("farm.json"),FileAccess.WRITE)
	if file==null:
		check(false,"write a legacy second slot")
		return
	check(file.store_string(JSON.stringify(legacy)),"write a legacy second slot")
	file.close()
	check(farm.load_game(false) and farm.casino_membership_tier==1 and farm.coins==95000 and farm.casino_chips==5000,"rich older save starts without any card and does not inherit a different farm's card")
	check(farm.issue_casino_membership(3) and farm.casino_membership_tier==3,"eligible player may explicitly choose the third floor card first")
	farm.new_farm(false)
	check(farm.casino_membership_tier==1,"starting fresh cannot carry a card to a new game")



## Exercise shipping Visit callbacks and controls in the same private fixture.
## Positions are fixture anchors; native walkability is covered separately.
func _visit_membership() -> void:
	check(farm.set_casino_wallet(95_000,5_000), "prepare exact 3F test wallet without membership")
	var visit = load(VISIT).new()
	root.add_child(visit)
	visit.set_physics_process(false)
	visit._finish_arrival()
	visit._interact("entrance")
	await physics_frame
	if visit.floor_index!=1:
		check(false, "membership integration can reach public foyer")
		visit.queue_free()
		return
	var ui: CanvasLayer=visit.screen
	ui.action.emit("membership",3)
	check(farm.casino_membership_tier==1, "bare callback without opening the actual counter cannot issue a card")
	visit.body.position = visit.EXIT+Vector3.UP*.02
	visit._interact(visit._target())
	ui.action.emit("membership",3)
	check(ui.is_open() and ui.find_child("CasinoMembership3",true,false)==null and farm.casino_membership_tier==1, "exit is exchange-only even if issued a valid membership callback")
	ui.action.emit("close",null)
	visit.body.position = visit.LIFT_LANDING
	visit._interact(visit._target())
	ui.action.emit("floor",3)
	check(visit.floor_index==1 and visit._pending_floor==0, "wealth alone cannot get past the actual lift callbacks")
	ui.action.emit("close",null)
	visit.body.position = visit.CASHIER+Vector3.UP*.02
	visit._interact(visit._target())
	var member_button := ui.find_child("CasinoMembership3",true,false) as Button
	check(is_instance_valid(member_button) and not member_button.disabled, "eligible front-desk control offers explicit issue")
	ui.action.emit("membership",3.0)
	ui.action.emit("membership",true)
	check(farm.casino_membership_tier==1, "float and boolean callback payloads cannot issue a card")
	if is_instance_valid(member_button):member_button.pressed.emit()
	check(farm.casino_membership_tier==3 and farm.coins==95_000 and farm.casino_chips==5_000,"actual button persists the tier without a charge")
	ui.action.emit("close",null)
	visit.body.position = visit.LIFT_LANDING
	visit._interact(visit._target())
	ui.action.emit("floor",3)
	check(visit._pending_floor==3 and visit.floor_index==1, "approved ascent waits for the real gate")
	var r := InputEventKey.new()
	r.physical_keycode=KEY_R
	r.pressed=true
	visit.handle_input(r)
	check(not ui.is_open() and visit._pending_floor==3,"receipt shortcut cannot race an already approved transition")
	check(farm.set_casino_wallet(94_999,5_000),"external change while approval is pending")
	visit._advance_doorman(1.)
	check(visit.floor_index==1 and visit._pending_floor==0,"pending approval rechecks assets before room switch")
	check(farm.set_casino_wallet(95_000,5_000),"restore exact threshold")
	visit._interact(visit._target())
	ui.action.emit("floor",3)
	visit._advance_doorman(1.)
	if visit.floor_index!=3:
		check(false,"active card and threshold reach actual third floor")
		visit.queue_free()
		return

	visit.body.position=Vector3(0,.02,2.5)
	await physics_frame
	if visit._target()!="table":
		check(false,"real 3F wheel entry available to fixture")
		visit.queue_free()
		return
	visit._interact(visit._target())
	var fallback:=InputEventKey.new()
	fallback.physical_keycode=KEY_TAB
	fallback.pressed=true
	check(visit.handle_input(fallback),"explicit wheel keyboard fallback for legacy membership checks")
	ui._set_direct_results(true)
	# Deliberate loss with known exact result; not chosen using the live RNG.
	var fixture_rng := RandomNumberGenerator.new()
	fixture_rng.seed=56230
	visit._rng.seed=fixture_rng.seed
	var before_rng:int=visit._rng.state
	var wager := {"choice":"number:%d"%((fixture_rng.randi_range(0,36)+1)%37),"wager":60}
	var pending: String=farm.save_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
	var before_text := FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json"))
	check(DirAccess.make_dir_absolute(pending)==OK,"hold the actual backup staging path for failed wager")
	ui.action.emit("bet",wager)
	check(farm.casino_chips==5000 and farm.casino_membership_tier==3 and ui._history.is_empty() and visit._rng.state==before_rng,"failed wager rolls back wallet, luck and receipt without affecting tier")
	check(FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json"))==before_text and DirAccess.remove_absolute(pending)==OK,"aborted wager never changes authoritative save")
	ui.action.emit("bet",wager)
	check(farm.casino_chips==4940 and farm.casino_membership_tier==3 and ui._history.size()==1 and visit._rng.state==fixture_rng.state,"real committed loss retains the card but drops below the 3F threshold")
	var after_rng:int=visit._rng.state
	ui.action.emit("bet",wager)
	check(not ui._table_allowed and ui._history.size()==1 and visit._rng.state==after_rng and farm.casino_chips==4940,"below-threshold callback cannot start, advance, or spend on a second round")

	ui.action.emit("close",null)
	check(farm.set_casino_wallet(500,0),"simulate liquidity lower than even 2F minimum while upstairs")
	visit.body.position=visit.LIFT_LANDING
	visit._interact(visit._target())
	ui.action.emit("floor",2)
	check(visit.floor_index==2,"downward evacuation works even when no longer qualified to ascend to that floor")
	visit._interact(visit._target())
	ui.action.emit("floor",1)
	check(visit.floor_index==1,"public-floor return remains available after loss")
	visit.queue_free()
	await process_frame
	integration_finished=true
