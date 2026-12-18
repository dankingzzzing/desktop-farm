extends SceneTree
## Checks the actual shipped structure without driving the farm, moving any
## station, or using a personal save. Shots use the same art builder as a visit.
const ART := preload("res://scripts/casino_art.gd")
const SAVE_PREFIX := "--save-dir="
const WINDOW_TEST_X := 0.0

var ok_count:=0
var checks:=0
var stage:Node3D
var farm:Node
var facade_pier_x:Array[float]=[]
var facade_width:=0.
var facade_depth:=0.
var facade_storey_height:=0.

func _initialize() -> void:
	print("CASINO_ARCHITECTURE_PID ",OS.get_process_id())
	create_timer(90.).timeout.connect(func():quit(90))
	call_deferred("_run")

func expect(value:bool,label:String) -> bool:
	checks+=1
	if value:
		ok_count+=1
		print("ARCH_OK ",label)
	else:push_error(label)
	return value

func hit(a:Vector3,b:Vector3) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(a,b,1)
	return stage.get_world_3d().direct_space_state.intersect_ray(q)

func route(a:Vector3,b:Vector3,radius:=.30) -> bool:
	var side:=(b-a).normalized().cross(Vector3.UP)
	for step in [-1.,0.,1.]:
		for height in [.16,.75,1.38]:
			var shift:Vector3=side*(float(step)*radius)+Vector3.UP*float(height)
			if not hit(a+shift,b+shift).is_empty():return false
	return true

func structural(name_:String) -> CollisionShape3D:
	var node:=stage.get_node_or_null("ArchitectureCollision/"+name_) as CollisionShape3D
	return node if node!=null and node.shape is BoxShape3D and not node.disabled else null

func bounds(part:CollisionShape3D) -> AABB:
	var dims:Vector3=(part.shape as BoxShape3D).size
	return part.transform*AABB(-dims*.5,dims)

func x_grid(label:String) -> Array[float]:
	var points:Array[float]=[]
	for child:Node in stage.get_node("ArchitectureCollision").get_children():
		if child is CollisionShape3D and str(child.name).begins_with(label) and not child.disabled:
			points.append(child.position.x)
	points.sort()
	return points

func first_shape(a:Vector3,b:Vector3) -> CollisionShape3D:
	var result:=hit(a,b)
	if result.is_empty() or not result.collider is StaticBody3D:return null
	var body:=result.collider as StaticBody3D
	return body.shape_owner_get_owner(body.shape_find_owner(int(result.shape))) as CollisionShape3D

func near_visible_structure(part:CollisionShape3D) -> bool:
	var local:=stage.to_local(part.global_position)
	for candidate:MultiMeshInstance3D in stage.find_children("box_*","MultiMeshInstance3D",true,false):
		if not candidate.is_visible_in_tree() or candidate.multimesh==null or candidate.multimesh.mesh==null:continue
		var m:=candidate.multimesh
		var aabb:=m.mesh.get_aabb()
		for i in m.instance_count:
			var rendered:=m.get_instance_transform(i)*aabb
			if (rendered.get_center()-local).length()<.12 and rendered.size.length()>.5:return true
	return false

func portal(left_name:String,right_name:String,header_name:String,x:float,minimum:float,label:String) -> bool:
	var left:=structural(left_name)
	var right:=structural(right_name)
	var header:=structural(header_name)
	if not expect(left!=null and right!=null and header!=null,label+" has two structural jambs and lintel"):return false
	var l:=bounds(left)
	var r:=bounds(right)
	var h:=bounds(header)
	var gap:=r.position.x-l.end.x
	var center:=(r.position.x+l.end.x)*.5
	print("ARCH_PORTAL ",label," width_m=",snappedf(gap,.01)," clearance_m=",snappedf(h.position.y,.01))
	expect(gap>=minimum and absf(center-x)<.14 and h.position.y>1.8 and h.position.x<=l.end.x+.05 and h.end.x>=r.position.x-.05,label+" continuous cap covers the actual clear doorway")
	if DisplayServer.get_name()!="headless":
		expect(near_visible_structure(left) and near_visible_structure(right) and near_visible_structure(header),label+" physical structure has co-located, visible rendered geometry")
	return true

