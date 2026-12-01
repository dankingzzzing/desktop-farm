extends Resource

@export var weapon_name := "训练剑"
@export_range(1, 100) var damage: int = 1
@export_range(0.5, 5.0) var reach: float = 2.35
@export_range(0.0, 1000.0) var poise_damage := 1.0
@export_range(1.0, 180.0) var swing_arc := 92.0
@export_range(0.4, 3.0) var swing_speed: float = 1.0
@export_range(0.0, 10.0) var light_stagger: float = 1.0
@export_range(0.0, 10.0) var heavy_stagger: float = 2.4

func is_valid_profile() -> bool:
	return damage in range(1, 101) and reach >= 0.5 and reach <= 5.0 \
		and is_finite(poise_damage) and poise_damage >= 0.0 and poise_damage <= 1000.0 \
		and swing_arc >= 1.0 and swing_arc <= 180.0 \
		and swing_speed >= 0.4 and swing_speed <= 3.0 \
		and light_stagger >= 0.0 and light_stagger <= 10.0 \
		and heavy_stagger >= 0.0 and heavy_stagger <= 10.0
