extends RefCounted
## Optional idle hint for the physical card table. Returns an empty string
## when the controller's existing waiting, blocked or targeted hint should win.
static func next(state:Dictionary) -> String:
	if not bool(state.get("qualified",false)) or not bool(state.get("enough",false)):
		return ""
	var phase:=str(state.get("phase",""))
	if phase not in ["","idle","ready"]:
		return ""
	var side:=str(state.get("choice",""))
	if side not in ["high","low"]:
		return "先选谁点数大 · 左玩家，右庄家"
	if not bool(state.get("can_commit",false)):
		return ""
	return "已猜%s点数大 · 对准右侧发牌滑片"%("玩家" if side=="high" else "庄家")
