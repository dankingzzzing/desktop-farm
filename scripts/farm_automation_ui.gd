extends VBoxContainer
## Optional, per-field settings. The current farm status is read-only here;
## the domain is the only authority for changes, effects and persistence.
const Layout=preload("res://scripts/ranch_layout.gd")
const ROWS:=[[ "water","自动浇水","AutomationWater" ],[ "harvest","自动收获","AutomationHarvest" ],[ "sow","工蜂补种","AutomationSow" ]]
const INK:=Color("365847")
const SUBTLE:=Color("586b58")

var _section:=-1
var _disclosure: Button
var _body: VBoxContainer
var _coverage: Label
var _handoff: Button
var _hold_note: Label
var _history_toggle: Button
var _receipt_label: Label
var _seed_plan: Label
var _switches: Dictionary[String,CheckButton]={}
var _states: Dictionary[String,Label]={}
var _hints: Dictionary[String,Label]={}
var _error: Label

func build(hud: CanvasLayer) -> void:
 name="FieldAutomation"
 add_theme_constant_override("separation",7)
 var card: PanelContainer=hud.panel(self)
 var frame: StyleBoxFlat=hud.style(Color("f1f5e6"),12,Color("cbd8bd"))
 frame.content_margin_left=12
 frame.content_margin_right=12
 frame.content_margin_top=7
 frame.content_margin_bottom=7
 frame.shadow_size=0
 card.add_theme_stylebox_override("panel",frame)
 var stack:=VBoxContainer.new()
 stack.add_theme_constant_override("separation",6)
 card.add_child(stack)
 _disclosure=hud.button(stack,"自动照料",func():pass,"leaf")
 _disclosure.name="AutomationDisclosure"
 _disclosure.alignment=HORIZONTAL_ALIGNMENT_LEFT
 _disclosure.toggle_mode=true
 _disclosure.focus_mode=Control.FOCUS_ALL
 _disclosure.custom_minimum_size=Vector2(0,38)
 _disclosure.toggled.connect(_set_expanded)
 _body=VBoxContainer.new()
 _body.name="AutomationOptions"
 _body.add_theme_constant_override("separation",6)
 stack.add_child(_body)
 var overview:=HBoxContainer.new()
 overview.add_theme_constant_override("separation",8)
 _body.add_child(overview)
 _coverage=hud.text(overview,"",15,INK)
 _coverage.name="AutomationCoverage"
 _coverage.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _coverage.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _handoff=hud.button(overview,"手动接手",_toggle_manual_hold,"",Vector2(128,34))
 _handoff.name="AutomationManualHold"
 _handoff.focus_mode=Control.FOCUS_ALL
 _handoff.tooltip_text="只暂停本区的自动作业；原来的勾选不变。接手状态仅限本次游玩。"
 _hold_note=hud.text(_body,"本区已交给你 · 只限本次游玩，保留三项开关设置。",15,INK)
 _hold_note.name="AutomationHoldNote"
 _hold_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _hold_note.hide()
 for spec: Array in ROWS:
  var kind: String=spec[0]
  var row:=HBoxContainer.new()
  row.add_theme_constant_override("separation",14)
  _body.add_child(row)
  var toggle:=CheckButton.new()
  toggle.name=spec[2]
  toggle.text=spec[1]
  toggle.tooltip_text={"water":"喷灌车只浇本区缺水的作物；雨天、已湿和等待蓄水补浇的作物会跳过。","harvest":"收获机处理成熟作物，产出直接进普通库存，不会自动出售。","sow":"播种工蜂只在空畦沿用上次的作物和培育方式；用已有种子，不会自动购买。"}.get(kind,"")
  toggle.custom_minimum_size=Vector2(157,34)
  toggle.add_theme_color_override("font_color",INK)
  toggle.add_theme_color_override("font_hover_color",INK)
  toggle.add_theme_color_override("font_pressed_color",INK)
  toggle.add_theme_font_size_override("font_size",16)
  row.add_child(toggle)
  toggle.toggled.connect(_set_option.bind(kind))
  var readout:=VBoxContainer.new()
  readout.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  readout.add_theme_constant_override("separation",1)
  row.add_child(readout)
  var state: Label=hud.text(readout,"",15,SUBTLE)
  state.name=spec[2]+"Status"
  state.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  var hint: Label=hud.text(readout,"",14,SUBTLE)
  hint.name=spec[2]+"Hint"
  hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  hint.hide()
  _switches[kind]=toggle
  _states[kind]=state
  _hints[kind]=hint
 _seed_plan=hud.text(_body,"空畦沿用上次种的品种与培育方式；换作物请先手种。",15,SUBTLE)
 _seed_plan.name="AutomationSeedPlan"
 _seed_plan.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _error=hud.text(_body,"",15,Color("8b4a2e"))
 _error.name="AutomationSaveError"
 _error.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _error.hide()
 _history_toggle=hud.button(_body,"▸ 最近完成 · 本次游玩",func():pass,"",Vector2(0,34))
 _history_toggle.name="AutomationHistoryDisclosure"
 _history_toggle.focus_mode=Control.FOCUS_ALL
 _history_toggle.alignment=HORIZONTAL_ALIGNMENT_LEFT
 _history_toggle.toggle_mode=true
 _history_toggle.toggled.connect(_set_receipts_expanded)
 _receipt_label=hud.text(_body,"",15,SUBTLE)
 _receipt_label.name="AutomationReceipts"
 _receipt_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _receipt_label.hide()
 _body.hide()
 hide()

