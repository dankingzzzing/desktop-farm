extends "res://tests/kitchen_joinery.gd"
const Shell:=preload("res://scripts/kitchen_shell_art.gd")
var _proof_cam:Camera3D

func fit(tier:int) -> void:
	super.fit(tier)
	var shell:Node3D=kitchen.get_node_or_null(NodePath(Shell.NAMES[tier-1]))
	if not check(is_instance_valid(shell) and kitchen._shell==shell and shell.is_visible_in_tree(),"real kitchen shell "+str(tier)):return
	var copies:=0
	for child:Node in kitchen.get_children():
		if child.name in Shell.NAMES:copies+=1
	check(copies==1 and shell.find_children("*","CollisionObject3D",true,false).is_empty(),"exactly one shell, no new obstruction")
	var mesh:=shell.get_node("ShellWoodBrickAndRoof") as MeshInstance3D
	var bounds:=mesh.get_aabb()
	var height:Vector2=[Vector2(2.30,2.39),Vector2(2.59,2.69),Vector2(2.80,2.89)][tier-1]
	check(bounds.end.y>=height.x and bounds.end.y<=height.y and bounds.position.z>=-1.40 and bounds.end.z>[.90,1.01,1.20][tier-1] and bounds.end.z<[1.04,1.15,1.34][tier-1] and bounds.position.x<=-2.43 and bounds.end.x>=2.43 and bounds.position.x>=-2.55 and bounds.end.x<=2.55,"three wider structural envelopes, front approach untouched: "+str(bounds))
	var data:=mesh.mesh.surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var chimney:=AABB(Vector3(-1.125,2.115,-.775),Vector3(.25,.71,.25))
	var bad:=0
	var cover:=0
	for i in range(0,indices.size(),3):
		var a:=points[indices[i]]
		var b:=points[indices[i+1]]
		var c:=points[indices[i+2]]
		if (b-a).cross(c-a).length_squared()<1e-16:bad+=1
		if AABB(a,Vector3.ZERO).expand(b).expand(c).intersects(chimney):cover+=1
	check(bad==0 and cover==0 and indices.size()<18000,"valid geometry leaves flue aperture open: "+str([bad,cover,indices.size()]))
	var facade:=shell.get_node_or_null("GardenFrontage") as MeshInstance3D
	if check(is_instance_valid(facade),"garden-facing structural frontage"):
		var face:=facade.get_aabb()
		check(face.size.x>4.8 and face.end.z>1. and face.size.y>1.5,"full eave, braces, gutter and raised kettle badge")
		var dat:=facade.mesh.surface_get_arrays(0)
		var pts:PackedVector3Array=dat[Mesh.ARRAY_VERTEX]
		var ids:PackedInt32Array=dat[Mesh.ARRAY_INDEX]
		var intrusions:=0
		var clear_box:=AABB(Vector3(-1.35,.12,.20),Vector3(2.70,1.35,2.36))
		for j in range(0,ids.size(),3):
			if AABB(pts[ids[j]],Vector3.ZERO).expand(pts[ids[j+1]]).expand(pts[ids[j+2]]).intersects(clear_box):intrusions+=1
		check(intrusions==0,"no new frontage triangle obstructs the central working aisle")
	var pane:=shell.get_node_or_null("LanternGlazing") as MeshInstance3D
	check(is_instance_valid(pane)==(tier==3),"real glazed roof lantern only on third level")
	sites.refresh()
	check(kitchen._shell==shell,"ordinary refresh never rebuilds same shell")

func walk_in(tier:int) -> void:
	await super.walk_in(tier)
	game.hud.field_toggle.item_selected.emit(game.PlayView.FIRST)
	await process_frame
	var player:Node3D=game.field_control
	place_player(.90)
	check(player.first_person.active and player._nearest_interaction().get("kind")=="kitchen","production first-person action approach still available")
	key(KEY_E)
	await process_frame
	check(game.hud.kitchen_ui.panel.visible,"actual E opens the original kitchen interface")
	game.hud.close_modals()
	check(player.first_person.active,"closing kitchen retains chosen first-person view")
	game.hud.field_toggle.item_selected.emit(game.PlayView.OVERVIEW)
	await process_frame
	if "--kitchen-shell-photos" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await _photo(tier)

