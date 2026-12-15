extends "res://scripts/moon_route_site.gd"

@export var follow_bounds := Rect2(-5,-5,10,10)

var terrain_height: Callable
var visible_ground_bounds := Rect2()
var view_floor_y := 0.0
var _last_view_size := Vector2.ZERO
var _ground_offsets := Rect2()
var _base_view_zoom := 0.0

func ground_height_at(point: Vector2) -> float:
	return terrain_height.call(point.y) if terrain_height.is_valid() else 0.0

func frame(delta: float, focus: Vector2, _duel: bool) -> void:
	var follow := focus.clamp(follow_bounds.position, follow_bounds.end)
	if visible_ground_bounds.has_area():
		var view_size := get_viewport().get_visible_rect().size
		if view_size != _last_view_size and view_size.x > 0 and view_size.y > 0:
			_last_view_size = view_size
			if _base_view_zoom == 0.0:
				_base_view_zoom = camera.size
			camera.size = _base_view_zoom
			_ground_offsets = ground_view_offsets(view_size)
		var center_min := visible_ground_bounds.position - _ground_offsets.position
		var center_max := visible_ground_bounds.end - _ground_offsets.end
		# Fit the orthographic footprint if an unusually wide or tall window needs it.
		if center_min.x > center_max.x or center_min.y > center_max.y:
			var fit := visible_ground_bounds.size / _ground_offsets.size
			camera.size *= minf(fit.x,fit.y) * .999
			_ground_offsets = ground_view_offsets(view_size)
			center_min = visible_ground_bounds.position - _ground_offsets.position
			center_max = visible_ground_bounds.end - _ground_offsets.end
		follow = focus.clamp(center_min,center_max)
		_camera_focus = _camera_focus.clamp(center_min,center_max)
	_camera_focus = _camera_focus.lerp(follow, 1.0 - exp(-delta * 5.7))
	camera.look_at_from_position(at(_camera_focus) + _camera_offset, at(_camera_focus, 0.25))

func ground_view_offsets(view_size: Vector2) -> Rect2:
	var footprint := Rect2()
	for corner: Vector2 in [Vector2.ZERO,Vector2(view_size.x,0),view_size,Vector2(0,view_size.y)]:
		var ray := camera.project_ray_normal(corner)
		var origin := camera.project_ray_origin(corner)
		var point := origin + ray * ((view_floor_y-origin.y)/ray.y)
		var offset := Vector2(point.x,point.z)-_camera_focus
		if corner == Vector2.ZERO:
			footprint.position = offset
		else:
			footprint = footprint.expand(offset)
	return footprint

