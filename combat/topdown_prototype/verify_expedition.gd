extends SceneTree
var arena: Node3D
var failures := 0
var p: CharacterBody3D
var steer := Vector2.ZERO
const Run = preload("res://combat/topdown_prototype/expedition_run.gd")

func _initialize() -> void:
	call_deferred("main")

func frames(count: int) -> void:
	for i in count: await physics_frame

func check(ok: bool, detail: String) -> void:
	print("CHECK ", detail, " ", "PASS" if ok else "FAIL")
	failures += int(not ok)

func command(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event)

func photo(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_user_data_dir().path_join(name+".png"))==OK)

func phase_tests() -> void:
	arena.reinforcements.set_physics_process(false)
	p.input_active = false
	command(KEY_E)
	check(arena.run.phase == Run.Phase.EXPLORE, "no activation at a distance")
	p.position = Run.PORTAL + Vector3.UP * .05
	await frames(5)
	command(KEY_E)
	check(arena.run.phase == Run.Phase.CHARGING and arena.reinforcements.left == 0.0, "E activates and schedules immediate warned reinforcements")
	await frames(120)
	var saved: float = arena.run.charged
	check(saved > 1.9 and saved < 2.1, "charging progresses inside radius")
	await photo("portal-charging")
	saved = arena.run.charged
	p.position = Vector3(0,.05,1.0)
	await frames(60)
	check(is_equal_approx(arena.run.charged,saved), "leave radius pauses with progress retained")
	var enemy: CharacterBody3D = arena.spawn_orc(Vector3(4,.04,-4))
	enemy.set_physics_process(false)
	enemy.apply_damage(99)
	check(arena.run.kills == 1 and is_equal_approx(arena.run.charged,saved), "defeating an enemy increments statistics only")
	await frames(190)
	check(not is_instance_valid(enemy) and arena.presentation.arrows.is_empty(), "dead enemy recycled with arrow and navigation")
	p.position = Run.PORTAL + Vector3.UP * .05
	var remaining := ceili((Run.CHARGE_SECONDS-saved)*60.0)
	var survivor: CharacterBody3D = arena.spawn_enemy(Vector3(5,.04,-18),&"Mushroom")
	survivor.set_physics_process(false)
	await frames(remaining+3)
	check(arena.run.phase == Run.Phase.OPEN and arena.run.charged == Run.CHARGE_SECONDS and is_instance_valid(survivor), "exact charge limit opens while enemies survive")
	check(not arena.run.allow_reinforcements() and not arena.reinforcements.pending.is_finite(), "open gate stops ordinary waves")
	check(not arena.battle_ended, "open gate still requires player E")
	command(KEY_E)
	await frames(3)
	check(arena.run.result == &"success" and arena.hud.defeat_overlay.visible and arena.enemies.is_empty() and p.expedition_locked, "successful E stops battle and cleans enemies")
	var snap: float = arena.run.elapsed
	p.position = Run.PORTAL+Vector3.UP*.05
	command(KEY_E)
	await frames(6)
	check(arena.run.elapsed == snap and arena.run.kills == 1 and arena.run.result == &"success", "duplicate E cannot settle twice")
	await photo("expedition-success")
	command(KEY_B)
	await frames(2)
	check(arena.run.phase == Run.Phase.ENTRANCE and p.expedition_locked and not arena.hud.defeat_overlay.visible, "return enters isolated entrance")
	command(KEY_E)
	check(arena.run.phase == Run.Phase.EXPLORE and not p.expedition_locked and arena.run.kills == 0, "entrance E starts clean new round")
	p.position = Run.PORTAL+Vector3.UP*.05
	command(KEY_E)
	await frames(45)
	p.take_damage(p.health)
	check(arena.run.result == &"defeated" and arena.run.damage == p.settings.player_health and arena.hud.defeat_overlay.visible, "defeat during charging is summarized")
	await photo("expedition-defeat")
	command(KEY_R)
	await frames(3)
	check(arena.run.phase == Run.Phase.EXPLORE and arena.run.charged == 0 and p.health == p.settings.player_health and not arena.hud.defeat_overlay.visible, "R after defeat resets player, gate and HUD")
	p.position = Run.ENTRANCE + Vector3.UP*.05
	command(KEY_E)
	check(arena.run.result == &"retreated", "entrance permits active retreat")
	command(KEY_R)
	if DisplayServer.get_name() != "headless":
		return
	for round in range(10):
		p.position = Run.PORTAL+Vector3.UP*.05
		command(KEY_E)
		if round % 2 == 0:
			await frames(905)
			command(KEY_E)
		else:
			await frames(20)
			p.take_damage(p.health)
		var target := &"success" if round%2 == 0 else &"defeated"
		check(arena.run.result == target and arena.hud.defeat_overlay.visible and not arena.reinforcements.pending.is_finite(), "consecutive round %d %s" % [round+1,target])
		command(KEY_R)
		await frames(4)

