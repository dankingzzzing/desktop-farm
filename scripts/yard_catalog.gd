extends RefCounted

const Yard=preload("res://scripts/farm_yard.gd")
const GREEN:=Color("316756")
const MUTED:=Color("657662")
const RUST:=Color("a45834")
var ui: PanelContainer
var hud: CanvasLayer
var content: VBoxContainer
var scroll: ScrollContainer
var status: Label
var wallet: Label
var tabs: Array[Button]=[]
var summary: Label
var theme_key:=""
var edits: HBoxContainer
var undo: Button
var redo: Button

func _row(parent: Node) -> HBoxContainer:
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",8)
 parent.add_child(row)
 return row

func _text(parent: Node,value: String,size: int=17,color: Color=MUTED) -> Label:
 var label: Label=hud.text(parent,value,size,color)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 return label

func _button(parent: Node,value: String,callback: Callable,selected: bool=false,height: float=47.) -> Button:
 var button: Button=hud.button(parent,value,callback,"",Vector2(0,height))
 button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 button.add_theme_font_size_override("font_size",18)
 for label in ["normal","hover","pressed","disabled"]:
  var bg:=Color("edf1de") if selected else Color("fff9eb")
  if label=="hover":bg=Color("e3eed8")
  if label=="pressed":bg=Color("d9eac9")
  if selected and label!="disabled":bg=GREEN.lightened(.06 if label=="hover" else 0.)
  var style: StyleBoxFlat=hud.style(bg,11,GREEN if selected else Color("dadac2"))
  style.shadow_size=0
  style.content_margin_top=7.
  style.content_margin_bottom=7.
  style.content_margin_left=7.
  style.content_margin_right=7.
  button.add_theme_stylebox_override(label,style)
 for key in ["font_color","font_hover_color","font_pressed_color"]:
  button.add_theme_color_override(key,Color("fff7da") if selected else GREEN)
 return button

func build(panel: PanelContainer) -> void:
 ui=panel
 hud=ui.game.hud
 var page:=VBoxContainer.new()
 page.add_theme_constant_override("separation",13)
 ui.add_child(page)
 var top:=_row(page)
 hud.icon(top,"leaf",30)
 var title: Label=hud.text(top,"庭院工坊",28,GREEN)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hud.icon(top,"coin",24)
 wallet=hud.text(top,"",22,RUST)
 hud.button(top,"",ui.editor.close,"close",Vector2(40,40)).name="ExitGardenStudio"
 var nav:=_row(page)
 tabs.resize(6)
 for i in [0,1,5,2,4,3]:
  var button:=_button(nav,["铺路","摆设","精修","迎客","花房","图纸"][i],ui.switch.bind(i),false,45)
  button.name="GardenTab%d"%i
  tabs[i]=button
 summary=_text(page,"",19,GREEN)
 scroll=ScrollContainer.new()
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 scroll.mouse_filter=Control.MOUSE_FILTER_STOP
 page.add_child(scroll)
 content=VBoxContainer.new()
 content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 content.add_theme_constant_override("separation",10)
 scroll.add_child(content)
 edits=_row(page)
 undo=_button(edits,"撤销  Ctrl+Z",ui.replay.bind(false),false,39)
 redo=_button(edits,"重做  Ctrl+Y",ui.replay.bind(true),false,39)
 var bottom: PanelContainer=hud.panel(page)
 var band: StyleBoxFlat=hud.style(Color("edf1dc"),11,Color("dae2c9"))
 band.shadow_size=0
 bottom.add_theme_stylebox_override("panel",band)
 status=_text(bottom,"",17,GREEN)
 status.custom_minimum_size.y=47
 status.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 var tools:=_row(page)
 _button(tools,"移动建筑  F9",ui.stop,false,42)
 _button(tools,"退出  G",ui.editor.close,false,42)

