extends Node

const Lab=preload("res://scripts/lab_workbench.gd")
const Instrument=preload("res://scripts/lab_instrument.gd")
const Slot=preload("res://scripts/lab_sample_slot.gd")
const Gauge=preload("res://scripts/lab_purity_bar.gd")
const Motion=preload("res://scripts/ui_motion.gd")
const PAPER=Color("e4e5cd")
const MINT=Color("bde093")
const MUTED=Color("b7c1ad")
const AMBER=Color("e9c88b")
const DIM=Color("8d9a86")
const SPECTRUM:={"active":MINT,"solvent":Color("90cbd5"),"protein":AMBER,"solid":Color("ce977b"),"resin":Color("b9a7d2")}
const MACHINES={
 "grind":["搅碎机","将原料研成粉末，移回托盘加入萃取溶剂。","研磨"],
 "heat":["加热板","温和加热让蛋白成为颗粒。强档会损失有效成分。","加热"],
 "filter":["过滤器","分离固体颗粒。细滤更彻底，也会截留少量有效成分。","过滤"],
 "evaporate":["蒸发器","减少溶剂并浓缩样品。强档可能损伤有效成分。","蒸发"],
 "press":["压缩机","纯度、杂质与酸碱偏移都达标时，才能压制成品。","压缩"]
}
const STATIONS={"tray":"托盘","machine":"设备槽","sensor":"检测槽"}
const DOSE_NOTES={"solvent":"研磨后加入 8 mL，进入液相。","acid":"酸性试剂让偏移更负","base":"碱性试剂让偏移更正","alcohol":"酒精让溶解性杂质成细颗粒"}
const FINE_LABELS={"heat":"强档","filter":"细滤网","evaporate":"快速蒸发"}
const FINE_MACHINES=["heat","filter","evaporate"]
const POWER_NAMES=["常规档","加强档"]

var hud: CanvasLayer
var panel: PanelContainer
var formula: OptionButton
var machine:="grind"
var machine_settings: Dictionary={}
var busy:=0.
var status: Label
var sample_name: Label
var sample_note: Label
var purity_line: Label
var balance_line: Label
var stock_line: Label
var readout: Label
var purity_bar: Control
var progress: ProgressBar
var instrument: Control
var sensor_head: Control
var sample_station:="tray"
var sample_slots: Dictionary={}
var scan_key: Button
var module_title: Label
var module_note: Label
var operation: Button
var fine: CheckButton
var precision: CheckButton
var page: int=0
var body: VBoxContainer
var controls: VBoxContainer
var manual: VBoxContainer
var market: VBoxContainer
var scan_revision:=-1
var detected: Dictionary={}
var pending: Callable
var _page_tabs: Array[Button]=[]
var _machine_tabs: Dictionary={}
var _dose_keys: Array[Button]=[]
var _chip: Label

var _meter_note: Label
var _readout_idle: String
var _spectrum: VBoxContainer
var _comparison: Label
var _previous_purity:=-1.
var _values: Dictionary={}
var _bars: Dictionary={}
var _slot_busy: bool
var _slot_occupied: String="?"
var _power_tag: Label
var guide: Label
var reaction: Label
var remedies: VBoxContainer
var target_plot: OptionButton
var stock_scroll: ScrollContainer
var feedback: Control
var bottle_feedback: Control
var sensor_case: PanelContainer
const Reaction=preload("res://scripts/lab_reaction.gd")

