extends RefCounted
## First-use copy for the physical console. Shared UI owns guards and input.
const ALLOWED_PHASES := ["","idle","ready","settled"]
const LANES := preload("res://scripts/casino_race_controls.gd").LANES

static func next(state:Dictionary) -> String:
	if state.get("qualified")!=true or state.get("enough")!=true or state.get("phase","") not in ALLOWED_PHASES:
		return ""
	var choice:int=LANES.find(state.get("choice",""))
	if choice<0:
		return "对照鞍布编号，先按左侧号码牌"
	if int(state.get("stake",0))<=0 or state.get("can_commit")!=true:
		return "已选 %d 号 · 拨中间筹码筒到可用档位"%(choice+1)
	return "已选 %d 号 · 对准右侧发车铃"%(choice+1)
