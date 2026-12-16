extends ColorRect

const Guild := preload("res://scripts/forge_guild.gd")
const Rules := preload("res://scripts/forge_progress.gd")
const Craft := preload("res://scripts/craft_icons.gd")
const LIGHT := Color("f4e7cc")
const SOFT := Color("bacdbe")
const GOLD := Color("efc984")
const ICON_SIZE := 45
const Paper := preload("res://scripts/ui_motion.gd")
var purse: Label

var station: CanvasLayer
var body: VBoxContainer
var scroll: ScrollContainer
var tab := "guild"
var reserve := 105
var tabs: HBoxContainer
var exam_open:=false

func setup(owner: CanvasLayer) -> void:
 station=owner
 name="ForgeGuildLedger"
 color=Color("182b25b7")
 size=Vector2(1440,810)
 mouse_filter=Control.MOUSE_FILTER_STOP
 var frame:=PanelContainer.new()
 frame.size=Vector2(816,672)
 var card:=StyleBoxFlat.new()
 card.bg_color=Color("203331")
 card.border_color=Color("ad9468")
 card.shadow_color=Color("141e1980")
 card.shadow_size=13
 card.shadow_offset=Vector2(0,5)
 card.set_border_width_all(1)
 card.set_corner_radius_all(15)
 card.content_margin_left=23
 card.content_margin_right=23
 card.content_margin_top=16
 card.content_margin_bottom=17
 frame.add_theme_stylebox_override("panel",card)
 add_child(frame)
 frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
 var layout:=VBoxContainer.new()
 layout.add_theme_constant_override("separation",11)
 frame.add_child(layout)
 var top:=HBoxContainer.new()
 layout.add_child(top)
 top.add_theme_constant_override("separation",19)
 var title:=station._line(top,"溪谷工匠公会",28,LIGHT) as Label
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 purse=station._line(top,"",19,GOLD)
 purse.autowrap_mode=TextServer.AUTOWRAP_OFF
 purse.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 station._key(top,"关闭 · Esc","CloseForgeLedger",hide,Vector2(124,43))
 tabs=HBoxContainer.new()
 tabs.add_theme_constant_override("separation",8)
 layout.add_child(tabs)
 station._key(tabs,"委托与考证","ForgeGuildTab",_switch.bind("guild"),Vector2(151,43))
 station._key(tabs,"拍卖记录","ForgeAuctionTab",_switch.bind("auction"),Vector2(132,43))
 station._key(tabs,"成品结算","ForgeSaleTab",_switch.bind("sale"),Vector2(132,43))
 scroll=ScrollContainer.new()
 scroll.custom_minimum_size.y=480
 scroll.follow_focus=true
 scroll.mouse_force_pass_scroll_events=false
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 layout.add_child(scroll)
 body=VBoxContainer.new()
 body.add_theme_constant_override("separation",9)
 body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll.add_child(body)
 hide()

func open(section: String="guild") -> void:
 reserve=105
 Farm.smithy.guild.close_auctions(Farm)
 show()
 Paper.paper(self)
 _switch(section)

func _switch(section: String) -> void:
 tab=section
 scroll.scroll_vertical=0
 refresh()

func refresh() -> void:
 if not visible:return
 purse.text="%s 金币"%station._coins(Farm.coins)
 for child in body.get_children():
  body.remove_child(child)
  child.queue_free()
 var current: Dictionary=Farm.smithy.guild.active(Farm)
 exam_open=int(current.get("exam",-1))>=0
 var sections:=["guild","auction","sale"]
 for i in sections.size():
  var button:=tabs.get_child(i) as Button
  button.disabled=tab==sections[i]
  button.add_theme_color_override("font_disabled_color",GOLD)
  var mark:=StyleBoxFlat.new()
  mark.bg_color=Color("58452f")
  mark.border_color=GOLD
  mark.border_width_bottom=2
  mark.set_corner_radius_all(7)
  button.add_theme_stylebox_override("disabled",mark)
 match tab:
  "guild":_guild()
  "sale":_sale()
  "auction":_auctions()

