extends SceneTree

var arena: Node3D
var failures := 0
var experiment := "after"

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func check(ok: bool, detail: String) -> void:
	print("CHECK ", detail, " ", "PASS" if ok else "FAIL")
	failures += int(not ok)

func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_user_data_dir().path_join(experiment+"-"+name+".png")) == OK)

func run() -> void:
	if "--baseline" in OS.get_cmdline_user_args():
		experiment = "before"
	arena = load("res://combat/topdown_prototype/arena.tscn").instantiate()
	arena.enemy_count = 0
	root.add_child(arena)
	arena.reinforcements.set_physics_process(false)
	arena.set_physics_process(false)
	arena.player.input_active = false
	var site: Node3D = arena.site
	var old: Node3D = arena.presentation
	old.free()
	var tree: Node3D = site._prop("oak_1",Vector3(0,0,-10.7),.90,0.0)
	var tree2: Node3D = site._prop("oak_1",Vector3(.24,0,-9.8),1.06,0.2)
	var independent: Node3D = site._prop("oak_1",Vector3(9,0,-10.7),.90,0.0)
	# A second canopy component is deliberately outside the center rays, but belongs to the imported object.
	var limb: MeshInstance3D = site.box(tree,Vector3(1.1,2.65,0.0),Vector3(1.0,.35,.75),Color("#6a855e"))
	var wall: MeshInstance3D = site.box(site,Vector3(.53,1.2,-12.10),Vector3(.32,2.1,1.05),Color("#798479"))
	var building: MeshInstance3D = site.box(site,Vector3(-.52,2.4,-10.6),Vector3(.35,2.6,1.0),Color("#637368"))
	arena.solid(wall.position,Vector3(.32,2.1,1.05))
	var visual: Node3D = load("res://combat/topdown_prototype/battle_visibility.gd").new()
	arena.add_child(visual)
	visual.configure(arena)
	arena.presentation = visual
	arena.player.position = Vector3(0,.04,-13)
	site.frame(2.0,Vector2(0,-13),false)
	await frames(46)
	var a: Array[Node] = tree.find_children("*","MeshInstance3D",true,false)
	var b: Array[Node] = tree2.find_children("*","MeshInstance3D",true,false)
	print("OCCLUSION ",experiment," tree=",a.map(func(mesh):return mesh.transparency)," second=",b.map(func(mesh):return mesh.transparency)," wall=",wall.transparency," building=",building.transparency)
	await capture("same-camera")
	if experiment == "after":
		check(a.size() >= 2 and a.all(func(mesh):return mesh.transparency>=.90),"whole imported tree fades including off-axis canopy piece")
		check(b.all(func(mesh):return mesh.transparency>=.90),"overlapping tree objects fade independently")
		check(wall.transparency>=.90 and building.transparency>=.90,"side probes detect wall corner and building")
		check(limb.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"occluding canopy stops casting shadows")
		check(independent.find_children("*","MeshInstance3D",true,false).all(func(mesh):return mesh.transparency<.01),"same-model independent instance stays opaque")
		for alpha in [0.90,0.95]:
			visual.fade_target = alpha
			await frames(15)
			await capture("alpha-"+str(alpha))
		visual.fade_target = .93
		arena.player.position.x += 0.35
		await frames(6)
		check(limb.transparency>.85,"moving beside edge does not flash opaque")
		arena.player.position.x = 5.0
		site.frame(2.0,Vector2(5,-13),false)
		await frames(54)
		check(a.all(func(mesh):return mesh.transparency<.01 and mesh.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),"second camera position restores tree opacity and shadows")
		check(wall.transparency<.01 and building.transparency<.01,"independent walls restore")
		await capture("restored")
	print("STAGE1843 OCCLUSION errors ",failures)
	quit(failures)