func refresh_section(section: int) -> void:
 if _section!=section:_error.hide()
 _section=section
 if not Farm.fields.is_open(section):
  hide()
  return
 show()
 var state: Dictionary=Farm.automation_status(section)
 var held:=bool(state.get("manual_hold",false))
 var enabled:=0
 _handoff.text="恢复自动照料" if held else "手动接手"
 _hold_note.visible=held
 for spec: Array in ROWS:
  var kind: String=spec[0]
  var selected:=bool(state.get(kind,false))
  enabled+=int(selected)
  _switches[kind].set_pressed_no_signal(selected)
  _switches[kind].disabled=not state.get("open",false)
  _states[kind].text=str(state.get(kind+"_reason",""))
  var todo:=str(state.get(kind+"_hint",""))
  _hints[kind].text=todo
  _hints[kind].visible=not held and not todo.is_empty() and todo!=_states[kind].text
 var prefix:="▾" if _body.visible else "▸"
 var summary:="已启用 %d 项"%enabled if enabled>0 else "默认关闭"
 if held:summary="手动接手中 · 保留 %d 项设置"%enabled
 _disclosure.text="%s 自动照料 · %s"%[prefix,summary]
 if not _body.visible:return
 _refresh_receipts()
 var covered:=0
 for index: int in Layout.field_plots(section):
  if Farm.construction.plot_open(index):covered+=1
 _coverage.text="仅本区 · 覆盖 %d 畦 · 库存 %d 颗种子"%[covered,Farm.seeds]
 var plan: Dictionary=Farm.fields.replant_plan(section)
 var crop_counts: Dictionary[String,int]={}
 for row: Dictionary in plan.rows:
  var crop: String=row.crop
  var label: String=Farm.CROP_DATA[crop].name
  crop_counts[label]=crop_counts.get(label,0)+1
 var choices:=PackedStringArray()
 for label: String in crop_counts:
  choices.append("%s ×%d"%[label,crop_counts[label]])
 _seed_plan.text="空畦沿用上次种的品种与培育方式；换作物请先手种。"
 if not choices.is_empty():
  _seed_plan.text+="\n上茬待补种：%s · 全补需 %d 颗种子"%["、".join(choices),plan.cost]

func _set_expanded(expanded: bool) -> void:
 _body.visible=expanded
 refresh_section(_section)

func _set_option(enabled: bool,kind: String) -> void:
 if _section<0:return
 var saved: bool=Farm.set_automation_option(_section,kind,enabled)
 _error.text="设置未保存，已保留原状态。"
 _error.visible=not saved
 refresh_section(_section)

func _toggle_manual_hold() -> void:
 if not Farm.fields.is_open(_section):return
 var held:=bool(Farm.automation_status(_section).get("manual_hold",false))
 Farm.automation.set_manual_hold(_section,not held)
 refresh_section(_section)

func _set_receipts_expanded(expanded: bool) -> void:
 _receipt_label.visible=expanded
 _history_toggle.text=("▾" if expanded else "▸")+" 最近完成 · 本次游玩"
 if expanded and Farm.fields.is_open(_section):_refresh_receipts()

func _refresh_receipts() -> void:
 if not _receipt_label.visible:return
 var latest: Array[Dictionary]=[]
 for spec: Array in ROWS:
  var receipt: Dictionary=Farm.automation_receipt(_section,spec[0])
  if not receipt.is_empty():latest.append(receipt)
 latest.sort_custom(func(a: Dictionary,b: Dictionary):return int(a.sequence)>int(b.sequence))
 var lines:=PackedStringArray()
 for receipt in latest:
  var count:=int(receipt.count)
  var minute:=int(receipt.minute)
  var crop:=str(Farm.CROP_DATA.get(receipt.product,{}).get("name","作物"))
  var result:=""
  match str(receipt.kind):
   "water":result="已浇水 %d 畦"%count
   "harvest":result="已收获%s × %d，已入库存"%[crop,int(receipt.amount)]
   "sow":result="已补种%s，耗种子 %d 颗"%[crop,int(receipt.seeds_spent)]
  lines.append("第 %d 天 %02d:%02d · %s"%[int(receipt.day),floori(float(minute)/60.0),minute%60,result])
 _receipt_label.text="本区还没有自动作业完成。" if lines.is_empty() else "\n".join(lines)
