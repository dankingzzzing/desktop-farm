extends "res://tests/casino_upper_controls_review.gd"
## Play one actual round, then check both physical receipt shapes from the
## shipping standing camera without adding a production overlay.
const RECEIPT_SEATS := ["left", "middle", "right"]

func assert_record(values: Array) -> bool:
	if not await super.assert_record(values): return false
	if kind != "cup": return false
	var selected := int(visit.screen._record.selected)
	var found := int(values[1])
	for i in RECEIPT_SEATS.size():
		var plaque := control.get_node("CupReceipt_" + RECEIPT_SEATS[i])
		var rhombus := plaque.get_node("ChosenToken") as Node3D
		var blossom := plaque.get_node("FoundBlossom") as Node3D
		if not verify(rhombus.visible == (i == selected) and blossom.visible == (i == found), "tea receipt matches exact selected and revealed seat %d" % i): return false
	var choice := control.get_node("CupReceipt_%s/ChosenToken/EngravedRhombus" % RECEIPT_SEATS[selected]) as MeshInstance3D
	var petals: Array[MeshInstance3D] = []
	var bouquet := control.get_node("CupReceipt_%s/FoundBlossom" % RECEIPT_SEATS[found])
	for child in bouquet.get_children():
		if child is MeshInstance3D: petals.append(child)
	if not verify(not_hidden_by_hint(choice.global_position) and not_hidden_by_hint((bouquet as Node3D).global_position), "tea inlays sit outside the interaction hint"): return false
	if not await visible_pixels([choice], "tea chosen-seat engraved rhombus", visit.view, visit.room): return false
	return await visible_pixels(petals, "tea true revealed-seat flower inlay", visit.view, visit.room)
