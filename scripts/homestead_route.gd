extends VBoxContainer

# Preview one possible order. Nothing here reserves materials or starts a job.
const Rules:=preload("res://scripts/homestead_buildings.gd")
const INK:=Color("384f44")
const SOFT:=Color("586e5d")
const RUST:=Color("925033")
const UNITS:={"coins":"金币","wood":"木料","stone":"石料"}
# Point out changes that can actually be found in the world, separately from perks.
const SCENERY:={
 "house":["帆布营地换成杉木小屋。","门廊加深，有布檐与暖灯。","侧面增加带窗工作厢，后侧能看见拱形采光顶。"],
 "fields":["试种田扩为六畦，田边添木围与浅渠。","两道水渠接入十二畦，检修窗中的叶轮随水流转动。","蓄水塔把两道水渠接起来，开一道闸能看见两侧流量叶轮联动。"],
 "coop":["鸡院里有了屋顶、木墙和鸡窝。","外侧能看到集蛋柜，屋脊加通风结构。","鸡舍加盖保温育雏间，入口两侧束起保温帘。"],
 "warehouse":["露天收货点换成木板仓库，旁边就是木石堆场。","装货区加深，房前雨棚下有滑轮轨道。","侧面新增分拣厢，折线天窗可以远远认出。"],
 "barns":["牧圈添各自的避雨棚。","畜舍增加干草与饲料设施，圈边有集中添料的粮台。","各牧圈新添高位水罐和供水管，往下接到饮水槽。"],
 "kitchen":["木棚内是看得见支架和灶具的开放备菜台。","砖拱柴炉成了热厨的中心，旁边有出餐台。","走上前台，能看到双层铜炉、青瓷架和四格餐盘柜。"],
 "mill":["木磨坊里有磨盘与投粮处。","磨坊新增连轴轮，真正投料时才能看到它转动。","磨坊旁加高粮塔，出粉区和储粮区分开。"]
}

static func plan(rules: Rules,site: String,target: int) -> Dictionary:
 var levels: Dictionary=rules.data()["levels"].duplicate()
 var paid:=rules.active_job()
 if not paid.is_empty():levels[paid.id]=paid.target
 var steps: Array[Dictionary]=[]
 _append_steps(rules,levels,site,target,steps)
 var total:={"coins":0,"wood":0,"stone":0}
 for step in steps:
  for key in UNITS:total[key]+=int(step.quote[key])
 return {"steps":steps,"total":total}

static func _append_steps(rules: Rules,levels: Dictionary,id: String,target: int,steps: Array[Dictionary]) -> void:
 while int(levels[id])<target:
  var tier:=int(levels[id])+1
  var needs: Dictionary=Rules.SITES[id].stages[tier-1].needs
  for prerequisite in needs:
   _append_steps(rules,levels,prerequisite,needs[prerequisite],steps)
  # Prices depend on the number of sites built, including earlier prerequisites.
  steps.append({"site":id,"tier":tier,"quote":Rules.quote_for(id,levels),
   "blueprint":rules.missing_blueprint(id,tier)})
  levels[id]=tier

var _hud: CanvasLayer
var _site:=""
var _target:=0
var _targets: Array[Button]=[]
var _perk: Label
var _look: Label
var _order: Label
var _rows: VBoxContainer
var _total: Array[Label]
var _budget: Dictionary={}
var _balance: Label
var _action: Button
var _campaign: Button
var _first:=""
var _stamp:=""

func build(hud: CanvasLayer,go_site: Callable) -> void:
 _hud=hud
 name="UpgradeRoute"
 add_theme_constant_override("separation",6)
 var goals:=HBoxContainer.new()
 goals.add_theme_constant_override("separation",7)
 add_child(goals)
 for i in Rules.SITES["house"].stages.size():
  var b: Button=_hud.button(goals,"",_choose.bind(i+1),"",Vector2(0,44))
  b.name="RouteGoal_%d"%(i+1)
  b.toggle_mode=true
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  _targets.append(b)
 _perk=_hud.text(self,"",18,INK)
 _perk.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _perk.custom_minimum_size.y=25
 _look=_hud.text(self,"",15,SOFT)
 _look.name="UpgradeScenery"
 _look.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var header:=_line(self,SOFT,Color("ebe7d3"))
 _order=header[0]
 for i in UNITS.size():header[i+1].text=UNITS.values()[i]
 _rows=VBoxContainer.new()
 _rows.size_flags_vertical=Control.SIZE_EXPAND_FILL
 _rows.add_theme_constant_override("separation",0)
 add_child(_rows)
 _total=_line(self,INK,Color("e4ebd5"))
 _total[0].text="预计还需"
 _balance=_hud.text(self,"",17,RUST)
 _balance.name="UpgradeShortfall"
 var buttons:=HBoxContainer.new()
 buttons.add_theme_constant_override("separation",10)
 add_child(buttons)
 _campaign=_hud.button(buttons,"查图纸 · 溪谷复兴",func():_hud.journal_ui.open_campaign(),"",Vector2(200,45))
 _campaign.name="RouteBlueprint"
 _action=_hud.button(buttons,"",func():go_site.call(_first),"",Vector2(230,45))
 _action.name="RouteFirstStep"
 _action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hide()

