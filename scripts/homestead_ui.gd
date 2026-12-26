extends Node

const Paper:=preload("res://scripts/ledger_paper.gd")
const Rules := preload("res://scripts/homestead_buildings.gd")
const INK:=Paper.INK
const MUTED:=Paper.MUTED
const RUST:=Paper.RUST
const SERVICE_POINTS := {"fields":"sluice_north","warehouse":"packing","coop":"egg_cabinet",
 "barns":"feed_counter","kitchen":"serving","mill":"grist"}
var hud: CanvasLayer
var panel: PanelContainer
var rows: Dictionary={}
var selected := "house"
var title: Label
var status: Label
var advice: Label
var _notice_timer: Timer
var _notice_text:=""
var _packing_hint: Label
var _packing_bar: ProgressBar
var _packing_icon: TextureRect
var _costs: HBoxContainer
var _guide_panel: PanelContainer
var phase_nodes: Array[Label]=[]
var phase_styles: Array[StyleBoxFlat]=[]
var construction_bar: ProgressBar
var construction_note: Label
var benefit: Label
var current_benefit: Label
var receipt: Label
var cost_nodes: Dictionary={}
var start_button: Button
var locate_button: Button
var slot_button: Button
var supply_buttons: Dictionary={}
var build_view: VBoxContainer
var spec: VBoxContainer
var route:=preload("res://scripts/homestead_route.gd").new()
var route_toggle: Button
var guide_title: Label
var guide_copy: Label
var guide_button: Button
var guide_action := ""
var service_button: Button
var packing_view: VBoxContainer
var packing_goods: VBoxContainer
var packing_summary: Label
var packing_title: Label
var packing_quantities: Label
var pack_one: Button
var pack_five: Button
var unpack: Button
var packing_key := ""
var packing_stamp := ""

func build(owner_ui: CanvasLayer) -> void:
 hud=owner_ui
 panel=hud.panel(hud.root,Vector2(978,660))
 panel.name="HomesteadConstruction"
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
 panel.grow_vertical=Control.GROW_DIRECTION_BOTH
 panel.offset_left=-489;panel.offset_right=489;panel.offset_top=-330;panel.offset_bottom=330
 build_view=VBoxContainer.new()
 build_view.add_theme_constant_override("separation",12)
 panel.add_child(build_view)
 var head:=HBoxContainer.new()
 head.add_theme_constant_override("separation",12)
 build_view.add_child(head)
 var heading: Label=hud.text(head,"开荒手账",29,INK)
 heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 route_toggle=Paper.button(hud.button(head,"升级路线",_toggle_route,"",Vector2(124,44)))
 route_toggle.name="ToggleUpgradeRoute"
 route_toggle.tooltip_text="按目标等级查看前置工程与材料预算，不会自动开工。"
 route_toggle.toggle_mode=true
 Paper.button(hud.button(head,"庭院精修",func():hud.get_parent().building_editor.open_yard(2,selected),"leaf",Vector2(132,44))).name="OpenYardFinish"
 Paper.button(hud.button(head,"皮卡车库",func():hud.garage.open(),"coin",Vector2(132,44))).name="BuildJournalGarage"
 var close:=Paper.button(hud.button(head,"",hud.close_modals,"close",Vector2(46,44)))
 close.name="CloseHomestead"
 close.tooltip_text="合上开荒手账"
 var resources:=HBoxContainer.new()
 resources.add_theme_constant_override("separation",14)
 Paper.group(build_view,Paper.LINEN,15,4).add_child(resources)
 receipt=hud.text(resources,"",18,INK)
 receipt.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 for material in Rules.MATERIALS:
  var id: String=material
  var find:=Paper.button(hud.button(resources,"",func():_locate(Farm.construction.best_source(id)),"",Vector2(144,38)))
  find.name="LocateBuildSupply_"+id
  find.tooltip_text="在地图上查看%s的位置"%Rules.MATERIALS[id]["name"]
  supply_buttons[id]=find
 var body:=HBoxContainer.new()
 body.size_flags_vertical=Control.SIZE_EXPAND_FILL
 body.add_theme_constant_override("separation",16)
 build_view.add_child(body)
 var list:=VBoxContainer.new()
 list.add_theme_constant_override("separation",5)
 Paper.group(body,Paper.LINEN,8,8).add_child(list)
 for id in Rules.ORDER:
  var key: String=id
  var entry:=Paper.button(hud.button(list,"",_select.bind(key),Rules.SITES[id]["icon"],Vector2(192,44)))
  entry.name="BuildSite_"+key
  entry.size_flags_vertical=Control.SIZE_EXPAND_FILL
  entry.alignment=HORIZONTAL_ALIGNMENT_LEFT
  entry.toggle_mode=true
  rows[key]=entry
 var details:=Paper.group(body,Paper.PAGE,18,14)
 details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 details.add_child(route)
 route.build(hud,_return_to_site)
 spec=VBoxContainer.new()
 spec.add_theme_constant_override("separation",10)
 details.add_child(spec)
 _build_stages()
 _build_actions()
 var footer:=HBoxContainer.new()
 footer.add_theme_constant_override("separation",12)
 build_view.add_child(footer)
 advice=hud.text(footer,"",17,MUTED)
 advice.name="HomesteadAdvice"
 advice.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 advice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 slot_button=Paper.button(hud.button(footer,"",_switch_slot,"",Vector2(170,40)))
 slot_button.name="SwitchHomesteadSave"
 slot_button.tooltip_text="开荒农场独立存档。切换前会保存当前农场。"
 _build_packing()
 _notice_timer=Timer.new()
 _notice_timer.one_shot=true
 _notice_timer.wait_time=4.
 _notice_timer.timeout.connect(refresh)
 panel.add_child(_notice_timer)
 panel.hide()
 Farm.changed.connect(refresh)

