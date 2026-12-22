extends Node3D
## First-person read-only quote browser plus one explicit, held confirmation.
## Only the domain may commit, using the quoted specimen and numeric credit.
const Stand:=preload("res://scripts/lapidary_collection_stand.gd")
const PieceArt:=preload("res://scripts/lapidary_free_piece_art.gd")
const Fitout:=preload("res://scripts/lapidary_workshop_fitout.gd")
const OAK_AT:=Vector3(.22,.8525,.02)
const ENTRY_AT:=Vector3(1.185,1.054,.45)
const HOLD_SECONDS:=.72
const ACTIONS:=["PiecePrev","PieceNext","Collect","Sell","Confirm","Exit","ArchivePrev","ArchiveNext","Current"]
const LABELS:Dictionary={"PiecePrev":"上一件 · 只看留料","PieceNext":"下一件 · 只看留料","Collect":"查看收藏报价",
 "Sell":"查看出售报价","Confirm":"长按确认 · 松开取消","Exit":"离开交割台",
 "ArchivePrev":"上一件已收藏","ArchiveNext":"下一件已收藏","Current":"回到在手工件"}

var workshop:Node3D
var entry:Node3D
var field:Node3D
var stand:Node3D
var eye:Camera3D
var workpiece:MeshInstance3D
var exchange:Dictionary={}
var quote:Dictionary={}
var view_mode:="work"
var last_message:=""
var _work:Dictionary={}
var _owned:Dictionary={}
var _ids:Array[String]=[]
var _archive_ids:Array[String]=[]
var _piece_index:=0
var _archive_index:=0
var _receipt:Dictionary={}
var _receipt_item:Dictionary={}
var _receipt_ids:Array[String]=[]
var _receipt_index:=0
var _receipt_piece_index:=0
var _active:=false
var _available:=true
var _elapsed:=0.
var _held:=""
var _key_cursor:=-1
var _previous:Camera3D
var _mouse:=Input.MOUSE_MODE_VISIBLE
var _visible_before:Dictionary={}
var _mesh_key:=""
var _shelf_focus:=""
var _shelf_key:=""
var _archive_root:Node3D
var _lower:Node3D
var _archive_contents:Node3D
var _archived_model:MeshInstance3D
var _bar:CanvasLayer
var _status:Label
var _detail:Label
var _hold_status:Label
var _ring:ProgressBar

func install(owner:Node3D)->void:
 workshop=owner
 name="ExchangeSession"
 entry=Node3D.new();entry.name="ExchangePhysicalEntry";entry.position=ENTRY_AT;add_child(entry)
 var tab:=MeshInstance3D.new();var mesh:=BoxMesh.new()
 mesh.size=Vector3(.234,.067,.042);tab.mesh=mesh
 var material:=StandardMaterial3D.new();material.albedo_color=Color("526652");material.roughness=.68
 tab.material_override=material;entry.add_child(tab)
 Stand.label(entry,"ExchangeLegend","交割收藏",Vector3(0,0,.023),.00168,0.,Color("fff0c6"))
 _archive_root=Node3D.new();_archive_root.name="WorkshopArchive";add_child(_archive_root)
 set_process(false)

func mark_ready(available:bool)->void:
 _available=available
 if is_instance_valid(entry):entry.visible=available and not _active
 if is_instance_valid(workshop) and workshop.placed:_refresh_shelf()

func is_open()->bool:
 return _active

func entry_point()->Vector3:
 return entry.global_position if is_instance_valid(entry) else Vector3.INF

func aim_point(action:String)->Vector3:
 return Stand.marker(stand,action) if is_instance_valid(stand) else Vector3.INF

func points()->Dictionary:
 var result:Dictionary={}
 if is_instance_valid(stand):
  for action:String in ACTIONS:result[action]=aim_point(action)
 return result

func archive_mesh()->MeshInstance3D:
 return _archived_model if is_instance_valid(_archived_model) and _archived_model.mesh!=null else null

func has_archive_display()->bool:
 return archive_mesh()!=null

func current_receipt()->Dictionary:
 return _receipt.duplicate(true) if view_mode=="receipt" else {}

