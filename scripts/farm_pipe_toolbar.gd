extends PanelContainer
## A compact, passive legend. World pointer handling and all edits live in the
## editor; buttons request a tool, never spend money or place a part.
signal tool_selected(action: String)
signal close_requested
signal valve_requested
signal supply_requested(action:String)
var supply_menu:MenuButton
var _supply_section:=-1
const SUPPLY_ACTIONS:=["install","upgrade","service","mode","branch","power","intake"]

const Layout=preload("res://scripts/ranch_layout.gd")
const Graph:=preload("res://scripts/farm_pipe_network.gd")
const INK:=Color("284d43")
const MUTED:=Color("536b5c")
const WARN:=Color("8b492c")
const TOOLS:=["pipe","nozzle","remove"]

var _area: Label
var _budget: Label
var _summary: Label
var _hint: Label
var _impact: Label
var _status: Label
var _valve: Button
var _tools: Dictionary[String,Button]={}

func setup(hud: CanvasLayer) -> void:
 if _area!=null:return
 name="PipeConstructionToolbar"
 theme=hud.root.theme
 mouse_filter=Control.MOUSE_FILTER_STOP
 var skin: StyleBoxFlat=hud.style(Color("fffbed"),13,Color("b5c6a9"))
 skin.set_content_margin_all(12)
 skin.shadow_size=2
 add_theme_stylebox_override("panel",skin)
 position=Vector2(14,14)
 size=Vector2(288,0)
 custom_minimum_size.x=288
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
 for i:int in TOOLS.size():
  var id:String=TOOLS[i]
  var picker: Button=hud.button(stack,"",func():tool_selected.emit(id),"",Vector2(0,33))
  picker.name="PipeTool"+id.capitalize()
  picker.toggle_mode=true
  picker.alignment=HORIZONTAL_ALIGNMENT_LEFT
  _dress_button(hud,picker)
  _tools[id]=picker
 _summary=_line(hud,stack,"PipeConnectivity",15)
 _hint=_line(hud,stack,"PipeEditorHelp",14)
 _valve=hud.button(stack,"打开阀门",func():valve_requested.emit(),"",Vector2(0,32))
 _valve.name="PipeEditorValve"
 _dress_button(hud,_valve)
 supply_menu=MenuButton.new();supply_menu.set_disable_shortcuts(true);supply_menu.name="FieldWaterworks";stack.add_child(supply_menu)
 _dress_button(hud,supply_menu)
 supply_menu.about_to_popup.connect(_water_menu)
 supply_menu.get_popup().id_pressed.connect(func(i:int):
  if i>=0 and i<SUPPLY_ACTIONS.size():supply_requested.emit(SUPPLY_ACTIONS[i]))
 _impact=_line(hud,stack,"PipeCoverageImpact",14)
 _impact.tooltip_text="○ 接到水源　× 喷头未接通　＋／− 预计接通／断开的田畦。只预览，不施工。"
 _status=_line(hud,stack,"PipeHoverQuote",15)

func _water_menu()->void:
 var menu:=supply_menu.get_popup()
 menu.clear()
 var net:Dictionary=Farm.irrigation_network_state(_supply_section)
 var s:Dictionary=net.get("supply",{})
 if s.is_empty():
  menu.add_item("安装蓄水池、过滤器与水泵   ·   45 金币",0,KEY_I)
  menu.set_item_disabled(0,Farm.coins<45 or not net.editable)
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
 _area.text=str(Layout.FIELD_SECTIONS[section].name)+" · 铺管"
 _budget.text="钱袋  %d 金币"%Farm.coins
 _tools.pipe.text="1   铺管         %d 金币 / 段"%pipe_cost
 _tools.nozzle.text="2   装喷头     %d 金币 / 个"%nozzle_cost
 _tools.remove.text="3   拆除         不退款"
 for id: String in _tools:
  _tools[id].set_pressed_no_signal(action==id)
 _supply_section=section
 var s:Dictionary=net.get("supply",{})
 supply_menu.visible=net.active
 supply_menu.text=("节水泵站…  ·  45 金币" if s.is_empty() else "泵站 %s · %s · 储水 %d/160%s ▾"%[["Ⅰ","Ⅱ","Ⅲ"][int(s.pump)-1],"滴灌" if s.drip else "喷灌",int(s.tank)," · 漏水" if int(s.wear)>=16 else ""])
 if not s.is_empty():
  supply_menu.tooltip_text="水源 → 滤器 → 水泵 → 主阀 → 埋管 → 分水 → 田畦"
  if s.get("stopped",false):supply_menu.text+=" · 已停机"
  if s.get("cistern_only",false):supply_menu.text+=" · 仅用蓄水"
 var active:=bool(net.get("active",false))
 var previous:=bool(existing.get("installed",false)) and not active
 var pipes: Array=net.get("pipes",[])
 var connected: Array=net.get("connected",[])
 var offline:=0
 for p:String in pipes:
  if not connected.has(p):offline+=1
 var outlets:=int(net.get("nozzles",[]).size())
 var fed:=int(net.get("wet",[]).size())
 _summary.text="接水喷头 %d/%d  ·  覆盖 %d 畦"%[fed,outlets,fed] if active else ("正使用原有支管" if previous else "从进水口开始，沿田垄铺设。")
 if offline>0:_summary.text+="\n断开的管段 %d · 接通后才供水"%offline
 _summary.add_theme_color_override("font_color",WARN if offline>0 else INK)
 if previous:
  _hint.text="首次放下零件会替换原有支管并关阀。只查看不会更改。"
 elif not active:
  _hint.text="首段铺下时关阀。喷头装在田畦接口的管段上。"
 else:
  var auto_txt:="自动浇水关"
  if automation.get("water",false):auto_txt="自动浇水开"
  if automation.get("manual_hold",false):auto_txt+=" · 手动接手中"
  _hint.text="阀门%s · %s"%["开" if existing.get("open",false) else "关",auto_txt]
  if not automation.get("water",false):_hint.text+="\n可在田区「自动照料」开启浇水。"
 _valve.visible=active
 _valve.disabled=not existing.get("can_toggle",false)
 _valve.text="关闭阀门" if existing.get("open",false) else "打开阀门"
 var impact:=_impact_text(section,action,cell,net,diagnostic)
 if not s.is_empty():
  var bed:=Graph.outlet_plot(section,cell)
  var last:Dictionary=Farm.irrigation.last_dose.get(section,{})
  if last.get("doses",{}).has(bed):
   impact+="\n上次：压力 %d%% · 土壤湿度 +%.1f"%[roundi(float(last.pressures[bed])*100.),float(last.doses[bed])]
 if active:impact+=("\n" if not impact.is_empty() else "")+"短虚线：埋地主干 · 不表示正在通水"
 _impact.text=impact
 _impact.visible=not impact.is_empty()
 _impact.add_theme_color_override("font_color",WARN if not diagnostic.get("lost",[]).is_empty() else MUTED)
 if action=="branch":_hint.text="单击管件：东 → 南 → 西 → 北 → 贯通；仅对应出口通水。"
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

# Topological reach is not a claim that the bed has already been watered.
func _impact_text(section:int,action:String,cell:String,net:Dictionary,d:Dictionary) -> String:
 if d.is_empty():return ""
 if d.preview:
  var gains:int=d.gained.size()
  var losses:int=d.lost.size()
  var bends:int=d.rerouted.size()
  if losses>0:return "拆后：%d 畦将断开（−），剩 %d 畦接通。"%[losses,d.after.size()]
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