func _build_stages() -> void:
 title=hud.text(spec,"",26,INK)
 current_benefit=hud.text(spec,"",17,MUTED)
 current_benefit.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 benefit=hud.text(spec,"",19,INK)
 benefit.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var steps:=HBoxContainer.new()
 steps.add_theme_constant_override("separation",7)
 spec.add_child(steps)
 for tone in [Paper.LINEN,Paper.HERB,Color("f3dfb2")]:
  phase_styles.append(Paper.sheet(tone,6,7))
 for i in Rules.FIELD_COUNTS.size():
  var label: Label=hud.text(steps,"",17,INK)
  label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  label.custom_minimum_size.y=63
  phase_nodes.append(label)
 _guide_panel=Paper.group(spec,Paper.LEAF,15,10)
 var guide_row:=HBoxContainer.new()
 guide_row.add_theme_constant_override("separation",12)
 _guide_panel.add_child(guide_row)
 var guide_text:=VBoxContainer.new()
 guide_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 guide_row.add_child(guide_text)
 guide_title=hud.text(guide_text,"",18,INK)
 guide_copy=hud.text(guide_text,"",16,MUTED)
 guide_copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 guide_button=hud.button(guide_row,"",_guide,"",Vector2(138,40))
 guide_button.name="FarmGrowthNextStep"
 guide_button.focus_mode=Control.FOCUS_ALL
 guide_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER

func _build_actions() -> void:
 var gap:=Control.new()
 gap.size_flags_vertical=Control.SIZE_EXPAND_FILL
 spec.add_child(gap)
 _costs=HBoxContainer.new()
 _costs.add_theme_constant_override("separation",16)
 spec.add_child(_costs)
 hud.text(_costs,"本次用料",17,MUTED)
 for key in ["coins","wood","stone"]:
  var label: Label=hud.text(_costs,"",19,INK)
  label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
  cost_nodes[key]=label
 status=hud.text(spec,"",17,MUTED)
 status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 construction_bar=Paper.meter()
 construction_bar.name="BuildingProgress"
 construction_bar.max_value=1.
 construction_bar.step=0.
 spec.add_child(construction_bar)
 construction_note=hud.text(spec,"",17,MUTED)
 var buttons:=HBoxContainer.new()
 buttons.add_theme_constant_override("separation",12)
 spec.add_child(buttons)
 locate_button=Paper.button(hud.button(buttons,"看工地",func():_locate(selected),"",Vector2(128,48)))
 locate_button.name="ViewConstructionSite"
 service_button=Paper.button(hud.button(buttons,"看设备",func():_locate(SERVICE_POINTS[selected]),"",Vector2(128,48)))
 service_button.name="ViewBuildingService"
 var space:=Control.new()
 space.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 buttons.add_child(space)
 start_button=Paper.button(hud.button(buttons,"开工",_start,"",Vector2(234,48)),true)
 start_button.name="StartConstruction"

