extends RefCounted

## Offline game workshop, archive format v1. A settlement record keeps every
## geometric branch for historical review; only a collected finished leaf is
## display inventory. Sale credits are fictional farm coins.
const Saw=preload("res://scripts/lapidary_saw_receipt.gd")
const Finish=preload("res://scripts/lapidary_finish_receipt.gd")
const VERSION:=1
const JOURNAL_LIMIT:=36
const COLLECTION_LIMIT:=24
const MAX_SPECIMEN_SERIAL:=42
const MAX_WALLET:=9000000000000
const V1_COST:={"dew":8,"apricot":14,"violet":20}
const CACHE_LIMIT:=84
const BOOK_CACHE_LIMIT:=6
const ITEM_CACHE_LIMIT:=4
# Memo keys include the entire typed, versioned payload byte-for-byte, not
# an ID/revision or a digest alone. Reordered fields can miss, never bypass.
static var _summary_cache:Dictionary={}
static var _book_cache:Dictionary={}
static var _item_cache:Dictionary={}

static func empty()->Dictionary:
 return {"version":VERSION,"records":[]}

static func whole(v:Variant,lo:int,hi:int)->bool:
 if not (v is int or v is float):return false
 var n:=float(v)
 return is_finite(n) and n==floorf(n) and n>=lo and n<=hi

static func serial(id:Variant)->int:
 if not id is String or not id.begins_with("j1-"):return -1
 var suffix:String=id.substr(3)
 if not suffix.is_valid_int() or suffix!=str(int(suffix)):return -1
 var number:=int(suffix)
 return number if number>=1 and number<=MAX_SPECIMEN_SERIAL else -1

static func seed_for(number:int,lot:String)->int:
 var i:=["dew","apricot","violet"].find(lot)
 if i<0 or number<1 or number>MAX_SPECIMEN_SERIAL:return -1
 return posmod((number*104729+i*1299709)*48271,2147483646)+1

static func normalize(state:Dictionary)->void:
 state.version=int(state.version)
 for row:Dictionary in state.records:_normalize_row(row)

static func _normalize_row(row:Dictionary)->void:
 row.credit=int(row.credit)
 row.cost=int(row.cost)
 row.specimen.seed=int(row.specimen.seed)
 row.specimen.version=int(row.specimen.version)
 Saw.normalize(row.saw)
 Finish.normalize(row.finish)

static func _remember(cache:Dictionary,key:PackedByteArray,value:Dictionary,limit:int)->void:
 if cache.has(key):return
 if cache.size()>=limit:cache.erase(cache.keys().front())
 cache[key]=value

static func price(lot:String,remaining_m3:float,rough_m3:float,stage_count:int)->int:
 var cost:int=V1_COST.get(lot,0)
 if cost<=0 or not is_finite(remaining_m3) or not is_finite(rough_m3) or rough_m3<=0. or remaining_m3<=0. or remaining_m3>rough_m3 or stage_count<1 or stage_count>3:return 0
 var fraction:=remaining_m3/rough_m3
 # Fixed and shown before sale. A well-retained chunk can make a profit;
 # tiny cut-offs can return less than material cost. No draw or multiplier.
 return clampi(roundi(cost*.42)+roundi(cost*1.22*fraction)+stage_count*2,1,cost*2)

static func _primitives_ok(row:Variant)->bool:
 if not row is Dictionary or row.size()!=8 or not row.has_all(["id","disposition","credit","cost","lot","specimen","saw","finish"]):return false
 if serial(row.id)<1 or row.disposition not in ["collect","sell"] or row.lot not in V1_COST:return false
 var cost:int=V1_COST[row.lot]
 if not whole(row.cost,cost,cost) or not whole(row.credit,0,cost*2) or not row.specimen is Dictionary:return false
 var spec:Dictionary=row.specimen
 return spec.size()==3 and spec.has_all(["id","version","seed"]) and spec.id==row.id and whole(spec.version,1,5) and (int(spec.version)==1 or row.lot=="dew") and whole(spec.seed,1,2147483647) and int(spec.seed)==seed_for(serial(row.id),row.lot)

