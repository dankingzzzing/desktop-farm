extends "res://scripts/farm_irrigation_pipes.gd"
## Built from a durable player-authored graph, not an automatic manifold.
## Cell and edge positions come only from the shared picking/terrain grid.
const Grid := preload("res://scripts/farm_pipe_grid.gd")
const Network := preload("res://scripts/farm_pipe_network.gd")
const DIRS := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const DEAD := Color("948272")
const BEND := .105
const R := .040

const PumpArt=preload("res://scripts/field_pump_art.gd")
const ServiceRoute=preload("res://scripts/field_service_route.gd")
const JunctionCover=preload("res://scripts/field_junction_cover.gd")
var station:Node3D
var _drip:Dictionary={}
var _drip_sites:Dictionary={}
var _drip_hardware:Node3D
var _service_route:Array[Vector3]=[]
var _rails:Dictionary={}
var _tips:Dictionary={}
var _edges:Dictionary={}
var _links:Dictionary={}
var _bends:Dictionary={}

static func _xy(key:String) -> Vector2i:
	return Network.position(key)

static func _id(cell:Vector2i) -> String:
	return "%d:%d"%[cell.x,cell.y]

func assemble(world:Node3D,section:int,state:Dictionary) -> void:
	var source:=str(state.source)
	var pieces:Array=[source]
	for key:String in state.pipes:
		if key!=source:pieces.append(key)
	# The ordered topology is authoritative; a nozzle cannot create a ghost
	# pipe even if a malformed raw record is handed to this display.
	for key:String in pieces:
		var cell:=_xy(key)
		_rails[key]=to_local(Grid.rail(world,section,cell))
		_links[key]=[]
		if key in state.nozzles:_tips[key]=to_local(Grid.nozzle(world,section,cell))
	for key:String in pieces:
		var cell:=_xy(key)
		var dirs:Array=[]
		for dir:Vector2i in DIRS:
			var other:=_id(cell+dir)
			if _rails.has(other):
				_links[key].append(other)
				dirs.append(dir)
		if dirs.size()==2 and dirs[0]!=-dirs[1] and key!=source and not _tips.has(key):_bends[key]=true
	var kit:=Craft.new()
	var supply:Dictionary=state.get("supply",{})
	var inspected_junctions:Dictionary={}
	for key:String in pieces:
		var at:Vector3=_rails[key]
		var fed:bool=key==source or key in state.connected
		var mat_id:="VerdigrisTube" if fed else "DryTube"
		var color:=PIPE if fed else DEAD
		var neighbors:Array=_links[key]
		# Each edge is built and sampled once, and reused in either direction.
		for other:String in neighbors:
			if _edges.has(other+">"+key):continue
			var line:=PackedVector3Array()
			for wp:Vector3 in Grid.edge(world,section,_xy(key),_xy(other)):line.append(to_local(wp))
			if line.size()<2:continue
			if _bends.has(key):line=_trim(line,BEND)
			if _bends.has(other):
				line.reverse();line=_trim(line,BEND);line.reverse()
			_edges[key+">"+other]=line
			var back:=line.duplicate()
			back.reverse()
			_edges[other+">"+key]=back
			var through:bool=fed and (other==source or other in state.connected)
			_draw_tube(kit,line,"VerdigrisTube" if through else "DryTube",PIPE if through else DEAD)
		if supply.get("gates",{}).has(key):
			var d:Vector3=[Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD][int(supply.gates[key])]
			var hub:=Vector3(at.x,maxf(at.y,to_local(Grid.point(world,section,_xy(key))).y)+.083,at.z)
			kit.rod(at,hub,.035,"ValveStem",DARK)
			kit.rod(hub-d*.084,hub+d*.07,.035,"DirectionHandle",CLAY)
			kit.rod(hub+d*.033,hub+d*.138,.063,"DirectionArrow",BRASS,.004,8)
		if _tips.has(key):
			var tip:Vector3=_tips[key]
			_build_nozzle(kit,at,tip,section,int(_xy(key).y)*7+int(_xy(key).x))
			kit.rod(tip-Vector3.UP*.070,tip-Vector3.UP*.055,.060,"GlazedNozzleCollar",CLAY,.057,10)
		if key==source:
			_trunk=PackedVector3Array([at,at+Vector3.LEFT*.30])
			if supply.is_empty():
				_build_inlet()
				_build_gate(at,Vector3.LEFT)
			else:
				# Pumping headworks occupy the exterior north/south headland,
				# not the newly widened gate-to-gate walking corridor. Keep the
				# authored source cell and all paid topology exactly where saved.
				var service:=ServiceRoute.describe(world,section)
				var seat:=to_local(service.seat)
				var gate_center:=to_local(service.gate)
				var entry:=to_local(service.entry)
				var exit:=to_local(service.exit)
				_build_gate(gate_center,Vector3.FORWARD)
				for port:Vector3 in PumpArt.suction():_put(_service_route,seat+port)
				for port:Vector3 in PumpArt.discharge():_put(_service_route,seat+port)
				for port:Vector3 in [entry,gate_center,exit]:_put(_service_route,port)
				var previous:=exit
				for p:Vector3 in service.route:
					var local:=to_local(p)
					if previous.distance_squared_to(local)>.000001:
						kit.rod(previous,local,.027,"BuriedIntake",DARK,.027,10)
					_put(_service_route,local)
					previous=local
				if entry.distance_to(seat+PumpArt.OUT)>.001:
					kit.rod(entry,seat+PumpArt.OUT,.027,"BuriedIntake",DARK,.027,10)
				# Flush inspection lid marks the actual underground-to-field
				# riser; it has no collider and won't narrow a pedestrian lane.
				var cover:=to_local(Grid.point(world,section,Grid.SOURCE))
				kit.rod(cover-Vector3.UP*.012,cover+Vector3.UP*.005,.104,"ServiceInspectionCover",DARK,.104,12)
				kit.rod(cover+Vector3.UP*.005,cover+Vector3.UP*.010,.090,"ServiceInspectionCover",PIPE,.090,12)
				for side:float in [-1.,1.]:
					kit.box(cover+Vector3(.058*side,.013,0),Vector3(.014,.006,.055),"CoverGrip",BRASS)
				set_meta("service_route",service.route.duplicate())
				station=PumpArt.new();station.name="Waterworks";station.position=seat;add_child(station)
				station.build(int(supply.pump));station.sync(float(supply.tank))
			continue
		if _bends.has(key):continue # finish when both incident edges exist
		if neighbors.size()<=1:
			var axis:Vector3=(at-Vector3(_rails[neighbors[0]])).normalized() if not neighbors.is_empty() else Vector3.RIGHT
			if neighbors.is_empty():
				kit.rod(at-axis*.13,at+axis*.06,R,mat_id,color,R,10)
				kit.rod(at-axis*.15,at-axis*.10,.051,"ServiceCap",BRASS,.055,8)
			kit.rod(at,at+axis*.071,R,mat_id,color,R,10)
			kit.rod(at+axis*.034,at+axis*.077,.053,"ServiceCap",BRASS,.054,8)
		elif neighbors.size()>=3:
			kit.rounded_box(at,Vector3(.105,.096,.105),.019,"CastJunctions",DARK)
			# A cast junction follows only the actual installed port axes. No
			# decorative fourth socket on a T or a phantom branch on an elbow.
			for other:String in neighbors:
				var axis:Vector3=(Vector3(_rails[other])-at).normalized()
				kit.rod(at,at+axis*.094,.050,"CastJunctions",DARK,.050,10)
				kit.rod(at+axis*.058,at+axis*.086,.053,"JunctionSockets",BRASS,.053,10)
			# The lid's true rendered ground is independent of the hydraulic
			# pipe centerline and samples the physical terrain at world X/Z.
			var ports:Array[Vector2i]=[]
			for other:String in neighbors:ports.append(_xy(other)-_xy(key))
			var lid:=JunctionCover.install(kit,self,world,at,Grid.point(world,section,_xy(key)),ports)
			if not lid.is_empty():inspected_junctions[key]=lid
		for other:String in neighbors:
			var dir:Vector3=(Vector3(_rails[other])-at).normalized()
			if neighbors.size()<3:kit.rod(at+dir*.050,at+dir*.098,.052,"CompressionRings",BRASS,.052,8)
	for key:String in _bends:
		var neighbors:Array=_links[key]
		var arc:=_corner(key,str(neighbors[0]),str(neighbors[1]))
		if arc.size()<2:continue
		_draw_tube(kit,arc,"CastElbows",DARK,.047)
		for i in [0,arc.size()-1]:
			var d:Vector3=(arc[1]-arc[0]).normalized() if i==0 else (arc[-2]-arc[-1]).normalized()
			kit.rod(arc[i]-d*.017,arc[i]+d*.018,.054,"CompressionRings",BRASS,.054,8)
	var hardware:=Node3D.new()
	hardware.name="PlayerLaidHardware"
	add_child(hardware)
	for mesh:MeshInstance3D in kit.mount(hardware):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_meta("authored_cells",pieces.duplicate())
	set_meta("edge_count",_edges.size()>>1)
	set_meta("elbow_count",_bends.size())
	set_meta("buried_junction_covers",inspected_junctions)
	set_valve_open(bool(state.open))

