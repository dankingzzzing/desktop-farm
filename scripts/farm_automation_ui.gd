extends VBoxContainer
## Optional, per-field settings. The current farm status is read-only here;
## the domain is the only authority for changes, effects and persistence.
const Layout=preload("res://scripts/ranch_layout.gd")
const WorkRules:=preload("res://scripts/farm_automation.gd")
const ROWS:=[[ "water","自动浇水","AutomationWater" ],[ "harvest","自动收获","AutomationHarvest" ],[ "sow","工蜂补种","AutomationSow" ],[ "care","自动巡护","AutomationCare" ]]
const INK:=Color("365847")
const SUBTLE:=Color("586b58")
const WARM:=Color("8b4a2e")
const MIXED_BLOCKERS:={"unconnected":"未接管","seed_shortage":"种子不足","crop_locked":"上茬品种未解锁"}
const FIXABLE:={"pump_off":"水泵停机","source_dry":"蓄水池已空","valve_closed":"阀门已关","unconnected":"有缺水畦未接管","seed_shortage":"种子不足","crop_locked":"上茬品种未解锁","no_history":"空畦没有上茬记录"}

var _hud: CanvasLayer
var _section:=-1
var _disclosure: Button
var _body: VBoxContainer
var _dispatch_summary: Label
var _batches: Dictionary[String,Label]={}
var _rotation: Button
var _gauges: Array[ProgressBar]=[]
var _counts: Array[Label]=[]
var _coverage: Label
var _handoff: Button
var _hold_note: Label
var _irrigation_heading: Label
var _irrigation_reason: Label
var _irrigation_tip: Label
var _irrigation_action: Button
var _valve_action: Button
var _irrigation_error: Label
var _upgrade_title: Label
var _upgrade_preview: Label
var _upgrade_limits: Label
var _upgrade_reach: Label
var _upgrade_status: Label
var _upgrade_action: Button
var _upgrade_error: Label
var _history_toggle: Button
var _receipt_label: Label
var _seed_plan: Label
var _switches: Dictionary[String,CheckButton]={}
var _states: Dictionary[String,Label]={}
var _hints: Dictionary[String,Label]={}
var _error: Label

func build(hud: CanvasLayer) -> void:
 _hud=hud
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
 _style_toggle(_disclosure)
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
 _hold_note=hud.text(_body,"本次游玩由你接手。开关、阀门和工位等级不变；交还后按正常间隔检查，不补做停工期间的作业。",15,INK)
 _hold_note.name="AutomationHoldNote"
 _hold_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _hold_note.hide()
 var dashboard:=HBoxContainer.new()
 dashboard.name="FieldWorkload"
 dashboard.add_theme_constant_override("separation",10)
 _body.add_child(dashboard)
 for i in ROWS.size():
  var column:=VBoxContainer.new()
  column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  dashboard.add_child(column)
  _counts.append(hud.text(column,"",14,INK))
  var meter:=ProgressBar.new()
  meter.show_percentage=false
  meter.custom_minimum_size.y=7
  meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
  for part in ["background","fill"]:
   var paint:=StyleBoxFlat.new()
   paint.set_corner_radius_all(3)
   paint.bg_color=Color("dce5d6") if part=="background" else Color(["448ea4","ce8432","669244","9269a1"][i])
   meter.add_theme_stylebox_override(part,paint)
  column.add_child(meter)
  _gauges.append(meter)
 _rotation=hud.button(dashboard,"联动作业",_toggle_rotation,"",Vector2(106,35))
 _rotation.name="RotationPlan"
 _build_navigation(hud)
 _dispatch_summary=hud.text(_body,"",15,INK)
 _dispatch_summary.name="AutomationDispatchSummary"
 _dispatch_summary.mouse_filter=Control.MOUSE_FILTER_PASS
 _dispatch_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 for spec: Array in ROWS:
  var kind: String=spec[0]
  var row:=HBoxContainer.new()
  row.add_theme_constant_override("separation",14)
  _body.add_child(row)
  var toggle:=CheckButton.new()
  toggle.name=spec[2]
  toggle.text=spec[1]
  toggle.tooltip_text={"water":"自动浇水只处理本区缺水作物。未装支管可用喷灌车；装了支管后需打开阀门。","harvest":"收获机处理成熟作物，产出直接进普通库存，不会自动出售。","sow":"播种工蜂只在空畦沿用上次的作物和培育方式；用已有种子，不会自动购买。","care":"工位 II 可启用。每单清理 1 畦未成熟作物的杂草与小虫；不施肥、不改变种植路线。"}.get(kind,"")
  toggle.custom_minimum_size=Vector2(157,34)
  toggle.add_theme_color_override("font_color",INK)
  toggle.add_theme_color_override("font_hover_color",INK)
  toggle.add_theme_color_override("font_pressed_color",INK)
  toggle.add_theme_font_size_override("font_size",16)
  row.add_child(toggle)
  _style_toggle(toggle)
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
  var batch: Label=hud.text(readout,"",14,INK)
  batch.name=spec[2]+"Batch"
  batch.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  batch.hide()
  _batches[kind]=batch
  _switches[kind]=toggle
  _states[kind]=state
  _hints[kind]=hint
 _seed_plan=hud.text(_body,"空畦沿用上次种的品种与培育方式；换作物请先手种。",15,SUBTLE)
 _seed_plan.name="AutomationSeedPlan"
 _seed_plan.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _build_irrigation_card(hud)
 _build_upgrade_card(hud)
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
 _style_toggle(_history_toggle)
 _receipt_label=hud.text(_body,"",15,SUBTLE)
 _receipt_label.name="AutomationReceipts"
 _receipt_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _receipt_label.hide()
 _body.hide()
 hide()

