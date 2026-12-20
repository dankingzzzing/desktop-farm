extends SceneTree
## Production field entrances, real paid construction, private test save.
const L:=preload("res://scripts/ranch_layout.gd")
var f:Node
var game:Node3D
var gates:Node3D
var home:Node3D
var w:Node3D
var checks:=0
var failed:=0

func _initialize()->void:
	create_timer(110.).timeout.connect(func():quit(90))
	call_deferred("run")
func expect(ok:bool,label:String)->bool:
	checks+=1
	if not ok:
		failed+=1
		push_error("R1_FENCE "+label)
	return ok
func entry(zone:String)->Dictionary:
	for e:Dictionary in gates.entries:
		if e.zone==zone:return e
	return {}
func current_leaf(zone:String)->MeshInstance3D:
	return entry(zone).hinges[0].get_node("GateJoinery") as MeshInstance3D

func grade(zone:String)->int:return int(entry(zone).visual_tier)
func terminal(zone:String)->Node3D:return entry(zone).terminals as Node3D

func paid(id:String,destination:int,zone:String)->bool:
	var before:int=f.coins
	var old_geometry:=current_leaf(zone).mesh
	var cost:int=f.construction.next_stage(id).coins
	if not expect(f.construction.start(id),"real %s construction begins with a write"%id):return false
	expect(f.coins==before-cost and grade(zone)==destination-1,"no early grade after paying %s %d"%[id,destination])
	var duration:float=f.construction.active_job().duration
	f.advance(duration*.96,false)
	home.refresh()
	expect(f.construction.level(id)==destination-1 and grade(zone)==destination-1 and current_leaf(zone).mesh==old_geometry,"96% of job isn't a finished boundary: "+id)
	f.advance(duration*.06,false)
	return expect(f.construction.level(id)==destination and grade(zone)==destination,"only completed paid grade "+id)

func actual_triangle_count(item:MeshInstance3D)->int:
	var ix:PackedInt32Array=item.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	return int(float(ix.size())/3.)

func no_collision(item:Node3D)->bool:return item.find_children("*","CollisionObject3D",true,false).is_empty()

