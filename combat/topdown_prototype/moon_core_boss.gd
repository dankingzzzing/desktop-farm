extends Node3D

const MAX_HEALTH := 9
const MAX_POISE := 3
const STUN_SECONDS := 0.85

var phase := 0
var poise := float(MAX_POISE)
var broken := false
var transition_pending := false
# One opening per sequence. The middle charge turns back in the second phase.
const PATTERNS := [[false,true,false],[true,false,true],[true,false,true]]
var sequence := 0
var returning := false
var counter_pending := false

func strike(health: int, damage: int, poise_damage: float) -> int:
	var amount := damage + 1 if broken and damage > 0 else damage
	var remaining := maxi((2 - phase) * 3, health - amount)
	if remaining == 0:
		return 0
	var next := 2 if remaining <= 3 else (1 if remaining <= 6 else 0)
	if next != phase:
		phase = next
		sequence = 0
		transition_pending = true
	if not broken:
		poise = maxf(0.0, poise - maxf(0.0, poise_damage))
		broken = poise == 0.0
	return remaining

func restore_poise() -> void:
	poise = float(MAX_POISE)
	broken = false

func next_is_pulse(_attack_index: int) -> bool:
	transition_pending = false
	if returning:
		return false
	var pulse: bool = PATTERNS[phase][sequence % 3]
	sequence += 1
	return pulse

func windup(pulse: bool) -> float:
	return [1.18, 1.10, .96][phase] if pulse else [1.05, .99, .87][phase]

func pulse_radius() -> float:
	return [2.45, 2.7, 2.95][phase]

func phase_label() -> String:
	return "破韧" if broken else ["冲撞","震波","残月震荡"][phase]
