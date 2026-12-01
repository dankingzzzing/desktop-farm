extends Resource

@export var sprint_speed: float = 6.8
@export var jump_speed: float = 4.8
@export var acceleration: float = 26.0
@export var player_health: int = 5
@export var hurt_cooldown: float = 0.45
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
@export_range(1.0, 180.0) var strike_arc_degrees: float = 100.0

@export var max_stamina: float = 100.0
@export var stamina_recovery: float = 24.0
@export var stamina_delay: float = 0.45
@export var guard_arc: float = 110.0
@export var guard_cost_per_damage: float = 14.0
@export var dodge_cost: float = 24.0
@export var dodge_time: float = 0.28
@export var dodge_iframes: float = 0.18
@export var dodge_speed: float = 9.0

@export var light_stamina: float = 8.0
@export var heavy_stamina: float = 23.0
@export var charge_threshold: float = 0.48
@export var slash_arc_degrees: float = 92.0
@export var light_stagger: float = 1.0
@export var heavy_stagger: float = 2.4
@export var heavy_knockback: float = 3.5
@export var monster_stagger_resistance: float = 0.8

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
@export var light_stagger_guard: float = 1.8
@export var heavy_stagger_threshold: float = 1.6
@export var navigation_refresh: float = 0.18
@export var stuck_repath_seconds: float = 0.7