func build(host: CanvasLayer) -> void:
 hud=host
 panel=hud.panel(hud.root,Vector2(1100,656))
 panel.name="ValleyLab"
 panel.add_theme_stylebox_override("panel",_shell("343836","99a38c",12,17))
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.offset_left=-586;panel.offset_right=586;panel.offset_top=-387;panel.offset_bottom=387
 var page_root:=VBoxContainer.new()
 page_root.add_theme_constant_override("separation",9)
 panel.add_child(page_root)
 var header:=HBoxContainer.new();page_root.add_child(header)
 hud.text(header,"溪谷实验台",30,PAPER).size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _chip=hud.text(header,"待机 · 托盘",16,MUTED)
 _chip.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 var gap:=Control.new();gap.custom_minimum_size.x=14;header.add_child(gap)
 _key(header,"关闭",hud.close_modals,74)
 var content:=HBoxContainer.new()
 content.size_flags_vertical=Control.SIZE_EXPAND_FILL
 content.add_theme_constant_override("separation",14)
 page_root.add_child(content)
 var left:=_panel(content,"282d2b","68766a",Vector2(664,524))
 left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var left_col:=VBoxContainer.new()
 left_col.add_theme_constant_override("separation",9)
 left.add_child(left_col)
 var tabs:=HBoxContainer.new()
 tabs.add_theme_constant_override("separation",7)
 left_col.add_child(tabs)
 _page_tabs.append(_tab(tabs,"实验操作",func():_page(0),115))
 _page_tabs.append(_tab(tabs,"新手教学",func():_page(1),115))
 _page_tabs.append(_tab(tabs,"试剂商人",func():_page(2),115))
 _page_tabs.append(_tab(tabs,"成品柜",func():_page(3),113))
 body=VBoxContainer.new();body.size_flags_vertical=Control.SIZE_EXPAND_FILL;left_col.add_child(body)
 _build_controls()
 manual=VBoxContainer.new()
 manual.add_theme_constant_override("separation",8)
 left_col.add_child(manual);_build_manual()
 stock_scroll=ScrollContainer.new()
 stock_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 stock_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 left_col.add_child(stock_scroll)
 market=VBoxContainer.new()
 market.add_theme_constant_override("separation",6)
 market.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 stock_scroll.add_child(market)
 remedies=VBoxContainer.new()
 remedies.add_theme_constant_override("separation",10)
 remedies.size_flags_vertical=Control.SIZE_EXPAND_FILL
 left_col.add_child(remedies)
 _build_sensor(content)
 status=hud.text(page_root,"",17,AMBER)
 status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 status.custom_minimum_size.y=34
 status.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 panel.hide()
 _page(0)
 set_process(false)
 hud.button(hud.management,"溪谷实验台",open,"",Vector2(190,42)).name="OpenValleyLab"

func _build_controls() -> void:
 controls=body
 controls.add_theme_constant_override("separation",8)
 var strip:=_panel(controls,"38483d","778e78",Vector2(0,0),8)
 guide=hud.text(strip,"",17,Color("dfefc0"))
 guide.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 guide.custom_minimum_size.y=42
 guide.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 var loader:=HBoxContainer.new()
 loader.add_theme_constant_override("separation",8)
 controls.add_child(loader)
 hud.text(loader,"样品",18,PAPER).vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 formula=OptionButton.new();formula.custom_minimum_size=Vector2(196,40);loader.add_child(formula)
 for key in Lab.FORMULAS:
  formula.add_item(Lab.FORMULAS[key]["name"])
  formula.set_item_metadata(formula.item_count-1,key)
 _key(loader,"装入样品",_load_selected,112).name="LabLoadSample"
 _key(loader,"清空样品",_confirm_clear,100)
 var rail:=HBoxContainer.new()
 rail.add_theme_constant_override("separation",7)
 controls.add_child(rail)
 for key in MACHINES:
  var id: String=key
  var tab:=Slot.new()
  tab.name="LabMachine_"+id
  tab.text=MACHINES[id][0]
  tab.equipment=id
  tab.bench=self
  tab.custom_minimum_size=Vector2(105,39)
  tab.toggle_mode=true
  _style_key(tab)
  tab.pressed.connect(_select_machine.bind(id))
  rail.add_child(tab)
  _machine_tabs[id]=tab
 var shell:=_panel(controls,"3c4540","879381",Vector2(0,228))
 var layout:=VBoxContainer.new()
 layout.add_theme_constant_override("separation",6)
 shell.add_child(layout)
 var banner:=HBoxContainer.new()
 banner.add_theme_constant_override("separation",9)
 layout.add_child(banner)
 banner.size_flags_vertical=Control.SIZE_EXPAND_FILL
 var column:=VBoxContainer.new();column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 column.add_theme_constant_override("separation",5)
 banner.add_child(column)
 var title_row:=HBoxContainer.new()
 title_row.add_theme_constant_override("separation",8)
 column.add_child(title_row)
 module_title=hud.text(title_row,"",22,PAPER)
 module_title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 _power_tag=hud.text(title_row,"",15,MINT)
 _power_tag.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 module_note=hud.text(column,"",15,MUTED)
 module_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 module_note.size_flags_vertical=Control.SIZE_EXPAND_FILL
 instrument=Instrument.new()
 instrument.bench=self
 instrument.station="machine"
 instrument.custom_minimum_size=Vector2(196,132)
 instrument.size_flags_vertical=Control.SIZE_EXPAND_FILL
 banner.add_child(instrument)
 feedback=Reaction.new()
 instrument.add_child(feedback)
 feedback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var settings:=VBoxContainer.new()
 settings.custom_minimum_size.x=240
 settings.add_theme_constant_override("separation",4)
 settings.size_flags_vertical=Control.SIZE_EXPAND_FILL
 banner.add_child(settings)
 sample_name=hud.text(settings,"",20,MINT)
 sample_note=hud.text(settings,"",16,MUTED)
 sample_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 fine=CheckButton.new();fine.text="加强档";settings.add_child(fine)
 _style_key(fine)
 fine.toggled.connect(func(on: bool):machine_settings[machine]=int(on);_refresh())
 operation=_key(settings,"启动设备",_run_selected,150)
 operation.name="LabRunMachine"
 progress=ProgressBar.new()
 progress.show_percentage=false;progress.max_value=1.
 progress.custom_minimum_size.y=6
 progress.add_theme_stylebox_override("background",_bar_style(Color("242f2b")))
 progress.add_theme_stylebox_override("fill",_bar_style(Color("a4c796")))
 layout.add_child(progress)
 var dosing:=HBoxContainer.new()
 dosing.add_theme_constant_override("separation",7)
 controls.add_child(dosing)
 _dose_keys.append(_make_dose(dosing,"滴加酸",_dose.bind("acid"),107,"LabAcid","acid"))
 _dose_keys.append(_make_dose(dosing,"滴加碱",_dose.bind("base"),107,"LabBase","base"))
 _dose_keys.append(_make_dose(dosing,"滴加酒精",_dose.bind("alcohol"),124,"LabAlcohol","alcohol"))
 _dose_keys.append(_make_dose(dosing,"萃取溶剂",_dose.bind("solvent"),136,"LabSolvent","solvent"))
 precision=CheckButton.new();precision.text="半档";dosing.add_child(precision)
 _style_key(precision)
 precision.toggled.connect(func(_on: bool):_refresh())
 stock_line=hud.text(controls,"",16,MUTED)
 reaction=hud.text(controls,"",16,AMBER)
 var stations:=HBoxContainer.new()
 stations.add_theme_constant_override("separation",8)
 controls.add_child(stations)
 for id in ["tray","machine","sensor"]:
  var slot:=Slot.new()
  slot.station=id
  slot.bench=self
  slot.custom_minimum_size=Vector2(0,44)
  slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  slot.pressed.connect(move_sample.bind(id))
  slot.name="LabSlot_"+id
  stations.add_child(slot)
  sample_slots[id]=slot
 bottle_feedback=Reaction.new()
 bottle_feedback.custom_minimum_size.x=48
 stations.add_child(bottle_feedback)

