extends SceneTree
## Focused checks of the actual physical salon card actor; neither wagers nor real saves.
const MAIN := preload("res://scripts/casino_world_main.gd")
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

func _run() -> void:
	var world: Node3D = MAIN.build("cards")
	root.add_child(world)
	await physics_frame
	var station: Node3D = world.get_node("CardControls")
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
	require(world.get_node("RecordedValueTag").visible,"Missing result")
	for i in [1,2]:
		require(world.get_node("DealtCard%d/Face"%i).visible,"Original card face not in view")
		require(not world.get_node("DealtCard%d/Face/Rank"%i).text.is_empty(),"Missing rank")
	var r: String = world.get_node("RecordedValueTag/ActualValue").text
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
	require(r==world.get_node("RecordedValueTag/ActualValue").text,"Presentation changed paid outcome")
	world.present({},1.)
	require(not world.get_node("RecordedValueTag").visible,"Reset leaked prior receipt")
	world.queue_free()
	await process_frame
	print("CARD_ART_FAILURES ",failures," CHECKS ",checks)
	quit(1 if failures else 0)
