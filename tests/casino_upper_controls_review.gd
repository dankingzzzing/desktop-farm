extends "res://tests/casino_staff_lift.gd"
## Real foreground first-person inputs on an isolated, explicitly empty synthetic save.
const MAIN_RULES := preload("res://scripts/casino_economy.gd")
const SIDE_RULES := preload("res://scripts/casino_side.gd")
const CONFIG := {
	"race":{"floor":3,"side":true,"node":"RaceControls","choices":["jade","rose","gold"],"confirm":"start"},
	"wheel":{"floor":3,"side":false,"node":"WheelControls","choices":["red","black","green","odd","even","dozen:1","dozen:2","dozen:3"],"confirm":"spin","extras":["number_down","number_up"]},
	"cup":{"floor":2,"side":true,"node":"CupControls","choices":["left","middle","right"],"confirm":"reveal","extras":["observe"]},
	"cards":{"floor":2,"side":false,"node":"CardControls","tag":"casino_card_action","choices":["high","low"],"confirm":"deal"},
}
var spec: Dictionary
var kind := "cards"
var station := "table"
var control: Node3D
var actor: Node3D
var observed: Dictionary = {}
const COINS := 100500
const CHIPS := 400

func _initialize() -> void:
	print("CASINO_PHYSICAL_PID ",OS.get_process_id())
	create_timer(105.).timeout.connect(func():quit(90))
	call_deferred("_run")

func aim(action:String, at:Variant=null) -> bool:
	var point:Vector3=control.control_target(action) if at==null else at
	var eye:=visit.view as Camera3D
	var old:=eye.rotation
	eye.look_at(point,Vector3.UP)
	if visit._spatial_mode and visit._can_point_at_control():
		var desired:=eye.rotation
		eye.rotation=old
		var motion:=InputEventMouseMotion.new()
		motion.screen_relative=Vector2(-wrapf(desired.y-old.y,-PI,PI),old.x-desired.x)/.0021
		if not visit.handle_input(motion):return false
	await physics_frame
	var actual:String=visit._looked_spatial_action(station)
	if actual!=action and visit._target()==station:
		var q:=PhysicsRayQueryParameters3D.create(eye.global_position,eye.global_position-eye.global_basis.z*5.,65,[visit.body.get_rid()])
		var hit:=eye.get_world_3d().direct_space_state.intersect_ray(q)
		var owner:=hit.get("collider") as Node
		print("PICK_MISS wanted=",action," actual=",actual," hit=",owner.get_path() if owner else "-"," target=",point," eye=",eye.global_position," distance=",point.distance_to(eye.global_position))
	return actual==action

func push_action(mouse:=false) -> bool:
	if not mouse or DisplayServer.get_name()=="headless":return visit.handle_input(key_down(KEY_E))
	var p:=InputEventMouseButton.new()
	p.button_index=MOUSE_BUTTON_LEFT
	p.pressed=true
	var received:bool=visit.handle_input(p)
	p.pressed=false
	visit.handle_input(p)
	return received

func picture(suffix:String) -> void:
	await record_frame(kind+"_"+suffix,true)

func in_frame(point:Vector3) -> bool:
	var camera:=visit.view as Camera3D
	return not camera.is_position_behind(point) and Rect2(Vector2.ZERO,Vector2(visit.room.size)).grow(-3.).has_point(camera.unproject_position(point))

func not_hidden_by_hint(point:Vector3) -> bool:
	var camera:=visit.view as Camera3D
	var logical:=root.get_visible_rect().size
	var projected:=camera.unproject_position(point)*logical/Vector2(visit.room.size)
	var footer:=visit.screen._hint_card as Control
	return in_frame(point) and not (footer.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,footer.size)).grow(3.).has_point(projected)