func _make_dose(parent: Node,label: String,callback: Callable,width: float,node_name: String,key: String) -> Button:
 var button:=_key(parent,label,callback,width)
 button.name=node_name
 button.tooltip_text=DOSE_NOTES[key]
 return button

func _build_manual() -> void:
 hud.text(manual,"第一课  星露浮漂剂",26,PAPER)
 for step in [
  "01  研磨｜装入样品，拖到搅碎机，启动研磨。",
  "02  萃取｜移回托盘，加 8 mL 萃取溶剂，再移到检测槽读取。",
  "03  加热｜把瓶子放入加热板，用常规档让蛋白质沉淀。",
  "04  调平｜回托盘。偏移为负加碱，为正加酸。居中后加 2 mL 酒精。",
  "05  分离｜启用过滤器的细滤网，分离析出的颗粒。",
  "06  浓缩｜蒸发多余溶剂，再送检复核。强档会损耗目标成分。",
  "07  成品｜达标后压制。到渔具商人处装备鱼饵，或在成品柜使用药剂。"
 ]:
  var card:=_panel(manual,"38423b","667d6b",Vector2.ZERO,7)
  var copy: Label=hud.text(card,step,16,PAPER)
  copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _key(manual,"回到设备面板",func():_page(0),166)

func _build_sensor(parent: Node) -> void:
 sensor_case=_panel(parent,"c1c0a9","e1dec3",Vector2(348,524),18)
 var device:=sensor_case
 var column:=VBoxContainer.new()
 column.add_theme_constant_override("separation",8)
 device.add_child(column)
 var header:=HBoxContainer.new();column.add_child(header)
 hud.text(header,"成分检测仪",23,Color("333e36")).size_flags_horizontal=Control.SIZE_EXPAND_FILL
 sensor_head=Instrument.new()
 sensor_head.machine="sensor"
 sensor_head.bench=self
 sensor_head.station="sensor"
 sensor_head.custom_minimum_size=Vector2(66,54)
 header.add_child(sensor_head)
 var glass:=_panel(column,"25242d","555c58",Vector2(0,368),12)
 var bezel:=glass.get_theme_stylebox("panel") as StyleBoxFlat
 bezel.set_border_width_all(5)
 bezel.shadow_color=Color("252d2970")
 bezel.shadow_size=4
 bezel.shadow_offset=Vector2(0,2)
 glass.size_flags_vertical=Control.SIZE_EXPAND_FILL
 var screen:=VBoxContainer.new()
 screen.add_theme_constant_override("separation",7)
 glass.add_child(screen)
 purity_line=hud.text(screen,"等待样品",24,MINT)
 purity_bar=Gauge.new()
 purity_bar.setup(float(Lab.FORMULAS["lunar"]["purity"]))
 screen.add_child(purity_bar)
 _meter_note=hud.text(screen,"",15,DIM)
 balance_line=hud.text(screen,"",17,AMBER)
 screen.add_child(HSeparator.new())
 readout=hud.text(screen,"屏幕将显示目标成分、溶剂、蛋白杂质、物理颗粒和溶解性杂质。",18,PAPER)
 readout.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 readout.size_flags_vertical=Control.SIZE_EXPAND_FILL
 _readout_idle=readout.text
 _spectrum=VBoxContainer.new()
 _spectrum.add_theme_constant_override("separation",8)
 screen.add_child(_spectrum)
 for key in Lab.COMPONENTS:
  var row:=HBoxContainer.new()
  _spectrum.add_child(row)
  hud.text(row,Lab.COMPONENTS[key],16,SPECTRUM[key]).size_flags_horizontal=Control.SIZE_EXPAND_FILL
  _values[key]=hud.text(row,"",16,PAPER)
  var band:=ProgressBar.new()
  band.name="LabProportion_"+key
  band.custom_minimum_size.y=7.
  band.show_percentage=false
  band.max_value=100.
  band.step=.01
  band.add_theme_stylebox_override("background",_bar_style(Color("41434c")))
  band.add_theme_stylebox_override("fill",_bar_style(SPECTRUM[key]))
  _spectrum.add_child(band)
  _bars[key]=band
 _comparison=hud.text(screen,"",16,MUTED)
 _comparison.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _comparison.size_flags_vertical=Control.SIZE_EXPAND_FILL
 _comparison.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
 scan_key=_key(column,"读取当前样品",_scan,194)
 scan_key.name="LabScan"

