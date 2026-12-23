extends Node3D
## One short, purely visual burst. Nodes and support vertices are detached copies;
## there are no per-shard physics servers, tweens, timers or gameplay RNG calls.
signal plate_contact(index: int, speed: float)

const GRAVITY := 12.6
const STEP := 1.0 / 90.0
const CONTACT_SKIN := 0.0015
const CONTRACT_TIME := 0.080

class ChipMotion:
	var node: Node3D
	var index: int
	var center: Vector3
	var pivot: Vector3
	var basis: Basis
	var velocity: Vector3
	var spin: Vector3
	var support: PackedVector3Array
	var bounce: float
	var expiry: float
	var hits := 0
	var asleep := false
	var supported := false
	var below_table := false

var _bodies: Array[ChipMotion] = []
var _height := 0.0
var _plate := Rect2()
var _ground := -INF
var _elapsed := 0.0
var _last_sound := -1.0
var _sounds := 0

func _ready() -> void:
	set_process(not _bodies.is_empty())

## Each active node starts in source pose with its own worldpiece-local pivot.
## The lightweight owner survives empty as the authoritative broken visual.
func launch(pieces: Array, plate_y: float, hit: Vector3, plate_rect: Rect2 = Rect2(), floor_y: float = -INF) -> void:
	for old: ChipMotion in _bodies:
		_release(old)
	_bodies.clear()
	_height = plate_y
	_plate = plate_rect
	_ground = floor_y
	_elapsed = 0.0
	_last_sound = -1.0
	_sounds = 0
	for i in pieces.size():
		var entry: Dictionary = pieces[i]
		var n := entry.get("node") as Node3D
		if not is_instance_valid(n) or not entry.has("bounds"):
			continue
		var box: AABB = entry["bounds"]
		var s := ChipMotion.new()
		s.index = i
		s.node = n
		s.pivot = box.get_center()
		s.basis = n.transform.basis
		s.center = n.transform * s.pivot
		var points: PackedVector3Array = entry.get("support", PackedVector3Array())
		if points.is_empty():
			for k in 8:
				points.append(box.get_endpoint(k))
		s.support = PackedVector3Array()
		for p: Vector3 in points:
			s.support.append(p - s.pivot)
		# Golden-angle fan PLUS an impulse away from the contact, not parallel
		# rows or one ring of equally spaced/equally fast particles.
		var h := _noise(i, 1.37)
		var k := _noise(i, 2.81)
		var m := _noise(i, 7.91)
		var theta := float(i) * 2.39996323 + h * 0.54
		var radial := Vector2(cos(theta), sin(theta))
		var outward := Vector2(s.center.x-hit.x, s.center.z-hit.z)
		var dir := (radial + outward.limit_length(0.45) * 0.93).normalized()
		var quick := _noise(i, 4.19)
		var speed := 0.68 + 2.25 * quick
		s.velocity = Vector3(dir.x*speed, 0.65 + k*1.72, dir.y*speed)
		s.spin = Vector3(h*2.0-1.0, m*2.0-1.0, k*2.0-1.0).normalized() * (5.4 + 10.5 * quick)
		s.bounce = 0.13 + 0.17*m
		s.expiry = 0.62 + 0.145*h
		s.below_table = is_finite(_ground) and _bottom(s) < plate_y - 0.045
		_bodies.append(s)
	# Give the exact contact frame some separation, without holding the hit.
	advance(0.012)
	set_process(not _bodies.is_empty())

static func _noise(index: int, seed_value: float) -> float:
	return fposmod(sin(float(index + 1) * 21.193 + seed_value * 92.313) * 43758.5453, 1.0)

func _process(delta: float) -> void:
	advance(delta)

func _release(s: ChipMotion) -> void:
	if is_instance_valid(s.node):
		s.node.hide()
		if not s.node.is_queued_for_deletion():
			s.node.queue_free()
	s.node = null

func advance(delta: float) -> void:
	# Presentation ages in real game time, even on a stalled frame. Limit
	# collision work on that frame; do not let fragments linger after a hitch.
	var duration := maxf(delta,0.0)
	_elapsed += duration
	if _elapsed >= 0.78:
		for s: ChipMotion in _bodies:
			_release(s)
		_bodies.clear()
		set_process(false)
		return
	var remaining := minf(duration, 0.12)
	while remaining > 0.000001:
		var dt := minf(remaining, STEP)
		for s: ChipMotion in _bodies:
			if not s.asleep and _elapsed < s.expiry:
				_step_body(s, dt)
		remaining -= dt
	for i in range(_bodies.size()-1,-1,-1):
		var s: ChipMotion = _bodies[i]
		if _elapsed >= s.expiry or not is_instance_valid(s.node) or s.node.is_queued_for_deletion():
			_release(s)
			_bodies.remove_at(i)
			continue
		var u := clampf((s.expiry-_elapsed)/CONTRACT_TIME, 0.0, 1.0)
		var local_basis := s.basis.scaled(Vector3.ONE * (u*u*(3.0-2.0*u)))
		s.node.transform = Transform3D(local_basis, s.center - local_basis*s.pivot)
	if _bodies.is_empty():
		set_process(false)

func _bottom(s: ChipMotion) -> float:
	var normal := Vector3(s.basis.x.y, s.basis.y.y, s.basis.z.y)
	var lower := INF
	for p: Vector3 in s.support:
		lower = minf(lower,normal.dot(p))
	return s.center.y + lower

func _step_body(s: ChipMotion, dt: float) -> void:
	s.center += s.velocity*dt + Vector3.DOWN*(0.5*GRAVITY*dt*dt)
	s.velocity.y -= GRAVITY*dt
	var angular := s.spin.length()
	if angular > 0.018:
		s.basis = Basis(s.spin/angular, angular*dt)*s.basis
	var bottom := _bottom(s)
	if s.below_table and bottom > _height+CONTACT_SKIN:
		s.below_table = false
	var plane := _height
	if is_finite(_ground) and _plate.has_area():
		var on_top := _plate.has_point(Vector2(s.center.x,s.center.z))
		# Once a flake slips below the outside edge, crossing the plate's
		# footprint from its side must not snap it onto the top surface.
		if not on_top and bottom < _height - 0.035: s.below_table = true
		if s.below_table or not on_top: plane = _ground
	var overlap := plane + CONTACT_SKIN - bottom
	if overlap < -0.0005:
		s.supported = false
		return
	if s.velocity.y > 0.0: return
	s.center.y += maxf(overlap, 0.0)
	var impact := -s.velocity.y
	if not s.supported and impact > 0.35:
		s.hits += 1
		if s.hits == 1 and impact > 0.65 and _sounds < 3 and _elapsed-_last_sound > 0.055:
			_sounds += 1
			_last_sound = _elapsed
			plate_contact.emit(s.index,impact)
		if s.hits == 1 and impact > 0.58:
			s.velocity.y = minf(0.92, impact*s.bounce)
			s.velocity.x *= 0.63
			s.velocity.z *= 0.63
			s.spin *= 0.58
			return
	s.supported = true
	s.velocity.y = 0.0
	var drag := exp(-14.0*dt)
	s.velocity.x *= drag
	s.velocity.z *= drag
	s.spin *= exp(-18.0*dt)
	if absf(s.velocity.x)+absf(s.velocity.z) < 0.029 and s.spin.length() < 0.10:
		s.asleep = true