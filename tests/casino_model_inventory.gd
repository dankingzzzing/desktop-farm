extends SceneTree
## Headless inventory of the installed visitor scene. No bets, input, animation
## playback or writes to a real save. One fixture per invocation, no downloads.
## Counts apply to the constructed set pieces, not an entire game or each phase.
## Mesh slots and tree-enabled geometry are not camera-visible/draw-call counts.
var out: FileAccess
var matrices: FileAccess
var summary: FileAccess
var counts: Dictionary = {}
var digest: Dictionary = {}
var path_registry: Dictionary = {}
var seen: Dictionary = {}
var visible_per_anchor: Dictionary = {}
var errors: Array[String] = []
var zone := ""
var directory := ""
const EXPECT := [["dice_dealer","cashier","mechanic","arcade_helper","bench_visitor"],["card_dealer","tea_server","usher","coatroom_attendant","salon_visitor"],["croupier","steward","curator","lounge_attendant","window_visitor"]]
const GAMES := [["dice","peg"],["cards","cup"],["wheel","race"]]

func _initialize() -> void:
	print("MODEL_INDEX_PID ",OS.get_process_id())
	call_deferred("_run")

func _require(value: bool, why: String) -> void:
	if not value:
		errors.append(why)
		push_error(why)

func _cell(value: Variant) -> String:
	return str(value).replace("\t"," ").replace("\r"," ").replace("\n"," ")

func _category(n: Node) -> String:
	if n is MultiMeshInstance3D:return "batch"
	if n is MeshInstance3D:return "mesh"
	if n is CollisionShape3D:return "shape"
	if n is CollisionObject3D:return "collision_object"
	if n is Light3D:return "light"
	if n is Label3D:return "world_text"
	if n is AnimationPlayer:return "animation_player"
	if n is Skeleton3D:return "skeleton"
	if n is Camera3D:return "camera"
	if n is VisualInstance3D:return "other_visual"
	return "node"

func _scan(n: Node, p: String, inherited: String) -> void:
	var key := str(n.name)
	var tag := inherited
	var meta := ""
	if key=="CasinoGatekeeper":seen["gatekeeper"]=true
	if n.has_meta("role"):
		meta=str(n.get_meta("role")); tag="role:"+meta; seen[tag]=true
	elif n.has_meta("game_kind"):
		meta=str(n.get_meta("game_kind")); tag="game:"+meta; seen[tag]=true
	elif key=="ArrivalCar" or key=="CycleArrival":
		tag=key; seen[tag]=true
	elif key=="ArchitectureCollision":tag="architecture_physics"
	elif key=="LiftControl":tag="lift_controls"; seen[tag]=true
	var k := _category(n)
	var resource := String(n.scene_file_path)
	var detail := ""
	var parts := 0
	var enabled := 0
	var has_resource := ""
	var tree_visible := ""
	var batch_limit := ""
	var geo_layers := ""
	if n is VisualInstance3D:
		tree_visible=str(n.is_visible_in_tree())
		geo_layers=str(n.layers)
	if n is MeshInstance3D or n is MultiMeshInstance3D:
		has_resource="false"
	if n is MultiMeshInstance3D and n.multimesh!=null:
		var mm: MultiMesh=n.multimesh
		has_resource=str(mm.mesh!=null and mm.mesh.get_surface_count()>0)
		batch_limit=str(mm.visible_instance_count)
		parts=mm.instance_count if has_resource=="true" else 0
		if n.is_visible_in_tree():
			enabled=parts if mm.visible_instance_count<0 else mini(parts,mm.visible_instance_count)
		detail="mesh="+str(mm.mesh.get_class() if mm.mesh!=null else "missing")
		if matrices!=null:
			for i in mm.instance_count:
				matrices.store_csv_line(PackedStringArray([zone,p,str(i),str(mm.get_instance_transform(i))]),"\t")
	elif n is MeshInstance3D and n.mesh!=null:
		has_resource=str(n.mesh.get_surface_count()>0)
		parts=1 if has_resource=="true" else 0
		enabled=parts if n.is_visible_in_tree() else 0
		detail=n.mesh.get_class()+":surfaces="+str(n.mesh.get_surface_count())
	elif n is CollisionShape3D:
		detail=str(n.shape.get_class() if n.shape!=null else "missing")+":disabled="+str(n.disabled)
	elif n is CollisionObject3D:
		detail="layer="+str(n.collision_layer)+";mask="+str(n.collision_mask)
	elif n is AnimationPlayer:
		detail="clips="+",".join(n.get_animation_list())
	elif n is Skeleton3D:detail="bones="+str(n.get_bone_count())
	elif n is Label3D:detail=_cell(n.text)
	elif n is Light3D:detail="shadows="+str(n.shadow_enabled)
	var script_path := ""
	if n.get_script() is Script:script_path=n.get_script().resource_path
	if path_registry.has(p):_require(false,"duplicate stable path: "+zone+"/"+p)
	path_registry[p]=true
	out.store_csv_line(PackedStringArray([zone,p,tag,k,n.get_class(),str(parts),resource,script_path,_cell(detail),has_resource,tree_visible,batch_limit,str(enabled),geo_layers if geo_layers!="" else "-"]),"\t")
	counts[k]=int(counts.get(k,0))+1
	counts["draw_instances"]=int(counts.get("draw_instances",0))+parts
	counts["tree_enabled_mesh_instances"]=int(counts.get("tree_enabled_mesh_instances",0))+enabled
	if enabled>0:visible_per_anchor[tag]=int(visible_per_anchor.get(tag,0))+enabled
	for child in n.get_children(true):
		var segment := str(child.name)
		# Never emit engine instance IDs: these are unstable when a different
		# room was loaded first. Keep unique sibling indexes for auto names.
		if segment.begins_with("@"):segment=child.get_class()+"["+str(child.get_index(true))+"]"
		_scan(child,p+"/"+segment,tag)

