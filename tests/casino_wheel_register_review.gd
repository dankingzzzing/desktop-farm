extends "res://tests/casino_upper_controls_review.gd"
## Same public walking/aiming/button route as the shipping physical controls test.
## The new keys must be visible at entry, survive the nearest-solid raycast, and
## select only a draft. Keep regular red/black/etc. last for the original wrap test.
func fixture_floor() -> bool:
	spec=spec.duplicate(true)
	var quick:Array=[]
	for n:int in [0,9,18,27]:
		quick.append("number:%d"%n)
	quick.append_array(spec.choices)
	spec.choices=quick
	return await super.fixture_floor()

func assert_record(values:Array) -> bool:
	if not await super.assert_record(values):return false
	var index:=actor.get_node("SettledPocketIndex") as Node3D
	var panels:Array[MeshInstance3D]=[]
	for child:Node in index.get_children():
		if child.name.begins_with("IvoryEdge"):panels.append(child as MeshInstance3D)
	if not verify(index.is_visible_in_tree() and panels.size()==2,"physical settled slot has a two-arm reading notch"):return false
	return await visible_pixels(panels,"actual raised roulette slot index under standing eye",visit.view,visit.room)

func picture(suffix:String) -> void:
	# The mounted labels must read from the normal entry framing, not a close-up.
	if suffix=="01_standing" and DisplayServer.get_name()!="headless":
		for path:String in ["Telegraph/MarketGroupStamp","Telegraph/NumberDialLegend"]:
			var stamp:=control.get_node(path) as Label3D
			if verify(not_hidden_by_hint(stamp.global_position),"mounted first-use marking is above the existing hint: "+stamp.name):
				await legible_world_label(stamp)
	await super.picture(suffix)
