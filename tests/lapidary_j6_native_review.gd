extends "res://tests/lapidary_j5_native_review.gd"
## Two actual paid stones, actual shop upgrades and physical input, no seeded
## specimen/certificate injection into the isolated fresh farm.
const Art=preload("res://scripts/lapidary_free_piece_art.gd")
var station_session:Node3D
var station_eye:Camera3D
var services_name:=""
var prefix_root:=""
var collected_id:=""
var sold_id:=""
var collected_shape:Dictionary={}
var collected_proof:Dictionary={}
var sold_shape:Dictionary={}
var sold_credit:=0
var in_sale:=false
var cert_wallet:=0

func _initialize()->void:
 print("J6_NATIVE_PID ",OS.get_process_id())
 create_timer(256.).timeout.connect(func():quit(90))
 call_deferred("run")

func finish()->void:
 print("RESULT J6_NATIVE ",checks-failures,"/",checks," captures=",stages," size=",root.size," backend=",RenderingServer.get_current_rendering_method())
 if is_instance_valid(game):game.queue_free()
 await process_frame;await process_frame
 quit(int(failures>0))

func service_access(which:String)->bool:
 station_eye=root.get_camera_3d()
 if not checked(station_eye==game.world.camera and field.first_person.active,"real first-person outside "+which):return false
 # Actual walking through the same open forecourt, never position teleport.
 var pt:=Vector2(-.78,1.39) if which=="intake" else (Vector2(-.155,.94) if which=="archive" else Vector2(.73,1.39))
 if bench.large_hall:
  if which in ["archive","settlement"]:
   var goal:Vector3=bench.to_local(bench.call(which+"_entry_point"))
   pt=Vector2(goal.x,-1.98)
  if not checked(aisle_walk(pt),"real walk via the aisle to "+which):return false
 elif not afoot(pt,.235):afoot(Vector2(0.,1.39),.23)
 var p:Vector3=bench.call(which+"_entry_point")
 if which=="archive":
  var visible_sample:MeshInstance3D=bench.settlement.archive_mesh()
  if not checked(is_instance_valid(visible_sample) and visible_sample.is_visible_in_tree() and visible_sample.mesh!=null,"reloaded physical display sample has visible geometry"):return false
  p=visible_sample.to_global(visible_sample.get_aabb().get_center())
 if not checked(p.is_finite(),"real location exists for "+which):return false
 await aim_world(p)
 print("RESULT J6_ENTRY ",which," actual_target=",field._interactable," feet=",field.position)
 if not checked(field._interactable.get("kind","")==("lapidary_collection" if which=="archive" else "lapidary_"+which),"raw captured mouselook resolves physical "+which):return false
 key(KEY_E);await settle(6)
 station_session=bench.get("settlement" if which=="archive" else which) as Node3D
 if which=="intake" and not Array(OS.get_cmdline_user_args()).has("--j7-light"):
  key(KEY_F2);await settle(2)
 services_name=which
 return checked(is_instance_valid(station_session) and station_session.is_open() and root.get_camera_3d()==station_session.get("eye"),"actual E opens "+which+" bench")

func service_xy(id:String)->Vector2:
 var marker:Vector3=station_session.aim_point(id)
 var active:=root.get_camera_3d()
 if not marker.is_finite() or active.is_position_behind(marker):return Vector2.INF
 var p:=active.unproject_position(marker)
 return p if root.get_visible_rect().has_point(p) else Vector2.INF

func service_click(id:String,hold_sec:float=.06)->bool:
 var p:=service_xy(id)
 if not checked(p.is_finite(),"actual button on "+services_name+" "+id):return false
 if station_session.has_method("_target"):
  if not checked(station_session.call("_target",p)==id,"button ray first intersects target "+id):return false
 elif station_session.has_method("hit_action"):
  if not checked(station_session.call("hit_action",p)==id,"intake visible physical ray finds correct button "+id):return false
 left_(p,true);await create_timer(hold_sec).timeout
 left_(p,false);await settle(6)
 return true

func leave_service()->bool:
 key(KEY_ESCAPE);await settle(5)
 return checked(not station_session.is_open() and root.get_camera_3d()==station_eye and field.first_person.active,"exit returns exact original first-person world camera")

