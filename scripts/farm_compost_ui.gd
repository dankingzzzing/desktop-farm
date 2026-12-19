extends PanelContainer
## The field sheet shows durable stock and exact transaction guards. It owns
## no timers, resources or game rules; the farm commits each action.
const Paper:=preload("res://scripts/ledger_paper.gd")
var _hud:CanvasLayer
var _body:VBoxContainer
var _toggle:Button
var _stock:Label
var _stage:Label
var _hint:Label
var _gauge:ProgressBar
var _start:Button
var _collect:Button
var _pens:GridContainer
var _pen_buttons:Dictionary[String,Button]={}

func build(hud:CanvasLayer) -> void:
 _hud=hud
 name="FarmCompostCard"
 add_theme_stylebox_override("panel",Paper.sheet(Paper.LINEN,13,9))
 var content:=VBoxContainer.new()
 content.add_theme_constant_override("separation",9)
 add_child(content)
 var header:=HBoxContainer.new()
 header.add_theme_constant_override("separation",8)
 content.add_child(header)
 _toggle=Paper.button(hud.button(header,"有机堆肥",_toggle_body,"leaf",Vector2(152,36)))
 _toggle.name="FarmCompostToggle"
 _toggle.toggle_mode=true
 _toggle.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
 _stock=hud.text(header,"",16,Paper.INK)
 _stock.name="FarmCompostStock"
 _stock.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 _stock.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 _stock.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 _body=VBoxContainer.new()
 _body.add_theme_constant_override("separation",8)
 content.add_child(_body)
 _stage=hud.text(_body,"",17,Paper.INK)
 _stage.name="FarmCompostStage"
 _stage.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _gauge=Paper.meter()
 _gauge.name="FarmCompostProgress"
 _gauge.accessibility_name="堆肥发酵进度"
 _body.add_child(_gauge)
 var jobs:=HBoxContainer.new()
 jobs.add_theme_constant_override("separation",8)
 _body.add_child(jobs)
 _start=Paper.button(hud.button(jobs,"开始发酵",_start_compost,"",Vector2(168,36)),true)
 _start.name="StartFarmCompost"
 _collect=Paper.button(hud.button(jobs,"收取肥料",_collect_compost,"",Vector2(168,36)))
 _collect.name="CollectFarmCompost"
 _hint=hud.text(_body,"",15,Paper.MUTED)
 _hint.name="FarmCompostHint"
 _hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _pens=GridContainer.new()
 _pens.columns=2
 _pens.add_theme_constant_override("h_separation",8)
 _pens.add_theme_constant_override("v_separation",6)
 _body.add_child(_pens)
 _toggle_body()

func _toggle_body() -> void:
 _body.visible=_toggle.button_pressed
 _toggle.text="收起堆肥" if _body.visible else "有机堆肥"
 _toggle.accessibility_name="收起有机堆肥工具" if _body.visible else "展开有机堆肥工具"
 refresh()

func refresh() -> void:
 var state:Dictionary=Farm.compost_status()
 _stock.text="粪料 %d/%d · 堆肥 %d/%d"%[state.manure,state.manure_cap,state.fertilizer,state.fertilizer_cap]
 if state.ready:_stock.text+=" · 可收取"
 if not _body.visible:return
 var duration:=float(state.duration)
 var remaining:=float(state.remaining)
 _gauge.visible=bool(state.active) and not bool(state.ready)
 _gauge.max_value=maxf(1.,duration)
 _gauge.value=clampf(duration-remaining,0.,duration)
 _start.text="投料 %d 份 · 开始发酵"%int(state.cost)
 _collect.text="收取堆肥 ×%d"%int(state.batch)
 _start.disabled=not bool(state.can_start)
 _collect.disabled=not bool(state.can_collect)
 _start.tooltip_text=str(state.get("start_reason",""))
 _collect.tooltip_text=str(state.get("collect_reason",""))
 if state.ready:
  _stage.text="发酵完成 · %d 份堆肥待收取"%int(state.batch)
  _hint.text=str(state.get("collect_reason",""))
 elif state.active:
  _stage.text="发酵中 · 约剩 %d 秒"%ceili(remaining)
  _hint.text="仅在线且未暂停时发酵，与鸡蛋、牛奶等产物分开。"
 else:
  _stage.text="收集畜舍粪料 → 发酵 → 给生长中的作物施肥"
  _hint.text=str(state.get("start_reason",""))
 if _hint.text.is_empty():_hint.text="到田区点击一畦生长中的作物，使用一份堆肥。"
 for pen:Dictionary in state.pens:
  var key:=str(pen.key)
  if not _pen_buttons.has(key):
   var button:=Paper.button(_hud.button(_pens,"",_collect_manure.bind(key),"",Vector2(0,36)))
   button.name="CollectManure_"+key
   button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
   _pen_buttons[key]=button
  var button:=_pen_buttons[key]
  button.text=("%s · 收粪 ×%d"%[pen.name,pen.ready]) if int(pen.ready)>0 else ("%s · 积攒中"%pen.name if int(pen.occupants)>0 else "%s · 暂无产出"%pen.name)
  button.disabled=not bool(pen.can_collect)
  button.tooltip_text=str(pen.get("reason",""))

func _collect_manure(pen:String) -> void:
 Farm.collect_manure(pen)
 refresh()

func _start_compost() -> void:
 Farm.start_compost()
 refresh()

func _collect_compost() -> void:
 Farm.collect_compost()
 refresh()
