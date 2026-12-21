extends RefCounted

## Tier v1. Old saves intentionally have no tier record and keep the pre-J5
## Tier III equipment and timings until their first voluntary upgrade.
const VERSION:=1
const LEGACY_TIER:=3
const MAX_TIER:=5
const COST_TO_NEXT:=[45,90,180,300,0]
const CUT_SECONDS:=[.30,.26,.22,.18,.15]
const FINISH_SECONDS:=[.32,.28,.24,.20,.17]
const CUT_TOOLS:=["手摇进给架","齿轮进给架","台式进给架","电助力进给架","恒速精密进给架"]
const FINISH_TOOLS:=["手踏磨台","齿轮磨台","台式磨台","电助力磨台","恒速精密磨台"]

static func tier_record(tier:int)->Dictionary:
 return {"version":VERSION,"tier":tier}

static func _whole(value:Variant,lo:int,hi:int)->bool:
 if not (value is int or value is float):return false
 var n:=float(value)
 return is_finite(n) and n==floorf(n) and n>=lo and n<=hi

static func valid(raw:Variant)->bool:
 return raw is Dictionary and raw.size()==2 and raw.has_all(["version","tier"]) and _whole(raw.version,VERSION,VERSION) and _whole(raw.tier,1,MAX_TIER)

static func tier(raw:Variant)->int:
 return int(raw.tier) if valid(raw) else LEGACY_TIER

## Speeds change elapsed time only. They do not change any durable checkpoint,
## feed distance, price, locked face, prepared draft, cut geometry, dust or receipt.
static func profile(level:int)->Dictionary:
 var i:=clampi(level,1,MAX_TIER)-1
 return {"tier":i+1,"cut_checkpoint_s":CUT_SECONDS[i],"finish_checkpoint_s":FINISH_SECONDS[i],
  "cut_tool":CUT_TOOLS[i],"finish_tool":FINISH_TOOLS[i]}
