extends Node
## Original local PCM. One quiet bed per room, movement-driven engine and
## material foley. No cue takes a wager, result, prediction or wallet value.
const RATE := 11025
const SILENT := .0001
const BED_GAIN := .063095734
const ENGINE_GAIN := .039810717
const TABLE_KINDS := ["dice", "peg", "cards", "cup", "wheel", "race"]
const TRANSITIONS := ["entry", "lift", "park"]
# Only the nearest work prop speaks; no unsolicited distant play or crowd reactions.
const STAFF_ROLES := ["cashier", "tea_server", "steward"]
const STAFF_RADIUS := 5.5

var _beds: Array[AudioStreamPlayer] = []
var _cached_cues: Dictionary = {}
var _table: AudioStreamPlayer
var _transition: AudioStreamPlayer
var _engine: AudioStreamPlayer
var _staff_voice: AudioStreamPlayer3D
var _staff_motion: Node
var _ear: Camera3D
var _staff_role := ""
var _modal: Callable
var _room := 0
var _motion := 0.0
var _can_play := false

func _ready() -> void:
	name = "CasinoSoundscape"
	for index in 4:
		_beds.append(_player("RoomBed%d" % index))
	_table = _player("TableFoley")
	_transition = _player("TransitionFoley")
	_engine = _player("ArrivalEngine")

