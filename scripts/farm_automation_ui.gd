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
var _seed_plan: Label
var _switches: Dictionary[String,CheckButton]={}
var _states: Dictionary[String,Label]={}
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
 _coverage=hud.text(_body,"",15,INK)
 _coverage.name="AutomationCoverage"
 _coverage.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 for spec: Array in ROWS:
  var kind: String=spec[0]
  var row:=HBoxContainer.new()
  row.add_theme_constant_override("separation",14)
  _body.add_child(row)
  var toggle:=CheckButton.new()
  toggle.name=spec[2]
  toggle.text=spec[1]
  toggle.tooltip_text={"water":"滴灌管只浇本区缺水的作物；雨天、已湿和等待蓄水补浇的作物会跳过。","harvest":"收获机处理成熟作物，产出直接进普通库存，不会自动出售。","sow":"播种工蜂只在空畦沿用上次的作物和培育方式；用已有种子，不会自动购买。"}.get(kind,"")
  toggle.custom_minimum_size=Vector2(157,34)
  toggle.add_theme_color_override("font_color",INK)
  toggle.add_theme_color_override("font_hover_color",INK)
  toggle.add_theme_color_override("font_pressed_color",INK)
  toggle.add_theme_font_size_override("font_size",16)
  row.add_child(toggle)
  toggle.toggled.connect(_set_option.bind(kind))
  var state: Label=hud.text(row,"",15,SUBTLE)
  state.name=spec[2]+"Status"
  state.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  state.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  _switches[kind]=toggle
  _states[kind]=state
 _seed_plan=hud.text(_body,"空畦沿用上次种的品种与培育方式；换作物请先手种。",15,SUBTLE)
 _seed_plan.name="AutomationSeedPlan"
 _seed_plan.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _error=hud.text(_body,"",15,Color("8b4a2e"))
 _error.name="AutomationSaveError"
 _error.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _error.hide()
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
 var enabled:=0
 for spec: Array in ROWS:
  var kind: String=spec[0]
  var selected:=bool(state.get(kind,false))
  enabled+=int(selected)
  _switches[kind].set_pressed_no_signal(selected)
  _switches[kind].disabled=not state.get("open",false)
  _states[kind].text=str(state.get(kind+"_reason",""))
 var prefix:="▾" if _body.visible else "▸"
 _disclosure.text="%s 自动照料 · %s"%[prefix,"已启用 %d 项"%enabled if enabled>0 else "默认关闭"]
 if not _body.visible:return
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
  _seed_plan.text+="\n当前可补：%s · 全补需 %d 颗种子"%["、".join(choices),plan.cost]

func _set_expanded(expanded: bool) -> void:
 _body.visible=expanded
 refresh_section(_section)

func _set_option(enabled: bool,kind: String) -> void:
 if _section<0:return
 var saved: bool=Farm.set_automation_option(_section,kind,enabled)
 _error.text="设置未保存，已保留原状态。"
 _error.visible=not saved
 refresh_section(_section)
