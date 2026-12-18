extends SceneTree

const Sound := preload("res://scripts/casino_sound.gd")
var _total := 0
var _failed := 0

class MixProbe extends Sound:
	var audible := true
	func _audible() -> bool:
		return audible

func _initialize() -> void:
	print("CASINO_SOUND_PID ", OS.get_process_id())
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	_total += 1
	if not ok:
		_failed += 1
		push_error(label)

func _peak(bytes: PackedByteArray) -> int:
	var peak := 0
	for i in range(0, bytes.size(), 2):
		peak = maxi(peak, absi(bytes.decode_s16(i)))
	return peak

func _silent_edges(bytes: PackedByteArray) -> bool:
	return bytes.decode_s16(0) == 0 and bytes.decode_s16(bytes.size() - 2) == 0

func _run() -> void:
	var beds: Dictionary = {}
	for index in 4:
		var wav := Sound._make_bed(index)
		var bytes := wav.data
		_check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.loop_end == Sound.RATE * 6 and wav.mix_rate == Sound.RATE, "bed %d loops for 6 s" % index)
		_check(_silent_edges(bytes), "bed %d has silent loop edges" % index)
		var peak := _peak(bytes)
		_check(peak > 1500 and peak < 20000, "bed %d is audible but not clipping" % index)
		beds[bytes.hex_encode().sha256_text()] = true
	_check(beds.size() == 4, "exterior and three floors have distinct beds")
	var engine := Sound._make_engine()
	_check(engine.loop_mode == AudioStreamWAV.LOOP_FORWARD and engine.loop_end == Sound.RATE * 2, "engine loops for 2 s")
	_check(_silent_edges(engine.data) and _peak(engine.data) < 14500 and _peak(engine.data) > 3000, "engine is soft with a click-free wrap")

	var cues: Dictionary = {}
	for phase: String in ["start", "reveal", "transition"]:
		for kind: String in Sound.TRANSITIONS if phase == "transition" else Sound.TABLE_KINDS:
			var wav := Sound._make_cue(kind, phase)
			var bytes := wav.data
			var tag := "%s %s" % [phase, kind]
			var peak := _peak(bytes)
			_check(wav.loop_mode == AudioStreamWAV.LOOP_DISABLED and bytes.size() == roundi(Sound.RATE * (.24 if phase == "reveal" else .49)) * 2, tag + " is a short one-shot")
			_check(_silent_edges(bytes) and peak > 850 and peak < 16000, tag + " has silent edges and headroom")
			cues[bytes.hex_encode().sha256_text()] = true
	_check(cues.size() == 15, "each material and phase has its own cue")

	var mix := MixProbe.new()
	root.add_child(mix)
	mix.set_process(false)
	mix._process(.40)
	_check(mix._beds[0].playing and mix._beds[0].volume_linear > Sound.SILENT, "start exterior bed on first audible frame")
	mix.set_arrival_motion(1.0)
	mix._process(.18)
	_check(mix._engine.playing and mix._engine.volume_linear > Sound.SILENT, "actual exterior motion ramps in engine")
	mix.set_arrival_motion(0.0)
	mix._process(.30)
	_check(not mix._engine.playing, "stopped car fades engine out")
	mix.set_room(1)
	mix._process(.10)
	var partial := mix._beds[0].volume_linear
	_check(partial > Sound.SILENT and mix._beds[1].volume_linear > Sound.SILENT, "entrance overlaps beds while crossfading")
	mix.set_room(0)
	_check(is_equal_approx(mix._beds[0].volume_linear, partial), "quick re-entry retains current gain without a restart")
	mix.set_room(2)
	mix.set_arrival_motion(1.0)
	mix._process(.70)
	_check(not mix._engine.playing and not mix._beds[0].playing and not mix._beds[1].playing and mix._beds[2].playing, "room cutoff suppresses engine and retires faded beds")
	mix.play_table("no-such-table")
	_check(not mix._table.playing, "unknown table does not play sound")
	mix.play_table("cards")
	var start := mix._table.stream
	_check(mix._table.playing and start != null, "accepted cards has material onset")
	mix.play_reveal("cards")
	var reveal := mix._table.stream
	_check(mix._table.playing and reveal != start and mix._table.volume_db <= -24.0, "reveal replaces the table lane with lower-level foley")
	mix.play_transition("lift")
	_check(mix._transition.playing and mix._table.playing, "physical transition has its own quieter lane")
	mix.stop_table()
	_check(not mix._table.playing and mix._transition.playing, "closing panel stops only table foley")
	mix.audible = false
	mix._process(.01)
	_check(not mix._transition.playing and not mix._beds[2].playing, "losing output permission stops active audio immediately")
	mix.play_reveal("dice")
	_check(not mix._table.playing, "muted or unfocused reveal is skipped, not queued")
	mix.audible = true
	mix._process(.01)
	_check(mix._beds[2].playing and not mix._table.playing, "returning resumes the bed, not obsolete one-shots")
	mix._silence()
	mix.queue_free()
	# AudioServer removes stopped streams on its next mix/update cycle.
	# Wait in wall time too, so --fixed-fps does not skip that cycle.
	var until := Time.get_ticks_msec() + 120
	while Time.get_ticks_msec() < until:
		await process_frame
	print("CASINO_SOUND ", _total - _failed, "/", _total)
	quit(0 if _failed == 0 else 1)
