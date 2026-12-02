extends Node3D

const APPROACH_RANGE := 9.0
const APPROACH_POLL := 0.2
const APPROACH_COOLDOWN := 1.25
const LEFT := 1
const RIGHT := 2
const TOP := 4
const BOTTOM := 8

var windups: Array[Node3D] = []
var mask := 0
var _approached: Dictionary = {}
var _poll_left := 0.0
var _approach_left := 0.0
var _windup_audio: AudioStreamPlayer3D
var _approach_audio: AudioStreamPlayer3D
var _reinforcement_audio: AudioStreamPlayer

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_windup_audio = _spatial(tone(240, 1.7, 0.15), -17)
	_approach_audio = _spatial(tone(125, 0.7, 0.20), -16)
	_reinforcement_audio = AudioStreamPlayer.new()
	_reinforcement_audio.stream = tone(310, 0.65, 0.23)
	_reinforcement_audio.volume_db = -19
	add_child(_reinforcement_audio)

func reset() -> void:
	windups.clear()
	_approached.clear()
	mask = 0
	_poll_left = 0.0
	_approach_left = 0.0
	if is_instance_valid(_windup_audio):
		_windup_audio.stop()
		_approach_audio.stop()
		_reinforcement_audio.stop()

func state_changed(enemy: Node3D, next: StringName) -> void:
	if next == &"windup":
		windups.append(enemy)
		_play_at(_windup_audio, enemy.global_position)
	else:
		windups.erase(enemy)
		if next == &"defeated":
			_approached.erase(enemy)

func reinforcements() -> void:
	if is_instance_valid(_reinforcement_audio) and not _reinforcement_audio.playing:
		_reinforcement_audio.play()

func update(player: Node3D, enemies: Array, delta: float) -> void:
	mask = 0
	for enemy in windups:
		if is_instance_valid(enemy) and enemy.attack_threatens():
			mask |= direction(player.camera, enemy.global_position + Vector3.UP)
	if not is_instance_valid(_approach_audio):
		return
	_poll_left -= delta
	_approach_left -= delta
	if _poll_left > 0.0:
		return
	_poll_left = APPROACH_POLL
	var closest: Node3D
	var distance := APPROACH_RANGE * APPROACH_RANGE
	for enemy: Node3D in enemies:
		var next_distance := enemy.global_position.distance_squared_to(player.global_position)
		if next_distance > APPROACH_RANGE * APPROACH_RANGE:
			_approached.erase(enemy)
		elif next_distance < distance and not _approached.has(enemy):
			closest = enemy
			distance = next_distance
	if closest and _approach_left <= 0.0:
		for enemy: Node3D in enemies:
			if enemy.global_position.distance_squared_to(player.global_position) <= APPROACH_RANGE * APPROACH_RANGE:
				_approached[enemy] = true
		_play_at(_approach_audio, closest.global_position)
		_approach_left = APPROACH_COOLDOWN

static func direction(camera: Camera3D, source: Vector3) -> int:
	if camera.is_position_in_frustum(source):
		return 0
	var offset := camera.to_local(source)
	if offset.z >= -camera.near:
		if absf(offset.x) < absf(offset.z) * 0.30:
			return BOTTOM
		return LEFT if offset.x < 0.0 else RIGHT
	var extent := camera.get_viewport().get_visible_rect().size
	var edge := camera.unproject_position(source) / extent - Vector2(0.5, 0.5)
	if absf(edge.x) >= absf(edge.y):
		return LEFT if edge.x < 0.0 else RIGHT
	return TOP if edge.y < 0.0 else BOTTOM

static func tone(hz: float, rise: float, duration: float) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_8_BITS
	wave.mix_rate = 12000
	var samples := PackedByteArray()
	var count := roundi(duration * wave.mix_rate)
	for i in count:
		var t := float(i) / wave.mix_rate
		samples.append(roundi(55.0 * sin(TAU * hz * (t + rise * t * t)) * sin(PI * i / count)) & 255)
	wave.data = samples
	return wave

func _spatial(stream: AudioStreamWAV, volume: float) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.stream = stream
	source.volume_db = volume
	source.max_distance = 18.0
	add_child(source)
	return source

func _play_at(source: AudioStreamPlayer3D, point: Vector3) -> void:
	if is_instance_valid(source) and not source.playing:
		source.global_position = point
		source.play()
