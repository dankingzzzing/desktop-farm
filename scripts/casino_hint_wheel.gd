extends RefCounted
## The current action goes into the existing footer only when it has no
## specific target or receipt. No timers, state writes or outcome handling.
static func next(state: Dictionary) -> String:
	var phase:=str(state.get("phase",""))
	if phase not in ["","idle","ready","settled"]:return ""
	if not state.get("qualified",false) or not state.get("enough",false):return ""
	var choice:=str(state.get("choice",""))
	if choice.is_empty():return "左边组选，右边选单号 · 选项不扣筹码"
	if not state.get("can_commit",false):return "已选玩法 · 用筹码钮调到可用档"
	if choice.begins_with("number:"):
		return "已选单号 %s · 可按 ± 微调，拨启轮杆才确认"%choice.get_slice(":",1)
	return "已选组选 · 可改选单号，拨启轮杆才确认"