func _bar_style(color: Color) -> StyleBoxFlat:
 var style:=StyleBoxFlat.new()
 style.bg_color=color
 style.set_corner_radius_all(3)
 return style

func _panel(parent: Node,fill: String,edge: String,minimum: Vector2,corner: int=5) -> PanelContainer:
 var slot: PanelContainer=hud.panel(parent,minimum)
 slot.add_theme_stylebox_override("panel",_shell(fill,edge,corner,12))
 return slot

func _shell(fill: String,edge: String,radius: int,margin: int) -> StyleBoxFlat:
 var style:=StyleBoxFlat.new()
 style.bg_color=Color(fill);style.border_color=Color(edge);style.set_border_width_all(2)
 style.set_corner_radius_all(radius)
 style.content_margin_left=margin;style.content_margin_right=margin
 style.content_margin_top=margin;style.content_margin_bottom=margin
 return style

func _key(parent: Node,value: String,callback: Callable,width: float) -> Button:
 var button: Button=hud.button(parent,value,callback,"",Vector2(width,39))
 _style_key(button)
 return button

func _style_slot(slot: Button,is_here: bool) -> void:
 slot.add_theme_color_override("font_color",Color("252f27") if is_here else PAPER)
 slot.add_theme_color_override("font_disabled_color",Color("252f27") if is_here else DIM)
 var fill:=("bfce9d" if is_here else "424d45")
 var edge:=("879680" if is_here else "5c6a5e")
 slot.add_theme_stylebox_override("normal",_shell(fill,edge,5,8))
 slot.add_theme_stylebox_override("disabled",_shell(fill,edge,5,8))

func _tab(parent: Node,value: String,callback: Callable,width: float) -> Button:
 var button: Button=_key(parent,value,callback,width)
 button.toggle_mode=true
 var picked:=_shell("c3d3a4","93a87e",4,8)
 picked.shadow_color=Color(0.,0.,0.,.18)
 picked.shadow_size=3
 picked.shadow_offset=Vector2(0.,1.)
 button.add_theme_stylebox_override("pressed",picked)
 button.add_theme_stylebox_override("hover_pressed",picked)
 button.add_theme_color_override("font_pressed_color",Color("2f3a30"))
 button.add_theme_color_override("font_hover_pressed_color",Color("2f3a30"))
 return button