func shape_lookup(holder:Node)->Array:
 var geo:Array=[]
 if not is_instance_valid(holder):return geo
 var meshes:Array=holder.find_children("*","MeshInstance3D",true,false)
 if holder is MeshInstance3D:meshes.append(holder)
 for m:MeshInstance3D in meshes:
  if not m.is_visible_in_tree() or m.mesh==null:continue
  var out:Array=[]
  for i in m.mesh.get_surface_count():
   var a:Array=m.mesh.surface_get_arrays(i)
   if a.size()<=Mesh.ARRAY_INDEX:continue
   var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   out.append([v.size(),hash(v),hash(a[Mesh.ARRAY_INDEX])])
  geo.append(out)
 return geo

func same_piece_geometry(a:Dictionary,b:Dictionary)->bool:return geometry(a,b)

func assert_all_pieces(a:Dictionary,b:Dictionary,what:String)->void:
 check(a.size()==b.size(),what+" count")
 for id:String in a:
  check(b.has(id) and same_piece_geometry(a[id],b.get(id,{})),what+" "+id)

func seeded_intake(lot:String,tag:String)->bool:
 # Exact control UI handshake is tested below once the world session lands.
 if not await service_access("intake"):return false
 return await actual_buy(lot,tag)

func clear_j3_for_finish(n:int)->bool:
 if not await enter_saw():return false
 if not await configure(0.):return false
 var base:=work()
 var parent:String=base.selected
 start_wallet=farm.coins+8 # J3 harness convention, uses the actual pre-feed wallet.
 if not await click_part("Clamp") or not await feed(false):return false
 verify_result(parent,base.active)
 if n==2:
  var w:=work()
  var child:String=w.selected
  if not await configure(45.):return false
  if not await click_part("Clamp") or not await feed(false):return false
  verify_result(child,w.active)
  var chosen:String=work().history.back().positive
  for i in 5:
   if work().selected==chosen:break
   if not await click_part("PieceNext"):return false
  if not checked(work().selected==chosen,"real J3 controls select the grandchild before grinding"):return false
 await record("03-cut")
 key(KEY_ESCAPE);await settle(4)
 return checked(not saw.is_open() and field.first_person.active,"physical saw closes back to farm")

func finish_for_exchange(n:int)->bool:
 if not await open_finish():return false
 var before:=finish_view()
 if not checked(before.enabled and before.faces.size()>=n and before.certificate.is_empty(),"finishing receives real ungraded child"):return false
 if n==2:
  var old:=int(bench_finish.get("face_index"))
  if not await finish_click("FaceNext"):return false
  check(int(bench_finish.get("face_index"))!=old,"physical face cycle selects a different exposed cut plane")
 cert_wallet=farm.coins
 for step in ["coarse","fine","polish"]:
  var s0:=finish_view()
  if not checked(s0.stage==step,"actual next finishing stage "+step):return false
  if not await finish_click("Prepare") or not await finish_feed(false,step):return false
  var s1:=finish_view()
  check(farm.coins==cert_wallet,"grinding never awards or deducts money")
  if step=="polish":
   check(geometry(s0.active,s1.active) and s0.dust_m3==s1.dust_m3 and stage_shader()==3,"polish changes finish only, retained mesh unchanged")
  else:
   check(weight_mm3(s0.active)>weight_mm3(s1.active) and not geometry(s0.active,s1.active),"stage removes real geometry "+step)
 await record("04-finished")
 if not await finish_click("Inspect"):return false
 var proof:=finish_view()
 if not checked(proof.stage=="complete" and not proof.certificate.is_empty() and farm.coins==cert_wallet,"real inspection certifies the actual child without payout"):return false
 await record("05-physical-card")
 key(KEY_ESCAPE);await settle(4)
 return checked(not bench_finish.is_open() and field.first_person.active,"physical finishing bench closes back to world station")