func _open_receipt(earlier:bool)->void:
 quote={}
 _owned=_collection()
 var rows:Array=_owned.get("receipts",[])
 _receipt={};_receipt_item={};_receipt_ids.clear();_receipt_piece_index=0
 view_mode="receipt"
 if rows.is_empty():
  last_message="尚无交割回执"
  return
 _receipt_index=posmod(_receipt_index-1,rows.size()) if earlier else rows.size()-1
 _receipt=rows[_receipt_index]
 _receipt_item=_item(str(_receipt.get("id","")))
 if _receipt_item.is_empty():
  last_message="凭据未能重放 · 不显示替代工件"
  return
 var pieces:Dictionary=_receipt_item.get("pieces",{})
 var main_id:=str(_receipt.get("piece_id",""))
 var keys:Array=pieces.keys();keys.sort()
 for key in keys:
  # The main finished leaf is deliberately excluded. In particular the sold
  # piece can never reappear here, nor can this route add to the owned shelf.
  if str(key)!=main_id and str(key)!=str(_receipt_item.get("selected","")):
   _receipt_ids.append(str(key))

func _receipt_piece_id()->String:
 return _receipt_ids[_receipt_piece_index] if not _receipt_ids.is_empty() else ""

func _collection()->Dictionary:
 var domain:Object=Farm.lapidary
 return domain.collection_view()

func _exchange_state()->Dictionary:
 var domain:Object=Farm.lapidary
 return domain.exchange_view()

func _item(id:String)->Dictionary:
 var domain:Object=Farm.lapidary
 return domain.collection_item(id)

func _owned_ids(list:Variant)->Array[String]:
 var out:Array[String]=[]
 for row:Dictionary in list:
  var id:=str(row.get("id",""))
  if not id.is_empty():out.append(id)
 return out

func _discard_archive_model()->void:
 if is_instance_valid(_archive_contents):
  var old_parent:=_archive_contents.get_parent()
  if is_instance_valid(old_parent):old_parent.remove_child(_archive_contents)
  _archive_contents.queue_free()
 _archive_contents=null;_archived_model=null;_shelf_key=""

func _refresh_shelf()->void:
 if not is_instance_valid(_archive_root):return
 var owned:=_collection()
 var ids:=_owned_ids(owned.get("collectibles",[]))
 var shelf:=Fitout.display_shelf(workshop.fitout)
 if not is_instance_valid(shelf):
  if not is_instance_valid(_lower):_lower=Stand.mount_lower(_archive_root)
  _lower.visible=not _active
  if ids.is_empty():
   _discard_archive_model()
   return
  _refresh_item_on(_lower,ids,Stand.LOWER_LIMIT)
 else:
  if is_instance_valid(_lower):_lower.hide()
  if ids.is_empty():
   _discard_archive_model()
   return
  _refresh_item_on(shelf,ids,Stand.ARCHIVE_LIMIT)
 if is_instance_valid(_archive_contents):_archive_contents.visible=not _active

func _refresh_item_on(parent:Node3D,ids:Array[String],extent:Vector3)->void:
 var id:String=_shelf_focus if ids.has(_shelf_focus) else str(ids.back())
 var key:="%d:%s"%[parent.get_instance_id(),id]
 if _shelf_key==key and is_instance_valid(_archive_contents):return
 _discard_archive_model()
 var item:=_item(id)
 if item.is_empty() or str(item.get("disposition",""))!="collect":return
 _archive_contents=Node3D.new();_archive_contents.name="ArchiveContents";parent.add_child(_archive_contents)
 _archive_contents.visible=not _active
 _shelf_key=key
 _archived_model=MeshInstance3D.new();_archived_model.name="CollectedSample"
 _archive_contents.add_child(_archived_model)
 var original:Dictionary=item.get("specimen",{})
 var leaf:Dictionary=item.get("active",{})
 var facet:Dictionary=item.get("facet",{})
 var material_mesh:=PieceArt.mesh(leaf,int(original.get("seed",0)),str(item.get("lot","")),facet)
 if not Stand.seat(_archived_model,material_mesh,facet.get("normal",Vector3.ZERO),extent):
  _archive_contents.remove_child(_archived_model);_archived_model.queue_free();_archived_model=null
  Stand.label(_archive_contents,"ArchivePlaque","已收藏 · 展位不足",Vector3(0,-.018,.166),.0010,-.28,Color("f6db9b"))
  return
 _archived_model.set_meta("specimen_id",id)
 _archived_model.set_meta("piece_id",str(item.get("selected","")))
 var cert:Dictionary=(item.get("receipt",{}) as Dictionary).get("certificate",{})
 var title:="%.2f 克"%(float(cert.get("mass_mg",0))/1000.0) if cert.has("mass_mg") else "已鉴定"
 Stand.label(_archive_contents,"ArchivePlaque","藏品  "+title,Vector3(0,-.018,.167),.00103,-.25,Color("fbe4a7"))

