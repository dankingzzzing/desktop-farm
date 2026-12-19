extends PanelContainer
## A compact, passive legend. World pointer handling and all edits live in the
## editor; buttons request a tool, never spend money or place a part.
signal tool_selected(action: String)
signal close_requested
signal valve_requested

const Layout=preload("res://scripts/ranch_layout.gd")
const INK:=Color("284d43")
const MUTED:=Color("536b5c")
const WARN:=Color("8b492c")
const TOOLS:=["pipe","nozzle","remove"]

var _area: Label
var _budget: Label
var _summary: Label
var _hint: Label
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
 _status=_line(hud,stack,"PipeHoverQuote",15)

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

func refresh(section: int,action: String,cell: String,quote: Dictionary={},notice: String="") -> void:
 if _area==null or section<0 or section>=Layout.FIELD_SECTIONS.size():return
 var net: Dictionary=Farm.irrigation_network_state(section)
 var existing: Dictionary=Farm.irrigation_status(section)
 var automation: Dictionary=Farm.automation_status(section)
 var pipe_cost:=int(net.get("pipe_cost",6))
 var nozzle_cost:=int(net.get("nozzle_cost",8))
 var tool_names:={"pipe":"铺管","nozzle":"装喷头","remove":"拆除"}
 _area.text=str(Layout.FIELD_SECTIONS[section].name)+" · 铺管"
 _budget.text="钱袋  %d 金币"%Farm.coins
 _tools.pipe.text="1   铺管         %d 金币 / 段"%pipe_cost
 _tools.nozzle.text="2   装喷头     %d 金币 / 个"%nozzle_cost
 _tools.remove.text="3   拆除         不退款"
 for id: String in _tools:
  _tools[id].set_pressed_no_signal(action==id)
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
 var blocked:=not bool(quote.get("ok",false))
 if not notice.is_empty():
  _status.text=notice
 elif cell.is_empty() or quote.is_empty():
  _status.text="指向地块查看报价 · 左键施工"
 elif blocked:
  _status.text=str(quote.get("reason","此处无法施工"))
 else:
  var cost:=int(quote.get("cost",0))
  _status.text="左键%s · %s"%[tool_names.get(action,"施工"),("%d 金币"%cost) if cost>0 else "不退款"]
 _status.add_theme_color_override("font_color",WARN if not cell.is_empty() and not quote.is_empty() and blocked and notice.is_empty() else INK)
