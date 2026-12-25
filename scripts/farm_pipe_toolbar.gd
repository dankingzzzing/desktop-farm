extends PanelContainer
## A compact, passive legend. World pointer handling and all edits live in the
## editor; buttons request a tool, never spend money or place a part.
signal tool_selected(action: String)
signal close_requested
signal valve_requested
signal supply_requested(action:String)
signal survey_toggled(show_line:bool)
var supply_menu:MenuButton
var _supply_section:=-1
const SUPPLY_ACTIONS:=["install","upgrade","service","mode","branch","power","intake"]

const Layout=preload("res://scripts/ranch_layout.gd")
const Graph:=preload("res://scripts/farm_pipe_network.gd")
const INK:=Color("284d43")
const MUTED:=Color("536b5c")
const WARN:=Color("8b492c")
const TOOLS:=["pipe","nozzle","remove","branch"]

var _area: Label
var _budget: Label
var _summary: Label
var _hint: Label
var _impact: Label
var _status: Label
var _valve: Button
var _supply_state:Label
var _survey:Button
var _beds:Array[Label]=[]
var _tools: Dictionary[String,Button]={}

func setup(hud: CanvasLayer) -> void:
 if _area!=null:return
 name="PipeConstructionToolbar"
 theme=hud.root.theme
 mouse_filter=Control.MOUSE_FILTER_STOP
 var skin: StyleBoxFlat=hud.style(Color("fffbed"),13,Color("b5c6a9"))
 skin.set_content_margin_all(10)
 skin.shadow_size=2
 add_theme_stylebox_override("panel",skin)
 position=Vector2(14,14)
 size=Vector2(308,0)
 custom_minimum_size.x=308
 var stack:=VBoxContainer.new()
 stack.add_theme_constant_override("separation",6)
 add_child(stack)
 var header:=HBoxContainer.new()
 stack.add_child(header)
 _area=hud.text(header,"田间铺管",19,INK)
 _area.name="PipeFieldTitle"
 _area.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 var leave: Button=hud.button(header,"完成",func():close_requested.emit(),"",Vector2(50,32))
 leave.name="FinishPipeConstruction"
 _dress_button(hud,leave)
 leave.tooltip_text="退出铺管模式（Esc / 右键）。已经铺下的零件已保存。"
 _budget=_line(hud,stack,"PipeWallet",14)
 var tools:=GridContainer.new()
 tools.columns=2
 tools.add_theme_constant_override("h_separation",5)
 tools.add_theme_constant_override("v_separation",5)
 stack.add_child(tools)
 for id:String in TOOLS:
  var picker:Button=hud.button(tools,"",func():tool_selected.emit(id),"",Vector2(0,34))
  picker.name="PipeTool"+id.capitalize()
  picker.toggle_mode=true
  picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  _dress_button(hud,picker)
  _tools[id]=picker
 _status=_line(hud,stack,"PipeHoverQuote",15)
 var rule:=HSeparator.new()
 stack.add_child(rule)
 _summary=_line(hud,stack,"PipeConnectivity",15)
 _summary.tooltip_text="只显示已接到水源的喷头，不代表开阀、待浇或正在喷水。"
 var beds:=HBoxContainer.new()
 beds.add_theme_constant_override("separation",4)
 stack.add_child(beds)
 for i:int in 6:
  var chip:=PanelContainer.new()
  chip.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var box:StyleBoxFlat=hud.style(Color("ebeddd"),6,Color("d7dcc8"))
  box.shadow_size=0
  box.set_content_margin_all(2.)
  chip.add_theme_stylebox_override("panel",box)
  beds.add_child(chip)
  var item:Label=hud.text(chip,"",14,MUTED)
  item.name="PipeBed"+str(i+1)
  item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  item.mouse_filter=Control.MOUSE_FILTER_PASS
  _beds.append(item)
 _impact=_line(hud,stack,"PipeCoverageImpact",14)
 _impact.tooltip_text="预览施工后的拓扑变化，不会扣款、浇水或开阀。"
 _hint=_line(hud,stack,"PipeEditorHelp",14)
 _supply_state=_line(hud,stack,"PipeSupplyConditions",14)
 var controls:=HBoxContainer.new()
 controls.add_theme_constant_override("separation",5)
 stack.add_child(controls)
 _valve=hud.button(controls,"开总阀",func():valve_requested.emit(),"",Vector2(0,32))
 _valve.name="PipeEditorValve"
 _valve.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _dress_button(hud,_valve)
 supply_menu=MenuButton.new()
 supply_menu.set_disable_shortcuts(true)
 supply_menu.name="FieldWaterworks"
 supply_menu.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 controls.add_child(supply_menu)
 _dress_button(hud,supply_menu)
 supply_menu.about_to_popup.connect(_water_menu)
 supply_menu.get_popup().id_pressed.connect(func(i:int):
  if i>=0 and i<SUPPLY_ACTIONS.size():supply_requested.emit(SUPPLY_ACTIONS[i]))
 _survey=hud.button(stack,"显示埋管",_survey_clicked,"",Vector2(0,29))
 _survey.name="PipeBuriedToggle"
 _survey.toggle_mode=true
 _survey.set_pressed_no_signal(true)
 _survey.tooltip_text="黄虚线：泵站至田区的实体埋管。灰绿虚线：田内埋管。只显示位置，不表示流量。"
 _dress_button(hud,_survey)

