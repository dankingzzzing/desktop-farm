extends Node3D

signal expedition_finished(outcome: StringName)
var managed_expedition := false

const Site = preload("res://combat/topdown_prototype/follow_site.gd")
const Player = preload("res://combat/first_person.tscn")
const Driver = preload("res://combat/topdown_prototype/player.gd")
var site: Node3D
var player: CharacterBody3D
var panel: PanelContainer
const Enemy = preload("res://combat/melee_monster.tscn")
const Profile = preload("res://combat/topdown_prototype/monster_profile.gd")
const Hud = preload("res://combat/topdown_prototype/battle_hud.gd")
const Reinforcements = preload("res://combat/topdown_prototype/reinforcements.gd")
const Map = preload("res://combat/topdown_prototype/ruins_extension.gd")
const PROFILES = {
	&"Orc": preload("res://combat/topdown_prototype/profiles/orc.tres"),
	&"Pig": preload("res://combat/topdown_prototype/profiles/pig.tres"),
	&"Mushroom": preload("res://combat/topdown_prototype/profiles/mushroom.tres"),
}
var hud: CanvasLayer
var reinforcements: Node
var region: NavigationRegion3D
@export_range(0.5,30.0,0.1) var portal_charge_radius := 4.0
@export_range(0,3) var enemy_count := 1
@export var battlefield_title := "封印遗迹 · 远征"
@export var roster_hint := "F1 Orc · F2 Pig · F3 Mushroom · F4 混合"
const Cues := preload("res://combat/topdown_prototype/combat_cues.gd")
var combat_cues := Cues.new()

const Candidate = preload("res://combat/topdown_prototype/candidate_monster.gd")
var matchup: Array[StringName] = [&"Orc"]
var enemies: Array[CharacterBody3D] = []

const Presentation = preload("res://combat/topdown_prototype/battle_visibility.gd")
var presentation: Node3D
const Expedition = preload("res://combat/topdown_prototype/expedition_run.gd")
var run: Expedition
var battle_ended := false
var spacing := preload("res://combat/topdown_prototype/encounter_spacing.gd").new()

var spawn := Vector3(0,0.04,4)

func _ready() -> void:
	site = Site.new()
	add_child(site)
	build_map()
	spacing.simultaneous_attacks = 2
	spacing.attack_spacing = .48
	spacing.impact_gap = .72 if matchup.has(&"Crab") else (.54 if matchup.has(&"Ghost") else .62)
	add_child(spacing)
	player = Player.instantiate()
	player.set_script(Driver)
	player.site = site
	player.melee_targets = enemies
	player.position = spawn
	add_child(player)
	add_child(combat_cues)
	player.swing_started.connect(func(heavy: bool):combat_cues.cue(&"heavy" if heavy else &"light"))
	player.defense_feedback.connect(func(outcome: StringName):
		if outcome == &"dodge":combat_cues.cue(&"dodge"))
	player.health_changed.connect(_player_sound)
	_last_player_health = player.health
	site.camera.make_current()
	hud = Hud.new()
	add_child(hud)
	run = Expedition.new()
	add_child(run)
	run.build(self)
	hud.build(self)
	panel = hud.panel
	var nav := NavigationRegion3D.new()
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.agent_radius = navigation_radius()
	mesh.cell_size = 0.125
	var geometry := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, geometry, self)
	NavigationServer3D.bake_from_source_geometry_data(mesh,geometry)
	nav.navigation_mesh = mesh
	add_child(nav)
	region = nav
	reinforcements = make_reinforcements()
	reinforcements.arena = self
	add_child(reinforcements)
	presentation = Presentation.new()
	add_child(presentation)
	presentation.configure(self)
	player.defeated.connect(end_battle)
	reset_fight(enemy_count)

var _last_player_health := 0

func _player_sound(health: int, _maximum: int) -> void:
	if health < _last_player_health:
		combat_cues.cue(&"hurt")
	_last_player_health = health