func notice(value: String) -> void:
 _notice_text=value
 _notice_timer.start()
 if packing_view.visible:_packing_hint.text=value
 else:advice.text=value

func open(site: String="") -> void:
 if Rules.SITES.has(site):selected=site
 elif not panel.visible:
  var job: Dictionary=Farm.construction.active_job()
  if not job.is_empty():selected=job["id"]
  elif Farm.construction.level(selected)>=Farm.construction.max_level(selected):
   for id in Rules.ORDER:
    if Farm.construction.level(id)<Farm.construction.max_level(id):
     selected=id
     break
 hud.close_modals()
 hud.toast.hide()
 _notice_timer.stop()
 packing_view.hide()
 _set_route(false)
 build_view.show()
 panel.show()
 hud._modal_backdrop.show()
 hud.present_panel(panel)
 refresh()
 hud.call_deferred("_fit_layout")

func _select(id: String) -> void:
 selected=id
 refresh()

func _set_route(show_route: bool) -> void:
 spec.visible=not show_route
 route.visible=show_route
 route_toggle.set_pressed_no_signal(show_route)
 route_toggle.text="返回工地" if show_route else "升级路线"

func _toggle_route() -> void:
 _set_route(not route.visible)
 refresh()
 hud.call_deferred("_fit_layout")

func _return_to_site(id: String) -> void:
 _set_route(false)
 _select(id)
 hud.call_deferred("_fit_layout")

func _start() -> void:
 if selected=="house" and Farm.construction.awaiting_materials():
  _locate("foundation_delivery")
  return
 Farm.construction.start(selected)
 refresh()

func _locate(id: String) -> void:
 hud.get_parent().locate_homestead_site(id)

func _switch_slot() -> void:
 slot_button.disabled=true
 Farm.switch_homestead_slot()
 slot_button.disabled=false