func _line(parent: Control,color: Color,fill: Color=Color.TRANSPARENT) -> Array[Label]:
 var strip:=HBoxContainer.new()
 strip.add_theme_constant_override("separation",5)
 var wrapper:=PanelContainer.new()
 var frame:=StyleBoxFlat.new()
 frame.bg_color=fill
 frame.set_corner_radius_all(5)
 frame.content_margin_left=9
 frame.content_margin_right=9
 wrapper.add_theme_stylebox_override("panel",frame)
 parent.add_child(wrapper)
 wrapper.add_child(strip)
 var cells: Array[Label]=[]
 for i in 4:
  var cell: Label=_hud.text(strip,"",17,color)
  cell.custom_minimum_size=Vector2(290 if i==0 else 83,25)
  cell.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  if i==0:cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  else:cell.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  cells.append(cell)
 return cells

func _choose(tier: int) -> void:
 _target=tier
 refresh(_site)

func refresh(site: String) -> void:
 var rules=Farm.construction
 if _site!=site:
  _site=site
  _target=rules.max_level(site)
 var job: Dictionary=rules.active_job()
 var stamp:=str([site,_target,rules.data().levels,job.get("id",""),job.get("target",0),
  rules.awaiting_materials(),rules.data().established,Farm.campaign.chapter()])
 for i in _targets.size():_targets[i].set_pressed_no_signal(i+1==_target)
 if _stamp!=stamp:
  _stamp=stamp
  _draw_steps(rules,plan(rules,site,_target),job)
  _hud.call_deferred("_fit_layout")
 # Inventory changes alone should not rebuild the table.
 var missing:=PackedStringArray()
 for i in UNITS.size():
  var key: String=UNITS.keys()[i]
  var quantity: int=Farm.coins if key=="coins" else rules.stock(key)
  var gap:=int(_budget[key])-quantity
  if gap>0:missing.append("%s %d"%[UNITS[key],gap])
 _balance.text="还差   "+"   ·   ".join(missing) if not missing.is_empty() else "当前库存可覆盖这条路线的工程预算"
 _balance.add_theme_color_override("font_color",RUST if not missing.is_empty() else INK)

func _draw_steps(rules: Rules,preview: Dictionary,job: Dictionary) -> void:
 for i in _targets.size():
  _targets[i].text="Lv.%d  %s"%[i+1,rules.stage_name(_site,i+1)]
 var built:=rules.level(_site)>=_target
 _perk.text=("已建 · " if built else "目标 · ")+String(Rules.SITES[_site].stages[_target-1].perk)
 _look.text=("实景 · " if built else "建成后 · ")+String(SCENERY[_site][_target-1])
 for row in _rows.get_children():
  _rows.remove_child(row)
  row.queue_free()
 _order.text="施工顺序  ·  %d 项"%preview.steps.size()
 _campaign.hide()
 for i in preview.steps.size():
  var step: Dictionary=preview.steps[i]
  var cells:=_line(_rows,INK if step.site==_site else SOFT,Color("f1ecdc") if i%2 else Color.TRANSPARENT)
  cells[0].text="%02d   %s"%[i+1,step.quote.name]
  if not step.blueprint.is_empty():
   cells[0].text+="  ·  缺"+String(step.blueprint)
   cells[0].add_theme_color_override("font_color",RUST)
   _campaign.show()
  for k in UNITS.size():cells[k+1].text=str(step.quote[UNITS.keys()[k]])
 _budget=preview.total
 for k in UNITS.size():_total[k+1].text=str(_budget[UNITS.keys()[k]])
 _balance.visible=not preview.steps.is_empty()
 _action.visible=not built
 if built:
  _hud.text(_rows,"这一级已建好，没有待付工程。",18,INK)
  _order.text="已达目标"
 elif not job.is_empty():
  _first=job.id
  _order.text="%s%s  ·  已付"%[rules.stage_name(job.id,job.target),"等交建材" if rules.awaiting_materials() else "施工中"]
  _action.text="看当前工程 · "+rules.site_name(_first)
  if preview.steps.is_empty():_hud.text(_rows,"目标工程已付费，无需追加预算。",18,INK)
 else:
  _first=preview.steps[0].site
  _action.text="看第一步 · "+rules.site_name(_first)
