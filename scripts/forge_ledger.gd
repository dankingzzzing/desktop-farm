extends ColorRect

const Guild := preload("res://scripts/forge_guild.gd")
const Craft := preload("res://scripts/craft_icons.gd")
const ArmoryUi := preload("res://scripts/forge_armory_ui.gd")
const LIGHT := Color("f4e7cc")
const SOFT := Color("bacdbe")
const GOLD := Color("efc984")
const SECTIONS := ["guild", "catalog", "inventory"]

var station: CanvasLayer
var body: VBoxContainer
var scroll: ScrollContainer
var tab := "guild"
var tabs: HBoxContainer
var exam_open := false
var heading: Label
var frame: PanelContainer
var armory := ArmoryUi.new()
var delivery_filter := false
var visible_day := -1
var exam_timer: Label

func setup(owner: CanvasLayer) -> void:
 station=owner
 name="ForgeGuildLedger"
 color=Color("182b25b7")
 size=Vector2(1440,810)
 mouse_filter=Control.MOUSE_FILTER_STOP
 frame=PanelContainer.new()
 frame.position=Vector2(68,48)
 frame.size=Vector2(1304,714)
 var card:=StyleBoxFlat.new()
 card.bg_color=Color("263b32")
 card.border_color=Color("617661")
 card.set_border_width_all(1)
 card.set_corner_radius_all(15)
 card.content_margin_left=23
 card.content_margin_right=23
 card.content_margin_top=16
 card.content_margin_bottom=17
 frame.add_theme_stylebox_override("panel",card)
 add_child(frame)
 var layout:=VBoxContainer.new()
 layout.add_theme_constant_override("separation",10)
 frame.add_child(layout)
 var top:=HBoxContainer.new()
 layout.add_child(top)
 heading=station._line(top,"溪谷工匠公会",28,LIGHT) as Label
 heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 station._key(top,"关闭 · Esc","CloseForgeLedger",hide,Vector2(113,43))
 tabs=HBoxContainer.new()
 tabs.add_theme_constant_override("separation",8)
 layout.add_child(tabs)
 for entry in [["委托与考证","ForgeGuildTab","guild"],["武器图鉴","ForgeCatalogTab","catalog"],["武器库","ForgeInventoryTab","inventory"]]:
  var button:=station._key(tabs,entry[0],entry[1],_switch.bind(entry[2]),Vector2(0,43)) as Button
  button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll=ScrollContainer.new()
 scroll.custom_minimum_size.y=480
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 layout.add_child(scroll)
 body=VBoxContainer.new()
 body.add_theme_constant_override("separation",9)
 body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll.add_child(body)
 visibility_changed.connect(_release_armory_preview)
 hide()

func _release_armory_preview() -> void:
 if visible:return
 armory.release()
 for child in body.get_children():
  body.remove_child(child)
  child.queue_free()
 exam_timer=null

func _process(_delta:float) -> void:
 if not visible:return
 if visible_day!=int(Farm.day):
  refresh()
 elif exam_open and is_instance_valid(exam_timer):
  var seconds:=ceili(Farm.smithy.guild.exam_left(Farm))
  exam_timer.text="剩余 %d:%02d"%[floori(seconds/60.0),seconds%60]

func open(section:String="guild") -> void:
 show()
 _switch(section)

func _switch(section:String,filtered:bool=false) -> void:
 tab=section if section in SECTIONS else "guild"
 delivery_filter=filtered and tab=="inventory"
 scroll.scroll_vertical=0
 refresh()

func refresh() -> void:
 if not visible:return
 armory.release()
 for child in body.get_children():
  body.remove_child(child)
  child.queue_free()
 var current:Dictionary=Farm.smithy.guild.active(Farm)
 exam_open=int(current.get("exam",-1))>=0
 exam_timer=null
 body.size_flags_vertical=Control.SIZE_EXPAND_FILL if tab=="guild" else Control.SIZE_SHRINK_BEGIN
 visible_day=int(Farm.day)
 if current.is_empty():delivery_filter=false
 heading.text="溪谷工匠公会"
 for i in SECTIONS.size():
  var button:=tabs.get_child(i) as Button
  button.disabled=tab==SECTIONS[i]
  button.add_theme_color_override("font_disabled_color",GOLD)
  var mark:=StyleBoxFlat.new()
  mark.bg_color=Color("354e40")
  mark.border_color=GOLD
  mark.border_width_bottom=2
  mark.set_corner_radius_all(7)
  button.add_theme_stylebox_override("disabled",mark)
 match tab:
  "guild":_guild()
  "catalog":armory.catalog(self)
  "inventory":armory.inventory(self)

