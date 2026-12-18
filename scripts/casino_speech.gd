extends Node
## Short, original nonverbal voices for explicit conversations. No samples,
## words, random calls, outcome cues, global buses or external assets.
const RATE := 16000
const VOICE_DB := -20.0
const ROLES := {
	"dice_dealer": Vector3(225., .22, .88),
	"cashier": Vector3(182., .08, .74),
	"mechanic": Vector3(202., .40, .87),
	"card_dealer": Vector3(264., .51, .88),
	"tea_server": Vector3(299., .69, .77),
	"usher": Vector3(244., .27, .90),
	"croupier": Vector3(214., .66, .81),
	"steward": Vector3(232., .35, .66),
	"curator": Vector3(194., .55, .84),
	"arcade_helper": Vector3(292., .21, .98),
	"bench_visitor": Vector3(274., .58, .93),
	"coatroom_attendant": Vector3(281., .30, .68),
	"salon_visitor": Vector3(257., .10, .81),
	"lounge_attendant": Vector3(308., .42, .86),
	"window_visitor": Vector3(218., .82, .70),
	"lift_concierge": Vector3(143., .32, .80),
}
const DEFAULT := Vector3(250., .46, .82)
# start, length, starting semitone, ending semitone
const HELLO := [Vector4(.012, .140, -2., 2.0), Vector4(.178, .118, 2., -.5), Vector4(.322, .164, -1., 3.2)]
const FIRM := [Vector4(.012, .119, .4, -2.8), Vector4(.155, .170, -1.3, -4.0)]

var _voice: AudioStreamPlayer
var _farm: Node
var _clips: Dictionary = {}

func _ready() -> void:
	name = "CasinoSpeech"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_farm = get_node_or_null("/root/Farm")
	_voice = AudioStreamPlayer.new()
	_voice.name = "NpcVoice"
	_voice.volume_db = VOICE_DB
	_voice.max_polyphony = 1
	add_child(_voice)
	_voice.finished.connect(_on_finished)
	set_process(false)

func play_voice(role: String, stern: bool = false) -> bool:
	# Only intentional user interaction calls this. Muted voices are dropped,
	# never queued, and rapid E repeats cannot restart the same syllable.
	if not is_instance_valid(_voice) or _voice.playing or not _allows_output():
		return false
	var known := role if ROLES.has(role) else ""
	var key := "%s:%d" % [known,int(stern)]
	if not _clips.has(key):
		_clips[key] = _make_voice(known, stern)
	_voice.stream = _clips[key]
	_voice.play()
	set_process(true)
	return true

func stop() -> void:
	if is_instance_valid(_voice):
		_voice.stop()
	set_process(false)

func _allows_output() -> bool:
	return (is_inside_tree() and not get_tree().paused and _window_is_focused()
		and is_instance_valid(_farm) and not bool(_farm.get("muted")))

func _window_is_focused() -> bool:
	return get_window().has_focus()

func _process(_delta: float) -> void:
	if not _allows_output():
		stop()

func _on_finished() -> void:
	set_process(false)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		stop()

func _exit_tree() -> void:
	stop()

static func _make_voice(role: String, stern: bool) -> AudioStreamWAV:
	var profile: Vector3 = ROLES.get(role, DEFAULT)
	var phrase := FIRM if stern else HELLO
	var wav := AudioStreamWAV.new()
	wav.mix_rate = RATE
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var pcm := PackedByteArray()
	pcm.resize(roundi(RATE * (.355 if stern else .520)) * 2)
	for index in phrase.size():
		_write_syllable(pcm, phrase[index], index, profile, stern)
	wav.data = pcm
	return wav

static func _write_syllable(pcm: PackedByteArray, phrase_shape: Vector4, index: int, profile: Vector3, stern: bool) -> void:
	var start := roundi(phrase_shape.x * RATE)
	var count := roundi(phrase_shape.y * RATE)
	var f0 := profile.x * (.92 if stern else 1.0)
	# Two broad vowel resonances. Morph their amplitudes instead of filtering
	# with unstable high-Q recurrences or encoding a recognizable phrase.
	var front := fposmod(profile.y + .39 * index, 1.0)
	var low := _vowel(f0, lerpf(340., 630., front), lerpf(1470., 920., front))
	var high := _vowel(f0, lerpf(580., 310., front), lerpf(1000., 1610., front))
	var source := 2957 + roundi(profile.y * 1021.) + 443*index
	var angle := 0.0
	var air := 0.0
	for i in count:
		var pos := float(i) / float(count - 1)
		var pitch := lerpf(phrase_shape.z, phrase_shape.w, smoothstep(.03, .95, pos))
		pitch += .43 * sin(TAU * (1.54*pos + .09*float(index)))
		angle += TAU * f0 * pow(2.,pitch / 12.) / RATE
		var glide := smoothstep(.08,.86,pos)
		var signal_value := 0.0
		for harmonic in low.size():
			var weight := lerpf(low[harmonic], high[harmonic], glide)
			signal_value += weight * sin(float(harmonic + 1) * angle + float(harmonic) * .51)
		source = (source * 16807) % 2147483647
		var previous := air
		air += (float(source) / 1073741823.5 - 1.0 - air) * .39
		var onset := 1.0 - smoothstep(.0,.25,pos)
		var env := smoothstep(0.,.18,pos)*(1.0-smoothstep(.49,1.,pos))
		var breath := (air - previous * .49) * .082 * onset
		var sample := (signal_value*.55 + breath) * env * profile.z
		pcm.encode_s16(2*(start+i), roundi(clampf(sample,-.72,.72) * 32767.))

static func _vowel(base: float, f1: float, f2: float) -> PackedFloat32Array:
	var weights := PackedFloat32Array()
	var gain := 0.0
	for harmonic in range(1, 9):
		var hz := float(harmonic) * base
		var r1 := (hz-f1)/184.
		var r2 := (hz-f2)/303.
		var weight := (.125 + .58 * exp(-.5*r1*r1) + .35 * exp(-.5*r2*r2)) / pow(float(harmonic), .76)
		weights.append(weight)
		gain += weight
	for k in weights.size():
		weights[k] /= gain
	return weights
