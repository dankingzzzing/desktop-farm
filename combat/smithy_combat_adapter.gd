extends RefCounted

const Profile = preload("res://combat/weapon_profile.gd")

## Preview only. A smithy book entry is a record, not an inventory item.
static func draft_profile(progress: Dictionary, family: String) -> Profile:
	var smithy: Variant = progress.get("smithy")
	if not smithy is Dictionary:
		return null
	var book: Variant = smithy.get("book")
	if not book is Dictionary:
		return null
	var row: Variant = book.get(family)
	if not row is Dictionary or not row.get("id") is String:
		return null
	var grade: Variant = row.get("grade", 0)
	var form: Variant = row.get("form", 0)
	if not (grade is int or grade is float) or not (form is int or form is float) or not is_finite(float(grade)) or not is_finite(float(form)):
		return null
	var rank := int(clampf(float(grade), 0, 4))
	var shape := int(clampf(float(form), 0, 7))
	var result := Profile.new()
	result.weapon_name = family
	result.damage = 1 + rank
	result.reach = 1.9 + 0.12 * shape
	result.swing_speed = 1.15 - 0.045 * shape
	result.light_cost = 8.0 + shape
	result.heavy_cost = 20.0 + 2.0 * shape
	result.light_stagger = 0.8 + 0.25 * rank
	result.heavy_stagger = 2.0 + 0.35 * rank
	return result
