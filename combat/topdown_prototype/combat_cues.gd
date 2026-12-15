extends AudioStreamPlayer

# Keep a separate quiet transient for overlapping impact and movement.
const METAL := preload("res://assets/audio/forge/metal_ring_1.wav")
const HEAVY := preload("res://assets/audio/forge/strike.wav")
const CHIP := preload("res://assets/audio/forge/chip.wav")
const STEP := preload("res://assets/audio/wet_step.wav")
const SHATTER := preload("res://assets/audio/forge/shatter.wav")
const CUES := {
	&"light":[METAL,-25.0,1.52,0],
	&"heavy":[HEAVY,-21.0,.84,1],
	&"dodge":[STEP,-22.0,1.31,1],
	&"hurt":[CHIP,-16.0,.74,3],
	&"warning":[METAL,-25.0,.80,0],
	&"enemy_hit":[CHIP,-25.0,1.36,0],
	&"enemy_down":[HEAVY,-23.0,1.17,1],
	&"boss_cast":[METAL,-18.0,.63,2],
	&"boss_break":[SHATTER,-17.0,.98,3],
	&"seal":[METAL,-14.0,1.04,4],
}
var _layer: AudioStreamPlayer
var _layer_until := 0
var _last: StringName
var _next := 0
var _priority := -1

func cue(kind: StringName) -> void:
	var row: Array = CUES[kind]
	var now := Time.get_ticks_msec()
	if now < _next and row[3] <= _priority:
		if now >= _layer_until and kind != _last and _priority < 2 and kind in [&"enemy_hit",&"dodge",&"warning"]:
			if not _layer:
				_layer = AudioStreamPlayer.new()
				add_child(_layer)
			_layer.bus = bus
			_layer.stream = row[0]
			_layer.volume_db = row[1] - 4.
			_layer.pitch_scale = row[2]
			_layer.play()
			_layer_until = now + 150
		return
	if row[3] >= 2 and _layer:_layer.stop()
	_last = kind
	_next = now + 120
	_priority = row[3]
	stream = row[0]
	volume_db = row[1]
	pitch_scale = row[2]
	play()
