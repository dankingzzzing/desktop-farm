extends SceneTree
## Model contracts from the real ranch scene. Run with a fresh test slot.
const Layout:=preload("res://scripts/ranch_layout.gd")
const Art:=preload("res://scripts/ranch_fence_art.gd")
var checked:=0
var failed:=0

func _initialize() -> void:
	create_timer(88.).timeout.connect(func():quit(90))
	call_deferred("_run")

func check(ok:bool,label:String) -> bool:
	checked+=1
	if not ok:
		failed+=1
		push_error("RANCH_FENCE "+label)
	return ok

func _entry(gates:Node3D,zone:String)->Dictionary:
	for e:Dictionary in gates.entries:
		if e.zone==zone:return e
	return {}

func _run() -> void:
	var f:=root.get_node("Farm")
	if not f.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(f.save_dir).is_empty():
		quit(2)
		return
	f.construction.data().levels.fields=3
	var game:=load("res://scenes/main.tscn").instantiate() as Node3D
	root.add_child(game)
	current_scene=game
	while not game._world_ready:await process_frame
	game.set_process(false)
	f.set_process(false)
	var ranch:Node3D=game.world
	var gates:Node3D=ranch.gates
	gates.set_process(false)
	var ctl:Node3D=game.field_control
	var post:=Art.timber(true)
	var rail:=Art.timber(false)
	for m:ArrayMesh in [post,rail]:
		var a:=m.get_aabb()
		check(a.position.y>=-.001 and a.end.y<=1.001 and a.position.x>=-1.01 and a.end.x<=1.01 and a.position.z>=-1.01 and a.end.z<=1.01,"normalized timber envelope")
		var d:=m.surface_get_arrays(0)
		check(d[Mesh.ARRAY_INDEX].size()<=570 and d[Mesh.ARRAY_NORMAL].size()==d[Mesh.ARRAY_VERTEX].size(),"bounded profile geometry and valid normals")
	var fence:=ranch.get_node("farm_FencePosts") as MultiMeshInstance3D
	var bars:=ranch.get_node("farm_FenceRails") as MultiMeshInstance3D
	check(fence!=null and fence.multimesh.mesh==post and bars!=null and bars.multimesh.mesh==rail,"shipping main field uses carved shapes")
	for i in range(2,Layout.FIELD_SECTIONS.size()):
		var spec:Dictionary=Layout.FIELD_SECTIONS[i]
		var posts:=ranch.get_node_or_null(str(spec.gate)+"_FencePosts") as MultiMeshInstance3D
		var rails:=ranch.get_node_or_null(str(spec.gate)+"_FenceRails") as MultiMeshInstance3D
		check(posts!=null and posts.multimesh.mesh==post and rails!=null and rails.multimesh.mesh==rail,"shipping expansion parcel "+str(i))
	for zone:String in ["sheep","pigs","poultry"]:
		var panel:=ranch.get_node_or_null(zone+"_RoundedPanels") as MultiMeshInstance3D
		check(panel!=null and panel.multimesh.mesh==Art.panel(zone,float(Layout.ZONES[zone].fence_height)) and panel.multimesh.instance_count>5,"batched panel on "+zone)
	check(ranch.rabbit_enclosure.get_node_or_null("RabbitDiamondMesh")!=null,"real rabbit mesh on terrain")
	for name:String in Layout.OUTPOSTS:
		var developed:Node3D=ranch.outpost_view.developed_root(name)
		check(developed.get_node_or_null("PasturePosts")==null and developed.get_child_count()>4,"outlying pasture retained with rounded working fences "+name)
	for zone:String in ["farm","field_link","cattle","sheep","pigs","poultry","rabbits","field_extension","field_breeding","field_dew","field_sun"]:
		var e:=_entry(gates,zone)
		if not check(not e.is_empty(),"retained gate "+zone):continue
		var leaf_width:float=float(e.width)/float(e.hinges.size())
		for h:Node3D in e.hinges:
			var leaf:=h.get_node_or_null("GateJoinery") as MeshInstance3D
			if not check(leaf!=null and leaf.mesh!=null,"real leaf "+zone):continue
			var a:=leaf.mesh.get_aabb()
			check(a.position.x>=-.0001 and a.end.x<=leaf_width+.0001 and a.position.y>=-.0001 and a.end.y<=e.height+.0001 and a.position.z>=-.0685 and a.end.z<=.0685,"visible leaf inside authored interaction thickness "+zone)
			check(h.find_children("*","CollisionObject3D",true,false).is_empty(),"no collision changes "+zone)
	var e:=_entry(gates,"farm")
	var hinge:Node3D=e.hinges[0]
	var leaf:=hinge.get_node("GateJoinery") as MeshInstance3D
	var centre:Vector3=leaf.to_global(Vector3(.67,.33,0.))
	var direction:=Vector3.RIGHT
	check(gates.leaf_hit(e,hinge,centre-direction,direction)!=null,"closed west gate is pickable")
	var walk:=Vector2(e.centre.x,e.centre.z)
	check(not ctl._gate_clear("farm",walk),"closed gate stops walking")
	check(gates.pick(centre-direction,direction),"actual scene click opens gate")
	gates._process(.70)
	check(ctl._gate_clear("farm",walk),"open gate preserves guaranteed gap")
	check(gates.leaf_hit(e,hinge,centre-direction,direction)==null,"through-gate click not caught by old leaf")
	var shifted:=leaf.to_global(Vector3(.67,.33,0))
	var across:=leaf.global_basis.z.normalized()
	check(gates.leaf_hit(e,hinge,shifted+across,-across)!=null,"open moving leaf remains pickable")
	gates.use(e)
	gates._process(.70)
	check(not ctl._gate_clear("farm",walk),"actual gate can close again")
	print("RANCH_FENCE_RESULT ",checked-failed,"/",checked," PID ",OS.get_process_id())
	quit(int(failed!=0))
