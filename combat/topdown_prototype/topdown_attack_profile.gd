extends Resource

# Seconds at 1x weapon swing speed. Weapon damage and poise stay on the
# existing weapon and combat settings resources.
@export var light_duration := Vector3(.34,.37,.47)
@export var light_impact := Vector3(.108,.132,.19)
@export_range(0.0, 2.0, .01) var finisher_step := .62
@export_range(1.0, 2.0, .05) var finisher_stagger_scale := 1.25
@export_range(.1, 6.0, .05) var boost_seconds := 1.65
@export_range(1.0, 3.0, .05) var boost_charge_rate := 1.45
@export_range(.35, 1.0, .01) var boost_windup_scale := .73
@export_range(.1, 2.0, .05) var additional_charge_seconds := .55
@export_range(1.0, 2.0, .05) var first_stage_damage_scale := 1.50
@export_range(1.0, 3.0, .05) var maximum_charge_damage_scale := 2.00
@export_range(0.0, .3, .01) var dodge_light_buffer := .19
@export_range(.02, .35, .01) var dodge_heavy_buffer := .19
@export_range(0.0, .18, .01) var perfect_dodge_seconds := .09
@export_range(.02, .35, .01) var quick_tap_seconds := .15
@export_range(.02, .35, .01) var quick_impact := .095
@export_range(.12, .6, .01) var quick_duration := .30
@export_range(.1, 2.0, .05) var quick_damage_scale := .75