func _style_key(button: Button) -> void:
 button.add_theme_color_override("font_color",PAPER)
 button.add_theme_color_override("font_disabled_color",Color("a2ad9f"))
 button.add_theme_stylebox_override("disabled",_shell("323c36","526156",4,8))
 button.add_theme_color_override("font_hover_color",MINT)
 button.add_theme_color_override("font_pressed_color",MINT)
 button.add_theme_stylebox_override("normal",_shell("515f51","86947f",4,8))
 button.add_theme_stylebox_override("hover",_shell("667764","bbcbab",4,8))
 button.add_theme_stylebox_override("pressed",_shell("364438","94a581",4,8))
 if button.toggle_mode:button.add_theme_stylebox_override("hover_pressed",_shell("364438","94a581",4,8))

func open() -> void:
 if not Farm.construction.built("warehouse"):
  hud.buildings.open("warehouse")
  return
 hud.close_modals()
 hud.toast.hide()
 panel.show()
 hud.present_panel(panel)
 hud._modal_backdrop.show()
 status.text=""
 _page(0)
 hud.call_deferred("_fit_layout")

func _page(next: int) -> void:
 page=next
 body.visible=page==0
 manual.visible=page==1
 stock_scroll.visible=page==2
 remedies.visible=page==3
 for index in _page_tabs.size():_page_tabs[index].set_pressed_no_signal(page==index)
 if page==2:_shop()
 if page==3:_show_remedies()
 status.text=_hint()
 _refresh()

func _load_selected() -> void:
 var id: String=formula.get_item_metadata(formula.selected)
 _start(func():
  var had_sample:=not Lab.batch().is_empty()
  var result:=Lab.begin(id)
  if not had_sample:sample_station="tray"
  return result
 )

func can_place_equipment(id: String) -> bool:
 return busy<=0. and not Farm.paused and MACHINES.has(id) and id!=machine

func install_equipment(id: String) -> void:
 if not can_place_equipment(id):return
 var unloaded:=sample_station=="machine"
 _select_machine(id)
 if not unloaded:status.text=MACHINES[id][0]+"已放上工作台。"
 Motion.reveal(instrument)

func _select_machine(id: String) -> void:
 if busy>0.:
  _refresh()
  return
 if id!=machine and sample_station=="machine":
  sample_station="tray"
  status.text="已卸下样品瓶。将它放进新设备继续操作。"
 machine=id
 _refresh()

func can_move_sample(from: String) -> bool:
 return busy<=0. and not Farm.paused and from==sample_station and not Lab.batch().is_empty()

func move_sample(destination: String) -> void:
 if destination==sample_station or not sample_slots.has(destination) or not can_move_sample(sample_station):return
 sample_station=destination
 status.text={"tray":"样品已放回托盘。","machine":"样品已装进"+MACHINES[machine][0]+"。","sensor":"样品已插入检测仪。"}[destination]
 _refresh()
 Motion.reveal(sample_slots[destination])
 if destination=="machine":feedback.react("load")
 else:bottle_feedback.react("load")

func _run_selected() -> void:
 if sample_station!="machine":
  status.text="先把样品瓶放进设备槽。"
  return
 var equipment:=machine
 var setting:=int(machine_settings.get(equipment,0))
 _start(func():return Lab.run(equipment,setting))

func _start(callback: Callable) -> void:
 if busy>0.:return
 pending=callback
 if sample_station=="machine":feedback.react(machine)
 busy=.66
 progress.value=0.
 instrument.busy=true
 status.text="设备处理中…"
 _refresh()
 set_process(true)

func _process(delta: float) -> void:
 if busy<=0.:return
 busy=maxf(0.,busy-delta)
 progress.value=1.-busy/.66
 if busy>0.:return
 instrument.busy=false
 status.text=pending.call()
 pending=Callable()
 _refresh()
 set_process(false)

func _dose(key: String) -> void:
 if busy>0.:return
 if sample_station!="tray":
  status.text="把样品放回托盘，再用滴管。"
  return
 var before:=Lab.batch().duplicate()
 var ml:=Lab.dose_volume(key,precision.button_pressed)
 status.text=Lab.drop(key,precision.button_pressed)
 _refresh()
 if int(Lab.batch().get("revision",0))==int(before.get("revision",0)):return
 reaction.text=status.text
 bottle_feedback.react(key,ml)
 status.text=""