## Only this construction shelf compensates for the logical 1920px canvas.
## At 900px the 14px labels used to rasterize at 6.56px. Keep the small
## window's real label >=12px and even the shortest (29px) tool >=26px.
func fit_to_window()->void:
 var logical:=get_viewport().get_visible_rect().size
 var physical:=Vector2(get_window().size)
 if logical.x<1. or logical.y<1. or physical.x<1. or physical.y<1.:return
 var device_scale:=minf(physical.x/logical.x,physical.y/logical.y)
 var factor:=maxf(1.,.92/maxf(device_scale,.001))
 scale=Vector2.ONE*factor
 position=Vector2(14,14)*factor
 # PopupMenu is its own Window, not a scaled CanvasItem. Use a larger
 # logical font and spacious item rows rather than transforming its canvas.
 var menu:=supply_menu.get_popup()
 menu.add_theme_font_size_override("font_size",ceili(15.*factor))
 menu.add_theme_constant_override("v_separation",ceili(8.*factor))
 _settle_height.call_deferred()

# Label wrap changes can temporarily grow a Container when it still has
# its old narrow width. Godot does not shrink a free-standing Container
# automatically, so settle after the VBox has horizontally arranged it.
func _settle_height()->void:
 var minimum:=get_combined_minimum_size()
 var wanted:=Vector2(maxf(308.,minimum.x),minimum.y)
 if not size.is_equal_approx(wanted):size=wanted

func canvas_bounds()->Rect2:
 var tr:=get_global_transform()
 var corner:=tr*Vector2.ZERO
 return Rect2(corner,tr*size-corner)

func _survey_clicked()->void:
 _survey.text="显示埋管  ·  "+("开" if _survey.button_pressed else "关")
 survey_toggled.emit(_survey.button_pressed)

func set_survey_visible(show_line:bool)->void:
 if is_instance_valid(_survey):_survey.set_pressed_no_signal(show_line)
 survey_toggled.emit(show_line)

func _water_menu()->void:
 var menu:=supply_menu.get_popup()
 menu.clear()
 var net:Dictionary=Farm.irrigation_network_state(_supply_section)
 var s:Dictionary=net.get("supply",{})
 if s.is_empty():
  if not net.get("active",false):
   menu.add_item("先铺第一段管道，再安装泵站",0)
   menu.set_item_disabled(0,true)
   return
  menu.add_item("安装泵站 · 45 金币",0,KEY_I)
  menu.set_item_disabled(0,Farm.coins<45 or not net.editable or not net.active)
  return
 menu.add_separator("水泵 %d/3  ·  密封磨损 %d/16"%[int(s.pump),int(s.wear)])
 menu.add_item("升级泵头   ·   55 金币",1,KEY_U)
 menu.set_item_disabled(menu.get_item_count()-1,int(s.pump)>=3 or Farm.coins<55 or not net.editable)
 menu.add_item("修复密封 / 冲洗滤芯   ·   5 金币",2,KEY_R)
 menu.set_item_disabled(menu.get_item_count()-1,int(s.wear)==0 or Farm.coins<5 or not net.editable)
 menu.add_item("切换到%s   ·   免费"%("喷灌" if s.drip else "滴灌"),3,KEY_D)
 menu.add_item("布置 / 旋转分水阀   ·   免费",4,KEY_V)
 menu.add_item("启动水泵" if s.get("stopped",false) else "停止水泵",5,KEY_P)
 menu.add_item("接通泉水补给" if s.get("cistern_only",false) else "仅用池内蓄水",6,KEY_G)
 for id in [3,4,5,6]:menu.set_item_disabled(menu.get_item_index(id),not net.editable)