func refresh() -> void:
 wallet.text=str(Farm.coins)
 edits.visible=ui.sketch.slot=="" and ui.tab in [0,1,4,5] and not (ui.history.is_empty() and ui.future.is_empty())
 undo.disabled=ui.history.is_empty()
 redo.disabled=ui.future.is_empty()
 undo.tooltip_text="" if undo.disabled else "撤销"+ui.history.back().label
 redo.tooltip_text="" if redo.disabled else "重做"+ui.future.back().label
 for i in tabs.size():
  var active: bool=i==ui.tab
  var b: Button=tabs[i]
  var frame:=b.get_theme_stylebox("normal") as StyleBoxFlat
  frame.bg_color=GREEN if active else Color("fff9eb")
  b.add_theme_color_override("font_color",Color("fff9eb") if active else GREEN)
  b.add_theme_color_override("font_hover_color",GREEN)
  b.add_theme_color_override("font_pressed_color",GREEN)
 for child in content.get_children():
  content.remove_child(child)
  child.queue_free()
 if ui.tab in [0,1]:
  var sites:=_row(content)
  _button(sites,"主街",ui.focus.bind(Vector2(-.4,.8),12.),false,39.)
  _button(sites,"南坡空地",ui.focus.bind(Vector2(-.5,14.),11.),false,39.)
  _button(sites,"北院",ui.focus.bind(Vector2(3.,-15.1),10.),false,39.)
 match ui.tab:
  0:_roads()
  1:_decor()
  2:_finishes()
  3:_guests()
  4:_flowers()
  5:_plans()

# Draw directly into each card. No second 3D camera or extra models.
func _diagram(parent: Control,plot: Dictionary,large: bool=false) -> void:
 var map:=Control.new()
 map.name="GardenDiagram"
 map.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent.add_child(map)
 if large:map.custom_minimum_size=Vector2(0,180)
 else:
  map.position=Vector2(8,8)
  map.size=Vector2(60,60)
 map.draw.connect(_draw_diagram.bind(map,plot))

func _draw_diagram(map: Control,plot: Dictionary) -> void:
 var bounds:=Rect2(Vector2(-.5,-.5),Vector2.ONE)
 for at in plot.paths:bounds=bounds.merge(Rect2(Vector2(at)-Vector2.ONE*.5,Vector2.ONE))
 for row in plot.items:
  var p:=Vector2(row.x,row.z)/Yard.TILE
  bounds=bounds.merge(Rect2(p-Vector2.ONE*.7,Vector2.ONE*1.4))
 var factor:=minf((map.size.x-8.)/bounds.size.x,(map.size.y-8.)/bounds.size.y)
 var origin:=map.size*.5-bounds.get_center()*factor
 var bg:=StyleBoxFlat.new()
 bg.bg_color=Color("e3ebce")
 bg.set_corner_radius_all(7)
 map.draw_style_box(bg,Rect2(Vector2.ZERO,map.size))
 for at in plot.paths:
  var rect:=Rect2(origin+(Vector2(at)-Vector2.ONE*.5)*factor,Vector2.ONE*factor)
  var tint: Color=Yard.PAVING[plot.paths[at]].color
  map.draw_rect(rect,tint.darkened(.23))
  map.draw_rect(rect.grow(-minf(1.,factor*.1)),tint)
 for row in plot.items:
  var pos:=origin+Vector2(row.x,row.z)*factor/Yard.TILE
  var radius:=clampf(float(Farm.journey.DECOR[row.key].radius)*factor,1.65,factor*.65)
  var tint: Color=Color("569460")
  match row.key:
   "lamp":tint=Color("ffca56")
   "flowers","garland","porch_trough":tint=Color("df7b92")
   "fountain":tint=Color("68bfcc")
   "bench","barrel","cart","crate","wood","watch":tint=Color("b97a4e")
  map.draw_circle(pos,radius,Color("435947"),true,-1.,true)
  map.draw_circle(pos,radius*.77,tint,true,-1.,true)
  if radius>=4.:map.draw_circle(pos-Vector2.ONE*radius*.24,radius*.26,tint.lightened(.45),true,-1.,true)