func _line(copy: String,point_size: int=18,tint: Color=SOFT) -> Label:
 return station._line(body,copy,point_size,tint)

func _item_row(icon: Texture2D,copy: String,point_size: int=18,tint: Color=LIGHT) -> HBoxContainer:
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",10)
 row.custom_minimum_size.y=55
 body.add_child(row)
 Craft.picture(row,icon,ICON_SIZE)
 var label:=station._line(row,copy,point_size,tint) as Label
 label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 return row

func _weapon(piece: Dictionary) -> Texture2D:
 var family: String=piece.get("family","")
 return Craft.weapon(family) if Craft.WEAPONS.has(family) else Craft.kind(piece.get("kind",""))

func _rule(contract: Dictionary) -> String:
 var description: String="%s +%d 或更高 · %s 级及以上"%[Guild.TYPES[contract.kind],contract.hits,Rules.GRADES[contract.grade]]
 if int(contract.get("quenches",0))>0:description+=" · 至少一次有效淬火"
 return description

func _guild() -> void:
 var guild: RefCounted=Farm.smithy.guild
 var data: Dictionary=guild.data(Farm)
 var rank: int=data.rank
 var active: Dictionary=guild.active(Farm)
 _item_row(Craft.certificate(rank),"%s   ·   锻造经验 %d"%[Guild.CREDENTIALS[rank],data.experience],23,GOLD)
 if not active.is_empty():
  var exam: int=active.exam
  var title: String=("考核 · "+Guild.CREDENTIALS[exam+1]) if exam>=0 else ("委托 · "+String(Guild.CLIENTS[active.kind]))
  var icon:=Craft.certificate(exam+1) if exam>=0 else Craft.kind(active.kind)
  var deadline: String="限时 %d 秒 · 要求报名后新铸"%active["seconds"] if exam>=0 else "第 %d 天截止"%active.due
  _item_row(icon,"%s\n%s · %s"%[title,_rule(active),deadline])
  var forge: RefCounted=Farm.smithy
  var draft: Dictionary=forge.draft(Farm)
  if draft.is_empty():
   _line("工位还没有作品。选好样式后，可以在这里查达标项。",16)
  elif draft.id==Rules.STORY_BLANK:
   _line("当前是主线封印委托的作品，不用于公会交付。",16)
  else:
   var finished: bool=forge.finished(draft)
   if _contract_preview(active,forge.appraisal(draft),finished):
    station._key(body,"查看结算选项","ForgeContractPreviewToSale",_switch.bind("sale"),Vector2(178,39))
  station._key(body,"放弃当前委托","CancelForgeContract",_cancel_contract,Vector2(180,39))
 else:
  if int(data.contract.get("exam",-1))>=0:_line("本次考核已到期，砧上的作品仍可保留。",16,GOLD)
  _line("今日委托",20,LIGHT)
  for offer in guild.offers(Farm):
   var row:=_item_row(Craft.kind(offer.kind),"%s · %s\n交单加付 %d 金币和 %d 经验"%[Guild.CLIENTS[offer.kind],_rule(offer),offer.reward,mini(8,int(offer.experience))])
   station._key(row,"接单","ForgeOffer_"+str(offer.kind),_accept.bind(String(offer.kind)),Vector2(103,42))
 if rank<Guild.EXAMS.size():
  var test: Dictionary=Guild.EXAMS[rank]
  body.add_child(HSeparator.new())
  var exam_row:=_item_row(Craft.certificate(rank+1),"考取%s    %d / %d 经验\n%s\n报名即开始计时 · %d 秒"%[Guild.CREDENTIALS[rank+1],data.experience,Guild.REQUIREMENTS[rank],_rule(test),test.seconds],18)
  var enroll_button: Button=station._key(exam_row,"报名试铸","ForgeRegisterExam",_enroll,Vector2(145,43))
  enroll_button.disabled=not active.is_empty() or int(data.experience)<Guild.REQUIREMENTS[rank] or not Farm.smithy.draft(Farm).is_empty()
  if not active.is_empty():_line("完成或放弃当前委托后，才能报名考核。",16)
  elif not Farm.smithy.draft(Farm).is_empty():_line("考核要求新作，请先结算或回收当前作品。",16)
  elif enroll_button.disabled:_line("距离报名还差 %d 经验。"%(int(Guild.REQUIREMENTS[rank])-int(data.experience)),16)

