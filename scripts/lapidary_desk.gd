extends CanvasLayer
## A side folio: choosing a lot or a face only previews it. Coins change only
## on the labeled purchase button; the actual stone stays on the world bench.
const Gem:=preload("res://scripts/lapidary_domain.gd")
const Paper:=preload("res://scripts/ledger_paper.gd")
var _metrics:Array[Control]=[]
var _skins:Array[Dictionary]=[]
var _root:Control
var _card:PanelContainer
var _body:VBoxContainer
var _station:Node3D
var _previous_hud:CanvasLayer
var _previous_hud_visible:=false
var _phase:Label
var _balance:Label
var _story:Label
var _album:Label
var _notice:Label
var _choices:HBoxContainer
var _faces:HBoxContainer
var _buy:Button
var _cut:Button
var _identify:Button
var _inspect:Button
var _meter:ProgressBar
# These are desk gestures, not save state. A partial stroke can never award a cut.
const STROKE_SECONDS:=.85
var _stroke:=-1.
var _captured_key:Key=KEY_NONE
var _certificate:=false
var _back:Button
var _lot:="dew"
var _face:="along"
var _previous_mouse:int=Input.MOUSE_MODE_VISIBLE
var _opened:=false

func _ready() -> void:
 layer=65
 _root=Control.new()
 _root.name="LapidaryInputShield"
 add_child(_root)
 _root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
 _root.mouse_filter=Control.MOUSE_FILTER_STOP
 _card=PanelContainer.new()
 _card.name="LapidaryFieldNotes"
 _root.add_child(_card)
 _card.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
 get_viewport().size_changed.connect(_resize)
 _card.add_theme_stylebox_override("panel",Paper.sheet(Paper.PAGE,18,16,18))
 var scroll:=ScrollContainer.new()
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.follow_focus=true
 _card.add_child(scroll)
 _body=VBoxContainer.new()
 _body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _body.add_theme_constant_override("separation",10)
 scroll.add_child(_body)
 _text(_body,"溪岸手作  /  标本室",15,Paper.MUTED)
 _text(_body,"原石切割工坊",27,Paper.INK)
 _balance=_text(_body,"",16,Paper.MUTED)
 _body.add_child(HSeparator.new())
 _phase=_text(_body,"",19,Paper.HERB)
 _story=_text(_body,"",17,Paper.INK)
 _story.name="SpecimenClue"
 _notice=_text(_body,"",17,Paper.RUST)
 _notice.name="DeskReceipt"
 _notice.hide()
 _choices=HBoxContainer.new()
 _body.add_child(_choices)
 for key:String in Gem.LOT_ORDER:
  _btn(_choices,"Lot"+key.capitalize(),Gem.LOTS[key].name,_choose_lot.bind(key))
 _faces=HBoxContainer.new()
 _body.add_child(_faces)
 for key:String in Gem.FACES:
  _btn(_faces,"Face"+key.capitalize(),"顺脉切" if key=="along" else "横脉切",_choose_face.bind(key))
 _buy=_btn(_body,"BuyStone","",_buy_lot,true)
 _cut=_btn(_body,"CutStone","",Callable(),true)
 _cut.button_down.connect(_begin_stroke)
 _cut.button_up.connect(_interrupt_stroke)
 _cut.focus_exited.connect(_interrupt_stroke)
 get_window().focus_exited.connect(_window_lost_focus)
 _meter=Paper.meter()
 _meter.name="CutTravel"
 _body.add_child(_meter)
 _inspect=_btn(_body,"InspectStone","近看切纹",_toggle_inspect)
 _identify=_btn(_body,"AppraiseStone","签发标本证书  ·  免费",_appraise,true)
 _body.add_child(HSeparator.new())
 _album=_text(_body,"",16,Paper.MUTED)
 _album.name="SpecimenAlbum"
 _back=_btn(_body,"LeaveLapidary","合上手记 · 离开",close)
 _remember_skin(_card,"panel")
 for b:Control in _metrics:
  if not b is Button:continue
  for state:String in ["normal","hover","pressed","hover_pressed","disabled","focus"]:_remember_skin(b,state)
 _resize()
 _root.hide()
 set_process(false)