func run()->void:
 farm=root.get_node("Farm")
 var flags:=Array(OS.get_cmdline_user_args())
 var slot:String=farm.save_dir
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 if DisplayServer.get_name()=="headless":quit(3);return
 audit_size=Vector2i(900,600) if flags.has("--compact") else Vector2i(1280,800)
 prefix_root="j6-"+str(audit_size.x)+"-"
 prefix=prefix_root
 pictures=flags.has("--j6-photos");private_dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if pictures and (not private_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(private_dir)):quit(3);return
 preload("res://tests/established_farm.gd").prepare(farm)
 farm.coins=start_coins;farm.muted=true;farm.weather="sun";farm.weather_mode="sun";farm.minute=670.
 root.mode=Window.MODE_WINDOWED;root.size=audit_size
 if not checked(tier()==1 and farm.lapidary.collection_view().collectibles.is_empty(),"fresh default farm and empty portfolio, no testing tier override"):await finish();return
 if not await launch_world():await finish();return
 pre_ledger=outsider_ledger()
 for k in range(1,5):
  if not await paid_next(k):await finish();return
 if not checked(tier()==5 and farm.coins==385,"through four real upgrades, V cabinet purchased with 615 test coins"):await finish();return
 prefix=prefix_root+"a-"
 if not await seeded_intake("dew","a"):await finish();return
 if not await clear_j3_for_finish(2):await finish();return
 if not await finish_for_exchange(2):await finish();return
 if not await real_settlement(false):await finish();return
 prefix=prefix_root+"b-"
 if not await seeded_intake("apricot","b"):await finish();return
 if not await clear_j3_for_finish(1):await finish();return
 if not await finish_for_exchange(1):await finish();return
 if not await real_settlement(true):await finish();return
 prefix=prefix_root
 await replay_both()
 await finish()

func mesh_signature(resource:Mesh)->Array:
 var result:Array=[]
 if resource==null:return result
 for i in resource.get_surface_count():
  var a:Array=resource.surface_get_arrays(i)
  if a.size()<=Mesh.ARRAY_INDEX:continue
  var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  result.append([v.size(),hash(v),hash(a[Mesh.ARRAY_INDEX])])
 return result

func cloud(surface:MeshInstance3D)->Array:
 var unique:Dictionary={}
 if not is_instance_valid(surface) or surface.mesh==null:return []
 for s in surface.mesh.get_surface_count():
  var a:Array=surface.mesh.surface_get_arrays(s)
  if a.size()<=Mesh.ARRAY_VERTEX:continue
  for p:Vector3 in a[Mesh.ARRAY_VERTEX]:
   var key:=Vector3i(roundi(p.x*1e6),roundi(p.y*1e6),roundi(p.z*1e6))
   unique[key]=true
 var v:=unique.keys()
 v.sort_custom(func(a,b):return str(a)<str(b))
 return v