# Landmarks navigate the existing field sheet. In particular, jumping to the
# upgrade or pipeline must never press the buy, build, or valve control.
func _build_navigation(hud: CanvasLayer) -> void:
 var bar:=HBoxContainer.new()
 bar.name="AutomationLandmarks"
 bar.add_theme_constant_override("separation",6)
 _body.add_child(bar)
 for item:Array in [["作业开关","AutomationJumpJobs","jobs"],["管网与阀门","AutomationJumpPipe","pipe"],["工位升级","AutomationJumpUpgrade","upgrade"]]:
  var link:Button=hud.button(bar,item[0],_jump_to.bind(str(item[2])),"",Vector2(0,32))
  link.name=item[1]
  link.focus_mode=Control.FOCUS_ALL
  link.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  link.set_meta("fixed_hit_area",true)
  link.add_theme_font_size_override("font_size",15)
  link.tooltip_text="定位到「%s」，不更改任何设置。"%item[0]

# An inert heading can receive landmark focus without arming a purchase or
# valve. Show a visible focus underline; the next Tab advances to its control.
func _make_landmark(label:Label) -> void:
 label.focus_mode=Control.FOCUS_CLICK
 label.focus_entered.connect(label.queue_redraw)
 label.focus_exited.connect(label.queue_redraw)
 label.draw.connect(func():
  if label.has_focus():
   label.draw_line(Vector2(0,label.size.y-1),Vector2(label.size.x,label.size.y-1),INK,2.0))

func _jump_to(key:String) -> void:
 if not _body.is_visible_in_tree() or not Farm.fields.is_open(_section):return
 var target:Control
 match key:
  "jobs":target=_switches.get("water")
  "pipe":target=_irrigation_heading
  "upgrade":target=_upgrade_title
 if not is_instance_valid(target) or not target.is_visible_in_tree():return
 target.grab_focus()
 var scroll:ScrollContainer=_hud.field_ui.field_scroll
 # Follow-focus may change the scrollbar before the container has repositioned
 # its page. Target-in-page coordinates are independent of that transition.
 var page:=scroll.get_child(0) as Control
 if not is_instance_valid(page) or not page.is_ancestor_of(target):
  scroll.ensure_control_visible(target)
  return
 var local_point:=page.get_global_transform().affine_inverse()*target.get_global_transform().origin
 scroll.scroll_vertical=roundi(local_point.y)-8

# A focused/hovered pressed toggle otherwise falls back to white stock text
# on the farm's light panel. Match its normal selected outline and dark ink.
func _style_toggle(button:BaseButton) -> void:
 for key:String in ["font_focus_color","font_hover_pressed_color"]:
  button.add_theme_color_override(key,INK)
 button.add_theme_stylebox_override("hover_pressed",button.get_theme_stylebox("pressed","Button"))