func card_faces_regression() -> bool:
	# Separate, detached read-only presentation tests for face cards and ties.
	var inspector:Node3D=load("res://scripts/casino_world_main.gd").build("cards")
	var passed:=true
	for pair:Array in [[12,25],[11,10],[9,0]]:
		inspector.call("present",{"values":pair},1.)
		for i in range(2):
			var face:=inspector.get_node("DealtCard%d/Face"%(i+1))
			passed=passed and face.visible and face.get_node("Suit").text+face.get_node("Rank").text==MAIN_RULES.card_label(int(pair[i]))
	inspector.call("present",{"values":[12,12]},1.)
	passed=passed and not inspector.get_node("DealtCard1/Face").visible
	inspector.free()
	return verify(passed,"high ranks A/K/Q/J and paired ranks displayed by card ID; duplicate same card rejected")

func no_prereveal() -> bool:
	if kind=="wheel":return not actor.get_node("ActualPocketBall").visible and not actor.get_node("RecordedValueTag").visible
	if kind=="race":
		for i in 3:
			if absf(actor.get_node("WoodHorse%d"%i).position.x+1.09)>.015 or control.get_node("FinishSignal%d/WinningPennant"%(i+1)).visible:return false
	if kind=="cup":return not actor.get_node("ObservationFlower").visible
	if kind=="cards":
		return not actor.get_node("DealtCard1/Face").visible and not actor.get_node("DealtCard2/Face").visible and not actor.get_node("CardReadingStand/TiltedBoard/RecordedValueTag").visible
	return true

func observation(expected_rng:RandomNumberGenerator) -> bool:
	var flower:=actor.get_node("ObservationFlower") as MeshInstance3D
	var cups:Array[MeshInstance3D]=[]
	for i in 3:cups.append(actor.get_node("CeramicCup%d"%i) as MeshInstance3D)
	if not verify(cups[0].mesh==cups[1].mesh and cups[0].mesh==cups[2].mesh,"three physically indistinguishable porcelain cups share visible geometry"):return false
	var disk:String=FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json"))
	var before_wallet:int=farm.casino_chips
	var before_history:int=visit.screen._history.size()
	var start_pose:Array=[]
	for cup in cups:start_pose.append(cup.position)
	observed=SIDE_RULES.cup_challenge(expected_rng)
	if not verify(await aim("observe"),"aim reaches free bell"):return false
	if DisplayServer.get_name()!="headless":
		visit._refresh_spatial_controls(0.)
		if not verify(visit.screen._reticle.mode=="ready","free bell shows solid ring before round is ready"):return false
	if not verify(push_action(true) and visit._cup==observed and visit._rng.state==expected_rng.state and flower.visible and not visit.screen.can_confirm_round(),
		"free bell starts one recorded swap sequence with initial flower revealed"):return false
	if DisplayServer.get_name()!="headless":
		visit._refresh_spatial_controls(0.)
		if not verify(visit.screen._reticle.mode=="blocked","free bell has a segmented ring while busy"):return false
	var watch:=create_timer(8.)
	var changed:=false
	var covered:=false
	push_action(true)
	while watch.time_left>0. and visit.screen._tableau.busy:
		await process_frame
		for i in 3:
			if absf(cups[i].position.x-float(start_pose[i].x))>.04:
				changed=true
				if not flower.visible:covered=true
	if not verify(changed and covered and not flower.visible and visit.screen.can_confirm_round() and visit._cup==observed and visit._rng.state==expected_rng.state and visit.screen._history.size()==before_history and farm.casino_chips==before_wallet and FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json"))==disk,
		"three-swap challenge moves unmarked cups while covered; no payment or saved write"):return false
	return true

