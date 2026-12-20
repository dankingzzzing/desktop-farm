extends MeshInstance3D
## Survey-only path chalk. The editor owns every quote and transaction; this
## layer does not modify a pipe, open a tap, or start water replay.
const Grid:=preload("res://scripts/farm_pipe_grid.gd")
const Graph:=preload("res://scripts/farm_pipe_network.gd")
const CONNECTED:=Color("79c6b5")
const GAIN:=Color("b4f3c6")
const LOSS:=Color("f5ad85")
const REROUTE:=Color("e4d2ab")
const DRY:=Color("d1ae82")
var _ink:StandardMaterial3D
var _snapshot:Array=[]

func _ready()->void:
	name="PipeRoutePreview"
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ink=StandardMaterial3D.new()
	_ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.vertex_color_use_as_albedo=true
	_ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	_ink.no_depth_test=true
	_ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink.render_priority=1
	set_meta("route_edges",{})
	hide()

static func _edge_key(a:String,b:String)->String:
	return a+">"+b if a<b else b+">"+a

static func _path_edges(path:Array)->Dictionary:
	var edges:Dictionary={}
	for i in range(1,path.size()):
		var a:=str(path[i-1])
		var b:=str(path[i])
		var d:=Graph.position(a)-Graph.position(b)
		if not Grid.contains(Graph.position(a)) or not Grid.contains(Graph.position(b)) or absi(d.x)+absi(d.y)!=1:continue
		edges[_edge_key(a,b)]=true
	return edges

static func _all_edges(paths:Dictionary)->Dictionary:
	var union:Dictionary={}
	for path:Array in paths.values():union.merge(_path_edges(path))
	return union

static func _filtered(result:Dictionary,path:Array,exclude:Dictionary,kind:String)->void:
	for edge:String in _path_edges(path):
		if not exclude.has(edge):result[edge]=kind

## Common upstream edges won't be presented as broken when another outlet
## still uses them. A detour applies to that actual chosen path, not all pipe.
static func edge_roles(report:Dictionary,net:Dictionary,cell:String)->Dictionary:
	if cell.is_empty():return {}
	var before:Dictionary=report.get("paths_before",{})
	var after:Dictionary=report.get("paths_after",{})
	var changed:Dictionary={}
	if report.get("preview",false):
		var unchanged_before:=_all_edges(before)
		var unchanged_after:=_all_edges(after)
		for bed:int in report.get("rerouted",[]):
			var old_path:Array=before.get(bed,[])
			var new_path:Array=after.get(bed,[])
			_filtered(changed,old_path,_path_edges(new_path),"detour_old")
			_filtered(changed,new_path,_path_edges(old_path),"detour_new")
		for bed:int in report.get("lost",[]):_filtered(changed,before.get(bed,[]),unchanged_after,"loss")
		for bed:int in report.get("gained",[]):_filtered(changed,after.get(bed,[]),unchanged_before,"gain")
	if not changed.is_empty():return changed
	# Inspect a chosen live branch even if the current edit isn't legal.
	# Mere connection to the source does not imply valve-open / current flow.
	for path:Array in before.values():
		if cell in path:_filtered(changed,path,{},"connected")
	if not changed.is_empty():return changed
	# A disconnected fixture has no route from water. Show close joins only;
	# never extrapolate a route or draw a path through an unbuilt tile.
	var pipes:Array=net.get("pipes",[])
	if cell in pipes and cell not in net.get("connected",[]):
		var at:=Graph.position(cell)
		for step:Vector2i in Graph.STEPS:
			var corner:=at+step
			var neighbor:="%d:%d"%[corner.x,corner.y]
			if neighbor in pipes and Grid.contains(corner):changed[_edge_key(cell,neighbor)]="dry"
	return changed

# Exact mouths, not a marker at an arbitrary neighbouring canopy. Common
# tiles remain quiet; the source and the projected changed heads stand out.
static func end_roles(report:Dictionary,section:int)->Dictionary:
	var ends:Dictionary={}
	if not report.get("preview",false):return ends
	for change:String in ["lost","rerouted","gained"]:
		var path_set:Dictionary=report.get("paths_before" if change=="lost" else "paths_after",{})
		for bed:int in report.get(change,[]):
			var path:Array=path_set.get(bed,[])
			if path.size()<2 or path[0]!=Graph.SOURCE:continue
			var endpoint:=str(path[-1])
			if Graph.outlet_plot(section,endpoint)==bed:ends[endpoint]=change
	if not ends.is_empty():ends[Graph.SOURCE]="source"
	return ends

