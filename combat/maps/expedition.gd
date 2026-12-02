extends "res://combat/maps/battle_map.gd"

const Supplies = preload("res://combat/maps/expedition_supplies.gd")
const Display = preload("res://combat/maps/expedition_hud.gd")
const Readout = preload("res://combat/maps/monster_readout.gd")
const BossScript = preload("res://combat/maps/expedition_boss.gd")
enum Expedition { EXPLORING, CHARGING, BOSS, OPEN, ENDED }
signal settled(result: Dictionary)

@export var map_id := "checkpoint"
@export var alternate_geometry: PackedScene
@export var expanded_boss_attacks := false
@export var portal := Vector3(0, 1.8, -73)
@export var truck := Vector3(-5, 0, 3)
@export var charge_radius := 15.0
@export var charge_duration := 90.0
@export var interaction_radius := 3.0
@export var boss_required := false
@export var boss_spawn := Vector3(0, 1.8, -68)
@export var boss_scene: PackedScene = preload("res://combat/maps/expedition_boss.tscn")
@export var initial_enemies := 5
@export var alert_interval := 60.0
@export var spawn_distance := Vector2(15, 30)
@export var spawn_attempts := 24
@export var enemy_pool: Array[PackedScene] = []
@export var enemy_weights := PackedFloat32Array()
@export var phase_intervals := PackedFloat32Array([20, 15, 10, 8, 5])
@export var phase_caps := PackedInt32Array([10, 15, 20, 25, 16])
@export var phase_batches := PackedInt32Array([3, 4, 5, 6, 8])
@export var delivery_servings := 1
@export var supply_servings := 3
@export var supply_quality := Vector3i.ONE

var prepared_slots: Array = []
var prepared_weapons: Array = []
var allow_debug_retry := true
var supplies := Supplies.new()
var display: Display
var phase := Expedition.EXPLORING
var charged := 0.0
var result: Dictionary = {}
var enemies: Array[Monster] = []
var boss: BossScript
var _spawn_left := 0.0
var _initial_pending := true
var _panel: VBoxContainer
var _input_router: Node

func _ready() -> void:
	if alternate_geometry:
		config = config.duplicate()
		config.geometry = alternate_geometry
		config.title = map_id
	super._ready()
	if not is_instance_valid(player):
		return
	_input_router = get_children().filter(func(node): return node is BattleInput)[0]
	_input_router.interact = interact
	if not allow_debug_retry:
		_input_router.reset = Callable()
	_input_router.use_supply = use_supply
	display = Display.new()
	$HUD.add_child(display)
	$HUD/Layout.hide()
	for label in navigation.find_children("*", "Label3D", true, false):
		if label.text.ends_with("撤离点"):
			label.hide()
		elif label.text.ends_with("精英战区"):
			label.text = "传送门区域"
	_marker("传送门", portal, Color.CYAN)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.11
	ring.mesh = torus
	ring.position = portal + Vector3.UP * 1.2
	ring.rotation.x = PI * 0.5
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#82d8dc")
	paint.emission_enabled = true
	paint.emission = Color("#2d8288")
	ring.material_override = paint
	add_child(ring)
	_marker("皮卡 · 撤离", truck, Color.GOLD)
	_panel = VBoxContainer.new()
	_panel.position = Vector2(390, 190)
	_panel.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	$HUD.add_child(_panel)
	var message := Label.new()
	message.text = "放弃远征将保留未使用料理"
	_panel.add_child(message)
	var resume := Button.new()
	resume.text = "继续远征"
	_panel.add_child(resume)
	resume.pressed.connect(func(): _input_router.set_paused(false))
	var abandon := Button.new()
	abandon.text = "确认放弃远征"
	_panel.add_child(abandon)
	abandon.pressed.connect(func(): finish(&"abandoned"))
	_panel.hide()
	_input_router.pause_changed.connect(_panel.set_visible)
	$HUD/Layout/Hints.text = "点击捕获鼠标 · E 交互 · Esc 暂停 · R 重试"

func _marker(caption: String, point: Vector3, tint: Color) -> void:
	var marker := Label3D.new()
	marker.text = caption
	marker.position = point + Vector3.UP * 2.3
	marker.modulate = tint
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(marker)

