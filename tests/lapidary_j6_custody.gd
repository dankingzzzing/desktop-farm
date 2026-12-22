extends SceneTree
## Independent J6 custody fixture: real isolated farm JSON; no world renderer
## or generated production assets. Tests operate on supported public APIs.
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const Saw=preload("res://scripts/lapidary_saw_receipt.gd")
const Finish=preload("res://scripts/lapidary_finish_receipt.gd")
const PieceArt=preload("res://scripts/lapidary_free_piece_art.gd")
const Portfolio=preload("res://scripts/lapidary_portfolio.gd")
const Rules=preload("res://scripts/lapidary_domain.gd")
var total:=0
var failures:=0
var farm:Node
var domain:RefCounted

func _initialize()->void:
 print("J6_CUSTODY_PID ",OS.get_process_id())
 create_timer(90.).timeout.connect(func():quit(98))
 call_deferred("run")

func ck(ok:bool,label:String)->bool:
 total+=1
 if not ok:
  failures+=1
  if failures<=30:push_error("J6_CUSTODY_FAIL "+label)
 return ok

func record()->Dictionary:
 return domain.snapshot()

func save_bytes()->PackedByteArray:
 return FileAccess.get_file_as_bytes(farm.save_dir.path_join("farm.json"))

func read_disk()->Dictionary:
 var payload:Variant=JSON.parse_string(FileAccess.get_file_as_string(farm.save_dir.path_join("farm.json")))
 return payload if payload is Dictionary else {}

func save_as(raw:Dictionary,wallet:int)->bool:
 var draft:Dictionary=farm._save_data()
 draft["lapidary"]=raw
 draft["coins"]=wallet
 return farm._write_save(draft,farm.SaveSlot.MAIN,true) and farm.load_game(false,false)

func same_solid(a:Dictionary,b:Dictionary)->bool:
 return not a.is_empty() and not b.is_empty() and a.vertices==b.vertices and a.indices==b.indices and a.surfaces==b.surfaces and is_equal_approx(float(a.volume),float(b.volume))

func inspect_history(raw:Dictionary)->Dictionary:
 var verts:Dictionary={Saw.ROOT_ID:Cut.root(int(raw.specimen.seed),str(raw.lot),int(raw.specimen.version))}
 for evt:Dictionary in raw.saw.history:
  if not verts.has(evt.parent):return {}
  var pair:=Cut.split(verts[evt.parent],Saw.normal_of(evt),Saw.offset_of(evt))
  if pair.is_empty():return {}
  verts.erase(evt.parent)
  verts[evt.negative]=pair.negative
  verts[evt.positive]=pair.positive
 if not verts.has(raw.finish.piece_id):return {}
 var piece:Dictionary=verts[raw.finish.piece_id]
 var source_volume:=float(piece.volume)
 var face:Dictionary={}
 var dust:=0.
 for evt:Dictionary in raw.finish.history:
  face={}
  for candidate:Dictionary in Finish.Geom.faces(piece):
   if candidate.key==evt.face_key:face=candidate
  if face.is_empty():return {}
  if int(evt.depth_um)>0:
   var trimmed:=Finish.Geom.trim(piece,face.normal,face.offset_m,float(evt.depth_um)/1.e6)
   if trimmed.is_empty():return {}
   dust+=float(trimmed.loss_m3)
   piece=trimmed.piece
   face=trimmed.face
 return {"solid":piece,"face":face,"dust_m3":dust,"remaining":verts,"id":raw.specimen.id,
  "piece_id":raw.finish.piece_id,"seed":raw.specimen.seed,"lot":raw.lot,"source_volume_m3":source_volume}

func produce(lot:String,axis:Vector3,offset:float,accept_next:bool=true,prior_midstroke:bool=false)->Dictionary:
 var candidate:Dictionary=domain.stock_view(lot)
 # A synthetic J4 file must start from its original v1 issuing desk; deleting
 # metadata from new v2 jade would simulate a corrupted file rather than J4.
 if prior_midstroke:
  if not ck(domain.buy(lot) and int(record().specimen.version)==1,"original v1 purchase for J4 migration"):return {}
 elif not ck(candidate.can_buy and domain.buy_preview(lot,candidate.id,int(candidate.seed)),"actual preview-locked purchase "+lot):return {}
 if not ck(domain.saw_prepare(axis,offset),"chosen free cutting plane"):return {}
 var token:int=int(domain.saw_view().draft.token)
 if not ck(domain.saw_advance(token,1000),"actual one completed cut"):return {}
 if accept_next:
  var history:Dictionary=domain.saw_view()
  var selected:String=str(history.history[-1].positive)
  if not ck(domain.saw_select(selected),"select the specific non-default workpiece"):return {}
 for stage in 3:
  var before:Dictionary=domain.finish_view()
  if not ck(domain.finish_prepare(0 if stage==0 else int(before.face)),"selected real facet "+str(stage)):return {}
  token=int(domain.finish_view().draft.token)
  if prior_midstroke and stage==0:
   if not ck(domain.finish_advance(token,380),"partially ground before legacy process exits"):return {}
   var old:=record()
   old.erase("portfolio")
   old.erase("intake")
   var wallet:int=farm.coins
   if not ck(save_as(old,wallet),"partial J4 work without J6 fields loads"):return {}
   var partial:Dictionary=domain.finish_view()
   ck(partial.draft.token==token and partial.draft.progress_q==380 and same_solid(partial.active,before.active) and not domain.exchange_view().ready and farm.coins==wallet,
    "old J4 midstroke resumes same source and exact progress without a settlement or write-award")
  if not ck(domain.finish_advance(token,1000),"finished real stage "+str(stage)):return {}
  if stage==2:ck(same_solid(before.active,domain.finish_view().active),"polish changes finish, NOT shaped stock")
 if not ck(domain.finish_certify(),"actual final certificate on the retained shape"):return {}
 return inspect_history(record())