func _resize() -> void:
 if not _card:return
 var logical:=get_viewport().get_visible_rect().size
 if logical.x<=0.:return
 # The farm uses a 1920px-wide logical canvas in a 900px window. Scale only
 # this folio towards screen pixels, without moving the world or other HUDs.
 var physical_scale:=maxf(.01,float(get_window().size.x)/logical.x)
 var lift:=clampf(.92/physical_scale,1.,4.)
 # Size the actual font, not the transformed label, so Chinese glyphs are
 # rasterized at their final reading size instead of enlarged from 8px.
 _root.size=logical
 var folio_size:=logical/lift
 var gap:=minf(12.,folio_size.x*.015)
 var width:=minf(folio_size.x-gap*2.,clampf(folio_size.x*.355,274.,388.))
 _card.offset_right=-gap*lift
 _card.offset_left=-(width+gap)*lift
 _card.offset_top=gap*lift
 _card.offset_bottom=-gap*lift
 for c:Control in _metrics:
  c.add_theme_font_size_override("font_size",roundi(float(c.get_meta("folio_px"))*lift))
  if c is Button:c.custom_minimum_size.y=38.*lift
 for entry:Dictionary in _skins:
  var base:StyleBoxFlat=entry.base
  var live:StyleBoxFlat=entry.live
  for side:Side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
   live.set_content_margin(side,base.get_content_margin(side)*lift)
   live.set_border_width(side,roundi(base.get_border_width(side)*lift))
  live.set_corner_radius_all(roundi(base.corner_radius_top_left*lift))
 _choices.add_theme_constant_override("separation",roundi(4.*lift))
 _faces.add_theme_constant_override("separation",roundi(4.*lift))
 _body.add_theme_constant_override("separation",roundi(10.*lift))
 _meter.custom_minimum_size.y=8.*lift

func _remember_skin(c:Control,slot:String) -> void:
 var original:=c.get_theme_stylebox(slot) as StyleBoxFlat
 if not original:return
 var local:=original.duplicate() as StyleBoxFlat
 c.add_theme_stylebox_override(slot,local)
 _skins.append({"base":original,"live":local})

func _text(parent:Control,value:String,px:int,tint:Color) -> Label:
 var l:=Label.new()
 l.set_meta("folio_px",px)
 _metrics.append(l)
 l.text=value
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 l.add_theme_font_size_override("font_size",px)
 l.add_theme_color_override("font_color",tint)
 parent.add_child(l)
 return l
func _btn(parent:Control,id:String,caption:String,fn:Callable,primary:bool=false) -> Button:
 var b:=Button.new()
 b.set_meta("folio_px",17)
 _metrics.append(b)
 b.name=id
 b.text=caption
 b.custom_minimum_size.y=38
 if parent is HBoxContainer:
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  b.toggle_mode=true
 parent.add_child(b)
 Paper.button(b,primary)
 if fn.is_valid():b.pressed.connect(fn)
 return b

func is_open() -> bool:
 return _opened
func open(station:Node3D, farm_hud:CanvasLayer=null) -> void:
 if _opened or not is_instance_valid(station):return
 _station=station
 _certificate=false
 _opened=true
 _previous_hud=farm_hud
 if is_instance_valid(_previous_hud):
  _previous_hud_visible=_previous_hud.visible
  _previous_hud.hide() # The field hint, toast and reticle belong to the walking mode.
 _previous_mouse=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 _notice.hide()
 _root.show()
 _first_available()
 _refresh()
 if _buy.visible:
  (_choices.get_child(Gem.LOT_ORDER.find(_lot)) as Button).grab_focus()
 elif _cut.visible:(_faces.get_child(Gem.FACES.find(_face)) as Button).grab_focus()
 else:_identify.grab_focus()
func close() -> void:
 if not _opened:return
 _interrupt_stroke()
 _captured_key=KEY_NONE
 _certificate=false
 _opened=false
 _root.hide()
 if is_instance_valid(_station) and _station.has_method("end_desk_preview"):_station.end_desk_preview()
 _station=null
 if is_instance_valid(_previous_hud):_previous_hud.visible=_previous_hud_visible
 _previous_hud=null
 Input.mouse_mode=_previous_mouse as Input.MouseMode
func _exit_tree() -> void:
 if _opened:close()
