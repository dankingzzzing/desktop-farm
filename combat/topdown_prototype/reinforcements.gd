extends Node

const Map = preload("res://combat/topdown_prototype/ruins_extension.gd")
const WARNING := 0.9
const INTERVAL := 7.0
const LIMIT := 5
const MIN_RANGE := 4.0
const MAX_RANGE := 16.0
const RETRY := 1.0
var arena: Node3D
var pending := Vector3.INF
var marker: MeshInstance3D
var interval := INTERVAL
var limit := LIMIT
var max_range := MAX_RANGE
var spawn_points := Map.SPAWN_POINTS.duplicate()
var left := INTERVAL
var species_cursor := 0
var cue_audio: AudioStreamPlayer

func _ready() -> void:
	cue_audio = AudioStreamPlayer.new()
	cue_audio.stream = preload("res://assets/audio/forge/metal_ring_1.wav")
	cue_audio.volume_db = -16.0
	add_child(cue_audio)


func reset() -> void:
	clear_pending()
	left = interval
	species_cursor = 0
	cue_audio.stop()

func _physics_process(delta: float) -> void:
	if not arena.run.allow_reinforcements():
		return
	var player: CharacterBody3D = arena.player
	if player.health <= 0 or living_count() >= limit:
		if pending.is_finite():
			clear_pending()
			left = RETRY
		return
	if pending.is_finite():
		marker.scale = Vector3.ONE * (0.78 + 0.22 * clampf(left / WARNING, 0.0, 1.0))
	left -= delta
	if left > 0.00001:
		return
	if pending.is_finite():
		var point := pending
		clear_pending()
		if legal(point):
			spawn_at(point)
			left = interval
		else:
			arena.hud.announce("增援位置受阻 · 重新搜寻")
			left = RETRY
		return
	var choices: Array[Vector3] = []
	var preferred: Array[Vector3] = []
	for point in spawn_points:
		if legal(point):
			choices.append(point)
			var clear: bool = point.distance_to(player.global_position) >= 6.0
			for ally in arena.enemies:
				if ally.health > 0 and ally.global_position.distance_squared_to(point) < 6.25:
					clear = false
					break
			if clear:preferred.append(point)
	if choices.is_empty():
		arena.hud.announce("增援正在搜寻可用入口")
		left = RETRY
		return
	pending = choices.pick_random() if preferred.is_empty() else preferred.pick_random()
	left = WARNING
	marker = make_ring(Color("#ffc16c"))
	arena.add_child(marker)
	marker.position = pending + Vector3.UP * 0.10
	arena.hud.set_spawn_warning(pending)
	arena.hud.announce("遗迹增援即将抵达")
	if cue_audio.stream:
		cue_audio.play()

func expedite() -> void:
	if not pending.is_finite():
		left = 0.0

func stop() -> void:
	clear_pending()
	cue_audio.stop()

func spawn_at(point: Vector3) -> void:
	var enemy: CharacterBody3D = arena.spawn_enemy(point + Vector3.UP * 0.04, arena.reinforcement_species(species_cursor), true)
	species_cursor += 1
	arena.hud.announce("增援抵达")
	var burst := make_ring(Color("#ffe9a8"))
	enemy.add_child(burst)
	burst.top_level = true
	burst.global_position = point + Vector3.UP * 0.12
	var tween := burst.create_tween()
	tween.tween_property(burst, "scale", Vector3.ONE * 2.0, 0.34)
	tween.tween_callback(burst.queue_free)

func make_ring(tint: Color) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.68
	ring.outer_radius = 0.80
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	ring.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = ring
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func clear_pending() -> void:
	if is_instance_valid(marker):
		marker.queue_free()
	marker = null
	pending = Vector3.INF
	arena.hud.set_spawn_warning(pending)

func living_count() -> int:
	return arena.enemies.filter(func(enemy): return enemy.health > 0).size()

func legal(point: Vector3) -> bool:
	var player: CharacterBody3D = arena.player
	var distance := Vector2(point.x-player.position.x,point.z-player.position.z).length()
	if distance < MIN_RANGE or distance > max_range:
		return false
	var nav_map: RID = arena.region.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(nav_map) == 0:
		return false
	var nav_point := NavigationServer3D.map_get_closest_point(nav_map, point)
	if Vector2(nav_point.x-point.x, nav_point.z-point.z).length() > 0.30 or absf(nav_point.y-point.y) > 0.60:
		return false
	var target := NavigationServer3D.map_get_closest_point(nav_map, player.position)
	var path := NavigationServer3D.map_get_path(nav_map, nav_point, target, true)
	if path.size() < 2 or path[-1].distance_to(target) > 0.6:
		return false
	var shape := CapsuleShape3D.new()
	shape.radius = 0.58
	shape.height = 1.85
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = point + Vector3.UP * 0.99
	query.collision_mask = 11
	return arena.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()