func actual_buy(lot:String,tag:String)->bool:
 var before:=ledger();var bytes:=save_bytes();var wallet:int=farm.coins
 if tag=="a":
  var was:Dictionary=station_session.preview_view()
  if not await service_click("Next"):return false
  check(station_session.preview_view().lot!=was.lot,"real physical next changes market lot from "+str(was.lot))
  if not await service_click("Previous"):return false
  check(station_session.preview_view().lot==was.lot,"physical previous returns to same unsold lot")
 for i in 3:
  if station_session.preview_view().lot==lot:break
  if not await service_click("Next"):return false
 var offer:Dictionary=station_session.preview_view()
 if not checked(offer.lot==lot and offer.get("can_buy",false),"current stock is the actual requested visible paid lot "+lot):return false
 var src:=station_session.get("sample") as MeshInstance3D
 var pose:=station_session.get("pivot") as Node3D
 var light:=station_session.get("side_light") as SpotLight3D
 if not checked(is_instance_valid(src) and is_instance_valid(pose) and is_instance_valid(light) and src.get_meta("specimen_seed",0)==offer.seed and src.get_meta("specimen_id","")==offer.id,"actual viewed Mesh instance bears offered exact seed and specimen id"):return false
 var pixels0:=cloud(src)
 var angle_before:float=pose.rotation.y
 var lamp_before:bool=light.visible
 if not await service_click("RotateRight") or not await service_click("Lamp"):return false
 check(not is_equal_approx(pose.rotation.y,angle_before) and light.visible!=lamp_before and cloud(src)==pixels0 and station_session.preview_view()==offer,"real rotated sample and side-light without changing offered stone")
 check(ledger()==before and save_bytes()==bytes and farm.coins==wallet,"browsing/rotating/light does not debit or change persistent ledger")
 await record("01-real-rotating-intake")
 if not await service_click("Quote"):return false
 var frozen:Dictionary=station_session.quote_view()
 check(frozen.get("id")==offer.id and int(frozen.get("seed",0))==int(offer.seed) and frozen.get("price")==offer.price,"physical intake quote explicitly binds the visible id, seed and price")
 check(ledger()==before and save_bytes()==bytes and farm.coins==wallet,"visible quote alone is not a purchase")
 await record("02-real-stock-quote")
 if not await service_click("Confirm",.14):return false
 check(ledger()==before and save_bytes()==bytes and farm.coins==wallet,"release early before buy cannot debit")
 if not await service_click("Confirm",.65):return false
 var paid:=ledger()
 source_id=paid.get("specimen",{})
 if not checked(paid.phase=="rough" and paid.lot==lot and source_id.id==offer.id and int(source_id.seed)==int(offer.seed) and farm.coins==wallet-int(offer.price) and same_json(paid,disk_state().get("lapidary",{})),"physical purchase charges exactly offered amount and saves actual looked-at specimen"):return false
 print("RESULT J6_BUY ",tag," quote=",offer," paid=",source_id," coins=",farm.coins)
 if station_session.is_open():
  if not await leave_service():return false
 else:check(root.get_camera_3d()==station_eye and field.first_person.active,"completed purchase restores first-person automatically")
 var paid_mesh:=bench.live_piece.find_child("RoughSpecimen",true,false) as MeshInstance3D
 if not is_instance_valid(paid_mesh):
  for m:MeshInstance3D in bench.live_piece.find_children("*","MeshInstance3D",true,false):
   if cloud(m)==pixels0:paid_mesh=m;break
 check(not pixels0.is_empty() and is_instance_valid(paid_mesh) and cloud(paid_mesh)==pixels0,"paid stock's actual 3D vertex cloud is exactly what the player saw")
 return true

func verify_rendered(id:String,saved_shape:Dictionary,stored:Dictionary)->bool:
 if not checked(not stored.is_empty() and stored.id==id and same_piece_geometry(stored.active,saved_shape),"read-only source replay reconstructs exact certified mesh "+id):return false
 var m:MeshInstance3D=station_session.archive_mesh()
 var model:=Art.mesh(stored.active,int(stored.specimen.seed),str(stored.lot),stored.facet)
 var shelf:=bench.find_child("DisplayShelf",true,false) as Node3D
 if not checked(is_instance_valid(m) and is_instance_valid(shelf) and shelf.is_ancestor_of(m) and m.is_visible_in_tree(),"actual tier V shelf physically renders the archive, not generic jewelry or substitute"):return false
 check(not mesh_signature(model).is_empty() and mesh_signature(m.mesh)==mesh_signature(model),"rendered shelf uses exact archived finished vertices and indices")
 print("RESULT J6_RENDERED ",id," mesh_surfaces=",m.mesh.get_surface_count()," path=",m.get_path())
 return true

func verify_browsing_mesh(id:String,shape_:Dictionary)->bool:
 var detail:Dictionary=farm.lapidary.collection_item(id)
 if not checked(not detail.is_empty() and same_piece_geometry(shape_,detail.active),"archive browsing resolves original saved geometry"):return false
 var shown:=station_session.get("workpiece") as MeshInstance3D
 var expected:=Art.mesh(detail.active,int(detail.specimen.seed),str(detail.lot),detail.facet)
 return checked(is_instance_valid(shown) and shown.is_visible_in_tree() and not mesh_signature(expected).is_empty() and mesh_signature(shown.mesh)==mesh_signature(expected),"read-only archive bench visibly mounts exact saved geometry")

func archive_world_shot(flag:String)->void:
 if not pictures:return
 afoot(Vector2(-.155,.94),.20)
 var m:MeshInstance3D=station_session.archive_mesh()
 if not is_instance_valid(m):return
 await aim_world(m.to_global(m.get_aabb().get_center()))
 await record(flag)