func _scan() -> void:
 if busy>0. or sample_station!="sensor":
  status.text="先把样品瓶插入检测仪。"
  return
 var sample:=Lab.batch()
 if sample.is_empty() or not sample.get("extracted",false):
  status.text="先研磨并加入萃取溶剂，才能读取液相。"
  return
 if not detected.is_empty() and scan_revision!=int(sample["revision"]):
  _previous_purity=Lab.purity(detected)
 detected=sample.duplicate()
 scan_revision=sample["revision"]
 status.text="检测完成。"
 _refresh()

func _hint() -> String:
 var sample:=Lab.batch()
 if sample.is_empty():return "先在左侧装入配方样品，再点设备页签切到工作台。"
 if sample_station=="sensor":return "点击读取当前样品，查看五项成分。"
 return "点击或拖动设备到工作台。装样后可拖动样品瓶。"

func _guide_step(sample: Dictionary) -> String:
 if sample.is_empty():return "1 / 7   装入样品 → 搅碎机。第一份星露样品自带试剂。"
 match Lab.press_gate(sample):
  "grind":return "1 / 7   把样品移到搅碎机，启动研磨。"
  "extract":return "2 / 7   把样品放到托盘，滴加 8 mL 萃取溶剂。"
  "lost":return "目标成分损失过多，已无法压制。请清空后重做，尽量使用常规加热。"
  "heat":return "3 / 7   把样品送到检测槽，点读取。" if scan_revision<0 else "3 / 7   把样品送入加热板，用常规档析出蛋白。"
  "balance":return "4 / 7   放回托盘，加%s调平。当前偏移 %+.1f。"%["碱" if float(sample["bias"])<0. else "酸",sample["bias"]]
  "precipitate":return "4 / 7   在托盘滴加 2 mL 酒精，把溶解性杂质变成颗粒。"
  "filter":return "5 / 7   选过滤器并开启细滤，分离剩余颗粒。"
  "concentrate":return "6 / 7   用蒸发器移除溶剂，目标纯度 %.0f%%。"%[float(Lab.FORMULAS[sample["formula"]]["purity"])*100.]
 return "7 / 7   指标已达标。可送检复核，或把瓶子移入压缩机成型。"

