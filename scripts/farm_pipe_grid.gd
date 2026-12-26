extends Node3D
## Authoring coordinates for player-laid irrigation. Rendering, hit testing,
## earthwork and watering share the same grid, terrain and field displacement.
const Layout := preload("res://scripts/ranch_layout.gd")
const FieldRoutes := preload("res://scripts/farm_field_routes.gd")
const SoilArt := preload("res://scripts/farm_soil_art.gd")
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
	return FieldRoutes.lane_z(Layout,section)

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

# The source cell retains its identity and canonical world transform. The
# pump occupies the unused north end of the second picking gap rather than
# either central circulation corridor. Its discharge returns underground.
static func pump_position(section:int)->Vector2:
	var first:=section*Layout.PLOTS_PER_FIELD
	var corner:=Layout.plot_center(first)
	var far:=Layout.plot_center(first+2)
	var rect:=Layout.field_rect(section)
	return Vector2(far.x-1.86,maxf(corner.y-.91,rect.position.y+.40))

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
	var scale:=Layout.plot_scale(first)
	var bed:=maxf(0.,SoilArt.surface_height(dx/scale.x,dz/scale.y)-.006)
	var half_lane:=FieldRoutes.PIPE_CROSSING_WIDTH*.5
	var cross_z:=1.-smoothstep(half_lane,half_lane+.24,absf(p.y-_lane(section)))
	var gap:=INF
	for x:float in FieldRoutes.column_crossings(Layout,section):gap=minf(gap,absf(p.x-x))
	var cross_x:=1.-smoothstep(half_lane,half_lane+.24,gap)
	var source_exempt:=smoothstep(.18,.46,p.distance_to(Vector2(far_x+END_MARGIN,_lane(section))))
	# A buried perimeter main joins surface laterals at each shoulder. The stem
	# at the service valve stays exposed; the connected teeth approach from below.
	var axial:=1.-smoothstep(.13,.58,absf(p.x-(far_x+END_MARGIN)))
	var buried:=.235*axial*smoothstep(.12,.58,absf(p.y-_lane(section)))
	return LIFT+bed-.132*maxf(cross_x,cross_z)*source_exempt-buried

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
var _last_tool:=""
var _last_anchor:=Vector3.INF

func clear_preview() -> void:
	if is_instance_valid(_ghost):_ghost.visible=false
	_last_cells.clear()
	_last_anchor=Vector3.INF

func set_preview(world:Node3D,section:int,cells:Array,valid:bool=true,tool:String="pipe") -> void:
	if not is_inside_tree() or cells.is_empty() or not _section_ok(section):
		clear_preview()
		return
	var anchor:=point(world,section,SOURCE)
	if not anchor.is_finite():
		clear_preview()
		return
	if cells==_last_cells and section==_last_section and valid==_last_valid and anchor==_last_anchor and tool==_last_tool:return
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
	_last_tool=tool
	_ghost.set_meta("proposal_tool",tool)
	_ghost.set_meta("proposal_legal",valid)
	_last_anchor=anchor
	_material.albedo_color=(Color("ffe0a6") if tool=="remove" else Color("bbf2d5") if tool=="nozzle" else Color("8bf4cf")) if valid else Color("ff9e69")
	var verts:=PackedVector3Array()
	var previous:=Vector3.INF
	for c:Variant in cells:
		if not c is Vector2i or not contains(c):
			previous=Vector3.INF
			continue
		var p:=_ghost.to_local(point(world,section,c)+Vector3.UP*.205)
		if not valid:
			_denied_profile(verts,p)
		elif tool=="nozzle":
			_head_profile(verts,p)
		elif tool=="branch":
			_branch_profile(verts,p)
		elif tool=="remove":
			_removal_profile(verts,p)
		else:
			_coupling_profile(verts,p)
			if previous.is_finite():_stroke(verts,previous,p,.028)
		previous=p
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