func footprint(result:Dictionary)->Array:
 var p:Dictionary=result.solid
 var f:Dictionary=result.face.duplicate(true)
 f["stage"]=3
 var visual:=PieceArt.mesh(p,int(result.seed),str(result.lot),f)
 var values:Array=[]
 for i in visual.get_surface_count():
  var face:Array=visual.surface_get_arrays(i)
  values.append([face[Mesh.ARRAY_VERTEX],face[Mesh.ARRAY_NORMAL],face[Mesh.ARRAY_INDEX]])
 return values

func no_op(call_:Callable,label:String)->void:
 var before:=record()
 var bytes:=save_bytes()
 var coins:int=farm.coins
 var success:Variant=call_.call()
 ck(not bool(success) and before==record() and bytes==save_bytes() and coins==farm.coins,label+" blocks without touching money, ownership, or disk")


func check_custody(id:String,held:Dictionary,label:String)->void:
 var sample:Dictionary=domain.collection_item(id)
 if not ck(not sample.is_empty(),label+" reconstructs item "+id):return
 ck(sample.specimen.id==held.id and int(sample.specimen.seed)==int(held.seed) and sample.lot==held.lot and sample.selected==held.piece_id,label+" exact paid identity and selected descendant")
 ck(same_solid(sample.active,held.solid),label+" exact ordered vertices, indices, cut tags and volume")
 ck(sample.facet.key==held.face.key and sample.facet.normal.is_equal_approx(held.face.normal) and is_equal_approx(sample.facet.offset_m,held.face.offset_m) and sample.facet.stage==3,label+" exact original processed facet")
 ck(sample.pieces.keys()==held.remaining.keys(),label+" no branch reordered or resurrected")
 for pid:String in sample.pieces:
  if pid==held.piece_id:
   ck(same_solid(held.solid,sample.pieces[pid]),label+" selected finished leaf replaces only that leaf")
  else:ck(same_solid(held.remaining[pid],sample.pieces[pid]),label+" sibling provenance mesh retained unchanged")
 var output:={"seed":sample.specimen.seed,"lot":sample.lot,"solid":sample.active,"face":sample.facet}
 ck(footprint(output)==footprint(held),label+" render mesh has exact same arrays, not just an equal-looking stone")

func legacy()->void:
 var raw:={"phase":"rough","lot":"dew","face":"","album":{"violet":{"along":true}},"last":{"lot":"violet","face":"along"}}
 if not ck(save_as(raw,1500),"old raw and album sample load through actual disk"):return
 ck(domain.workshop_tier()==3 and record()==raw and not domain.exchange_view().ready,"legacy raw unchanged, III and no accidental receipt")
 ck(domain.cut("across"),"unseeded fixed cut remains operable")
 ck(not domain.exchange_view().ready and domain.appraise(),"unseeded specimen archives in old mechanism only")
 ck(record().album=={"violet":{"along":true},"dew":{"across":true}} and record().last=={"lot":"dew","face":"across"},"old two catalog entries remain exact")
 ck(domain.collection_view().collectibles.is_empty() and domain.collection_view().receipts.is_empty() and farm.coins==1500,"old archives do not invent sold or collected J6 stock")