func navigation_radius() -> float:
	return 0.5

func enemy_controller() -> Script:
	return Candidate

func make_reinforcements() -> Node:
	return Reinforcements.new()

func build_map() -> void:
	site.build("ruins")
	Map.build(self)
	site.follow_bounds = Rect2(-13, -19, 26, 24)
	for side in [-1.0,1.0]:
		for i in 4:
			var z := -6.27 + i * 3.75
			solid(Vector3(side*5,0.7,z), Vector3(0.82,1.4,0.82))
			solid(Vector3(side*5.75,0.25,z+0.4), Vector3(0.65,0.5,0.65))
	wall(Vector3(2,0.55,0),Vector3(0.3,1.1,4))
	wall(Vector3(3.5,0.55,-2),Vector3(3.3,1.1,0.3))
	wall(Vector3(3.95,0.55,0),Vector3(0.3,1.1,3.4))

func portal_position() -> Vector3:
	return Expedition.PORTAL

func entrance_position() -> Vector3:
	return Expedition.ENTRANCE

func initial_spawns() -> Array[Vector3]:
	return [Vector3(0,0.04,-0.8), Vector3(-3.4,0.04,-0.9), Vector3(4.4,0.04,3.5)]

func enemy_profile(species: StringName) -> Profile:
	return PROFILES[species]

func reinforcement_species(cursor: int) -> StringName:
	return matchup[cursor % matchup.size()]

func end_battle() -> void:
	finish_battle(&"defeated")

func finish_battle(outcome: StringName) -> void:
	if battle_ended or not run.active():
		return
	battle_ended = true
	run.phase = Expedition.Phase.ENDED
	run.result = outcome
	reinforcements.stop()
	player.expedition_locked = true
	player.release_controls()
	player.clear_battle_feedback()
	player.velocity = Vector3.ZERO
	if outcome == &"defeated":
		for enemy in enemies:
			if enemy.health <= 0:continue
			enemy.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	else:
		clear_enemies()
	if not managed_expedition:
		hud.show_result(outcome, run.final_text())
	expedition_finished.emit(outcome)

func return_to_entrance() -> void:
	if not battle_ended or run.phase != Expedition.Phase.ENDED:
		return
	clear_enemies()
	player.reset_at(Transform3D(Basis.IDENTITY,spawn))
	run.phase = Expedition.Phase.ENTRANCE
	run.refresh_gate()
	hud.show_defeat(false)

func _physics_process(delta: float) -> void:
	site.frame(delta, Vector2(player.position.x, player.position.z), false)
	run.advance(delta)

func wall(point: Vector3, size: Vector3) -> void:
	site.box(site,point,size,Color("#7c8a80"))
	solid(point,size)

