extends "res://tests/farm_building_q_visual.gd"
## Production shelter on the actual farm. Isolated slot only, no public window.
## Native evidence compares the Level III feature mounted/hidden under the
## same live roof, camera and daylight. Only the audited mesh is toggled.
const NODE_PATH:="QExterior_rabbits/RoundedThreshold/WillowSleepArcade"

func _initialize()->void:
	print("K34_RABBIT_PID ",OS.get_process_id())
	create_timer(128.).timeout.connect(func():quit(90))
	call_deferred("run")

func run()->void:
	farm=root.get_node("Farm")
	var slot:String=farm.save_dir
	if not farm.test_mode or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
	farm.new_farm(false);farm.minute=630.;farm.weather="sun";farm.weather_mode="sun"
	root.size=Vector2i(1280,800)
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game=current_scene
	while not game._world_ready:await process_frame
	farm.set_process(false);game.set_process(false)
	hud=game.hud;hud.hide()
	_sites=game.world.homestead
	var levels:Dictionary=farm.construction.data().levels
	var w:Node3D=game.world
	var shell:Node3D=w.shelter_nodes.rabbits
	var pose:=shell.global_transform
	var guide:Node3D=w.rain_shelters
	var original:Array[Vector3]=[]
	lens=Camera3D.new();lens.cull_mask=root.get_camera_3d().cull_mask;game.add_child(lens)
	var anchor:=Vector2(Layout.SHELTERS.rabbits.position)
	var n:MeshInstance3D
	for tier in range(1,4):
		levels.barns=tier
		_sites.refresh()
		await settle(2)
		n=_sites.upgrade_model("rabbits").get_node_or_null(NODE_PATH) as MeshInstance3D
		check((n!=null)==(tier==3),"only finished tier III shows alcoves "+str(tier))
		check(shell.global_transform==pose,"existing native shell and place preserved")
		for i in 6:
			var dest:Vector3=guide.target("rabbit",i,.20)
			if tier==1:original.append(dest)
			check(dest.is_equal_approx(original[i]) and guide.safely_covered("rabbit",dest,.20),"native rain destination valid & unchanged "+str(i))
			var centre:=Vector2(dest.x,dest.z)
			var corridor_ok:=true
			for j in 12:
				var sample:=Vector2(centre.x,lerpf(anchor.y+2.55,centre.y,j/11.))
				corridor_ok=corridor_ok and w.animal_point_clear("rabbit",sample,.20)
			check(corridor_ok,"entrance to bed route "+str(i))
	if not verify(n!=null and n.mesh.get_surface_count()==1,"one cached draw batch"):quit(1);return
	var verts:PackedVector3Array=n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var inds:PackedInt32Array=n.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	check(n.get_child_count()==0 and n.find_children("*","CollisionShape3D").is_empty(),"no added physics")
	var b:=n.get_aabb()
	check(b.position.x>-2.76 and b.end.x<2.76 and b.position.z>=.10 and b.end.z<=2.60,"shell footprint")
	check(inds.size()/3<4096,"additive mesh below 4096 triangles")
	for row in [0,1]:
		for j in 3:
			var target:Vector2=Layout.REST_SLOTS.rabbits[j+row*3]
			var count:=0
			var clear:=true
			for v in verts:
				if absf(v.x-target.x)<.70 and absf(v.z-target.y)<.65:
					if (row==0 and v.y>.40) or (row==1 and v.y<.10):count+=1
				if absf(v.x-target.x)<.25 and v.z>=target.y-.21 and v.z<=2.60 and v.y>.10 and v.y<.56:clear=false
			check(count>35 and clear,"aligned bay/board without route intrusion "+str(j+row*3))
	var wet_bay_clear:=true
	var fitted_boards:=0
	for v in verts:
		if v.x>=1.73 and v.x<=2.46 and v.z>=.19 and v.z<=.61 and v.y<=.52:wet_bay_clear=false
		if v.z>=2.13 and v.z<=2.41 and v.y>=.098:fitted_boards+=1
	check(wet_bay_clear and fitted_boards>60,"drinking trough free of wood and landing tops above bedding")
	print("K34_RABBIT_MESH triangles=",inds.size()/3," bounds=",b)
	_sites.trades.set_cutaway("rabbits",true)
	check(n.is_visible_in_tree(),"ground fittings remain in roof cutaway")
	_sites.trades.set_cutaway("rabbits",false)
	if DisplayServer.get_name()!="headless":
		var dest_dir:=OS.get_environment("FARM_QA_IMAGE_DIR")
		if not dest_dir.is_absolute_path():quit(4);return
		for id in ["aisle","yard"]:
			var offset:=Vector3(-.76,1.59,5.2) if id=="aisle" else Vector3(-1.65,3.52,4.90)
			var focus:=Vector3(0,.76,1.06) if id=="aisle" else Vector3(0,1.36,1.43)
			var size:=3.85 if id=="aisle" else 5.34
			_rig(anchor,offset,focus,size,id)
			for state in ["before","after"]:
				n.visible=state=="after"
				_rig(anchor,offset,focus,size,id)
				var pic:Image=await shoot_frame()
				check(valid_frame(pic) and pic.save_png(dest_dir.path_join("rabbit-%s-%s.png"%[id,state]))==OK,"native image "+id+" "+state)
	n.visible=true
	print("K34_RABBIT_RESULT ",checks-failures,"/",checks," PID ",OS.get_process_id())
	quit(1 if failures>0 else 0)
