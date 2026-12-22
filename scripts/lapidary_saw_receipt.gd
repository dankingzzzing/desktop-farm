extends RefCounted

## Event log v1. Whole-number quantization is canonical across JSON round trips.
## Piece meshes are transient derived data; only their causal plane log is saved.
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const VERSION:=1
const MAX_CUTS:=6
const MAX_STROKES:=512
const Q_NORMAL:=100000
const Q_OFFSET:=1000000
const ROOT_ID:="root"
const TOKEN_STRIDE:=1024
const CACHE_LIMIT:=12
static var _cache:Dictionary={}

static func empty()->Dictionary:
 return {"version":VERSION,"stroke_seq":0,"selected":ROOT_ID,"draft":{},"history":[]}

static func whole(value:Variant,lo:int,hi:int)->bool:
 if not (value is int or value is float):return false
 var number:=float(value)
 return is_finite(number) and number==floorf(number) and number>=lo and number<=hi

static func plane(normal:Vector3,offset_m:float)->Dictionary:
 if not normal.is_finite() or not is_finite(offset_m) or absf(offset_m)>.30 or normal.length_squared()<.00001:return {}
 var n:=normal.normalized()
 return {"normal_q":[roundi(n.x*Q_NORMAL),roundi(n.y*Q_NORMAL),roundi(n.z*Q_NORMAL)],"offset_um":roundi(offset_m*Q_OFFSET)}

static func normal_of(entry:Dictionary)->Vector3:
 var q:Array=entry.normal_q
 return Vector3(float(q[0]),float(q[1]),float(q[2])).normalized()

static func offset_of(entry:Dictionary)->float:
 return float(entry.offset_um)/float(Q_OFFSET)

static func token_base(specimen_id:String)->int:
 return int(specimen_id.substr(3))*TOKEN_STRIDE

static func _plane_valid(entry:Dictionary)->bool:
 if not entry.has_all(["normal_q","offset_um"]) or not entry.normal_q is Array or entry.normal_q.size()!=3:return false
 if not whole(entry.offset_um,-300000,300000):return false
 for value in entry.normal_q:
  if not whole(value,-Q_NORMAL,Q_NORMAL):return false
 var n:=Vector3(float(entry.normal_q[0]),float(entry.normal_q[1]),float(entry.normal_q[2]))
 return absf(n.length()-float(Q_NORMAL))<=1.25

static func normalize_entry(entry:Dictionary)->void:
 entry.token=int(entry.token)
 entry.offset_um=int(entry.offset_um)
 for i in 3:entry.normal_q[i]=int(entry.normal_q[i])
 if entry.has("progress_q"):entry.progress_q=int(entry.progress_q)

static func normalize(state:Dictionary)->void:
 state.version=int(state.version)
 state.stroke_seq=int(state.stroke_seq)
 for record:Dictionary in state.history:normalize_entry(record)
 if not state.draft.is_empty():normalize_entry(state.draft)

static func negative_id(token:int)->String:return "p%d-n"%token
static func positive_id(token:int)->String:return "p%d-p"%token

static func completed(draft:Dictionary)->Dictionary:
 var event:=draft.duplicate(true)
 event.erase("progress_q")
 event["negative"]=negative_id(event.token)
 event["positive"]=positive_id(event.token)
 return event

static func _event_valid(event:Variant,lo:int,hi:int,draft:bool)->bool:
 if not event is Dictionary or event.size()!=(5 if draft else 6):return false
 if not event.has_all(["token","parent"]) or not event.parent is String or event.parent.length()>12 or not whole(event.token,lo,hi) or not _plane_valid(event):return false
 if draft:return event.has("progress_q") and whole(event.progress_q,0,999)
 return event.has_all(["negative","positive"]) and event.negative==negative_id(int(event.token)) and event.positive==positive_id(int(event.token))

## Empty dictionary means the chronology is impossible or a plane made no cut.
static func replay(history:Array,seed:int,lot:String,version:int=1)->Dictionary:
 var key:="%d/%d/%s/%s"%[version,seed,lot,JSON.stringify(history)]
 if _cache.has(key):return (_cache[key] as Dictionary).duplicate(true)
 var pieces:Dictionary={}
 if history.is_empty():
  var stock:=Cut.root(seed,lot,version)
  if stock.is_empty():return {}
  pieces[ROOT_ID]=stock
 else:
  pieces=replay(history.slice(0,-1),seed,lot,version)
  if pieces.is_empty():return {}
  var event:Dictionary=history.back()
  if not pieces.has(event.parent):return {}
  var new_parts:=Cut.split(pieces[event.parent],normal_of(event),offset_of(event))
  if new_parts.is_empty():return {}
  pieces.erase(event.parent)
  pieces[event.negative]=new_parts.negative
  pieces[event.positive]=new_parts.positive
 if _cache.size()>=CACHE_LIMIT:_cache.erase(_cache.keys().front())
 _cache[key]=pieces.duplicate(true)
 return pieces

static func valid(raw:Variant,specimen_id:String,seed:int,lot:String,version:int=1)->bool:
 if not raw is Dictionary or raw.size()!=5 or not raw.has_all(["version","stroke_seq","selected","draft","history"]):return false
 if not whole(raw.version,VERSION,VERSION) or not whole(raw.stroke_seq,0,MAX_STROKES):return false
 if not raw.selected is String or not raw.draft is Dictionary or not raw.history is Array or raw.history.size()>MAX_CUTS:return false
 var base:=token_base(specimen_id)
 var lo:=base+1
 var hi:=base+int(raw.stroke_seq)
 for event in raw.history:
  if not _event_valid(event,lo,hi,false):return false
  lo=int(event.token)+1
 if not raw.draft.is_empty():
  if raw.history.size()>=MAX_CUTS or not _event_valid(raw.draft,lo,hi,true):return false
  if raw.draft.parent!=raw.selected or int(raw.draft.token)!=hi:return false
 var state:Dictionary=raw.duplicate(true)
 normalize(state)
 var pieces:=replay(state.history,seed,lot,version)
 if not pieces.has(state.selected):return false
 if not state.draft.is_empty():
  var test_history:Array=state.history.duplicate()
  test_history.append(completed(state.draft))
  if replay(test_history,seed,lot,version).is_empty():return false
 return true