func _build_irrigation_card(hud: CanvasLayer) -> void:
 var panel: PanelContainer=hud.panel(_body)
 panel.name="AutomationIrrigation"
 var frame: StyleBoxFlat=hud.style(Color("f8f8ec"),9,Color("d3ddd1"))
 frame.shadow_size=0
 frame.content_margin_left=11
 frame.content_margin_right=11
 frame.content_margin_top=7
 frame.content_margin_bottom=7
 panel.add_theme_stylebox_override("panel",frame)
 var card:=VBoxContainer.new()
 card.add_theme_constant_override("separation",4)
 panel.add_child(card)
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",9)
 card.add_child(row)
 var copy:=VBoxContainer.new()
 copy.add_theme_constant_override("separation",1)
 copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 row.add_child(copy)
 _irrigation_heading=hud.text(copy,"喷灌支管",16,INK)
 _irrigation_heading.name="AutomationIrrigationHeading"
 _make_landmark(_irrigation_heading)
 _irrigation_heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _irrigation_reason=hud.text(copy,"",14,SUBTLE)
 _irrigation_reason.name="AutomationIrrigationStatus"
 _irrigation_reason.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _irrigation_action=hud.button(row,"进入铺管模式",_open_pipe_editor,"",Vector2(144,36))
 _irrigation_action.name="AutomationIrrigationAction"
 _irrigation_action.focus_mode=Control.FOCUS_ALL
 _irrigation_action.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 _valve_action=hud.button(card,"开阀",_toggle_valve,"",Vector2(108,32))
 _valve_action.name="AutomationValveAction"
 _valve_action.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
 _valve_action.focus_mode=Control.FOCUS_ALL
 _valve_action.tooltip_text="只切换本区阀门，不会更改自动浇水设置。"
 _irrigation_tip=hud.text(card,"",14,SUBTLE)
 _irrigation_tip.name="AutomationIrrigationNote"
 _irrigation_tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _irrigation_error=hud.text(card,"",14,Color("8b4a2e"))
 _irrigation_error.name="AutomationIrrigationError"
 _irrigation_error.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _irrigation_error.hide()

func _build_upgrade_card(hud: CanvasLayer) -> void:
 var panel: PanelContainer=hud.panel(_body)
 panel.name="AutomationWorkbench"
 var frame: StyleBoxFlat=hud.style(Color("edf2e2"),9,Color("cbd7c1"))
 frame.shadow_size=0
 frame.content_margin_left=11
 frame.content_margin_right=11
 frame.content_margin_top=7
 frame.content_margin_bottom=7
 panel.add_theme_stylebox_override("panel",frame)
 var card:=VBoxContainer.new()
 card.add_theme_constant_override("separation",4)
 panel.add_child(card)
 var heading:=HBoxContainer.new()
 heading.add_theme_constant_override("separation",9)
 card.add_child(heading)
 _upgrade_title=hud.text(heading,"协作工位 I",16,INK)
 _upgrade_title.name="AutomationWorkbenchLevel"
 _make_landmark(_upgrade_title)
 _upgrade_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _upgrade_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _upgrade_action=hud.button(heading,"升级至 II",_request_upgrade,"",Vector2(154,34))
 _upgrade_action.name="AutomationWorkbenchUpgrade"
 _upgrade_action.focus_mode=Control.FOCUS_ALL
 _upgrade_action.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 _upgrade_action.set_meta("fixed_hit_area",true)
 _upgrade_action.tooltip_text="只升级当前田区，不会打开作业、开阀或解除手动接手。"
 _upgrade_preview=hud.text(card,"",15,INK)
 _upgrade_preview.name="AutomationWorkbenchPreview"
 _upgrade_reach=hud.text(card,"",15,INK)
 _upgrade_reach.name="AutomationWorkbenchReach"
 _upgrade_limits=hud.text(card,"",14,SUBTLE)
 _upgrade_limits.name="AutomationWorkbenchLimits"
 _upgrade_status=hud.text(card,"",14,SUBTLE)
 _upgrade_status.name="AutomationWorkbenchStatus"
 _upgrade_error=hud.text(card,"",14,WARM)
 _upgrade_error.name="AutomationWorkbenchError"
 _upgrade_error.hide()
 for label:Label in [_upgrade_preview,_upgrade_reach,_upgrade_limits,_upgrade_status,_upgrade_error]:
  label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

# Potential throughput by actual open beds and pipe routing. This is not a
# job forecast: moisture, rain, opt-in, valves and other dispatch guards are
# described by the authoritative per-worker status, not guessed here.
func _water_reach(net: Dictionary, installed: bool) -> Vector2i:
 var counts: Array[int]=[]
 var wet: Array=net.get("wet",[])
 for index: int in Layout.field_plots(_section):
  if not Farm.construction.plot_open(index) or (net.get("active",false) and index not in wet):continue
  var row:=floori(float(posmod(index,Layout.PLOTS_PER_FIELD))/WorkRules.ROW_BEDS)
  while counts.size()<=row:counts.append(0)
  counts[row]+=1
 var single:=0
 var all:=0
 for n:int in counts:
  single=maxi(single,n)
  all+=n
 return Vector2i(single,all if installed else single)

