extends SceneTree
## Lv2 is a physical packing mechanism, not extra job authority.
const Machines:=preload("res://scripts/farm_automation_machinery.gd")
var n:=0
var f:=0

func _initialize()->void:
	print("HARVEST_UPGRADE_PID ",OS.get_process_id())
	create_timer(12.).timeout.connect(func():quit(90))
	call_deferred("_run")

func check(ok:bool,what:String)->void:
	n+=1
	if not ok:
		f+=1
		push_error(what)

func _bounds(part:Node3D,body:Node3D)->AABB:
	var result:=AABB()
	var first:=true
	for mesh:MeshInstance3D in part.find_children("*","MeshInstance3D",true,false):
		if not mesh.is_visible_in_tree():continue
		var unit:Transform3D=body.global_transform.affine_inverse()*mesh.global_transform
		var shape:AABB=unit*mesh.get_aabb()
		result=shape if first else result.merge(shape)
		first=false
	return result

func _run()->void:
	var h:=Machines.build("harvest",Vector3.LEFT)
	root.add_child(h)
	h.position=Vector3(7.,.4,-3.)
	h.scale=Vector3.ONE*.62
	var body:=h.get_node("MachineryBody") as Node3D
	var stock:=body.get_node("SourceChassis").find_child("grain-body",true,false) as Node3D
	var shell:=_bounds(body,body)
	check(is_instance_valid(stock) and stock.visible and not h.is_processing() and h.get_meta("automation_level")==1,"old CC0 combine remains unchanged at Level 1")
	var points:Array[Vector3]=[Vector3(-2.,0,1.6),Vector3(-4.,0,1.6)]
	h.play(points,.3)
	var paid:PackedVector3Array=h.target_points()
	h._process(.15)
	var position_at_upgrade:Vector3=body.position
	h.set_automation_level(2)
	check(body.position==position_at_upgrade and h.target_points()==paid and h.is_processing(),"level change never discards/replays already accepted beds")
	var deck:=body.get_node("HarvestPackingDeck") as Node3D
	var box:=_bounds(deck,body)
	print("HARVEST_UPGRADE_BOUNDS stock=",shell," deck=",box)
	check(deck.visible and not stock.visible and h.get_meta("automation_level")==2,"new machinery replaces old grain-bin instead of overlapping")
	check(deck.has_node("CrateL/WoodPallet") and deck.has_node("CrateR/WoodPallet") and deck.has_node("SplitChute") and deck.has_node("BeltFlight5"),"two actual crates, real delivery chute and moving track")
	check(box.position.x>=shell.position.x-.02 and box.end.x<=shell.end.x+.02 and box.position.z>=shell.position.z-.01 and box.end.z<=shell.end.z+.01 and box.end.y>shell.end.y+.05,"packing deck rises visibly and stays inside original parking footprint")
	check(h.find_children("*","CollisionObject3D",true,false).is_empty(),"upgrade does not add a gameplay collision object")
	var legs:Array[float]=h.get("_leg_times")
	var assigned:Array[int]=h.get("_leg_targets")
	var seen:Array[int]=[]
	var first_work:=0.
	var last_work:=0.
	var start:=0.
	for i in legs.size():
		if assigned[i]>=0:
			seen.append(assigned[i])
			if seen.size()==1:first_work=start
			else:last_work=start
		start+=legs[i]
	check(seen==[0,1],"harvester visits both and only the accepted beds before parking")
	var flight:=deck.get_node("BeltFlight0") as Node3D
	var gate:=deck.get_node("DropGate") as Node3D
	var still:=flight.position
	h._process(first_work+.25-.15)
	check(flight.position.distance_to(still)>.03 and gate.rotation.x<-.3,"track and diverter respond to first actual bed")
	h._process(last_work-first_work)
	check(gate.rotation.x>.3,"second actual bed selects second chute")
	h._process(8.)
	check(not h.is_processing() and gate.rotation.x==0. and flight.position.is_equal_approx(still) and h.target_points().is_empty() and body.position==Vector3.ZERO,"conveyor stops with job and tractor parks")
	h.set_automation_level(1)
	h.set_automation_level(2)
	check(stock.visible==false and body.get_node("HarvestPackingDeck")==deck and not h.is_processing(),"gear is reused and changing it never initiates work")
	h.free()
	print("HARVEST_UPGRADE_RESULT ",n-f,"/",n)
	quit(1 if f else 0)