func _player(label: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = label
	player.volume_linear = SILENT
	add_child(player)
	return player

func set_room(index: int) -> void:
	if index < 0 or index > 3 or _room == index:
		return
	stop_table()
	_room = index
	if _room != 0:
		_motion = 0.0
	if _can_play and _audible():
		_switch_bed()

# The casino renders in its own SubViewport/World3D. The emitter must share
# that world with the visitor's ears, rather than live on the CanvasLayer.
func bind_staff_room(floor_root: Node3D, listener: Camera3D, panel_open: Callable) -> void:
	if is_instance_valid(_staff_motion) and _staff_motion.is_connected(&"work_contact", _staff_contact):
		_staff_motion.disconnect(&"work_contact", _staff_contact)
	if is_instance_valid(_staff_voice):
		_staff_voice.stop()
		_staff_voice.queue_free()
	_staff_voice = null
	_staff_motion = null
	_staff_role = ""
	_ear = listener
	_modal = panel_open
	if not is_instance_valid(listener) or not listener.is_inside_tree():
		return
	# No other world listener is created or moved.
	listener.get_viewport().audio_listener_enable_3d = _room != 0
	if _room < 1 or _room > STAFF_ROLES.size():
		return
	var cast := floor_root.get_node_or_null("CasinoStaff")
	if cast == null:
		return
	_staff_role = STAFF_ROLES[_room - 1]
	for worker in cast.get_children():
		if str(worker.get_meta(&"role", "")) != _staff_role:
			continue
		var motion := worker.get_node_or_null("RoleMotion")
		var prop := worker.get_node_or_null("WorkProp_" + _staff_role) as Node3D
		if motion == null or not motion.has_signal(&"work_contact") or prop == null:
			return
		_staff_motion = motion
		_staff_voice = AudioStreamPlayer3D.new()
		_staff_voice.name = "StaffPropFoley"
		_staff_voice.max_distance = STAFF_RADIUS
		_staff_voice.unit_size = 1.3
		_staff_voice.volume_db = -23.
		_staff_voice.max_db = -25.
		_staff_voice.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		prop.add_child(_staff_voice)
		_staff_motion.connect(&"work_contact", _staff_contact)
		return

func _staff_contact() -> void:
	if not is_instance_valid(_staff_voice) or not is_instance_valid(_ear) or not _audible():
		return
	if not _staff_voice.is_visible_in_tree() or not _ear.is_current() or _ear.get_world_3d() != _staff_voice.get_world_3d():
		return
	if _ear.global_position.distance_squared_to(_staff_voice.global_position) >= STAFF_RADIUS * STAFF_RADIUS:
		return
	if _modal.is_valid() and bool(_modal.call()):
		return
	var key := "staff:" + _staff_role
	if not _cached_cues.has(key):
		_cached_cues[key] = _make_staff_contact(_staff_role)
	_staff_voice.stream = _cached_cues[key]
	_staff_voice.play()

func set_arrival_motion(speed: float) -> void:
	_motion = clampf(speed, 0.0, 1.0) if _room == 0 else 0.0

func play_table(kind: String) -> void:
	if _room > 0 and kind in TABLE_KINDS:
		_one_shot(_table, kind, "start", -23.0)

func play_reveal(kind: String) -> void:
	if _room > 0 and kind in TABLE_KINDS:
		_one_shot(_table, kind, "reveal", -24.0)

func play_transition(kind: String) -> void:
	if kind in TRANSITIONS:
		_one_shot(_transition, kind, "transition", -25.0)

func stop_table() -> void:
	if is_instance_valid(_table):
		_table.stop()

func _one_shot(player: AudioStreamPlayer, kind: String, phase: String, db: float) -> void:
	if not is_instance_valid(player) or not _audible():
		return
	var key := phase + ":" + kind
	if not _cached_cues.has(key):
		_cached_cues[key] = _make_cue(kind, phase)
	player.stream = _cached_cues[key]
	player.volume_db = db
	player.play()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and not _beds.is_empty():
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
	stop_table()
	_transition.stop()
	_engine.stop()
	_engine.volume_linear = SILENT
	if is_instance_valid(_staff_voice):
		_staff_voice.stop()
	_can_play = false

func _process(delta: float) -> void:
	if not _audible():
		if _can_play or _table.playing or _transition.playing or (is_instance_valid(_staff_voice) and _staff_voice.playing):
			_silence()
		return
	if not _can_play:
		_can_play = true
		_switch_bed()
	# Each room keeps its own fading player. A quick 1→2→1 reuses room 1
	# at its current level instead of cutting a half-faded bed to restart it.
	for index in _beds.size():
		var player := _beds[index]
		if not player.playing:
			continue
		var target := BED_GAIN if index == _room else SILENT
		player.volume_linear = move_toward(player.volume_linear, target, delta * BED_GAIN / .65)
		if index != _room and is_equal_approx(player.volume_linear, SILENT):
			player.stop()
	_mix_engine(delta)

func _switch_bed() -> void:
	var player := _beds[_room]
	if player.playing:
		return
	if player.stream == null:
		player.stream = _make_bed(_room)
	player.volume_linear = SILENT
	player.play()

func _mix_engine(delta: float) -> void:
	var travel := _motion if _room == 0 else 0.0
	if travel > 0.0 and not _engine.playing:
		if _engine.stream == null:
			_engine.stream = _make_engine()
		_engine.volume_linear = SILENT
		_engine.play()
	if not _engine.playing:
		return
	var target := lerpf(SILENT, ENGINE_GAIN, travel)
	_engine.volume_linear = move_toward(_engine.volume_linear, target, delta * ENGINE_GAIN / .28)
	_engine.pitch_scale = move_toward(_engine.pitch_scale, lerpf(.84, 1.04, travel), .75 * delta)
	if travel == 0.0 and is_equal_approx(_engine.volume_linear, SILENT):
		_engine.stop()

static func _make_bed(room_index: int) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	data.resize(RATE * 6)
	match room_index:
		0:
			# Open air and two distant lantern-like tones through the glass.
			_grain(data, .00, 6.0, .085, .48, .026, 127)
			_note(data, .30, 1.45, 82.41, .14, .20, .0)
			_note(data, 3.12, 1.65, 123.47, .12, .17, .0)
		1:
			# A workshop-hall fan under the brushed bass and muted bronze.
			_grain(data, .00, 6.0, .033, .58, .056, 259)
			_note(data, .20, .62, 146.83, .24, .14, .05)
			_note(data, .87, .55, 220., .19, .21, .16)
			_note(data, 2.22, .70, 293.66, .16, .26, .13)
			_note(data, 3.22, 1.12, 130.81, .21, .11, .04)
			_note(data, 4.74, .62, 261.63, .15, .20, .13)
		2:
			# Rounded notes and a low, dry air texture, as around curtains.
			_grain(data, .00, 6.0, .041, .52, .020, 463)
			_note(data, .20, 1.55, 130.81, .30, .29, .06)
			_note(data, .87, 1.33, 311.13, .21, .18, .10)
			_note(data, 2.80, .90, 392., .15, .21, .10)
			_note(data, 3.63, 1.70, 233.08, .20, .21, .05)
		3:
			# The open observatory gets a little air and long bell tails.
			_grain(data, .00, 6.0, .065, .45, .032, 761)
			_note(data, .18, 2.45, 98., .30, .48, .02)
			_note(data, .62, 2.10, 293.66, .13, .55, .12)
			_note(data, 3.30, 2.43, 146.83, .25, .58, .06)
			_note(data, 4.28, 1.45, 440., .13, .39, .09)
	return _wav(data, true)

static func _make_staff_contact(role: String) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	data.resize(roundi(RATE * .29))
	match role:
		"cashier":
			# Finger pad taps the dry paper tally; no coin or cash-register flourish.
			_grain(data, .012, .075, .43, .13, .20, 4871)
			_note(data, .015, .067, 182., .17, .10, .09)
		"tea_server":
			# A cup settles against a saucer on the tray. No jingling fanfare.
			_note(data, .012, .145, 716., .19, .026, .18)
			_note(data, .014, .072, 1171., .080, .038, .03)
			_grain(data, .011, .038, .17, .08, .52, 4951)
		"steward":
			# Soft brush of a page/binding opposite the horse table.
			_grain(data, .012, .184, .55, .32, .24, 5059)
			_grain(data, .140, .085, .19, .20, .12, 5077)
	return _wav(data, false)

static func _make_engine() -> AudioStreamWAV:
	# A steady small motor rather than an animated throttle stinger.
	var data := PackedFloat32Array()
	data.resize(RATE * 2)
	for i in data.size():
		var t := float(i) / RATE
		var edge := mini(i, data.size() - 1 - i)
		var ramp := smoothstep(0.0, 28.0, float(edge))
		data[i] = (sin(TAU * 51.0 * t) * .22 + sin(TAU * 102.0 * t) * .095 + sin(TAU * 153.0 * t) * .043) * ramp
	_grain(data, 0.0, 2.0, .085, .40, .12, 2091)
	return _wav(data, true)

static func _make_cue(kind: String, phase: String) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	data.resize(roundi(RATE * (.24 if phase == "reveal" else .49)))
	if phase == "reveal":
		# The last visible contact only; no musical interval or outcome branch.
		match kind:
			"dice": _tap(data, .012, 211., .24, 61)
			"peg": _tap(data, .015, 487., .20, 67)
			"cards": _grain(data, .012, .12, .29, .22, .43, 71)
			"cup": _tap(data, .010, 559., .19, 73)
			"wheel": _tap(data, .013, 297., .23, 79)
			"race": _tap(data, .016, 156., .25, 83)
		return _wav(data, false)
	if phase == "transition":
		match kind:
			"entry":
				_grain(data, .015, .23, .20, .23, .074, 311)
				_tap(data, .22, 147., .18, 313)
			"lift":
				_grain(data, .01, .29, .18, .30, .056, 317)
				_tap(data, .24, 408., .17, 331)
			"park":
				_grain(data, .02, .37, .21, .25, .038, 337)
				_tap(data, .17, 91., .22, 347)
		return _wav(data, false)
	match kind:
		"dice":
			_tap(data, .018, 174., .32, 17)
			_tap(data, .107, 241., .25, 29)
			_tap(data, .245, 195., .19, 37)
		"peg":
			_tap(data, .022, 402., .29, 43)
			_tap(data, .12, 571., .20, 47)
			_tap(data, .302, 474., .16, 53)
		"cards":
			_grain(data, .016, .16, .38, .17, .40, 91)
			_grain(data, .103, .14, .23, .28, .31, 97)
		"cup":
			_grain(data, .027, .22, .24, .26, .080, 103)
			_tap(data, .105, 492., .22, 107)
			_tap(data, .251, 412., .16, 113)
		"wheel":
			_grain(data, .014, .36, .21, .32, .14, 131)
			for i in 4:
				_tap(data, .07 + .057 * i + .008 * i * i, 360. - 41. * i, .19 - .026 * i, 139+i)
		"race":
			_tap(data, .032, 151., .25, 149)
			_tap(data, .098, 149., .19, 151)
			_tap(data, .247, 153., .22, 157)
			_tap(data, .307, 159., .16, 163)
	return _wav(data, false)

static func _tap(data: PackedFloat32Array, at: float, hz: float, gain: float, seed_: int) -> void:
	_note(data, at, .092, hz, gain * .75, .084, .67)
	_grain(data, at, .040, gain * .42, .12, .34, seed_)

static func _grain(data: PackedFloat32Array, offset: float, length: float, gain: float, attack: float, filter: float, seed_: int) -> void:
	var start := roundi(offset * RATE)
	var count := mini(roundi(length * RATE), data.size() - start)
	var state := seed_
	var low := 0.0
	for i in count:
		state = (state * 16807) % 2147483647
		var white := float(state) / 1073741823.5 - 1.0
		low += (white - low) * filter
		var t := float(i) / float(count - 1)
		var envelope := smoothstep(0.0, attack, t) * (1.0 - smoothstep(attack, 1.0, t))
		data[start + i] += low * envelope * gain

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