func refresh() -> void:
 if not panel.visible:return
 if packing_view.visible:
  _refresh_packing()
  return
 var rules=Farm.construction
 var installed: int=rules.level(selected)
 var job: Dictionary=rules.active_job()
 var working: bool=job.get("id","")==selected
 var waiting: bool=working and rules.awaiting_materials()
 var planned: Dictionary=rules.next_stage(selected)
 receipt.text="持有    %d 金币     ·     木料 %d     ·     石料 %d"%[Farm.coins,rules.stock("wood"),rules.stock("stone")]
 for id in Rules.MATERIALS:
  var source: String=rules.best_source(id)
  var remaining: float=rules.ready_in(source)
  supply_buttons[id].text=Rules.MATERIALS[id]["name"]+(" · %d 秒"%ceili(remaining) if remaining>0. else " · 去采集")
 for id in Rules.ORDER:
  var tier: int=rules.level(id)
  var row: Button=rows[id]
  var job_label: String="等建材" if rules.awaiting_materials() else "施工中"
  row.text="%s    %s"%[rules.site_name(id),job_label if job.get("id","")==id else ("待建" if tier==0 else "Lv.%d"%tier)]
  row.set_pressed_no_signal(id==selected)
 slot_button.visible=not Farm.single_debug_slot
 if route.visible:
  route.refresh(selected)
  advice.text="这里只估算未付工程。图纸需另取，查看不会扣款或开工。" if _notice_timer.is_stopped() else _notice_text
  slot_button.text="返回原农场" if Farm.homestead_slot() else "切换到开荒档"
  return
 title.text=rules.site_name(selected)+"  /  "+rules.stage_name(selected,installed)
 var descriptions: Array=Rules.SITES[selected]["stages"]
 var preview_tier:=mini(rules.max_level(selected),installed+1)
 current_benefit.visible=installed>0 and installed<preview_tier
 if current_benefit.visible:current_benefit.text="当前 · "+String(descriptions[installed-1]["perk"])
 benefit.text=("下一级 · " if installed<preview_tier else "当前 · ")+String(descriptions[preview_tier-1]["perk"])
 if selected=="fields":
  var tiers=preload("res://scripts/field_tier_info.gd")
  current_benefit.visible=true
  current_benefit.text="当前 · "+tiers.opening_caption(installed)
  benefit.text=("下一级 · "+tiers.opening_change(installed) if installed<preview_tier else "已满级 · "+tiers.opening_caption(installed))+"\n全场 %d/36 畦 · 额外田区可分别开垦，每区 +6 畦。"%tiers.total_beds(Farm)
 for i in phase_nodes.size():
  var label:=phase_nodes[i]
  label.text=("%s\n%s")%["待建" if i==0 else "Lv.%d"%i,rules.stage_name(selected,i)]
  label.add_theme_color_override("font_color",Paper.PAGE if i==installed else MUTED)
  label.add_theme_stylebox_override("normal",phase_styles[1 if i==installed else (2 if working and i==preview_tier else 0)])
 var budget: Dictionary={"coins":Farm.coins,"wood":rules.stock("wood"),"stone":rules.stock("stone")}
 _costs.visible=not planned.is_empty() and not working
 for key in cost_nodes:
  var amount: int=planned.get(key,0)
  var unit: String="金币" if key=="coins" else Rules.MATERIALS[key]["name"]
  var label: Label=cost_nodes[key]
  label.text="%s  %d"%[unit,amount]
  label.add_theme_color_override("font_color",RUST if int(budget[key])<amount else INK)
 construction_bar.visible=working and not waiting
 construction_note.visible=working and not waiting
 construction_bar.value=rules.progress() if working else 0.
 construction_note.text="地基 → 框架 → 屋顶 → 完工" if selected!="fields" else "放样 → 整地 → 铺水渠 → 开放耕种"
 if waiting:status.text="已备好材料。走到农舍托盘按 E，或在观景中点托盘。"
 elif working:
  status.text="%s后完工%s"%["%d 秒"%ceili(job["remaining"]) if job["remaining"]>0. else "保存", " · 已暂停" if Farm.paused else ""]
 else:
  var blocked: String=rules.get_block_reason(selected)
  status.text=blocked if not blocked.is_empty() else "施工约 %d 秒。"%ceili(rules.work_time(planned["seconds"]))
 var first_house: bool=selected=="house" and installed==0 and not rules.data()["established"]
 start_button.text="去交建材" if waiting else ("施工中" if working else ("已完工" if planned.is_empty() else ("准备建材" if first_house else ("开工建造" if installed==0 else "安排升级"))))
 start_button.disabled=not waiting and not rules.get_block_reason(selected).is_empty()
 var service_id: String=SERVICE_POINTS.get(selected,"")
 service_button.visible=not service_id.is_empty() and not hud.get_parent().world.homestead.interaction(service_id).is_empty()
 advice.text=rules.advice() if _notice_timer.is_stopped() else _notice_text
 slot_button.text="返回原农场" if Farm.homestead_slot() else "切换到开荒档"
 _guide_panel.visible=not waiting
 _refresh_guide()