func verify_sold_sibling_from_receipt(id:String,name_:String)->bool:
 var receipt_before:=save_bytes()
 var ledger_before:=ledger()
 var wallet:=int(farm.coins)
 if not await service_click("Current"):return false
 var row:Dictionary=station_session.current_receipt()
 if not checked(station_session.get("view_mode")=="receipt" and row.get("id","")==id and row.get("disposition","")=="sell" and int(row.get("credit",-1))==sold_credit,"physical 查账 selects exact persisted sale, no synthetic or cached work-state receipt"):return false
 var entry:Dictionary=farm.lapidary.collection_item(id)
 var viewport_mesh:=station_session.get("workpiece") as MeshInstance3D
 if not checked(is_instance_valid(viewport_mesh) and viewport_mesh.is_visible_in_tree(),"actual sold-lot non-sold sibling has mounted 3D mesh in receipt read-only mode"):return false
 var piece_id:=str(viewport_mesh.get_meta("piece_id",""))
 if not checked(viewport_mesh.get_meta("specimen_id","")==id and piece_id!=str(row.piece_id) and entry.get("pieces",{}).has(piece_id),"visible read-only mesh is a surviving sibling, never the sold primary"):return false
 var expected:=Art.mesh(entry.pieces[piece_id],int(entry.specimen.seed),str(entry.lot),{})
 check(not mesh_signature(expected).is_empty() and mesh_signature(viewport_mesh.mesh)==mesh_signature(expected),"receipt display reconstructs exact saved sibling vertex and index data")
 await record(name_)
 for id_:String in ["Sell","Collect","Confirm"]:
  if not await service_click(id_,.84 if id_=="Confirm" else .06):return false
 check(save_bytes()==receipt_before and ledger()==ledger_before and int(farm.coins)==wallet,"physical Sell, Collect and held Confirm in receipt mode cannot charge, duplicate or alter sale")
 return true


