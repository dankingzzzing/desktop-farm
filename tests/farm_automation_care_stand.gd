extends SceneTree
## True farm entrance and durable work only; run with a fresh --test --save-dir.
const Layout:=preload("res://scripts/ranch_layout.gd")
const Art:=preload("res://scripts/farm_care_stand.gd")
var checks:=0
var failed:=0
func _initialize()->void:
	create_timer(100.).timeout.connect(func():quit(90))
	call_deferred("_run")
func check(v:bool,key:String)->bool:
	checks+=1
	if not v:
		failed+=1
		push_error("CARE_STAND "+key)
	return v
func frames()->void:
	await process_frame
	await process_frame
func infest(f:Node,index:int,w:bool,p:bool)->void:
	f.plots[index].merge({"crop":"carrot","progress":.34,"watered":true,"moisture":60.,
		"weeds":w,"pests":p,"weed_mask":7 if w else 0,"pest_mask":5 if p else 0,
		"weed_done":false,"pest_done":false,"care_clock":0.},true)
func _run()->void:
	var f:=root.get_node("Farm")
	if not f.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(f.save_dir).is_empty():quit(2);return
	f.coins=480
	f.construction.data().levels.fields=3
	var game:=load("res://scenes/main.tscn").instantiate() as Node3D
	root.add_child(game);current_scene=game
	while not game._world_ready:await process_frame
	game.set_process(false)
	f.set_process(false)
	var w:=game.world.garden.get_node("FarmAutomationWorld") as Node3D
	check(w.worker(0,"care")==null and not f.set_automation_option(0,"care",true),"no equipment at I")
	check(f.upgrade_automation(0) and w.worker(0,"care")==null,"purchase alone does not deploy")
	check(f.set_automation_option(0,"care",true),"explicit care on")
	await frames()
	var actor:=w.worker(0,"care") as Node3D
	if not check(is_instance_valid(actor),"active care rack in real garden"):quit(1);return
	check(actor.name=="FieldCareStand0" and actor.get_node_or_null("CreativeTrioHandRake")!=null and actor.get_node_or_null("SweepNet")!=null,"source geometry and net present")
	check(actor.find_children("*","CollisionObject3D",true,false).is_empty(),"no hidden blockers")
	var rake:=actor.get_node("CreativeTrioHandRake")
	var rparts:=rake.find_children("*","MeshInstance3D",true,false)
	var tris:=0
	for r:MeshInstance3D in rparts:
		for s in r.mesh.get_surface_count():tris+=int(r.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size()/3)
	check(tris==356,"original 356-triangle rake in live scene")
	check(not actor.is_processing() and not actor.has_meta("last_work_indices"),"no invented visit on install")
	var aabb:=AABB();var got:=false
	for item:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		var bound:AABB=(actor.global_transform.affine_inverse()*item.global_transform)*item.get_aabb()
		aabb=bound if not got else aabb.merge(bound)
		got=true
	print("CARE_STAND_BOUNDS ", aabb)
	check(aabb.position.y>=-.007 and aabb.position.y<.015 and aabb.end.y<.91,"grounded narrow equipment")
	check(aabb.size.x<.42 and aabb.size.z<.62 and aabb.size.y>.66,"distinct bounded silhouette")
	for s in Layout.FIELD_SECTIONS.size():
		var at:Vector2=w.berth(s,"care")
		check(absf(at.y-w.service_lane_z(s))>.31+aabb.size.z*.5,"clear aisle section "+str(s))
		for other:String in ["water","sow","harvest"]:
			check(at.distance_to(w.berth(s,other))>.64,"clear "+other+" berth "+str(s))
	for s in Layout.FIELD_SECTIONS.size():
		var p:Vector2=w.berth(s,"care")
		var rect:Rect2=Layout.FARM_RECT if s<2 else Layout.FIELD_SECTIONS[s].rect
		var angle:=PI*.5 if s%2==0 else -PI*.5
		var footprint:=Transform3D(Basis(Vector3.UP,angle),Vector3(p.x,0,p.y))*aabb
		check(rect.grow(-.026).encloses(Rect2(Vector2(footprint.position.x,footprint.position.z),Vector2(footprint.size.x,footprint.size.z))),"clear fence actual equipment extent "+str(s))
		if s<2:
			check(footprint.end.x+.10<15.88-.25,"clear home water race at largest upgrade "+str(s))
		var pipe_edge:=Layout.plot_center(s*6).y-.64 if s%2==0 else Layout.plot_center(s*6+3).y+.64
		check(footprint.end.z+.044<pipe_edge if s%2==0 else footprint.position.z-.044>pipe_edge,"clear outer laid pipe at full width "+str(s))
	var water_kit:=game.world.find_child("GardenIrrigation",true,false) as Node3D
	check(is_instance_valid(water_kit),"tier III test actually rendered the watercourse")
	if water_kit!=null:
		for n:MeshInstance3D in water_kit.find_children("*","MeshInstance3D",true,false):
			var bounds_world:=n.global_transform*n.get_aabb()
			check(not bounds_world.grow(.05).intersects(actor.global_transform*aabb),"actual third-tier mesh clears station: "+str(n.name))
	var leaf:=actor.get_node("WeedReceiptLeaf") as Node3D
	var bug:=actor.get_node("PestReceiptBeetle") as Node3D
	var gate:=actor.get_node("ClosedToolGate") as Node3D
	check(f.automation.set_manual_hold(0,true) and absf(gate.rotation.x)<.001,"tool gate closes on manual takeover")
	check(f.automation.set_manual_hold(0,false) and gate.rotation.x<-1.0,"returns to open position")
	for hazards in [[true,false],[false,true],[true,true]]:
		infest(f,0,hazards[0],hazards[1])
		f.automation.tick(8.01)
		await frames()
		check(actor.is_processing() and actor.get_meta("last_work_indices",PackedInt32Array())==PackedInt32Array([0]),"actual scheduled receipt pulses")
		actor._process(.40)
		check(is_equal_approx(leaf.rotation.z,Art.TAG_RAISED if hazards[0] else Art.TAG_REST),"weed tag matches committed hazard")
		check(is_equal_approx(bug.rotation.z,Art.TAG_RAISED if hazards[1] else Art.TAG_REST),"pest tag matches committed hazard")
		check(not actor.play_receipt(f.automation_receipt(0,"care"),0),"duplicate receipt ignored")
		actor._process(2.)
		check(not actor.is_processing() and is_equal_approx(bug.rotation.z,Art.TAG_REST) and is_equal_approx(leaf.rotation.z,Art.TAG_REST),"rest and zero idle polling")
	check(f.load_game(false,false),"fixture loads exact previous work")
	await frames()
	w.sync()
	actor=w.worker(0,"care")
	check(is_instance_valid(actor) and not actor.has_meta("last_work_indices") and not actor.is_processing(),"no replay of previous session")
	infest(f,0,false,true)
	f.automation.tick(8.01)
	await frames()
	check(actor.is_processing() and f.automation_receipt(0,"care").sequence==1,"new session sequence 1 accepted")
	check(f.set_automation_option(0,"care",false),"off removes equipment mid-replay")
	await frames()
	check(w.worker(0,"care")==null and w.worker(1,"care")==null,"no old or cross-area station")
	print("CARE_STAND_RESULT ",checks-failed,"/",checks," PID ",OS.get_process_id())
	quit(int(failed!=0))