func _plans() -> void:
 if ui.sketch.slot!="":
  _sketch()
  return
 var stamp: RefCounted=ui.stamp
 var plan: Dictionary=Yard.Plans.layout(Farm.yard,stamp.design,Vector2i.ZERO,0)
 summary.text="%s    ·    %d 格路面    %d 件摆设"%[Yard.Plans.title(stamp.design),plan.paths.size(),plan.items.size()]
 if ui.deleting:
  _diagram(content,plan,true)
  _text(content,"确定删除「%s」？图纸无法恢复，不涉及金币和已建成的景观。"%Yard.Plans.title(stamp.design),17,RUST)
  _button(content,"保留图纸  Esc",ui.cancel_action,true)
  _button(content,"确认删除图纸",ui.confirm_delete).name="ConfirmDeletePlan"
  return
 var custom: bool=stamp.design in Yard.Plans.SLOTS
 var mode:=_row(content)
 _button(mode,"推荐图纸",ui.select_plan.bind("walk"),not custom,39).name="DefaultPlans"
 var free: String=""
 for key in Yard.Plans.SLOTS:
  if not Farm.yard.state().plans.has(key):
   free=key
   break
 if Farm.yard.state().plans.is_empty():
  _button(mode,"＋ 框选存图",ui.begin_sketch.bind(free),false,39).name="NewPlan"
 else:
  _button(mode,"我的图纸",ui.select_plan.bind(Farm.yard.state().plans.keys()[0]),custom,39).name="MyPlans"
 if custom:
  var grid:=_grid()
  for key in Yard.Plans.SLOTS:
   if not Farm.yard.state().plans.has(key):continue
   var plot: Dictionary=Yard.Plans.layout(Farm.yard,key,Vector2i.ZERO,0)
   var card:=_button(grid,"图纸 %d\n%d 金币"%[Yard.Plans.SLOTS.find(key)+1,plot.cost],ui.select_plan.bind(key),stamp.design==key,76)
   card.name="Plan_"+key
   card.add_theme_font_size_override("font_size",16)
   for state in ["normal","hover","pressed","disabled"]:card.get_theme_stylebox(state).content_margin_left=68.
   _diagram(card,plot)
  if free!="":_button(grid,"＋ 框选新图纸",ui.begin_sketch.bind(free),false,76).name="NewPlan"
  var edit:=_row(content)
  _button(edit,"重录选中图纸",ui.begin_sketch.bind(stamp.design),false,37).name="Replace_"+stamp.design
  _button(edit,"删除选中图纸",ui.request_delete,false,37).name="DeleteGardenPlan"
 else:
  for key in Yard.Plans.DESIGNS:
   var spec: Dictionary=Yard.Plans.DESIGNS[key]
   var cost: int=Yard.Plans.layout(Farm.yard,key,Vector2i.ZERO,0).cost
   _button(content,"%s     ·     %d 金币"%[spec.name,cost],ui.select_plan.bind(key),stamp.design==key,40).name="Plan_"+key
   if stamp.design==key:_text(content,spec.detail,16)
 var row:=_row(content)
 _button(row,"换一处" if stamp.pinned else "找空地",stamp.suggest.bind(ui)).name="FindPlanSite"
 _button(row,"旋转  R",ui.turn_plan)
 _button(row,"取消选址",ui.cancel_action).disabled=not stamp.pinned
 var build:=_button(content,"确认建造  ·  %d 金币"%plan.cost,ui.confirm_plan,true,54)
 build.name="BuildGardenPlan"
 build.disabled=not stamp.pinned or stamp.problem!=""
 _text(content,"中键平移   ·   滚轮缩放   ·   回车确认",16)

func _sketch() -> void:
 var sketch: RefCounted=ui.sketch
 var replacing: bool=Farm.yard.state().plans.has(sketch.slot)
 summary.text="框选布局    ·    "+Yard.Plans.title(sketch.slot)
 _text(content,"在农场上拖出矩形，或先后点选两个对角。再次框选可调整范围。")
 _text(content,"记录自铺路面、摆件位置与朝向。花房和固定建筑不收录。",16)
 _text(content,"上限 15 × 15 格，含 96 格路面、16 件摆设。",16)
 if sketch.ready:
  var draft: Dictionary=sketch.draft
  if draft.has("error"):_text(content,draft.error,18,RUST)
  else:
   _heading("本次收录")
   _text(content,"%d 格路面    ·    %d 件摆设"%[draft.tiles.size(),draft.items.size()],19,GREEN)
   var cost:=0
   for tile in draft.tiles:cost+=Yard.PAVING[tile[2]].price
   for item in draft.items:cost+=Farm.journey.DECOR[item[0]].price
   _text(content,"复建费用  ·  %d 金币"%cost,18,GREEN)
 if replacing:_text(content,"保存会覆盖此位置的旧图纸，已建成的庭院不受影响。",16,RUST)
 var save:=_button(content,"确认覆盖图纸" if replacing else "免费保存图纸",ui.save_sketch,true)
 save.name="SaveGardenPlan"
 save.disabled=not sketch.ready or sketch.draft.has("error")
 _button(content,"取消框选  Esc",ui.cancel_action)
 _text(content,"中键平移   ·   滚轮缩放   ·   右键取消",16)