func camera_frame(cam:Camera3D,p:Vector3,aim:Vector3,id:String) -> void:
	if DisplayServer.get_name()=="headless" or not "--shots" in OS.get_cmdline_user_args():return
	cam.position=p
	cam.look_at(aim,Vector3.UP)
	await process_frame
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	if not expect(frame!=null and not frame.is_empty() and frame.get_width()>=400 and frame.get_height()>=240,"active viewport captures "+id):return
	var low:=1.0
	var high:=0.0
	for row in range(2,14):
		for col in range(2,26):
			var value:=frame.get_pixel(frame.get_width()*col/27,frame.get_height()*row/15).get_luminance()
			low=minf(low,value)
			high=maxf(high,value)
	expect(high-low>.16 and frame.save_png(farm.save_dir.path_join(id+".png"))==OK,"legible native architecture frame "+id)

func exterior(cam:Camera3D) -> void:
	portal("ExteriorFrontBayL","ExteriorFrontBayR","ExteriorPortalHeader",0.,2.4,"exterior entrance")
	expect(route(Vector3(0,0,6),Vector3(0,0,1),.50),"driveway and exterior front portal remain flush/passable at player height")
	var rear:=structural("ExteriorBackWall")
	var fronts:=structural("ExteriorFrontBayL")
	var upper:=structural("ExteriorUpperFacade")
	var sill:=structural("ExteriorPanoramaSill")
	var top:=structural("ExteriorPanoramaHeader")
	expect(rear!=null and fronts!=null and upper!=null and sill!=null and top!=null and bounds(rear).size.y>8.5,"exterior has an actual three-storey rear elevation, not a flat front")
	if rear!=null and fronts!=null and upper!=null and sill!=null and top!=null:
		facade_width=bounds(rear).size.x
		facade_depth=absf(fronts.position.z-rear.position.z)
		facade_storey_height=bounds(fronts).size.y
		var upper_floor_y:=bounds(rear).end.y
		expect(absf(upper_floor_y-facade_storey_height*2.)<.08 and absf(bounds(upper).end.y-facade_storey_height*3.)<.08 and bounds(sill).position.y>=upper_floor_y-.06 and absf(bounds(top).end.y-facade_storey_height*3.)<.08,"all three displayed storeys use the same deck-to-deck ruler")
	facade_pier_x=x_grid("ExteriorPanoramaPier")
	expect(facade_pier_x.size()==4,"back exterior has four aligned supports defining three upper window bays")
	await camera_frame(cam,Vector3(1.92,2.54,32.0),Vector3(0,9.55,4.1),"architecture_exterior")
	await camera_frame(cam,Vector3(0,1.34,7.40),Vector3(0,2.14,0.1),"architecture_entry")