func _input(event:InputEvent) -> void:
 if not _opened:return
 if event is InputEventKey:
  if _captured_key!=KEY_NONE and event.keycode==_captured_key:
   get_viewport().set_input_as_handled()
   if not event.pressed:
    _captured_key=KEY_NONE
    _interrupt_stroke()
   return
  if event.pressed and not event.echo and (event.keycode==KEY_ESCAPE or event.keycode==KEY_E):
   get_viewport().set_input_as_handled()
   close()
   return
  if event.pressed and not event.echo and event.keycode in [KEY_LEFT,KEY_RIGHT] and _choices.is_visible_in_tree() and not (event.alt_pressed or event.meta_pressed or event.ctrl_pressed):
   # Arrows compare only while an actual lot key has focus. They never buy,
   # advance another station, or take over a focused saw / leave button.
   var focused:=get_viewport().gui_get_focus_owner()
   if is_instance_valid(focused) and focused.get_parent()==_choices:
    var step:=1 if event.keycode==KEY_RIGHT else -1
    var idx:=posmod(focused.get_index()+step,Gem.LOT_ORDER.size())
    get_viewport().set_input_as_handled()
    (_choices.get_child(idx) as Button).grab_focus()
    _choose_lot(Gem.LOT_ORDER[idx])
    return
  if _cut.has_focus() and _cut.visible and not _cut.disabled and event.keycode in [KEY_RIGHT,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and event.pressed and not event.echo:
   _captured_key=event.keycode
   get_viewport().set_input_as_handled()
   _begin_stroke()
func _first_available() -> void:
 var state:Dictionary=Farm.lapidary.snapshot()
 if state.phase!="empty":
  _lot=state.lot
 elif state.album.get(_lot,{}).size()>=2:
  for key:String in Gem.LOT_ORDER:
   if state.album.get(key,{}).size()<2:
    _lot=key
    break
 if state.album.get(_lot,{}).has(_face):_face="across" if _face=="along" else "along"
func _choose_lot(key:String) -> void:
 if not _opened or not _choices.is_visible_in_tree() or not Gem.LOTS.has(key):return
 _certificate=false
 _lot=key
 _notice.hide()
 _refresh()
func _choose_face(key:String) -> void:
 _interrupt_stroke()
 _face=key
 _notice.hide()
 _refresh()
func _show_notice(msg:String) -> void:
 _notice.text=msg
 _notice.visible=not msg.is_empty()
func _buy_lot() -> void:
 if not _opened or _certificate or not _buy.is_visible_in_tree() or _buy.disabled:return
 if Farm.lapidary.buy(_lot):
  _first_available()
  _show_notice("石料已放上切台，离开后仍会保留。")
 else:_show_notice(Farm.lapidary.reason)
 _refresh()
 if _cut.visible and not _cut.disabled:_cut.grab_focus()
func _begin_stroke() -> void:
 if _stroke>=0. or not _opened or not _cut.visible or _cut.disabled:return
 if Farm.lapidary.snapshot().phase!="rough":return
 _stroke=0.
 _notice.hide()
 _cut.text="沿切线推刀中 · 松开即收刀"
 set_process(true)
func _window_lost_focus() -> void:
 # A key released in a different app will not send us a key-up event.
 _captured_key=KEY_NONE
 _interrupt_stroke()
func _drive_blade(t:float) -> void:
 _meter.value=t*100.
 if is_instance_valid(_station) and _station.has_method("set_cut_stroke"):_station.set_cut_stroke(_face,t)
func _interrupt_stroke() -> void:
 if _stroke<0.:return
 _stroke=-1.
 set_process(false)
 _drive_blade(0.)
 _cut.text="按住推刀  ·  松开收刀"
func _process(delta:float) -> void:
 if _stroke<0.:return
 if not _opened or not _cut.visible or Farm.paused or Farm.save_blocked() or Farm.lapidary.snapshot().phase!="rough":
  _interrupt_stroke()
  if _opened:_refresh()
  return
 _stroke=minf(1.,_stroke+minf(delta,.10)/STROKE_SECONDS)
 _drive_blade(_stroke)
 if _stroke<1.:return
 _stroke=-1.
 set_process(false)
 if Farm.lapidary.cut(_face):_show_notice("切面已保存，可以近看或鉴定。")
 else:
  _drive_blade(0.)
  _show_notice(Farm.lapidary.reason)
 _refresh()
 if _identify.visible:_identify.grab_focus()
func _toggle_inspect() -> void:
 if not _opened or Farm.lapidary.snapshot().phase!="cut" or not is_instance_valid(_station):return
 if _station.has_method("has_inspect_focus") and _station.has_method("set_inspect_focus"):
  _station.set_inspect_focus(not _station.has_inspect_focus())
  _refresh()
func _appraise() -> void:
 if Farm.lapidary.appraise():
  var last:Dictionary=Farm.lapidary.snapshot().last
  var specimen:Array=Gem.LOTS[last.lot][last.face]
  _certificate=true
  if is_instance_valid(_station) and _station.has_method("set_inspect_focus"):_station.set_inspect_focus(false)
  _show_notice("鉴定证书：%s\n%s  ·  %s"%[specimen[0],specimen[1],specimen[3]])
  _first_available()
 else:_show_notice(Farm.lapidary.reason)
 _refresh()
 if _certificate:(_choices.get_child(Gem.LOT_ORDER.find(_lot)) as Button).grab_focus()
func _refresh() -> void:
 var s:Dictionary=Farm.lapidary.snapshot()
 if s.phase!="empty":_lot=s.lot
 if s.phase=="cut":_face=s.face
 var lot:Dictionary=Gem.LOTS[_lot]
 var known:Dictionary=s.album.get(_lot,{})
 var desc:Array=lot[_face]
 _balance.text="钱袋  %d 金币     ·     鉴定免费"%Farm.coins
 var cert:bool=_certificate and s.phase=="empty" and not s.last.is_empty()
 var saw:Dictionary=s.get("saw",{})
 var free_work:bool=not saw.get("draft",{}).is_empty() or not saw.get("history",[]).is_empty()
 _choices.visible=s.phase=="empty"
 _buy.visible=_choices.visible and not cert
 _faces.visible=s.phase=="rough" and not free_work
 _cut.visible=_faces.visible
 _meter.visible=_cut.visible
 if _stroke<0.:_meter.value=0.
 _identify.visible=s.phase=="cut"
 _inspect.visible=_identify.visible and is_instance_valid(_station) and _station.has_method("set_inspect_focus") and _station.has_method("has_inspect_focus")
 if _inspect.visible:_inspect.text="返回全台" if _station.has_inspect_focus() else "近看切纹"
 for i in Gem.LOT_ORDER.size():
  var k:String=Gem.LOT_ORDER[i]
  var b:Button=_choices.get_child(i)
  b.text="%s\n%d 金币"%[Gem.LOTS[k].name,Gem.LOTS[k].cost]
  b.set_pressed_no_signal(not cert and _lot==k)
 for i in Gem.FACES.size():
  var k:String=Gem.FACES[i]
  var b:Button=_faces.get_child(i)
  b.text="顺脉切" if k=="along" else "横脉切"
  b.set_pressed_no_signal(_face==k)
  b.disabled=known.has(k)
 if cert:
  var saved_lot:Dictionary=Gem.LOTS[s.last.lot]
  _phase.text="04   鉴定完成 · 标本入册"
  _story.text="%s  /  %s\n标本已陈列。选另一块看料，或合上手记。"%[saved_lot.name,"顺脉切" if s.last.face=="along" else "横脉切"]
 elif s.phase=="empty":
  _phase.text="01   看料架 · 选择原石"
  _story.text="%s\n点击料签或按 ← → 比较石皮。每块只留一个切面，不兑金币。"%lot.seam
  _buy.text="购买%s  ·  %d 金币"%[lot.name,lot.cost]
  _buy.disabled=known.size()>=2 or Farm.coins<int(lot.cost) or Farm.save_blocked() or Farm.paused
  if known.size()>=2:_buy.text="此原石的切面已收齐"
  elif Farm.coins<int(lot.cost):_buy.text+="（余额不足）"
 elif s.phase=="rough" and free_work:
  _phase.text="自由切割 · 已保留工件"
  var finish:Dictionary=s.get("finish",{})
  if not finish.get("history",[]).is_empty() or not finish.get("draft",{}).is_empty():
   _story.text="工件已转入磨抛加工。退出手记后，在第一人称瞄准“磨抛鉴定”按 E，继续工作或查看证卡。"
  elif saw.get("draft",{}).is_empty():
   _story.text="这块原石已有实际切件。退出手记后，可在第一人称选择“自由切割”继续，或选“磨抛鉴定”进入加工。"
  else:
   _story.text="自由切割还有一刀未完成。退出手记后，在第一人称瞄准“自由切割”按 E，从最近的存盘位置继续。"
 elif s.phase=="rough":
  _phase.text="02   对准纹路 · 选择切面"
  var clue:="沿脉线剖开。" if _face=="along" else "横过脉线，截开纹层。"
  _story.text="%s　%s\n%s 按住推刀到底，或聚焦刀柄按住 →。松手可收刀。"%[lot.name,lot.seam,clue]
  if _stroke<0.:_cut.text="按住推刀  ·  松开收刀"
  _cut.disabled=known.has(_face) or Farm.save_blocked() or Farm.paused
 else:
  _phase.text="03   举到灯前 · 辨认纹理"
  _story.text="灯下能看见%s。看看切面，再签发记录名字和品级的标本证书。"%desc[2]
 _identify.disabled=Farm.save_blocked() or Farm.paused
 if Farm.save_blocked():_show_notice("当前存档受保护，只能浏览。")
 elif Farm.paused:_show_notice("当前农场已暂停，只能浏览。")
 var names:=PackedStringArray()
 for k:String in Gem.LOT_ORDER:
  for f:String in Gem.FACES:
   if s.album.get(k,{}).has(f):names.append("%s（%s，%s）"%[Gem.LOTS[k][f][0],"顺切" if f=="along" else "横切",str(Gem.LOTS[k][f][3]).left(2)])
 _album.text="标本册   %d / 6\n%s"%[names.size(),"鉴定后记录在这里。" if names.is_empty() else "、".join(names)]
 if is_instance_valid(_station) and _station.has_method("preview_desk"):
  if cert:_station.preview_desk(s.last.lot,s.last.face,"archive")
  else:_station.preview_desk(_lot,_face,s.phase)
