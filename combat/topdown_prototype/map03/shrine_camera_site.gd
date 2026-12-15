extends "res://combat/topdown_prototype/follow_site.gd"

const PLAZA_FOCUS := Vector2(0,-47.50)
const PORTAL_FOCUS := Vector2(0,-49.18)
const PLAZA_FRAME_HEIGHT := 19.5
const PORTAL_FRAME_HEIGHT := 18.0
const SHRINE_FRAME_WIDTH := 26.6
var normal_size := 0.0
var shrine_weight := 0.0
var portal_weight := 0.0

func frame(delta: float, focus: Vector2, duel: bool) -> void:
	if normal_size <= 0.0:
		super.frame(delta,focus,duel)
		normal_size = camera.size
		return
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var approach := smoothstep(27.0,34.0,-focus.y)
	var central := 1.0 - smoothstep(12.0,23.0,absf(focus.x))
	var blend := 1.0 - exp(-delta * 5.2)
	shrine_weight = lerpf(shrine_weight,approach*central,blend)
	portal_weight = lerpf(portal_weight,smoothstep(34.0,40.0,-focus.y),blend)
	var aspect := viewport_size.x / viewport_size.y
	var frame_height := lerpf(PLAZA_FRAME_HEIGHT,PORTAL_FRAME_HEIGHT,portal_weight)
	var shrine_size := maxf(frame_height,SHRINE_FRAME_WIDTH/aspect)
	# The shared boundary clamp fits oversized views to the available terrain.
	var desired_size := lerpf(normal_size,shrine_size,shrine_weight)
	var shrine_focus := PLAZA_FOCUS.lerp(PORTAL_FOCUS,portal_weight)
	var composed_focus := focus.lerp(shrine_focus,shrine_weight*.93)
	if viewport_size != _last_view_size:
		super.frame(0.0,focus,duel)
	camera.size = desired_size
	_ground_offsets = ground_view_offsets(viewport_size)
	super.frame(delta,composed_focus,duel)