func _refresh_guide() -> void:
 var rules=Farm.construction
 var work=rules.operations
 guide_button.disabled=Farm.paused
 if rules.awaiting_materials():
  _guide_card("01  搭一间小屋","木料和石料已经配齐。到托盘交付后会开始打地基。","定位托盘","foundation_delivery")
 elif work.starter_open():
  var carrots: int=Farm.inventory.get("carrot",0)
  if carrots>0:_guide_card("01  邻居的菜篮","交一份胡萝卜，换 30 金币、6 木料和 4 石料。","交胡萝卜","claim")
  else:_guide_card("01  邻居的菜篮","去菜田收胡萝卜，留一份给来送建材的邻居。","去菜田","fields")
 elif not rules.built("house"):
  _guide_card("01  搭一间小屋","先建农舍，鸡舍、厨房与仓库就能开工。","选农舍","site:house")
 elif not rules.built("coop") or not rules.built("kitchen"):
  var next: String="coop" if not rules.built("coop") else "kitchen"
  _guide_card("想做料理？","鸡蛋可直接卖；想做料理，再把番茄和蛋留给厨房。","选"+rules.site_name(next),"site:"+next)
 elif not rules.built("warehouse"):
  _guide_card("建仓扩经营","建好仓库就能分箱预留货物，并购买自己的皮卡。","选仓库","site:warehouse")
 elif not Farm.pickup.owned():
  _guide_card("04  买一辆皮卡","用经营收入购车。要多装货可以加车斗，要早返程可以先改动力。","去车库","garage")
 else:
  _guide_card("04  用下一笔收入扩建","做菜可先建仓库分箱，种植可先扩六畦田。复兴订单会送来水渠和风车图纸。","看溪谷复兴","valley")

func _guide_card(heading: String,copy: String,caption: String,action: String) -> void:
 guide_title.text=heading
 guide_copy.text=copy
 guide_button.text=caption
 guide_action=action

func _guide() -> void:
 match guide_action:
  "claim":Farm.construction.operations.claim_starter()
  "garage":hud.garage.open()
  "valley":hud.journal_ui.open_campaign()
  _:
   if guide_action.begins_with("site:"):_select(guide_action.trim_prefix("site:"))
   else:_locate(guide_action)

func _build_packing() -> void:
 packing_view=VBoxContainer.new()
 packing_view.name="PackingLedger"
 packing_view.add_theme_constant_override("separation",17)
 panel.add_child(packing_view)
 var header:=HBoxContainer.new()
 header.add_theme_constant_override("separation",10)
 packing_view.add_child(header)
 var title_text: Label=hud.text(header,"仓库装货台",29,INK)
 title_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 packing_summary=hud.text(header,"",18,INK)
 Paper.button(hud.button(header,"返回工地",func():open("warehouse"),"",Vector2(132,44))).name="PackingBack"
 var close:=Paper.button(hud.button(header,"",hud.close_modals,"close",Vector2(46,44)))
 close.tooltip_text="关闭装货台"
 _packing_bar=Paper.meter()
 packing_view.add_child(_packing_bar)
 var layout:=HBoxContainer.new()
 layout.size_flags_vertical=Control.SIZE_EXPAND_FILL
 layout.add_theme_constant_override("separation",16)
 packing_view.add_child(layout)
 var scroll:=ScrollContainer.new()
 scroll.custom_minimum_size.x=435
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.follow_focus=true
 Paper.group(layout,Paper.LINEN,8,8).add_child(scroll)
 packing_goods=VBoxContainer.new()
 packing_goods.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 packing_goods.add_theme_constant_override("separation",6)
 scroll.add_child(packing_goods)
 var card:=Paper.group(layout,Paper.PAGE,24,24)
 card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var stack:=VBoxContainer.new()
 stack.add_theme_constant_override("separation",16)
 card.add_child(stack)
 var highlight:=HBoxContainer.new()
 highlight.add_theme_constant_override("separation",16)
 stack.add_child(highlight)
 _packing_icon=hud.icon(highlight,"basket",88)
 var selection:=VBoxContainer.new()
 selection.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 selection.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 selection.add_theme_constant_override("separation",7)
 highlight.add_child(selection)
 packing_title=hud.text(selection,"",26,INK)
 packing_quantities=hud.text(selection,"",18,INK)
 packing_quantities.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var instructions: Label=hud.text(stack,"分箱时优先保留高星与稀有货物。预留的货物不会随皮卡散卖，取回后才能交单、投料或出售。",18,MUTED)
 instructions.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 instructions.size_flags_vertical=Control.SIZE_EXPAND_FILL
 instructions.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var actions:=HBoxContainer.new()
 actions.add_theme_constant_override("separation",12)
 stack.add_child(actions)
 pack_one=Paper.button(hud.button(actions,"预留 1 份",_pack.bind(1),"",Vector2(0,48)),true)
 pack_one.name="ReserveOne"
 pack_one.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 pack_five=Paper.button(hud.button(actions,"最多预留 5 份",_pack.bind(5),"",Vector2(0,48)),true)
 pack_five.name="ReserveFive"
 pack_five.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 unpack=Paper.button(hud.button(stack,"取回本类全部货物",func():_pack(-Farm.construction.operations.kept(packing_key)),"",Vector2(0,46)))
 unpack.name="ReleaseReserved"
 _packing_hint=hud.text(packing_view,"",17,MUTED)
 _packing_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 packing_view.hide()

