extends SceneTree
## Focused checks of the actual physical salon card actor; neither wagers nor real saves.
const MAIN := preload("res://scripts/casino_world_main.gd")
var failures := 0

func _initialize() -> void:
	print("CARD_ART_PID ",OS.get_process_id())
	call_deferred("_run")

func require(ok: bool, msg: String) -> void:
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
	station.set_state("high",25,true)
	require(station.find_child("RaisedSelectorStud",true,false).visible,"Choice stud missing")
	require(station.find_child("ChipValue",true,false).text.contains("25"),"Chip amount not driven by draft")
	world.present({"ok":true,"values":[0,13]},1.)
	require(world.get_node("RecordedValueTag").visible,"Missing result")
	for i in [1,2]:
		require(world.get_node("DealtCard%d/Face"%i).visible,"Original card face not in view")
		require(not world.get_node("DealtCard%d/Face/Rank"%i).text.is_empty(),"Missing rank")
	var r: String = world.get_node("RecordedValueTag/ActualValue").text
	station.set_state("low",50,false,true)
	station.press("deal")
	await process_frame
	require(r==world.get_node("RecordedValueTag/ActualValue").text,"Presentation changed paid outcome")
	world.present({},1.)
	require(not world.get_node("RecordedValueTag").visible,"Reset leaked prior receipt")
	world.queue_free()
	await process_frame
	print("CARD_ART_FAILURES ",failures)
	quit(1 if failures else 0)
