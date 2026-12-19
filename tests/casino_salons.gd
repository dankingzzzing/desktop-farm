extends SceneTree
## Geometry/visibility contract for the three offline rooms. Does not start a visit or mutate the wallet.
const ART = preload("res://scripts/casino_art.gd")
const CENTER := Vector3(6.5,0,-3.0)
const DETAIL_CAMERAS := [
	[Vector3(-1.25,1.48,-6.80),Vector3(-.80,1.14,-10.33)],
	[Vector3(3.35,1.56,-4.40),Vector3(-.95,1.25,-9.80)],
	[Vector3(-3.35,1.35,-.78),Vector3(-3.46,1.11,-1.89)]
]
const ROOM_SIGNATURES := [
	["TicketClerkScreen","LoadingBayShutter","ArcadeRoofCorbel"],
	["LibraryHearth","TeaRoomScreen"],
	["VaultPier01","VaultPier08","RegulatorShowcase","AtlasCredenza"]
]

var checks:=0
var failures:=0

func _initialize() -> void:
	print("CASINO_SALONS_PID ",OS.get_process_id())
	create_timer(35.).timeout.connect(func():quit(90))
	call_deferred("_run")

func check(ok:bool,title:String) -> void:
	checks+=1
	if ok: print("SALON_OK ",title)
	else:
		failures+=1
		push_error(title)

func cast(world: World3D, a:Vector3, b:Vector3) -> Dictionary:
	return world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b))

func corridor_is_clear(world: World3D, start: Vector3, end: Vector3) -> bool:
	# Probe both sides of the visitor capsule (.28 m) at feet and torso.
	var across:Vector3=(end-start).normalized().cross(Vector3.UP)*0.30
	for side: float in [-1.0,0.0,1.0]:
		for h:float in [0.16,1.05]:
			var offset:=across*side+Vector3.UP*h
			if not cast(world,start+offset,end+offset).is_empty():return false
	return true


func take_shot(camera:Camera3D,pos:Vector3,tgt:Vector3,suffix:String) -> void:
	if "--shots" not in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return
	camera.position=pos
	camera.look_at(tgt)
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var farm:=root.get_node("Farm")
	if suffix.begins_with("salon_clay"):
		check(clay_has_detail(img),"monochrome pass contains shaded geometry "+suffix)
	check(img.save_png(farm.save_dir.path_join(suffix+".png"))==OK,"write "+suffix)



func source_model_contract(stage: Node3D,n: int) -> void:
	var source: String=["service_bench","salon_chair","chart_sextant"][n-1]
	var path: String="res://assets/casino_open/"+source+".tscn"
	var count:=0
	var surfaces:=0
	var triangles:=0
	for mesh_node: MeshInstance3D in stage.find_children("*","MeshInstance3D",true,false):
		if mesh_node.scene_file_path != path:continue
		if not mesh_node.mesh is ArrayMesh or not mesh_node.is_visible_in_tree():continue
		var mesh:=mesh_node.mesh as ArrayMesh
		var bounds:=mesh_node.global_transform*mesh_node.get_aabb()
		if bounds.size.length()<.12 or bounds.size.length()>3.0:continue
		count+=1
		for k in mesh.get_surface_count():
			if mesh.surface_get_primitive_type(k)!=Mesh.PRIMITIVE_TRIANGLES:continue
			var vertices:=mesh.surface_get_array_index_len(k)
			if vertices==0:vertices=mesh.surface_get_array_len(k)
			triangles+=floori(vertices/3.)
			if mesh_node.get_active_material(k)!=null:surfaces+=1
	var expected_count: int=[1,3,1][n-1]
	var min_surfaces: int=[4,2,1][n-1]*expected_count
	check(count==expected_count and surfaces>=min_surfaces and triangles>=100 and triangles<=12000,"actual visible authored source mesh, materials and bounded triangles F%d"%n)
	print("SALON_ASSET floor=",n," source=",source," instances=",count," surfaces=",surfaces," tris=",triangles)

func fitout_contract(stage: Node3D,n: int) -> void:
	source_model_contract(stage,n)
	var coll: StaticBody3D=stage.get_node("ArchitectureCollision")
	for floor_index in ROOM_SIGNATURES.size():
		for label: String in ROOM_SIGNATURES[floor_index]:
			var shape:=coll.get_node_or_null(label) as CollisionShape3D
			var present: bool=shape!=null and shape.shape is BoxShape3D and not shape.disabled
			check(present==(floor_index==n-1),"geometry not shared across floors: "+label+" F%d"%n)
	if n==3:
		for label in ["MeridianFanVault","CompassPietraDura"]:
			var actual:=stage.get_node_or_null(label) as MeshInstance3D
			check(actual!=null and actual.mesh!=null and actual.mesh.get_surface_count()>0 and actual.get_aabb().size.length()>1.5,"observatory full-scale authored geometry: "+label)
	# Count individual and imported render surfaces too; a large imported furniture
	# mesh must not disappear from the budget merely because it isn't a MultiMesh.
	var standalone:=0
	for node: MeshInstance3D in stage.find_children("*","MeshInstance3D",true,false):
		if node.mesh!=null:standalone+=node.mesh.get_surface_count()
	var groups:=stage.find_children("*","MultiMeshInstance3D",true,false).size()
	print("SALON_GROUPS floor=",n," instanced_groups=",groups," separate_mesh_surfaces=",standalone)
	check(standalone+groups<=180,"bounded geometry groups incl. authored/imported meshes F%d"%n)

