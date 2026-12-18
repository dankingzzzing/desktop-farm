extends SceneTree
## Geometry/visibility contract for the three offline rooms. Does not start a visit or mutate the wallet.
const ART = preload("res://scripts/casino_art.gd")
const CENTER := Vector3(6.5,0,-3.0)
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

func take_shot(camera:Camera3D,pos:Vector3,tgt:Vector3,suffix:String) -> void:
	if "--shots" not in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return
	camera.position=pos
	camera.look_at(tgt)
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var farm:=root.get_node("Farm")
	check(img.save_png(farm.save_dir.path_join(suffix+".png"))==OK,"write "+suffix)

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
		var batches:=stage.find_children("*","MultiMeshInstance3D",true,false)
		var instances:=0
		for b:MultiMeshInstance3D in batches:instances+=b.multimesh.instance_count
		print("SALON_BATCHES floor=",n," batches=",batches.size()," pieces=",instances)
		check(batches.size()<115 and instances<2000,"fixed batch/detail budget F%d"%n)
		await take_shot(cam,Vector3(0,1.62,12.0),Vector3(0.2,1.67,-2.1),"salon_floor%d"%n)
		await take_shot(cam,CENTER+Vector3(0.85,1.90,2.0),CENTER+Vector3(0,1.15,0),"salon_table%d"%n)
		gallery.remove_child(stage)
		stage.free()
	gallery.queue_free()
	await process_frame
	print("CASINO_SALONS_RESULT ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)

func cabin_ok(cabinet:CollisionShape3D) -> bool:
	return cabinet.position.distance_to(CENTER+Vector3.UP*0.58)<0.01 and cabinet.shape is BoxShape3D
