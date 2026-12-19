extends "res://tests/casino_upper_controls_review.gd"
## Run with --game=race. This drives the same physical path as the native
## upper floor review, then verifies that the two real printed numbers render.
const FINISH_ART := preload("res://scripts/casino_race_controls.gd")

func no_prereveal() -> bool:
	if not super.no_prereveal():return false
	if kind!="race":return true
	var register:=control.get_node("RaceFinishRegister")
	return register.get_node("RecordedLane0").text=="—" and register.get_node("RecordedLane1").text=="—"

func assert_record(values:Array) -> bool:
	if not await super.assert_record(values):return false
	if kind!="race":return false
	var choice:=FINISH_ART.LANES.find(str(visit.screen._record.choice))
	var register:=control.get_node("RaceFinishRegister")
	var selection:=register.get_node("RecordedLane0") as Label3D
	var champion:=register.get_node("RecordedLane1") as Label3D
	if not verify(choice>=0 and selection.text==str(choice+1) and champion.text==str(int(values[-1])+1),
		"physical register separates receipt's selected lane from the recorded champion"):return false
	for name:String in ["Role0","Role1","RecordedLane0","RecordedLane1"]:
		var face:=register.get_node(name) as Label3D
		if not verify(in_frame(face.global_position) and not_hidden_by_hint(face.global_position),name+" clears the footer from the default view"):return false
		if not await legible_world_label(face):return false
	return true