static func _derive(row:Dictionary)->Dictionary:
 var seed:=int(row.specimen.seed)
 var lot:String=row.lot
 var pieces:=Saw.replay(row.saw.history,seed,lot,int(row.specimen.version))
 var selected:String=row.saw.selected
 var finish:=Finish.replay(pieces.get(selected,{}),row.finish.history)
 if finish.is_empty():return {}
 var raw:=Saw.replay([],seed,lot,int(row.specimen.version))
 if not raw.has(Saw.ROOT_ID):return {}
 var full_volume:float=raw[Saw.ROOT_ID].volume
 var final_volume:float=finish.piece.volume
 var fair:=price(lot,final_volume,full_volume,row.finish.history.size())
 if fair<=0:return {}
 var cert:=Finish.certificate(finish,row.id,selected,lot)
 var summary:={"id":row.id,"seed":seed,"lot":lot,"piece_id":selected,"disposition":row.disposition,
  "credit":int(row.credit),"cost":int(row.cost),"sibling_count":pieces.size()-1,"certificate":cert,
  "retained_pct":roundi(100.*final_volume/full_volume),"quote":fair}
 pieces[selected]=finish.piece
 var facet:Dictionary=finish.face.duplicate(true)
 facet["stage"]=row.finish.history.size()
 return {"id":row.id,"disposition":row.disposition,"lot":lot,"specimen":row.specimen.duplicate(true),
  "selected":selected,"active":finish.piece,"pieces":pieces,"facet":facet,"receipt":summary}

static func checked_summary(row:Variant)->Dictionary:
 if not _primitives_ok(row):return {}
 var key:=var_to_bytes(row)
 if _summary_cache.has(key):return (_summary_cache[key] as Dictionary).duplicate(true)
 if not Saw.valid(row.saw,row.id,int(row.specimen.seed),row.lot,int(row.specimen.version)) or not row.saw.draft.is_empty() or row.saw.history.is_empty():return {}
 # Use the canonical integer events Saw.valid just checked. Replaying JSON
 # float-style events here would evict this very row from the geometry cache.
 var normalized:Dictionary=row.duplicate(true)
 Saw.normalize(normalized.saw)
 var source:Dictionary=Saw.replay(normalized.saw.history,int(row.specimen.seed),row.lot,int(row.specimen.version)).get(row.saw.selected,{})
 if not Finish.valid(row.finish,row.id,row.saw.selected,source) or not row.finish.certified:return {}
 _normalize_row(normalized)
 var derived:=_derive(normalized)
 if derived.is_empty():return {}
 var summary:Dictionary=derived.receipt
 if summary.credit!=(0 if row.disposition=="collect" else summary.quote):return {}
 var stored:=summary.duplicate(true)
 # Both runtime integer and parsed JSON forms were validated. Caching the
 # canonical equivalent also avoids all geometry work at first UI opening.
 _remember(_summary_cache,key,stored,CACHE_LIMIT)
 _remember(_summary_cache,var_to_bytes(normalized),stored,CACHE_LIMIT)
 return summary

static func _blank_catalog()->Dictionary:
 return {"collectibles":[],"receipts":[],"collection_limit":COLLECTION_LIMIT,"journal_limit":JOURNAL_LIMIT}

static func _verified_catalog(raw:Variant)->Dictionary:
 if not raw is Dictionary or raw.size()!=2 or not raw.has_all(["version","records"]):return {}
 if not whole(raw.version,VERSION,VERSION) or not raw.records is Array or raw.records.size()>JOURNAL_LIMIT:return {}
 var key:=var_to_bytes(raw)
 if _book_cache.has(key):return _book_cache[key]
 var prev:=0
 var owned:Array[Dictionary]=[]
 var receipts:Array[Dictionary]=[]
 for row in raw.records:
  var summary:=checked_summary(row)
  if summary.is_empty() or serial(summary.id)<=prev:return {}
  prev=serial(summary.id)
  receipts.append(summary)
  if summary.disposition=="collect":owned.append(summary)
 if owned.size()>COLLECTION_LIMIT:return {}
 var book:={"collectibles":owned,"receipts":receipts,"collection_limit":COLLECTION_LIMIT,"journal_limit":JOURNAL_LIMIT}
 _remember(_book_cache,key,book,BOOK_CACHE_LIMIT)
 var canonical:Dictionary=raw.duplicate(true)
 normalize(canonical)
 _remember(_book_cache,var_to_bytes(canonical),book,BOOK_CACHE_LIMIT)
 return book

static func valid(raw:Variant)->bool:
 return not _verified_catalog(raw).is_empty()

static func catalog(state:Dictionary)->Dictionary:
 var book:=_verified_catalog(state)
 return _blank_catalog() if book.is_empty() else book.duplicate(true)

static func counts(state:Dictionary)->Dictionary:
 var book:=_verified_catalog(state)
 return {"receipts":book.get("receipts",[]).size(),"collectibles":book.get("collectibles",[]).size()}

static func item(state:Dictionary,id:String)->Dictionary:
 for row:Dictionary in state.records:
  if row.id!=id or checked_summary(row).is_empty():continue
  var normalized:=row.duplicate(true)
  _normalize_row(normalized)
  var key:=var_to_bytes(normalized)
  if _item_cache.has(key):return (_item_cache[key] as Dictionary).duplicate(true)
  var derived:=_derive(normalized)
  if derived.is_empty():return {}
  _remember(_item_cache,key,derived.duplicate(true),ITEM_CACHE_LIMIT)
  return derived
 return {}
