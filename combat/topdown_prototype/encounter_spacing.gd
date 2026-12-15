extends "res://combat/group_coordinator.gd"

# Keep the existing fair request queue. Space contacts as well as windups.
var impact_gap := .62
var last_contact := -10.0

func reset_group() -> void:
	super.reset_group()
	last_contact = -10.0

func claim_attack(monster: Monster) -> bool:
	var contact := _clock + monster.settings.windup_time
	if contact < last_contact + impact_gap or not super.claim_attack(monster):
		return false
	last_contact = contact
	return true

func chase_destination(monster: Monster, target: Vector3) -> Vector3:
	var outward := (monster.global_position-target).slide(Vector3.UP)
	if outward.length_squared() > 16.0 or members.size() < 2:
		return target
	# Approach from the current side. Never force a detour through a corner.
	var radius := clampf(monster.settings.strike_distance-1.25,.15,1.08)
	if outward.length() < radius+.30 and monster._can_strike(outward.length()):
		return monster.global_position
	var direction := outward.normalized()
	var separation := Vector3.ZERO
	for other in members:
		if other == monster or other.health <= 0:continue
		var away := (monster.global_position-other.global_position).slide(Vector3.UP)
		var gap := away.length()
		if gap < 1.75:
			separation += away.normalized().slide(direction)*(1.75-gap)
	var goal := target + direction*radius + separation.limit_length(.52)
	if monster.test_move(monster.global_transform,goal-monster.global_position):
		return target
	return goal
