extends RefCounted
## Advice only. The controller still owns all input and settlement permissions.

static func next(state: Dictionary) -> String:
	if not state.get("qualified",false) or not state.get("enough",false):
		return ""
	if str(state.get("phase","")) not in ["","idle","ready","settled"]:
		return ""
	var choice := str(state.get("choice",""))
	if choice not in ["low","high"]:
		return "先选小或大 · 选边不扣筹码"
	if state.get("can_commit",false):
		return "已选%s · 核对筹码，木柄掷骰"%("小" if choice=="low" else "大")
	if int(state.get("stake",0)) > 0:
		return "此档不能掷骰 · 核对筹码档位"
	return ""
