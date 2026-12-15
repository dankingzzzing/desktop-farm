extends RefCounted

const Profile = preload("res://combat/weapon_profile.gd")
const Smithy = preload("res://scripts/forge_progress.gd")

class ForgedProfile extends "res://combat/weapon_profile.gd":
	@export_storage var record: Dictionary = {}
	@export_storage var weapon_type := ""
	@export_storage var finish_grade := ""
	@export_storage var tint := Color.WHITE

const TYPES := {
	"pumpkin":"重锤", "tomato":"弯刀", "corn":"长枪",
	"strawberry":"匕首", "moonpumpkin":"镰刀", "moon":"封印剑",
}

static func preview_options(farm: Node) -> Array[Profile]:
	var options: Array[Profile] = [Profile.new()]
	var state: Dictionary = farm.smithy.state(farm)
	var book: Dictionary = state.get("book", {})
	for family in Smithy.STOCK.keys() + Smithy.GIANTS.keys():
		var record: Variant = book.get(family)
		if not record is Dictionary or int(record.get("hits",0)) < Smithy.MIN_HITS:
			continue
		var profile := draft_profile(farm.progress_data, family)
		if profile == null:
			continue
		profile.record = record.duplicate(true)
		profile.weapon_name = farm.smithy.title(record)
		profile.weapon_type = TYPES.get(family, "剑")
		profile.finish_grade = Smithy.GRADES[int(record["grade"])]
		profile.tint = farm.smithy.tint(record)
		options.append(profile)
	return options

# Both the preview and the loadout use the existing conversion.
static func draft_profile(progress: Dictionary, family: String) -> ForgedProfile:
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
	var result := ForgedProfile.new()
	result.weapon_name = family
	result.damage = 1 + rank
	result.reach = 1.9 + 0.12 * shape
	result.swing_speed = 1.15 - 0.045 * shape
	result.light_stagger = 0.8 + 0.25 * rank
	result.heavy_stagger = 2.0 + 0.35 * rank
	return result
