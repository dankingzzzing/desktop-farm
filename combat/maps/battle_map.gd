extends Node3D

const MapConfig = preload("res://combat/maps/battle_map_config.gd")
const Player = preload("res://combat/first_person.gd")
const PlayerScene = preload("res://combat/first_person.tscn")
const Monster = preload("res://combat/melee_monster.gd")
const Coordinator = preload("res://combat/group_coordinator.gd")

signal area_started(id: StringName)
signal area_cleared(id: StringName)
signal battle_won(result: Dictionary)
signal battle_failed
signal extraction_completed(result: Dictionary)

enum RunState { BOOTING, ACTIVE, WON, FAILED, EXTRACTED, INVALID }
enum AreaState { DORMANT, ACTIVE, CLEAR }

@export var config: MapConfig
var player: Player
var state := RunState.BOOTING
var groups: Dictionary = {}
var areas: Dictionary = {}
var killed := 0
var elapsed := 0.0
var _generation := 0
var _vitals := Vector2i(-1, -1)

@onready var navigation: NavigationRegion3D = $NavigationRegion3D
@onready var objectives: Label = $HUD/Layout/Objectives
@onready var result_label: Label = $HUD/Layout/Result

func _ready() -> void:
	if not config:
		_invalid("缺少地图配置")
		return
	var error := config.validate()
	if not error.is_empty():
		_invalid(error)
		return
	navigation.add_child(config.geometry.instantiate())
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.cell_size = NavigationServer3D.map_get_cell_size(navigation.get_navigation_map())
	mesh.cell_height = NavigationServer3D.map_get_cell_height(navigation.get_navigation_map())
	mesh.agent_radius = mesh.cell_size * ceilf(0.55 / mesh.cell_size)
	mesh.agent_height = mesh.cell_height * ceilf(1.8 / mesh.cell_height)
	mesh.agent_max_climb = mesh.cell_height
	navigation.navigation_mesh = mesh
	navigation.bake_navigation_mesh(false)
	if mesh.get_polygon_count() == 0:
		_invalid("未生成可用导航网格")
		return
	player = PlayerScene.instantiate()
	player.transform = config.player_spawn
	add_child(player)
	player.defeated.connect(_on_defeated)
	get_window().focus_exited.connect(_release_mouse)
	reset_map()

func _invalid(reason: String) -> void:
	state = RunState.INVALID
	result_label.text = reason
	push_error(reason)

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func reset_map() -> void:
	if not is_instance_valid(player):
		return
	_generation += 1
	for group in groups.values():
		remove_child(group)
		group.queue_free()
	groups.clear()
	for record in areas.values():
		if is_instance_valid(record.gate):
			remove_child(record.gate)
			record.gate.queue_free()
	areas.clear()
	for zone in config.stages:
		var id := StringName(zone.id)
		areas[id] = {"phase": AreaState.DORMANT, "alive": 0, "gate": _build_gate(zone)}
	killed = 0
	elapsed = 0.0
	player.set_physics_process(true)
	player.reset_at(config.player_spawn)
	state = RunState.ACTIVE
	_refresh_objectives()

func _physics_process(delta: float) -> void:
	if state not in [RunState.ACTIVE, RunState.WON]:
		return
	elapsed += delta
	var position_now := player.global_position
	if not config.bounds.has_point(position_now):
		_on_defeated()
		return
	if state == RunState.WON:
		if config.extraction.has_point(position_now):
			state = RunState.EXTRACTED
			_freeze_run()
			extraction_completed.emit(_result())
			_refresh_objectives()
		return
	for zone in config.stages:
		var id := StringName(zone.id)
		var trigger: AABB = zone.trigger
		if areas[id].phase == AreaState.DORMANT and trigger.has_point(position_now) and _requirements_met(zone):
			_start_area(zone)

func _requirements_met(zone: Dictionary) -> bool:
	for required in zone.get("requires", []):
		if areas[StringName(required)].phase != AreaState.CLEAR:
			return false
	return true

func _start_area(zone: Dictionary) -> void:
	var id := StringName(zone.id)
	var record: Dictionary = areas[id]
	if record.phase != AreaState.DORMANT:
		return
	record.phase = AreaState.ACTIVE
	var group := Coordinator.new()
	group.simultaneous_attacks = int(zone.get("simultaneous_attacks", config.simultaneous_attacks))
	add_child(group)
	groups[id] = group
	var enemy: PackedScene = zone.get("enemy", config.default_enemy)
	var spawns: PackedVector3Array = zone.spawns
	record.alive = spawns.size()
	for point in spawns:
		var monster := enemy.instantiate() as Monster
		monster.position = point
		monster.player = player
		monster.pursuit_bounds = zone.get("territory", zone.trigger)
		monster.navigation_target_interval = config.navigation_target_interval
		group.add_child(monster)
		# Baked surfaces sit above the physical floor by up to a voxel and its border.
		monster.agent.path_desired_distance = maxf(0.25, navigation.navigation_mesh.cell_height * 1.7 + 0.05)
		group.add_member(monster)
		monster.state_changed.connect(_on_monster_state.bind(id, _generation))
	area_started.emit(id)
	_refresh_objectives()