func _line(copy:String,point_size:int=17,tint:Color=SOFT) -> Label:
 return station._line(body,copy,point_size,tint)

func _text(parent:Node,copy:String,points:int=17,tint:Color=LIGHT,wrap:bool=false) -> Label:
 var label:Label=station._line(parent,copy,points,tint)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
 label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 return label

func _panel(parent:Control,accent:Color,pad:int=14) -> PanelContainer:
 var panel:=PanelContainer.new()
 var skin:=StyleBoxFlat.new()
 skin.bg_color=Color("20362f")
 skin.set_corner_radius_all(9)
 skin.set_border_width_all(1)
 skin.border_color=accent
 skin.set_content_margin_all(pad)
 panel.add_theme_stylebox_override("panel",skin)
 panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 parent.add_child(panel)
 return panel

func _box(parent:Control,separation:int=6) -> VBoxContainer:
 var box:=VBoxContainer.new()
 box.add_theme_constant_override("separation",separation)
 box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 parent.add_child(box)
 return box

func _row(parent:Control,gap:int=10) -> HBoxContainer:
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",gap)
 parent.add_child(row)
 return row

func _guild() -> void:
 var guild:RefCounted=Farm.smithy.guild
 var data:Dictionary=guild.data(Farm)
 var rank:=int(data.rank)
 var active:Dictionary=guild.active(Farm)
 var band:=_row(body,12)
 Craft.picture(band,Craft.certificate(rank),42)
 var rank_name:=_text(band,Guild.CREDENTIALS[rank],23,GOLD)
 rank_name.name="ForgeGuildRank"
 var xp:=int(data.experience)
 var progress:="锻造经验 %d"%xp
 if rank<Guild.REQUIREMENTS.size():
  progress+="   /   下次考证需 %d"%Guild.REQUIREMENTS[rank]
 else:progress+="   ·   已获最高证书"
 _text(band,progress,17,SOFT).size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _text(band,"第 %d 天  ·  今日委托"%Farm.day,18,GOLD)
 var cards:=_row(body,13)
 cards.size_flags_vertical=Control.SIZE_EXPAND_FILL
 cards.name="ForgeOfferCards"
 var owned:Array=Farm.smithy.owned_weapons(Farm)
 var today_active:=false
 for offer:Dictionary in guild.offers(Farm):
  var taken:=not active.is_empty() and not str(active.get("offer_id","")).is_empty() and str(active.offer_id)==str(offer.get("offer_id",""))
  today_active=today_active or taken
  _offer_card(cards,offer,taken,not active.is_empty(),owned)
 if not active.is_empty():
  _active_strip(active,today_active,owned)
 _certificate(rank,xp,active)

func _offer_card(row:HBoxContainer,offer:Dictionary,taken:bool,busy:bool,owned:Array) -> void:
 var guild:RefCounted=Farm.smithy.guild
 var tint:Color={"ordinary":Color("adc9b1"),"series":Color("9bd2c5"),"form":Color("eac48a"),"rare":Color("d9b5ef")}.get(offer.get("type","ordinary"),SOFT)
 var panel:=_panel(row,tint.darkened(.28) if taken else Color("506959"))
 panel.name="ForgeCard_"+str(offer.client_id)
 var box:=_box(panel,5)
 var head:=_row(box)
 _text(head,guild.type_label(offer),17,tint).size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _text(head,"第 %d 天截止"%int(offer.due),15,SOFT)
 _text(box,guild.client_name(offer),22,LIGHT)
 var blurb:=_text(box,str(offer.get("blurb","")),16,SOFT,true)
 blurb.custom_minimum_size.y=29
 box.add_child(HSeparator.new())
 # One visual target: the exact form sits beside its requirement, not beside the customer.
 var hero:=_row(box,12)
 hero.name="OfferTarget"
 hero.size_flags_vertical=Control.SIZE_EXPAND_FILL
 var icon:=Craft.picture(hero,ArmoryUi.Forms.texture(guild.target_piece(Farm,offer)),120)
 icon.name="OfferWeaponIcon"
 var rule:=_text(hero,guild.rule_text(Farm,offer),20,LIGHT,true)
 rule.name="OfferRequirement"
 rule.add_theme_constant_override("line_spacing",4)
 rule.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 rule.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 box.add_child(HSeparator.new())

 var reward:Dictionary=guild.reward_preview(Farm,offer)
 var exact:=false
 if taken:
  for weapon:Dictionary in owned:
   if guild.eligible(Farm,weapon):
    reward=guild.reward_preview(Farm,offer,weapon)
    exact=true
    break
 var gold_text:="%d 金币%s   ·   %d 经验"%[int(reward.coins),"" if exact else "起",int(reward.experience)]
 var prize:=_text(box,gold_text,18,GOLD)
 prize.name="OfferReward"
 prize.tooltip_text="按首件可交武器预览；可在武器库更换。" if exact else "按目标武器的参考估价预览；选择武器后显示最终金币。"
 var done:=bool(offer.get("completed_today",false))
 var button:Button=station._key(box,"已完成" if done else ("进行中" if taken else ("已接其他委托" if busy else "接取委托")),"ForgeOffer_"+str(offer.client_id),_accept.bind(str(offer.offer_id)),Vector2(0,37))
 button.disabled=taken or busy or done