func _line(hud: CanvasLayer,parent: Control,id: String,font_size: int) -> Label:
 var label: Label=hud.text(parent,"",font_size,MUTED)
 label.name=id
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 label.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return label

func _dress_button(hud: CanvasLayer,b: Button) -> void:
 b.focus_mode=Control.FOCUS_ALL
 b.set_meta("fixed_hit_area",true)
 b.add_theme_font_size_override("font_size",15)
 for key in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
  var tint: Color={"normal":Color("f2f3e5"),"hover":Color("e6edda"),"pressed":Color("c9e2d1"),"hover_pressed":Color("c9e2d1"),"disabled":Color("ececdf"),"focus":Color.TRANSPARENT}[key]
  var frame: StyleBoxFlat=hud.style(tint,7,Color("65907c") if key=="focus" or key=="pressed" or key=="hover_pressed" else Color("d4decb"))
  frame.content_margin_left=8
  frame.content_margin_right=8
  frame.content_margin_top=2
  frame.content_margin_bottom=2
  frame.shadow_size=0
  if key=="focus":
   frame.draw_center=false
   frame.set_border_width_all(2)
  b.add_theme_stylebox_override(key,frame)
 for key in ["font_color","font_pressed_color","font_hover_color","font_hover_pressed_color","font_focus_color"]:b.add_theme_color_override(key,INK)

