extends "res://tests/casino_staff_lift.gd"
## Production physical table FX: no changes to the user's own saves, camera, or audio files.
## --game selects an activated stage. --route verifies all activated stages in one process.
const CASES := {
	"dice": [1, false, "high"],
	"peg": [1, true, "middle"],
	"cards": [2, false, "low"],
	"cup": [2, true, "middle"],
	"wheel": [3, false, "number:0"],
	"race": [3, true, "gold"],
}
const ORDER := ["dice","peg","cards","cup","wheel","race"]
const START_WALLET := 120_000
const TEST_CHIPS := 400

var atmosphere: Node3D
var station_actor: Node3D
var lamp: OmniLight3D
var foley: AudioStreamPlayer3D
var line := "table"
var suite := "dice"

func _initialize() -> void:
	print("CASINO_ATMOS_PROFILE_PID ",OS.get_process_id())
	create_timer(165.).timeout.connect(func():quit(90))
	call_deferred("_run")

func snap() -> Dictionary:
	return atmosphere.snapshot()

func switch_to(id:String) -> bool:
	var entry: Array=CASES[id]
	var side:bool=entry[1]
	if is_instance_valid(atmosphere):
		var old:WeakRef=weakref(atmosphere)
		visit._switch_room(int(entry[0]))
		await settle()
		if not verify(old.get_ref()==null,"previous room's local emitter is released"):return false
	else:
		visit._switch_room(int(entry[0]))
	await physics_frame
	await physics_frame
	line="secondary" if side else "table"
	var actor_name:="CasinoLiveSecondary" if side else "CasinoLiveTable"
	station_actor=visit.set_piece.get_node(actor_name) as Node3D
	if side:
		if not await leg(Vector2(0,5.50)):return false
		if not await leg(Vector2(6.5,-1.25)):return false
	else:
		if not await leg(Vector2(0.,2.5)):return false
	if not verify(visit._target()==line,"actual visitor reaches "+id+" table"):return false
	return true

func open_table() -> bool:
	# The normal E view, as opposed to clicking a specific physical control.
	visit.view.look_at(station_actor.global_position+Vector3(0,1.75,0),Vector3.UP)
	await physics_frame
	await invoke_world()
	return verify(visit.screen.is_open() and visit._table_target==line,"local profile bound after normal table entry")

func should_quiet() -> bool:
	var cur:=snap()
	return cur.mode=="" and cur.eligible==0 and cur.played==0 and not foley.playing