func reset_map() -> void:
	if not is_instance_valid(player):
		return
	for enemy in get_children().filter(func(child): return child is Monster):
		if is_instance_valid(enemy):
			remove_child(enemy)
			enemy.queue_free()
	enemies.clear()
	for child in get_children():
		if child is Label3D and child.has_meta(&"expedition_damage"):
			child.queue_free()
	boss = null
	phase = Expedition.EXPLORING
	charged = 0.0
	elapsed = 0.0
	killed = 0
	result.clear()
	_spawn_left = phase_intervals[0]
	_initial_pending = true
	state = RunState.ACTIVE
	player.set_physics_process(true)
	player.reset_at(config.player_spawn)
	var servings := maxi(0, supply_servings)
	var counts := PackedInt32Array([0, 0, 0])
	for index in mini(servings, 9):
		counts[index % 3] += 1
	if prepared_slots.size() == 3:
		for i in 3:
			counts[i] = prepared_slots[i].count
			supplies.recipe_ids[i] = prepared_slots[i].dish
			supply_quality[i] = prepared_slots[i].stars
	supplies.reset(counts, supply_quality)
	if not prepared_weapons.is_empty():
		player.equip(prepared_weapons[0])
		if prepared_weapons.size() == 2:
			player.switch_weapon()
			player.equip(prepared_weapons[1])
			player.switch_weapon()
		else:
			player.single_weapon_loadout = true
	_clear_supply_effects()

func interact() -> void:
	if phase == Expedition.ENDED or get_tree().paused:
		return
	if player.global_position.distance_to(truck) <= interaction_radius:
		finish(&"retreated")
	elif player.global_position.distance_to(portal) <= interaction_radius:
		if phase == Expedition.EXPLORING:
			phase = Expedition.CHARGING
			_spawn_left = minf(_spawn_left, phase_intervals[4])
		elif phase == Expedition.OPEN:
			finish(&"success")

func _on_defeated() -> void:
	finish(&"defeated")

func finish(outcome: StringName) -> void:
	if phase == Expedition.ENDED:
		return
	phase = Expedition.ENDED
	_clear_supply_effects()
	supplies.slot = -1
	supplies.buffs.clear()
	if is_instance_valid(_input_router):
		_input_router.set_paused(false)
	for enemy in get_children().filter(func(child): return child is Monster):
		if is_instance_valid(enemy):
			enemy.set_physics_process(false)
			enemy.agent.avoidance_enabled = false
			enemy.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	player.set_physics_process(false)
	_release_mouse()
	result = {"outcome": outcome, "seconds": elapsed, "kills": killed, "delivery_lost": delivery_servings if outcome == &"defeated" else 0,
		"delivery_submitted": delivery_servings if outcome == &"success" else 0,
		"supply_remaining": supplies.total()}
	settled.emit(result.duplicate())

func _physics_process(delta: float) -> void:
	if state != RunState.ACTIVE or phase == Expedition.ENDED:
		return
	if not config.bounds.has_point(player.global_position):
		finish(&"defeated")
		return
	elapsed += delta
	supplies.tick(delta, player)
	if phase == Expedition.CHARGING and player.global_position.distance_to(portal) <= charge_radius:
		charged = minf(charge_duration, charged + delta)
		if charged >= charge_duration:
			if boss_required:
				phase = Expedition.BOSS
				boss = _spawn(boss_scene, boss_spawn) as BossScript
			else:
				phase = Expedition.OPEN
	if phase not in [Expedition.EXPLORING, Expedition.CHARGING]:
		return
	var nav := navigation.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(nav) == 0:
		return
	var tier := 4 if phase == Expedition.CHARGING else alert_level()

	if _initial_pending and elapsed >= 0.1:
		_initial_pending = false
		_spawn_batch(mini(initial_enemies, phase_caps[tier]))
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		_spawn_left = phase_intervals[tier]
		_spawn_batch(mini(phase_batches[tier], phase_caps[tier] - enemies.size()))

func alert_level() -> int:
	return clampi(int(elapsed / maxf(1.0, alert_interval)), 0, 3)