func _accept(kind: String) -> void:
 if Farm.smithy.guild.accept(Farm,kind):
  station._notice("已接委托 · 在工位完成后选择交付。")
 refresh()

func _enroll() -> void:
 if Farm.smithy.guild.enroll(Farm):
  station._notice("已报名试铸 · 按考核要求打造并交付。")
 refresh()

func _cancel_contract() -> void:
 Farm.smithy.guild.cancel(Farm)
 refresh()

func _grade_text(value: int) -> String:
 return Rules.GRADES[clampi(value,0,Rules.GRADES.size()-1)]

func _contract_preview(active: Dictionary,piece: Dictionary,finished: bool) -> bool:
 var checks:=Guild.contract_checks(active,piece)
 if checks.is_empty():return false
 var pass_count:=0
 for check in checks:
  if check.ok:pass_count+=1
 var all_pass:=pass_count==checks.size()
 var summary: String
 if not finished:summary="工位预检 · 尚未收工"
 elif all_pass:summary="交付预检 · 本件已达标"
 else:summary="交付预检 · 未达标，仍可查看直售和挂牌"
 var heading:=_line("%s · %d/%d 项"%[summary,pass_count,checks.size()],17,GOLD if all_pass and finished else LIGHT)
 heading.name="ForgeContractChecklist"
 var track:=HBoxContainer.new()
 track.name="ForgeContractSeals"
 track.add_theme_constant_override("separation",5)
 body.add_child(track)
 for check in checks:
  var badge:=Panel.new()
  badge.custom_minimum_size.y=5.
  badge.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
  var seal:=StyleBoxFlat.new()
  seal.set_corner_radius_all(2)
  seal.bg_color=Color("91c8ac") if check.ok else Color("566b5c")
  badge.add_theme_stylebox_override("panel",seal)
  track.add_child(badge)
 var grid:=GridContainer.new()
 grid.columns=2
 grid.add_theme_constant_override("h_separation",15)
 grid.add_theme_constant_override("v_separation",4)
 body.add_child(grid)
 for check in checks:
  var copy: String
  match String(check.id):
   "kind":copy="造型：%s / %s"%[Guild.TYPES.get(check.have,"未选"),Guild.TYPES.get(check.need,"指定造型")]
   "level":copy="作品强化：+%d / +%d"%[int(check.have),int(check.need)]
   "grade":copy="工坊评级：%s / %s"%[_grade_text(int(check.have)),_grade_text(int(check.need))]
   "fresh":copy="来源：%s"%("报名后的新作" if check.ok else "不是报名后的新作")
   "exam_step":copy="考核记录：%d / %d"%[int(check.have),int(check.need)]
   _:continue
  var label:=station._line(grid,("%s · "%("通过" if check.ok else "待补"))+copy,15,SOFT if check.ok else GOLD) as Label
  label.name="ForgeContractCheck_"+String(check.id)
  label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 return finished and all_pass

