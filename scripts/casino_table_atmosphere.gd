extends Node3D
## Presentation only. Receives a replay mode and progress; never inputs, picks, money or outcomes.
## Add one explicit path per reviewed round. Runtime never scans the filesystem for profiles.
const ALLOWLIST := {
	"dice":"res://scripts/casino_atmo_dice.gd",
	"peg":"res://scripts/casino_atmo_peg.gd",
	"cards":"res://scripts/casino_atmo_cards.gd",
	"cup":"res://scripts/casino_atmo_cup.gd",
	"wheel":"res://scripts/casino_atmo_wheel.gd",
	"race":"res://scripts/casino_atmo_race.gd",
}
const ACTORS := [&"CasinoLiveTable",&"CasinoLiveSecondary"]
const EAR_LIMIT := 4.50
const RATE := 16000
const SOURCE_DB := -23.0
const MAX_CUES := 7

var _kind := ""
var _ear: Camera3D
var _practical: OmniLight3D
var _foley: AudioStreamPlayer3D
var _idle := 0.0
var _active := 0.0
var _goal := 0.0
var _tracks: Dictionary = {}
var _mode := ""
var _progress := 0.0
var _next := 0
var _eligible := 0
var _played := 0
var _interrupted := false
var _silent := false
var _terminal := true

static func install(actor:Node3D, ear:Camera3D) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(ear) or not actor.is_inside_tree():return
	if actor.name not in ACTORS or actor.has_node("TableAtmosphere"):return
	var kind := str(actor.get_meta("game_kind",""))
	if not ALLOWLIST.has(kind):return
	var profile := load(ALLOWLIST[kind]) as Script
	if profile == null:return
	var spec:Dictionary = profile.get_script_constant_map().get("SPEC",{})
	if spec.is_empty():return
	var effect := Node3D.new()
	effect.name = "TableAtmosphere"
	effect.set_script(load("res://scripts/casino_table_atmosphere.gd"))
	effect.call("_bind",kind,ear,spec)
	actor.add_child(effect)
	if profile.has_method("dress"):profile.call("dress",actor)

func _bind(kind:String,ear:Camera3D,spec:Dictionary) -> void:
	_kind = kind
	_ear = ear
	_idle = clampf(float(spec.get("idle",.12)),0.,.5)
	_active = clampf(float(spec.get("active",.32)),_idle,.5)
	_goal = _idle
	_practical = OmniLight3D.new()
	_practical.name = "PracticalLight"
	_practical.position = spec.get("light_at",Vector3(0,1.,0))
	_practical.light_color = spec.get("color",Color(1.,.86,.71))
	_practical.light_energy = _idle
	_practical.omni_range = clampf(float(spec.get("reach",2.)),.5,3.)
	_practical.omni_attenuation = 1.6
	_practical.shadow_enabled = false
	add_child(_practical)
	_foley = AudioStreamPlayer3D.new()
	_foley.name = "LocalFoley"
	_foley.position = spec.get("sound_at",Vector3(0,.10,.12))
	_foley.max_distance = EAR_LIMIT
	_foley.unit_size = 1.4
	_foley.volume_db = SOURCE_DB
	_foley.max_polyphony = 1
	add_child(_foley)
	_tracks["recorded"] = _compile(spec.get("cues",[]))
	if kind=="cup":
		_tracks["observe"] = _compile(spec.get("observe_cues",[]))

func arm(mode:String) -> void:
	reset()
	if not _tracks.has(mode):return
	_mode = mode
	_terminal = false
	# Returning to the window or unmuting midway never plays stale contacts.
	_silent = not _may_hear()

func advance(mode:String,progress:float) -> void:
	if _terminal or mode != _mode or not is_finite(progress) or progress <= _progress:return
	var finish := progress >= 1.
	var jump := progress - _progress > .24
	_progress = clampf(progress,0.,1.)
	if finish:
		_terminal = true
		_mode = ""
		_goal = _idle
		_foley.stop()
		return
	var phase := smoothstep(.03,.21,_progress)*(1.-smoothstep(.74,1.,_progress))
	if not _interrupted:_goal = lerpf(_idle,_active,phase)
	var cues:Array = _tracks[mode]
	var latest:AudioStreamWAV
	while _next < cues.size() and float(cues[_next].at) <= _progress:
		latest = cues[_next].audio
		_next += 1
		_eligible += 1
	if not _may_hear():_silence_round()
	# If a hitch advances the animation past multiple cues, silence is better
	# than a burst of mistimed contact sounds. The effects follow the scene.
	if latest != null and not jump and not _silent and not _interrupted:
		_foley.stream = latest
		_foley.play()
		_played += 1

func reset() -> void:
	if is_instance_valid(_foley):_foley.stop()
	_mode = ""
	_progress = 0.
	_next = 0
	_eligible = 0
	_played = 0
	_interrupted = false
	_silent = false
	_terminal = true
	_goal = _idle

func _notification(what:int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and not _terminal:
		_interrupt()

func _interrupt() -> void:
	_interrupted = true
	_goal = _idle
	_silence_round()

func _silence_round() -> void:
	_silent = true
	if is_instance_valid(_foley) and _foley.playing:_foley.stop()

func _may_hear() -> bool:
	return is_inside_tree() and get_window().has_focus() and is_instance_valid(_ear) \
		and _ear.global_position.distance_to(_foley.global_position) <= EAR_LIMIT and not Farm.muted

func _process(delta:float) -> void:
	if not _terminal:
		if not get_window().has_focus():_interrupt()
		elif not _silent and not _may_hear():_silence_round()
	# One gentle fade: no flash, timed pulse, or outcome-specific change.
	_practical.light_energy = move_toward(_practical.light_energy,_goal,delta*(_active-_idle)/.27)

func snapshot() -> Dictionary:
	return {"kind":_kind,"mode":_mode,"progress":_progress,"eligible":_eligible,"played":_played,
		"light_energy":_practical.light_energy,"audio_playing":_foley.playing}

func _compile(raw:Array) -> Array:
	var cues:Array = []
	for entry in raw:
		if cues.size() >= MAX_CUES:break
		if not entry is Dictionary:continue
		var at := float(entry.get("at",-1.))
		if not is_finite(at) or at < .12 or at > .90:continue
		cues.append({"at":at,"audio":_synthesize(entry)})
	cues.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return float(a.at)<float(b.at))
	return cues

func _synthesize(cue:Dictionary) -> AudioStreamWAV:
	var hz := clampf(float(cue.get("hz",260.)),70.,1800.)
	var duration := clampf(float(cue.get("dur",.11)),.045,.24)
	var amplitude := clampf(float(cue.get("level",.10)),0.,.18)
	var rough := clampf(float(cue.get("noise",.25)),0.,.80)
	var count := int(duration*RATE)
	var pcm := PackedByteArray()
	pcm.resize(count*2)
	var noise := RandomNumberGenerator.new()
	noise.seed = int(hz) + count
	var surface := 0.
	for i in count:
		var t := i/float(RATE)
		var fade := minf(t/.009,1.)*pow(maxf(1.-t/duration,0.),2.8)
		surface = lerpf(surface,noise.randf_range(-1.,1.),.45)
		var harmonic := .7*sin(TAU*hz*t)+.22*sin(TAU*hz*2.43*t)
		var sample := amplitude*fade*lerpf(harmonic,surface,rough)
		pcm.encode_s16(i*2,int(sample*32767.))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = pcm
	return wav