func refresh(section: int,action: String,cell: String,quote: Dictionary={},notice: String="",diagnostic: Dictionary={},net: Dictionary={}) -> void:
 if _area==null or section<0 or section>=Layout.FIELD_SECTIONS.size():return
 if net.is_empty():net=Farm.irrigation_network_state(section)
 var existing: Dictionary=Farm.irrigation_status(section)
 var automation: Dictionary=Farm.automation_status(section)
 var pipe_cost:=int(net.get("pipe_cost",6))
 var nozzle_cost:=int(net.get("nozzle_cost",8))
 var tool_names:={"pipe":"铺管","nozzle":"装喷头","remove":"拆除","branch":"设置分流"}
 _area.text=str(Layout.FIELD_SECTIONS[section].name)+" · 水路"
 _budget.text="施工  /  金币 %d"%Farm.coins
 _tools.pipe.text="1 铺管 %d 金币"%pipe_cost
 _tools.nozzle.text="2 喷头 %d 金币"%nozzle_cost
 _tools.remove.text="3 拆除 不退款"
 _tools.branch.text="4  分水"
 _tools.pipe.tooltip_text="铺设一段连续管线，每段 %d 金币。"%pipe_cost
 _tools.nozzle.tooltip_text="在已铺管的外缘菱形接口安装喷头，每个 %d 金币。"%nozzle_cost
 _tools.remove.tooltip_text="拆除管道和附带喷头，不退款。"
 _tools.branch.tooltip_text="安装泵站后，在已有管件上免费切换分水方向。"
 var s:Dictionary=net.get("supply",{})
 _tools.branch.disabled=s.is_empty()
 for id:String in _tools:_tools[id].set_pressed_no_signal(action==id)
 _supply_section=section
 var active:=bool(net.get("active",false))
 var previous:=bool(existing.get("installed",false)) and not active
 supply_menu.visible=true
 supply_menu.text=("装泵站 · 45" if active else "泵站 · 待铺管") if s.is_empty() else "泵站 %s · %s"%[["Ⅰ","Ⅱ","Ⅲ"][int(s.pump)-1],"滴灌" if s.drip else "喷灌"]
 supply_menu.tooltip_text="泵站管理：水源、滤器、水泵、维护、喷灌/滴灌及供水开关。" if active else "先铺第一段管道，再安装泵站。"
 var pipes:Array=net.get("pipes",[])
 var offline:=0
 for p:String in pipes:
  if p not in net.get("connected",[]):offline+=1
 var fed:=int(net.get("wet",[]).size())
 var outlets:=int(net.get("nozzles",[]).size())
 _summary.text="接水喷头 %d/%d · %d/6 畦"%[fed,outlets,fed] if active else ("现有固定支管" if previous else "自定义管网尚未建造")
 if offline>0:_summary.text+="  ·  断开 %d"%offline
 _summary.add_theme_color_override("font_color",WARN if offline>0 else INK)
 for i:int in _beds.size():
  var bed:=section*Layout.PLOTS_PER_FIELD+i
  var pad:="%d:%d"%[1+2*(i%3),0 if i<3 else 4]
  var role:="locked" if not Farm.construction.plot_open(bed) else bed_role(net,bed,pad)
  var symbols:Dictionary={"locked":"锁","wet":"○","dry":"×","empty":"–","stock":"·"}
  var labels:Dictionary={"locked":"尚未开垦","wet":"已接到水源（非实时流量）","dry":"喷头断开","empty":"未装喷头","stock":"尚未切换自定义管网"}
  if bed in diagnostic.get("gained",[]):role="gain";symbols.gain="+";labels.gain="施工后接通"
  elif bed in diagnostic.get("lost",[]):role="loss";symbols.loss="−";labels.loss="施工后断开"
  var item:=_beds[i]
  item.text="%d %s"%[i+1,symbols[role]]
  item.tooltip_text="第 %d 畦 · %s"%[bed+1,labels[role]]
  item.add_theme_color_override("font_color",WARN if role in ["dry","loss"] else INK if role in ["wet","gain"] else MUTED)
  var skin:StyleBoxFlat=(item.get_parent() as PanelContainer).get_theme_stylebox("panel")
  skin.bg_color=Color("f8e0c8") if role in ["dry","loss"] else Color("d8ecdb") if role in ["wet","gain"] else Color("ebeddd")
 _hint.text="○ 接通　× 断开　– 未装"
 if previous:_hint.text="首次施工将替换固定支管并关阀；只查看不更改。"
 elif not active:_hint.text="先从圆形进水口铺管，再到菱形接口装喷头。"
 elif action=="branch":_hint.text="单击已有管件，按东/南/西/北/贯通循环。"
 _valve.visible=active
 _valve.disabled=not existing.get("can_toggle",false)
 _valve.text="关总阀" if existing.get("open",false) else "开总阀"
 _supply_state.visible=active
 _supply_state.text=supply_conditions(net,automation,str(Farm.weather),Farm.irrigation.supply_block(section))
 _supply_state.add_theme_color_override("font_color",WARN if active and (not net.open or Farm.irrigation.supply_block(section)!="" or Farm.weather=="rain") else INK)
 _survey.visible=active
 _survey.text="显示埋管  ·  "+("开" if _survey.button_pressed else "关")
 var impact:=_impact_text(section,action,cell,net,diagnostic)
 if action=="branch" and quote.get("ok",false):
  var next:int=int(s.get("gates",{}).get(cell,-1))+1
  impact=("预计方向：%s"%["向东","向南","向西","向北","贯通"][next])+("\n"+impact if not impact.is_empty() else "")
 if not s.is_empty():
  var bed:=Graph.outlet_plot(section,cell)
  var last:Dictionary=Farm.irrigation.last_dose.get(section,{})
  if last.get("doses",{}).has(bed):
   impact+=("\n" if not impact.is_empty() else "")+"上次浇水：压 %.0f%% · 湿度 +%.1f"%[float(last.pressures[bed])*100.,float(last.doses[bed])]
 _impact.text=impact
 _impact.visible=not impact.is_empty()
 _impact.add_theme_color_override("font_color",WARN if not diagnostic.get("lost",[]).is_empty() else MUTED)
 var blocked:=not bool(quote.get("ok",false))
 if not notice.is_empty():
  _status.text=notice
 elif cell.is_empty() or quote.is_empty():
  _status.text="鼠标或方向键选格 · 左键或回车施工"
 elif blocked:
  _status.text=str(quote.get("reason","此处无法施工"))
 else:
  var cost:=int(quote.get("cost",0))
  _status.text="左键%s · %s（或回车）"%[tool_names.get(action,"施工"),("%d 金币"%cost) if cost>0 else ("免费" if action=="branch" else "不退款")]
 _status.add_theme_color_override("font_color",WARN if not cell.is_empty() and not quote.is_empty() and blocked and notice.is_empty() else INK)
 _settle_height.call_deferred()