func real_settlement(sell:bool)->bool:
 var finished:=finish_view()
 var info:Dictionary=farm.lapidary.exchange_view()
 if not checked(info.get("ready",false) and info.id==source_id.id and finished.certificate==info.certificate and farm.coins==cert_wallet,"settlement accepts only actually certified piece"):return false
 var occupied:Dictionary=ledger()
 var original_disk:=save_bytes()
 var balance:int=farm.coins
 var prev_collection:Dictionary=farm.lapidary.collection_view()
 var expected_credit:int=int(info.credit) if sell else 0
 if not await service_access("settlement"):return false
 if finished.pieces.size()>1:
  if not await service_click("PieceNext"):return false
  check(ledger()==occupied and save_bytes()==original_disk and farm.coins==balance,"read-only browse over real sibling cannot change certified selection or wallet")
  if not await service_click("Current"):return false
 if sell and not checked(info.can_sell and int(info.credit)>0,"current item actually has a priced sale quote"):return false
 if not sell and not checked(info.can_collect,"capacity actually permits collecting current item"):return false
 if not await service_click("Sell" if sell else "Collect"):return false
 var quote:Dictionary=station_session.get("quote")
 check(quote.get("id")==info.id and quote.get("piece_id")==info.piece_id and quote.get("mode")==("sell" if sell else "collect") and int(quote.get("credit",-1))==expected_credit,"actual physical quote names exact certified item and coin outcome")
 check(ledger()==occupied and save_bytes()==original_disk and farm.coins==balance,"visible disposition quote itself has no financial or storage effect")
 print("RESULT J6_QUOTE ",quote," same_certificate=",info.certificate.piece_id," expected_credit=",expected_credit)
 await record("06-real-disposition-quote")
 if not await service_click("Confirm",.19):return false
 check(ledger()==occupied and save_bytes()==original_disk and farm.coins==balance,"release during confirmation does not move a gemstone or wallet")
 if not await service_click("Confirm",.92):return false
 var after:=ledger()
 var cv:Dictionary=farm.lapidary.collection_view()
 if not checked(after.phase=="empty" and not after.has("specimen") and not after.has("saw") and not after.has("finish") and cv.receipts.size()==prev_collection.receipts.size()+1 and farm.coins==balance+expected_credit,"held physical disposition commits once, empties active stone/work and credits only sale"):return false
 var row:Dictionary={}
 for r:Dictionary in cv.receipts:
  if r.id==info.id:row=r
 if not checked(not row.is_empty() and row.disposition==("sell" if sell else "collect") and int(row.credit)==expected_credit and int(row.sibling_count)==finished.pieces.size()-1 and cv.collectibles.size()==prev_collection.collectibles.size()+(0 if sell else 1),"receipt retains correct action, credit and immutable sibling trace"):return false
 var actual:Dictionary=farm.lapidary.collection_item(info.id)
 assert_all_pieces(actual.get("pieces",{}),finished.pieces,"durable replay includes original siblings")
 check(same_piece_geometry(actual.active,finished.active) and same_json(after,disk_state().get("lapidary",{})),"saved final geometry matches pre-disposition piece")
 var committed:=save_bytes()
 if not await service_click("Confirm",.86):return false
 check(ledger()==after and save_bytes()==committed and farm.coins==balance+expected_credit,"repeat confirm without current quote cannot duplicate collection/sale")
 if not sell:
  collected_id=str(info.id);collected_shape=finished.active;collected_proof=actual
  if not await service_click("ArchiveNext"):return false
  if not verify_browsing_mesh(collected_id,collected_shape):return false
  await record("07-physical-archive")
 else:
  sold_id=str(info.id);sold_credit=expected_credit;sold_shape=finished.active
  check(sold_id!=collected_id and not cv.collectibles.any(func(item):return item.id==sold_id),"sold piece never becomes the other owned shelf sample")
  await record("07-sold-once")
  if not await verify_sold_sibling_from_receipt(sold_id,"08-read-only-sale-receipt"):return false
 print("RESULT J6_SETTLED ",row," balance_before/after=",balance,"/",farm.coins," collectibles=",cv.collectibles.size()," journal=",cv.receipts.size())
 if not await leave_service():return false
 if not sell:
  if not verify_rendered(collected_id,collected_shape,farm.lapidary.collection_item(collected_id)):return false
  await archive_world_shot("08-owned-shelf")
  if not await service_access("archive"):return false
  if not verify_browsing_mesh(collected_id,collected_shape):return false
  if not await leave_service():return false
 return true

func replay_both()->void:
 var before:=ledger()
 var wallet:int=farm.coins
 if not checked(farm.load_game(false,false) and same_json(ledger(),before) and farm.coins==wallet,"entire persisted market progression restores from actual saved file"):return
 if not await launch_world():return
 station_session=bench.get("settlement") as Node3D
 if not verify_rendered(collected_id,collected_shape,farm.lapidary.collection_item(collected_id)):return
 await archive_world_shot("98-reloaded-shelf-standing")
 if not await service_access("archive"):return
 var portfolio:Dictionary=farm.lapidary.collection_view()
 if not checked(portfolio.collectibles.size()==1 and portfolio.receipts.size()==2 and portfolio.collectibles.front().id==collected_id and farm.coins==wallet,"fresh Main still has one owned collection and two immutable receipts"):return
 if not await service_click("ArchiveNext"):return
 verify_browsing_mesh(collected_id,collected_shape)
 var sold:Dictionary=farm.lapidary.collection_item(sold_id)
 check(sold.disposition=="sell" and int(sold.receipt.credit)==sold_credit and same_piece_geometry(sold.active,sold_shape),"sale remains inspectable receipt, not an owned shelf item or new cash")
 check(not farm.lapidary.exchange_view().get("ready",false),"no active sale material after reload")
 await record("99-reloaded-physical-archive")
 if not await verify_sold_sibling_from_receipt(sold_id,"100-reloaded-sale-receipt"):return
 var bytes:=save_bytes()
 if not await service_click("Confirm",.9):return
 check(wallet==farm.coins and save_bytes()==bytes and same_json(ledger(),before),"reopened cabinet cannot repeat payout or move a saved sample")
 await leave_service()