func combat_pressure() -> void:
	arena.reset_fight(0)
	arena.reinforcements.set_physics_process(false)
	p.position = Vector3(0,.04,-6.4)
	p.input_active = false
	await frames(10)
	var positions := [Vector3(0,.04,-7.7),Vector3(-1.25,.04,-6.4),Vector3(1.2,.04,-6.4)]
	var attackers: Array[CharacterBody3D] = []
	for i in 3:
		attackers.append(arena.spawn_enemy(positions[i],[&"Orc",&"Pig",&"Mushroom"][i],true))
	var overlap := false
	for tick in 190:
		await physics_frame
		var winding := 0
		for enemy in attackers:
			if enemy.state == enemy.State.WINDUP:
				winding += 1
		if winding >= 2:
			overlap = true
			break
	check(overlap,"multiple enemy windups can overlap")
	var hp: int = p.health
	var origin: Vector3 = p.position
	var best := -1.0
	var escape := Vector2.UP
	var probe := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .32
	capsule.height = 1.74
	probe.shape = capsule
	probe.transform.origin = origin + Vector3.UP * .92
	probe.collision_mask = p.collision_mask
	probe.exclude = [p.get_rid()]
	var space: PhysicsDirectSpaceState3D = arena.get_world_3d().direct_space_state
	for axis in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
		var direction: Vector2 = axis.normalized()
		probe.motion = Vector3(direction.x,0,direction.y)*2.2
		var clearance := space.cast_motion(probe)
		if clearance[0] > best:
			best = clearance[0]
			escape = direction
	var dodge: bool = p.request_dodge(escape)
	await frames(20)
	var travel: Vector3 = p.position - origin
	print("PRESSURE escape=",escape," clearance=",best," travel=",travel," hp=",p.health)
	check(dodge and Vector2(travel.x,travel.z).dot(escape)>1.4 and p.health > 0 and p.health <= hp,"player physically dodges out of shared attack space")
	var pursued := false
	for tick in 125:
		await physics_frame
		if attackers.any(func(enemy): return enemy.state == enemy.State.CHASE and not enemy.get_real_velocity().is_zero_approx()):
			pursued = true
			break
	check(pursued,"surviving enemies resume pursuit after dash")

func route_trial(species: StringName, trial_seed: int) -> void:
	seed(trial_seed)
	arena.matchup.assign([&"Orc",&"Pig",&"Mushroom"] if species == &"mixed" else [species])
	arena.reinforcements.set_physics_process(true)
	arena.reset_fight(3 if species == &"mixed" else 1)
	p.input_active = false
	p.scripted_movement = func(): return steer
	var nav: RID = arena.region.get_navigation_map()
	var visited_charge := false
	var path := PackedVector3Array()
	var route_index := 0
	var routes := [Vector3(0,.04,-18.5), Vector3(-3.10,.04,-19.2),Vector3(-3.10,.04,-16.6),
		Vector3(0,.04,-16.1),Vector3(3.10,.04,-16.6),Vector3(3.10,.04,-19.2),Vector3(0,.04,-18.5)]
	await frames(3)
	p.begin_shift()
	for tick in 2600:
		if arena.battle_ended:
			break
		var goal: Vector3 = routes[route_index]
		if arena.run.phase == Run.Phase.EXPLORE and arena.run.distance_to(Run.PORTAL) <= 2.0:
			command(KEY_E)
			visited_charge = true
			route_index = 1
		elif arena.run.phase == Run.Phase.OPEN:
			route_index = 6
			if arena.run.distance_to(Run.PORTAL) <= 2.0:
				command(KEY_E)
				break
		elif arena.run.phase == Run.Phase.CHARGING and p.position.distance_to(goal)<1.1:
			route_index = route_index % 5 + 1
		if tick % 8 == 0:
			path = NavigationServer3D.map_get_path(nav,p.position,routes[route_index],true)
		while path.size() > 1 and Vector2(path[0].x-p.position.x,path[0].z-p.position.z).length()<.65:
			path.remove_at(0)
		var next: Vector3 = path[0] if not path.is_empty() else routes[route_index]
		var offset: Vector3 = next-p.position
		steer = Vector2(offset.x,offset.z).normalized()
		for enemy: CharacterBody3D in arena.enemies:
			var gap := enemy.position-p.position
			if enemy.health > 0 and gap.length() < 1.7:
				steer = Vector2(gap.x,gap.z).normalized()
				p.remember_facing(steer)
				p.request_attack()
				break
		await physics_frame
	steer = Vector2.ZERO
	print("ROUTE ", species, " seed=",trial_seed, " result=",arena.run.result," kills=",arena.run.kills,
		" damage=",arena.run.damage," time=",arena.run.elapsed," charge=",arena.run.charged," spawned=",arena.run.spawned)
	check(visited_charge and arena.run.result == &"success" and arena.run.spawned.size() >= 1, "physical expedition route %s" % species)

func main() -> void:
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	p = arena.player
	await frames(12)
	await phase_tests()
	if DisplayServer.get_name() == "headless":
		await combat_pressure()
		for pair in [[&"Orc",1851],[&"Pig",1852],[&"Mushroom",1853],[&"mixed",1854]]:
			await route_trial(pair[0],pair[1])
	print("STAGE185193 errors ",failures)
	quit(failures)