func _refresh_upgrade(net: Dictionary, installed: bool) -> void:
 var state: Dictionary=Farm.automation_upgrade_status(_section)
 var full:=int(state.level)>=2
 _upgrade_title.text="协作工位 II · 已满级" if full else "协作工位 I"
 _upgrade_action.visible=not full
 _upgrade_action.disabled=not bool(state.can_upgrade)
 _upgrade_action.text="升级至 II · %d 金币"%int(state.cost)
 if full:
  _upgrade_error.hide()
  _upgrade_preview.text="作业上限 · 管网浇水两排最多 6 畦；收获、补种各最多 2 畦；巡护每单 1 畦。"
 else:
  _upgrade_preview.text="升级预览 · 管网浇水从单排 3 畦增至两排 6 畦；收获、补种从各 1 畦增至各 2 畦，并解锁可选巡护。"
 _upgrade_limits.text="上限按每次作业计算。喷灌车仍是单排最多 3 畦；收获与补种只能合并同排同作物，补种按各畦原配方扣种。"
 var reach:=_water_reach(net,installed)
 _upgrade_reach.text="本区实效 · 浇水最多 %d 畦/单"%reach.y if full else "本区实效 · 浇水 %d → %d 畦/单"%[reach.x,reach.y]
 if net.get("active",false):
  _upgrade_limits.text+="\n当前自铺管网接通 %d 个喷头。"%net.get("wet",[]).size()
  if not full and reach.x==reach.y:
   _upgrade_reach.text+="；现有管线升档不会多浇田畦。"
 elif not installed:
  _upgrade_reach.text+="（喷灌车）"
 _upgrade_limits.text+=" 作业间隔不变，不会自动启用照料。"
 var code:=str(state.code)
 _upgrade_status.text=""
 if not full and not state.can_upgrade:
  _upgrade_status.text="还差 %d 金币"%maxi(0,int(state.cost)-Farm.coins) if code=="afford" else str(state.reason)
 _upgrade_status.visible=not _upgrade_status.text.is_empty()
 _upgrade_status.add_theme_color_override("font_color",WARM if code=="afford" or code=="save_blocked" else SUBTLE)

func _request_upgrade() -> void:
 if _section<0:return
 var state: Dictionary=Farm.automation_upgrade_status(_section)
 if not state.can_upgrade:
  refresh_section(_section)
  return
 var saved: bool=Farm.upgrade_automation(_section)
 _upgrade_error.text="工位升级未保存，金币没有扣除。"
 _upgrade_error.visible=not saved
 refresh_section(_section)

func refresh_section(section: int) -> void:
 if _section!=section:
  _error.hide()
  _irrigation_error.hide()
  _upgrade_error.hide()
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
  _switches[kind].disabled=not state.get("open",false) or (kind=="care" and Farm.automation.level(section)<2)
  _states[kind].text=str(state.get(kind+"_reason",""))
  var todo:=str(state.get(kind+"_hint",""))
  if kind=="care" and state.get("care_code","")=="ready":
   var targets:=PackedStringArray()
   for target:Dictionary in state.get("care_targets",[]):
    var signs:="草、虫" if target.weed and target.pest else ("草" if target.weed else "虫")
    targets.append("第 %d 畦（%s）"%[int(target.index)+1,signs])
   if not targets.is_empty():
    todo="当前："+"、".join(targets)+"。"+("每单巡护 1 畦。" if selected else "启用后才会巡护。")
  _hints[kind].text=todo
  # Short reasons stay visible even on inactive switches. Routine detail is
  # available on hover; inline space is for a blocker or concrete care beds.
  _states[kind].tooltip_text=todo
  _states[kind].mouse_filter=Control.MOUSE_FILTER_PASS
  var code:=str(state.get(kind+"_code",""))
  var detail:bool=(selected and (code in FIXABLE or code=="write_retry")) or (kind=="care" and code=="ready")
  _hints[kind].visible=not held and detail and not todo.is_empty() and todo!=_states[kind].text
 var prefix:="▾" if _body.visible else "▸"
 var summary:="已启用 %d 项"%enabled if enabled>0 else "默认关闭"
 if held:summary="手动接手中 · 保留 %d 项设置"%enabled
 _disclosure.text="%s 自动照料 · %s"%[prefix,summary]
 if not _body.visible:return
 _refresh_dispatch(state,enabled)
 var irrigation: Dictionary=Farm.irrigation_status(_section)
 var net: Dictionary=Farm.irrigation_network_state(_section)
 _refresh_irrigation(state,irrigation,net)
 _refresh_upgrade(net,bool(irrigation.get("installed",false)))
 _refresh_receipts()
 var covered:=0
 for index: int in Layout.field_plots(section):
  if Farm.construction.plot_open(index):covered+=1
 for i in ROWS.size():
  var count:=int(state.get(ROWS[i][0]+"_count",0))
  _counts[i].text="%s %d"%[["待浇","可收","可播","待护"][i],count]
  _gauges[i].max_value=maxi(1,covered)
  _gauges[i].value=count
 var full:=enabled==(4 if Farm.automation.level(section)==2 else 3)
 _rotation.text="关闭全部" if full else "联动作业"
 _rotation.tooltip_text="关闭本区全部作业" if full else "启用本区灌溉、收获与原种补播，二级工位同时巡护。保留手动接手和阀门状态。"
 _coverage.text="本区开垦范围 · 覆盖 %d 畦 · 库存 %d 颗种子"%[covered,Farm.seeds]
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