func checks_for(id:String) -> bool:
	var chosen:String=CASES[id][2]
	if not await switch_to(id):return false
	if not verify(farm.set_casino_wallet(START_WALLET,TEST_CHIPS),"synthetic wallet for "+id):return false
	if not await open_table():return false
	atmosphere=station_actor.get_node_or_null("TableAtmosphere") as Node3D
	if not verify(atmosphere!=null and atmosphere.has_method("snapshot"),id+" production actor mounts its own profile"):return false
	lamp=atmosphere.get_node_or_null("PracticalLight") as OmniLight3D
	foley=atmosphere.get_node_or_null("LocalFoley") as AudioStreamPlayer3D
	if not verify(lamp!=null and foley!=null and lamp.get_world_3d()==visit.view.get_world_3d() and foley.get_world_3d()==lamp.get_world_3d() and foley.max_distance>0. and foley.max_distance<8. and lamp.omni_range>0. and lamp.omni_range<=3. and foley.max_polyphony==1 and is_equal_approx(foley.volume_db,-23.) and snap().kind==id,id+" pools light and sound only around this table in the first-person world"):return false
	await settle()
	if not verify(should_quiet(),id+" idle motion never starts a profile or a foley cue"):return false
	await record_frame("atmos_"+id+"_idle",true)
	var stake:int=visit._spatial_rules.min_bet
	var quote:={"wager":stake,"choice":chosen}
	var records:int=visit.screen._history.size()
	var limit:int=visit.screen.get_script().get_script_constant_map()["HISTORY_LIMIT"]
	var expected_history:=mini(records+1,limit)
	var save:String=farm.save_dir.path_join("farm.json")
	var disk:=FileAccess.get_file_as_string(save)
	var rng_before:int=visit._rng.state
	if not verify(not visit._settle_bet({"wager":stake,"choice":"invalid-qa"}) and should_quiet() and visit._rng.state==rng_before,id+" invalid attempt neither arms cues nor advances RNG"):return false
	if id=="cup":
		if not await observe_free(quote,records,disk):return false
		rng_before=visit._rng.state
	var pending:String=farm.save_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
	if not verify(DirAccess.make_dir_absolute(pending)==OK,"intercept only the isolated atomic save"):return false
	var rejected:bool=not visit._settle_bet(quote)
	var failed:=snap()
	if not verify(DirAccess.remove_absolute(pending)==OK and rejected and failed.mode!="recorded" and not foley.playing and FileAccess.get_file_as_string(save)==disk and visit._rng.state==rng_before and visit.screen._history.size()==records,
		id+" failed save cannot arm a recorded cue or spend synthetic funds"):return false
	if not verify(visit._settle_bet(quote) and snap().mode=="recorded" and visit.screen._history.size()==expected_history,
		id+" successful atomic receipt alone arms recorded-mode feedback"):return false
	var saved_history:Array=visit.screen._history.duplicate(true)
	var saved_record:Dictionary=visit.screen._record.duplicate(true)
	var recent:Dictionary=saved_history[0]
	if not verify(saved_record.choice==chosen and int(saved_record.wager)==stake and int(saved_record.chips)==farm.casino_chips
		and str(recent.outcome)==str(saved_record.outcome) and int(recent.wager)==stake and int(recent.end)==farm.casino_chips
		and int(recent.net)==int(saved_record.delta) and int(recent.gross)==int(saved_record.payout),
		id+" newest receipt matches exact committed choice, amounts, and resulting wallet"):return false
	var board:Control=visit.screen._tableau
	board.set_process(false)
	var idle_energy:float=lamp.light_energy
	if not verify(not visit._settle_bet(quote) and visit.screen._history==saved_history and visit.screen._record==saved_record,
		id+" repeated confirmation during replay cannot add charges or restart its envelope"):return false
	var maximum:=idle_energy
	var prior_hits:=0
	var all_forward:=true
	var was_muted:bool=farm.muted
	var recorded_state:int=visit._rng.state
	for n in range(1,101):
		board.elapsed=board.length*n/101.
		visit._sync_world_frame()
		var frame:=snap()
		var hits:int=frame.eligible
		all_forward=all_forward and hits>=prior_hits
		# The test advances the production replay clock, filtering wall-clock/render cadence.
		atmosphere._process(board.length/101.)
		if n==39:
			await record_frame("atmos_"+id+"_play",true)
			farm.muted=false # armed while muted; must not backfill after unmuting.
			visit.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			atmosphere.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			visit._sync_world_frame()
			all_forward=all_forward and snap().eligible==hits and not foley.playing
		prior_hits=hits
		maximum=maxf(maximum,lamp.light_energy)
		if not verify_graph_bounds(frame):return false
	farm.muted=was_muted
	if not verify(all_forward and prior_hits>0 and prior_hits<=12 and maximum>idle_energy+.01 and snap().played==0 and not foley.playing and visit._rng.state==recorded_state and visit.screen._history==saved_history,
		id+" progress triggers bounded local light/eligible cues once while mute and focus reject audio"):return false
	print("ATMOS_NUMERICS ",id," eligible=",prior_hits," base=",idle_energy," peak=",maximum)
	# Complete once, then refresh the same phase and request completion again.
	board.complete_replay()
	visit._sync_world_frame()
	var done:=snap()
	board.complete_replay()
	visit._sync_world_frame()
	if not verify(snap().eligible==done.eligible and snap().played==done.played and not foley.playing and visit.screen._history==saved_history and visit._rng.state==recorded_state,
		id+" repeated end frames do not replay sounds or settlement"):return false
	visit.handle_input(key_down(KEY_ESCAPE))
	await settle()
	if not verify(not visit.screen.is_open() and should_quiet(),id+" Escape clears cue state and stops local sound"):return false
	if not await open_table():return false
	if not verify(should_quiet(),id+" reopen does not resume previous table feedback"):return false
	return await skip_path(id,quote)

func verify_graph_bounds(frame:Dictionary) -> bool:
	if is_finite(lamp.light_energy) and lamp.light_energy>=0. and lamp.light_energy<2. and not frame.audio_playing:return true
	return verify(false,"local muted envelope is finite, bounded and cannot play audio")

