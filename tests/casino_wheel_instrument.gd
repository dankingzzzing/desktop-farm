extends SceneTree
## Free-standing ray and selection checks, independent of production save data.
const ART:=preload("res://scripts/casino_wheel_controls.gd")
const HINT:=preload("res://scripts/casino_hint_wheel.gd")
var failures:=0
func _initialize()->void:
	create_timer(35.).timeout.connect(func():quit(90))
	call_deferred("_run")
func expect(ok:bool,why:String)->void:
	if not ok:
		printerr("FAIL: ",why)
		failures+=1
func _run()->void:
	print("WHEEL_INSTRUMENT_PID ",OS.get_process_id())
	var architect:=preload("res://scripts/casino_art.gd").new()
	var room:Node3D=architect.build_floor(3)
	root.add_child(room)
	architect.free()
	var mount:=room.get_node("CasinoLiveTable") as Node3D
	if not mount:
		quit(4)
		return
	var model:=mount.get_node_or_null("WheelControls") as ART
	if not model:
		model=ART.new()
		mount.add_child(model.build())
	await physics_frame
	await physics_frame
	var controls:=ART.ACTIONS.duplicate()
	for n:int in ART.STOPS:
		controls.append("number:%d"%n)
	var economy:=preload("res://scripts/casino_economy.gd")
	for n in 37:
		var presses:=37
		for stop:int in ART.STOPS:
			presses=mini(presses,1+mini(posmod(n-stop,37),posmod(stop-n,37)))
		expect(presses<=6 and economy.wheel_market("number:%d"%n)!=Vector2i.ZERO,"legal exact number reachable in at most six presses: %d"%n)
	for a:String in controls:
		var target:=model.control_target(a)
		for eye:Vector3 in [Vector3(0,1.74,2.30),Vector3(-.12,1.72,2.45)]:
			var hit:=mount.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,target,1|64))
			expect(not hit.is_empty() and hit.collider.get_meta(ART.META,"")==a,"touch %s from %s"%[a,eye])
	expect(model._legend.text=="未选","never preselect a wager")
	var group:=model.get_node("Telegraph/MarketGroupStamp") as Label3D
	var number:=model.get_node("Telegraph/NumberDialLegend") as Label3D
	expect(group.text=="组选" and number.text=="单号微调" and group.position.x<number.position.x,"separate left group and right exact-number legends")
	expect(model._inscriptions["spin"].text=="启轮","unarmed release lever labels purpose without saying ready")
	model.set_state("green",60,true)
	expect(model._inscriptions["spin"].text=="确认启轮","ready release lever is distinct from selection")
	model.set_state("number:0",60,false,true)
	expect(model._inscriptions["spin"].text=="转动中","busy lever does not ask to launch")
	_check_hint()
	for i in 37:
		model.set_state("number:%d"%i,60,true)
		expect(model._legend.text=="直押 %d"%i,"precise register %d"%i)
		for n:int in ART.STOPS:
			expect(model._pointers["number:%d"%n].visible == (i==n),"only active exact detent rises")
		expect(not model._pointers["green"].visible,"exact zero is not the green field")
	for a:String in ART.LEGEND:
		model.set_state(a,60,true)
		expect(model._legend.text==ART.LEGEND[a] and model._pointers[a].visible,"raised selector "+a)
	model.set_state("",60,false)
	expect(model._legend.text=="未选","idle reset")
	var ball:=mount.get_node("ActualPocketBall") as MeshInstance3D
	var tag:=mount.get_node("RecordedValueTag") as Node3D
	var rotor:=mount.get_node("TurningPocketRing") as MeshInstance3D
	var marker:=mount.get_node("SettledPocketIndex") as Node3D
	expect(not marker.visible,"no pocket marker upon entering the unloaded table")
	# Check the actual world inscription through both measured eye positions:
	# overlap with even a non-colliding piece of the console fails this check.
	var face:=tag.get_node("ActualValue") as Label3D
	expect(face.pixel_size >= .001, "enlarged physical readout glyph size")
	var shell:=model.find_children("*","MeshInstance3D",true,false)
	for eye:Vector3 in [Vector3(0,1.75,2.3),Vector3(0,1.75,2.50)]:
		for x:float in [-.15,0.,.15]:
			var end:=face.to_global(Vector3(x,-.021,0.))
			var clear:=true
			for mesh:MeshInstance3D in shell:
				if mesh.get_aabb().intersects_segment(mesh.to_local(eye),mesh.to_local(end))!=null:
					clear=false
					break
			expect(clear,"world receipt face not masked by physical register %s/%s"%[eye,x])
	var order:Array=mount.get_script().get_script_constant_map()["WHEEL_ORDER"]
	for value in 37:
		var record:={"id":"wheel","ok":true,"values":[value]}
		mount.call("present",record,.14)
		expect(ball.visible and rotor.visible and not tag.visible and not marker.visible,"visible outer lap before receipt %d"%value)
		var before:=ball.position
		mount.call("present",record,.46)
		expect(before.distance_to(ball.position)>.06 and not tag.visible,"neutral ball visibly travels before settling")
		mount.call("present",record,.83999)
		expect(not marker.visible and not tag.visible,"neither marker nor readout appears before real landing")
		mount.call("present",record,.84)
		var a:=float(order.find(value))*TAU/37.
		var finish:=Vector3(-.26+.56*sin(a),.267,.56*cos(a))
		expect(ball.position.distance_to(finish)<.001 and tag.visible and absf(rotor.rotation.y)<.001,"pocket, ball and engraved tag agree %d"%value)
		var radial:Vector3=(ball.position-rotor.position)*Vector3(1,0,1)
		expect(marker.visible and marker.transform.basis.z.dot(radial.normalized())>.99999,"raised arrow matches authoritative slot %d"%value)
		var tone:="绿" if value==0 else ("红" if value in economy.RED_POCKETS else "黑")
		expect(face.text=="%d · %s"%[value,tone],"exact number and color word from same result")
		for tip:Node in marker.get_children():
			var piece:=tip as MeshInstance3D
			var corner:=piece.get_aabb()
			var safe:=true
			for x:float in [corner.position.x,corner.end.x]:
				for z:float in [corner.position.z,corner.end.z]:
					var vertex:=piece.transform*Vector3(x,0.,z)
					safe=safe and absf(atan2(vertex.x,vertex.z)) < PI/37. and vertex.length()>.645
			expect(safe,"raised mark fits one sector and stays clear of the settled ball")
	mount.call("present",{"ok":false,"values":[26]},1.)
	expect(not ball.visible and not tag.visible and not marker.visible,"failed record clears newest readout and marker")
	mount.call("present",{"values":[37]},1.)
	expect(not ball.visible and not tag.visible and not marker.visible,"invalid pocket cannot appear")
	print("WHEEL_INSTRUMENT checks ended: ",failures," failure(s)")
	quit(1 if failures else 0)