## Snap previews use different silhouettes before any colour is read. The
## empty collar is a pipe, the raised hexagon with a short mouth is a nozzle,
## and interrupted brackets enclose the crossed segment to remove.
static func _coupling_profile(verts:PackedVector3Array,p:Vector3)->void:
	_rim(verts,p,.173,.021,12)
	for sign_z:float in [-1.,1.]:
		var seam:=Vector3(0,0,sign_z*.151)
		_stroke(verts,p+seam-Vector3.RIGHT*.062,p+seam+Vector3.RIGHT*.062,.023)

static func _head_profile(verts:PackedVector3Array,p:Vector3)->void:
	_rim(verts,p,.189,.024,4,PI*.25)
	var head:=p+Vector3.UP*.125
	_rim(verts,head,.099,.028,6)
	# A solid port plate/short spigot; not an animated spray cone.
	for i in 6:
		var a:=Vector2.from_angle(TAU*i/6.)*.098
		var b:=Vector2.from_angle(TAU*(i+1)/6.)*.098
		verts.append_array(PackedVector3Array([head,head+Vector3(a.x,0,a.y),head+Vector3(b.x,0,b.y)]))
	_stroke(verts,head+Vector3.RIGHT*.059,head+Vector3.RIGHT*.223,.042)

static func _branch_profile(verts:PackedVector3Array,p:Vector3)->void:
	# Four clear port marks around a square valve body, distinct from an
	# empty circular coupling or the raised outlet head.
	_rim(verts,p,.125,.022,4,PI*.25)
	for i in 4:
		var dir:=Vector2.from_angle(PI*i*.5)
		_stroke(verts,p+Vector3(dir.x,0.,dir.y)*.105,p+Vector3(dir.x,0.,dir.y)*.190,.029)

static func _removal_profile(verts:PackedVector3Array,p:Vector3)->void:
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			var at:=p+Vector3(.189*x,0,.189*z)
			_stroke(verts,at,at+Vector3(-.082*x,0,0),.025)
			_stroke(verts,at,at+Vector3(0,0,-.082*z),.025)
	_cross(verts,p,.116,.029)

static func _denied_profile(verts:PackedVector3Array,p:Vector3)->void:
	# An error differs from the legal remove tool: four short curved arcs
	# instead of right angle corners. It never reports affected routes.
	for i in 4:
		var a:=Vector2.from_angle(TAU*i/4.+.14)*.187
		var o:=Vector2.from_angle(TAU*i/4.+.41)*.187
		var b:=Vector2.from_angle(TAU*i/4.+.68)*.187
		_stroke(verts,p+Vector3(a.x,0,a.y),p+Vector3(o.x,0,o.y),.022)
		_stroke(verts,p+Vector3(o.x,0,o.y),p+Vector3(b.x,0,b.y),.022)
	_cross(verts,p,.13,.024)

static func _cross(verts:PackedVector3Array,p:Vector3,r:float,w:float)->void:
	for z:float in [-1.,1.]:_stroke(verts,p+Vector3(-r,0,z*r),p+Vector3(r,0,-z*r),w)

static func _rim(verts:PackedVector3Array,p:Vector3,r:float,w:float,sides:int,shift:=0.)->void:
	for i in sides:
		var a:=Vector2.from_angle(shift+TAU*i/sides)*r
		var b:=Vector2.from_angle(shift+TAU*(i+1)/sides)*r
		_stroke(verts,p+Vector3(a.x,0,a.y),p+Vector3(b.x,0,b.y),w)

static func _stroke(verts:PackedVector3Array,a:Vector3,b:Vector3,half_width:float) -> void:
	var crossbar:=(b-a).cross(Vector3.UP).normalized()*half_width
	if crossbar.length_squared()<.0000001:return
	verts.append_array(PackedVector3Array([a-crossbar,b-crossbar,a+crossbar,a+crossbar,b-crossbar,b+crossbar]))
