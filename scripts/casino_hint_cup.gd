extends RefCounted
## Neutral-aim instructions for the physical tea station. The caller owns
## receipt, point-target, focus and access precedence; no outcome is read here.

static func next(state: Dictionary) -> String:
	match str(state.get("phase","idle")):
		"idle", "settled":
			return "对准左侧观盏铃 · 免费看换位，不扣筹码"
		"observing":
			return "正在免费观察 · 记住花在哪盏，再看茶盏换位"
		"revealing":
			return "正在揭盏 · 查看真实花位"
		"ready":
			pass
		_:
			return "左侧观盏铃 · 免费看换位"
	if not bool(state.get("qualified",false)):
		return "本层资格不足 · Esc 离桌"
	if not bool(state.get("enough",false)):
		return "筹码不足 · 到一楼前台兑换"
	var lid: String = {"left":"左盏","middle":"中盏","right":"右盏"}.get(str(state.get("choice","")),"")
	if lid.is_empty():
		return "换位结束 · 对准杯盖或碟沿选一盏，不扣筹码"
	var stake := int(state.get("stake",0))
	if not bool(state.get("can_commit",false)) or stake<=0:
		return "已选%s · 转到可用筹码档位再揭盏"%lid
	return "已选%s · 按右侧揭盏匙确认 %d 筹码"%[lid,stake]
