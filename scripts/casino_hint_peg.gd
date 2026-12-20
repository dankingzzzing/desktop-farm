extends RefCounted
## Next physical action only. Shared hint policy owns receipts, errors and busy states.

const INLETS := {"left":"左","middle":"中","right":"右"}

static func next(state: Dictionary) -> String:
	if not bool(state.get("qualified",false)) or not bool(state.get("enough",false)):
		return ""
	if str(state.get("phase","")) not in ["","idle","ready"]:
		return ""
	var choice := str(state.get("choice",""))
	if choice.is_empty():
		return "先选左、中或右投口 · 选口不扣筹码"
	var stake := int(state.get("stake",0))
	if not INLETS.has(choice) or not bool(state.get("can_commit",false)) or stake <= 0:
		return ""
	return "已选%s投口 · 按圆压杆投珠（%d 筹码）" % [INLETS[choice],stake]
