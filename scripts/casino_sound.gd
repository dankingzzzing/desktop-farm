extends Node
## Original, local PCM. No endless layers or win-specific sounds.
const RATE := 11025
const SILENT := .0001
const BED_GAIN := .063095734

var _beds: Array[AudioStreamPlayer] = []
var _cached_beds: Dictionary = {}
var _cached_cues: Dictionary = {}
var _cue := AudioStreamPlayer.new()
var _room := 0
var _active_bed := -1
var _can_play := false

func _ready() -> void:
	name = "CasinoSoundscape"
	for index in 2:
		var player := AudioStreamPlayer.new()
		player.name = "RoomBed%d" % index
		player.volume_linear = SILENT
		add_child(player)
		_beds.append(player)
	_cue.name = "TableFoley"
	_cue.volume_db = -16.
	add_child(_cue)

func set_room(index: int) -> void:
	if index < 0 or index > 3:
		return
	_room = index
	if _can_play:
		_switch_bed()

func play_table(kind: String) -> void:
	if not _audible():
		return
	var family := _cue_family(kind)
	if not _cached_cues.has(family):
		_cached_cues[family] = _make_cue(family)
	_cue.stream = _cached_cues[family]
	_cue.play()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and _beds.size() == 2:
		_silence()

func _audible() -> bool:
	if not is_inside_tree() or not get_window().has_focus():
		return false
	var farm := get_node_or_null("/root/Farm")
	return farm != null and not bool(farm.get("muted"))

func _silence() -> void:
	for player in _beds:
		player.stop()
		player.volume_linear = SILENT
	_cue.stop()
	_active_bed = -1
	_can_play = false

func _process(delta: float) -> void:
	var audible := _audible()
	if audible != _can_play:
		_can_play = audible
		if not audible:
			_silence()
			return
		_switch_bed()
	if not audible:
		return
	var step := delta * BED_GAIN * 2.5
	for index in 2:
		var player := _beds[index]
		if not player.playing:
			continue
		player.volume_linear = move_toward(player.volume_linear, BED_GAIN if index == _active_bed else SILENT, step)
		if index != _active_bed and player.volume_linear <= SILENT:
			player.stop()

func _switch_bed() -> void:
	if _active_bed >= 0 and int(_beds[_active_bed].get_meta("room_index", -1)) == _room:
		return
	var next := 1 if _active_bed == 0 else 0
	var player := _beds[next]
	if not _cached_beds.has(_room):
		_cached_beds[_room] = _make_bed(_room)
	player.stop()
	player.set_meta("room_index", _room)
	player.stream = _cached_beds[_room]
	player.volume_linear = SILENT
	player.play()
	_active_bed = next

static func _cue_family(kind: String) -> int:
	match kind:
		"dice", "peg": return 0
		"cards", "cup": return 1
		"wheel", "race": return 2
	return 3

static func _make_bed(room_index: int) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	data.resize(RATE * 6)
	match room_index:
		0:
			# A low electric lantern hum, with two soft notes from behind the door.
			_note(data, .30, 1.45, 82.41, .14, .20, .0)
			_note(data, 3.12, 1.65, 123.47, .12, .17, .0)
		1:
			# Bright bronze taps over a brushed bass: the lively entrance hall.
			_note(data, .20, .62, 146.83, .24, .14, .05)
			_note(data, .87, .55, 220., .19, .21, .16)
			_note(data, 2.22, .70, 293.66, .16, .26, .13)
			_note(data, 3.22, 1.12, 130.81, .21, .11, .04)
			_note(data, 4.74, .62, 261.63, .15, .20, .13)
		2:
			# Muted piano-like thirds, fewer transients around the velvet tables.
			_note(data, .20, 1.55, 130.81, .30, .29, .06)
			_note(data, .87, 1.33, 311.13, .21, .18, .10)
			_note(data, 2.80, .90, 392., .15, .21, .10)
			_note(data, 3.63, 1.70, 233.08, .20, .21, .05)
		3:
			# A soft clean octave and high bell, spaced like the open observatory.
			_note(data, .18, 2.45, 98., .30, .48, .02)
			_note(data, .62, 2.10, 293.66, .13, .55, .12)
			_note(data, 3.30, 2.43, 146.83, .25, .58, .06)
			_note(data, 4.28, 1.45, 440., .13, .39, .09)
	return _wav(data, true)

static func _make_cue(family: int) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	data.resize(RATE >> 1)
	match family:
		0:
			_note(data, .01, .12, 176., .40, .05, .65)
			_note(data, .08, .11, 249., .37, .05, .62)
			_note(data, .15, .12, 162., .27, .06, .50)
		1:
			_note(data, .02, .13, 143., .30, .11, .70)
			_note(data, .08, .19, 326., .23, .12, .30)
		2:
			_note(data, .01, .10, 113., .36, .07, .50)
			_note(data, .12, .10, 167., .34, .07, .44)
			_note(data, .24, .16, 210., .27, .07, .32)
		_:
			_note(data, .01, .18, 195., .25, .16, .22)
	return _wav(data, false)

static func _note(data: PackedFloat32Array, offset: float, length: float, hz: float, gain: float, attack_ratio: float, edge: float) -> void:
	var start := roundi(offset * RATE)
	var count := mini(roundi(length * RATE), data.size() - start)
	for i in count:
		var position := float(i) / float(count - 1)
		var envelope := smoothstep(0., attack_ratio, position) * (1. - smoothstep(attack_ratio, 1., position))
		var phase := (TAU * hz / RATE) * float(i)
		var tone := sin(phase) + edge * (.5 * sin(phase * 2.013) + .25 * sin(phase * 3.86))
		data[start + i] += tone * envelope * gain

static func _wav(samples: PackedFloat32Array, looping: bool) -> AudioStreamWAV:
	var audio := AudioStreamWAV.new()
	audio.mix_rate = RATE
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	var pcm := PackedByteArray()
	pcm.resize(samples.size() * 2)
	for i in samples.size():
		pcm.encode_s16(i * 2, roundi(clampf(samples[i], -0.85, 0.85) * 32767.))
	audio.data = pcm
	if looping:
		audio.loop_mode = AudioStreamWAV.LOOP_FORWARD
		audio.loop_end = samples.size()
	return audio
