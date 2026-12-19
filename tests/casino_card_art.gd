extends SceneTree
## Focused checks of the actual physical salon card actor; neither wagers nor real saves.
const MAIN := preload("res://scripts/casino_world_main.gd")
const RULES := preload("res://scripts/casino_economy.gd")
const READOUT := "CardReadingStand/TiltedBoard/RecordedValueTag"
const HINTS := preload("res://scripts/casino_hint_cards.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	print("CARD_ART_PID ",OS.get_process_id())
	call_deferred("_run")

func require(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(msg)

func review_readout(world:Node3D) -> void:
	var readout := world.get_node(READOUT) as Node3D
	var player := readout.get_node("PlayerCard") as Label3D
	var dealer := readout.get_node("DealerCard") as Label3D
	var mark := readout.get_node("Compare") as Label3D
	var tie := readout.get_node("EqualRanks") as Label3D
	require(world.get_node("CardReadingStand").visible and not readout.visible,"Physical stand remains seated while its result is blank")
	require(player.position.x<mark.position.x and mark.position.x<dealer.position.x,"Two columns follow the on-felt order with comparison in the middle")
	var face2:=world.get_node("DealtCard2/Face")
	var record:={"ok":true,"values":[8,21]}
	for progress:float in [0.,.249,.42,.43,.5379]:
		world.present(record,progress)
		require(not readout.visible and player.text.is_empty() and dealer.text.is_empty() and mark.text.is_empty(),"Two-card readout displayed before second face completed %.4f"%progress)
		if progress<.43:
			require(not face2.visible and face2.get_node("Rank").text.is_empty(),"Unrevealed dealer rank was retained or shown")
	world.present(record,.539)
	require(readout.visible and player.text=="♠10" and dealer.text=="♥10" and mark.text=="=" and tie.visible and tie.text=="同点 · 退注","Ten versus ten must show two real suits, equality, and tie instructions")
	require(player.modulate==dealer.modulate and dealer.modulate==tie.modulate,"Result comparison uses the same ink, not color cues")
	for case_:Array in [[12,11,">"],[0,51,"<"],[10,36,"="],[51,50,">"]]:
		world.present({"values":[case_[0],case_[1]],"won":true,"choice":"low"},1.)
		require(player.text==RULES.card_label(case_[0]) and dealer.text==RULES.card_label(case_[1]) and mark.text==case_[2] and tie.visible==(case_[2]=="="),"Frames use shown values rather than payout/choice: "+str(case_))
	for bad:Dictionary in [{"values":[0,0]},{"values":[-1,17]},{"values":[33,52]},{"values":[0,"2"]},{"ok":false,"values":[12,25]},{}]:
		world.present(bad,1.)
		require(not readout.visible and player.text.is_empty() and dealer.text.is_empty() and mark.text.is_empty() and not tie.visible and tie.text.is_empty(),"Invalid/reset frame left stale readout ink")
	require(not face2.visible and face2.get_node("Rank").text.is_empty(),"Whole-table reset did not clear prior round")

func review_first_use(station:Node3D) -> void:
	var guide := station.find_child("PredictionEtching",true,false) as Node3D
	var first := guide.get_node("FirstStep") as Label3D
	var deal := station.find_child("DrawLegend",true,false) as Label3D
	require(first.text=="① 选谁点数大" and deal.text=="② 发牌","Distinct physical groups read select and then deal")
	require(first.global_position.x<deal.global_position.x-.6,"Explanation is adjacent to predictions, outside the lever")
	for action:String in ["high","low"]:
		var pad:=station.find_child("Pick_"+action,true,false) as StaticBody3D
		var pair := pad.get_node("Travel/SizeComparisonStamp") as Node3D
		var player_mesh := pair.get_node("Player/BackOutline") as MeshInstance3D
		var dealer_mesh := pair.get_node("Dealer/BackOutline") as MeshInstance3D
		var player_box := player_mesh.mesh as BoxMesh
		var dealer_box := dealer_mesh.mesh as BoxMesh
		require(player_mesh.global_position.x<dealer_mesh.global_position.x,"Player/dealer left-to-right order must match the real cards")
		require((player_box.size.x>dealer_box.size.x)==(action=="high"),"Neutral outline sizes illustrate the corresponding comparison")
		require(pair.find_children("*","StaticBody3D",true,false).is_empty() and pair.find_children("*","Label3D",true,false).is_empty(),"The stamp is neither a second button nor a preview card value")
	var state:={"choice":"","stake":25,"qualified":true,"enough":true,"can_commit":false,"phase":"idle"}
	require(HINTS.next(state).contains("左玩家，右庄家") and state.choice=="","Idle hint explains the choices without creating one")
	state.choice="high"
	require(HINTS.next(state).is_empty(),"Blocked confirmation defers to the controller")
	state.can_commit=true
	require(HINTS.next(state).contains("玩家") and HINTS.next(state).contains("发牌滑片"),"Prepared first selection leads to its separate next control")
	state.choice="low"
	require(HINTS.next(state).contains("庄家"),"Prepared second selection echoes the draft, not the result")
	state.phase="busy"
	require(HINTS.next(state).is_empty(),"Busy does not suggest another action")
	state.phase="ready"
	state.qualified=false
	require(HINTS.next(state).is_empty(),"Unavailable floors are not prompted")
	state.qualified=true
	state.enough=false
	require(HINTS.next(state).is_empty(),"An insufficient wallet keeps the controller's explanation")

func _run() -> void:
	var world: Node3D = MAIN.build("cards")
	root.add_child(world)
	await physics_frame
	review_readout(world)
	var station: Node3D = world.get_node("CardControls")
	review_first_use(station)
	for action: String in ["high","low","stake","deal"]:
		var hit: Vector3 = station.control_target(action)
		var ray := PhysicsRayQueryParameters3D.create(hit+Vector3(0,1.,.65),hit-Vector3(0,.05,.0325),1<<6)
		var first := world.get_world_3d().direct_space_state.intersect_ray(ray)
		require(not first.is_empty() and first.collider.get_meta("casino_card_action","")==action,"Incorrect physical target " + action)
	var cursor:=station.find_child("DraftCursor",true,false) as Node3D
	var roller:=station.find_child("FeedRoller",true,false) as Node3D
	var foot:=station.find_child("PressureFoot",true,false) as Node3D
	var tray:=station.find_child("Pick_deal",true,false).get_node("Travel") as Node3D
	require(not cursor.visible and tray.position==Vector3.ZERO,"Blank draft falsely showed a selection or draw")
	var pick_at:Vector3=station.control_target("deal")
	station.press("deal")
	require(tray.position==Vector3.ZERO and is_zero_approx(roller.rotation.x),"An uncommitted press advanced the shoe")
	station.set_state("high",25,true)
	require(cursor.visible and cursor.position.x<-.18,"Player selection did not physically register")
	require(station.find_child("RaisedSelectorStud",true,false).visible,"Choice stud missing")
	require(station.find_child("ChipValue",true,false).text.contains("25"),"Chip amount not driven by draft")
	world.present({"ok":true,"values":[0,13]},1.)
	require(world.get_node(READOUT).visible,"Missing result")
	for i in [1,2]:
		require(world.get_node("DealtCard%d/Face"%i).visible,"Original card face not in view")
		require(not world.get_node("DealtCard%d/Face/Rank"%i).text.is_empty(),"Missing rank")
	var r: String = world.get_node(READOUT+"/Compare").text
	station.set_state("low",50,false,true)
	require(cursor.visible and cursor.position.x>.18,"Dealer selection did not register on opposite leaf")
	var stroke:Tween=station._shoe_tween
	stroke.pause()
	stroke.custom_step(.1)
	require(tray.position.z>.067 and roller.rotation.x>1.7 and foot.rotation.x<-.11,"Thumb slide, feed roller and pressure foot did not run together")
	require(pick_at.is_equal_approx(station.control_target("deal")),"Draw stroke moved the hit surface instead of the mechanism")
	station.press("deal")
	station.set_state("low",50,false,true)
	require(station._shoe_tween==stroke,"A physical click or repeated snapshot restarted the existing stroke")
	station.set_state("",50,false,false)
	require(tray.position==Vector3.ZERO and is_zero_approx(roller.rotation.x) and is_zero_approx(foot.rotation.x) and not cursor.visible,"End/skip didn't return shoe to neutral")
	station.press("deal")
	require(station._shoe_tween==null,"Direct-result confirmation must not replay a physical stroke")
	await process_frame
	require(r==world.get_node(READOUT+"/Compare").text,"Presentation changed paid outcome")
	world.present({},1.)
	require(not world.get_node(READOUT).visible,"Reset leaked prior receipt")
	world.queue_free()
	await process_frame
	print("CARD_ART_FAILURES ",failures," CHECKS ",checks)
	quit(1 if failures else 0)
