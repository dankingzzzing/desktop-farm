extends Node3D
## Authoring coordinates for player-laid irrigation. Rendering, hit testing,
## earthwork and watering share the same grid, terrain and field displacement.
const Layout := preload("res://scripts/ranch_layout.gd")
const SIZE := Vector2i(7,5)
const SOURCE := Vector2i(6,2)
const MISS := Vector2i(-1,-1)
const PAD_OFFSET := .64
const END_MARGIN := 1.16
const SAMPLE_SPAN := .15
const LIFT := .058
const NOZZLE_LIFT := .22

static func contains(cell:Vector2i) -> bool:
	return cell.x>=0 and cell.x<SIZE.x and cell.y>=0 and cell.y<SIZE.y

static func _section_ok(section:int) -> bool:
	return section>=0 and section<Layout.FIELD_SECTIONS.size()

static func _lane(section:int) -> float:
	if section<2:return Layout.FARM_LANES[section*2][0].y
	return float(Layout.FIELD_SECTIONS[section].gate_z)

static func _xz(section:int,c:Vector2i) -> Vector2:
	var first:=section*Layout.PLOTS_PER_FIELD
	var a:=Layout.plot_center(first)
	var b:=Layout.plot_center(first+2)
	var z1:=Layout.plot_center(first+3).y
	var x:=lerpf(a.x,b.x,(c.x-1)*.25)
	if c.x==0:x=a.x-END_MARGIN
	elif c.x==6:x=b.x+END_MARGIN
	var z:=a.y-PAD_OFFSET
	match c.y:
		1:z=a.y
		2:z=_lane(section)
		3:z=z1
		4:z=z1+PAD_OFFSET
	return Vector2(x,z)

static func _shift(world:Node3D,section:int) -> Vector3:
	return world.buildings.displacement(Layout.field_building(section))

static func _ground(world:Node3D,at:Vector2,shift:Vector3,lift:float=0.) -> Vector3:
	return world.to_global(Vector3(at.x,float(world.height_at(at.x,at.y))+lift,at.y)+shift)

static func point(world:Node3D,section:int,cell:Vector2i) -> Vector3:
	if not is_instance_valid(world) or not _section_ok(section) or not contains(cell):return Vector3.INF
	return _ground(world,_xz(section,cell),_shift(world,section))

# Bedding chamfers blend the pipe above the raised earth on the nozzle apron.
# On a footpath the rounded crown is flush; the source at the east end stays
# accessible. This is visual geometry only and never adds a movement collider.
static func _rail_lift(section:int,p:Vector2) -> float:
	var first:=section*Layout.PLOTS_PER_FIELD
	var a:=Layout.plot_center(first)
	var far_x:=Layout.plot_center(first+2).x
	var b_z:=Layout.plot_center(first+3).y
	var column_pitch:=(far_x-a.x)*.5
	var dx:=absf(p.x-clampf(a.x+roundf((p.x-a.x)/column_pitch)*column_pitch,a.x,far_x))
	var dz:=minf(absf(p.y-a.y),absf(p.y-b_z))
	var bed:float=(1.-smoothstep(.73,.96,dx))*(1.-smoothstep(.71,.94,dz))
	var cross_z:=1.-smoothstep(.18,.43,absf(p.y-_lane(section)))
	var cross_x:=0.
	if section<2:
		var gap:=minf(absf(p.x-Layout.FARM_LANES[3][0].x),absf(p.x-Layout.FARM_LANES[4][0].x))
		cross_x=1.-smoothstep(.15,.35,gap)
	var source_exempt:=smoothstep(.18,.46,p.distance_to(Vector2(far_x+END_MARGIN,_lane(section))))
	return LIFT+.113*bed-.074*maxf(cross_x,cross_z)*source_exempt

static func rail(world:Node3D,section:int,cell:Vector2i) -> Vector3:
	if not is_instance_valid(world) or not _section_ok(section) or not contains(cell):return Vector3.INF
	var p:=_xz(section,cell)
	return _ground(world,p,_shift(world,section),_rail_lift(section,p))

static func nozzle(world:Node3D,section:int,cell:Vector2i) -> Vector3:
	if not is_instance_valid(world) or not _section_ok(section) or not contains(cell):return Vector3.INF
	return _ground(world,_xz(section,cell),_shift(world,section),NOZZLE_LIFT)

static func edge(world:Node3D,section:int,a:Vector2i,b:Vector2i) -> PackedVector3Array:
	var result:=PackedVector3Array()
	if not is_instance_valid(world) or not _section_ok(section) or not contains(a) or not contains(b):return result
	if absi(a.x-b.x)+absi(a.y-b.y)!=1:return result
	# Canonical order is important: branches traversed backwards by the flow
	# replay use the exact same float vertices (not separately rounded lerps).
	var reverse:=b.x<a.x or b.y<a.y
	var start:=_xz(section,b if reverse else a)
	var finish:=_xz(section,a if reverse else b)
	var shift:=_shift(world,section)
	var steps:=ceili(start.distance_to(finish)/SAMPLE_SPAN)
	for i in range(steps+1):
		var p:=finish if i==steps else start.lerp(finish,float(i)/steps)
		result.append(_ground(world,p,shift,_rail_lift(section,p)))
	if reverse:result.reverse()
	return result