func _on_monster_state(next: StringName, id: StringName, generation: int) -> void:
	if next != &"defeated" or generation != _generation or state not in [RunState.ACTIVE, RunState.WON]:
		return
	var record: Dictionary = areas[id]
	if record.phase != AreaState.ACTIVE:
		return
	killed += 1
	record.alive -= 1
	if record.alive == 0:
		record.phase = AreaState.CLEAR
		area_cleared.emit(id)
		for zone in config.stages:
			var gate: StaticBody3D = areas[StringName(zone.id)].gate
			if is_instance_valid(gate) and _requirements_met(zone):
				gate.queue_free()
				areas[StringName(zone.id)].gate = null
		if state == RunState.ACTIVE and _all_required_cleared():
			state = RunState.WON
			battle_won.emit(_result())
	_refresh_objectives()

func _all_required_cleared() -> bool:
	for zone in config.stages:
		if not zone.get("optional", false) and areas[StringName(zone.id)].phase != AreaState.CLEAR:
			return false
	return true

func _build_gate(zone: Dictionary) -> StaticBody3D:
	var size: Vector3 = zone.get("gate_size", Vector3.ZERO)
	if size == Vector3.ZERO:
		return null
	var gate := StaticBody3D.new()
	gate.position = zone.gate_position
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	gate.add_child(collision)
	var visual := MeshInstance3D.new()
	var prism := BoxMesh.new()
	prism.size = size
	visual.mesh = prism
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#bd7953")
	visual.material_override = paint
	gate.add_child(visual)
	add_child(gate)
	return gate

func _result() -> Dictionary:
	return {"map": config.title, "kills": killed, "seconds": elapsed}

func _on_defeated() -> void:
	if state not in [RunState.ACTIVE, RunState.WON]:
		return
	state = RunState.FAILED
	_freeze_run()
	battle_failed.emit()
	_refresh_objectives()

func _freeze_run() -> void:
	for group in groups.values():
		group.process_mode = Node.PROCESS_MODE_DISABLED
		for monster in group.members:
			monster.agent.avoidance_enabled = false
	player.set_physics_process(false)
	_release_mouse()

func _refresh_objectives() -> void:
	var active: PackedStringArray = []
	var upcoming := ""
	for zone in config.stages:
		var record: Dictionary = areas[StringName(zone.id)]
		if record.phase == AreaState.ACTIVE:
			active.append("%s · 剩余 %d" % [zone.title, record.alive])
		elif record.phase == AreaState.DORMANT and not zone.get("optional", false) and upcoming.is_empty():
			upcoming = zone.title
	objectives.text = "%s\n%s\n%s" % [config.title, config.briefing, "  ｜  ".join(active) if not active.is_empty() else "前往 %s" % upcoming]
	result_label.text = ""
	if state == RunState.WON or state == RunState.EXTRACTED:
		objectives.text = config.title
		result_label.text = "%s · 击败 %d 名敌人 · 用时 %.1f 秒" % ["已撤离" if state == RunState.EXTRACTED else "必打区域已清除，前往撤离点", killed, elapsed]
	elif state == RunState.FAILED:
		result_label.text = "战败 · 按 R 重新挑战"

func _release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(player):
		player.release_controls()

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(player):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_release_mouse()
		elif event.physical_keycode == KEY_R:
			reset_map()
		elif state in [RunState.ACTIVE, RunState.WON] and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if event.physical_keycode == KEY_SPACE:
				player.request_jump()
			elif event.physical_keycode == KEY_Q:
				player.request_dodge(player.movement_axis())
	elif state in [RunState.ACTIVE, RunState.WON]:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			elif event.pressed:
				player.begin_attack_input()
			else:
				player.finish_attack_input()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			player.set_guard(event.pressed)
		elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			player.look_relative(event.screen_relative)

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	var current := Vector2i(player.health, int(player.stamina))
	if _vitals != current:
		_vitals = current
		$HUD/Layout/Vitals.text = "生命 %d / %d  ·  耐力 %d / %d" % [current.x, player.settings.player_health, current.y, player.settings.max_stamina]