func clay_has_detail(image: Image) -> bool:
	if image==null or image.is_empty():return false
	var small:=image.duplicate() as Image
	small.resize(80,50,Image.INTERPOLATE_BILINEAR)
	var luminance:=PackedFloat32Array()
	var bins: Dictionary={}
	var chromatic:=0
	for y in range(2,48):
		for x in range(2,78):
			var c:=small.get_pixel(x,y)
			var l: float=(c.r+c.g+c.b)/3.0
			luminance.append(l)
			bins[int(floor(l*32.0))]=true
			if maxf(c.r,maxf(c.g,c.b))-minf(c.r,minf(c.g,c.b))>.04:chromatic+=1
	luminance.sort()
	var spread: float=luminance[int(luminance.size()*.90)]-luminance[int(luminance.size()*.1)]
	print("SALON_CLAY p90_minus_p10=",snappedf(spread,.001)," bins=",bins.size()," colour_samples=",chromatic)
	return spread>=.09 and bins.size()>=5 and chromatic<42


func clay_image(cam: Camera3D,stage: Node3D,n: int) -> void:
	if not "--shots" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return
	# Separate test-only clay render. Remove signs, original materials, per-room
	# lighting and coloured ambient so identical paint cannot masquerade as geometry.
	var clay:=StandardMaterial3D.new()
	clay.albedo_color=Color(.72,.72,.72)
	clay.roughness=1.
	for cube: GeometryInstance3D in stage.find_children("*","GeometryInstance3D",true,false):
		if cube is Label3D:
			cube.visible=false
		else:
			cube.material_override=clay
			cube.material_overlay=null
	for light: Light3D in stage.find_children("*","Light3D",true,false):light.visible=false
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color(.25,.25,.25)
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color.WHITE
	environment.ambient_light_energy=.31
	environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	cam.environment=environment
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-52,-25,0)
	key.light_energy=1.16
	key.shadow_enabled=false # The actual roof would occlude an exterior sun and flatten all geometry.
	stage.add_child(key)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await take_shot(cam,Vector3(0,1.35,13.),Vector3(0,1.35,0.),"salon_clay%d"%n)
	cam.environment=null