func _snapshot(n: Node, label: String) -> void:
	zone=label
	counts={}; seen={}; visible_per_anchor={}; path_registry={}
	_scan(n,".","scene")
	counts["nodes"]=path_registry.size()
	_require(int(counts.get("tree_enabled_mesh_instances",0))>0 and int(counts.get("draw_instances",0))>=int(counts.get("tree_enabled_mesh_instances",0)),"invalid geometry counts: "+zone)
	digest[zone]=counts.duplicate()
	for k in ["nodes","mesh","batch","shape","light","skeleton","animation_player","draw_instances","tree_enabled_mesh_instances"]:
		summary.store_csv_line(PackedStringArray([zone,k,str(counts.get(k,0))]),"\t")
	print("MODEL_INDEX ",label," nodes=",path_registry.size()," allocated_mesh_instances=",counts.get("draw_instances",0)," tree_enabled_mesh_instances=",counts.get("tree_enabled_mesh_instances",0)," tags=",seen.keys())

func _run() -> void:
	var farm: Node=root.get_node("Farm")
	var args := OS.get_cmdline_user_args()
	directory=farm.save_dir
	if not farm.test_mode or not directory.is_absolute_path() or not Array(args).has("--save-dir="+directory) or not DirAccess.dir_exists_absolute(directory) or directory.simplify_path()==OS.get_user_data_dir().simplify_path() or not DirAccess.get_files_at(directory).is_empty() or not DirAccess.get_directories_at(directory).is_empty():
		push_error("empty isolated --test --save-dir required");quit(2);return
	out=FileAccess.open(directory.path_join("casino-model-nodes.tsv"),FileAccess.WRITE)
	summary=FileAccess.open(directory.path_join("casino-model-summary.tsv"),FileAccess.WRITE)
	if "--instances" in args:matrices=FileAccess.open(directory.path_join("casino-model-transforms.tsv"),FileAccess.WRITE)
	if out==null or summary==null or ("--instances" in args and matrices==null):quit(3);return
	out.store_line("zone\tstable_path\tfamily_anchor\tkind\tgodot_class\tdraw_instances\tscene\tscript\tnote\thas_mesh_surfaces\tvisible_in_tree\tbatch_visible_limit\ttree_enabled_mesh_instances\tlayers")
	summary.store_line("zone\tkind\tcount")
	if matrices!=null:matrices.store_line("zone\tstable_path\tmultimesh_slot\tlocal_transform")
	var construct: Script=load("res://scripts/casino_visit.gd")
	for by_bike in [false,true]:
		var visit: Node=construct.new()
		visit.use_cycle=by_bike
		root.add_child(visit)
		if by_bike:
			# The approach building was already scanned with the pickup. Only
			# count the alternate ride, not a second copy of the whole exterior.
			var vehicle: Node=visit.set_piece.get_node_or_null("CycleArrival")
			_require(vehicle!=null,"missing bicycle route")
			if vehicle!=null:_snapshot(vehicle,"cycle_only")
		else:
			_snapshot(visit.set_piece,"exterior_pickup")
			_require(seen.has("ArrivalCar"),"missing pickup")
			for i in range(1,4):
				visit._switch_room(i)
				_snapshot(visit.set_piece,"floor"+str(i))
				for role in EXPECT[i-1]+["lift_concierge"]:
					var anchor := "role:"+str(role)
					_require(seen.has(anchor) and int(visible_per_anchor.get(anchor,0))>0,"missing active geometry for "+anchor+" on "+zone)
				for game in GAMES[i-1]:
					var anchor := "game:"+str(game)
					_require(seen.has(anchor) and int(visible_per_anchor.get(anchor,0))>0,"missing active table geometry for "+anchor+" on "+zone)
				_require(seen.has("lift_controls"),"missing lift controls on "+str(i))
				_require(seen.has("gatekeeper"),"missing gatekeeper on "+str(i))
				_require(int(counts.get("shape",0))>0 and int(counts.get("light",0))>0,"missing architecture on "+str(i))
		visit.active=false
		visit.queue_free()
		await process_frame
		await process_frame
	out.close();summary.close()
	if matrices!=null:matrices.close()
	print("MODEL_INDEX_RESULT zones=",digest.size()," errors=",errors.size())
	quit(0 if errors.is_empty() and digest.size()==5 else 1)
