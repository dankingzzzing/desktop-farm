extends PanelContainer
var hud:CanvasLayer
var court:Node3D
var book:RefCounted
var selected:int
var content:VBoxContainer
var status:Label
var receipt:Label
var phase_seen:=-1
var receipt_text:=""

func open(owner:Node3D,source:CanvasLayer,i:int)->void:
 hud=source;court=owner;book=court.farm.yard.courtyard;selected=i
 hud.close_modals()
 receipt_text=""
 rebuild()
 hud._modal_backdrop.show()
 show()

func _button(row:Node,caption:String,act:Callable,node_name:String,disabled:=false)->Button:
 var b:Button=hud.button(row,caption,act,"",Vector2(0.,41.))
 b.name=node_name;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.focus_mode=Control.FOCUS_ALL;b.disabled=disabled
 return b

func _row(parent:Node)->HBoxContainer:
 var r:=HBoxContainer.new();r.add_theme_constant_override("separation",8);parent.add_child(r);return r

func _text(parent:Node,s:String,size:=17)->Label:
 var l:Label=hud.text(parent,s,size,Color("486653"))
 l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 return l

func rebuild()->void:
 for child:Node in get_children():
  remove_child(child);child.queue_free()
 name="CourtyardFlowers";z_index=96;theme=hud.root.theme
 add_theme_stylebox_override("panel",hud.style())
 set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 offset_left=-245.;offset_right=245.;offset_top=-232.;offset_bottom=232.
 var v:=VBoxContainer.new();v.add_theme_constant_override("separation",12);add_child(v)
 var title:=_row(v)
 _text(title,"庭院花园  ·  "+book.LEVELS[int(book.state().level)-1],24)
 hud.button(title,"",hud.close_modals,"close",Vector2(38,38)).name="CloseCourtyardFlowers"
 status=_text(v,"",18)
 var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;v.add_child(scroll)
 content=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 content.add_theme_constant_override("separation",8);scroll.add_child(content)
 if selected<6:
  var id:String=book.species(selected)
  if id=="":
   _text(content,"选择花种。播种后会一直生长，不必留在此处。")
   for species:String in book.FLOWERS:
    var spec:Dictionary=book.FLOWERS[species]
    var locked:bool=spec.tier>int(book.state().level)
    _button(content,"%s  ·  %s"%[spec.name,"升级后解锁" if locked else "%d 种子 / %d 秒"%[spec.seeds,spec.seconds]],
     _act.bind("sow",species),"Sow_"+species,locked or court.farm.seeds<spec.seeds)
  elif book.phase(selected)==3:
   _text(content,"花已盛开。留花可欣赏，剪取后作为庭院花材，不会自动出售。")
   _button(content,"剪取花束",_act.bind("pick"),"PickFlowers")
  else:_text(content,"等待自然生长，暂时不要剪取。")
 elif selected<8:
  var index:=selected-6
  _text(content,"自由布置此花瓶；更换花材时旧花束回到收纳。")
  for species:String in book.FLOWERS:
   var available:int=book.state().stems[species]
   _button(content,"%s  ·  花材 %d"%[book.FLOWERS[species].name,available],
    _act.bind("arrange",species),"Arrange_"+species,available<=0)
  _button(content,"取下花束并收纳",_act.bind("arrange",""),"RemoveArrangement",book.state().displays[index]=="")
 else:
  _text(content,"选择花床外框",19)
  var frames:=_row(content)
  for material:String in book.FRAMES:
   _button(frames,book.FRAME_NAMES[material],_act.bind("frame",material),"Frame_"+material,
    book.FRAMES.find(material)>=int(book.state().level) or book.state().frame==material)
  var tier:int=book.state().level
  if tier<3:
   _text(content,"扩建至 %d 格花位、新花种、新花架"%((tier+1)*2),18)
   _button(content,"扩建庭院  ·  %d 金币"%book.COSTS[tier],_act.bind("upgrade"),"UpgradeCourtyard",book.upgrade_reason()!="")
  else:_text(content,"庭院已开放全部六格花位。")
  _text(content,"花位可分别播种、剪取和插花。原玻璃花房独立经营。")
 receipt=_text(v,receipt_text,16)
 _update_status()

func _act(action:String,id:Variant="")->void:
 if not court.available(selected):
  receipt_text="这个花位已被道路或摆设占用"
 else:
  var message:=""
  match action:
   "sow":message=book.sow(selected,str(id))
   "pick":message=book.pick(selected)
   "arrange":message=book.arrange(selected-6,str(id))
   "frame":message=book.set_frame(str(id))
   "upgrade":message=book.upgrade()
  receipt_text=message if message!="" else {"sow":"已播种","pick":"已剪取花材 · 到花瓶布置","arrange":"已布置花瓶","frame":"已更换真实边框","upgrade":"庭院扩建完成"}[action]
 rebuild()

func _update_status()->void:
 if not is_instance_valid(status):return
 phase_seen=book.phase(selected) if selected<6 else -1
 var detail:=""
 if selected<6:
  detail="花位 %d · "%(selected+1)
  var id:String=book.species(selected)
  detail+= "空花盆" if id=="" else book.FLOWERS[id].name+" · "+("盛花" if phase_seen==3 else "%d 秒开花"%book.remaining(selected))
 elif selected<8:
  var id:String=book.state().displays[selected-6]
  detail="展示花瓶 · "+("空瓶" if id=="" else book.FLOWERS[id].name)
 else:detail="花位 %d / 6 · 自选边框与升级"%(int(book.state().level)*2)
 var text:="%s\n金币 %d    种子 %d"%[detail,court.farm.coins,court.farm.seeds]
 if status.text!=text:status.text=text

func _process(_delta:float)->void:
 if not visible or not is_instance_valid(court):return
 if not court.available(selected):hud.close_modals();return
 if selected<6 and phase_seen!=book.phase(selected):rebuild()
 else:_update_status()