func open_archive(player:Node3D)->bool:
 return open(player,true)

func open(player:Node3D,gallery:bool=false)->bool:
 if _active or not _available or not workshop.placed or not player.first_person.active:return false
 if (not workshop.is_near(player.position) or (workshop.large_hall and not player.can_reach(workshop.archive_entry_point() if gallery else entry_point(),player.REACH))) or is_instance_valid(workshop.desk_lens):return false
 if is_instance_valid(workshop.active_lapidary_station()):return false
 field=player
 field.velocity=Vector2.ZERO
 field.prompt.hide()
 _active=true
 quote={}
 _held="";_elapsed=0.;_key_cursor=-1;last_message="";_mesh_key="";_piece_index=0;_archive_index=0
 view_mode="archive" if gallery else "work"
 _receipt={};_receipt_item={};_receipt_ids.clear();_receipt_index=0;_receipt_piece_index=0
 _previous=get_viewport().get_camera_3d()
 _mouse=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 for node in [workshop.live_piece,workshop.mineral_study,entry,workshop.free_saw.entry,workshop.finishing.entry,
    workshop.plans.entry,workshop.get_node_or_null("AppraisalBase"),workshop.get_node_or_null("Velvet"),
    workshop.get_node_or_null("IdleExchangeTools"),field.game.hud.control_hint,field.first_person._reticle]:
  if is_instance_valid(node):
   _visible_before[node]=node.visible
   node.hide()
 stand=Stand.mount(self);stand.position=OAK_AT
 workpiece=MeshInstance3D.new();workpiece.name="ExchangeWorkpiece";stand.add_child(workpiece)
 eye=Camera3D.new();eye.name="ExchangeFirstPerson";eye.near=.040
 if is_instance_valid(_previous):eye.cull_mask=_previous.cull_mask
 add_child(eye);eye.make_current()
 get_viewport().size_changed.connect(_frame)
 get_window().focus_exited.connect(_focus_lost)
 _make_bar()
 _refresh_shelf()
 _sync(true)
 set_process(true)
 return true

func _frame()->void:
 if not is_instance_valid(eye):return
 var extent:=get_viewport().get_visible_rect().size
 eye.fov=55. if extent.y>0. and extent.x/extent.y<1.56 else 49.
 eye.look_at_from_position(to_global(OAK_AT+Vector3(.101,.55 if workshop.large_hall else .742,1.20)),to_global(OAK_AT+Vector3(.012,.128,.035)))

func close()->void:
 if not _active:return
 _cancel_hold(false)
 quote={}
 _active=false;set_process(false)
 for node in _visible_before:
  if is_instance_valid(node):node.visible=bool(_visible_before[node])
 _visible_before.clear()
 mark_ready(_available)
 if is_instance_valid(workshop):workshop._sync()
 if get_viewport().size_changed.is_connected(_frame):get_viewport().size_changed.disconnect(_frame)
 var window:=get_window()
 if is_instance_valid(window) and window.focus_exited.is_connected(_focus_lost):window.focus_exited.disconnect(_focus_lost)
 if is_instance_valid(_previous):_previous.make_current()
 for child in [eye,stand,_bar]:
  if is_instance_valid(child):
   remove_child(child);child.queue_free()
 eye=null;stand=null;workpiece=null;_bar=null;_status=null;_detail=null;_hold_status=null;_ring=null
 if DisplayServer.get_name()!="headless" and is_instance_valid(window) and window.has_focus():
  Input.mouse_mode=_mouse
 if is_instance_valid(field):
  var walk=field.first_person
  if walk.active:
   if walk.can_walk(true):walk.sync_camera()
   else:walk.leave()
  field._update_prompt()
 field=null;_previous=null

