extends SceneTree
## Survey against shipping RanchLayout/terrain; no game window or player saves.
const Grid:=preload("res://scripts/farm_pipe_grid.gd")
const Layout:=preload("res://scripts/ranch_layout.gd")
var passed:=0
var failed:=0

func _initialize() -> void:
	print("GRID_PID ",OS.get_process_id())
	create_timer(40.).timeout.connect(func():quit(90))
	call_deferred("_run")

func check(ok:bool,label:String) -> void:
	if ok:passed+=1
	else:
		failed+=1
		push_error(label)

func _run() -> void:
	var farm:=root.get_node("Farm")
	var isolated:=Array(OS.get_cmdline_user_args()).any(func(a:String)->bool:return a.begins_with("--save-dir=") and a.length()>11)
	if not isolated or not farm.test_mode or farm.save_dir==OS.get_user_data_dir() or not DirAccess.get_files_at(farm.save_dir).is_empty():
		quit(2)
		return
	var world:Node3D=load("res://scripts/world_builder.gd").new()
	root.add_child(world)
	world.position=Vector3(4.8,1.1,-5.7)
	world.rotation.y=.27
	for section in Layout.FIELD_SECTIONS.size():
		world.buildings._offsets[Layout.field_building(section)]=Vector3(2.1,.38,-1.4)
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.current=true
	var ghost:=Grid.new()
	world.add_child(ghost)
	for section in Layout.FIELD_SECTIONS.size():
		var center:=Grid.point(world,section,Vector2i(3,2))
		for mode:int in [Camera3D.PROJECTION_ORTHOGONAL,Camera3D.PROJECTION_PERSPECTIVE]:
			camera.projection=mode as Camera3D.ProjectionType
			camera.size=11.
			camera.global_position=center+Vector3(1.4,9.7,5.3)
			camera.look_at(center,Vector3.UP)
			for x in 7:
				for y in 5:
					var c:=Vector2i(x,y)
					var p:=Grid.point(world,section,c)
					var actual:=Grid.pick(world,section,camera.unproject_position(p))
					check(actual==c,"Projection %s section %s cell %s got %s"%[mode,section,c,actual])
		for col in 3:
			for row in 2:
				var c:=Vector2i(col*2+1,2*row+1)
				var actual:=Grid.point(world,section,c)
				var expected:=world.to_global(world.plot_position(section*6+row*3+col))
				check(actual.is_equal_approx(expected),"Moved field bed %s/%s/%s"%[section,row,col])
				var tip:=Grid.nozzle(world,section,Vector2i(c.x,0 if row==0 else 4))
				var flat:=Vector2(tip.x-expected.x,tip.z-expected.z)
				check(is_equal_approx(flat.length(),.64),"Real nozzle to bed clearance")
		for x in 7:
			for y in 5:
				var c:=Vector2i(x,y)
				for delta:Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
					var n:=c+delta
					if not Grid.contains(n):continue
					var path:=Grid.edge(world,section,c,n)
					var reverse:=Grid.edge(world,section,n,c)
					reverse.reverse()
					var ok:=path==reverse and path[0]==Grid.rail(world,section,c) and path[-1]==Grid.rail(world,section,n)
					for i in range(1,path.size()):ok=ok and path[i].distance_to(path[i-1])<.28
					check(ok,"Pipe endpoint/grade/reversal %s/%s to %s"%[section,c,n])
		check(Grid.pick(world,section,Vector2(-1,-1))==Grid.MISS,"Viewport bounds")
		check(Grid.pick(world,section,camera.unproject_position(center+Vector3(5.,0.,4.)))==Grid.MISS,"World bounds")
	check(Grid.edge(world,0,Vector2i.ZERO,Vector2i(1,1)).is_empty() and Grid.edge(world,0,Vector2i.ZERO,Vector2i(2,0)).is_empty(),"Reject diagonal and skipped edges")
	check(Grid.point(world,0,Vector2i(7,1))==Vector3.INF and Grid.point(world,-1,Vector2i.ZERO)==Vector3.INF,"Invalid coordinates")
	ghost.set_preview(world,1,[Vector2i(6,2),Vector2i(5,2)])
	var mesh:=ghost.get_node("PipeConstructionGhost") as MeshInstance3D
	check(mesh.visible and mesh.mesh.get_surface_count()==1,"one-batch valid route ghost")
	var geometry:=mesh.mesh
	ghost.set_preview(world,1,[Vector2i(6,2),Vector2i(5,2)])
	check(mesh.mesh==geometry,"stationary hover does not rebuild the mesh")
	ghost.set_preview(world,1,[Vector2i(5,1)],false)
	check(mesh.visible and mesh.mesh!=geometry,"illegal hover draws its own geometry")
	ghost.clear_preview()
	check(not mesh.visible and ghost.find_children("*","CollisionObject3D",true,false).is_empty(),"preview hides without obstructing the player")
	print("GRID_RESULT %s/%s"%[passed,passed+failed])
	quit(0 if not failed else 1)
