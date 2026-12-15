extends VBoxContainer

const Moon=preload("res://scripts/moon_story.gd")
enum Line { MOON, VALLEY }
enum Status { DONE, ACTIVE, LOCKED, TODAY_DONE }
const LINE_TITLES:=["月亮饿了","溪谷复兴"]
const STATUS_TEXT:=["已完成","进行中","未解锁","今日已完成"]
const STATUS_COLOR:=[Color("466947"),Color("825c36"),Color("666d5b"),Color("466947")]
const NOTE:=Color("606c5c")

var hud: CanvasLayer
var _line: int=Line.MOON
var _selection:=-1
var _line_tabs: Array[Button]=[]
var _summary: Label
var _chapters: VBoxContainer
var _detail_scroll: ScrollContainer
var _detail: VBoxContainer
var _notice: Label
var _notice_timer: Timer
var _visible_page:=Vector2i(-1,-1)
var _revision:=""

func build(host: CanvasLayer) -> void:
 hud=host
 name="StoryJournal"
 size_flags_vertical=Control.SIZE_EXPAND_FILL
 add_theme_constant_override("separation",11)
 var heading:=HBoxContainer.new()
 heading.add_theme_constant_override("separation",9)
 add_child(heading)
 for index in LINE_TITLES.size():
  var button: Button=hud.button(heading,LINE_TITLES[index],show_line.bind(index),"",Vector2(150,41))
  button.name="StoryLine_%d"%index
  button.toggle_mode=true
  button.focus_mode=Control.FOCUS_ALL
  _line_tabs.append(button)
 _summary=hud.text(heading,"",15,NOTE)
 _summary.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 _summary.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _summary.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var spread:=HBoxContainer.new()
 spread.add_theme_constant_override("separation",14)
 spread.size_flags_vertical=Control.SIZE_EXPAND_FILL
 add_child(spread)
 var sidebar: PanelContainer=hud.panel(spread,Vector2(248,0))
 var paper: StyleBoxFlat=hud.style(Color("f2efe0"),14)
 paper.shadow_size=0
 paper.content_margin_left=9;paper.content_margin_right=9
 paper.content_margin_top=9;paper.content_margin_bottom=9
 sidebar.add_theme_stylebox_override("panel",paper)
 var chapter_scroll:=ScrollContainer.new()
 chapter_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 chapter_scroll.follow_focus=true
 sidebar.add_child(chapter_scroll)
 _chapters=VBoxContainer.new()
 _chapters.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _chapters.add_theme_constant_override("separation",7)
 chapter_scroll.add_child(_chapters)
 _detail_scroll=ScrollContainer.new()
 _detail_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 _detail_scroll.follow_focus=true
 _detail_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 spread.add_child(_detail_scroll)
 _detail=VBoxContainer.new()
 _detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _detail.add_theme_constant_override("separation",10)
 _detail_scroll.add_child(_detail)
 _notice=_text(self,"",14,NOTE)
 _notice.name="StoryRecordNotice"
 _notice.hide()
 _notice_timer=Timer.new()
 _notice_timer.one_shot=true
 _notice_timer.wait_time=4.0
 _notice_timer.timeout.connect(_notice.hide)
 add_child(_notice_timer)
 visibility_changed.connect(func():
  if not is_visible_in_tree():_notice.hide())

func notice(value: String) -> void:
 _notice.text=value
 _notice.show()
 _notice_timer.start()

func show_line(line: int,chapter: int=-1) -> void:
 _line=line
 _selection=chapter
 _visible_page=Vector2i(-1,-1)
 refresh(true)