func _spawn_batch(count: int) -> void:
	for index in count:
		var point := _spawn_position()
		if point.is_finite():
			var scene := config.default_enemy
			if not enemy_pool.is_empty():
				var weights := enemy_weights if enemy_weights.size() == enemy_pool.size() else PackedFloat32Array()
				var choice := randi_range(0, enemy_pool.size() - 1)
				if not weights.is_empty() and weights.count(0.0) != weights.size():
					choice = RandomNumberGenerator.new().rand_weighted(weights)
				scene = enemy_pool[choice]
			_spawn(scene, point)

func _spawn_position() -> Vector3:
	var origin := player.global_position
	var nav := navigation.get_navigation_map()
	var forward := -player.camera.global_basis.z
	var fallback := Vector3.INF
	var space := get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.5
	capsule.height = 1.85
	var clearance := PhysicsShapeQueryParameters3D.new()
	clearance.shape = capsule
	clearance.collision_mask = 9
	for attempt in spawn_attempts:
		var angle := randf() * TAU
		var sample := origin + Vector3(cos(angle), 0, sin(angle)) * randf_range(spawn_distance.x, spawn_distance.y)
		var point := NavigationServer3D.map_get_closest_point(nav, sample)
		var distance := Vector2(point.x - origin.x, point.z - origin.z).length()
		if not config.bounds.has_point(point) or point.distance_to(sample) > 3.0 or distance < spawn_distance.x or distance > spawn_distance.y:
			continue
		var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.8, point - Vector3.UP * 1.5, 1)
		var floor_hit := space.intersect_ray(ray)
		if floor_hit.is_empty() or floor_hit.normal.y < 0.65:
			continue
		var path := NavigationServer3D.map_get_path(nav, origin, point, true)
		if path.size() < 2 or path[-1].distance_to(point) > 0.6:
			continue
		point.y = floor_hit.position.y + 0.10
		clearance.transform.origin = point + Vector3.UP
		if not space.intersect_shape(clearance, 1).is_empty():
			continue
		if enemies.any(func(enemy): return enemy.global_position.distance_squared_to(point) < 1.1):
			continue
		if forward.dot((point - origin).normalized()) < 0.45:
			return point
		fallback = point
	return fallback

func _spawn(scene: PackedScene, point: Vector3) -> Monster:
	var enemy := scene.instantiate() as Monster
	enemy.position = point
	enemy.player = player
	enemy.expedition_pursuit = true
	if enemy is BossScript:
		enemy.expanded_attacks = expanded_boss_attacks
	enemy.collision_mask = 3
	enemy.navigation_target_interval = config.navigation_target_interval
	add_child(enemy)
	enemy.agent.path_desired_distance = maxf(0.25, navigation.navigation_mesh.cell_height * 1.7 + 0.05)
	enemy.agent.radius = enemy.body_radius()
	enemy.agent.neighbor_distance = 2.7
	enemy.agent.max_neighbors = 8
	enemies.append(enemy)
	if DisplayServer.get_name() != "headless":
		var readout := Readout.new()
		enemy.add_child(readout)
		readout.setup(enemy, enemy is BossScript)
	enemy.state_changed.connect(func(next):
		if next != &"defeated" or not enemies.has(enemy):
			return
		killed += 1
		if enemy == boss and phase == Expedition.BOSS:
			phase = Expedition.OPEN
			boss = null
		enemies.erase(enemy)
		var cleanup := Timer.new()
		cleanup.one_shot = true
		enemy.add_child(cleanup)
		cleanup.timeout.connect(enemy.queue_free)
		cleanup.start(3.0))
	return enemy

func use_supply(index: int) -> bool:
	if phase == Expedition.ENDED or get_tree().paused or not player._can_attack():
		return false
	if not supplies.start(index):
		return false
	player.consuming_supply = true
	return true

func _clear_supply_effects() -> void:
	player.consuming_supply = false
	player.supply_attack = 1.0
	player.supply_speed = 1.0

func _process(_delta: float) -> void:
	if is_instance_valid(display):
		display.refresh(self, _delta)