func _sync(reset:bool=false)->void:
 exchange=_exchange_state()
 _work=Farm.lapidary.finish_view()
 _owned=_collection()
 var old_id:=_archive_id()
 _archive_ids=_owned_ids(_owned.get("collectibles",[]))
 if reset and _archive_ids.has(_shelf_focus):_archive_index=_archive_ids.find(_shelf_focus)
 elif not reset and _archive_ids.has(old_id):_archive_index=_archive_ids.find(old_id)
 _archive_index=clampi(_archive_index,0,maxi(0,_archive_ids.size()-1))
 var previous:=_piece_id()
 _ids.clear()
 var parts:Dictionary=_work.get("pieces",{})
 var active_id:=str(exchange.get("piece_id",_work.get("selected","")))
 if parts.has(active_id):_ids.append(active_id)
 var other:Array=parts.keys();other.sort()
 for id in other:
  if not _ids.has(str(id)):_ids.append(str(id))
 if reset:_piece_index=0
 elif _ids.has(previous):_piece_index=_ids.find(previous)
 _piece_index=clampi(_piece_index,0,maxi(0,_ids.size()-1))
 _pose()
 _frame()
 _report()

func _archive_id()->String:
 return _archive_ids[_archive_index] if _archive_index>=0 and _archive_index<_archive_ids.size() else ""

func _piece_id()->String:
 return _ids[_piece_index] if _piece_index>=0 and _piece_index<_ids.size() else ""

func _pose()->void:
 if not is_instance_valid(workpiece):return
 var plaque:=stand.get_node_or_null("DisplayKind") as Label3D
 if plaque:
  plaque.text="藏品展读" if view_mode=="archive" else ("回执详读" if view_mode=="receipt" else ("长按确认" if not quote.is_empty() else "交割簿"))
 var read_cap:=stand.get_node_or_null("Controls/Current/CapMotion/CapLegend") as Label3D
 if read_cap:
  read_cap.text="在手" if not _ids.is_empty() else ("上单" if view_mode=="receipt" else "查账")
 var original:Dictionary={}
 var piece:Dictionary={}
 var facet:Dictionary={}
 var lot:String=""
 var id:String=""
 var serial:String=""
 if view_mode=="archive":
  id=_archive_id()
  var item:=_item(id) if not id.is_empty() else {}
  if str(item.get("disposition",""))=="collect":
   original=item.get("specimen",{});piece=item.get("active",{});facet=item.get("facet",{})
   lot=str(item.get("lot",""));serial=str(item.get("selected",""))
 elif view_mode=="receipt":
  id=str(_receipt.get("id",""))
  serial=_receipt_piece_id()
  original=_receipt_item.get("specimen",{})
  lot=str(_receipt_item.get("lot",""))
  piece=(_receipt_item.get("pieces",{}) as Dictionary).get(serial,{})
 else:
  serial=_piece_id()
  original=_work.get("specimen",{})
  id=str(original.get("id",""));lot=str(_work.get("lot",""))
  piece=(_work.get("pieces",{}) as Dictionary).get(serial,{})
  if serial==str(_work.get("selected","")):
   facet=_work.get("facet",{})
 var key:="%s/%s/%s/%s"%[view_mode,id,serial,facet.get("key","")]
 if _mesh_key==key:return
 _mesh_key=key
 workpiece.hide();workpiece.mesh=null
 for key_:String in ["specimen_id","piece_id"]:
  if workpiece.has_meta(key_):workpiece.remove_meta(key_)
 if piece.is_empty() or original.is_empty():return
 var body:=PieceArt.mesh(piece,int(original.get("seed",0)),lot,facet)
 if Stand.seat(workpiece,body,facet.get("normal",Vector3.ZERO),Stand.BENCH_LIMIT):
  workpiece.position+=Stand.TRAY_POINT
  workpiece.set_meta("specimen_id",id)
  workpiece.set_meta("piece_id",serial)
  workpiece.show()
 else:last_message="实际工件宽度超过展位 · 原记录未变更"

func _target(screen:Vector2)->String:
 if not is_instance_valid(eye) or not is_instance_valid(stand):return ""
 var from:=eye.project_ray_origin(screen)
 var direction:=eye.project_ray_normal(screen)
 var range_min:=INF
 var chosen:=""
 var controls:Dictionary=stand.get_meta("controls",{})
 for name_:String in ACTIONS:
  var anchor:=controls.get(name_) as Node3D
  if not is_instance_valid(anchor):continue
  var half:Vector3=anchor.get_meta("j6_exchange_hit_half",Stand.BTN_HALF)
  var inverse:=anchor.global_transform.affine_inverse()
  var hit:Variant=AABB(-half,half*2.).intersects_ray(inverse*from,inverse.basis*direction)
  if hit is Vector3:
   var dist:=from.distance_squared_to(anchor.global_transform*Vector3(hit))
   if dist<range_min:range_min=dist;chosen=name_
 return chosen

