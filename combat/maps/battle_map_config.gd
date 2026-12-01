extends Resource

@export var title := ""
@export_multiline var briefing := ""
@export var player_spawn := Transform3D.IDENTITY
@export var geometry: PackedScene
@export var bounds := AABB(Vector3(-8, -3, -12), Vector3(16, 11, 18))
@export var stages: Array[Dictionary] = []
@export var extraction := AABB(Vector3(-2, -1, -10), Vector3(4, 4, 2))
@export_range(1, 8) var simultaneous_attacks := 1
@export_range(0.10, 0.60, 0.01) var navigation_target_interval := 0.30
@export var default_enemy: PackedScene = preload("res://combat/melee_monster.tscn")

func validate() -> String:
	if title.is_empty() or not geometry or not default_enemy or stages.is_empty():
		return "缺少关卡名称、地图资源或战斗区域"
	if not bounds.has_point(player_spawn.origin) or not bounds.encloses(extraction) or not extraction.has_volume():
		return "出生点或撤离区超出地图边界"
	var known: Dictionary = {}
	for stage in stages:
		var id := StringName(stage.get("id", ""))
		var trigger: AABB = stage.get("trigger", AABB())
		var territory: AABB = stage.get("territory", trigger)
		var spawn_points: PackedVector3Array = stage.get("spawns", PackedVector3Array())
		if id.is_empty() or known.has(id) or not trigger.has_volume() or not bounds.encloses(trigger) or not territory.encloses(trigger) or not bounds.encloses(territory):
			return "战斗区域重复或边界无效：%s" % id
		for required in stage.get("requires", []):
			if not known.has(StringName(required)) or not known[StringName(required)]:
				return "依赖必须指向前方必打区域：%s" % id
		if spawn_points.is_empty() or spawn_points.size() > 30:
			return "区域需要 1～30 个出生点：%s" % id
		for point in spawn_points:
			if not territory.has_point(point):
				return "怪物出生点超出活动区域：%s" % id
		var gate: Vector3 = stage.get("gate_size", Vector3.ZERO)
		if gate != Vector3.ZERO and stage.get("requires", []).is_empty():
			return "封锁门必须有解锁条件：%s" % id
		if gate != Vector3.ZERO and (gate.x <= 0.0 or gate.y <= 0.0 or gate.z <= 0.0 or not bounds.has_point(stage.get("gate_position", Vector3.INF))):
			return "门禁位置或尺寸无效：%s" % id
		known[id] = not bool(stage.get("optional", false))
	if not known.values().has(true):
		return "关卡至少需要一个必打区域"
	return ""