func legible_world_label(tag:Label3D) -> bool:
	var camera:=visit.view as Camera3D
	var target:=visit.room as SubViewport
	var box:=tag.get_aabb()
	var bounds:=Rect2(camera.unproject_position(tag.to_global(box.get_center())),Vector2.ZERO)
	for i in 8:bounds=bounds.expand(camera.unproject_position(tag.to_global(box.get_endpoint(i))))
	var clip:=Rect2i(bounds.grow(3.).intersection(Rect2(Vector2.ZERO,Vector2(target.size))))
	var old:=paused
	paused=true
	await RenderingServer.frame_post_draw
	var first:Image=target.get_texture().get_image()
	tag.visible=false
	await RenderingServer.frame_post_draw
	var blank:Image=target.get_texture().get_image()
	tag.visible=true
	await RenderingServer.frame_post_draw
	var restored:Image=target.get_texture().get_image()
	paused=old
	var ink:=0
	for y in range(clip.position.y,clip.end.y):
		for x in range(clip.position.x,clip.end.x):
			var a:=first.get_pixel(x,y)
			var b:=blank.get_pixel(x,y)
			var c:=restored.get_pixel(x,y)
			if absf(a.get_luminance()-b.get_luminance())>.08 and absf(c.get_luminance()-b.get_luminance())>.08 and absf(c.get_luminance()-a.get_luminance())<.06:ink+=1
	print("PHYSICAL_GLYPH_INK ",tag.name," stable_changed_pixels=",ink," projected=",bounds.size)
	return verify(ink>=22 and bounds.size.y>=9.,"actual 3D inscription changes readable glyph pixels, not just a positioned invisible label")

func wheel_lands(wheel:Node3D,pocket:int) -> bool:
	var ring:=wheel.get_node("TurningPocketRing") as MeshInstance3D
	var ball:=wheel.get_node("ActualPocketBall") as MeshInstance3D
	var readout:=wheel.get_node("RecordedValueTag/ActualValue") as Label3D
	var local:=ball.position-ring.position
	var slot:=posmod(roundi(atan2(local.x,local.z)*37./TAU),37)
	var order:Array=wheel.get_script().get_script_constant_map()["WHEEL_ORDER"]
	return ball.visible and order[slot]==pocket and readout.text.begins_with(str(pocket)+" · ")

func wheel_market_regression() -> bool:
	var inspector:Node3D=load("res://scripts/casino_world_main.gd").build("wheel")
	var equal:=true
	for n in 37:
		inspector.call("present",{"values":[n]},.35)
		var live_ball:=inspector.get_node("ActualPocketBall") as MeshInstance3D
		var ring:=inspector.get_node("TurningPocketRing") as MeshInstance3D
		equal=equal and live_ball.visible and not inspector.get_node("RecordedValueTag").visible and Vector2(live_ball.position.x-ring.position.x,live_ball.position.z-ring.position.z).length()>.7
		inspector.call("present",{"values":[n]},1.)
		equal=equal and wheel_lands(inspector,n)
	inspector.free()
	return verify(equal,"all 37 real numbered slots match actual ball angle; no false early pocket")

func race_at_finish(frame:Node3D,path:Array) -> bool:
	var beats:=[path.count(0),path.count(1),path.count(2)]
	for lane in 3:
		var horse:=frame.get_node("WoodHorse%d"%lane) as MeshInstance3D
		if absf(horse.position.x-(-1.09+.4725*float(beats[lane])))>.008 or absf(horse.position.z-.48*(lane-1))>.01:return false
	return beats.count(4)==1 and beats[int(path[-1])]==4

func race_extremes() -> bool:
	var inspector:Node3D=load("res://scripts/casino_world_side.gd").build("race")
	var correct:=true
	for path:Array in [[0,0,0,0],[1,1,1,1],[2,2,2,2],[0,1,2,0,1,2,0,1,2,1]]:
		inspector.call("present",{"values":path},1.)
		correct=correct and race_at_finish(inspector,path)
	inspector.call("present",{"values":[0,0,0,0,2]},1.)
	for i in 3:correct=correct and is_equal_approx(inspector.get_node("WoodHorse%d"%i).position.x,-1.09)
	inspector.free()
	return verify(correct,"4 and 10 beat paths place every horse at its own distance; no movement after invalid post-finish data")

