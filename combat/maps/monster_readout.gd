extends Node3D

var bar: Control
var previous := 0

func setup(enemy: Node, is_boss: bool, overlay: Control) -> void:
	previous = enemy.health
	if not is_boss:
		bar = overlay.attach(enemy)
	enemy.visual.health_changed.connect(func(current: int, _maximum: int):
		var lost := previous - current
		previous = current
		if lost > 0:
			_damage(lost))

func _label(value: String, tint: Color, where: Vector3) -> Label3D:
	var label := Label3D.new()
	label.position = where
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.005
	label.font_size = 40
	label.outline_size = 8
	label.text = value
	label.modulate = tint
	add_child(label)
	return label

func _damage(lost: int) -> void:
	var label := _label(str(lost), Color("#fff0ba"), Vector3(0.22, 2.15, 0))
	# Keep the last damage number alive when the defeated actor is removed.
	label.set_meta(&"expedition_damage", true)
	label.reparent(get_parent().get_parent())
	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + 0.65, 0.65)
	tween.tween_property(label, "modulate:a", 0.0, 0.65)
	tween.chain().tween_callback(label.queue_free)
