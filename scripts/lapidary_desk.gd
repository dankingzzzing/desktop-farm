extends CanvasLayer
## A side folio: choosing a lot or a face only previews it. Coins change only
## on the labeled purchase button; the actual stone stays on the world bench.
const Gem:=preload("res://scripts/lapidary_domain.gd")
const Paper:=preload("res://scripts/ledger_paper.gd")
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
 _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _root.mouse_filter=Control.MOUSE_FILTER_STOP
 _card=PanelContainer.new()
 _card.name="LapidaryFieldNotes"
 _root.add_child(_card)
 _card.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
 _resize()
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
 _text(_body,"溪岸手作  /  标本室",14,Paper.MUTED)
 _text(_body,"原石切割工坊",27,Paper.INK)
 _balance=_text(_body,"",16,Paper.MUTED)
 _body.add_child(HSeparator.new())
 _phase=_text(_body,"",19,Paper.HERB)
 _story=_text(_body,"",17,Paper.INK)
 _choices=HBoxContainer.new()
 _body.add_child(_choices)
 for key:String in Gem.LOT_ORDER:
  _btn(_choices,"Lot"+key.capitalize(),Gem.LOTS[key].name,_choose_lot.bind(key))
 _faces=HBoxContainer.new()
 _body.add_child(_faces)
 for key:String in Gem.FACES:
  _btn(_faces,"Face"+key.capitalize(),"顺脉切" if key=="along" else "横脉切",_choose_face.bind(key))
 _buy=_btn(_body,"BuyStone","",_buy_lot,true)
 _cut=_btn(_body,"CutStone","",_cut_lot,true)
 _identify=_btn(_body,"AppraiseStone","移到鉴定灯下 · 免费鉴定",_appraise,true)
 _notice=_text(_body,"",15,Paper.RUST)
 _notice.name="DeskReceipt"
 _notice.hide()
 _body.add_child(HSeparator.new())
 _album=_text(_body,"",15,Paper.MUTED)
 _album.name="SpecimenAlbum"
 _back=_btn(_body,"LeaveLapidary","合上手记 · 离开",close)
 _root.hide()

func _resize() -> void:
 if not _card:return
 var size:=get_viewport().get_visible_rect().size
 _card.offset_right=-12
 _card.offset_left=-minf(400.,size.x-12.)
 _card.offset_top=16
 _card.offset_bottom=-16

func _text(parent:Control,value:String,px:int,tint:Color) -> Label:
 var l:=Label.new()
 l.text=value
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 l.add_theme_font_size_override("font_size",px)
 l.add_theme_color_override("font_color",tint)
 parent.add_child(l)
 return l
func _btn(parent:Control,id:String,caption:String,fn:Callable,primary:bool=false) -> Button:
 var b:=Button.new()
 b.name=id
 b.text=caption
 b.custom_minimum_size.y=38
 if parent is HBoxContainer:b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 parent.add_child(b)
 Paper.button(b,primary)
 b.pressed.connect(fn)
 return b

func is_open() -> bool:
 return _opened
func open(station:Node3D, farm_hud:CanvasLayer=null) -> void:
 if _opened or not is_instance_valid(station):return
 _station=station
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
  (_back if _buy.disabled else _choices.get_child(0)).grab_focus()
 elif _cut.visible:_faces.get_child(0).grab_focus()
 else:_identify.grab_focus()
func close() -> void:
 if not _opened:return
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
 if event is InputEventKey and event.pressed and not event.echo and (event.keycode==KEY_ESCAPE or event.keycode==KEY_E):
  get_viewport().set_input_as_handled()
  close()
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
 _lot=key
 _notice.hide()
 _refresh()
func _choose_face(key:String) -> void:
 _face=key
 _notice.hide()
 _refresh()
func _show_notice(msg:String) -> void:
 _notice.text=msg
 _notice.visible=not msg.is_empty()
func _buy_lot() -> void:
 if Farm.lapidary.buy(_lot):
  _first_available()
  _show_notice("石料已放上切台，离开后仍会保留。")
 else:_show_notice(Farm.lapidary.reason)
 _refresh()
 if _cut.visible and not _cut.disabled:_cut.grab_focus()
