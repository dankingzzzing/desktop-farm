extends Node
## Read-only order inventory and field handoff. Nothing is planted, bought,
## or reserved. The world locator restores the same modal and viewpoint.
const ReadPlan=preload("res://scripts/order_field_plan.gd")
const Paper=preload("res://scripts/ledger_paper.gd")
const Layout=preload("res://scripts/ranch_layout.gd")

var hud: CanvasLayer
var panel: PanelContainer
var _scroll: ScrollContainer
var _stack: VBoxContainer
var _subtitle: Label
var _note: Label
var _back: Button
var _index:=-1
var _id:=""
var _version:=""

func build(owner_hud: CanvasLayer) -> void:
 hud=owner_hud
 panel=hud.panel(hud.root,Vector2(850,600))
 panel.name="OrderFieldPlanner"
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
 panel.grow_vertical=Control.GROW_DIRECTION_BOTH
 panel.offset_left=-425;panel.offset_right=425;panel.offset_top=-300;panel.offset_bottom=300
 var body:=_column(panel,11)
 var mast:=HBoxContainer.new()
 mast.add_theme_constant_override("separation",13)
 body.add_child(mast)
 hud.icon(mast,"basket",46)
 var header:=_column(mast,1)
 header.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _label(header,"田间备货单",27,Paper.INK).name="OrderFieldPlannerTitle"
 _subtitle=_label(header,"",18,Paper.MUTED)
 _subtitle.name="OrderFieldPlannerSubtitle"
 _back=Paper.button(hud.button(mast,"返回邻里订单",_return_orders,"",Vector2(144,42)))
 _back.name="OrderFieldPlannerReturn"
 _back.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var close:=Paper.button(hud.button(mast,"",hud.close_modals,"close",Vector2(44,42)))
 close.name="OrderFieldPlannerClose"
 close.accessibility_name="关闭田间备货单"
 close.tooltip_text="关闭 · Esc"
 close.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 _scroll=ScrollContainer.new()
 _scroll.name="OrderFieldPlannerScroll"
 _scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 _scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 _scroll.follow_focus=true
 body.add_child(_scroll)
 _stack=_column(_scroll,12)
 _stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _note=_label(body,"",16,Paper.MUTED)
 _note.name="OrderFieldPlannerNotice"
 panel.hide()
 Farm.changed.connect(refresh)

func open_order(index: int) -> void:
 var plan: Dictionary=ReadPlan.read(Farm,index)
 if plan.is_empty() or str(plan.get("status",""))!="open":return
 _index=index
 _id=str(plan.order_id)
 _version=""
 hud.close_modals()
 hud.toast.hide()
 panel.show()
 hud._modal_backdrop.show()
 hud.present_panel(panel)
 refresh()
 _back.grab_focus()

func _column(parent: Control,gap: int) -> VBoxContainer:
 var box:=VBoxContainer.new()
 box.add_theme_constant_override("separation",gap)
 parent.add_child(box)
 return box

func _label(parent: Control,caption: String,points: int,tint: Color) -> Label:
 var label: Label=hud.text(parent,caption,points,tint)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 return label

func refresh() -> void:
 if not is_instance_valid(panel) or not panel.visible:return
 var locator: Variant=hud.get_parent().get("order_field_locator")
 if is_instance_valid(locator) and locator.active:return
 var plan:=_current_plan()
 var fingerprint:=JSON.stringify(plan)
 if fingerprint==_version:return
 var focused:=panel.get_viewport().gui_get_focus_owner()
 var focused_name:=String(focused.name) if is_instance_valid(focused) and _stack.is_ancestor_of(focused) else ""
 var y:=_scroll.scroll_vertical if not _version.is_empty() else 0
 _version=fingerprint
 for old in _stack.get_children():
  _stack.remove_child(old)
  old.queue_free()
 _note.text="只查看，不会播种、购买、装车或移动角色。在田畦数不是收成份数，成熟也不代表达到订单品质。"
 if plan.is_empty():
  _subtitle.text="这张订单已更新"
  _label(_stack,"原订单不在当前清单中。返回邻里订单查看最新委托。",22,Paper.INK)
 else:
  _subtitle.text=str(plan.get("order_name","邻里订单"))
  match str(plan.get("status","")):
   "shipping":_label(_stack,"这单已装车，正在运送。不需再次备货。",22,Paper.INK)
   "done":_label(_stack,"这单已送达。不需再次备货。",22,Paper.INK)
   "open":
    var intro:="库存已达本单品类与品质要求；是否可装车以订单页为准。" if plan.get("inventory_ready",false) else "先核对合格库存，再去田里看。预计收成不提前计入。"
    _label(_stack,intro,17,Paper.MUTED)
    for record: Dictionary in plan.rows:_render_ingredient(record)
   _:_label(_stack,"订单状态已变，返回邻里订单确认。",22,Paper.INK)
 _restore_scroll.call_deferred(fingerprint,y,focused_name)

func _restore_scroll(version: String,y: int,focused_name: String) -> void:
 if not panel.visible or _version!=version:return
 _scroll.scroll_vertical=y
 if focused_name.is_empty():return
 var target:=_stack.find_child(focused_name,true,false) as Button
 if is_instance_valid(target):target.grab_focus()
 else:_back.grab_focus()

