extends SceneTree
const ART:=preload("res://scripts/casino_race_controls.gd")
const VIEW:=preload("res://scripts/casino_world_camera.gd")
const FIRST_HINT:=preload("res://scripts/casino_hint_race.gd")
var failures:=0
var checks:=0
func _initialize()->void:
	call_deferred("_run")
func expect(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		printerr("FAIL: ",why)
		failures+=1
func register_value(model:ART) -> Array[String]:
	return [model._finish_readout[0].text,model._finish_readout[1].text]

func register_geometry(model:ART, room:Node3D)->void:
	var sign_node:=model.get_node("RaceFinishRegister") as Node3D
	expect(sign_node.find_children("*","CollisionObject3D",true,false).is_empty(),"finish register is not a physical action or blocker")
	var viewport:=SubViewport.new()
	viewport.world_3d=room.get_world_3d()
	root.add_child(viewport)
	var observer:=Node3D.new()
	viewport.add_child(observer)
	var view:=Camera3D.new()
	view.fov=68.
	view.near=.055
	view.position.y=1.66
	observer.add_child(view)
	for viewport_size:Vector2i in [Vector2i(900,600),Vector2i(1280,800)]:
		viewport.size=viewport_size
		for eye:Vector3 in [Vector3(6.50,0.,-1.25),Vector3(6.34,0.,-.94)]:
			observer.position=eye
			var pose:=VIEW.plan(view,3,"secondary",Vector2(.50,.40),true)
			expect(not pose.is_empty(),"normal standing camera can frame the race")
			if pose.is_empty():continue
			view.transform=pose.transform
			for number:Label3D in model._finish_readout:
				var local:=Vector3(0,number.pixel_size*number.font_size*.50,0)
				var mid:=view.unproject_position(number.global_position)
				var height:float=view.unproject_position(number.to_global(local)).distance_to(view.unproject_position(number.to_global(-local)))
				var uv:=mid/Vector2(viewport_size)
				var front:=number.global_basis.z.dot((view.global_position-number.global_position).normalized())
				expect(not view.is_position_behind(number.global_position) and uv.x>.05 and uv.x<.95 and uv.y>.06 and uv.y<.83 and front>.50 and height>=13.,
					"both numbers face player and clear bottom prompt %s at %s (uv %s, %dpx)"%[viewport_size,eye,uv,int(height)])
			for engraving:Label3D in model.find_children("LaneNumber","Label3D",true,false)+[model._inscriptions["start"]]:
				var uv:=view.unproject_position(engraving.global_position)/Vector2(viewport_size)
				var facing:=engraving.global_basis.z.dot((view.global_position-engraving.global_position).normalized())
				expect(not view.is_position_behind(engraving.global_position) and uv.x>.03 and uv.x<.97 and uv.y>.05 and uv.y<.84 and facing>.30,
					"paddle number and separate bell label survive default standing frame %s at %s" % [engraving.text,uv])
	viewport.queue_free()

func first_use()->void:
	var draft:= {"choice":"","stake":60,"qualified":true,"enough":true,"can_commit":false,"phase":"idle"}
	expect(FIRST_HINT.next(draft).contains("鞍布编号"),"idle copy maps paddles to the actual numbered saddles")
	draft["choice"]="unknown"
	expect(FIRST_HINT.next(draft).contains("号码牌"),"invalid choice gives no start instruction")
	for i in 3:
		draft["choice"]=ART.LANES[i]
		draft["can_commit"]=false
		expect(FIRST_HINT.next(draft).contains("筹码筒"),"unarmed valid selection points to the counter, not the bell")
		draft["can_commit"]=true
		expect(FIRST_HINT.next(draft).contains("%d 号"%(i+1)) and FIRST_HINT.next(draft).contains("发车铃"),
			"armed copy combines exact saddle number and independent bell")
	draft["stake"]=0
	expect(not FIRST_HINT.next(draft).contains("发车铃"),"zero stake cannot show commit")
	draft["stake"]=60
	for flag:String in ["qualified","enough"]:
		draft[flag]=false
		expect(FIRST_HINT.next(draft).is_empty(),"shared missing eligibility or funds copy has priority")
		draft[flag]=true
	for phase:String in ["running","observing","revealing","busy","unknown"]:
		draft["phase"]=phase
		expect(FIRST_HINT.next(draft).is_empty(),"no first-use prompts during %s"%phase)

func _run()->void:
	first_use()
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
	register_geometry(model,room)
	expect(model._inscriptions["start"].text=="发车铃" and model._inscriptions["start"].get_parent().name=="BellBayPlaque",
		"start is engraved on a dedicated plaque, not another paddle")
	for i in 3:
		var control_caption:=model._moving_parts[ART.LANES[i]].get_node("LaneNumber") as Label3D
		var cloth:=mount.get_node("WoodHorse%d/RaceSilks"%i)
		var stitched:=cloth.find_children("*","Label3D",true,false)
		# Sibling name collision may suffix the second matched label.
		expect(stitched.size()==2 and stitched.all(func(n:Label3D)->bool:return n.text==control_caption.text)
			and control_caption.text==str(i+1),"brass paddle corresponds to the exact number sewn on both flanks")
	for lane in 3:
		model.set_state(ART.LANES[lane],60,true)
		for i in 3:
			expect(model._silk_pins[i].visible==(i==lane),"lane pins %d/%d"%[i,lane])
			expect(model._silk_knots[i].visible==(i==lane),"draft ties a silk knot only to selected runner")
	model.set_state("",60,false)
	var short_race:={"id":"race","ok":true,"choice":"rose","values":[0,0,0,0]}
	var long_race:={"id":"race","ok":true,"choice":"rose","values":[0,1,2,0,1,2,0,1,2,0]}
	var tapes:=model._starting_tapes
	expect(tapes.get_parent().find_children("LaneSilk*","MeshInstance3D",true,false).size()==3,"three lane tapes mounted on the same carriage")
	for sample:Dictionary in [short_race,long_race]:
		var duration:float=.20+.19*sample["values"].size()
		for seconds:float in [0.,.10,.20]:
			mount.call("present",sample,seconds/duration)
			expect(is_equal_approx(tapes.position.y,ART.GATE_REST+ART.GATE_LIFT*smoothstep(0.,.20,seconds)),"linked tapes clear before first beat at %.2f seconds"%seconds)
			expect(is_equal_approx((mount.get_node("WoodHorse0") as Node3D).position.x,-1.09),"horses remain at start throughout gate lift")
			expect(model._winner==-1 and model._silk_knots[1].visible and not model._silk_knots[0].visible,"tracking choice never foretells actual finish")
		mount.call("present",sample,1.)
		expect(model._winner==0 and not model._silk_knots[1].visible and tapes.position.y>.52,"direct finish has open gate, actual flag and no stale choice")
		mount.call("present",{},0.)
		expect(is_equal_approx(tapes.position.y,ART.GATE_REST) and model._winner==-1,"idle resets the carriage and finish together")
	# Exact terminal proof: all nine combinations, including the two cases of
	# a selected winner vs a different winner, use the identical two windows.
	for winner in 3:
		for chosen in 3:
			var recorded:={"id":"race","ok":true,"choice":ART.LANES[chosen],"values":[winner,winner,winner,winner]}
			mount.call("present",recorded,.999)
			expect(register_value(model)==["—","—"],"no early finish readout")
			mount.call("present",recorded,1.)
			expect(register_value(model)==[str(chosen+1),str(winner+1)],"stored ticket and true champion remain separate")
			model.set_state(ART.LANES[(chosen+1)%3],65,true)
			expect(register_value(model)==[str(chosen+1),str(winner+1)],"another draft cannot alter the settled receipt")
			recorded["ok"]=false
			mount.call("present",recorded,1.)
			expect(register_value(model)==["—","—"],"invalid frame clears both windows")
	mount.call("present",{"id":"race","choice":"unsupported","values":[2,2,2,2]},1.)
	expect(register_value(model)==["—","3"],"unknown ticket never fabricates choice or masks a valid finish")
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