func _trim(line:PackedVector3Array,amount:float) -> PackedVector3Array:
	# Physical elbow ends meet their actual grade samples; do not cut a hollow
	# halfway through a curve when terrain sampling spacing changes.
	for i in range(1,line.size()):
		var span:=line[i-1].distance_to(line[i])
		if span<=amount:
			amount-=span
			continue
		var result:=line.slice(i-1)
		result[0]=line[i-1].lerp(line[i],amount/span)
		return result
	return line

func _corner(key:String,before:String,after:String) -> PackedVector3Array:
	var first:PackedVector3Array=_edges.get(key+">"+before,PackedVector3Array())
	var last:PackedVector3Array=_edges.get(key+">"+after,PackedVector3Array())
	var result:=PackedVector3Array()
	if first.is_empty() or last.is_empty():return result
	var mid:Vector3=_rails[key]
	for i in 6:
		var t:=float(i)/5.
		result.append(first[0].lerp(mid,t).lerp(mid.lerp(last[0],t),t))
	return result

func _draw_tube(kit:RefCounted,line:PackedVector3Array,material_name:String,tint:Color,radius:float=R) -> void:
	if line.size()<2:return
	# Sweep one open-ended octagonal skin along the surveyed centerline. This
	# omits hundreds of buried/internal cylinder caps on a large installation.
	var verts:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	for i in line.size():
		var tangent:=(line[mini(i+1,line.size()-1)]-line[maxi(0,i-1)]).normalized()
		var across:=tangent.cross(Vector3.UP).normalized()
		var side:=tangent.cross(across).normalized()
		for j in 8:
			var a:=TAU*float(j)/8.
			var n:=across*cos(a)+side*sin(a)
			verts.append(line[i]+n*radius)
			normals.append(n)
			if i+1==line.size():continue
			var p:=8*i+j
			var q:=8*i+((j+1)%8)
			indices.append_array(PackedInt32Array([p,p+8,q,q,p+8,q+8]))
	var surface:Array=[]
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX]=verts
	surface[Mesh.ARRAY_NORMAL]=normals
	surface[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	kit.add(mesh,Transform3D.IDENTITY,material_name,tint)

# Receipts remain per plot. One movable emitter sits above one real rendered
# plant in that plot; decorative copies do not create additional water or items.
func fit_roots(section:int,enabled:bool,garden:Node3D)->void:
	var sites:Dictionary={}
	if enabled and garden.has_method("drip_root"):
		for key:String in _tips:
			var i:=Network.outlet_plot(section,key)
			var p:Vector3=garden.drip_root(i)
			if p.is_finite():sites[key]=to_local(p)
	if sites==_drip_sites:return
	_drip_sites=sites
	_drip.clear()
	if is_instance_valid(_drip_hardware):
		remove_child(_drip_hardware);_drip_hardware.queue_free();_drip_hardware=null
	if sites.is_empty():return
	var kit:=Craft.new()
	for key:String in sites:
		var tip:Vector3=_tips[key]
		var soil:Vector3=sites[key]
		var mouth:=soil+Vector3.UP*.183
		var bend:=mouth+Vector3.UP*.046
		var h:Array[Vector3]=[tip,tip.lerp(bend,.44)-Vector3.UP*.024,bend,mouth]
		_drip[key]=h
		var stake:=bend+Vector3.FORWARD*.054
		kit.rod(stake-Vector3.UP*.246,stake+Vector3.UP*.012,.010,"Stake",WOOD,.010,7)
		kit.rod(stake,bend,.012,"DripPeg",DARK,.010,7)
		for n in range(1,h.size()):kit.rod(h[n-1],h[n],.015,"DripHose",DARK,.015,7)
		kit.egg(mouth,Vector3(.055,.05,.055),"ClayDripper",CLAY)
	_drip_hardware=Node3D.new();_drip_hardware.name="RootLaterals";add_child(_drip_hardware)
	for part:MeshInstance3D in kit.mount(_drip_hardware):part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func drip_soil(key:String)->Vector3:
	if not _drip_sites.has(key):return Vector3.INF
	return to_global(_drip_sites[key])

func nozzle_tip(key:String) -> Vector3:
	return _tips.get(key,Vector3.INF)

## Local-space physical route: no diagonal shortcuts on edits, no reaching a
## neighbouring mouth. The last waypoint is always the working nozzle lip.
func route_for(keys:Array) -> Array[Vector3]:
	var result:Array[Vector3]=[]
	if keys.size()<2 or keys[0]!=Network.SOURCE or not _tips.has(str(keys[-1])):return result
	for service_point:Vector3 in _service_route:_put(result,service_point)
	for i in range(1,keys.size()):
		var a:=str(keys[i-1])
		var b:=str(keys[i])
		var line:PackedVector3Array=_edges.get(a+">"+b,PackedVector3Array())
		if line.size()<2:return []
		if i>1 and _bends.has(a):
			for point:Vector3 in _corner(a,str(keys[i-2]),b):_put(result,point)
		for point:Vector3 in line:_put(result,point)
	_put(result,_tips[str(keys[-1])])
	for p:Vector3 in _drip.get(str(keys[-1]),[]):_put(result,p)
	return result

func _put(out:Array[Vector3],v:Vector3) -> void:
	if out.is_empty() or out[-1].distance_squared_to(v)>.000001:out.append(v)