func refresh(world:Node3D,section:int,cell:String,report:Dictionary,net:Dictionary)->void:
	if _ink==null:return
	var edges:=edge_roles(report,net,cell)
	var at:=Grid.point(world,section,Grid.SOURCE)
	var ends:=end_roles(report,section) if not cell.is_empty() else {}
	var key:=[section,at,edges,ends]
	if key==_snapshot:return
	_snapshot=key
	set_meta("route_edges",edges.duplicate())
	set_meta("route_endpoints",ends.duplicate())
	if (edges.is_empty() and ends.is_empty()) or not at.is_finite():
		mesh=null
		hide()
		return
	var chalk:=ImmediateMesh.new()
	chalk.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_ink)
	for edge:String in edges:
		var ids:=edge.split(">")
		var a:=to_local(Grid.point(world,section,Graph.position(ids[0])))+Vector3.UP*.114
		var b:=to_local(Grid.point(world,section,Graph.position(ids[1])))+Vector3.UP*.114
		var role:String=edges[edge]
		var color:Color={"connected":CONNECTED,"gain":GAIN,"loss":LOSS,"dry":DRY,"detour_old":LOSS,"detour_new":REROUTE}[role]
		var mid:=a.lerp(b,.5)
		match role:
			"connected":
				_stroke(chalk,a.lerp(b,.14),a.lerp(b,.86),.044,color)
			"gain":
				_stroke(chalk,a.lerp(b,.10),a.lerp(b,.90),.064,color)
				_bar(chalk,mid,b-a,.085,color)
			"loss","dry","detour_old":
				for i in 3:
					_stroke(chalk,a.lerp(b,.13+.25*i),a.lerp(b,.27+.25*i),.063 if role=="loss" else .046,color)
				if role=="loss":
					_bar(chalk,mid+(b-a)*.05,b-a,.087,color)
			"detour_new":
				_stroke(chalk,a.lerp(b,.10),a.lerp(b,.90),.052,color)
				for off in [-.055,.055]:_bar(chalk,mid+(b-a)*float(off),b-a,.071,color)
	for id:String in ends:
		var at_cell:=Graph.position(id)
		var p:=to_local(Grid.point(world,section,at_cell))+Vector3.UP*.12
		_end_marker(chalk,p,ends[id])
	chalk.surface_end()
	mesh=chalk
	show()

func _end_marker(m:ImmediateMesh,p:Vector3,kind:String)->void:
	var tint:Color={"source":CONNECTED,"lost":LOSS,"gained":GAIN,"rerouted":REROUTE}[kind]
	var radius:=.277 if kind=="source" else .228
	var n:=16 if kind=="source" else 4
	var angle:=0. if kind=="source" else PI*.25
	for i in n:
		var a:=Vector2.from_angle(angle+TAU*i/n)*radius
		var b:=Vector2.from_angle(angle+TAU*(i+1)/n)*radius
		_stroke(m,p+Vector3(a.x,0,a.y),p+Vector3(b.x,0,b.y),.048,tint)
	match kind:
		"lost":
			for z:float in [-1.,1.]:_stroke(m,p+Vector3(-.089,0,z*.089),p+Vector3(.089,0,-z*.089),.038,tint)
		"gained":
			for dir:Vector3 in [Vector3.RIGHT,Vector3.BACK]:_stroke(m,p-dir*.104,p+dir*.104,.044,tint)
		"rerouted":
			for z:float in [-.043,.043]:_stroke(m,p+Vector3(-.083,0,z),p+Vector3(.083,0,z),.037,tint)

func _bar(m:ImmediateMesh,p:Vector3,along:Vector3,width:float,tint:Color)->void:
	var across:=along.cross(Vector3.UP).normalized()*width
	_stroke(m,p-across,p+across,.038,tint)

func _stroke(m:ImmediateMesh,a:Vector3,b:Vector3,width:float,tint:Color)->void:
	var side:=(b-a).cross(Vector3.UP).normalized()*width*.5
	for p:Vector3 in [a-side,a+side,b+side,b+side,b-side,a-side]:
		m.surface_set_color(tint)
		m.surface_add_vertex(p)