func _refresh() -> void:
 var sample:=Lab.batch()
 var data:=Lab.state()
 var sample_ready:=not sample.is_empty()
 var occupied:=sample_station if sample_ready else ""
 if sample_name.text!=(Lab.FORMULAS[sample["formula"]]["name"] if sample_ready else "容器槽为空"):
  sample_name.text=Lab.FORMULAS[sample["formula"]]["name"] if sample_ready else "容器槽为空"
  Motion.reveal(sample_name)
 var ground_ok: bool=sample_ready and bool(sample.get("ground",false))
 var heated_ok: bool=sample_ready and bool(sample.get("heated",false))
 var needed: float=float(Lab.FORMULAS[sample["formula"]]["purity"]) if sample_ready else .0
 sample_note.text=_stage_note(sample,ground_ok,heated_ok)
 guide.text=_guide_step(sample)
 feedback.show_sample(occupied=="machine",Lab.total(sample),float(sample.get("bias",0.)),ground_ok,bool(sample.get("extracted",false)))
 bottle_feedback.show_sample(sample_ready,Lab.total(sample),float(sample.get("bias",0.)),ground_ok,bool(sample.get("extracted",false)))
 if not sample_ready or occupied!="tray":reaction.text=""
 var spec: Array=MACHINES[machine]
 var power: String=POWER_NAMES[int(machine_settings.get(machine,0))]
 module_title.text=spec[0]
 _power_tag.text=power
 _power_tag.add_theme_color_override("font_color",MINT if power=="加强档" else DIM)
 module_note.text=spec[1]
 operation.text="启动"+spec[2]
 operation.disabled=not sample_ready or sample_station!="machine" or busy>0. or (ground_ok if machine=="grind" else not sample.get("extracted",false))
 scan_key.disabled=not sample_ready or not sample.get("extracted",false) or sample_station!="sensor" or busy>0.
 var locked: bool=busy>0.
 if _slot_busy!=locked or _slot_occupied!=occupied:
  _slot_busy=locked
  _slot_occupied=occupied
  for id in sample_slots:
   var slot: Button=sample_slots[id]
   var is_here: bool=occupied==id
   slot.text=STATIONS[id]+("  ·  样品瓶" if is_here else "  ·  空")
   slot.disabled=not sample_ready or locked
   _style_slot(slot,is_here)
   if is_here:Motion.reveal(slot)
 var supports_fine: bool=machine in FINE_MACHINES
 if fine.visible!=supports_fine:fine.visible=supports_fine
 var fine_label: String=FINE_LABELS.get(machine,"加强档")
 if fine.text!=fine_label:fine.text=fine_label
 fine.set_pressed_no_signal(int(machine_settings.get(machine,0))==1)
 for id in _machine_tabs:
  _machine_tabs[id].set_pressed_no_signal(id==machine)
 var pipette: int=int(data["stock"].get("pipette",0))
 precision.disabled=pipette<=0 or locked
 fine.disabled=locked
 if pipette<=0:precision.set_pressed_no_signal(false)
 precision.text="半档滴管  ×%d"%pipette if pipette>0 else "半档滴管  未购"
 var extracted: bool=sample.get("extracted",false)
 var doses:=["acid","base","alcohol","solvent"]
 var labels:=["酸","碱","酒精","溶剂"]
 var amounts: PackedStringArray=[]
 for i in doses.size():
  var key: String=doses[i]
  var available:=int(data["stock"].get(key,0))
  var dose:=Lab.dose_volume(key,precision.button_pressed)
  _dose_keys[i].text="%s %.1f mL"%[labels[i],dose]
  _dose_keys[i].disabled=busy>0. or available<=0 or sample_station!="tray" or not ground_ok or (extracted if key=="solvent" else not extracted)
  if key=="alcohol" and (not heated_ok or absf(float(sample.get("bias",0.)))>.51):_dose_keys[i].disabled=true
  amounts.append("%s ×%d"%[labels[i],available])
 stock_line.text="   ".join(amounts)+("   ·   累计加入 %.1f mL"%float(sample.get("dosed_ml",0.)) if sample_ready else "")
 if instrument.machine!=machine:instrument.machine=machine
 instrument.docked=occupied=="machine"
 var running: bool=busy>0.
 _chip.text=("收集中 · %s" if running else "待机 · %s")%STATIONS.get(sample_station,"托盘")
 _chip.add_theme_color_override("font_color",MINT if running else MUTED)
 if not sample_ready:
  detected={}
  scan_revision=-1
  _previous_purity=-1.
 _show_readings(sample,needed,int(data["stock"].get("sensor",0))>0)

func _show_readings(sample: Dictionary,needed: float,precision_meter: bool) -> void:
 var stale: bool=not sample.is_empty() and not detected.is_empty() and int(sample["revision"])!=scan_revision
 var sensing: bool=not detected.is_empty() and not stale
 sensor_head.busy=sensing
 purity_bar.setup(needed)
 _spectrum.visible=not detected.is_empty()
 _comparison.visible=_spectrum.visible
 readout.size_flags_vertical=Control.SIZE_SHRINK_BEGIN if _spectrum.visible else Control.SIZE_EXPAND_FILL
 if detected.is_empty():
  purity_bar.modulate=Color.WHITE
  purity_line.text="等待读取"
  purity_line.add_theme_color_override("font_color",MINT)
  purity_bar.set_value(0.,false)
  _meter_note.text="装入样品后显示目标纯度" if sample.is_empty() else "目标纯度 %.0f%%"%(needed*100.)
  balance_line.text="插入已完成萃取的样品"
  readout.text=_readout_idle
  return
 var measured:=Lab.purity(detected)
 if stale:_comparison.text="样品已变化，请移至检测槽重测。"
 elif _previous_purity<0.:_comparison.text="首次读数已记下，下次可对比纯度。"
 else:_comparison.text="纯度对照   %.1f%%   →   %.1f%%"%[_previous_purity*100.,measured*100.]
 purity_line.text=("上次纯度 " if stale else "纯度 ")+"%.1f%%"%(measured*100.)
 purity_line.add_theme_color_override("font_color",MUTED if stale else (MINT if measured>=needed else AMBER))
 purity_bar.set_value(measured,true)
 var gate:=Lab.press_gate(detected)
 var next: String={"ready":"可以压制","lost":"有效成分不足","heat":"等待蛋白析出","balance":"酸碱待调平","precipitate":"需分离杂质","filter":"需要过滤","concentrate":"还需浓缩"}.get(gate,"待复核")
 _meter_note.text="目标纯度 %.0f%% · %s"%[needed*100.,"读数待更新" if stale else next]
 balance_line.text="酸碱偏移 %+.1f"%detected["bias"]
 var total:=Lab.total(detected)
 readout.text="总量 %.1f mL"%total
 _spectrum.modulate=Color("bec4ca") if stale else Color.WHITE
 purity_bar.modulate=_spectrum.modulate
 for key in Lab.COMPONENTS:
  var value: float=detected[key]
  var percent:=value/maxf(.01,total)*100.
  _bars[key].value=percent
  _values[key].text="%.1f%%"%percent+("    %.1f mL"%value if precision_meter else "")

