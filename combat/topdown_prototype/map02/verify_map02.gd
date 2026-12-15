extends "res://combat/topdown_prototype/map01/whitebox_v2/verify_v2.gd"

const FOREST := "res://combat/topdown_prototype/map02/map02.tscn"
const TRUCK := Vector2(-19,30)
const MILL := Vector2(-8,-5)
const PORTAL := Vector2(20,-30)

func play_checks() -> void:
	await boot(FOREST)
	check(map.matchup == [&"Pig",&"Mushroom",&"Deer"], "exact forest roster")
	check(map.run.charge_radius == 4.0 and map.run.CHARGE_SECONDS == 15.0,"four metre and fifteen second portal")
	await route(TRUCK,[Vector2(-23,15),Vector2(-22,4),MILL,Vector2(-17,-14),
		Vector2(-30,-17),Vector2(-29,-24),Vector2(-17,-26),Vector2(-5,-26),Vector2(6,-26),PORTAL],"west timber road via north bridge")
	await route(TRUCK,[Vector2(-12,18),Vector2(9,18),Vector2(17,10),Vector2(10,-5),MILL,
		Vector2(9,-5),Vector2(23,-12),PORTAL],"east creek route via south and mill bridges")
	await route(MILL,[Vector2(-20,-14),Vector2(-15,-26),Vector2(12,-26),Vector2(25,-19),
		Vector2(24,-3),Vector2(10,-5),MILL],"mill, timber yard and repair branch reconnect")
	clean(Vector2(-4.1,8))
	await step(7)
	axis = Vector2.RIGHT
	await step(28)
	check(map.player.request_dodge(Vector2.RIGHT),"dodge beside creek begins")
	await step(30)
	check(position_2d().x < -3.15 and map.player.is_on_floor(),"bank rail blocks walking and dodging into creek")
	axis = Vector2.ZERO

	for point: Vector3 in map.SPAWN_POINTS:
		var on_mesh := locate(Vector2(point.x,point.z))
		check(on_mesh.distance_to(Vector2(point.x,point.z)) < .26,"spawn on navmesh "+str(point))
	await monster_case(3,Vector2(-7,-5),[Vector2(8,-5),Vector2(11,-5),Vector2(13,-4)],"all species pursue across mill bridge")

	for species: StringName in map.matchup:
		await combat_case(species,false)
	await portal_checks()

func combat_case(species: StringName, screenshots: bool) -> void:
	clean(Vector2(-13,-5))
	var enemy: CharacterBody3D = map.spawn_enemy(Vector3(-13,.04,-8.25),species,true)
	enemy._first_attack_left = 0
	await step(4)
	var playback: AnimationPlayer = enemy.visual._animations
	check(playback != null and playback.has_animation(&"Walk") and playback.has_animation(&"Bite_Front")
		and playback.has_animation(&"Death"),str(species)+" imported combat clips")
	var started: Vector3 = enemy.position
	var windup := false
	var walked := false
	for _i in 170:
		await physics_frame
		walked = walked or playback.current_animation == &"Walk"
		if enemy.state == enemy.State.WINDUP:
			windup = true
			break
	check(walked and windup and enemy.position.distance_to(started) > .5 and absf(enemy.position.y)<.2,
		str(species)+" advances grounded with movement and attack animations")
	if screenshots:
		await shot(str(species).to_lower()+"-attack")
	var previous: int = map.player.health
	await step(70)
	check(map.player.health < previous,str(species)+" physical combat attack hits")
	var enemy_health: int = enemy.health
	var aim: Vector3 = enemy.position - map.player.position
	var swing: bool = map.player.request_from_pointer(false,Vector2(aim.x,aim.z).normalized())
	await step(14)
	check(swing and enemy.health < enemy_health,str(species)+" takes a normal player sword strike")
	check(enemy.health > 0 and enemy.state == enemy.State.HURT,str(species)+" enters hurt state")
	enemy.receive_strike(enemy.health,1.0,Vector3.ZERO)
	check(enemy.state == enemy.State.DEFEATED,str(species)+" enters defeated state")

func portal_checks() -> void:
	clean(PORTAL+Vector2(4.1,0))
	await step(4)
	map.run.interact()
	check(map.run.charged == 0.0 and not map.run.in_portal_range(),"4.1m blocks activation")
	map.player.position.x = PORTAL.x + 4.0
	map.run.interact()
	await step(46)
	var saved: float = map.run.charged
	map.player.position.x = PORTAL.x + 4.1
	await step(18)
	check(saved > .6 and is_equal_approx(map.run.charged,saved),"boundary accepts exactly 4m and pauses outside")
	map.player.position.x = PORTAL.x + 3.9
	await step(900)
	check(map.run.charged == 15.0 and not map.run.allow_reinforcements(),"charge resumes and stops reinforcements")
	map.run.interact()
	check(map.run.result==&"success","success at portal")
	clean(Vector2(-23,31))
	map.run.interact()
	check(map.run.result==&"retreated","retreat at parked pickup")
	map.reset_fight(3)
	check(map.run.charged == 0.0 and map.enemies.size()==3,"new expedition restores roster and portal state")

func render_checks() -> void:
	root.size = Vector2i(1920,1080)
	await boot(FOREST)
	await overview("overview",Vector3.ZERO,84)
	var views := {"old-road":TRUCK,"timber-road":Vector2(-22,11),"creek-bridge":Vector2(2,18),
		"mill":MILL,"timber-yard":Vector2(-19,-20),"maintenance":Vector2(27,-7),"portal":PORTAL}
	for name in views:
		clean(views[name])
		await step(45)
		await shot(name)
	for species: StringName in map.matchup:
		await combat_case(species,true)