func _photo(tier:int) -> void:
	var dir:=OS.get_environment("FARM_QA_IMAGE_DIR")
	if not check(DirAccess.dir_exists_absolute(dir),"isolated image directory"):return
	var former:=root.get_camera_3d()
	_proof_cam=Camera3D.new()
	_proof_cam.fov=42.
	game.add_child(_proof_cam)
	_proof_cam.global_position=kitchen.to_global(Vector3(3.72,2.55,5.05))
	_proof_cam.look_at(kitchen.to_global(Vector3(0.,1.38,-.25)))
	_proof_cam.make_current()
	game.hud.root.hide()
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var result:=root.get_texture().get_image()
	check(result!=null and not result.is_empty() and result.save_jpg(dir.path_join("kitchen-shell-%d.jpg"%tier),.94)==OK,"same-camera played kitchen "+str(tier))
	game.hud.root.show()
	if is_instance_valid(former):former.make_current()
	_proof_cam.queue_free()

func run() -> void:
	farm=root.get_node("Farm")
	var args:=Array(OS.get_cmdline_user_args())
	var slot:String=farm.save_dir
	if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not args.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
		quit(2);return
	print("KITCHEN_SHELL_PID ",OS.get_process_id())
	farm.new_farm(false)
	farm.coins=5000
	farm.construction.operations.grant_materials(200,200)
	farm.minute=680.
	farm.weather="sun"
	farm.weather_mode="sun"
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game=current_scene
	while not game._world_ready:await process_frame
	sites=game.world.homestead
	kitchen=game.world.kitchen
	if game.field_control.active:game.toggle_field_mode()
	root.size=Vector2i(1280,800)
	await create_timer(.5).timeout
	check(not kitchen.visible and kitchen._shell==null and kitchen._interior==null,"unbuilt kitchen has no finished shell")
	var origin:Vector3=kitchen.position
	var footprint:Rect2=kitchen.worktop_footprint()
	check(kitchen.POSITION.is_equal_approx(Vector2(-5.55,5.15)) and is_equal_approx(kitchen.YAW,preload("res://scripts/ranch_layout.gd").FORGE_YAW),"pond-side kitchen faces east like the forge")
	check(kitchen.world_point(Vector2(0,kitchen.RAMP_END)).is_equal_approx(Vector2(-2.99,5.15)),"open ramp lands on pond-side access path")
	check(kitchen.world_point(Vector2(-1.94,1.36)).is_equal_approx(Vector2(-4.19,7.09)) and sites.workstations.models.serving.position.is_equal_approx(kitchen.to_global(Vector3(-1.94,kitchen.DECK_TOP,1.36))),"real serving counter follows the transformed deck")
	check(kitchen.local_point(kitchen.world_point(Vector2(.4,-1.3))).is_equal_approx(Vector2(.4,-1.3)) and footprint.position.is_equal_approx(Vector2(-7.35,2.65)),"inverse, deck and collision use same space")
	var pot:Node3D=kitchen.lid
	if not build("house",1):quit(1);return
	for tier:int in range(1,4):
		if tier>1 and not build("warehouse",tier-1):break
		if not build("kitchen",tier):break
		fit(tier)
		check(kitchen.position==origin and kitchen.worktop_footprint()==footprint and kitchen.lid==pot,"unchanged footprint, origin and actual cookware")
		check(sites.workstations.models.serving.visible==(tier>=2),"real counter access still upgrades")
		await walk_in(tier)
		await worktops(tier)
	check(farm.load_game(false) and farm.construction.level("kitchen")==3,"real tier saves and reloads")
	sites.sync_layout()
	fit(3)
	game.queue_free()
	await process_frame
	await process_frame
	print("KITCHEN_SHELL_RESULT ",checks-failures,"/",checks)
	quit(int(failures>0))