func interior(cam:Camera3D,level:int) -> void:
	var id:="F%d "%level
	var base:=structural("Ground")
	var front:=structural("Front")
	expect(base!=null and front!=null and absf(bounds(base).size.x-facade_width)<.08 and absf(bounds(base).size.z-facade_depth)<.08 and absf(bounds(front).size.y-facade_storey_height)<.08,id+"physical hall fits the common exterior footprint and storey height")
	portal("ArrivalJambLeft","ArrivalJambRight","ArrivalPortalHeader",0.,4.35,id+"foyer")
	expect(route(Vector3(0,0,13),Vector3(0,0,8),.48),id+"arrival axis remains a roomy unbroken visitor path")
	expect(route(Vector3(0,0,12),Vector3(9,0,9)),id+"arrival path reads toward the existing right-hand lift")
	var core:=structural("LiftServiceCore")
	expect(core!=null and bounds(core).size.y>3.,id+"right lift joins a genuine full-height service core")
	var wing:=structural("ServiceWingReturn")
	var east:CollisionShape3D
	for wall:Node in stage.get_node("ArchitectureCollision").get_children():
		if wall is CollisionShape3D and str(wall.name).begins_with("Side") and wall.position.x>14.9:
			east=wall as CollisionShape3D
			break
	var wing_east:=false
	if wing!=null and east!=null:
		var w:=bounds(wing)
		var e:=bounds(east)
		var z:=wing.position.z
		wing_east=absf(w.end.x-e.position.x)<.025 and w.position.y<.03 and w.end.y>1.0 and e.position.z<w.position.z and w.end.z<e.end.z and first_shape(Vector3(w.end.x-.5,.55,z+.43),Vector3(w.end.x-.5,.55,z-.43))==wing
	expect(wing_east,id+"service wing physically joins the actual east perimeter, not an isolated booth")
	var left:=structural("SecondaryBayPostLeft")
	var right:=structural("SecondaryBayPostRight")
	expect(left!=null and right!=null and absf((bounds(left).end.x+bounds(right).position.x)*.5-6.5)<.25 and bounds(right).position.x-bounds(left).end.x>3.0,id+"subsidiary salon is an open branch bounded by two posts")
	expect(route(Vector3(6.5,0,1.1),Vector3(6.5,0,-1.16)),id+"walk through subsidiary portal without clipping posts")
	if level==1:
		await camera_frame(cam,Vector3(0.,1.34,12.8),Vector3(2.75,1.70,5.5),"architecture_foyer")
	elif level==2:
		await camera_frame(cam,Vector3(4.48,1.43,2.85),Vector3(2.8,1.62,-5.2),"architecture_salon")
	elif level==3:
		var sill:=structural("PanoramaSill")
		var pier:=structural("PanoramaWindowPier")
		var glass:=structural("PanoramaSafetyGlass")
		var night:=structural("PanoramaNightBackdrop")
		expect(sill!=null and pier!=null and glass!=null and night!=null and bounds(pier).size.y>2.5,"F3 panorama has separate physical sill, piers, safety glazing and distant scenic backdrop")
		var vista:=stage.get_node_or_null("GlasshouseSkyLounge/RiverDistrictDepth") as MeshInstance3D
		var glints:=stage.get_node_or_null("GlasshouseSkyLounge/RiverDistrictGlints") as MeshInstance3D
		expect(vista!=null and glints!=null and vista.mesh!=null and glints.mesh!=null
			and vista.mesh.get_surface_count()==1 and glints.mesh.get_surface_count()==1,
			"F3 skyline and lights use two bounded native vertex-color batches")
		if vista!=null and vista.mesh!=null and glass!=null and night!=null:
			var vista_bounds:=vista.get_aabb()
			expect(vista_bounds.size.z>20. and vista_bounds.end.z<glass.position.z
				and vista_bounds.position.z>night.position.z,
				"F3 multiple parallax depth bands behind collision-safe glazing")
		var indoor_grid:=x_grid("PanoramaWindowPier")
		expect(indoor_grid.size()==4 and indoor_grid==facade_pier_x,"F3 exactly shares the exterior's three-bay rear window grid")
		if sill!=null and glass!=null and night!=null:
			var z:=sill.global_position.z
			var sill_hit:=first_shape(Vector3(WINDOW_TEST_X,.54,z+1.2),Vector3(WINDOW_TEST_X,.54,z-1.2))
			expect(sill_hit==sill or (sill_hit!=null and str(sill_hit.name)=="GalleryWindowSill"),"F3 window sill blocks the visitor below the glass")
			expect(night.global_position.z<glass.global_position.z-2.5,"F3 actual backdrop is behind the rear window rather than against the interior wall")
			if DisplayServer.get_name()!="headless":
				expect(near_visible_structure(night),"F3 distant backdrop is visible geometry, not an in-room decal")
			if indoor_grid.size()==4:
				for i in range(3):
					var x:=(indoor_grid[i]+indoor_grid[i+1])*.5
					var open_eye:=hit(Vector3(x,2.75,z+1.1),Vector3(x,2.75,z+.06))
					var safety:=first_shape(Vector3(x,2.75,z+.78),Vector3(x,2.75,z-1.1))
					expect(open_eye.is_empty() and safety==glass,"F3 each window bay has a clear sightline to flush safety glass: "+str(i+1))
		await camera_frame(cam,Vector3(-2.45,1.48,-10.82),Vector3(3.12,3.24,-17.6),"architecture_panorama")

func _run() -> void:
	farm=root.get_node("Farm")
	if not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with(SAVE_PREFIX)) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
		quit(2)
		return
	var art:=ART.new()
	root.add_child(art)
	var cam:=Camera3D.new()
	cam.fov=68.
	art.add_child(cam)
	cam.make_current()
	for level in range(4):
		stage=art.build_exterior() if level==0 else art.build_floor(level)
		art.add_child(stage)
		await physics_frame
		await physics_frame
		if level==0:await exterior(cam)
		else:await interior(cam,level)
		art.remove_child(stage)
		stage.free()
		await process_frame
	art.queue_free()
	await process_frame
	print("CASINO_ARCHITECTURE_RESULT ",ok_count,"/",checks)
	quit(0 if ok_count==checks else 1)