func _roads() -> void:
 summary.text="自铺道路    %d / %d 格"%[Farm.yard.cells.size(),Yard.MAX_ROADS]
 var widths:=_row(content)
 var names:=["小径 0.75m","步道 1.5m","主街 2.25m"]
 for i in names.size():
  var width_button:=_button(widths,names[i],ui.brush_width.bind(i+1),ui.road_width==i+1,40)
  width_button.name="RoadWidth%d"%(i+1)
 var mode:=_row(content)
 _button(mode,"自由绘制",_route.bind(false),not ui.automatic,40)
 _button(mode,"自动绕行",_route.bind(true),ui.automatic,40)
 var help: String="拖到终点，按所选路宽绕开障碍。" if ui.automatic else "左键沿地面画路，松手整笔施工。"
 if ui.tool=="":help="按住左键擦除，只收起经过的路面。"
 _text(content,help+"红色表示有冲突，右键取消这笔规划。")
 for id in Yard.PAVING:
  var spec: Dictionary=Yard.PAVING[id]
  var row:=_row(content)
  var sample:=Panel.new()
  sample.custom_minimum_size=Vector2(49,52)
  sample.add_theme_stylebox_override("panel",hud.style(spec.color,10,spec.color.darkened(.12)))
  row.add_child(sample)
  var button:=_button(row,"%s     %d 金币 / 格"%[spec.name,spec.price],ui.choose.bind(id),ui.tool==id,54.)
  button.name="Pave_"+id
  button.tooltip_text=str(spec.get("note",""))
  if ui.tool==id and spec.has("note"):_text(content,spec.note,15)
 var edit:=_row(content)
 _button(edit,"收起路面",ui.choose.bind(""),ui.tool=="")
 _text(content,"换材只结算差价，收起全额返还。退出工坊前可撤销最近 30 笔铺路、摆设和图纸施工。",16)
 _heading("小路通向哪里")
 _text(content,"在自铺道路上步行提速 15%。连续铺好 5 格、摆好 2 种装饰，就能开始接待邻居。")
 if Farm.yard.review().rank==0:_button(content,"试摆迎客花径  ·  40 金币",_starter)
 _text(content,"中键拖动画面   ·   滚轮缩放   ·   Q / E 转向",15)

func _starter() -> void:
 ui.switch(5)
 ui.select_plan("walk")

func _route(enabled: bool) -> void:
 ui.automatic=enabled
 if ui.tool=="":ui.choose("stone")
 else:refresh()

func _heading(value: String) -> void:
 var line:=HSeparator.new()
 content.add_child(line)
 hud.text(content,value,21,GREEN)

func _grid() -> GridContainer:
 var grid:=GridContainer.new()
 grid.columns=2
 grid.add_theme_constant_override("v_separation",7)
 grid.add_theme_constant_override("h_separation",7)
 content.add_child(grid)
 return grid

func _decor() -> void:
 summary.text="牧场 Lv.%d    ·    已摆放 %d / %d 件"%[Farm.journey.level(),Farm.progress_data.decor.size(),Yard.MAX_DECOR]
 var actions:=_row(content)
 _button(actions,"挪动",ui.choose.bind("move"),ui.tool=="move" or ui.moving>=0)
 _button(actions,"收起退款",ui.choose.bind("sell"),ui.tool=="sell")
 _button(actions,"旋转  R",_rotate).disabled=not Farm.journey.DECOR.has(ui.tool)
 _text(content,"点击空地连续摆放。选「挪动」后点已有摆件，再点新位置。右键取消，收起全额退款。",16)
 var grid:=_grid()
 for key in Farm.journey.DECOR:
  if key=="glasshouse":continue
  var spec: Dictionary=Farm.journey.DECOR[key]
  var locked: bool=Farm.journey.level()<spec.level
  var price: String="Lv.%d 解锁"%spec.level if locked else "%d 金币"%spec.price
  if int(spec.get("blooms",0))>Farm.yard.nursery.total():
   locked=true
   price="收花 %d 束解锁"%spec.blooms
  var b:=_button(grid,spec.name+"\n"+price,ui.choose.bind(key),ui.tool==key and ui.moving<0,56.)
  b.name="Furnish_"+key
  b.add_theme_font_size_override("font_size",16)
  b.disabled=locked
  b.tooltip_text=("在花房收花" if spec.has("blooms") else "用收获和邻里订单提升牧场等级") if locked else "点击试摆，放下时扣款"
 if Farm.progress_data.decor.is_empty():return
 _heading("找回摆件")
 for row in Farm.progress_data.decor:
  _button(content,"定位   %s  #%d"%[Farm.journey.DECOR[row.key].name,row.id],ui.focus.bind(Vector2(row.x,row.z),6.),false,39)

