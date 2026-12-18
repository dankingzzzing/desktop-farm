extends SceneTree

const Sound := preload("res://scripts/casino_sound.gd")
var _total := 0
var _failed := 0

func _initialize() -> void:
	print("CASINO_SOUND_PID ", OS.get_process_id())
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	_total += 1
	if not ok:
		_failed += 1
		push_error(label)

func _run() -> void:
	var beds: Dictionary = {}
	for index in 4:
		var wav := Sound._make_bed(index)
		var bytes := wav.data
		_check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.loop_end == Sound.RATE * 6 and wav.mix_rate == Sound.RATE, "bed %d loops for 6 s" % index)
		_check(bytes.decode_s16(0) == 0 and bytes.decode_s16(bytes.size() - 2) == 0, "bed %d has silent loop edges" % index)
		var peak := 0
		for i in range(0, bytes.size(), 2):
			peak = maxi(peak, absi(bytes.decode_s16(i)))
		_check(peak > 1500 and peak < 20000, "bed %d is audible but not clipping" % index)
		beds[bytes.hex_encode().sha256_text()] = true
	_check(beds.size() == 4, "exterior and three floors have distinct beds")
	var expected := {"dice": 0, "peg": 0, "cards": 1, "cup": 1, "wheel": 2, "race": 2}
	for kind in expected:
		_check(Sound._cue_family(kind) == expected[kind], "foley family for " + kind)
	for index in 4:
		var wav := Sound._make_cue(index)
		var bytes := wav.data
		_check(wav.loop_mode == AudioStreamWAV.LOOP_DISABLED and bytes.size() == (Sound.RATE & ~1), "foley %d is a short one-shot" % index)
		_check(bytes.decode_s16(0) == 0 and bytes.decode_s16(bytes.size() - 2) == 0, "foley %d starts and ends without clicks" % index)
	print("CASINO_SOUND ", _total - _failed, "/", _total)
	quit(0 if _failed == 0 else 1)