func assert_record(values:Array) -> bool:
	if kind=="race":
		var winner:int=values[-1]
		var horse:=actor.get_node("WoodHorse%d"%winner) as MeshInstance3D
		if not verify(race_at_finish(actor,values) and str(visit.screen._record.outcome).contains(SIDE_RULES.LANES[winner]),"physical winning horse crosses fourth mark, both other lanes and receipt match all recorded beats"):return false
		for i in 3:
			var flag:=control.get_node("FinishSignal%d/WinningPennant"%(i+1)) as Node3D
			if not verify(flag.visible==(i==winner),"finish post signals only the recorded winning lane "+str(i+1)):return false
		if not await visible_pixels([horse],"actual winning wooden horse in its lane",visit.view,visit.room):return false
		var silk:=control.get_node("FinishSignal%d/WinningPennant/Silk"%(winner+1)) as MeshInstance3D
		if not await visible_pixels([silk],"finish pennant visible above its winning physical lane",visit.view,visit.room):return false
	if kind=="wheel":
		var ball:=actor.get_node("ActualPocketBall") as MeshInstance3D
		var tag:=actor.get_node("RecordedValueTag/ActualValue") as Label3D
		if not verify(wheel_lands(actor,int(values[0])) and not_hidden_by_hint(tag.global_position),"physical settled ball and color-number engraving match the receipt"):return false
		if not await visible_pixels([ball],"actual wheel ball at its final numbered pocket",visit.view,visit.room):return false
		if not await legible_world_label(tag):return false
	if kind=="cup":
		var flower:=actor.get_node("ObservationFlower") as MeshInstance3D
		var seat:=actor.get_node("CeramicCup%d"%int(values[1])) as MeshInstance3D
		if not verify(values[0]==observed.start and values[1]==SIDE_RULES.cup_end(observed) and flower.visible and absf(seat.position.x-flower.position.x)<.001 and seat.position.y>flower.position.y+.1,
			"lifted ceramic and flower exactly match final recorded physical slot"):return false
		if not await visible_pixels([flower],"revealed flower physically visible",visit.view,visit.room):return false

	if kind=="cards":
		for i in range(2):
			var f:=actor.get_node("DealtCard%d/Face"%(i+1)) as Node3D
			var label:String=MAIN_RULES.card_label(int(values[i]))
			if not verify(f.visible and f.get_node("Suit").text+f.get_node("Rank").text==label,
				"card %d shows the saved rank and suit, not another draw"%(i+1)):return false
		var stock:=actor.get_node("DealtCard1/Face/IvoryStock") as MeshInstance3D
		if not await visible_pixels([stock],"player card visible on actual felt",visit.view,visit.room):return false
		var register := actor.get_node("CardReadingStand/TiltedBoard/RecordedValueTag") as Node3D
		var rank_a:=int(values[0])%13
		var rank_b:=int(values[1])%13
		var mark:=register.get_node("Compare") as Label3D
		var tie_label:=register.get_node("EqualRanks") as Label3D
		for i in 2:
			var rank:=register.get_node("PlayerCard" if i==0 else "DealerCard") as Label3D
			if not verify(rank.is_visible_in_tree() and rank.text==MAIN_RULES.card_label(int(values[i])) and not_hidden_by_hint(rank.global_position),"recorded face %d has its own visible caption above footer"%(i+1)):return false
			if not await legible_world_label(rank):return false
		if not verify(mark.is_visible_in_tree() and mark.text==("=" if rank_a==rank_b else (">" if rank_a>rank_b else "<")) and not_hidden_by_hint(mark.global_position),"paired rank relation is readable without color"):return false
		if not verify(tie_label.visible==(rank_a==rank_b),"tie instruction only shown for matching ranks"):return false
		if tie_label.visible:
			if not verify(tie_label.text=="同点 · 退注" and not_hidden_by_hint(tie_label.global_position),"same rank explicit on actual stand"):return false
			if not await legible_world_label(tie_label):return false
	return true