func _active_strip(active:Dictionary,already_on_card:bool,owned:Array) -> void:
 var guild:RefCounted=Farm.smithy.guild
 var is_exam:=int(active.get("exam",-1))>=0
 var row:=_row(_panel(body,Color("917c50"),10),12)
 var compatible:=0
 for weapon:Dictionary in owned:
  if guild.eligible(Farm,weapon):compatible+=1
 var info:=_box(row,1)
 var owner:=str(Guild.CREDENTIALS[int(active.exam)+1])+"考核" if is_exam else str(guild.client_name(active))
 _text(info,("考核进行中" if is_exam else "已接委托")+"  ·  "+owner,17,GOLD)
 var goal:="武器库已有 %d 把可交"%compatible if compatible else "武器库暂无达标成品"
 if not already_on_card:goal=guild.rule_text(Farm,active)+"  ·  "+goal
 _text(info,goal,16,SOFT,true)
 if is_exam:
  exam_timer=_text(row,"",16,GOLD)
 elif not already_on_card:_text(row,"第 %d 天截止"%int(active.due),15,SOFT)
 var act:=station._key(row,"交付考核" if is_exam else "交付武器","ForgeChooseDelivery",_switch.bind("inventory",true),Vector2(120,38)) as Button
 act.disabled=compatible==0
 station._key(row,"放弃考核" if is_exam else "放弃委托","CancelForgeContract",_cancel_contract,Vector2(106,38))

func _certificate(rank:int,xp:int,active:Dictionary) -> void:
 if rank>=Guild.EXAMS.size():return
 var test:Dictionary=Guild.EXAMS[rank]
 var row:=_row(_panel(body,Color("506959"),10),12)
 Craft.picture(row,Craft.certificate(rank+1),39)
 var info:=_box(row,1)
 _text(info,"下一张证书  ·  "+str(Guild.CREDENTIALS[rank+1]),17,GOLD)
 var mins:=ceili(int(test.seconds)/60.0)
 _text(info,"%s  ·  仅限报名后开锻或转铸的新作  ·  限时 %d 分钟"%[Farm.smithy.guild.rule_text(Farm,test),mins],16,SOFT,true)
 var busy:=not active.is_empty() or not Farm.smithy.draft(Farm).is_empty()
 var button:=station._key(row,"报名考证" if xp>=Guild.REQUIREMENTS[rank] else "还差 %d 经验"%(Guild.REQUIREMENTS[rank]-xp),"ForgeRegisterExam",_enroll,Vector2(140,38)) as Button
 button.disabled=busy or xp<Guild.REQUIREMENTS[rank]
 if busy:button.tooltip_text="先完成当前考核、委托或工位作品。"

func _accept(offer_id:String) -> void:
 if Farm.smithy.guild.accept(Farm,offer_id):station._notice("委托已接取。")
 refresh()

func _enroll() -> void:
 if Farm.smithy.guild.enroll(Farm):station._notice("已报名考核，请按要求制作新作品。")
 refresh()

func _cancel_contract() -> void:
 Farm.smithy.guild.cancel(Farm)
 refresh()