func _stage_note(sample: Dictionary,ground_ok: bool,heated_ok: bool) -> String:
 if sample.is_empty():return "先装入配方样品"
 var purity: float=Lab.purity(sample)
 var parts: PackedStringArray=[]
 parts.append("已研磨" if ground_ok else "未研磨")
 parts.append("已加热" if heated_ok else "未加热")
 parts.append("纯度 %.1f%%"%[purity*100.])
 if Lab.press_gate(sample)=="ready":parts.append("可压制")
 return "  ·  ".join(parts)

func _shop() -> void:
 for item in market.get_children():
  market.remove_child(item)
  item.queue_free()
 hud.text(market,"试剂商人  ·  %d 金币"%Farm.coins,22,AMBER)
 for key in Lab.SUPPLIES:
  var id: String=key
  var spec: Dictionary=Lab.SUPPLIES[id]
  _offer(id,spec["name"],spec["cost"],"×%d"%spec["amount"])
 for key in Lab.FORMULAS:
  if key=="lunar":continue
  var spec: Dictionary=Lab.FORMULAS[key]
  _offer(key,spec["name"]+"配方",spec["cost"],"")

func _show_remedies() -> void:
 for child in remedies.get_children():
  remedies.remove_child(child)
  child.queue_free()
 hud.text(remedies,"成品柜",25,PAPER)
 if Lab.state().get("fortune_armed",false):hud.text(remedies,"四叶好运露已生效 · 下一次鱼获升一星",17,MINT)
 target_plot=OptionButton.new()
 remedies.add_child(target_plot)
 for i in Farm.plots.size():
  var plot: Dictionary=Farm.plots[i]
  if plot["crop"]!="" and float(plot["progress"])<1.:
   var title: String=Farm.PRODUCTS.get(plot["crop"],{}).get("name",plot["crop"])
   target_plot.add_item("第 %02d 畦 · %s · %.0f%%"%[i+1,title,float(plot["progress"])*100.],i)
 if target_plot.item_count==0:
  target_plot.add_item("暂无生长中的作物",-1)
  target_plot.disabled=true
 for key in Lab.REMEDIES:
  var id: String=key
  var meta: Dictionary=Lab.REMEDIES[id]
  var amount:=int(Lab.state()["remedies"].get(id,0))
  var card:=_panel(remedies,"38423b","667d6b",Vector2.ZERO,7)
  var row:=HBoxContainer.new();card.add_child(row)
  var details:=VBoxContainer.new();details.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(details)
  hud.text(details,"%s  ×%d"%[meta["name"],amount],19,MINT)
  hud.text(details,meta["effect"],15,PAPER).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  var use:=_key(row,"使用",func():
   status.text=Lab.use_remedy(id,target_plot.get_selected_id() if not target_plot.disabled else -1)
   _show_remedies()
  ,82)
  use.disabled=amount<1
 hud.text(remedies,"诱鱼剂请到渔具商人处选择装备。",16,MUTED)

func _offer(id: String,label: String,cost: int,amount: String) -> void:
 var row:=HBoxContainer.new();market.add_child(row)
 hud.text(row,label+"  "+amount,18,PAPER).size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var data:=Lab.state()
 var bought: bool=data["unlocked"].get(id,false) or (id in ["pipette","sensor"] and int(data["stock"].get(id,0))>0)
 var button:=_key(row,"已拥有" if bought else "%d 金币"%cost,func():
  if Lab.buy(id):status.text="交易完成。";_shop();_refresh()
 ,128)
 button.disabled=bought or Farm.coins<cost

func _confirm_clear() -> void:
 if Lab.batch().is_empty() or busy>0.:return
 var dialog:=ConfirmationDialog.new()
 dialog.title="清空样品"
 dialog.dialog_text="当前样品与投入材料会一起消耗。"
 add_child(dialog)
 dialog.confirmed.connect(func():Lab.discard();status.text="样品槽已清空。";_refresh();dialog.queue_free())
 dialog.canceled.connect(dialog.queue_free)
 dialog.popup_centered()