# Data only: a connected outlet is NOT a current spray animation.
static func bed_role(net:Dictionary,bed:int,pad:String)->String:
 if not net.get("active",false):return "stock"
 if bed in net.get("wet",[]):return "wet"
 return "dry" if pad in net.get("nozzles",[]) else "empty"

static func supply_conditions(net:Dictionary,automation:Dictionary,weather:String,blocked:String)->String:
 if not net.get("active",false):return ""
 var s:Dictionary=net.get("supply",{})
 var valve:="总阀开" if net.get("open",false) else "总阀关"
 var condition:=""
 if not net.get("open",false):condition="关闭供水"
 elif blocked=="pump_off":condition="水泵已停"
 elif blocked=="source_dry":condition="蓄水不足"
 elif weather=="rain":condition="雨天停灌"
 elif net.get("wet",[]).is_empty():condition="无接通喷头"
 elif not automation.get("water",false):condition="自动浇水关"
 elif automation.get("manual_hold",false):condition="手动接手"
 elif automation.get("water_available",false):condition="待浇 %d 畦"%int(automation.get("water_count",0))
 else:condition="等待调度条件"
 var row:=valve+" · "+("自动浇水开" if automation.get("water",false) else "自动浇水关")
 if condition not in ["自动浇水关"]:row+="\n"+condition
 if not s.is_empty():
  var source:="仅蓄水" if s.get("cistern_only",false) else "泉水补给"
  row+="\n%s · 储水 %.0f/160"%[source,float(s.tank)]
  if s.get("stopped",false) and blocked=="pump_off" and not net.get("open",false):row+=" · 停泵"
  if int(s.wear)>=16:row+=" · 漏水"
 return row

# Topological reach is not a claim that the bed has already been watered.
func _impact_text(section:int,action:String,cell:String,net:Dictionary,d:Dictionary) -> String:
 if d.is_empty() or cell.is_empty():return ""
 if d.preview:
  var gains:int=d.gained.size()
  var losses:int=d.lost.size()
  var bends:int=d.rerouted.size()
  if losses>0:return ("分水后" if action=="branch" else "拆后")+"：%d 畦将断开（−），剩 %d 畦接通。"%[losses,d.after.size()]
  if gains>0:return "建后：%d 畦将接通（＋），共 %d 畦。"%[gains,d.after.size()]
  if action=="remove":
   return "拆后：%d 畦改道绕行，不减少覆盖。"%bends if bends>0 else "拆后：不会断开已接通的喷头。"
  if action=="nozzle" and d.disconnected_after.size()>d.disconnected_before.size():
   return "装后：喷头仍未接通；先把这段管接回水源。"
  if bends>0:return "建后：%d 畦改道，覆盖不变。"%bends
 var pos:=Graph.position(cell)
 var bed:=-1
 if pos.x>=0 and pos.x%2==1:
  var pad:="%d:%d"%[pos.x,0 if pos.y<2 else 4]
  if pos.y!=2:bed=Graph.outlet_plot(section,pad)
 if bed>=0:
  if not Farm.construction.plot_open(bed):return "此畦尚未开垦，不能装喷头。"
  if not net.active:return "这里是第 %d 畦；自建喷头要接回水源。"%(bed%Layout.PLOTS_PER_FIELD+1)
  if bed in d.before:return "○ 此畦已接到水源。" if net.open else "○ 此畦已接到水源；阀门尚未打开。"
  if bed in d.disconnected_before:return "× 此畦喷头已装，但水管未接到水源。"
  return "此畦未装喷头；在外缘菱形位接管安装。"
 if net.active:return "○ 接到水源　× 喷头断开；不是土壤湿度。"
 return ""