func _rotate() -> void:
 ui.yaw=wrapf(ui.yaw+PI*.25,-PI,PI)

func _flowers() -> void:
 var nursery: RefCounted=Farm.yard.nursery
 var state: Dictionary=nursery.state()
 var tier: int=state.level
 var parcel: Dictionary=nursery.parcel()
 summary.text="%s  ·  已收 %d 束  ·  种子 %d"%[nursery.STAGES[tier-1],nursery.total(),Farm.seeds]
 if parcel.is_empty():
  _text(content,"选一处宽敞平地建花台。播下普通种子，收获时直接出售花束。升级后每批能收更多花。")
  var b:=_button(content,"选址建造  ·  %d 金币"%nursery.COSTS[0],ui.start_house,true,52.)
  b.name="BuildFlowerHouse"
  b.disabled=Farm.coins<nursery.COSTS[0]
  if b.disabled:_text(content,"还差 %d 金币"%(nursery.COSTS[0]-Farm.coins),16,RUST)
 else:
  if state.flower!="":
   var plant: Dictionary=nursery.FLOWERS[state.flower]
   _heading("正在培育  ·  "+plant.name)
   _text(content,"本批 %d 束，花商出价 %d 金币。"%[tier,tier*plant.coins])
   if nursery.phase()==3:
    _button(content,"收花出售  ·  +%d 金币"%(tier*plant.coins),_act.bind("harvest"),true).name="PickFlowers"
   else:
    _text(content,"还需 %d 秒。退出工坊后继续生长，离线也能养完这一批。"%nursery.remaining(),18,RUST)
  else:
   _text(content,"任选一种培育。每批收获 %d 束，收花时自动售出。"%tier)
   for id in nursery.FLOWERS:
    var spec: Dictionary=nursery.FLOWERS[id]
    var hint: String="%d 种子  ·  %d 秒  ·  +%d 金币"%[spec.seeds,spec.seconds,spec.coins*tier]
    if tier<spec.tier:hint=nursery.STAGES[spec.tier-1]+"解锁"
    var entry:=_button(content,spec.name+"  ·  "+hint,_act.bind(id))
    entry.add_theme_font_size_override("font_size",16)
    entry.disabled=tier<spec.tier or Farm.seeds<spec.seeds
    entry.name="Sow_"+id
  if tier<3:
   _heading("扩建为"+nursery.STAGES[tier])
   var why: String=nursery.upgrade_reason()
   _text(content,why if why!="" else "每批多收一束，解锁新品种。",16)
   _button(content,"升级  ·  %d 金币"%nursery.COSTS[tier],_act.bind("upgrade")).disabled=why!=""
  _button(content,"免费挪动花房",_move_house.bind(parcel.id))
  _text(content,"培育中可搬迁。收起空闲花房返还地基费用，升级记录和图鉴永久保留。",15)
 _heading("花房图鉴")
 for id in nursery.FLOWERS:
  _text(content,"%s     已售 %d 束"%[nursery.FLOWERS[id].name,state.album[id]],16)
 for id in ["garland","fountain"]:
  var item: Dictionary=Farm.journey.DECOR[id]
  var locked: bool=nursery.total()<item.blooms
  var text: String="累计 %d 束解锁"%item.blooms if locked else "%d 金币  ·  试摆"%item.price
  _button(content,item.name+"   "+text,_try_item.bind(id)).disabled=locked

func _try_item(id: String) -> void:
 ui.switch(1)
 ui.choose(id)

func _move_house(id: int) -> void:
 ui.switch(1)
 ui.edit_decor(id,false)

func _act(id: String) -> void:
 var nursery: RefCounted=Farm.yard.nursery
 var prev: int=Farm.coins
 var error: String
 var note: String
 match id:
  "harvest":
   error=nursery.harvest()
   note="花商已付 %d 金币。"%(Farm.coins-prev)
  "upgrade":
   error=nursery.upgrade()
   note="花房已升级，可培育新品种。"
  _:
   error=nursery.sow(id)
   note="已播种，退出工坊后开始生长。"
 refresh()
 ui.say(error if error!="" else note,error!="",true)

