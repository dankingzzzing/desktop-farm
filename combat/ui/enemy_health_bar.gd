extends Control

const MINT := Color("#9aca9e")
const HONEY := Color("#e5bd76")
const CORAL := Color("#de8d7e")
const LOSS := Color("#f1d5ac")

var target := 1.0
var shown := 1.0
var trail := 1.0
var flash := 0.0
var trail_delay := 0.0
var fixed_tint := Color.TRANSPARENT
var tint := MINT
var track := StyleBoxFlat.new()
var trailing := StyleBoxFlat.new()
var fill := StyleBoxFlat.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.bg_color = Color("#44504e")
	track.border_color = Color("#65736d")
	track.set_border_width_all(1)
	track.shadow_color = Color("#24323166")
	track.shadow_size = 2
	track.shadow_offset = Vector2(0,1)
	track.set_corner_radius_all(5)
	trailing.bg_color = LOSS
	trailing.set_corner_radius_all(3)
	fill.set_corner_radius_all(3)
	resized.connect(queue_redraw)

func set_fraction(value: float, snap := false) -> void:
	value = clampf(value,0,1)
	if value < target and not snap:
		trail_delay = .17
		flash = 1.0
	target = value
	if snap:
		shown = value
		trail = value
		tint = color_at(value)
		queue_redraw()

func advance(delta: float) -> void:
	shown = lerpf(shown,target,1.0-exp(-delta*16))
	trail_delay = maxf(0,trail_delay-delta)
	if shown > trail:
		trail = shown
	elif trail_delay <= 0:
		trail = lerpf(trail,target,1.0-exp(-delta*6))
	tint = tint.lerp(color_at(shown),1.0-exp(-delta*12))
	flash = move_toward(flash,0,delta*6)
	queue_redraw()

func color_at(fraction: float) -> Color:
	if fixed_tint.a > 0:
		return fixed_tint
	if fraction < .45:
		return CORAL.lerp(HONEY,smoothstep(.27,.33,fraction))
	return HONEY.lerp(MINT,smoothstep(.57,.63,fraction))

func _draw() -> void:
	draw_style_box(track,Rect2(Vector2.ZERO,size))
	var inside := Rect2(Vector2(2,2),size-Vector2(4,4))
	if trail > .001:
		draw_style_box(trailing,Rect2(inside.position,Vector2(inside.size.x*trail,inside.size.y)))
	if shown > .001:
		fill.bg_color = tint.lightened(flash*.12)
		draw_style_box(fill,Rect2(inside.position,Vector2(inside.size.x*shown,inside.size.y)))
