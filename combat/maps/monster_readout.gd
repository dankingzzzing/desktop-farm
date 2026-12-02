extends Node3D

var bar: Label3D
var previous := 0

func setup(enemy: Node, is_boss: bool) -> void:
	previous = enemy.health
	bar = _label("", Color("#82d5a3"), Vector3(0, 2.42, 0))
	bar.visible = false
	var timeout := Timer.new()
	timeout.one_shot = true
	add_child(timeout)
	timeout.timeout.connect(bar.hide)
	enemy.visual.health_changed.connect(func(current: int, maximum: int):
		var lost := previous - current
		previous = current
		if lost <= 0:
			return
		bar.visible = current > 0 and not is_boss
		var filled := clampi(ceili(10.0 * current / maxi(1, maximum)), 0, 10)
		bar.text = "■".repeat(filled) + "□".repeat(10 - filled)
		timeout.start(2.0)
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
