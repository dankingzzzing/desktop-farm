extends Node3D
## Bounded replay of committed water work. Accepts exact geometry from the
## placed pipe and exact targets from the successful work event. No Farm,
## soil/inventory mutations, timers, particle emitters, or ambient spray.
signal active_changed(active: bool)

const MAX_PLOTS := 3
const MAX_PIPE_POINTS := 128
const MAX_PIPE_LENGTH := 26.
const MAX_REACH := 3.25
const OPEN_LEAD := .13
const PIPE_CROWN := .057
const JET_TRAVEL := .53
const RELEASE_STEP := .112
const RELEASES := 3
const STRAND_COUNT := 10
const SPRAY_DURATION:=.36
const TRAIL_TIME := .172
const SPLASH_TIME := .40
const SPLASH_DROPS := 3
const JET_INK := Color(.37,.55,.56,.52)
const DROPLET_INK := Color(.51,.66,.65,.60)
const PIPE_INK := Color(.48,.76,.77,.72)
const DAMP_INK := Color(.30,.20,.12,.52)

var _pipe_fx: MultiMeshInstance3D
var _jets: MultiMeshInstance3D
var _drops: MultiMeshInstance3D
var _mist: MultiMeshInstance3D
var _damp: MultiMeshInstance3D
var _path: Array[Vector3] = []
var _waypoints: Array[float] = []
var _nozzles: Array[Vector3] = []
var _centers: Array[Vector3] = []
var _arc_heights: Array[float] = []
var _path_length := 0.
var _elapsed := 0.
var _arrive := .0
var _active := false
var _dripping:=false
var _strength:=1.

func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var drop := SphereMesh.new()
	drop.radius = .5
	drop.height = 1.
	drop.radial_segments = 6
	drop.rings = 3
	# Soil contact is a feathered, irregular absorption footprint, not a 3D
	# disc. Explicit UVs span the whole square (cylinder endcap UVs do not).
	var patch_builder:=SurfaceTool.new()
	patch_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for uv:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
		patch_builder.set_uv(uv);patch_builder.set_normal(Vector3.UP)
		patch_builder.add_vertex(Vector3(uv.x-.5,0.,uv.y-.5))
	var patch:=patch_builder.commit()
	_pipe_fx = _pool("PipeFlow",box,4)
	var strand:=CylinderMesh.new()
	strand.top_radius=.5;strand.bottom_radius=.5;strand.height=1.;strand.radial_segments=5;strand.rings=0
	_jets = _pool("JetStrands",strand,MAX_PLOTS*RELEASES*STRAND_COUNT)
	_mist = _pool("Mist",drop,MAX_PLOTS*6)
	_drops = _pool("WaterBeads",drop,MAX_PLOTS*(RELEASES+SPLASH_DROPS))
	_damp = _pool("WetSplash",patch,MAX_PLOTS)
	var earth:=ShaderMaterial.new()
	earth.shader=preload("res://assets/farm_irrigation/soil_absorption.gdshader")
	_damp.material_override=earth
	set_process(false)

## The polyline follows the real pipe to the furthest used mouth on one
## manifold. Each {"nozzle":Vector3,"plot":Vector3} target provides its own
## exact mouth and plot center in world space. Other rows are never inferred.
## Invalid, empty or duplicate requests must not start anything.
func present_water(pipe: Array[Vector3], nozzle_to_plots: Array[Dictionary]) -> bool:
	return _present(pipe,nozzle_to_plots,MAX_PIPE_POINTS,MAX_PIPE_LENGTH)

## A seven-by-five authored grid permits winding routes. Keep the original
## manifold budget for legacy callers; this bounded path is for one real lip.
func present_laid_water(pipe:Array[Vector3],mouth:Vector3,bed:Vector3,drip:bool=false,pressure:float=1.) -> bool:
	if pipe.is_empty() or not pipe[-1].is_equal_approx(mouth):return false
	var one:Array[Dictionary]=[{"nozzle":mouth,"plot":bed}]
	var ok:=_present(pipe,one,1024,128.)
	if ok:
		_dripping=drip;_strength=clampf(pressure,.12,1.)
		for j in _arc_heights.size():_arc_heights[j]*=(.08 if drip else lerpf(.35,1.,_strength))
	return ok

