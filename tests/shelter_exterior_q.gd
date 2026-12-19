extends SceneTree
## Original scene, per-native-level appearance and passable entrances.
const Layout:=preload("res://scripts/ranch_layout.gd")
const Rules:=preload("res://scripts/homestead_buildings.gd")
const Art:=preload("res://scripts/shelter_exterior_q.gd")
const NAMES:=[ "RoundedThreshold","SoftCanopy","RoofCrown"]
var checked:=0
var failures:=0
func _initialize()->void:
	create_timer(96.).timeout.connect(func():quit(90))
	call_deferred("run")
func check(valid:bool,label:String)->bool:
	checked+=1
	if not valid:
		failures+=1
		push_error("Q_SHELTER "+label)
	return valid
func run()->void:
	var f:=root.get_node("Farm")
	if not f.test_mode or not Array(OS.get_cmdline_user_args()).any(func(a):return a.begins_with("--save-dir=")) or not DirAccess.get_files_at(f.save_dir).is_empty():quit(2);return
	var game:=load("res://scenes/main.tscn").instantiate() as Node3D
	root.add_child(game);current_scene=game
	while not game._world_ready:await process_frame
	game.set_process(false)
	f.set_process(false)
	var w:Node3D=game.world
	var home:Node3D=w.homestead
	var levels:Dictionary=f.construction.data().levels
	var snapshot:Dictionary={}
	var barn_round:=Rules.BARN_ZONES+["poultry"]
	for zone:String in barn_round:
		var original:Node3D=w.shelter_nodes[zone]
		snapshot[zone]=[original.get_instance_id(),original.global_transform]
	for tier in 4:
		levels["coop"]=tier
		levels["barns"]=tier
		home.refresh()
		for zone:String in barn_round:
			var shell:Node3D=w.shelter_nodes[zone]
			check(shell.get_instance_id()==snapshot[zone][0] and shell.global_transform==snapshot[zone][1],"native shell and footprint unchanged "+zone)
			var variant:Node3D=home.upgrade_model(zone)
			var q:=variant.get_node_or_null("QExterior_"+zone) as Node3D
			if not check(is_instance_valid(q)==(tier!=0),"actual tier "+str(tier)+" "+zone):continue
			if q==null:continue
			check(q.get_child_count()==tier and int(q.get_meta("visual_tier"))==tier,"one new geometry rank per completed tier "+zone)
			check(q.global_position.is_equal_approx(shell.global_position),"same true terrain and relocate anchor "+zone)
			var half:float=Layout.SHELTERS[zone].width*.5
			var head:float=Layout.SHELTERS[zone].clearance
			var entry:float=Layout.SHELTERS[zone].get("entry",half*1.65)*.5
			for j in tier:
				var part:=q.get_node_or_null(NAMES[j]) as MeshInstance3D
				if not check(part!=null and part.mesh!=null and part.mesh.get_surface_count()==1,"real one-batch "+zone+" "+NAMES[j]):continue
				var b:=part.get_aabb()
				check(b.has_volume() and b.position.x>=-half-.005 and b.end.x<=half+.005 and b.end.z<=float(Art.PROFILE[zone].face)+.02,"within horizontal shell footprint "+zone+" "+NAMES[j]+" "+str(b))
				var verts:PackedVector3Array=part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var indices:PackedInt32Array=part.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
				var unique_triangles:=true
				for k in range(0,indices.size(),3):
					var a:=verts[indices[k]]
					var edge1:=verts[indices[k+1]]-a
					var edge2:=verts[indices[k+2]]-a
					if edge1.cross(edge2).length_squared()<=1e-16:
						unique_triangles=false
						break
				check(unique_triangles,"no collapsed geometry "+zone+" "+NAMES[j])
				var clear:=true
				for p:Vector3 in verts:
					if absf(p.x)<entry and p.y<head-.004:
						clear=false
						print("INTRUSION ",zone," ",NAMES[j]," ",p," limits ",entry," / ",head)
						break
				check(clear,"unchanged walking approach "+zone+" "+NAMES[j])
			if tier>=2:
				home.trades.set_cutaway(zone,true)
				for j in range(1,tier):check(not q.get_node(NAMES[j]).visible,"new profile clears selected animal "+zone)
				home.trades.set_cutaway(zone,false)
				for j in range(1,tier):check(q.get_node(NAMES[j]).visible,"new profile restores "+zone)
	levels["barns"]=1
	levels["coop"]=3
	home.refresh()
	check(home.upgrade_model("cattle").get_node("QExterior_cattle").get_child_count()==1 and home.upgrade_model("poultry").get_node("QExterior_poultry").get_child_count()==3,"coop purchase remains independently tiered")
	print("Q_SHELTER_RESULT ",checked-failures,"/",checked," PID ",OS.get_process_id())
	quit(int(failures>0))
