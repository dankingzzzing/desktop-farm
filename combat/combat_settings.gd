extends Resource

@export var sprint_speed: float = 6.8
@export var jump_speed: float = 4.8
@export var acceleration: float = 26.0
@export var player_health: int = 5
@export var patrol_speed: float = 1.2
@export var chase_speed: float = 2.8
@export var notice_distance: float = 6.0
@export var lose_distance: float = 8.5
@export var strike_distance: float = 1.5
@export var windup_time: float = 0.65
@export var recovery_time: float = 0.8
@export var stagger_time: float = 0.25
@export var monster_health: int = 4
@export var monster_damage: int = 1
@export_range(0.0, 3.0) var special_hit_control := 0.0
@export_range(0.0, 20.0) var special_hit_knockback := 0.0
@export_range(0.1, 100.0) var player_knockback_deceleration := 12.0
@export_range(1.0, 180.0) var strike_arc_degrees: float = 100.0

@export_range(1, 8) var dodge_capacity := 2
@export_range(0.05, 20.0) var dodge_recharge := 2.0
@export_range(0.01, 1.0) var shift_hold_threshold := 0.15
@export_range(0.05, 3.0) var combo_reset_time := 0.75
@export_range(0.1, 5.0) var heavy_damage_multiplier := 2.0
@export var light_poise_multipliers := Vector3(1.0, 1.0, 1.0)
@export_range(0.0, 10.0) var heavy_poise_multiplier := 2.0
@export var dodge_time: float = 0.28
@export var dodge_iframes: float = 0.18
@export var dodge_speed: float = 9.0

@export var charge_threshold: float = 0.48
@export var slash_arc_degrees: float = 92.0
@export var light_stagger: float = 1.0
@export var heavy_stagger: float = 2.4
@export var heavy_knockback: float = 3.5

@export var hit_pause: float = 0.035
@export var camera_kick: float = 0.026
@export var effects_volume_db: float = -19.0
@export var movement_bob: float = 0.016
@export var impact_lifetime: float = 0.16

@export var light_duration: float = 0.42
@export var light_impact: float = 0.13
@export var heavy_duration: float = 0.735
@export var heavy_impact: float = 0.273
@export var notice_poll_interval: float = 0.12
@export var navigation_refresh: float = 0.18
@export var stuck_repath_seconds: float = 0.7