func _sale() -> void:
 var forge: RefCounted=Farm.smithy
 var draft: Dictionary=forge.draft(Farm)
 if draft.is_empty() or draft.id==Rules.STORY_BLANK or not forge.finished(draft):
  _line("锻成一件武器后，在工位选择收工结算。",19,LIGHT)
  return
 var piece: Dictionary=forge.appraisal(draft)
 var quote: int=forge.guild.buyer_quote(Farm,piece)
 var fee: int=forge.guild.listing_fee(quote)
 var xp: int=forge.guild.experience_for(piece)
 var demand_percent:=roundi(float(forge.guild.demand(Farm,piece.kind))*100.)
 _item_row(_weapon(piece),"%s   ·   %s 级\n估价 %s · 今日采购 %d%% · 锻造经验 +%d"%[piece.name,Rules.GRADES[piece.grade],station._coins(piece.value),demand_percent,xp],20,GOLD)
 station._key(body,"直售 · %d 金币"%quote,"ForgeSellNow",station._close_work.bind("sell",105),Vector2(180,43))
 var active: Dictionary=forge.guild.active(Farm)
 if not active.is_empty():
  var examiner:="交付考核" if int(active.exam)>=0 else "交付委托"
  var icon:=Craft.certificate(int(active.exam)+1) if int(active.exam)>=0 else Craft.kind(active.kind)
  _item_row(icon,"%s要求 %s"%[examiner,_rule(active)])
  var ready:=_contract_preview(active,piece,true)
  var reward:=int(active.reward)
  var deliver: Button=station._key(body,"%s · %d 金币（含奖励 %d）"%[examiner,quote+reward,reward],"ForgeDeliverContract",station._close_work.bind("contract",105),Vector2(175,43))
  deliver.disabled=not ready
 elif int(forge.guild.data(Farm).contract.get("exam",-1))>=0:
  _line("考核已到期，仍可直售或挂牌。",16,GOLD)
 body.add_child(HSeparator.new())
 _line("次日拍卖 · 挂牌费 %d 金币 · 成交费 6%%"%fee,20,LIGHT)
 var price_row:=HBoxContainer.new()
 price_row.add_theme_constant_override("separation",9)
 body.add_child(price_row)
 var price_menu:=OptionButton.new()
 price_menu.name="ForgeAuctionReserve"
 price_menu.custom_minimum_size=Vector2(164,42)
 for value in [90,105,120]:
  price_menu.add_item("采购价的 %d%%"%value,value)
 price_menu.select(price_menu.get_item_index(reserve))
 price_row.add_child(price_menu)
 var reserve_text:=station._line(body,"",17,SOFT) as Label
 reserve_text.name="ForgeAuctionPreview"
 reserve_text.text=_reserve_note(quote,fee)
 price_menu.item_selected.connect(func(i: int):
  reserve=price_menu.get_item_id(i)
  reserve_text.text=_reserve_note(quote,fee)
 )
 var listing: Button=station._key(price_row,"按底价挂牌","ForgeListAuction",_list_auction,Vector2(185,42))
 var full: bool=forge.guild.data(Farm).lots.size()>=Guild.CAPACITY
 listing.disabled=full or Farm.coins<fee
 if full:_line("寄拍栏已满 · 请在拍卖记录中处理流拍作品。",16,GOLD)
 elif listing.disabled:_line("支付挂牌费还差 %d 金币。"%(fee-Farm.coins),16,GOLD)

func _reserve_note(quote: int,fee: int) -> String:
 var minimum:=Guild.reserve_bid(quote,reserve)
 var net:=Guild.payout(minimum)-fee
 return "底价 %d · 若按底价成交，扣两项费用后净得 %d 金币 · 可能流拍"%[minimum,net]

func _list_auction() -> void:
 station._close_work("auction",reserve)

func _auctions() -> void:
 var guild: RefCounted=Farm.smithy.guild
 var data: Dictionary=guild.data(Farm)
 _line("寄拍 %d / %d"%[data.lots.size(),Guild.CAPACITY],23,GOLD)
 for lot in data.lots:
  var status: String="第 %d 天结算 · 底价 %s 金币"%[lot.day,station._coins(lot.reserve)] if lot.status=="listed" else "流拍 · 原估价 %s 金币"%station._coins(lot.value)
  var row:=_item_row(_weapon(lot),"%s · %s\n%s"%[lot.name,Guild.TYPES[lot.kind],status])
  if lot.status=="unsold":station._key(row,"按估价出售","ForgeSellUnsold_%d"%lot.number,_clear_lot.bind(int(lot.number)),Vector2(148,44))
 if data.lots.is_empty():_line("从成品结算页选择挂牌，次日由溪谷买家出价。")
 if not data.history.is_empty():
  body.add_child(HSeparator.new())
  _line("最近到账",20,LIGHT)
  for sale in data.history:
   _item_row(_weapon(sale),"第 %d 天   %s   +%s 金币"%[sale.day,sale.name,station._coins(sale.net)])

func _clear_lot(number: int) -> void:
 Farm.smithy.guild.sell_unsold(Farm,number)
 refresh()
