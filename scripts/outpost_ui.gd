extends Node

const Layout=preload("res://scripts/ranch_layout.gd")
var hud: CanvasLayer
var panel: PanelContainer
var _tabs: Dictionary={}
var _site:="warehouse_pasture"
var _total: Label
var _details: VBoxContainer
var _scroll: ScrollContainer
var _notice: Label
var _stamp:=""

func build(host: CanvasLayer) -> void:
 hud=host
 panel=hud.panel(hud.root,Vector2(870,535))
 panel.name="OutpostManagement"
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.offset_left=-435;panel.offset_right=435
 panel.offset_top=-267.5;panel.offset_bottom=267.5
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",12)
 panel.add_child(body)
 var header:=HBoxContainer.new()
 body.add_child(header)
 hud.icon(header,"paw",32)
 var title: Label=hud.text(header,"牧场开发",25)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _total=hud.text(header,"",15,Color("5d7160"))
 _total.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 hud.button(header,"",hud.close_modals,"close",Vector2(38,38))
 var tabs:=HBoxContainer.new()
 tabs.add_theme_constant_override("separation",8)
 body.add_child(tabs)
 for id in Layout.OUTPOSTS:
  var tab: Button=hud.button(tabs,Layout.OUTPOSTS[id].name,_select.bind(id),"",Vector2(180,53))
  tab.name="OutpostTab_"+id
  tab.toggle_mode=true
  tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  _tabs[id]=tab
 _scroll=ScrollContainer.new()
 _scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 _scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 body.add_child(_scroll)
 _details=VBoxContainer.new()
 _details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _details.add_theme_constant_override("separation",10)
 _scroll.add_child(_details)
 _notice=_text(body,"",15,Color("547341"))
 _notice.hide()
 panel.hide()
 Farm.changed.connect(refresh)

func open(id: String="") -> void:
 hud.close_modals()
 hud.toast.hide()
 panel.show()
 hud._modal_backdrop.show()
 hud.present_panel(panel)
 _select(id if Layout.OUTPOSTS.has(id) else _site)

func _select(id: String) -> void:
 _site=id
 _scroll.scroll_vertical=0
 _notice.hide()
 refresh(true)

func notice(message: String) -> void:
 _notice.text=message
 _notice.show()

func refresh(force: bool=false) -> void:
 if not panel.visible:return
 var spec: Dictionary=Layout.OUTPOSTS[_site]
 var rule: Dictionary=Farm.outposts.REQUIREMENTS[_site]
 var is_open: bool=Farm.outposts.is_developed(_site)
 var matching: Array=Farm.animals.filter(func(animal):return animal.type==spec.animal)
 var herd: Array=matching.map(func(animal):return [animal.id,animal.name,animal.get("outpost","")])
 var resources: Array=rule.cargo.keys().map(func(item):return Farm.inventory.get(item,0))
 var revision:=JSON.stringify([_site,is_open,Farm.outposts.developed_count(),herd,resources,Farm.coins,Farm.paused,Farm.outposts.meets_story(_site),Farm.habitat_count(spec.animal)])
 if not force and revision==_stamp:return
 _stamp=revision
 for id in _tabs:
  var label: String="已整备" if Farm.outposts.is_developed(id) else "待开发"
  _tabs[id].text=Layout.OUTPOSTS[id].name+"\n"+label
  _tabs[id].set_pressed_no_signal(id==_site)
 _total.text="已整备 %d / %d 座"%[Farm.outposts.developed_count(),Layout.OUTPOSTS.size()]
 for child in _details.get_children():
  _details.remove_child(child);child.queue_free()
 var row:=HBoxContainer.new()
 _details.add_child(row)
 var heading:=_text(row,spec.name,23)
 heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var view: Button=hud.button(row,"查看位置",hud.get_parent().locate_outpost.bind(_site),"leaf",Vector2(140,39))
 view.name="LocateOutpost"
 if hud.get_parent().world.buildings.displacement(_site)==Vector3.ZERO:_text(_details,spec.location,16,Color("5d7160"))
 var species: String=Farm.CATALOG[spec.animal].name
 _text(_details,"可安置 %d 只%s，使用牧场共用的牧草和清水。"%[Layout.OUTPOST_CAPACITY,species],16)
 if not is_open:
  _show_requirements(rule)
  return
 _show_residents(matching)

func _show_requirements(rule: Dictionary) -> void:
 var card:=_card("开发条件")
 var story_ready: bool=Farm.outposts.meets_story(_site)
 var achieved:=Color("4d7046")
 _text(card,("●  " if story_ready else "○  ")+str(rule.condition),16,achieved if story_ready else hud.INK)
 var cost: int=rule.coins
 _text(card,"金币  %d / %d"%[mini(Farm.coins,cost),cost],16)
 for key in rule.cargo:
  var amount: int=rule.cargo[key]
  _text(card,"%s  %d / %d"%[Farm.PRODUCTS[key].name,mini(Farm.inventory.get(key,0),amount),amount],16)
 var develop: Button=hud.button(_details,"整备牧场",Farm.outposts.develop.bind(_site),"paw",Vector2(196,44))
 develop.name="DevelopOutpost"
 develop.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
 develop.disabled=not Farm.outposts.can_develop(_site)
 if Farm.paused:_text(_details,"继续游戏后即可整备。",14,Color("5d7160"))

func _show_residents(matching: Array) -> void:
 var active: Array=Farm.outposts.residents(_site)
 var card:=_card("现住  %d / %d"%[active.size(),Layout.OUTPOST_CAPACITY])
 if active.is_empty():_text(card,"这里还有空位，可以从主牧场迁入动物。",15,Color("5d7160"))
 for animal in active:_animal_row(card,animal,"","迁回主牧场")
 if active.size()>=Layout.OUTPOST_CAPACITY:return
 var candidates:=matching.filter(func(animal):return Farm.outposts.habitat(animal)==animal.type)
 var home:=_card("主牧场的动物")
 if candidates.is_empty():
  _text(home,"小商店可以领养适合这座牧场的动物。",15,Color("5d7160"))
  hud.button(home,"前往小商店",func():hud._shop_tab=0;hud.toggle_shop(),"shop",Vector2(160,37)).size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
 for animal in candidates:_animal_row(home,animal,_site,"迁入这里")

func _animal_row(parent: VBoxContainer,animal: Dictionary,destination: String,title: String) -> void:
 var row:=HBoxContainer.new()
 parent.add_child(row)
 hud.icon(row,"animal_"+str(animal.type),30)
 var label:=_text(row,animal.name,16)
 label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 label.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var action: Button=hud.button(row,title,Farm.outposts.move.bind(int(animal.id),destination),"",Vector2(142,37))
 action.name=("ReturnOutpost_" if destination=="" else "MoveOutpost_")+str(int(animal.id))
 action.disabled=not Farm.outposts.can_move(animal,destination)
 if action.disabled and destination=="":action.tooltip_text="主牧场需要有空位。"

func _card(title: String) -> VBoxContainer:
 var box: PanelContainer=hud.panel(_details)
 box.add_theme_stylebox_override("panel",hud.style(Color("f0efdf"),12,Color("d6ddc5")))
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",8)
 box.add_child(body)
 _text(body,title,18)
 return body

func _text(parent: Control,value: String,size: int,color: Color=Color("3e574d")) -> Label:
 var label: Label=hud.text(parent,value,size,color)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 return label