# Intersect the camera ray with the selected field's bounded height field,
# not a flat y=0 plane or a magic pixel radius. Works after moving the field,
# and with an independent orthographic build camera or normal perspective.
static func pick(world:Node3D,section:int,screen:Vector2) -> Vector2i:
	if not is_instance_valid(world) or not world.is_inside_tree() or not _section_ok(section) or not screen.is_finite():return MISS
	var viewport:=world.get_viewport()
	if not viewport.get_visible_rect().has_point(screen):return MISS
	var camera:=viewport.get_camera_3d()
	if not is_instance_valid(camera):return MISS
	var shift:=_shift(world,section)
	var origin:=world.to_local(camera.project_ray_origin(screen))-shift
	var dir:Vector3=world.global_transform.basis.inverse()*camera.project_ray_normal(screen)
	# Only downward views can hit the soil from the playable side.
	if dir.y>=-.00001:return MISS
	var low:=_xz(section,Vector2i.ZERO)-Vector2(.53,.30)
	var high:=_xz(section,SIZE-Vector2i.ONE)+Vector2(.53,.30)
	var near_t:=0.
	var far_t:float=camera.far
	for axis in 2:
		var from:=origin.x if axis==0 else origin.z
		var step:=dir.x if axis==0 else dir.z
		if absf(step)<.000001:
			if from<low[axis] or from>high[axis]:return MISS
			continue
		var t0:float=(low[axis]-from)/step
		var t1:float=(high[axis]-from)/step
		near_t=maxf(near_t,minf(t0,t1))
		far_t=minf(far_t,maxf(t0,t1))
	if near_t>far_t:return MISS
	var p:=origin+dir*near_t
	if p.y<float(world.height_at(p.x,p.z))-.002:return MISS
	# Tighten the distance interval analytically first for near-vertical rays.
	var plane_t:float=(float(world.height_at(p.x,p.z))-origin.y)/dir.y
	var span:=minf(2./absf(dir.y),far_t-near_t)
	var left:=maxf(near_t,plane_t-span)
	var right:=minf(far_t,plane_t+span)
	if left>right:return MISS
	p=origin+dir*left
	if p.y<float(world.height_at(p.x,p.z))-.002:left=near_t
	p=origin+dir*right
	if p.y>float(world.height_at(p.x,p.z))+.002:
		right=far_t
		p=origin+dir*right
		if p.y>float(world.height_at(p.x,p.z))+.002:return MISS
	for i in 12:
		var middle:float=(left+right)*.5
		p=origin+dir*middle
		if p.y>float(world.height_at(p.x,p.z)):left=middle
		else:right=middle
	p=origin+dir*((left+right)*.5)
	var picked:=Vector2i.ZERO
	var best:=Vector2(INF,INF)
	for x in SIZE.x:
		var gap:=absf(_xz(section,Vector2i(x,0)).x-p.x)
		if gap<best.x:
			best.x=gap
			picked.x=x
	for y in SIZE.y:
		var gap:=absf(_xz(section,Vector2i(0,y)).y-p.z)
		if gap<best.y:
			best.y=gap
			picked.y=y
	return picked

# A single draw call for the proposal, separate from the real tubes. Readable
# without color: open rings on a legal route; a crossed end for a rejected one.
var _ghost:MeshInstance3D
var _material:StandardMaterial3D
var _last_cells:Array=[]
var _last_section:=-1
var _last_valid:=false
var _last_anchor:=Vector3.INF

func clear_preview() -> void:
	if is_instance_valid(_ghost):_ghost.visible=false
	_last_cells.clear()
	_last_anchor=Vector3.INF

func set_preview(world:Node3D,section:int,cells:Array,valid:bool=true) -> void:
	if not is_inside_tree() or cells.is_empty() or not _section_ok(section):
		clear_preview()
		return
	var anchor:=point(world,section,SOURCE)
	if not anchor.is_finite():
		clear_preview()
		return
	if cells==_last_cells and section==_last_section and valid==_last_valid and anchor==_last_anchor:return
	if not is_instance_valid(_ghost):
		_ghost=MeshInstance3D.new()
		_ghost.name="PipeConstructionGhost"
		_ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_material=StandardMaterial3D.new()
		_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.cull_mode=BaseMaterial3D.CULL_DISABLED
		# Show the selected cell even over a full-grown canopy and the survey ink.
		_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.no_depth_test=true
		_material.render_priority=3
		add_child(_ghost)
	_last_cells=cells.duplicate()
	_last_section=section
	_last_valid=valid
	_last_anchor=anchor
	_material.albedo_color=Color("8bf4cf") if valid else Color("ff9e69")
	var verts:=PackedVector3Array()
	var previous:=Vector3.INF
	for c:Variant in cells:
		if not c is Vector2i or not contains(c):
			previous=Vector3.INF
			continue
		var p:=_ghost.to_local(point(world,section,c)+Vector3.UP*.205)
		var r:=.17
		for segment in 16:
			var a:=Vector2.from_angle(TAU*segment/16.)*r
			var b:=Vector2.from_angle(TAU*(segment+1)/16.)*r
			_stroke(verts,p+Vector3(a.x,0,a.y),p+Vector3(b.x,0,b.y),.021)
		if previous.is_finite():_stroke(verts,previous,p,.024)
		previous=p
	if not valid and previous.is_finite():
		for dz:float in [-.12,.12]:_stroke(verts,previous+Vector3(-.12,.002,dz),previous+Vector3(.12,.002,-dz),.025)
	if verts.is_empty():
		clear_preview()
		return
	var data: Array=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	_ghost.mesh=mesh
	_ghost.material_override=_material
	_ghost.visible=true

static func _stroke(verts:PackedVector3Array,a:Vector3,b:Vector3,half_width:float) -> void:
	var crossbar:=(b-a).cross(Vector3.UP).normalized()*half_width
	if crossbar.length_squared()<.0000001:return
	verts.append_array(PackedVector3Array([a-crossbar,b-crossbar,a+crossbar,a+crossbar,b-crossbar,b+crossbar]))