func handle_input(event:InputEvent)->bool:
 if not _active:return false
 if event is InputEventKey:
  var by:="key/%d"%event.keycode
  if not event.pressed:
   if _held==by:_cancel_hold(true)
   return true
  if event.echo:return true
  match event.keycode:
   KEY_ESCAPE:close()
   KEY_TAB:
    if not _held.is_empty():_cancel_hold(true)
    if _key_cursor<0:_key_cursor=ACTIONS.size()-1 if event.shift_pressed else 0
    else:_key_cursor=posmod(_key_cursor+(-1 if event.shift_pressed else 1),ACTIONS.size())
    _report()
   KEY_E,KEY_ENTER,KEY_KP_ENTER:
    if _key_cursor>=0:_action(ACTIONS[_key_cursor],by)
  return true
 if event is InputEventMouseMotion:
  var hover:=_target(event.position)
  if _held=="mouse" and hover!="Confirm":_cancel_hold(true)
  _report(hover)
  return true
 if event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed:
    _key_cursor=-1
    var action:=_target(event.position)
    if not action.is_empty():_action(action,"mouse")
   elif _held=="mouse":_cancel_hold(true)
  return true
 return false

func _action(action:String,from:String)->void:
 if action=="Exit":close();return
 if not _held.is_empty():return
 match action:
  "Collect","Sell":
   _make_quote(action)
   return
  "Confirm":
   if quote.is_empty():
    last_message="回执只读 · 不再结算" if view_mode=="receipt" else "还没有报价 · 请先选收藏或出售"
   else:
    _held=from;_elapsed=0.;last_message=""
    Stand.hold(stand,true)
   _pose();_report(action)
   return
  "ArchivePrev","ArchiveNext":
   var already:=view_mode=="archive"
   quote={};view_mode="archive";last_message=""
   _archive_ids=_owned_ids(_collection().get("collectibles",[]))
   if not _archive_ids.is_empty():
    if not already:
     _archive_index=_archive_ids.find(_shelf_focus) if _archive_ids.has(_shelf_focus) else 0
    else:_archive_index=posmod(_archive_index+(-1 if action=="ArchivePrev" else 1),_archive_ids.size())
    _shelf_focus=_archive_id()
   _refresh_shelf()
  "Current":
   last_message=""
   if _ids.is_empty():_open_receipt(view_mode=="receipt")
   else:quote={};view_mode="work";_piece_index=0
  "PiecePrev","PieceNext":
   quote={}
   if view_mode=="receipt":
    if _receipt_ids.size()>1:
     _receipt_piece_index=posmod(_receipt_piece_index+(-1 if action=="PiecePrev" else 1),_receipt_ids.size())
     last_message=""
    else:last_message="只有这一件可查看的留料" if _receipt_ids.size()==1 else "本单没有可查看的留料"
   elif view_mode=="archive":
    last_message="请按「在手」返回这轮工件"
   elif _ids.size()>1:
    _piece_index=posmod(_piece_index+(-1 if action=="PiecePrev" else 1),_ids.size())
    last_message="" if _piece_index==0 else "留料只读 · 交割不会重复结算"
   else:last_message="本轮没有可翻看的其他留料"
 _pose();_report(action)

func _make_quote(action:String)->void:
 quote={};last_message=""
 var fresh:=_exchange_state()
 exchange=fresh
 if view_mode=="receipt":
  last_message="回执留料仅供查看 · 不再出售或收藏"
 elif view_mode!="work":
  last_message="已收藏只供查看 · 交割前请回到在手工件"
 elif not bool(fresh.get("ready",false)):
  last_message="先完成磨抛并取得鉴定证卡，才可交割"
 elif _piece_id()!=str(fresh.get("piece_id","")):
  last_message="这块是只读留料 · 请选已鉴定的工件"
 else:
  var mode:="collect" if action=="Collect" else "sell"
  if not bool(fresh.get("can_"+mode,false)):
   last_message=str(fresh.get(mode+"_reason","目前无法办理"))
  else:
   quote={"mode":mode,"id":str(fresh.get("id","")),"piece_id":str(fresh.get("piece_id","")),
    "credit":0 if mode=="collect" else int(fresh.get("credit",0)),"cost":int(fresh.get("cost",0)),
    "coins":Farm.coins,"sibling_count":int(fresh.get("sibling_count",0))}
 _pose();_report(action)

