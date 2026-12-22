extends RefCounted

## Geometry-derived finishing log. Meshes, dust, and certificate numbers are
## recomputed from the unchanged J3 source and the bounded stage receipts.
const Geom=preload("res://scripts/lapidary_finish_geometry.gd")
const VERSION:=1
const MAX_ATTEMPTS:=192
const DEPTH_UM:=[2000,500,0]
const STAGES:=["coarse","fine","polish"]
const DENSITY:= {"dew":3150,"apricot":2700,"violet":2630}
const CACHE_LIMIT:=10
static var _cache:Dictionary={}

static func empty(piece_id:String)->Dictionary:
 return {"version":VERSION,"piece_id":piece_id,"seq":0,"certified":false,"draft":{},"history":[]}

static func _whole(value:Variant,lo:int,hi:int)->bool:
 if not (value is int or value is float):return false
 var n:=float(value)
 return is_finite(n) and n==floorf(n) and n>=lo and n<=hi

static func token_base(specimen_id:String,piece_id:String)->int:
 return int(specimen_id.substr(3))*10000000+int(piece_id.substr(1).get_slice("-",0))*1024+(512 if piece_id.ends_with("-p") else 0)

static func _normalize_receipt(receipt:Dictionary)->void:
 for key in ["token","stage","depth_um","progress_q"]:
  if receipt.has(key):receipt[key]=int(receipt[key])

static func normalize(state:Dictionary)->void:
 state.version=int(state.version)
 state.seq=int(state.seq)
 for step:Dictionary in state.history:_normalize_receipt(step)
 if not state.draft.is_empty():_normalize_receipt(state.draft)

static func _entry_valid(raw:Variant,stage:int,lo:int,hi:int,draft:bool)->bool:
 if not raw is Dictionary or raw.size()!=(5 if draft else 4) or not raw.has_all(["token","stage","depth_um","face_key"]):return false
 if not raw.face_key is String or raw.face_key.is_empty() or raw.face_key.length()>96:return false
 if stage>=STAGES.size() or not _whole(raw.stage,stage,stage) or not _whole(raw.depth_um,int(DEPTH_UM[stage]),int(DEPTH_UM[stage])):return false
 if not _whole(raw.token,lo,hi):return false
 return not draft or (raw.has("progress_q") and _whole(raw.progress_q,0,999))

static func _find_face(piece:Dictionary,key:String)->Dictionary:
 for candidate:Dictionary in Geom.faces(piece):
  if candidate.key==key:return candidate
 return {}

static func completed(draft:Dictionary)->Dictionary:
 var event:=draft.duplicate(true)
 event.erase("progress_q")
 return event

static func replay(source:Dictionary,history:Array)->Dictionary:
 if source.is_empty():return {}
 var key:=[source.vertices,source.indices,source.surfaces,JSON.stringify(history)]
 if _cache.has(key):return (_cache[key] as Dictionary).duplicate(true)
 var piece:=source
 var locked:Dictionary={}
 var dust:=0.
 for event:Dictionary in history:
  var active:=_find_face(piece,event.face_key)
  if active.is_empty() or (not locked.is_empty() and locked.key!=active.key):return {}
  if int(event.depth_um)>0:
   var next:=Geom.trim(piece,active.normal,float(active.offset_m),float(event.depth_um)/1000000.)
   if next.is_empty() or not is_finite(float(next.loss_m3)) or float(next.loss_m3)<=0.:return {}
   if next.piece.volume>=piece.volume:return {}
   dust+=float(next.loss_m3)
   piece=next.piece
   locked=next.face
  else:
   # Polish affects the optical response only, not the size or face geometry.
   locked=active
 var result:={"piece":piece,"dust_m3":dust,"face":locked,"source_volume_m3":float(source.volume)}
 if _cache.size()>=CACHE_LIMIT:_cache.erase(_cache.keys().front())
 _cache[key]=result.duplicate(true)
 return result.duplicate(true)

## Cancellation before rubbing leaves only the monotonically increasing token
## sequence. Until a fresh hold starts it follows the current saw selection.
static func idle(raw:Variant,selected:String)->bool:
 if not raw is Dictionary or raw.size()!=6 or not raw.has_all(["version","piece_id","seq","certified","draft","history"]):return false
 return _whole(raw.version,VERSION,VERSION) and _whole(raw.seq,1,MAX_ATTEMPTS) and raw.piece_id==selected and raw.certified is bool and not raw.certified and raw.draft is Dictionary and raw.draft.is_empty() and raw.history is Array and raw.history.is_empty()

static func valid(raw:Variant,specimen_id:String,saw_selected:String,source:Dictionary)->bool:
 if not raw is Dictionary or raw.size()!=6 or not raw.has_all(["version","piece_id","seq","certified","draft","history"]):return false
 if not _whole(raw.version,VERSION,VERSION) or not _whole(raw.seq,1,MAX_ATTEMPTS):return false
 if raw.piece_id!=saw_selected or not raw.certified is bool or not raw.draft is Dictionary or not raw.history is Array or raw.history.size()>STAGES.size():return false
 if raw.certified and (raw.history.size()!=STAGES.size() or not raw.draft.is_empty()):return false
 var base:=token_base(specimen_id,saw_selected)
 var lo:=base+1
 var hi:=base+int(raw.seq)
 for i in raw.history.size():
  var event:Variant=raw.history[i]
  if not _entry_valid(event,i,lo,hi,false):return false
  lo=int(event.token)+1
 if not raw.draft.is_empty():
  if not _entry_valid(raw.draft,raw.history.size(),lo,hi,true) or int(raw.draft.token)!=hi:return false
 var state:Dictionary=raw.duplicate(true)
 normalize(state)
 var result:=replay(source,state.history)
 if result.is_empty():return false
 if not state.draft.is_empty():
  var expanded:Array=state.history.duplicate()
  expanded.append(completed(state.draft))
  if replay(source,expanded).is_empty():return false
 return true

static func certificate(result:Dictionary,specimen_id:String,piece_id:String,lot:String)->Dictionary:
 var density:int=DENSITY[lot]
 return {"specimen_id":specimen_id,"piece_id":piece_id,"lot":lot,"face_key":str(result.face.key),
  "source_volume_mm3":roundi(float(result.source_volume_m3)*1.e9),"volume_mm3":roundi(float(result.piece.volume)*1.e9),
  "dust_mm3":roundi(float(result.dust_m3)*1.e9),"density_kg_m3":density,"mass_mg":roundi(float(result.piece.volume)*density*1.e6),
  "stages":STAGES.duplicate()}
