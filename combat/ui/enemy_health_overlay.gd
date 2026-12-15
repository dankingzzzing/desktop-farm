extends Control

const Bar = preload("res://combat/ui/enemy_health_bar.gd")
const FADE_SECONDS := .33
@export var linger_seconds := 2.0

const DEFEAT_SECONDS := .62
const EMPTY_FADE := .18
var animate_defeat := false

class Entry:
	var enemy: Node3D
	var bar: Bar
	var height := 1.8
	var remaining := 0.0
	var previous := 0
	var lift := 0.0
	var last_fraction := 0.0

var entries: Dictionary[Node3D, Entry] = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func attach(enemy: Node3D) -> Bar:
	var entry := Entry.new()
	entry.enemy = enemy
	entry.previous = enemy.health
	entry.height = model_apex(enemy)
	entry.bar = Bar.new()
	entry.bar.hide()
	add_child(entry.bar)
	entry.bar.set_fraction(float(enemy.health)/maxi(1,enemy.settings.monster_health),true)
	entries[enemy] = entry
	enemy.visual.health_changed.connect(on_health.bind(entry))
	enemy.tree_exiting.connect(func():
		entries.erase(enemy)
		if is_instance_valid(entry.bar):
			entry.bar.queue_free())
	return entry.bar

func model_apex(enemy: Node3D) -> float:
	var inverse := enemy.global_transform.affine_inverse()
	var top := -INF
	for mesh: MeshInstance3D in enemy.visual.model_mount.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh and mesh.is_visible_in_tree():
			var box: AABB = inverse * mesh.global_transform * mesh.get_aabb()
			top = maxf(top,box.end.y)
	if not is_finite(top) or top < .1:
		var body := enemy.get_node("CollisionShape3D") as CollisionShape3D
		top = body.position.y + (body.shape as CapsuleShape3D).height*.5
	# Cache the rest-pose height so attack animations and yaw cannot bounce the bar.
	return top + .22

func on_health(current: int, maximum: int, entry: Entry) -> void:
	var lost := current < entry.previous
	var restored := current > entry.previous
	if current == 0 and lost and animate_defeat:
		entry.last_fraction = entry.bar.shown if entry.bar.visible else float(entry.previous)/maxi(1,maximum)
		entry.remaining = DEFEAT_SECONDS
		entry.previous = 0
		entry.bar.set_fraction(0.0)
		return
	entry.previous = current
	entry.bar.set_fraction(float(current)/maxi(1,maximum),restored)
	if current==0 or current==maximum:
		entry.remaining = 0
		entry.bar.hide()
	elif lost:
		entry.remaining = linger_seconds+FADE_SECONDS

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var visible_rect := get_viewport_rect().grow(-8)
	var placed: Array[Rect2] = []
	var order: Array[Entry] = []
	var projected: Dictionary[Entry, Vector2] = {}
	for entry: Entry in entries.values():
		entry.remaining = maxf(0,entry.remaining-delta)
		if entry.remaining<=0:
			entry.bar.hide()
			continue
		var anchor := entry.enemy.global_position+Vector3.UP*entry.height
		if camera.is_position_behind(anchor):
			entry.bar.hide()
			continue
		var pixel := camera.unproject_position(anchor)
		if not visible_rect.has_point(pixel):
			entry.bar.hide()
			continue
		var depth := camera.global_position.distance_to(anchor)
		var scale_factor := clampf(15.0/maxf(1,camera.size),.78,1.14) if camera.projection==Camera3D.PROJECTION_ORTHOGONAL else clampf(6.0/maxf(1,depth),.70,1.17)
		entry.bar.size = Vector2(76,12)*scale_factor
		projected[entry] = pixel
		order.append(entry)
	order.sort_custom(func(a: Entry,b: Entry): return projected[a].y > projected[b].y)
	for entry in order:
		var pixel: Vector2 = projected[entry]
		var box := Rect2(pixel-Vector2(entry.bar.size.x*.5,entry.bar.size.y),entry.bar.size)
		box.position.x = clampf(box.position.x,visible_rect.position.x,visible_rect.end.x-box.size.x)
		var lift := move_toward(entry.lift,0,110.0*delta)
		for _attempt in placed.size():
			var next_lift := lift
			var candidate := box
			candidate.position.y -= lift
			for occupied in placed:
				if candidate.grow(3).intersects(occupied):
					next_lift = maxf(next_lift,box.end.y-occupied.position.y+4)
			if next_lift <= lift:
				break
			lift = next_lift
		entry.lift = lift
		box.position.y -= entry.lift
		entry.bar.position = box.position
		entry.bar.modulate.a = minf(1,entry.remaining/(EMPTY_FADE if entry.previous == 0 else FADE_SECONDS))
		entry.bar.visible = box.position.y >= visible_rect.position.y
		if entry.previous == 0:
			# Let the loss trail catch up before fading the empty track.
			var elapsed := DEFEAT_SECONDS - entry.remaining
			var bar := entry.bar
			bar.shown = entry.last_fraction * (1.0 - smoothstep(.06,.32,elapsed))
			bar.trail = entry.last_fraction * (1.0 - smoothstep(.15,.40,elapsed))
			bar.tint = bar.color_at(bar.shown)
			bar.flash = maxf(0.0,1.0-elapsed*6.0)
			bar.queue_redraw()
		else:
			entry.bar.advance(delta)
		if entry.bar.visible:
			placed.append(box)