func _cancel_hold(report:bool)->void:
 if _held.is_empty():return
 _held="";_elapsed=0.
 Stand.hold(stand,false)
 if report:
  last_message="尚未交割 · 长按已中断，没有金币变动"
  _report("Confirm")

func _focus_lost()->void:
 _cancel_hold(true)

func _process(delta:float)->void:
 if not _active:return
 if not is_instance_valid(field) or not field.active or not field.first_person.active or field.game.hud.modal_open() or Farm.paused:
  close();return
 if not field.game.qa_mode and not get_window().has_focus():_focus_lost()
 if _held.is_empty():return
 _elapsed+=minf(delta,.08)
 if is_instance_valid(_ring):_ring.value=100.*clampf(_elapsed/HOLD_SECONDS,0.,1.)
 if _elapsed>=HOLD_SECONDS:_commit_quote()

func _commit_quote()->void:
 var expected:=quote.duplicate(true)
 _cancel_hold(false)
 quote={}
 if expected.is_empty():return
 var fresh:=_exchange_state()
 var mode:=str(expected.mode)
 var valid:=bool(fresh.get("ready",false)) and bool(fresh.get("can_"+mode,false)) and str(fresh.get("id",""))==str(expected.id) and str(fresh.get("piece_id",""))==str(expected.piece_id)
 if mode=="sell":valid=valid and int(fresh.get("credit",-1))==int(expected.credit)
 if not valid:
  last_message="报价已失效 · 未办理。请重新查看报价"
  _sync();return
 var domain:Object=Farm.lapidary
 var accepted:bool=domain.settle_collect(str(expected.id)) if mode=="collect" else domain.settle_sell(str(expected.id),int(expected.credit))
 if accepted:
  if mode=="collect":
   _shelf_focus=str(expected.id);view_mode="archive"
   last_message="已收藏原工件 · 不增加金币"
  else:
   view_mode="work";last_message="已出售 · 收到 %d 金币"%int(expected.credit)
  _refresh_shelf()
 else:last_message=str(domain.reason)
 _sync(true)

func _make_bar()->void:
 _bar=CanvasLayer.new();_bar.name="ExchangeReadout";_bar.layer=98;add_child(_bar)
 var full:=Control.new();full.mouse_filter=Control.MOUSE_FILTER_IGNORE;_bar.add_child(full)
 full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var card:=PanelContainer.new();card.mouse_filter=Control.MOUSE_FILTER_IGNORE;full.add_child(card)
 card.anchor_left=.088;card.anchor_right=.912;card.anchor_top=1.;card.anchor_bottom=1.
 card.offset_top=-133.;card.offset_bottom=-17.
 var frame:=StyleBoxFlat.new();frame.bg_color=Color("2b4238");frame.border_color=Color("d9bc7a")
 frame.set_border_width_all(1);frame.set_corner_radius_all(11)
 frame.content_margin_left=13.;frame.content_margin_right=13.;frame.content_margin_top=7.;frame.content_margin_bottom=6.
 card.add_theme_stylebox_override("panel",frame)
 var lines:=VBoxContainer.new();lines.mouse_filter=Control.MOUSE_FILTER_IGNORE;card.add_child(lines)
 lines.add_theme_constant_override("separation",3)
 _status=Label.new();_status.name="ExchangeStatus";_status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _status.add_theme_font_size_override("font_size",20)
 _status.add_theme_color_override("font_color",Color("fff0cb"))
 _status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 lines.add_child(_status)
 _detail=Label.new();_detail.name="ExchangeDetail";_detail.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _detail.add_theme_font_size_override("font_size",17)
 _detail.add_theme_color_override("font_color",Color("dfdcbc"))
 _detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _detail.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 lines.add_child(_detail)
 _hold_status=Label.new();_hold_status.name="ExchangeHint";_hold_status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _hold_status.add_theme_font_size_override("font_size",16)
 _hold_status.add_theme_color_override("font_color",Color("e2bc85"))
 _hold_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _hold_status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 lines.add_child(_hold_status)
 _ring=ProgressBar.new();_ring.name="ExchangeHold";_ring.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _ring.custom_minimum_size.y=6.;_ring.show_percentage=false
 var background:=StyleBoxFlat.new();background.bg_color=Color("172d24");background.set_corner_radius_all(3)
 var fill:=StyleBoxFlat.new();fill.bg_color=Color("c88e69");fill.set_corner_radius_all(3)
 _ring.add_theme_stylebox_override("background",background);_ring.add_theme_stylebox_override("fill",fill)
 lines.add_child(_ring)