func refresh(force: bool=false) -> void:
 if not is_visible_in_tree():return
 var titles:=_titles()
 var current: int=Farm.moon_story.chapter(Farm)-1 if _line==Line.MOON else Farm.campaign.chapter()
 var index:=current if _selection<0 else clampi(_selection,0,titles.size()-1)
 var story_state: Dictionary=Farm.progress_data[Moon.SAVE_KEY] if _line==Line.MOON else Farm.campaign.state()
 var lots: Dictionary=Farm.inventory_lots if _line==Line.VALLEY else {}
 var revision:=JSON.stringify([_line,index,story_state,Farm.day,Farm.paused,Farm.delivery.get("moon_order_id",""),Farm.inventory,lots])
 if not force and revision==_revision:return
 _revision=revision
 for i in _line_tabs.size():_line_tabs[i].set_pressed_no_signal(i==_line)
 _summary.text="已完成 %d / %d 章"%[current,titles.size()-1]
 _render_chapters(titles,current,index)
 var page:=Vector2i(_line,index)
 var scroll:=_detail_scroll.scroll_vertical if page==_visible_page else 0
 _visible_page=page
 _clear(_detail)
 var status:=_status(index,current,titles.size()-1)
 var headline:=_text(_detail,"%s · %s"%[_chapter_label(index,titles.size()-1),titles[index]],24)
 headline.name="StoryRecordTitle"
 var state:=_text(_detail,STATUS_TEXT[status],15,STATUS_COLOR[status])
 state.name="StoryRecordStatus"
 if index>0 and (_line!=Line.VALLEY or index!=titles.size()-1 or status==Status.LOCKED):_text(_detail,"完成「%s」后解锁。"%titles[index-1],14,NOTE)
 if _line==Line.MOON:_moon(index,status)
 elif index<titles.size()-1:_valley(index,status)
 else:_festival(status)
 _detail_scroll.set_deferred("scroll_vertical",scroll)

func _titles() -> Array:
 if _line==Line.MOON:return Moon.CHAPTER_TITLES
 var titles: Array=Farm.campaign.CHAPTERS.map(func(chapter):return chapter.title)
 titles.append("溪谷丰收祭")
 return titles

func _chapter_label(index: int,last: int) -> String:
 if index==last:return "尾声" if _line==Line.MOON else "每日活动"
 return "第 %d 章"%[index+1]

func _status(index: int,current: int,last: int) -> int:
 if index<current:return Status.DONE
 if index>current:return Status.LOCKED
 if index==last:
  var paid: bool=Farm.moon_story.paid_today(Farm) if _line==Line.MOON else int(Farm.campaign.state().festival_day)==Farm.day
  if paid:return Status.TODAY_DONE
 return Status.ACTIVE

func _render_chapters(titles: Array,current: int,selected: int) -> void:
 var focus:=get_viewport().gui_get_focus_owner()
 var keep_focus:=focus!=null and _chapters.is_ancestor_of(focus)
 _clear(_chapters)
 for index in titles.size():
  var status:=_status(index,current,titles.size()-1)
  var caption:="%s\n%s · %s"%[titles[index],_chapter_label(index,titles.size()-1),STATUS_TEXT[status]]
  var button: Button=hud.button(_chapters,caption,_select_chapter.bind(index),"",Vector2(0,58))
  button.name="StoryChapter_%d"%index
  button.alignment=HORIZONTAL_ALIGNMENT_LEFT
  button.focus_mode=Control.FOCUS_ALL
  button.toggle_mode=true
  button.set_pressed_no_signal(index==selected)
  var fill:=Color("edf0df") if status in [Status.DONE,Status.TODAY_DONE] else Color("f8f1dc") if status==Status.ACTIVE else Color("f8f5e9")
  var normal: StyleBoxFlat=hud.style(fill,9)
  var pressed: StyleBoxFlat=hud.style(Color("dce8ce"),9,Color("adc093"))
  normal.shadow_size=0;pressed.shadow_size=0
  normal.content_margin_top=7;normal.content_margin_bottom=7
  pressed.content_margin_top=7;pressed.content_margin_bottom=7
  button.add_theme_stylebox_override("normal",normal)
  button.add_theme_stylebox_override("pressed",pressed)
  button.add_theme_color_override("font_color",STATUS_COLOR[status])
  if index==selected and keep_focus:button.grab_focus()

func _select_chapter(index: int) -> void:
 _selection=index
 refresh(true)