func _present(pipe:Array[Vector3],nozzle_to_plots:Array[Dictionary],point_limit:int,length_limit:float) -> bool:
	if not is_inside_tree() or _pipe_fx==null or pipe.size()<2 or pipe.size()>point_limit 		or nozzle_to_plots.is_empty() or nozzle_to_plots.size()>MAX_PLOTS:return false
	var new_path: Array[Vector3] = []
	var new_waypoints: Array[float] = []
	var length := .0
	for wp: Vector3 in pipe:
		if not wp.is_finite():return false
		var v := to_local(wp)
		if not new_path.is_empty():
			var step := v.distance_to(new_path[-1])
			if step<.002:continue
			length += step
			if length>length_limit:return false
		new_path.append(v)
		new_waypoints.append(length)
	if new_path.size()<2:return false
	var new_nozzles: Array[Vector3] = []
	var new_centers: Array[Vector3] = []
	var heights: Array[float] = []
	for pair: Dictionary in nozzle_to_plots:
		var source: Variant = pair.get("nozzle")
		var bed: Variant = pair.get("plot")
		if not source is Vector3 or not bed is Vector3 or not source.is_finite() or not bed.is_finite():return false
		var nozzle := to_local(source)
		var center := to_local(bed)
		var reach := nozzle.distance_to(center)
		if not _near_feed(nozzle,new_path) or reach<.07 or reach>MAX_REACH:return false
		for previous: Vector3 in new_centers:
			if previous.distance_squared_to(center)<.0004:return false
		new_nozzles.append(nozzle)
		new_centers.append(center)
		heights.append(clampf(.22+Vector2(nozzle.x-center.x,nozzle.z-center.z).length()*.18,.24,1.02))

	_path = new_path
	_waypoints = new_waypoints
	_nozzles = new_nozzles
	_centers = new_centers
	_arc_heights = heights
	_path_length = length
	_elapsed = .0
	_arrive = OPEN_LEAD + clampf(length*.071,.22,.74)
	var bounds := AABB(_path[0],Vector3.ZERO)
	for wp: Vector3 in _path:bounds = bounds.expand(wp)
	for center: Vector3 in _centers:bounds = bounds.expand(center)
	for pool: MultiMeshInstance3D in [_pipe_fx,_jets,_drops,_damp,_mist]:
		pool.custom_aabb = bounds.grow(1.6)
		pool.multimesh.visible_instance_count = 0
	set_process(true)
	if not _active:
		_active = true
		active_changed.emit(true)
	return true

func _near_feed(nozzle: Vector3, line: Array[Vector3]) -> bool:
	# All fitted nozzles ascend from the same manifold approximately .14 m.
	# Verify lateral alignment to the selected feed; the actual jet still
	# starts at the supplied model mouth, never at the nearest pipe point.
	for i in range(1,line.size()):
		var first := line[i-1]
		var step := line[i]-first
		var flat := Vector2(step.x,step.z)
		var near := Vector2(nozzle.x-first.x,nozzle.z-first.z)
		var t := .0
		if flat.length_squared()>.00001:t = clampf(near.dot(flat)/flat.length_squared(),0.,1.)
		elif absf(step.y)>.00001:t = clampf((nozzle.y-first.y)/step.y,0.,1.)
		if near.distance_squared_to(flat*t)<=.08*.08 and absf(nozzle.y-lerpf(first.y,line[i].y,t))<=.22:
			return true
	return false

func cancel() -> void:
	if _pipe_fx!=null:
		for pool: MultiMeshInstance3D in [_pipe_fx,_jets,_drops,_damp,_mist]:pool.multimesh.visible_instance_count = 0
	_path.clear()
	_waypoints.clear()
	_nozzles.clear()
	_centers.clear()
	_arc_heights.clear()
	set_process(false)
	if _active:
		_active = false
		active_changed.emit(false)