func _current_plan() -> Dictionary:
 var plan:Dictionary=ReadPlan.read(Farm,_index)
 # A refreshed daily slot must not turn yesterday's plan into a new order.
 return plan if str(plan.get("order_id",""))==_id else {}

func _render_ingredient(item: Dictionary) -> void:
 var key:=str(item.key)
 var product:String=Farm.PRODUCTS.get(key,{}).get("name",key)
 var gap:=int(item.shortage)
 var card:=Paper.group(_stack,Paper.LEAF if gap==0 else Paper.LINEN,16,12)
 card.name="OrderFieldIngredient_"+key
 var body:=_column(card,7)
 var lead:=HBoxContainer.new()
 lead.add_theme_constant_override("separation",11)
 body.add_child(lead)
 hud.icon(lead,key,42)
 var title:=_column(lead,1)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _label(title,product,21,Paper.INK)
 var quality: String={"giant":"只收巨果","rare":"只收异色","special":"异色或巨果"}.get(str(item.feature),"")
 if int(item.minimum_stars)>1:quality=("%s · "%quality if not quality.is_empty() else "")+"至少 %d 星"%int(item.minimum_stars)
 _label(title,"品质不限" if quality.is_empty() else quality,16,Paper.MUTED).name="OrderFieldQuality_"+key
 var stock:=_label(body,"需求 %d 份 · 合格库存 %d 份 · 本单仍缺 %d 份"%[int(item.needed),int(item.eligible),gap],20,Paper.RUST if gap>0 else Paper.HERB)
 stock.name="OrderFieldStock_"+key
 if not item.is_crop:
  _label(body,"不是田间作物，请从对应的生产渠道备货。",17,Paper.MUTED)
  return
 if int(item.planted)>0:
  for field:Dictionary in item.fields:
   var section:=int(field.section)
   var caption:="%s · 在田 %d 畦 · 成熟 %d 畦"%[str(field.name),int(field.planted),int(field.ripe)]
   _field_row(body,caption,key,section,false)
  return
 _label(body,"当前没有在田的%s。"%product,17,Paper.MUTED)
 if gap==0:return
 match str(item.get("plant_hint","")):
  "locked":
   _label(body,"尚未解锁。"+str(item.get("crop_lock_reason","")),17,Paper.RUST)
   return
  "no_empty":
   _label(body,"已开垦田区没有空畦。可等现有作物收获后再安排。",17,Paper.MUTED)
   return
  "need_seeds":
   _label(body,"种子不足 · 当前种植方式每畦需 %d 颗，库存 %d 颗。仍可查看空畦位置。"%[int(item.seed_cost),int(item.seeds_available)],17,Paper.RUST)
  "available":
   _label(body,"如果想补种，下面是已开垦的空畦。",17,Paper.MUTED)
  _:return
 for section:int in Layout.FIELD_SECTIONS.size():
  var indices:=_field_indices(item,section,true)
  if indices.is_empty():continue
  _field_row(body,"%s · 空畦 %d 处"%[Layout.FIELD_SECTIONS[section].name,indices.size()],key,section,true)

func _field_row(parent: Control,caption: String,key: String,section: int,empty: bool) -> void:
 var group:=Paper.group(parent,Paper.PAGE,9,3)
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",8)
 group.add_child(row)
 var heading:=_label(row,caption,17,Paper.INK)
 heading.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var button:=Paper.button(hud.button(row,"定位空畦" if empty else "在田里看",_locate.bind(key,section,empty),"",Vector2(114,40)))
 button.name=("OrderFieldLocateEmpty_" if empty else "OrderFieldLocate_")+key+"_%d"%section
 button.tooltip_text="只移动观察镜头；关闭后回到这里。"

func _field_indices(item: Dictionary,section: int,empty: bool) -> Array:
 if empty:
  var indices: Array[int]=[]
  for i:int in item.get("empty_plots",[]):
   if Layout.field_for_plot(i)==section:indices.append(i)
  return indices
 for field:Dictionary in item.get("fields",[]):
  if int(field.section)==section:return field.plots
 return []

func _locate(key: String,section: int,empty: bool) -> void:
 var plan:=_current_plan()
 var ids:Array=[]
 if str(plan.get("status",""))=="open":
  for item:Dictionary in plan.rows:
   if str(item.key)!=key:continue
   if not empty or (item.shortage>0 and item.planted==0 and item.plant_hint in ["available","need_seeds"]):
    ids=_field_indices(item,section,empty)
   break
 if ids.is_empty():
  refresh()
  _note.text="田区或订单刚刚更新，请以当前信息为准。"
  return
 var game:=hud.get_parent()
 var locator: Variant=game.get("order_field_locator")
 if is_instance_valid(locator) and not locator.closed.is_connected(refresh):locator.closed.connect(refresh,CONNECT_DEFERRED)
 if not game.open_order_field_locator(ids,empty):
  _note.text="现在不能打开田区视图；可在结束当前操作后重试。"

func _return_orders() -> void:
 hud.journal_ui.return_from_field_plan(_index,_id)