func _moon(index: int,status: int) -> void:
 var record: Dictionary=Farm.moon_story.journal_entry(Farm,index)
 var conditions:=_card("任务条件")
 for step in record.steps:
  _text(conditions,("●  " if step[1] else "○  ")+str(step[0]),16,STATUS_COLOR[Status.DONE] if step[1] else hud.INK)
 var note: String=record.get("note","")
 if not note.is_empty():_text(conditions,note,14,NOTE)
 if status==Status.ACTIVE and Farm.delivery.get("moon_order_id","") in [Moon.DELIVERY_ID,Moon.DAILY_ID]:
  _text(conditions,"晚饭正在运送，抵达后结算。",15,STATUS_COLOR[Status.DONE])
 _reward(record.reward)
 if status in [Status.ACTIVE,Status.TODAY_DONE]:
  var mailbox: Button=hud.button(_detail,"前往月亮信箱",func():hud.town_ui.open("moon"),"",Vector2(180,42))
  mailbox.name="StoryOpenMoonMailbox"
  mailbox.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN

func _valley(index: int,status: int) -> void:
 var campaign=Farm.campaign
 var chapter: Dictionary=campaign.CHAPTERS[index]
 _text(_detail,chapter.story,16)
 var conditions:=_card("交付条件 · 任选一项")
 for route in chapter.choices.size():
  var cargo: Dictionary=chapter.choices[route]
  var row:=HBoxContainer.new()
  row.add_theme_constant_override("separation",12)
  conditions.add_child(row)
  var items:=PackedStringArray()
  for key in cargo:
   var stars: int=campaign.minimum(key,index)
   var item: String=Farm.PRODUCTS[key].name
   if stars>1:item+="（%d 星及以上）"%stars
   if status==Status.ACTIVE:
    item+="  %d / %d"%[Farm.lots.eligible(key,stars),cargo[key]]
   else:item+=" ×%d"%cargo[key]
   items.append(item)
  var label:=_text(row,"  ·  ".join(items),16)
  label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  label.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  if status==Status.ACTIVE:
   var deliver: Button=hud.button(row,"交付这一篮",campaign.finish.bind(index,route),"basket",Vector2(142,40))
   deliver.name="CampaignDeliver_%d"%route
   deliver.disabled=not campaign.can_finish(index,route)
 if status==Status.ACTIVE and Farm.paused:_text(conditions,"继续游戏后即可交付。",14,NOTE)
 _reward("%d 金币 · %d 经验\n%s"%[chapter.coins,chapter.xp,chapter.perk])

func _festival(status: int) -> void:
 var campaign=Farm.campaign
 if status==Status.LOCKED:
  var conditions:=_card("参赛条件")
  _text(conditions,"完成溪谷复兴后，每个游戏日可交一份正式料理。",16)
  _festival_rules(campaign)
  return
 var board:=_card("丰收祭 · 第 %d 日"%Farm.day,Color("f2e8d4"))
 var favorite: String=campaign.favorite()
 _text(board,"今日主题 · "+Farm.PRODUCTS[favorite].name,23,Color("6b4a2c")).name="FestivalTheme"
 _text(board,"每天可交 1 份 · 每星 %d 分 · 主题 +%d · 特制 +%d"%[
  campaign.STAR_SCORE,campaign.THEME_BONUS,campaign.SPECIAL_BONUS],15,NOTE)
 var scores: Array=campaign.rival_scores()
 var rows:=HFlowContainer.new()
 rows.add_theme_constant_override("h_separation",8)
 rows.add_theme_constant_override("v_separation",5)
 board.add_child(rows)
 for i in range(scores.size()-1,-1,-1):
  var cell:=_festival_chip(rows,"%s  %d 分"%[campaign.RIVALS[i],scores[i]],Color("fff9ea"))
  cell.name="FestivalRival%d"%i
 _text(board,"夺冠至少 %d 分 · 同分时邻居领先"%[int(scores.max())+1],14,NOTE).name="FestivalLeadScore"
 var last: Dictionary=campaign.state().get("last",{})
 if not last.is_empty():
  var caption: String="今日成绩" if int(last.get("day",-1))==Farm.day else "上次参赛 · 第 %d 天"%int(last.get("day",0))
  var receipt:=_card(caption,Color("e9eedc"))
  _text(receipt,"第 %d 名  ·  %d 分  ·  +%d 金币"%[last.rank,last.score,last.coins],21,STATUS_COLOR[Status.DONE]).name="FestivalReceipt"
  if last.has("xp"):_text(receipt,"+%d 经验%s"%[last.xp," · 含首冠奖励" if int(last.get("first_crown",0))>0 else ""],15,NOTE)
 if status!=Status.TODAY_DONE:
  var proposals:=_card("从仓库选一道菜")
  var dishes: Array[Dictionary]=[]
  for key in Farm.kitchen.RECIPES:
   var offer: Dictionary=campaign.preview(key)
   if not offer.is_empty():dishes.append(offer)
  dishes.sort_custom(func(x: Dictionary,y: Dictionary)->bool:return int(x.score)>int(y.score))
  for offer in dishes:_festival_entry(proposals,offer,campaign.can_enter())
  if dishes.is_empty():_text(proposals,"仓库里暂时没有可参赛的料理。可先在厨房做一道，回来看它能拿多少分。",15,NOTE)
  elif Farm.paused:_text(proposals,"继续游戏后即可提交料理。",15,NOTE)
 _festival_rules(campaign)