func solid(point: Vector3,size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = point
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	body.add_child(collider)
	add_child(body)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_E:
		run.interact()
	elif managed_expedition:
		return
	elif event.physical_keycode == KEY_B and battle_ended:
		return_to_entrance()
	elif event.physical_keycode in [KEY_F1, KEY_F2, KEY_F3, KEY_F4]:
		match event.physical_keycode:
			KEY_F1: matchup.assign([&"Orc"])
			KEY_F2: matchup.assign([&"Pig"])
			KEY_F3: matchup.assign([&"Mushroom"])
			KEY_F4: matchup.assign([&"Pig", &"Mushroom", &"Orc"])
		reset_fight(maxi(enemy_count, 2 if matchup.size() > 1 else 1))
	elif event.physical_keycode == KEY_R:
		reset_fight(enemy_count)
	elif event.physical_keycode in [KEY_1,KEY_2,KEY_3]:
		reset_fight(event.physical_keycode - KEY_0)

func reset_current_fight() -> void:
	reset_fight(enemy_count)

func reset_fight(count: int) -> void:
	battle_ended = false
	player.expedition_locked = false
	run.reset()
	player.clear_battle_feedback()
	hud.show_defeat(false)
	reinforcements.reset()
	hud.clear_notice()
	clear_enemies()

	player.reset_at(Transform3D(Basis.IDENTITY,spawn))
	enemy_count = count
	var points := initial_spawns()
	for i in count:
		spawn_enemy(points[i], matchup[i % matchup.size()])

func clear_enemies() -> void:
	spacing.reset_group()
	for enemy in enemies:
		enemy.set_physics_process(false)
		enemy.queue_free()
		if enemy.get_parent() == self:
			remove_child(enemy)
	enemies.clear()

func spawn_orc(point: Vector3) -> CharacterBody3D:
	return spawn_enemy(point, &"Orc")

func spawn_enemy(point: Vector3, species: StringName, reinforcement := false) -> CharacterBody3D:
	var enemy := Enemy.instantiate()
	enemy.set_script(enemy_controller())
	enemy.profile = enemy_profile(species)
	enemy.set_meta(&"species", species)
	enemy.expedition_pursuit = reinforcement
	enemy.first_attack_delay = 1.0 if reinforcement else 0.0
	enemy.player = player
	enemy.position = point
	enemy.get_node("NavigationAgent3D").path_desired_distance = 0.5
	add_child(enemy)
	enemies.append(enemy)
	if species != &"Orc":
		spacing.add_member(enemy)
		enemy.agent.radius = enemy.body_radius()+.06
		enemy.agent.max_speed = enemy.settings.chase_speed*1.45
	run.add_enemy(species)
	hud.attach_enemy(enemy)
	var cue := warning_shape(enemy.settings.strike_distance,enemy.settings.strike_arc_degrees * 0.5)
	enemy.add_child(cue)
	enemy.warning_sector = cue
	cue.hide()
	var cleanup := Timer.new()
	cleanup.one_shot = true
	cleanup.wait_time = 3.0
	enemy.add_child(cleanup)
	cleanup.timeout.connect(func():
		enemies.erase(enemy)
		enemy.queue_free())
	enemy.state_changed.connect(func(state):
		cue.visible = state == &"windup"
		match state:
			&"windup":combat_cues.cue(&"warning")
			&"hit":combat_cues.cue(&"enemy_hit")
			&"defeated":combat_cues.cue(&"enemy_down")
		if state == &"defeated" and cleanup.is_stopped():
			run.add_kill(species)
			cleanup.start())
	return enemy

func warning_shape(distance: float, half_degrees: float) -> MeshInstance3D:
	var sector := ImmediateMesh.new()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = Color("ce65395a")
	sector.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	for i in 24:
		var a := deg_to_rad(lerpf(-half_degrees,half_degrees,i/24.0))
		var b := deg_to_rad(lerpf(-half_degrees,half_degrees,(i+1)/24.0))
		sector.surface_add_vertex(Vector3(0,0.065,0))
		sector.surface_add_vertex(Vector3(sin(a)*distance,0.065,cos(a)*distance))
		sector.surface_add_vertex(Vector3(sin(b)*distance,0.065,cos(b)*distance))
	sector.surface_end()
	var rim := paint.duplicate() as StandardMaterial3D
	rim.albedo_color = Color("#ffcc83")
	sector.surface_begin(Mesh.PRIMITIVE_TRIANGLES, rim)
	for i in 24:
		var a := deg_to_rad(lerpf(-half_degrees, half_degrees, i / 24.0))
		var b := deg_to_rad(lerpf(-half_degrees, half_degrees, (i + 1) / 24.0))
		var left := Vector3(sin(a), 0, cos(a))
		var right := Vector3(sin(b), 0, cos(b))
		var top := Vector3.UP * .075
		var inner := maxf(0.0, distance - .065)
		for point in [top + left * distance, top + left * inner, top + right * distance,
				top + right * distance, top + left * inner, top + right * inner]:
			sector.surface_add_vertex(point)
	sector.surface_end()
	var marker := MeshInstance3D.new()
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.mesh = sector
	return marker
