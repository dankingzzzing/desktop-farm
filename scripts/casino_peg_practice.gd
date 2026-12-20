extends RefCounted
## Disposable, deterministic tracing cards. Never reads Farm, a wallet, a save or an RNG.
const LANES := ["left","middle","right"]
const CARDS := [
 {"turns":[1,0,1,0],"target":3},
 {"turns":[0,1,1,1],"target":6},
 {"turns":[0,0,1,0],"target":3},
]
const DURATION := 1.50
var phase := "off"
var index := 0
var selected := ""
var values:Array = []
var matched := false
var _elapsed := 0.0

func start() -> void:
 stop()
 phase="choose"

func stop() -> void:
 phase="off"
 index=0
 _clear_run()

func _clear_run() -> void:
 selected=""
 values=[]
 matched=false
 _elapsed=0.0

func target() -> int:
 return int(CARDS[index].target) if phase!="off" else -1

func route() -> String:
 if phase=="off":return ""
 var parts:=PackedStringArray()
 for turn:int in CARDS[index].turns:
  parts.append("右" if turn==1 else "左")
 return " ".join(parts)

func progress() -> float:
 return clampf(_elapsed/DURATION,0.0,1.0)

func landed() -> int:
 return int(values.back())+1 if phase in ["result","complete"] and values.size()==5 else -1

func available(action:String) -> bool:
 if phase=="off":return false
 if action=="practice":return true
 if action in LANES:return phase=="choose" or (phase=="result" and not matched)
 return action=="launch" and ((phase=="choose" and selected in LANES) or (phase=="result" and matched))

func select(lane:String) -> bool:
 if lane not in LANES or not available(lane):return false
 _clear_run()
 selected=lane
 phase="choose"
 return true

func launch() -> bool:
 if phase!="choose" or not available("launch"):return false
 var channel:=LANES.find(selected)
 values=[channel]
 for direction:int in CARDS[index].turns:
  channel+=direction
  values.append(channel)
 phase="rolling"
 return true

func advance(delta:float) -> void:
 if phase!="rolling" or delta<=0.0 or not is_finite(delta):return
 _elapsed=minf(_elapsed+delta,DURATION)
 if _elapsed<DURATION:return
 matched=int(values.back())+1==target()
 phase="complete" if matched and index==CARDS.size()-1 else "result"

func next() -> bool:
 if not (phase=="result" and matched and index+1<CARDS.size()):return false
 index+=1
 _clear_run()
 phase="choose"
 return true