func _festival_rules(campaign: RefCounted) -> void:
 _reward("第 1 至第 4 名依次获得 %s 金币与 %s 经验。首次夺冠额外获得 %d 金币。"%[
  _rank_values(campaign.FESTIVAL_COINS),_rank_values(campaign.FESTIVAL_XP),campaign.FIRST_GOLD_BONUS])

func _festival_chip(parent: Container,value: String,color: Color) -> PanelContainer:
 var plate: PanelContainer=hud.panel(parent)
 var style: StyleBoxFlat=hud.style(color,10)
 style.shadow_size=0
 style.content_margin_left=10;style.content_margin_right=10
 style.content_margin_top=5;style.content_margin_bottom=5
 plate.add_theme_stylebox_override("panel",style)
 var copy:=_text(plate,value,14,Color("584f38"))
 copy.autowrap_mode=TextServer.AUTOWRAP_OFF
 return plate

func _festival_entry(parent: VBoxContainer,offer: Dictionary,ready: bool) -> void:
 var key: String=offer.key
 var card: PanelContainer=hud.panel(parent)
 var style: StyleBoxFlat=hud.style(Color("e8eddc") if int(offer.rank)==1 else Color("fffbf1"),10)
 style.shadow_size=0
 card.add_theme_stylebox_override("panel",style)
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",8)
 card.add_child(row)
 hud.icon(row,key,32)
 var details:=VBoxContainer.new()
 details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 row.add_child(details)
 _text(details,"%s · %d 星"%[Farm.PRODUCTS[key].name,offer.stars],16)
 var reasons:="星级 %d"%offer.star_points
 if int(offer.theme_points)>0:reasons+=" + 主题 %d"%offer.theme_points
 if int(offer.special_points)>0:reasons+=" + 特制 %d"%offer.special_points
 _text(details,"%d 分 ＝ %s"%[offer.score,reasons],14,NOTE)
 _text(details,"预计第 %d 名 · %d 金币%s"%[offer.rank,offer.coins,"（含首冠）" if int(offer.first_crown)>0 else ""],15,STATUS_COLOR[Status.DONE])
 var submit: Button=hud.button(row,"交 1 份",Farm.campaign.enter.bind(key),"basket",Vector2(104,38))
 submit.name="FestivalSubmit_"+key
 submit.disabled=not ready
 submit.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 submit.tooltip_text="交出仓库中预览对应的一份料理。成功后今天不能再参赛。"

func _rank_values(values: Array) -> String:
 var amounts:=PackedStringArray()
 for amount in values:amounts.append(str(amount))
 return " / ".join(amounts)

func _reward(value: String) -> void:
 var reward:=_card("奖励与解锁",Color("edf0df"))
 _text(reward,value,16,STATUS_COLOR[Status.DONE]).name="StoryRecordReward"

func _card(title: String,fill: Color=Color("f6f2e6")) -> VBoxContainer:
 var surface: PanelContainer=hud.panel(_detail)
 var paper: StyleBoxFlat=hud.style(fill,12)
 paper.shadow_size=0
 surface.add_theme_stylebox_override("panel",paper)
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",8)
 surface.add_child(body)
 _text(body,title,17)
 return body

func _text(parent: Control,value: String,font_size: int,color: Color=Color("40584b")) -> Label:
 var label: Label=hud.text(parent,value,font_size,color)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 return label

func _clear(box: Container) -> void:
 for child in box.get_children():
  box.remove_child(child)
  child.queue_free()