func _run() -> void:
	var farm:=root.get_node("Farm")
	if not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(farm.save_dir).is_empty() or not DirAccess.get_directories_at(farm.save_dir).is_empty():
		quit(2)
		return
	var gallery:=ART.new()
	root.add_child(gallery)
	var cam:=Camera3D.new()
	gallery.add_child(cam)
	cam.fov=68.
	cam.make_current()
	for n in [1,2,3]:
		var stage:Node3D=gallery.build_floor(n)
		gallery.add_child(stage)
		await physics_frame
		await physics_frame
		var coll:=stage.get_node("ArchitectureCollision")
		var cabinet:=coll.get_node_or_null("SideTableCabinet") as CollisionShape3D
		check(cabinet!=null and cabin_ok(cabinet),"physical secondary cabinet at authoritative point, F%d"%n)
		var sig:String=["GardenPost","SalonPiano","MeridianGlobe"][n-1]
		check(coll.has_node(sig),"physical floor-specific silhouette "+sig)
		var ray:=cast(stage.get_world_3d(),Vector3(0,0.70,12.0),Vector3(0,0.70,2.6))
		check(ray.is_empty(),"primary arrival sightline solid-free F%d"%n)
		var approach:=cast(stage.get_world_3d(),Vector3(0,0.70,4.0),CENTER+Vector3(0,0.70,1.65))
		check(approach.is_empty(),"side table approachable through clear aisle F%d"%n)
		var stop:=cast(stage.get_world_3d(),CENTER+Vector3(0,0.70,1.65),CENTER+Vector3.UP*0.70)
		check(not stop.is_empty(),"counter collides from interaction side F%d"%n)
		var lift:=cast(stage.get_world_3d(),Vector3(0,0.70,12.0),Vector3(9.0,0.70,9.0))
		check(lift.is_empty(),"free route to lift F%d"%n)

		var front_hero:String=["ArcadeStation","ParlorPost","ObservatoryGuide"][n-1]
		check(coll.has_node(front_hero),"distinct near-field architecture F%d"%n)
		check(corridor_is_clear(stage.get_world_3d(),Vector3(0,0,12),Vector3(0,0,2.60)),"visitor-width main route clear F%d"%n)
		check(corridor_is_clear(stage.get_world_3d(),Vector3(0,0,12),CENTER+Vector3.BACK*1.65),"visitor-width side route clear F%d"%n)
		check(corridor_is_clear(stage.get_world_3d(),Vector3(0,0,12),Vector3(9,0,9)),"visitor-width elevator route clear F%d"%n)
		check(corridor_is_clear(stage.get_world_3d(),Vector3(0,0,12),Vector3(-9,0,9)),"visitor-width return route clear F%d"%n)
		if n==1:
			check(corridor_is_clear(stage.get_world_3d(),Vector3(0,0,12),Vector3(-9,0,3)),"visitor-width exchange approach clear")
		if n==3:
			var dial:=stage.get_node_or_null("SiderealDial") as Node3D
			if dial:
				var angle:=dial.rotation.y
				await create_timer(0.20).timeout
				check(not is_equal_approx(dial.rotation.y,angle),"premium armillary rotates only within its own room")
			else:
				check(false,"premium armillary exists")

		if n == 1:
			check(coll.has_node("JadeBackglass") and coll.has_node("TokenShelfBack"), "arcade woodwork has integrated collision")
		elif n == 2:
			check(stage.has_node("TailoredVelvetPortiere") and coll.has_node("RecitalBench"), "drapery and recital fit-out present")
		else:
			check(stage.has_node("TurnedSingleZeroWheel") and coll.has_node("GalleryWindowSill"), "carved wheel and observatory sill present")
		var key := stage.get_node_or_null("TableKey") as SpotLight3D
		check(key != null and key.shadow_enabled and key.spot_range <= 9.0, "one local shadowed table key F%d"%n)
		var shadows := 0
		for light: Light3D in stage.find_children("*","Light3D",true,false):
			shadows += int(light.shadow_enabled)
		check(shadows == 1, "bounded shadow budget F%d"%n)
		var swatch_name: String = ["baize_jade", "baize_wine", "baize_navy"][n - 1]
		var tabletop := stage.get_node_or_null(str(["box_","disc_","oct_"][n-1]) + swatch_name) as MultiMeshInstance3D
		var cloth := tabletop.material_override as StandardMaterial3D if tabletop else null
		check(cloth != null and cloth.albedo_texture != null and cloth.roughness > .9, "distinct textured tabletop F%d"%n)
		if n==1 and tabletop!=null and tabletop.multimesh!=null:
			# Dummy rendering does not return instance transforms. On a real
			# renderer measure the built mesh instead of trusting the art constant.
			var felt_top: float = ART.ARCADE_FELT_TOP
			if DisplayServer.get_name()!="headless":
				felt_top=-INF
				var mesh_bounds:=tabletop.multimesh.mesh.get_aabb()
				for i in tabletop.multimesh.instance_count:
					var piece:=tabletop.multimesh.get_instance_transform(i)*mesh_bounds
					if piece.get_center().length()<1.25 and piece.size.x>3.7:
						felt_top=maxf(felt_top,piece.end.y)
			var marks_visible:=not is_inf(felt_top)
			for label in ["DiceLow","DiceHigh","DicePush"]:
				var mark:=stage.get_node_or_null(label) as Label3D
				marks_visible=marks_visible and mark!=null and mark.position.y>felt_top+.001 and mark.position.y<felt_top+.02
			check(marks_visible,"F1 all dice choice marks are above the actual felt surface")
		var batches:=stage.find_children("*","MultiMeshInstance3D",true,false)
		var instances:=0
		for b:MultiMeshInstance3D in batches:instances+=b.multimesh.instance_count
		print("SALON_BATCHES floor=",n," batches=",batches.size()," pieces=",instances)
		check(batches.size()<115 and instances<2000,"fixed batch/detail budget F%d"%n)
		await take_shot(cam,Vector3(0,1.35,13.0),Vector3(0,1.35,0.0),"salon_floor%d"%n)
		await take_shot(cam,CENTER+Vector3(0.85,1.90,2.0),CENTER+Vector3(0,1.15,0),"salon_table%d"%n)
		await take_shot(cam,Vector3(1.90,1.67,2.36),Vector3(0.0,1.05,0.0),"salon_main%d"%n)
		fitout_contract(stage,n)
		await take_shot(cam,DETAIL_CAMERAS[n-1][0],DETAIL_CAMERAS[n-1][1],"salon_fitout%d"%n)
		await clay_image(cam,stage,n)
		gallery.remove_child(stage)
		stage.free()
	gallery.queue_free()
	await process_frame
	print("CASINO_SALONS_RESULT ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)

func cabin_ok(cabinet:CollisionShape3D) -> bool:
	return cabinet.position.distance_to(CENTER+Vector3.UP*0.58)<0.01 and cabinet.shape is BoxShape3D