func _house_skins() -> void:
 var built: bool=Farm.construction.built("house")
 var wearing: String=Farm.yard.house_skin()
 var chosen: String=ui.preview_skin
 var owned: bool=Farm.yard.owns_house_skin()
 var wearing_label: String="萤铃花窗" if wearing=="firefly" else "原有装修"
 var chosen_label: String="萤铃花窗" if chosen=="firefly" else "原有装修"
 summary.text="当前："+wearing_label if wearing==chosen else "当前："+wearing_label+"  ／  试装："+chosen_label
 _button(content,"‹ 返回农舍精修",ui.close_house_skins,false,39.).name="CloseHouseSkins"
 _text(content,"窗边的萤火小铺",22,GREEN)
 _text(content,"薄荷瓦檐伸出东窗，两盏纸灯悬在花箱上；门楣的小木扇沿屋脊舒开。",16,MUTED)
 _button(content,"原有装修",ui.preview_house_outfit.bind("base"),chosen=="base").name="PreviewBaseSkin"
 _button(content,"萤铃花窗  ·  "+("已拥有" if owned else "%d 金币"%Yard.FIREFLY_PRICE),ui.preview_house_outfit.bind("firefly"),chosen=="firefly").name="PreviewFireflySkin"
 var compare:=_button(content,"按住看当前装扮  ·  空格",func():pass,false,39.)
 compare.name="CompareHouseSkin"
 compare.button_down.connect(ui.compare_finish.bind(true))
 compare.button_up.connect(ui.compare_finish.bind(false))
 var reason: String=Farm.yard.house_skin_reason(chosen)
 var active: bool=chosen==wearing
 var caption: String="已穿戴" if active else ("购买并装上 · %d 金币"%Yard.FIREFLY_PRICE if chosen=="firefly" and not owned else "免费换装")
 var commit:=_button(content,caption,ui.buy_house_outfit,true,48.)
 commit.name="ConfirmHouseSkin"
 commit.disabled=not built or active or reason!=""
 _text(content,reason if reason!="" else ("先建成一级杉木小屋。" if not built else "一次购买，之后可免费换回。保留原有精修，不影响工期、收益或庭院评分。"),16,RUST if reason!="" or not built else MUTED)

func _finishes() -> void:
 if ui.skin_page and ui.site=="house":
  _house_skins()
  return
 var build: RefCounted=Farm.construction
 var info: Dictionary=Farm.yard.finish(ui.site)
 var id: String=ui.site
 var tier: int=info.tier
 summary.text="%s    ·    精修 %d / 2"%[build.stage_name(id,build.level(id)),tier]
 var grid:=_grid()
 for key in Yard.FINISHES:
  var b:=_button(grid,"%s   %d / 2"%[build.site_name(key),Farm.yard.finish(key).tier],ui.pick_site.bind(key),key==id,41.)
  b.name="Finish_"+key
 _button(grid,"开荒手账  B",_build_site,false,41.)
 if id=="house":
  _button(content,"农舍外观  ›",ui.open_house_skins,false,43.).name="OpenHouseSkins"
 var compare:=_button(content,"按住看原貌  ·  空格",func():pass,false,38.)
 compare.name="CompareYardFinish"
 compare.button_down.connect(ui.compare_finish.bind(true))
 compare.button_up.connect(ui.compare_finish.bind(false))
 for i in 2:
  var price: String="已建成" if tier>i else "%d 金币"%Yard.PRICES[i]
  var b:=_button(content,"%s    ·    %s"%[Yard.FINISHES[id][i],price],_select_finish.bind(i+1),i+1==ui.finish_tier)
  b.name="FinishStage%d"%(i+1)
 var swatches:=_grid()
 swatches.columns=3
 for key in Yard.PALETTES:
  var swatch: Dictionary=Yard.PALETTES[key]
  var b:=_button(swatches,swatch.name,_swatch.bind(key),ui.palette==key,42)
  b.name="Swatch_"+key
  b.add_theme_font_size_override("font_size",15)
  b.tooltip_text=Farm.yard.color_reason(key)
  var mark:=Image.create(11,11,false,Image.FORMAT_RGB8)
  mark.fill(swatch.cloth)
  b.icon=ImageTexture.create_from_image(mark)
 var repaint: bool=ui.finish_tier==tier
 var reason: String=Farm.yard.finish_reason(id) if not repaint else ""
 if ui.finish_tier>tier+1:reason="请先完成"+Yard.FINISHES[id][0]
 if ui.finish_tier<tier:reason="已建成更高一级，此处仅供回看。"
 var locked: String=Farm.yard.color_reason(ui.palette)
 if locked!="":reason=locked
 var cost: int=0 if repaint else Yard.PRICES[ui.finish_tier-1]
 var caption: String="保存配色  ·  免费" if repaint else "确认精修  ·  %d 金币"%cost
 if reason!="":caption="仅供预览"
 if locked!="":caption="仅供试装  ·  主题解锁" if Yard.THEMES.has(ui.palette) else "仅供试装  ·  迎客解锁"
 var action:=_button(content,caption,ui.buy_finish,true,52.)
 action.name="ConfirmYardFinish"
 action.disabled=reason!="" or (repaint and info.color==ui.palette)
 if locked!="" and Yard.THEMES.has(ui.palette):
  _button(content,"查看主题  ·  "+Yard.THEMES[ui.palette].name,_open_theme.bind(ui.palette))
 _text(content,reason if reason!="" else "工地二级、三级各开放一次精修。建成后可以免费更换配色。",16,RUST if reason!="" else MUTED)