func run()->void:
	f=root.get_node("Farm")
	var slot:String=f.save_dir
	if not f.test_mode or not slot.is_absolute_path() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():
		quit(2);return
	f.new_farm()
	f.muted=true
	f.campaign.state().chapter=3
	f.coins=9000
	f.construction.operations.grant_materials(500,500)
	var lv:Dictionary=f.construction.data().levels
	# Already paid ancillary prerequisites are fixture-only. The seven target
	# site snapshots below are themselves produced by the true write workflow.
	lv["house"]=1
	lv["warehouse"]=2
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	game=current_scene as Node3D
	if not expect(is_instance_valid(game) and game.get_script()!=null,"production main scene loaded"):quit(2);return
	while not game._world_ready:await process_frame
	game.set_process(false)
	f.set_process(false)
	w=game.world;gates=w.gates;home=w.homestead
	gates.set_process(false)
	var rough:=w.get_node("farm_TemporaryFencePosts") as MultiMeshInstance3D
	var advanced:=w.get_node("farm_FencePosts") as MultiMeshInstance3D
	var old_rail:=w.get_node("farm_TemporaryFenceRails") as MultiMeshInstance3D
	var new_rail:=w.get_node("farm_FenceRails") as MultiMeshInstance3D
	expect(grade("farm")==0 and rough.visible and old_rail.visible and not advanced.visible and not new_rail.visible,"0 is a real temporary single-rail fence and rough stakes")
	expect(rough.multimesh.mesh!=advanced.multimesh.mesh and rough.multimesh.instance_count==advanced.multimesh.instance_count and old_rail.multimesh.instance_count*2==new_rail.multimesh.instance_count,"shapes differ, the footprint does not")
	var h0:Node3D=entry("farm").hinges[0]
	var old_leaf:=current_leaf("farm")
	var rough_leaf:=old_leaf.mesh
	var clone_origin:Vector3=h0.global_position
	var center:=Vector2(entry("farm").centre.x,entry("farm").centre.z)
	home.try_finish("fields",2,"sage")
	expect(home.visual_level("fields")==3 and grade("farm")==0 and grade("field_link")==0 and current_leaf("farm").mesh==rough_leaf and rough.visible and not advanced.visible,"Yard preview never upgrades the fences or gates")
	home.try_finish()
	var bridge_tier2_count:=0
	var west_mesh_after_i:Mesh
	for tier in range(1,4):
		if not paid("fields",tier,"field_link"):quit(1);return
		expect(grade("farm")==tier and not old_rail.visible and new_rail.visible and advanced.visible and not rough.visible,"permanent posts and paired rails in all finished grades")
		expect(h0==entry("farm").hinges[0] and h0.global_position==clone_origin and current_leaf("farm")==old_leaf and entry("farm").width==L.FIELD_GATE_WIDTH and entry("field_link").width==L.FIELD_GATE_WIDTH,"all gate anchors and pick aperture stable")
		var rails:=terminal("field_link").get_node_or_null("JoinedBoundary") as MeshInstance3D
		if not expect(rails!=null and rails.mesh.get_aabb().has_volume() and no_collision(terminal("field_link")),"actual non-collision tiered bridge fittings"):continue
		if tier==1:
			west_mesh_after_i=current_leaf("farm").mesh
			expect(west_mesh_after_i!=rough_leaf,"I replaces temporary hurdle with mortised gate")
		elif tier==2:
			bridge_tier2_count=actual_triangle_count(rails)
			expect(bridge_tier2_count>94,"II adds physical paired shoes and hinge collars")
		else:
			expect(actual_triangle_count(rails)>bridge_tier2_count and rails.get_aabb().end.x>.28,"III alone gains a longer bridge cheek at the connected canal")
			expect(west_mesh_after_i==current_leaf("farm").mesh and terminal("farm").get_node("JoinedBoundary").get_aabb().end.x<.08,"west gate does not magically get a canal")
		var ctl:Node3D=game.field_control
		expect(not ctl._gate_clear("farm",center),"closed gate stops walking after grade "+str(tier))
		var sample:Vector3=old_leaf.to_global(Vector3(.67,.31,0))
		expect(gates.pick(sample-Vector3.RIGHT,Vector3.RIGHT),"same main leaf clicks after grade "+str(tier))
		gates._process(.25)
		expect(not ctl._gate_clear("farm",center),"before .72 open fraction it still stops")
		gates._process(.45)
		expect(ctl._gate_clear("farm",center) and gates.leaf_hit(entry("farm"),h0,sample-Vector3.RIGHT,Vector3.RIGHT)==null,"open gate preserves traversal and does not swallow crop click")
		gates.use(entry("farm"))
		gates._process(.70)
	for tier in range(1,4):
		if not paid("coop",tier,"poultry"):quit(1);return
		expect(grade("cattle")==tier-1,"coop does not upgrade cattle")
		if not paid("barns",tier,"cattle"):quit(1);return
		for z:String in ["cattle","sheep","pigs","rabbits","poultry"]:
			expect(grade(z)==tier and terminal(z).get_child_count()==1 and no_collision(terminal(z)),"five enclosures have actual distinct stationary fittings at finished grade")
			var e:=entry(z)
			for h:Node3D in e.hinges:
				var m:MeshInstance3D=h.get_node("GateJoinery")
				var bounds:=m.get_aabb()
				expect(bounds.position.x>=-.001 and bounds.end.x<=float(e.width)/float(e.hinges.size())+.001 and bounds.position.z>=-.0681 and bounds.end.z<=.0681,"drawn hardware matches fixed gate pick width")
	expect(f.save_game() and f.load_game(false,false) and grade("poultry")==3 and grade("cattle")==3 and grade("field_link")==3,"reload retains finished levels and visuals")
	var layout=game.world.buildings
	var before:Vector3=terminal("farm").global_position
	var delta:=Vector2.INF
	for x:int in range(-23,28,3):
		for z:int in range(-23,27,3):
			if layout.check("farm",Vector2(x,z),game.residents).has("shift"):
				delta=Vector2(x,z)
				break
		if delta.is_finite():break
	if expect(delta.is_finite() and layout.commit("farm",delta,game).has("shift"),"real F9 farm move accepted"):
		expect(terminal("farm").global_position.is_equal_approx(before+layout.displacement("farm")) and h0.global_position.is_equal_approx(clone_origin+layout.displacement("farm")),"stationary cap moves with hinge once")
		expect(layout.commit("farm",Vector2.ZERO,game).has("shift") and terminal("farm").global_position.is_equal_approx(before),"return without duplicate transforms")
	print("R1_FENCE_RESULT ",checks-failed,"/",checks," PID ",OS.get_process_id())
	game.queue_free();await process_frame;await process_frame
	quit(int(failed>0))