func fixture_floor() -> bool:
	farm.casino_membership_tier=3
	if not verify(farm.set_casino_wallet(COINS,CHIPS),"isolated fictional wallet"):return false
	visit=load(VISIT_RESOURCE).new()
	root.add_child(visit)
	visit.handle_input(key_down(KEY_ENTER))
	visit.set_physics_process(false)
	# Individual game fixture starts at floor entrance. Entrance, guard, and elevator
	# continuity are tested end-to-end by casino_staff_lift and casino_fitout_walk.
	visit._switch_room(spec.floor)
	await physics_frame
	await physics_frame
	return verify(await leg(Vector2(0.,6.9)),"real visitor capsule approaches from public foyer")

func test_tour() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--game="):kind=arg.trim_prefix("--game=")
	if not verify(CONFIG.has(kind),"explicit registered station "+kind):return false
	spec=CONFIG[kind]
	station="secondary" if spec.side else "table"
	root.size=Vector2i(900,600) if "--narrow" in OS.get_cmdline_user_args() else Vector2i(1280,800)
	if kind=="cards" and not card_faces_regression():return false
	if kind=="wheel" and not wheel_market_regression():return false
	if kind=="race" and not race_extremes():return false
	if not await fixture_floor():return false
	actor=visit.set_piece.get_node("CasinoLiveSecondary" if spec.side else "CasinoLiveTable") as Node3D
	control=actor.get_node_or_null(spec.node) as Node3D
	if not verify(control!=null and control.has_method("control_target") and actor.get_meta("game_kind","")==kind,
		"production "+kind+" actor has its own physical console"):return false
	var confirm:=str(spec.confirm)
	var opts:Array=spec.choices
	var all:=opts.duplicate()
	all.append_array(spec.get("extras",[]))
	all.append_array(["stake",confirm])
	if not verify(not await aim(confirm),"real console cannot be operated from the entrance"):return false
	if not verify(await leg(Vector2(6.5,-1.25) if spec.side else Vector2(0,2.50)) and visit._target()==station,"standing within original station boundary"):return false
	var view:=visit.view as Camera3D
	var body_pose:Transform3D=visit.body.transform
	visit._rng.seed=7615
	if kind=="cards" and "--card-tie" in OS.get_cmdline_user_args():
		# Fixture only: arrange a real identical-rank round and still dispatch
		# through physical input, settlement, and replay, just like any round.
		var arranged:=false
		var picker:=RandomNumberGenerator.new()
		for seed_ in range(512):
			picker.seed=seed_
			var candidate:=picker.state
			if MAIN_RULES.settle(2,COINS,CHIPS,25,"high",picker).push:
				visit._rng.state=candidate
				arranged=true
				break
		if not verify(arranged,"isolated fixture can exercise an actual tie"):return false
	var before:int=visit._rng.state
	var file:String=farm.save_dir.path_join("farm.json")
	var disk:=FileAccess.get_file_as_string(file)
	if DisplayServer.get_name()!="headless":
		visit._capture(true)
		if not verify(await aim(confirm) and push_action(true) and visit._spatial_mode and visit._spatial_choice.is_empty() and no_prereveal() and visit.screen._history.is_empty() and farm.casino_chips==CHIPS,"cold physical confirmation only enters, never settles"):return false
		visit.handle_input(key_down(KEY_ESCAPE))
	# Distinguish ordinary E entry from E aimed at an actual button. The latter
	# intentionally keeps the player's sightline, just like the cold mouse click tested above.
	view.look_at(actor.global_position+Vector3(0,1.75,0),Vector3.UP)
	await physics_frame
	if not verify(visit._looked_spatial_action(station).is_empty(),"ordinary proximity E is not already targeting a physical control"):return false
	var opening:Transform3D=view.transform
	await invoke_world()
	if not verify(visit._spatial_mode and visit._table_target==station and not visit.screen._card.is_visible_in_tree() and visit.screen._hint_card.is_visible_in_tree() and no_prereveal(),"standing view opens with physical controls only, no result"):return false
	var framing:Transform3D=view.transform
	for id:String in all:
		var point:Vector3=control.control_target(id)
		if not in_frame(point) or not not_hidden_by_hint(point):
			var panel:=visit.screen._hint_card as Control
			print("OPEN_CLIP ",id," uv=",view.unproject_position(point)/Vector2(visit.room.size)," footer=",(panel.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,panel.size))," size=",root.get_visible_rect().size," behind=",view.is_position_behind(point))
			await picture("clip_"+id.replace(":","_"))
		if not verify(in_frame(point) and not_hidden_by_hint(point) and view.get_world_3d()==control.get_world_3d(),id+" reachable physical target fits opening frame above hint"):return false
	await picture("01_standing")
	for id:String in all:
		if not verify(await aim(id),"nearest pick matches "+id):return false
	if kind=="cup":
		for k in 3:
			var ceramic:=actor.get_node("CeramicCup%d"%k) as MeshInstance3D
			if not verify(await aim(opts[k],ceramic.to_global(ceramic.get_aabb().get_center())),"actual porcelain body is also independently aimable in seat "+str(k+1)):return false
		if not await aim(confirm):return false
	var blocker:=StaticBody3D.new()
	var collision:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3.ONE*.25
	collision.shape=shape
	blocker.add_child(collision)
	blocker.collision_layer=1
	visit.set_piece.add_child(blocker)
	blocker.global_position=view.global_position.lerp(control.control_target(confirm),.52)
	await physics_frame
	await physics_frame
	var occluded:bool=visit._looked_spatial_action(station).is_empty()
	push_action(true)
	blocker.queue_free()
	await physics_frame
	await physics_frame
	if not verify(occluded and visit._rng.state==before and visit.screen._history.is_empty() and farm.casino_chips==CHIPS,"occluding solid blocks click without spending or RNG"):return false
	if DisplayServer.get_name()=="headless":return true
	if not verify(await aim(confirm) and push_action(true) and visit.screen._history.is_empty() and no_prereveal(),"cold confirmation without a selected outcome is inert"):return false
	visit.handle_input(key_down(KEY_TAB))
	await settle()
	if not verify(not visit._spatial_mode and visit.screen._card.is_visible_in_tree(),"Tab opens explicit fallback"):return false
	visit.handle_input(key_down(KEY_F1))
	if not verify(visit._spatial_mode and not visit.screen._card.is_visible_in_tree() and visit._spatial_choice.is_empty(),"return from accessibility fallback leaves no implicit selection"):return false
	if kind=="cup":
		var prediction:=RandomNumberGenerator.new()
		prediction.state=before
		if not verify(await aim("left") and push_action() and await aim(confirm) and push_action() and visit._cup.is_empty() and visit._rng.state==before and visit.screen._history.is_empty() and farm.casino_chips==CHIPS,"choosing a place then lifting before free observation cannot spend"):return false
		if not await observation(prediction):return false
		before=prediction.state
	for id:String in opts:
		if not verify(await aim(id) and push_action(id!=opts[0]) and visit._spatial_choice==id and visit._rng.state==before and farm.casino_chips==CHIPS and no_prereveal(),"choosing "+id+" on the physical object spends nothing"):return false
	if kind=="wheel":
		if not verify(await aim("number_down") and push_action(true) and visit._spatial_choice=="number:36" and await aim("number_up") and push_action() and visit._spatial_choice=="number:0","both directions wrap 36/0 on the physical two-detent number counter"):return false
		var digits:=true
		for n in range(1,37):digits=push_action() and visit._spatial_choice=="number:"+str(n) and digits
		if not verify(digits and push_action(true) and visit._spatial_choice=="number:0" and visit._rng.state==before and farm.casino_chips==CHIPS,"all 37 numbers are freely reachable without spinning, including 12/13 and 24/25"):return false
	var initial:int=visit._spatial_stake
	if not verify(await aim("stake") and push_action(true) and visit._spatial_stake>initial and visit._rng.state==before and visit.screen._history.is_empty(),"stake control adjusts without starting"):return false
	var wager:int=visit._spatial_stake
	var choice:String=visit._spatial_choice
	view.transform=framing
	await picture("02_choice")
	var pending:String=farm.save_dir.path_join("farm.backup.%d.pending"%OS.get_process_id())
	if not verify(DirAccess.make_dir_absolute(pending)==OK,"intercept only isolated atomic write"):return false
	var failed:=await aim(confirm) and push_action(true)
	var intact:bool=FileAccess.get_file_as_string(file)==disk and farm.casino_chips==CHIPS and visit._rng.state==before and visit.screen._history.is_empty() and no_prereveal()
	if not verify(DirAccess.remove_absolute(pending)==OK and failed and intact,"failed write restores RNG, wallet, disk, and reveals nothing"):return false
	var oracle:=RandomNumberGenerator.new()
	oracle.state=before
	var expected:Dictionary=MAIN_RULES.settle(spec.floor,COINS,CHIPS,wager,choice,oracle) if not spec.side else SIDE_RULES.settle(spec.floor,COINS,CHIPS,wager,choice,oracle,observed)
	if not verify(await aim(confirm) and push_action() and visit.screen._history.size()==1 and visit.screen._record.values==expected.values and visit.screen._record.wager==wager and farm.casino_chips==expected.chips and visit._rng.state==oracle.state and FileAccess.get_file_as_string(file)!=disk,"E on the physical commit saves one authoritative result before replay"):return false
	push_action(true)
	push_action()
	if not verify(visit.screen._history.size()==1 and farm.casino_chips==expected.chips and visit._rng.state==oracle.state,"busy click and E cannot reroll or double debit"):return false
	view.transform=framing
	var collision_free:=create_timer(5.)
	while collision_free.time_left>0. and float(actor.get_meta("replay_progress",0.))<.28:
		await process_frame
	var prog:=float(actor.get_meta("replay_progress",0.))
	if not verify(prog>=.28 and prog<1. and bool(actor.get_meta("recorded_play",false)),"actual 3D actor replays saved result"):return false
	if kind=="race":
		var running:=false
		var no_flags:=true
		for i in 3:
			var horse:=actor.get_node("WoodHorse%d"%i) as MeshInstance3D
			running=running or horse.position.x>-1.04
			no_flags=no_flags and not control.get_node("FinishSignal%d/WinningPennant"%(i+1)).visible
		if not verify(running and no_flags and not race_at_finish(actor,expected.values),"horses visibly leave starting gates before a winner exists"):return false
	var board:Control=visit.screen._tableau
	board.set_process(false)
	await picture("03_live")
	board.set_process(true)
	var timeout:=create_timer(5.)
	while timeout.time_left>0. and float(actor.get_meta("replay_progress",0.))<1.:await process_frame
	if not verify(float(actor.get_meta("replay_progress",0.))>=1. and visit.screen._history.size()==1,"same recorded round completes in world"):return false
	if not await assert_record(expected.values):return false
	await picture("04_result")
	if kind=="cup":
		if not verify(await aim(confirm) and push_action() and visit.screen._history.size()==1 and not visit.screen.can_confirm_round(),"spent challenge cannot lift or settle again"):return false
	else:
		if not verify(await aim(opts[0]) and push_action() and await aim(confirm),"next round armed before focus-out"):return false
	visit.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not verify(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED,"focus loss releases capture"):return false
	push_action(true)
	if not verify(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and visit._rng.state==oracle.state and visit.screen._history.size()==1,"recapture click never starts another round"):return false
	visit.handle_input(key_down(KEY_ESCAPE))
	return verify(not visit.screen.is_open() and view.transform.is_equal_approx(opening) and visit.body.transform.is_equal_approx(body_pose) and farm.casino_chips==expected.chips,"Escape restores original body and eye, without another settlement")