func open_packing() -> void:
 if Farm.construction.operations.capacity()==0:return
 hud.close_modals()
 hud.toast.hide()
 _notice_timer.stop()
 build_view.hide()
 packing_view.show()
 panel.show()
 hud._modal_backdrop.show()
 hud.present_panel(panel)
 packing_stamp=""
 _refresh_packing()
 hud.call_deferred("_fit_layout")

func _pack(amount: int) -> void:
 Farm.construction.operations.store_goods(packing_key,amount)
 _refresh_packing()

func _refresh_packing() -> void:
 var work=Farm.construction.operations
 var total: int=work.kept_total()
 var capacity: int=work.capacity()
 var stock: Dictionary={}
 for key in Farm.PRODUCTS:
  var current: int=Farm.inventory.get(key,0)
  var reserved: int=work.kept(key)
  if current>0 or reserved>0:stock[key]=[current,reserved]
 if not stock.has(packing_key):packing_key="" if stock.is_empty() else stock.keys()[0]
 packing_summary.text="已预留 %d / %d 份  ·  %s"%[total,capacity,"装卸货架" if capacity>8 else "预留木箱"]
 _packing_bar.max_value=capacity
 _packing_bar.value=total
 var stamp:=str(stock)
 if stamp!=packing_stamp:
  packing_stamp=stamp
  for child in packing_goods.get_children():
   packing_goods.remove_child(child)
   child.queue_free()
  if stock.is_empty():hud.text(packing_goods,"有了收成，就能在这里分箱。",18,MUTED)
  for key in stock:
   var row:=Paper.button(hud.button(packing_goods,"%s     现货 %d  ·  预留 %d"%[Farm.PRODUCTS[key]["name"],stock[key][0],stock[key][1]],_choose_goods.bind(key),key,Vector2(0,51)))
   row.name="PackingGood_"+key
   row.alignment=HORIZONTAL_ALIGNMENT_LEFT
   row.toggle_mode=true
 for row in packing_goods.get_children():
  if row is Button:row.set_pressed_no_signal(row.name=="PackingGood_"+packing_key)
 var cached: Array=stock.get(packing_key,[0,0])
 packing_title.text=Farm.PRODUCTS[packing_key]["name"] if not packing_key.is_empty() else "等待入库"
 _packing_icon.texture=hud.Cartoon.texture("basket" if packing_key.is_empty() else packing_key)
 packing_quantities.text="现货 %d 份   ·   已预留 %d 份"%[cached[0],cached[1]]
 pack_one.disabled=Farm.paused or cached[0]==0 or total>=capacity
 pack_five.disabled=pack_one.disabled
 unpack.disabled=Farm.paused or cached[1]==0
 if not _notice_timer.is_stopped():_packing_hint.text=_notice_text
 elif Farm.paused:_packing_hint.text="恢复农场时间后可以分箱和取回。"
 elif total>=capacity:_packing_hint.text="预留箱已满。先取回部分货物，再存入新收成。"
 else:_packing_hint.text="剩余 %d 个预留位置。选择左侧货物，可按库存与空位分箱。"%(capacity-total)

func _choose_goods(key: String) -> void:
 packing_key=key
 _refresh_packing()
