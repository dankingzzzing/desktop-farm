extends SceneTree
const ART:=preload("res://scripts/casino_race_controls.gd")
var failures:=0
var checks:=0
func _initialize()->void:
	call_deferred("_run")
func expect(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		printerr("FAIL: ",why)
		failures+=1
func _run()->void:
	print("RACE_INSTRUMENT_PID ",OS.get_process_id())
	var architect:=preload("res://scripts/casino_art.gd").new()
	var room:Node3D=architect.build_floor(3)
	root.add_child(room)
	architect.free()
	var mount:=room.get_node("CasinoLiveSecondary") as Node3D
	var model:=mount.get_node_or_null("RaceControls") as ART
	if not model:
		model=ART.new()
		mount.add_child(model.build())
	await physics_frame
	await physics_frame
	for a:String in ART.ACTIONS:
		var target:=model.control_target(a)
		for eye:Vector3 in [Vector3(6.5,1.66,-.97),Vector3(6.38,1.65,-.84)]:
			var hit:=mount.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,target,1|64))
			expect(not hit.is_empty() and hit.collider.get_meta(ART.META,"")==a,"touch %s from %s"%[a,eye])
	for lane in 3:
		model.set_state(ART.LANES[lane],60,true)
		for i in 3:
			expect(model._silk_pins[i].visible==(i==lane),"lane pins %d/%d"%[i,lane])
	for lane in [-1,0,1,2,9]:
		model.set_finish(lane)
		for i in 3:expect(model._pennants[i].visible==(i==lane),"finish signals %d/%d"%[i,lane])
	for lane in 3:
		var bad:={"id":"race","ok":true,"values":[lane,lane,lane,lane,lane]}
		mount.call("present",bad,1.)
		expect(model._winner==-1,"overlong post-finish data cannot hoist a flag")
		var result:={"id":"race","ok":true,"values":[lane,lane,lane,lane]}
		mount.call("present",result,.60)
		expect(model._winner==-1,"no predictive finish signal")
		var horse:=mount.get_node("WoodHorse%d"%lane) as Node3D
		var silks:=horse.get_node("RaceSilks").find_children("*","Label3D",true,false)
		expect(silks.size()==2 and silks.all(func(n:Label3D)->bool:return n.text==str(lane+1)),"matching number sewn on both horse flanks")
		mount.call("present",result,.96)
		expect(horse.position.x<.798 and model._winner==-1,"no early finish or pre-raised flag")
		mount.call("present",result,1.)
		var nose:=mount.to_local(horse.to_global(Vector3(.30,.33,0.)))
		expect(absf(nose.x-1.10)<.001,"nose touches the chequered line as flag rises")
		expect(model._winner==lane and absf(horse.position.x-.80)<.001,"physical winner and fourth step agree: %d"%lane)
		result["ok"]=false
		mount.call("present",result,1.)
		expect(model._winner==-1,"failed receipt clears previous winner")
		result["ok"]=true
		result["id"]="peg"
		mount.call("present",result,1.)
		expect(model._winner==-1,"other station cannot change the finish signal")
	print("RACE_INSTRUMENT ",checks-failures,"/",checks)
	quit(1 if failures else 0)