# Read the domain snapshot only. This answers "if this job is picked here";
# it is neither a guarantee of scheduler order nor a record of finished work.
func _refresh_dispatch(state:Dictionary,enabled:int) -> void:
 var ready:=0
 var blockers:=PackedStringArray()
 for spec:Array in ROWS:
  var kind:String=spec[0]
  var code:=str(state.get(kind+"_code",""))
  var on:=bool(state.get(kind,false))
  var line:Label=_batches[kind]
  line.hide()
  line.text=""
  if not on:continue
  # Ready beds can coexist with disconnected/seed-starved beds in the same
  # job. Use exact counts from the domain instead of repeating its headline.
  var problems:Dictionary=state.get(kind+"_fixable",{})
  if code not in ["manual_hold","paused","save_blocked","resume_wait","write_retry"]:
   for cause:String in MIXED_BLOCKERS:
    var count:=int(problems.get(cause,0))
    if count>0:blockers.append("%d 畦%s"%[count,MIXED_BLOCKERS[cause]])
   if FIXABLE.has(code) and not problems.has(code) and str(FIXABLE[code]) not in blockers:
    blockers.append(str(FIXABLE[code]))
  if code!="ready" or not state.get(kind+"_available",false):continue
  var batch:Dictionary=Farm.automation.preview_batch(_section,kind)
  if str(batch.get("code",""))!="ready" or batch.get("indices",[]).is_empty():continue
  var beds:=PackedStringArray()
  for i:int in batch.indices:beds.append(str(i+1))
  ready+=1
  line.text="若轮到本项：第 %s 畦"%("、".join(beds))
  if kind=="sow":line.text+=" · 耗种 %d 颗"%int(batch.seed_cost)
  line.show()
 _dispatch_summary.text="已启用 %d 项 · 可排班 %d 项"%[enabled,ready]
 if ready>0:_dispatch_summary.text+=" · 全田共享派工间隔"
 var block:=str(state.get("water_code",""))
 if block=="manual_hold":_dispatch_summary.text+=" · 正由你接手"
 elif block=="paused":_dispatch_summary.text+=" · 游戏已暂停"
 elif block=="save_blocked":_dispatch_summary.text+=" · 存档不可写，暂不派工"
 elif block=="resume_wait":_dispatch_summary.text+=" · 恢复后等待检查"
 elif not blockers.is_empty():_dispatch_summary.text+="\n待处理："+"、".join(blockers)
 elif enabled==0:_dispatch_summary.text+=" · 勾选后才会工作"
 elif ready==0:_dispatch_summary.text+=" · 等待作业条件"
 _dispatch_summary.tooltip_text="可排班是此刻符合条件的工种数，不是排队顺序。所有田区共享作业间隔。完成并入账的结果见「最近完成」。"