func new_registry()->void:
 var held:=produce("dew",Vector3.RIGHT,.015,true,true)
 if held.is_empty():return
 var original_raw:=record()
 original_raw.erase("portfolio")
 original_raw.erase("intake")
 var wallet:int=farm.coins
 if not ck(save_as(original_raw,wallet),"held J4 certified receipt (without J6 key) loads"):return
 var exchange:Dictionary=domain.exchange_view()
 ck(exchange.ready and exchange.can_collect and exchange.can_sell and int(exchange.seed)==int(held.seed) and exchange.piece_id==held.piece_id and exchange.certificate.face_key==held.face.key,"old held J4 piece opens J6 as itself, no conversion payout")
 ck(farm.coins==wallet and same_solid(held.solid,domain.finish_view().active),"held J4 reload hasn't changed stone or balance")
 no_op(func():return domain.settle_collect("not-the-piece"),"wrong collect identity")
 no_op(func():return domain.settle_sell(exchange.id,int(exchange.credit)+1),"stale/higher payout quote")
 if not ck(domain.settle_collect(exchange.id),"collect real certified unit"):return
 ck(farm.coins==wallet and record().phase=="empty","collect takes custody without inventing coins, releases bench")
 ck(not record().has("finish") and not record().has("saw") and not record().has("specimen"),"live source moved to terminal receipt, not duplicated on bench")
 no_op(func():return domain.settle_collect(exchange.id),"duplicate collect")
 no_op(func():return domain.settle_sell(exchange.id,int(exchange.credit)),"cannot sell prior transferred active piece")
 check_custody(exchange.id,held,"collected immediately")
 ck(farm.load_game(false,false),"re-open actual J6 fixture from disk")
 check_custody(exchange.id,held,"collected after reload")
 # Mutating an item snapshot must not poison the underlying archive cache.
 var external:Dictionary=domain.collection_item(exchange.id)
 var edits:PackedVector3Array=external.active.vertices
 edits[0]+=Vector3(.012,.01,-.003)
 var altered:Dictionary=external.active
 altered.vertices=edits
 external.active=altered
 external.receipt.certificate.mass_mg=-1
 check_custody(exchange.id,held,"archive reads are immutable")
 ck(int(domain.collection_item(exchange.id).receipt.certificate.mass_mg)>0,"returned certificate metadata is detached")
 var second:=produce("apricot",Vector3(.31,.25,1.).normalized(),-.011)
 if second.is_empty():return
 var offer:Dictionary=domain.exchange_view()
 var expected:=Portfolio.price(second.lot,float(second.solid.volume),float(Cut.root(second.seed,second.lot).volume),3)
 ck(offer.credit==expected and offer.cost==Rules.LOTS[second.lot].cost and expected>0,"live quote equals disclosed deterministic in-game formula")
 no_op(func():return domain.settle_sell(exchange.id,int(offer.credit)),"stale prior specimen cannot claim current offer")
 var coins_before:int=farm.coins
 if not ck(domain.settle_sell(offer.id,int(offer.credit)),"sell exact actual quote"):return
 ck(farm.coins==coins_before+int(offer.credit) and record().phase=="empty","exact once fictional wallet credit and clears held piece")
 no_op(func():return domain.settle_sell(offer.id,int(offer.credit)),"duplicate sale cannot mint coins")
 var catalog:Dictionary=domain.collection_view()
 ck(catalog.receipts.size()==2 and catalog.receipts[0].id==exchange.id and catalog.receipts[1].id==offer.id,"joint journal respects exact historical order")
 ck(catalog.collectibles.size()==1 and catalog.collectibles[0].id==exchange.id,"sold piece retained only as historical receipt")
 ck(farm.load_game(false,false) and farm.coins==coins_before+int(offer.credit),"sold payout survives reload without doubling")
 check_custody(offer.id,second,"sold history exact after reload")
 check_custody(exchange.id,held,"prior display item still identical")
 var candidate:Dictionary=domain.stock_view("dew")
 ck(candidate.can_buy and candidate.id not in [exchange.id,offer.id] and candidate.seed!=held.seed,"next real stock candidate has independent paid identity")
 no_op(func():return domain.buy_preview("dew",exchange.id,int(held.seed)),"stale preview cannot reroll source")
 var disk:=read_disk()
 var archive:Dictionary=disk.lapidary.portfolio
 ck(archive.records[0].id==exchange.id and archive.records[1].id==offer.id and not archive.records[0].has("mesh"),"archival JSON saves token history, never baked lookalikes")
 var damaged:=disk.duplicate(true)
 damaged.lapidary.portfolio.records[0].specimen.seed=int(held.seed)+1
 ck(not farm._saved_data_valid(damaged),"collector rejects replayed lookalike if only seed is changed")
 damaged=disk.duplicate(true)
 damaged.lapidary.portfolio.records[0].saw.history[0].parent="plausible-but-absent"
 ck(not farm._saved_data_valid(damaged),"broken geometry chronology rejected before a load")
 damaged=disk.duplicate(true)
 damaged.lapidary.portfolio.records[1].credit=int(offer.credit)+1
 ck(not farm._saved_data_valid(damaged),"invented sale credit rejected")
 damaged=disk.duplicate(true)
 damaged.lapidary.portfolio.records.reverse()
 ck(not farm._saved_data_valid(damaged),"out-of-order terminal records rejected")
 damaged=disk.duplicate(true)
 damaged.lapidary.portfolio.records.append(archive.records[1].duplicate(true))
 ck(not farm._saved_data_valid(damaged),"duplicate immutable terminal record rejected")