func _check_hint() -> void:
	var state:={"phase":"idle","qualified":true,"enough":true,"can_commit":false,"choice":"","stake":60}
	var idle:=HINT.next(state)
	expect(idle.contains("组选") and idle.contains("单号") and idle.contains("不扣筹码"),"first-use footer names both independent choice categories")
	state.merge({"can_commit":true,"choice":"number:0"},true)
	expect(HINT.next(state).contains("单号 0") and HINT.next(state).contains("±"),"number-zero guide reports exact zero rather than green market")
	state["choice"]="green"
	expect(HINT.next(state).contains("已选组选") and not HINT.next(state).contains("单号 0"),"green market remains a separate option")
	state["can_commit"]=false
	expect(HINT.next(state).contains("筹码钮") and not HINT.next(state).contains("启轮"),"unavailable stake guide never asks for commit")
	for phase:String in ["observing","running","revealing","settled"]:
		state["phase"]=phase
		expect(HINT.next(state).is_empty()==(phase!="settled"),"live replay/interaction messaging is not overridden: "+phase)
	state["enough"]=false
	expect(HINT.next(state).is_empty(),"shared funds warning remains primary")
	state["enough"]=true
	state["qualified"]=false
	expect(HINT.next(state).is_empty(),"shared floor eligibility warning remains primary")