func _build_site() -> void:
 ui.editor.close()
 hud.buildings.open(ui.site)

func _select_finish(tier: int) -> void:
 ui.finish_tier=tier
 ui.preview_finish()

func _swatch(key: String) -> void:
 ui.palette=key
 ui.preview_finish()

func _open_theme(key: String) -> void:
 if ui.tab!=3:ui.switch(3)
 theme_key=key
 refresh()
 scroll.scroll_vertical=0
 if key=="":ui.say("布置庭院，招待来访的邻居。")
 else:
  var progress: Dictionary=Farm.yard.theme_progress(key)
  if progress.point.is_finite():ui.focus(progress.point,11.)
  ui.say("只统计中心摆件周围 6 格内的布置。")

func _claim_theme() -> void:
 var error: String=Farm.yard.claim_color(theme_key)
 refresh()
 ui.say(error if error!="" else "已收藏%s配色，今后可在精修页免费换色。"%Yard.PALETTES[theme_key].name,error!="",true)

func _show_color() -> void:
 var key:=theme_key
 ui.switch(2)
 var tier: int=Farm.yard.finish(ui.site).tier
 if tier>0:ui.finish_tier=tier
 _swatch(key)
 scroll.set_deferred("scroll_vertical",9999)

func _theme_part(key: String,have: int,need: int,is_road: bool=false) -> void:
 var line:=_row(content)
 var title: String=Yard.PAVING[key].name if is_road else Farm.journey.DECOR[key].name
 var label: Label=hud.text(line,title,17,GREEN)
 label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hud.text(line,"%d / %d"%[have,need],17,GREEN if have>=need else RUST)
 var button:=_button(line,"已满足" if have>=need else ("铺路" if is_road else "试摆"),_work_on.bind(key,is_road),false,36)
 button.size_flags_horizontal=Control.SIZE_SHRINK_END
 button.custom_minimum_size.x=80
 button.disabled=have>=need

func _work_on(key: String,is_road: bool) -> void:
 ui.switch(0 if is_road else 1)
 ui.choose(key)
 ui.say("返回「迎客 → 主题布置」可查看进度。",false,true)

