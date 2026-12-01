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