func _cut_lot() -> void:
 if Farm.lapidary.cut(_face):_show_notice("切面已保存。到鉴定灯下查看证书。")
 else:_show_notice(Farm.lapidary.reason)
 _refresh()
 if _identify.visible:_identify.grab_focus()
func _appraise() -> void:
 if Farm.lapidary.appraise():
  var last:Dictionary=Farm.lapidary.snapshot().last
  var specimen:Array=Gem.LOTS[last.lot][last.face]
  _show_notice("鉴定证书：%s｜%s｜纹理%s"%[specimen[0],specimen[1],specimen[3]])
  _first_available()
 else:_show_notice(Farm.lapidary.reason)
 _refresh()
 if _buy.visible:_back.grab_focus()
func _refresh() -> void:
 var s:Dictionary=Farm.lapidary.snapshot()
 if s.phase!="empty":_lot=s.lot
 if s.phase=="cut":_face=s.face
 var lot:Dictionary=Gem.LOTS[_lot]
 var known:Dictionary=s.album.get(_lot,{})
 var desc:Array=lot[_face]
 _balance.text="钱袋  %d 金币     ·     鉴定免费"%Farm.coins
 _choices.visible=s.phase=="empty"
 _buy.visible=_choices.visible
 _faces.visible=s.phase=="rough"
 _cut.visible=_faces.visible
 _identify.visible=s.phase=="cut"
 for i in Gem.LOT_ORDER.size():
  var k:String=Gem.LOT_ORDER[i]
  var b:Button=_choices.get_child(i)
  b.text=("• " if _lot==k else "")+str(Gem.LOTS[k].name)
 for i in Gem.FACES.size():
  var k:String=Gem.FACES[i]
  var b:Button=_faces.get_child(i)
  b.text=("• " if _face==k else "")+("顺脉切" if k=="along" else "横脉切")
  b.disabled=known.has(k)
 if s.phase=="empty":
  _phase.text="01   看料架 · 选择原石"
  _story.text="%s\n顺切可见%s，横切可见%s。每块做成一枚标本，不可兑付金币。"%[lot.seam,lot.along[2],lot.across[2]]
  _buy.text="购买%s  ·  %d 金币"%[lot.name,lot.cost]
  _buy.disabled=known.size()>=2 or Farm.coins<int(lot.cost) or Farm.save_blocked() or Farm.paused
  if known.size()>=2:_buy.text="此原石的切面已收齐"
  elif Farm.coins<int(lot.cost):_buy.text+="（余额不足）"
 elif s.phase=="rough":
  _phase.text="02   对准纹路 · 选择切面"
  _story.text="%s　%s\n预计切面：%s。工坊纹理评定：%s。切线确认后不能更换。"%[lot.name,lot.seam,desc[2],desc[3]]
  _cut.text="沿选定切线切开  ·  免费"
  _cut.disabled=known.has(_face) or Farm.save_blocked() or Farm.paused
 else:
  _phase.text="03   举到灯前 · 辨认纹理"
  _story.text="这块%s已露出%s。鉴定会记录名称、纹理分级与切法，永久收进本农场的标本册。"%[lot.name,desc[2]]
 _identify.disabled=Farm.save_blocked() or Farm.paused
 if Farm.save_blocked():_show_notice("当前存档受保护，只能浏览。")
 elif Farm.paused:_show_notice("当前农场已暂停，只能浏览。")
 var names:=PackedStringArray()
 for k:String in Gem.LOT_ORDER:
  for f:String in Gem.FACES:
   if s.album.get(k,{}).has(f):names.append("%s（%s，%s）"%[Gem.LOTS[k][f][0],"顺切" if f=="along" else "横切",str(Gem.LOTS[k][f][3]).left(2)])
 _album.text="标本册   %d / 6\n%s"%[names.size(),"鉴定后记录在这里。" if names.is_empty() else "、".join(names)]
 if is_instance_valid(_station) and _station.has_method("preview_desk"):_station.preview_desk(_lot,_face,s.phase)