func _themes() -> void:
 summary.text="主题布置    ·    已收藏 %d / %d 款配色"%[Farm.yard.state().colors.size(),Yard.THEMES.size()]
 var grid:=_grid()
 for key in Yard.THEMES:
  var label: String=Yard.THEMES[key].name
  if key in Farm.yard.state().colors:label+=" · 已领"
  _button(grid,label,_open_theme.bind(key),key==theme_key,38).name="Theme_"+key
 var spec: Dictionary=Yard.THEMES[theme_key]
 var progress: Dictionary=Farm.yard.theme_progress(theme_key)
 var owned: bool=theme_key in Farm.yard.state().colors
 var center_name: String=Farm.journey.DECOR[spec.center].name
 _text(content,"以%s为中心，半径 6 格内布置下列物品。有多个中心时展示完成度最高的一处。"%center_name,16)
 _theme_part(spec.center,int(progress.point.is_finite()),1)
 for key in spec.needs:_theme_part(key,progress.items.get(key,0),spec.needs[key])
 _theme_part(spec.road,progress.road,spec.count,true)
 var reward: Dictionary=Yard.PALETTES[theme_key]
 var line:=_row(content)
 var mark:=Panel.new()
 mark.custom_minimum_size=Vector2(43,43)
 mark.add_theme_stylebox_override("panel",hud.style(reward.cloth,11,reward.flower))
 line.add_child(mark)
 var claim:=_button(line,("去试装" if owned else "领取")+reward.name+"配色",_show_color if owned else _claim_theme,true)
 claim.name="ClaimGardenColor"
 claim.disabled=not owned and not progress.ready
 _text(content,"领取后可自由改造，配色永久保留。已精修的建筑可以免费换色。",16)

func _guests() -> void:
 var nav:=_row(content)
 _button(nav,"招待邻居",_open_theme.bind(""),theme_key=="",38).name="GardenVisits"
 _button(nav,"主题布置",_open_theme.bind(theme_key if theme_key!="" else "willow"),theme_key!="",38).name="GardenThemes"
 if theme_key!="":
  _themes()
  return
 var score: Dictionary=Farm.yard.review()
 var rank: int=score.rank
 summary.text="%s   ·   累计迎客 %d 次"%[Yard.RANKS[rank].name,Farm.yard.state().visits]
 var goal: Dictionary=Yard.RANKS[mini(rank+1,Yard.RANKS.size()-1)]
 _text(content,"下一站  ·  "+goal.name if rank<Yard.RANKS.size()-1 else "庭院已获最高评级",21,GREEN)
 for pair in [["path","连通路面"],["variety","装饰种类"],["finish","精修次数"]]:
  var key: String=pair[0]
  var target: int=goal[key]
  if target==0:continue
  var row:=_row(content)
  hud.text(row,pair[1],17,GREEN)
  var bar:=ProgressBar.new()
  bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  bar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  bar.custom_minimum_size.y=12
  bar.show_percentage=false
  bar.max_value=target
  bar.value=score[key]
  for part in ["background","fill"]:
   var style:=StyleBoxFlat.new()
   style.set_corner_radius_all(6)
   style.bg_color=Color("dae2c6") if part=="background" else Color("70a37b")
   bar.add_theme_stylebox_override(part,style)
  row.add_child(bar)
  hud.text(row,"%d / %d"%[score[key],target],17,MUTED)
 _text(content,"道路按上下左右相连的最大一片计算。同类摆件只计一次，收起后重新评定。",16)
 var v: Dictionary=Farm.yard.visitor()
 _heading("第 %d 天  ·  %s"%[Farm.day,v.name])
 if v.open and not v.done and Farm.weather=="rain":
  _text(content,"“这场雨正好浇菜。今天我还是收约好的那些，不用多备。”",16)
 if v.done:
  _text(content,"今天已招待过邻居，明天会有新客人。")
 elif not v.open:
  _text(content,"评为迎客花园后，每个游戏日都能招待一位邻居，换取金币和建材。")
  _button(content,"试摆迎客花径  ·  40 金币",_starter)
 else:
  _text(content,"想带走 %d 份%s，库存 %d 份。优先使用低星货品。"%[v.amount,v.item,int(Farm.inventory.get(v.key,0))])
  _text(content,"回礼  ·  %d 金币\n木料 ×%d    石料 ×%d"%[v.coins,v.materials,v.materials],20,RUST)
  var b:=_button(content,"交货并接待" if v.ready else "等待备货",ui.host,true,52.)
  b.name="HostYardGuest"
  b.disabled=not v.ready
 _text(content,"庭院等级越高，客人购买的份数越多。每个游戏日限一次，无需发车。",16)
 _heading("邻居的染料礼盒")
 for palette in Yard.PALETTES.values():
  if not palette.has("visits"):continue
  var left: int=palette.visits-Farm.yard.state().visits
  var tip: String="再接待 %d 次"%left if left>0 else "已解锁，可免费换色"
  _text(content,"%s配色    ·    %s"%[palette.name,tip],16,GREEN if left<=0 else MUTED)
 _button(content,"继续铺路",ui.switch.bind(0))