func _refresh_irrigation(automation: Dictionary,state: Dictionary,net: Dictionary) -> void:
 var built:=bool(state.get("installed",false))
 var own:=bool(net.get("active",false))
 var opened:=bool(state.get("open",false))
 _irrigation_action.text="进入铺管模式"
 _irrigation_action.disabled=not bool(net.get("editable",false))
 _irrigation_action.tooltip_text="打开田区俯视图；进入和查看都免费，放下零件时才扣金币。"
 _valve_action.visible=built
 _valve_action.disabled=not bool(state.get("can_toggle",false))
 _valve_action.text="关闭阀门" if opened else "打开阀门"
 _irrigation_heading.text="自铺管网" if own else ("原有喷灌支管" if built else "田间铺管")
 if built:_irrigation_heading.text+=" · 阀门已%s"%("开" if opened else "关")
 if own:
  var total:=int(net.get("nozzles",[]).size())
  var wet:=int(net.get("wet",[]).size())
  _irrigation_reason.text="接水喷头 %d/%d · 管线覆盖 %d 畦"%[wet,total,wet]
  if total>wet:_irrigation_reason.text+=" · %d 个未接通进水口"%(total-wet)
 elif built:
  _irrigation_reason.text="第一件自铺零件落地后，原有支管会被替换，新阀门默认关闭。"
 else:
  _irrigation_reason.text="从进水口逐格铺管，在田畦接口安装喷头。"
 if _irrigation_action.disabled:
  _irrigation_reason.text+=" · "+str(state.get("reason","目前无法施工"))
 if not built:
  _irrigation_tip.text="进入免费 · 每段管 %d 金币 · 喷头 %d 金币。未铺管时仍可用喷灌车。"%[int(net.get("pipe_cost",6)),int(net.get("nozzle_cost",8))]
 elif not opened:
  _irrigation_tip.text="关阀停灌，不改自动浇水勾选。开阀并启用自动浇水后才会调度。"
 elif not automation.get("water",false):
  _irrigation_tip.text="阀门已打开；请启用上方「自动浇水」，才会调度喷灌。"
 elif automation.get("manual_hold",false):
  _irrigation_tip.text="阀门已打开；本区正由你手动接手，恢复后才会自动调度。"
 elif automation.get("water_code","") in ["save_blocked","paused","resume_wait","write_retry"]:
  _irrigation_tip.text="调度状态 · "+str(automation.water_reason)
 elif own and net.get("wet",[]).is_empty():
  _irrigation_tip.text="阀门已开，但还没有接水喷头；请在畦边装喷头并接回进水口。"
 else:
  _irrigation_tip.text="阀门已开 · "+str(automation.water_reason)

func _open_pipe_editor() -> void:
 if not Farm.fields.is_open(_section):return
 var game:=_hud.get_parent()
 if not game.has_method("open_pipe_editor"):return
 _hud.close_modals()
 if not game.open_pipe_editor(_section):
  _hud.field_ui.open_fields(_section)
  _irrigation_error.text="暂时不能进入铺管模式；田区和金币没有更改。"
  _irrigation_error.show()

func _toggle_valve() -> void:
 var state: Dictionary=Farm.irrigation_status(_section)
 if not state.get("can_toggle",false):return
 var saved: bool=Farm.set_irrigation_valve(_section,not state.open)
 _irrigation_error.text="阀门未能保存，原来的设置没有更改。"
 _irrigation_error.visible=not saved
 refresh_section(_section)

func _set_expanded(expanded: bool) -> void:
 _body.visible=expanded
 refresh_section(_section)

func _toggle_rotation()->void:
 var snapshot:Dictionary=Farm.automation_status(_section)
 var full:bool=snapshot.water and snapshot.harvest and snapshot.sow and (Farm.automation.level(_section)<2 or snapshot.care)
 var saved:bool=Farm.automation.set_rotation(_section,not full)
 _error.text="联动方案未保存，已保留原设置。"
 _error.visible=not saved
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
   "care":
    var actions:=PackedStringArray()
    if "weed" in receipt.get("resolved",[]):actions.append("除草")
    if "pest" in receipt.get("resolved",[]):actions.append("除虫")
    result="巡护第 %d 畦"%[int(receipt.plots[0])+1]
    if not actions.is_empty():result+=" · 已"+"、".join(actions)
   "harvest":
    result="已收获 %d 畦 · %s × %d，已入库存"%[count,crop,int(receipt.amount)] if count>1 else "已收获%s × %d，已入库存"%[crop,int(receipt.amount)]
   "sow":
    result="已补种 %d 畦 · %s，耗种子 %d 颗"%[count,crop,int(receipt.seeds_spent)] if count>1 else "已补种%s，耗种子 %d 颗"%[crop,int(receipt.seeds_spent)]
  lines.append("第 %d 天 %02d:%02d · %s"%[int(receipt.day),floori(float(minute)/60.0),minute%60,result])
 _receipt_label.text="本区还没有自动作业完成。" if lines.is_empty() else "\n".join(lines)