func observe_free(quote:Dictionary,records:int,disk:String) -> bool:
	if not verify(visit._start_cup_observation() and snap().mode=="observe" and not visit._settle_bet(quote),"free observation arms its own non-recorded profile, rejects pre-observation commitment"):return false
	var board:Control=visit.screen._tableau
	board.set_process(false)
	var start_rng:int=visit._rng.state
	var prev:=0
	var born:=lamp.light_energy
	var max_light:=born
	for n in range(1,100):
		board.elapsed=board.length*n*.01
		visit._sync_world_frame()
		var cur:=snap()
		max_light=maxf(lamp.light_energy,max_light)
		atmosphere._process(board.length*.01)
		if n==39:await record_frame("atmos_cup_free_observe",true)
		prev=int(cur.eligible)
	var same:bool=not visit._start_cup_observation() and visit._rng.state==start_rng and prev>0 and snap().played==0 and not foley.playing
	board.complete_replay()
	visit._sync_world_frame()
	return verify(same and max_light>born+.01 and visit.screen._history.size()==records and FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json"))==disk,"free shift cues follow a single observation; no writes or recorded play")

func skip_path(id:String,quote:Dictionary) -> bool:
	if id=="cup":
		if not verify(visit._start_cup_observation(),"fresh cup observation after reopening"):return false
		visit.screen._tableau.complete_replay()
		visit._sync_world_frame()
	visit.screen._set_direct_results(true)
	if not verify(visit._settle_bet(quote),id+" real instant results still settle normally"):return false
	await settle()
	var frame:=snap()
	if not verify(not foley.playing and frame.played==0 and frame.eligible<=1 and not visit.screen._tableau.busy,
		id+" direct-result path never showers skipped sounds"):return false
	visit.screen._set_direct_results(false)
	visit.handle_input(key_down(KEY_ESCAPE))
	if not verify(not visit.screen.is_open() and should_quiet(),id+" clears profile after instant result too"):return false
	if DisplayServer.get_name()!="headless" and "--audio-check" in OS.get_cmdline_user_args():
		return await exercise_real_emitter(id,quote)
	return true

func exercise_real_emitter(id:String,quote:Dictionary) -> bool:
	if not await open_table():return false
	if id=="cup":
		if not visit._start_cup_observation():return false
		visit.screen._tableau.complete_replay()
		visit._sync_world_frame()
	var master:=AudioServer.get_bus_index("Master")
	if not verify(root.has_focus() and master>=0,id+" foreground native audio-check fixture has focus"):return false
	var before_mute:=AudioServer.is_bus_mute(master)
	# The proof observes a real playback state without emitting any audible test sound.
	AudioServer.set_bus_mute(master,true)
	farm.muted=false
	var accepted:bool=visit._settle_bet(quote)
	var legacy:=visit.soundscape.get_node("TableFoley") as AudioStreamPlayer
	var board:=visit.screen._tableau as Control
	board.set_process(false)
	var reached:=false
	for n in range(1,91):
		board.elapsed=board.length*n*.01
		visit._sync_world_frame()
		if snap().played>0 and foley.playing:
			reached=true
			break
	var audio:=foley.stream as AudioStreamWAV
	var neutral:bool=accepted and reached and snap().played==1 and not legacy.playing and audio!=null and not audio.stereo and audio.mix_rate==16000 and audio.get_length()<.25 and audio.get_length()>=.04
	visit.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	atmosphere.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var halted:=not foley.playing
	# Emulate fast compositor refresh and then playback completion; stale contacts may not play.
	for n in range(91,100):
		board.elapsed=board.length*n*.01
		visit._sync_world_frame()
	board.complete_replay()
	visit._sync_world_frame()
	var no_retrigger:bool=snap().played==1 and not foley.playing and not legacy.playing
	farm.muted=true
	AudioServer.set_bus_mute(master,before_mute)
	visit.handle_input(key_down(KEY_ESCAPE))
	return verify(neutral and halted and no_retrigger and should_quiet(),id+" real native mono PCM source fires once, no legacy double cue; focus-out stops and cannot replay it")

func test_tour() -> bool:
	var route:=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--game="):suite=arg.trim_prefix("--game=")
		if arg=="--route":route=true
	if not verify(CASES.has(suite),"known route "+suite):return false
	if "--narrow" in OS.get_cmdline_user_args():root.size=Vector2i(900,600)
	farm.casino_membership_tier=3
	farm.muted=true # Objective state and mesh checks, not auditory claims.
	if not farm.set_casino_wallet(START_WALLET,TEST_CHIPS):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	var games:Array=ORDER if route else [suite]
	for id:String in games:
		if not await checks_for(id):return false
	return true