func full_fixture_row(serial:int,disposition:String)->Dictionary:
 var lot:="dew"
 var id:="j1-%d"%serial
 var seed:=posmod(serial*104729*48271,2147483646)+1
 var token:=Saw.token_base(id)+1
 var evt:=Saw.plane(Vector3.RIGHT,0.)
 evt.merge({"token":token,"parent":Saw.ROOT_ID,"negative":Saw.negative_id(token),"positive":Saw.positive_id(token)})
 var saw:={"version":1,"stroke_seq":1,"selected":evt.negative,"history":[evt],"draft":{}}
 var source:=Cut.root(seed,lot)
 var parts:=Cut.split(source,Vector3.RIGHT,0.)
 if parts.is_empty():return {}
 var body:Dictionary=parts.negative
 var events:Array[Dictionary]=[]
 var token_floor:=Finish.token_base(id,evt.negative)
 for i in 3:
  var faces:=Finish.Geom.faces(body)
  if faces.size()!=1:return {}
  var target:Dictionary=faces[0]
  var depth:int=Finish.DEPTH_UM[i]
  events.append({"token":token_floor+i+1,"stage":i,"face_key":target.key,"depth_um":depth})
  if depth>0:
   var trim:=Finish.Geom.trim(body,target.normal,target.offset_m,float(depth)/1.e6)
   if trim.is_empty():return {}
   body=trim.piece
 var finishing:={"version":1,"piece_id":evt.negative,"seq":3,"certified":true,"history":events,"draft":{}}
 var price:=Portfolio.price(lot,float(body.volume),float(source.volume),3) if disposition=="sell" else 0
 return {"id":id,"disposition":disposition,"credit":price,"cost":8,"lot":lot,"specimen":{"id":id,"seed":seed,"version":1},"saw":saw,"finish":finishing}

func capacity()->void:
 var raw:=Rules.EMPTY.duplicate(true)
 var rows:Array[Dictionary]=[]
 for serial in range(1,Portfolio.JOURNAL_LIMIT+1):
  var row:=full_fixture_row(serial,"collect" if serial<=Portfolio.COLLECTION_LIMIT else "sell")
  if not ck(not row.is_empty(),"exact replay fixture valid on serial "+str(serial)):return
  rows.append(row)
 ck(rows.size()==36,"all 36 allowed records are real reconstructed specimens")
 raw["portfolio"]={"version":1,"records":rows.slice(0,Portfolio.COLLECTION_LIMIT)}
 if not ck(save_as(raw,3600),"24 valid collectibles accepted in real isolated farm file"):return
 var candidate:Dictionary=domain.stock_view("apricot")
 ck(candidate.can_buy,"can still buy with collection full if sale available")
 var new:=produce("apricot",Vector3.RIGHT,0.,false)
 if new.is_empty():return
 var offer:Dictionary=domain.exchange_view()
 ck(not offer.can_collect and offer.can_sell,"25th collectible blocked but owner can still sell exact work")
 no_op(func():return domain.settle_collect(offer.id),"collection overflow")
 ck(domain.settle_sell(offer.id,int(offer.credit)),"sale still available at full collection")
 raw["portfolio"]["records"]=rows
 if not ck(save_as(raw,4200),"36-record real bounded journal accepted"):return
 var catalog:Dictionary=domain.collection_view()
 ck(catalog.receipts.size()==36 and catalog.collectibles.size()==24 and catalog.receipts[0].id=="j1-1" and catalog.receipts[-1].id=="j1-36","actual cap loads all receipts and chronological endpoints")
 candidate=domain.stock_view("dew")
 ck(not candidate.can_buy,"new purchases refused at cap instead of stranding unfinished stone")
 no_op(func():return domain.buy("dew"),"journal exhaustion even via old buy entry")
 var bad:=read_disk()
 bad.lapidary.portfolio.records.append(full_fixture_row(37,"sell"))
 ck(not farm._saved_data_valid(bad),"37th real journal state rejected")
 bad=read_disk()
 var extra_collect:=full_fixture_row(25,"collect")
 bad.lapidary.portfolio.records[24]=extra_collect
 ck(not farm._saved_data_valid(bad),"25th real collectible rejected when reading a corrupted save")

func run()->void:
 farm=root.get_node("Farm")
 domain=farm.lapidary
 if not is_instance_valid(domain):quit(3);return
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or slot==OS.get_user_data_dir() or not slot.is_absolute_path() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 farm.set_process(false)
 legacy()
 new_registry()
 capacity()
 print("J6_CUSTODY_RESULT ",total-failures,"/",total)
 quit(1 if failures else 0)