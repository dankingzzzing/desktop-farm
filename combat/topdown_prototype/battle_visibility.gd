extends Node3D

const SAMPLE_INTERVAL := 0.05
const HOLD := 0.22
var fade_target := 0.60
var arena: Node3D
var arrow: MeshInstance3D
var target: Node3D
var idle_arrow: MeshInstance3D
var arrows: Dictionary[int, MeshInstance3D] = {}
const ARROW_SLOTS := 12
const ARROW_RADIUS := 0.84
var occluders: Dictionary[MeshInstance3D, float] = {}
var fade_left: Dictionary[Node3D, float] = {}
var mesh_group: Dictionary[MeshInstance3D, Node3D] = {}
var group_meshes: Dictionary[Node3D, Array] = {}
var sample_left := 0.0

func configure(battle: Node3D) -> void:
	arena = battle
	# Only the static environment subtree participates. Instance transparency keeps
	# original materials and their shared texture references intact in Forward+.
	var groups: Dictionary[Node3D, Array] = {}
	for mesh: MeshInstance3D in arena.site.find_children("*", "MeshInstance3D", true, false):
		if mesh.is_in_group(&"walkable_surface"):
			continue
		var group: Node3D = mesh
		var node: Node = mesh
		while node != arena.site:
			if node.scene_file_path.get_extension().to_lower() in ["glb", "gltf", "fbx"]:
				group = node
			node = node.get_parent()
		if not groups.has(group):
			groups[group] = []
		groups[group].append(mesh)
	for group: Node3D in groups:
		var relevant := false
		for mesh: MeshInstance3D in groups[group]:
			var bounds: AABB = mesh.global_transform * mesh.get_aabb()
			# Elevated roof caps can be thin yet hide most of the player.
			# Ground markings fail the height test even on raised platforms.
			var above_ground := bounds.position.y >= .55
			if bounds.end.y >= .55 and (group != mesh or bounds.size.y >= .48 or above_ground):
				relevant = true
				mesh_group[mesh] = group
				occluders[mesh] = mesh.transparency
		if relevant:
			group_meshes[group] = groups[group]
			for mesh: MeshInstance3D in groups[group]:
				if not occluders.has(mesh):
					occluders[mesh] = mesh.transparency
	idle_arrow = MeshInstance3D.new()
	arrow = idle_arrow
	var shape := ImmediateMesh.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#ffc56a")
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES, paint)
	for point in [Vector3(-.105,0,.22),Vector3(.105,0,.22),Vector3(0,0,.47),
			Vector3(-.045,0,0),Vector3(.045,0,0),Vector3(.045,0,.25),
			Vector3(-.045,0,0),Vector3(.045,0,.25),Vector3(-.045,0,.25)]:
		shape.surface_add_vertex(point)
	shape.surface_end()
	arrow.mesh = shape
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(arrow)
	arrow.hide()

func _process(delta: float) -> void:
	if not is_instance_valid(arena):
		return
	update_arrow()
	sample_left -= delta
	if sample_left <= 0.0:
		sample_left = SAMPLE_INTERVAL
		sample_occlusion()
	for group: Node3D in fade_left.keys():
		var remaining := fade_left[group] - delta
		var restored := true
		for mesh: MeshInstance3D in group_meshes.get(group, [group]):
			var original: float = occluders[mesh]
			var desired := maxf(fade_target, original) if remaining > 0.0 else original
			mesh.transparency = move_toward(mesh.transparency, desired, delta * 3.5)
			restored = restored and is_equal_approx(mesh.transparency, original)
		if remaining <= 0.0 and restored:
			fade_left.erase(group)
		else:
			fade_left[group] = remaining

func update_arrow() -> void:
	target = null
	arrow = idle_arrow
	var best := INF
	var occupied: Dictionary[int, bool] = {}
	var living: Dictionary[int, bool] = {}
	var origin: Vector3 = arena.player.global_position
	if not arena.battle_ended:
		for enemy: CharacterBody3D in arena.enemies:
			if enemy.health <= 0:
				continue
			var id := enemy.get_instance_id()
			living[id] = true
			var offset := enemy.global_position - origin
			offset.y = 0.0
			var heading := atan2(offset.x, offset.z)
			var slot := free_arrow_slot(heading, occupied)
			var slot_yaw := float(slot) * TAU / ARROW_SLOTS
			var marker: MeshInstance3D = arrows.get(id)
			if marker == null:
				marker = MeshInstance3D.new()
				marker.mesh = idle_arrow.mesh
				marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(marker)
				arrows[id] = marker
			marker.global_position = origin + Vector3.UP * 0.055 + Vector3(sin(slot_yaw),0,cos(slot_yaw)) * ARROW_RADIUS
			var to_enemy := offset - (marker.global_position - origin)
			marker.rotation.y = atan2(to_enemy.x, to_enemy.z)
			var squared := offset.length_squared()
			if squared < best:
				target = enemy
				arrow = marker
				best = squared
	for enemy: int in arrows.keys():
		if not living.has(enemy):
			arrows[enemy].hide()
			arrows[enemy].queue_free()
			arrows.erase(enemy)

func free_arrow_slot(heading: float, occupied: Dictionary[int, bool]) -> int:
	var nearest := posmod(roundi(heading * ARROW_SLOTS / TAU), ARROW_SLOTS)
	for step in ARROW_SLOTS:
		var offset := ceili(step / 2.0) * (1 if step % 2 == 1 else -1)
		var candidate := posmod(nearest + offset, ARROW_SLOTS)
		if not occupied.has(candidate):
			occupied[candidate] = true
			return candidate
	return nearest

func sample_occlusion() -> void:
	var camera: Camera3D = arena.site.camera
	var feet: Vector3 = arena.player.global_position
	var right := camera.global_basis.x
	var from: Array[Vector3] = []
	var to: Array[Vector3] = []
	for point in [Vector2(0,.19),Vector2(0,.52),Vector2(0,.86),Vector2(0,1.18),Vector2(0,1.42),
			Vector2(-.37,.55),Vector2(.37,.55),Vector2(-.40,.95),Vector2(.40,.95),
			Vector2(-.28,1.29),Vector2(.28,1.29)]:
		var endpoint: Vector3 = feet + Vector3.UP * point.y + right * point.x
		to.append(endpoint)
		from.append(camera.project_ray_origin(camera.unproject_position(endpoint)))
	for mesh: MeshInstance3D in occluders:
		var group: Node3D = mesh_group.get(mesh, mesh)
		if (fade_left.has(group) and fade_left[group] == HOLD) or not mesh.is_visible_in_tree():
			continue
		var inverse := mesh.global_transform.affine_inverse()
		var bounds := mesh.get_aabb()
		for i in to.size():
			if bounds.intersects_segment(inverse * from[i], inverse * to[i]) != null:
				fade_left[group] = HOLD
				break



