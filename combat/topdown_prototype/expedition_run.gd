extends Node3D

enum Phase { ENTRANCE, EXPLORE, CHARGING, OPEN, ENDED }
const CHARGE_SECONDS := 15.0
const INTERACT_RADIUS := 3.0
const PORTAL := Vector3(0,0,-18.5)
const ENTRANCE := Vector3(-5.2,0,4.7)

const ProgressDisplay = preload("res://combat/topdown_prototype/portal_progress.gd")
var arena: Node3D
var charge_radius: float
var portal: Vector3
var entrance: Vector3
var progress_display: Node3D
var phase := Phase.EXPLORE
var elapsed := 0.0
var charged := 0.0
var kills := 0
var damage := 0
var last_health := 0
var spawned: Dictionary[StringName, int] = {}
var defeated: Dictionary[StringName, int] = {}
var result: StringName
var gate: MeshInstance3D
var aura: StandardMaterial3D
var pad: MeshInstance3D

func build(battle: Node3D) -> void:
	arena = battle
	charge_radius = arena.portal_charge_radius
	portal = arena.portal_position()
	entrance = arena.entrance_position()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.95
	hoop.outer_radius = 1.23
	aura = StandardMaterial3D.new()
	aura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hoop.material = aura
	gate = MeshInstance3D.new()
	gate.mesh = hoop
	gate.position = portal + Vector3.UP * 1.4
	gate.rotation.x = PI * .5
	add_child(gate)
	var plinth := CylinderMesh.new()
	plinth.height = 0.08
	plinth.top_radius = 1.4
	plinth.bottom_radius = 1.4
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#567a72")
	plinth.material = stone
	pad = MeshInstance3D.new()
	pad.mesh = plinth
	pad.position = portal + Vector3.UP * 0.03
	add_child(pad)
	progress_display = ProgressDisplay.new()
	progress_display.position = portal + Vector3.UP * 3.2
	add_child(progress_display)
	progress_display.build(self)
	arena.player.health_changed.connect(record_health)
	refresh_gate()

func reset() -> void:
	phase = Phase.EXPLORE
	elapsed = 0.0
	charged = 0.0
	kills = 0
	damage = 0
	last_health = arena.player.settings.player_health
	result = &""
	spawned.clear()
	defeated.clear()
	refresh_gate()

func record_health(current: int, _maximum: int) -> void:
	if active():
		damage += maxi(0,last_health-current)
	last_health = current

func active() -> bool:
	return phase in [Phase.EXPLORE, Phase.CHARGING, Phase.OPEN]

func allow_reinforcements() -> bool:
	return phase == Phase.EXPLORE or phase == Phase.CHARGING

func distance_to(point: Vector3) -> float:
	var at: Vector3 = arena.player.global_position
	return Vector2(at.x-point.x,at.z-point.z).length()

func in_portal_range() -> bool:
	return distance_to(portal) <= charge_radius + 0.00001

func progress_fraction() -> float:
	return clampf(charged / CHARGE_SECONDS, 0.0, 1.0)

func portal_status() -> String:
	match phase:
		Phase.EXPLORE:
			return "按 E 激活传送门" if in_portal_range() else "进入 %.1f 米范围后按 E 激活传送门" % charge_radius
		Phase.CHARGING:
			var state := "传送门充能中" if in_portal_range() else "超出范围，充能暂停"
			return "%s  ·  %d%%  ·  剩余 %.1f 秒" % [state, floori(progress_fraction()*100), CHARGE_SECONDS-charged]
		Phase.OPEN:
			return "传送门已充满，按 E 撤离" if in_portal_range() else "传送门已充满，返回范围按 E 撤离"
	return ""

func interact() -> void:
	if phase == Phase.ENTRANCE:
		arena.reset_fight(arena.enemy_count)
	elif active() and distance_to(entrance) <= INTERACT_RADIUS:
		arena.finish_battle(&"retreated")
	elif active() and in_portal_range():
		match phase:
			Phase.EXPLORE:
				phase = Phase.CHARGING
				arena.reinforcements.expedite()
				refresh_gate()
			Phase.OPEN:
				arena.finish_battle(&"success")

func advance(delta: float) -> void:
	if not active() or arena.player.health <= 0:
		return
	elapsed += delta
	if phase == Phase.CHARGING and in_portal_range():
		charged = minf(charged+delta, CHARGE_SECONDS)
		if charged >= CHARGE_SECONDS - 0.00001:
			charged = CHARGE_SECONDS
			phase = Phase.OPEN
			arena.reinforcements.stop()
			refresh_gate()

func refresh_gate() -> void:
	aura.albedo_color = Color("#a1efd2") if phase == Phase.OPEN else (Color("#f3c77e") if phase == Phase.CHARGING else Color("#759b9e"))

func add_enemy(species: StringName) -> void:
	if active():
		spawned[species] = spawned.get(species,0)+1

func add_kill(species: StringName) -> void:
	if active():
		kills += 1
		defeated[species] = defeated.get(species,0)+1

func final_text() -> String:
	var species := PackedStringArray()
	for kind: StringName in spawned:
		species.append("%s %d/%d" % [kind,defeated.get(kind,0),spawned[kind]])
	return "击杀 %d    用时 %.1f 秒    受伤 %d\n怪物（击杀 / 出现）  %s" % [kills,elapsed,damage,"  ·  ".join(species) if not species.is_empty() else "无"]

func objective() -> String:
	if phase == Phase.ENTRANCE:
		return "E 开始远征"
	if not active():
		return ""
	var distance := distance_to(portal)
	if distance_to(entrance) <= INTERACT_RADIUS:
		return "E 从入口撤离"
	return "传送门 · %.2f 米" % distance
