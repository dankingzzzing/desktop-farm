extends AudioStreamPlayer3D
## Two short, dry, outcome-independent contacts on the actual bagatelle key.
## The cabinet's existing physical press callback is the only trigger.
const EAR_RANGE := 3.0
const RATE := 16000
static var _clips: Dictionary = {}

func _ready() -> void:
	name = "KeyContactFoley"
	max_distance = EAR_RANGE
	unit_size = .90
	max_db = -8.
	volume_db = -9.
	max_polyphony = 1
	doppler_tracking = DOPPLER_TRACKING_DISABLED
	finished.connect(_on_finished)
	set_process(false)

func strike(key: Node3D, plunger: bool) -> void:
	if not is_instance_valid(key) or not key.is_inside_tree() or not is_inside_tree():return
	if key.get_world_3d() != get_world_3d():return
	if not _may_hear(key.global_position):
		_quiet()
		return
	stop() # one physical voice, even during rapid legitimate selector changes
	global_position = key.global_position
	if not _clips.has(plunger):_clips[plunger] = _contact_clip(plunger)
	stream = _clips[plunger]
	play()
	set_process(true)

func _window_focused() -> bool:
	return get_window().has_focus()

func _may_hear(at: Vector3) -> bool:
	if not is_visible_in_tree() or not _window_focused() or not get_viewport().audio_listener_enable_3d:return false
	var farm := get_node_or_null("/root/Farm")
	var ear := get_viewport().get_camera_3d()
	return is_instance_valid(farm) and not bool(farm.get("muted")) and is_instance_valid(ear) \
		and ear.is_current() and ear.get_world_3d() == get_world_3d() and ear.global_position.distance_squared_to(at) < EAR_RANGE * EAR_RANGE

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:_quiet()

func _process(_delta: float) -> void:
	if not playing or not _may_hear(global_position):_quiet()

func _quiet() -> void:
	if playing:stop()
	set_process(false)

func _on_finished() -> void:
	set_process(false)

static func _contact_clip(plunger: bool) -> AudioStreamWAV:
	# No RNG, no queue, no music. Both start/end at zero. The deeper spring
	# has a muted cabinet resonance; the short selector has a dry wooden tick.
	var count := roundi(RATE * (.065 if plunger else .047))
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var attack := smoothstep(0., .0016, t)
		var edge := smoothstep(0., .004, float(count-1-i)/RATE)
		var base := sin(TAU*(191. if plunger else 338.)*t) * exp(-t*(95. if plunger else 155.))
		var shell := sin(TAU*(623. if plunger else 951.)*t) * exp(-t*250.)
		var grit := sin(TAU*1321.*t + .92*sin(TAU*689.*t))*exp(-t*490.)
		var mix := (.23*base + .10*shell + .065*grit) * attack * edge
		pcm.encode_s16(i*2, roundi(mix*32767.))
	var clip := AudioStreamWAV.new()
	clip.resource_name = "PegPlungerContact" if plunger else "PegDetentContact"
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	return clip