func is_playing() -> bool:
	return _active

## Read-only snapshot while this replay is active; cannot authorize more work.
func target_points() -> PackedVector3Array:
	var current := PackedVector3Array()
	for center: Vector3 in _centers:current.append(to_global(center))
	return current

func _process(delta: float) -> void:
	if not _active or not is_finite(delta) or delta<0.:return
	_elapsed += delta
	var spray_age := _elapsed - _arrive
	var hit_age := spray_age - JET_TRAVEL
	if hit_age>= (RELEASES-1)*RELEASE_STEP+SPLASH_TIME+(.0 if _dripping else SPRAY_DURATION):
		cancel()
		return
	_render_carrier()
	_render_spray(spray_age,hit_age)

func _render_carrier() -> void:
	var pool := _pipe_fx.multimesh
	var heads := 0
	if _elapsed>=OPEN_LEAD and _elapsed<_arrive+.106:
		var front := (_elapsed-OPEN_LEAD)/(_arrive-OPEN_LEAD)
		for i in 4:
			var t := front-i*.065
			if t<=0. or t>=1.:continue
			var along := t*_path_length
			var segment := _segment_for(along)
			var end := _sample_segment(along,segment) + Vector3.UP*PIPE_CROWN
			var start := _sample_segment(maxf(_waypoints[segment-1],along-.12),segment) + Vector3.UP*PIPE_CROWN
			_thread(_pipe_fx,heads,start,end,.036,PIPE_INK)
			heads += 1
	pool.visible_instance_count = heads

func _segment_for(distance: float) -> int:
	var lo := 1
	var hi := _waypoints.size()-1
	while lo<hi:
		@warning_ignore("integer_division")
		var mid := (hi+lo)/2
		if _waypoints[mid]<distance:lo=mid+1
		else:hi=mid
	return lo

func _sample_segment(distance: float, i: int) -> Vector3:
	var t := clampf((distance-_waypoints[i-1])/(_waypoints[i]-_waypoints[i-1]),0.,1.)
	return _path[i-1].lerp(_path[i],t)

func _sample_pipe(distance: float) -> Vector3:
	return _sample_segment(distance,_segment_for(distance))

func _jet_path(i: int, t: float) -> Vector3:
	return _nozzles[i].lerp(_centers[i],t) + Vector3.UP*(4.*t*(1.-t)*_arc_heights[i])

func _strand_path(i:int,t:float,release:int)->Vector3:
	var p:=_jet_path(i,t)
	if _dripping or release==0:return p
	var side:=(_centers[i]-_nozzles[i]).cross(Vector3.UP).normalized()
	return p+side*(1. if release==1 else -1.)*.095*_strength*sin(PI*t)