func _report(hover:String="")->void:
 if not is_instance_valid(_status):return
 if not quote.is_empty():
  var selling:=str(quote.mode)=="sell"
  var gross:=int(quote.credit)
  _status.text=("%s 工件 %s · %s"%["出售" if selling else "收藏",quote.piece_id,("到账 %d 金币"%gross) if selling else "0 金币、不收入"])
  _detail.text="原料已付 %d · 钱包现有 %d · 确认后 %d · 留料 %d 件，仅供回看"%[
   int(quote.cost),Farm.coins,Farm.coins+gross,int(quote.sibling_count)]
 elif view_mode=="receipt":
  var row_id:=str(_receipt.get("id",""))
  if row_id.is_empty():
   _status.text="还没有交割回执"
   _detail.text="收藏和出售完成后，可来这里核对金额与留料"
  else:
   var sold:=str(_receipt.get("disposition",""))=="sell"
   var count:=_receipt_ids.size()
   _status.text="回执 %s  ·  %s  ·  %d 金币"%[
    row_id,"已出售" if sold else "已收藏",int(_receipt.get("credit",0))]
   _detail.text="只读留料 %d / %d  ·  工件 %s  ·  %s"%[
    _receipt_piece_index+1 if count>0 else 0,count,_receipt_piece_id() if count>0 else "无",
    "已售主件不展示" if sold else "主件见收藏柜"]
 elif view_mode=="archive":
  var archive_id:=_archive_id()
  _status.text="收藏柜 · %d / %d"%[(_archive_index+1) if not archive_id.is_empty() else 0,_archive_ids.size()]
  _detail.text="同一份实物网格 · 只可翻看已藏工件" if not archive_id.is_empty() else "还没有藏品 · 已出售工件不进入展示柜"
  if not archive_id.is_empty():
   var row:Dictionary=(_owned.get("collectibles",[]) as Array)[_archive_index]
   var cert:Dictionary=row.get("certificate",{})
   var mass:="%.2f 克"%(float(cert.get("mass_mg",0))/1000.0) if cert.has("mass_mg") else "已鉴定"
   _detail.text="工件 %s  ·  %s  ·  留料 %d 件，仅供回看"%[row.get("piece_id",""),mass,row.get("sibling_count",0)]
 elif _piece_id().is_empty():
  _status.text="在手无待交割工件 · 先选料、切割与鉴定"
  _detail.text="旧标本仍保留 · 交割回执 %d 份 · 钱包 %d 金币"%[( _owned.get("receipts",[]) as Array).size(),Farm.coins]
 else:
  var candidate:=_piece_id()==str(exchange.get("piece_id","")) and bool(exchange.get("ready",false))
  _status.text="%s  ·  %d / %d  ·  工件 %s"%[
   "可交割" if candidate else ("留料只读" if _piece_index>0 else "尚未完成鉴定"),_piece_index+1,_ids.size(),_piece_id()]
  var dust:float=float(_work.get("dust_m3",0.))
  _detail.text="其他工件 %d 件 · 去除 %.2f cm³ · 钱包 %d 金币"%[maxi(0,_ids.size()-1),dust*1e6,Farm.coins]
 var key:String=ACTIONS[_key_cursor] if _key_cursor>=0 else hover
 var hint:=str(LABELS.get(key,"点台面实体按键 · Tab 键盘选取 · Esc 退出"))
 if view_mode=="receipt":hint="上件 / 下件查看留料 · 上单查看较早回执 · 全程只读"
 elif key=="Current" and _ids.is_empty():hint="查看最近一张交割回执"
 _hold_status.text=last_message if not last_message.is_empty() else hint
 _ring.value=100.*clampf(_elapsed/HOLD_SECONDS,0.,1.) if not _held.is_empty() else 0.
