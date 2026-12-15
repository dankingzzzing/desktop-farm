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

func _plans() -> void:
 var stamp: RefCounted=ui.stamp
 var plan: Dictionary=Yard.Plans.layout(Farm.yard,stamp.design,Vector2i.ZERO,0)
 summary.text="%s    ·    %d 格路面    %d 件摆设"%[Yard.Plans.DESIGNS[stamp.design].name,plan.paths.size(),plan.items.size()]
 _text(content,"选中图纸后点击空地预览，确认时才付款。建成后每个摆件都能单独挪动或收起。")
 for key in Yard.Plans.DESIGNS:
  var spec: Dictionary=Yard.Plans.DESIGNS[key]
  var cost: int=Yard.Plans.layout(Farm.yard,key,Vector2i.ZERO,0).cost
  _button(content,"%s     ·     %d 金币"%[spec.name,cost],ui.select_plan.bind(key),stamp.design==key).name="Plan_"+key
  if stamp.design==key:_text(content,spec.detail,16)
 _heading("选址与施工")
 var row:=_row(content)
 _button(row,"换一处" if stamp.pinned else "找空地",stamp.suggest.bind(ui)).name="FindPlanSite"
 _button(row,"旋转  R",ui.turn_plan)
 _button(row,"取消选址",ui.cancel_action).disabled=not stamp.pinned
 var build:=_button(content,"确认建造  ·  %d 金币"%plan.cost,ui.confirm_plan,true,54)
 build.name="BuildGardenPlan"
 build.disabled=not stamp.pinned or stamp.problem!=""
 _text(content,"中键平移   ·   滚轮缩放   ·   回车确认",16)

func _roads() -> void:
 summary.text="自铺道路    %d / %d 格"%[Farm.yard.cells.size(),Yard.MAX_ROADS]
 var mode:=_row(content)
 _button(mode,"自由绘制",_route.bind(false),not ui.automatic,40)
 _button(mode,"自动绕行",_route.bind(true),ui.automatic,40)
 var help: String="按住左键拖到终点，自动绕过障碍。" if ui.automatic else "按住左键画路，松手整笔施工。"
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
 var edit:=_row(content)
 _button(edit,"收起路面",ui.choose.bind(""),ui.tool=="")
 _button(edit,"撤销  Ctrl+Z",ui.undo_road).disabled=ui.history.is_empty()
 _text(content,"换材只结算差价，收起全额返还。退出工坊前可逐笔撤销最近 30 笔铺路。",16)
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

func _finishes() -> void:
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
 var compare:=_button(content,"按住看原貌  ·  空格",func():pass,false,38.)
 compare.name="CompareYardFinish"
 compare.button_down.connect(ui.compare_finish.bind(true))
 compare.button_up.connect(ui.compare_finish.bind(false))
 for i in 2:
  var price: String="已建成" if tier>i else "%d 金币"%Yard.PRICES[i]
  var b:=_button(content,"%s    ·    %s"%[Yard.FINISHES[id][i],price],_select_finish.bind(i+1),i+1==ui.finish_tier)
  b.name="FinishStage%d"%(i+1)
 var swatches:=_row(content)
 swatches.add_theme_constant_override("separation",4)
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
 if locked!="":caption="仅供试装  ·  迎客解锁"
 var action:=_button(content,caption,ui.buy_finish,true,52.)
 action.name="ConfirmYardFinish"
 action.disabled=reason!="" or (repaint and info.color==ui.palette)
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

func _guests() -> void:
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