func _render_spray(spray_age: float, hit_age: float) -> void:
	var strands := 0
	var beads := 0
	var patches := 0
	var mist := 0
	if spray_age>=0.:
		for i in _centers.size():
			for release in RELEASES:
				var age := spray_age-float(release)*RELEASE_STEP
				var feed_duration:=TRAIL_TIME if _dripping else SPRAY_DURATION+TRAIL_TIME
				if age<=0. or age>=JET_TRAVEL+feed_duration:continue
				var head := minf(age/JET_TRAVEL,1.)
				var tail := clampf((age-feed_duration)/JET_TRAVEL,0.,1.)
				var lead := _strand_path(i,head,release)
				if age<JET_TRAVEL:
					_point(_drops,beads,lead,Vector3.ONE*(.022 if _dripping else .021)*lerpf(.65,1.,_strength),DROPLET_INK)
					beads += 1
				if _dripping:continue
				# Fine, optically quiet satellite droplets near the spray end, not fog
				# cards or full-screen particles. Only a committed stream owns them.
				for speck in 2:
					var u:=fmod(age*(2.8+speck*.13)+float(release)*.31+speck*.47,1.)
					var t:=lerpf(.47,.91,u)
					if t>head or t<tail:continue
					var side:=(_centers[i]-_nozzles[i]).cross(Vector3.UP).normalized()
					var at:=_strand_path(i,t,release)+side*(.009+.034*u)*(-1. if speck==0 else 1.)-Vector3.UP*.018*u
					_point(_mist,mist,at,Vector3(.011,.016,.011)*lerpf(.7,1.2,u),Color(.64,.74,.72,.46))
					mist+=1
				var start := _strand_path(i,tail,release)
				for segment in STRAND_COUNT:
					var t := lerpf(tail,head,float(segment+1)/STRAND_COUNT)
					var end := _strand_path(i,t,release)
					var ink:=JET_INK
					# Tangential thin filaments; the tip atomizes rather than ending in a white rod.
					ink.a*=lerpf(1.,.44,t)
					_thread(_jets,strands,start,end,(.011 if release==0 else .007)*lerpf(1.,.50,t),ink)
					strands += 1
					start = end
			if hit_age>=0.:
				var ripple_age := hit_age/(SPLASH_TIME+float(RELEASES-1)*RELEASE_STEP+(.0 if _dripping else SPRAY_DURATION))
				var spread := lerpf(.065,.14,smoothstep(0.,.8,ripple_age)) if _dripping else lerpf(.13,.36,smoothstep(0.,.8,ripple_age))
				var center := _centers[i]
				var tint := DAMP_INK
				tint.a *= 1.-smoothstep(.51,1.,ripple_age)
				_point(_damp,patches,center+Vector3.UP*.034,Vector3(spread,.012,spread*.81),tint)
				patches += 1
				# One small fan of droplets per bed, not a field-wide fog.
				for j in (1 if _dripping else SPLASH_DROPS):
					var t := (hit_age-float(j%3)*.021)/(.105 if _dripping else .19)
					if t<0. or t>=1.:continue
					var theta := float(j)*TAU/SPLASH_DROPS
					var outward := Vector3(cos(theta),0.,sin(theta))
					var tip := center + outward*((.013+.035*t) if _dripping else (.035+.10*t))
					tip.y += .037 + sin(PI*t)*(.028 if _dripping else (.068+float(j%2)*.022))
					_point(_drops,beads,tip,Vector3.ONE*lerpf(.024,.009,t),DROPLET_INK)
					beads += 1
	_jets.multimesh.visible_instance_count = strands
	_drops.multimesh.visible_instance_count = beads
	_damp.multimesh.visible_instance_count = patches
	_mist.multimesh.visible_instance_count = mist

func _pool(label: String, mesh: Mesh, capacity: int) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.name = label
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.multimesh = MultiMesh.new()
	n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	n.multimesh.use_colors = true
	n.multimesh.mesh = mesh
	n.multimesh.instance_count = capacity
	n.multimesh.visible_instance_count = 0
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	# Forward+ reads per-instance colors in linear space. Clamp the base
	# reflectance and opacity as well: backlit spray is not an emissive stripe.
	if label in ["WaterBeads","JetStrands","Mist"]:
		paint.albedo_color = Color(.61,.73,.74,.77)
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	n.material_override = paint
	add_child(n)
	return n

func _point(pool: MultiMeshInstance3D, i: int, at: Vector3, size: Vector3, ink: Color) -> void:
	pool.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(size),at))
	pool.multimesh.set_instance_color(i,ink)

func _thread(pool: MultiMeshInstance3D, i: int, start: Vector3, end: Vector3, width: float, ink: Color) -> void:
	var d := end-start
	var length := d.length()
	if length<.0001:
		_point(pool,i,start,Vector3.ONE*.001,Color(0.,0.,0.,0.))
		return
	var up := d/length
	var side := up.cross(Vector3.RIGHT if absf(up.z)>.94 else Vector3.BACK).normalized()
	var frame := Basis(side*width,up*length*(1.13 if pool==_jets else 1.),side.cross(up)*width)
	pool.multimesh.set_instance_transform(i,Transform3D(frame,(start+end)*.5))
	pool.multimesh.set_instance_color(i,ink)
