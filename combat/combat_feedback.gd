extends Node3D

const Settings = preload("res://combat/combat_settings.gd")
var _sound: AudioStreamPlayer
var _spark := SphereMesh.new()
var _paint := StandardMaterial3D.new()

func configure(settings: Settings) -> void:
	_spark.radius = 0.08
	_spark.height = 0.16
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.albedo_color = Color("ffe8ad")
	_spark.material = _paint
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_8_BITS
	wave.mix_rate = 16000
	var samples := PackedByteArray()
	for i in 1080:
		var time := float(i) / wave.mix_rate
		var amplitude := (sin(time * TAU * 158.0) + 0.35 * sin(time * TAU * 397.0)) * exp(-time * 68.0)
		samples.append(int(clampf(56.0 * amplitude, -127, 127)) & 255)
	wave.data = samples
	_sound = AudioStreamPlayer.new()
	_sound.stream = wave
	_sound.volume_db = settings.effects_volume_db
	add_child(_sound)

func play_contact() -> void:
	_sound.play()

func spark(point: Vector3, lifetime: float) -> void:
	var flash := MeshInstance3D.new()
	flash.mesh = _spark
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flash)
	flash.top_level = true
	flash.global_position = point
	var tween := flash.create_tween()
	tween.tween_property(flash, "scale", Vector3.ONE * 0.05, maxf(0.04, lifetime))
	tween.tween_callback(flash.queue_free)

