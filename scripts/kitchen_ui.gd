extends Node

const Steps=preload("res://scripts/cooking_steps.gd")
const Methods=preload("res://scripts/cooking_methods.gd")
const ToolRack=preload("res://scripts/cooking_tool_rack.gd")
const Icons=preload("res://scripts/craft_icons.gd")
const PANEL_SIZE:=Vector2(1152,780)
var steps: Control
const Gear=preload("res://scripts/fishing_progress.gd")
const Art=preload("res://scripts/cartoon_art.gd")
var hud: CanvasLayer
var panel: PanelContainer
var pages: Array[Control]=[]
var pantry: GridContainer
var pot_rows: GridContainer
var cookbook: GridContainer
var status: Label
var progress: ProgressBar
var pot_controls: VBoxContainer
var wait_box: VBoxContainer
var wait_art: TextureRect
var wait_title: Label
var wait_time: Label
var wait_note: Label
var pot_title: Label
var batch_buttons: Dictionary={}
var pot_hint: Label
var result_text: Label
var result_art: TextureRect
var cook_button: Button
var book_tab: Button
var batch=1
var method := ""
var rack: ToolRack
var mode_row: HBoxContainer
var mode_buttons: Dictionary={}
var pantry_group="all"
var pantry_tabs: HBoxContainer
var selected: Dictionary={}
var _stamp=""
var quality_toggle: Button
var bait_recipes: VBoxContainer
var moon_order_button: Button
var _notice := ""
var _notice_until := 0

func build(owner_hud: CanvasLayer):
 hud=owner_hud;panel=hud.panel(hud.root,PANEL_SIZE);panel.name="GardenKitchen"
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER);panel.offset_left=-PANEL_SIZE.x*.5;panel.offset_right=PANEL_SIZE.x*.5;panel.offset_top=-PANEL_SIZE.y*.5;panel.offset_bottom=PANEL_SIZE.y*.5
 panel.minimum_size_changed.connect(func():call_deferred("_center_panel"))
 var box=VBoxContainer.new();box.add_theme_constant_override("separation",12);panel.add_child(box)
 var head=HBoxContainer.new();box.add_child(head)
 var title=hud.text(head,"林间厨房 / 慢慢发现好味道",28);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 moon_order_button=hud.button(head,"月亮订单",func():hud.town_ui.open("moon"),"moon",Vector2(174,40))
 moon_order_button.name="KitchenMoonOrder"
 hud.button(head,"",hud.close_modals,"close",Vector2(40,40))
 var tabs=HBoxContainer.new();tabs.add_theme_constant_override("separation",10);box.add_child(tabs)
 hud.button(tabs,"自由下锅 · 发现味道",func():_page(0),"seed",Vector2(240,44)).name="KitchenExperimentTab"
 book_tab=hud.button(tabs,"食谱手账",func():_page(1),"leaf",Vector2(216,44));book_tab.name="KitchenCookbookTab"
 hud.button(tabs,"厨房饵料",func():_page(2),"fish",Vector2(146,44)).name="KitchenBaitTab"
 hud.button(tabs,"溪谷实验台",func():hud.lab_ui.open(),"",Vector2(146,44))
 status=hud.text(box,"",16,hud.GREEN)
 status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var bench:=VBoxContainer.new()
 bench.add_theme_constant_override("separation",12)
 bench.size_flags_vertical=Control.SIZE_EXPAND_FILL
 box.add_child(bench)
 pages.append(bench)
 rack=ToolRack.new()
 rack.picked.connect(_select_group)
 bench.add_child(rack)
 mode_row=HBoxContainer.new()
 mode_row.add_theme_constant_override("separation",8)
 bench.add_child(mode_row)
 mode_row.hide()
 hud.text(mode_row,"做法",17,hud.MUTED)
 for id in Methods.ORDER:
  var mode: Button=hud.button(mode_row,Methods.TOOLS[id]["name"],_select_method.bind(id),"",Vector2(117,37))
  mode.name="CookwareMode_"+id
  mode.icon=Icons.cookware(id)
  mode.toggle_mode=true
  mode.add_theme_constant_override("icon_max_width",25)
  mode.hide()
  mode_buttons[id]=mode
 var experiment=HBoxContainer.new();experiment.add_theme_constant_override("separation",16);experiment.size_flags_vertical=Control.SIZE_EXPAND_FILL;bench.add_child(experiment)
 var left=VBoxContainer.new();left.size_flags_horizontal=Control.SIZE_EXPAND_FILL;experiment.add_child(left)
 hud.text(left,"备料台",23);hud.text(left,"每份选 2–6 种食材，每种 1–9 个。右边显示整锅用量。",16,hud.MUTED)
 pantry_tabs=HBoxContainer.new();pantry_tabs.add_theme_constant_override("separation",6);left.add_child(pantry_tabs)
 for spec in [["all","全部"],["vegetables","菜与谷"],["dairy","蛋奶蜜"],["meat","肉与鱼"],["fruit","果与菌"]]:
  var id: String=spec[0];var b=hud.button(pantry_tabs,spec[1],func():pantry_group=id;refresh(true),"",Vector2(98,32));b.name="PantryFilter_"+id;b.add_theme_font_size_override("font_size",16)
 var shelf=ScrollContainer.new();shelf.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;shelf.size_flags_vertical=Control.SIZE_EXPAND_FILL;left.add_child(shelf)
 pantry=GridContainer.new();pantry.columns=2;pantry.add_theme_constant_override("h_separation",10);pantry.add_theme_constant_override("v_separation",8);shelf.add_child(pantry)
 var right=hud.panel(experiment,Vector2(370,331))
 var column:=VBoxContainer.new()
 right.add_child(column)
 pot_controls=VBoxContainer.new()
 pot_controls.size_flags_vertical=Control.SIZE_EXPAND_FILL
 pot_controls.add_theme_constant_override("separation",10)
 column.add_child(pot_controls)
 var pot:=pot_controls
 var bowl=HBoxContainer.new();pot.add_child(bowl);Art.picture(bowl,"veg_soup",Vector2(64,64))
 pot_title=hud.text(bowl,"今天试什么？",23);pot_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 pot_rows=GridContainer.new();pot_rows.columns=2;pot_rows.add_theme_constant_override("h_separation",8);pot_rows.add_theme_constant_override("v_separation",8);pot_rows.size_flags_vertical=Control.SIZE_EXPAND_FILL;pot.add_child(pot_rows)
 pot_hint=hud.text(pot,"",16,hud.MUTED);pot_hint.custom_minimum_size.x=320;pot_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 quality_toggle=hud.button(pot,"食材选择：先用普通品质",func():Farm.cooking_best=not Farm.cooking_best;refresh(true),"",Vector2(320,34));quality_toggle.name="CookingQualityPolicy"
 var batch_row=HBoxContainer.new();pot.add_child(batch_row);hud.text(batch_row,"份数",17)
 for n in [1,5,10]:
  var number: int=n;var b=hud.button(batch_row,"%d"%n,func():batch=number;refresh(true),"",Vector2(70,36));b.name="CookBatch%d"%n
  b.toggle_mode=true
  batch_buttons[number]=b
 cook_button=hud.button(pot,"开始试做",_experiment,"",Vector2(320,46));cook_button.name="StartExperiment"
 hud.button(pot,"清空这一锅",func():selected.clear();refresh(true),"",Vector2(320,34)).name="ClearCookingPot"
 wait_box=VBoxContainer.new()
 wait_box.alignment=BoxContainer.ALIGNMENT_CENTER
 wait_box.size_flags_vertical=Control.SIZE_EXPAND_FILL
 wait_box.add_theme_constant_override("separation",15)
 column.add_child(wait_box)
 wait_art=Art.picture(wait_box,"veg_soup",Vector2(110,110))
 wait_art.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 wait_title=hud.text(wait_box,"炉火正旺",26)
 wait_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 wait_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 progress=ProgressBar.new()
 progress.name="CookingWaitProgress"
 progress.max_value=1.
 progress.step=0.
 progress.show_percentage=false
 progress.custom_minimum_size.y=16
 var track: StyleBoxFlat=hud.style(Color("ebe6d2"),8,Color("ded8c5"))
 track.shadow_size=0
 progress.add_theme_stylebox_override("background",track)
 var fill: StyleBoxFlat=hud.style(Color("91aa77"),8,Color("91aa77"))
 fill.shadow_size=0
 progress.add_theme_stylebox_override("fill",fill)
 wait_box.add_child(progress)
 wait_time=hud.text(wait_box,"",20)
 wait_time.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 wait_note=hud.text(wait_box,"做好后直接入仓。",16,hud.MUTED)
 wait_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 wait_box.hide()
 var book_scroll=ScrollContainer.new();book_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;book_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;box.add_child(book_scroll);pages.append(book_scroll)
 cookbook=GridContainer.new();cookbook.columns=3;cookbook.add_theme_constant_override("h_separation",12);cookbook.add_theme_constant_override("v_separation",12);book_scroll.add_child(cookbook)
 bait_recipes=VBoxContainer.new();bait_recipes.size_flags_vertical=Control.SIZE_EXPAND_FILL;box.add_child(bait_recipes);pages.append(bait_recipes)
 var result=hud.panel(box,Vector2(1020,84));var result_row=HBoxContainer.new();result_row.add_theme_constant_override("separation",13);result.add_child(result_row)
 result_art=Art.picture(result_row,"veg_soup",Vector2(56,56));result_text=hud.text(result_row,"同一份溪鱼换平底锅、蒸笼或炸锅，会做出不同的菜。",17);result_text.custom_minimum_size.x=850;result_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 panel.hide();_page(0);Farm.changed.connect(refresh)
 steps=Steps.new()
 steps.z_index=110
 hud.root.add_child(steps)
 steps.setup(hud)

func _page(index: int):
 for i in pages.size():pages[i].visible=i==index
 refresh(true)

func open():
 if not Farm.construction.built("kitchen"):
  hud.buildings.open("kitchen")
  return
 _notice=""
 hud.close_modals();hud.toast.hide();panel.show();hud.present_panel(panel);hud._modal_backdrop.show();refresh(true);hud.call_deferred("_fit_layout")

func _center_panel() -> void:
 if not panel or not panel.visible:return
 var space:=panel.get_combined_minimum_size().max(PANEL_SIZE)
 panel.offset_left=-space.x*.5
 panel.offset_right=space.x*.5
 panel.offset_top=-space.y*.5
 panel.offset_bottom=space.y*.5
 hud.call_deferred("_fit_layout")

func notice(value: String) -> void:
 _notice=value
 _notice_until=Time.get_ticks_msec()+4200
 status.text=value

func open_moon_recipe() -> void:
 if not Farm.moon_story.can_cook(Farm):return
 if not Farm.construction.built("kitchen"):
  hud.buildings.open("kitchen")
  return
 open()
 _page(0)
 steps.begin(Farm.moon_story.current_recipe(Farm),1,true)

func open_order_recipe(recipe: String,amount: int) -> void:
 if not Farm.kitchen.RECIPES.has(recipe):return
 open()
 if not panel.visible:return
 selected=Farm.kitchen.RECIPES[recipe]["ingredients"].duplicate()
 batch=clampi(amount,1,10)
 method=Methods.preferred(recipe)
 _page(0)
 refresh(true)

func _experiment():
 if not method.is_empty():steps.begin_experiment(selected,batch,method)
 refresh(true)

func _select_method(id: String) -> void:
 method=id
 refresh(true)

func _select_group(id: String) -> void:
 if Methods.rack_key(method)!=id:
  _select_method(Methods.RACK[id]["methods"][0])
 else:rack.choose(method)

func adjust(key: String,step: int):
 if not Farm.kitchen_data.is_empty():return
 if step>0 and selected.size()>=6 and not selected.has(key):return
 # When a larger batch exceeds stock, a minus press still removes exactly one.
 var value=clampi(int(selected.get(key,0))+step,0,9)
 if step>0 and value*batch>int(Farm.inventory.get(key,0)):return
 if value>0:selected[key]=value
 else:selected.erase(key)
 refresh(true)

func _clear(parent: Node):
 for child in parent.get_children():parent.remove_child(child);child.queue_free()

func refresh(force: bool=false):
 if not panel or not panel.visible:return
 moon_order_button.visible=Farm.moon_story.needs_meal(Farm)
 if moon_order_button.visible:
  moon_order_button.text="回信箱装车" if Farm.moon_story.meal_ready(Farm) else "查看月亮订单"
 var busy=not Farm.kitchen_data.is_empty()
 rack.available=not busy
 wait_box.visible=busy
 pot_controls.visible=not busy
 if busy:
  var job: Dictionary=Farm.kitchen_data
  var key: String=job["recipe"]
  var revealed: bool=Farm.recipe_book.has(key) and not job.get("trial",false)
  wait_art.texture=Art.texture(key if revealed else "veg_soup")
  wait_title.text=("%s · %d 份"%[Farm.PRODUCTS[key]["name"],job["amount"]]) if revealed else "神秘的一锅"
 _refresh_countdown()
 quality_toggle.text="食材选择：精品优先" if Farm.cooking_best else "食材选择：普通优先"
 quality_toggle.disabled=busy
 var stamp=JSON.stringify([Farm.cooking_best,Farm.inventory_lots,Farm.inventory,busy,Farm.recipe_book,Farm.recipe_mastery,Farm.cooking_trials.size(),selected,batch,Farm.day,pantry_group,method])
 if not force and stamp==_stamp:return
 _stamp=stamp
 if bait_recipes.visible:_bait_page()
 book_tab.text="食谱手账 · %d / %d"%[Farm.recipe_book.size(),Farm.kitchen.RECIPES.size()]
 for b in pantry_tabs.get_children():
  var active=b.name=="PantryFilter_"+pantry_group;var frame=hud.style(Color("dce7d0") if active else Color("f8f3e3"),9,Color("b3c39e") if active else Color("dddcc7"));frame.shadow_size=0;frame.content_margin_top=4;frame.content_margin_bottom=4;b.add_theme_stylebox_override("normal",frame)
 for n in batch_buttons:batch_buttons[n].set_pressed_no_signal(n==batch)
 _clear(pantry)
 for key in Farm.kitchen.INGREDIENTS:
  if pantry_group!="all" and preload("res://scripts/market_catalog.gd").group_for(key)!=pantry_group:continue
  var card=hud.panel(pantry,Vector2(294,79));var row=HBoxContainer.new();row.add_theme_constant_override("separation",6);card.add_child(row);Art.picture(row,key,Vector2(42,42))
  var active:=selected.has(key)
  var shortfall: int=int(selected.get(key,0))*batch-int(Farm.inventory.get(key,0))
  var frame: StyleBoxFlat=hud.style(Color("f8e8d7") if shortfall>0 else Color("e2edd8") if active else Color("f8f4e9"),12,Color("d49767") if shortfall>0 else Color("a4bd90") if active else Color("dce0d1"))
  frame.shadow_size=0;frame.content_margin_left=12;frame.content_margin_right=10;frame.content_margin_top=10;frame.content_margin_bottom=10;card.add_theme_stylebox_override("panel",frame)
  var supply: String="还缺 %d"%shortfall if shortfall>0 else "库存 %d"%int(Farm.inventory.get(key,0))
  var label: Label=hud.text(row,"%s\n%s"%[Farm.PRODUCTS[key]["name"],supply],16,Color("8d4326") if shortfall>0 else hud.INK)
  label.custom_minimum_size.x=95
  label.tooltip_text=Farm.lots.note(key)
  var item: String=key;var less=hud.button(row,"−",func():adjust(item,-1),"",Vector2(30,32));less.disabled=busy or not selected.has(key)
  hud.text(row,str(selected.get(key,0)),19)
  var more=hud.button(row,"+",func():adjust(item,1),"",Vector2(30,32));more.name="AddIngredient_"+key
  more.disabled=busy or (not active and selected.size()>=6) or int(selected.get(key,0))>=9 or int(Farm.inventory.get(key,0))<(int(selected.get(key,0))+1)*batch
  if not active and selected.size()>=6:more.tooltip_text="这一锅已满六种，先减去一种食材。"
 _clear(pot_rows);pot_title.text="%d 种食材 · %d 份"%[selected.size(),batch] if not selected.is_empty() else "今天试什么？"
 for key in selected:
  var row=HBoxContainer.new();pot_rows.add_child(row);row.custom_minimum_size=Vector2(150,34);Art.picture(row,key,Vector2(26,26));hud.text(row,"%s × %d"%[Farm.PRODUCTS[key]["name"],int(selected[key])*batch],16)
 rack.choose(method)
 mode_row.visible=not busy and not method.is_empty()
 for id in mode_buttons:
  var mode: Button=mode_buttons[id]
  mode.visible=Methods.rack_key(id)==Methods.rack_key(method)
  mode.set_pressed_no_signal(id==method)
 pot_hint.text="点台面上的厨具，再选这锅要用的食材。" if method.is_empty() else "%s · %s"%[Methods.TOOLS[method]["tool"],Methods.TOOLS[method]["hint"]]
 var missing:=PackedStringArray()
 for key in selected:
  var need: int=int(selected[key])*batch-int(Farm.inventory.get(key,0))
  if need>0:missing.append("%s × %d"%[Farm.PRODUCTS[key]["name"],need])
 if not missing.is_empty():pot_hint.text="还缺 "+"、".join(missing)+"。可以减少份数。"
 pot_hint.add_theme_color_override("font_color",Color("8d4326") if not missing.is_empty() else hud.MUTED)
 cook_button.disabled=busy or method.is_empty() or selected.size()<2 or selected.size()>6 or not missing.is_empty()
 if not missing.is_empty():cook_button.text="库存不足 · 已选 %d 份"%batch
 elif method.is_empty():cook_button.text="先选择厨具"
 elif selected.size()<2:cook_button.text="再选 %d 种食材"%(2-selected.size())
 else:cook_button.text="进入操作台 · %d 份"%batch
 _clear(cookbook)
 var index=0
 for key in Farm.kitchen.RECIPES:
  index+=1;var known=Farm.recipe_book.has(key);var recipe: Dictionary=Farm.kitchen.RECIPES[key]
  var card=hud.panel(cookbook,Vector2(332,250));var box=VBoxContainer.new();box.add_theme_constant_override("separation",8);card.add_child(box)
  var frame=hud.style(Color("f7f4e8"),14,Color("dce0d0"));frame.shadow_size=0;card.add_theme_stylebox_override("panel",frame)
  var head=HBoxContainer.new();box.add_child(head)
  if known:Art.picture(head,key,Vector2(60,60))
  else:
   var mystery=hud.text(head,"？",44,Color("b6bd8f"));mystery.custom_minimum_size=Vector2(60,60);mystery.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  hud.text(head,Farm.PRODUCTS[key]["name"] if known else "未发现 · %02d"%index,21)
  if known:
   hud.text(box,"最好的一锅 "+"★".repeat(int(Farm.recipe_book[key].get("best_stars",1))),14,hud.GREEN)
   var materials:=GridContainer.new()
   materials.columns=2
   materials.add_theme_constant_override("h_separation",9)
   box.add_child(materials)
   var available=not busy
   for ingredient in recipe["ingredients"]:
    var want=int(recipe["ingredients"][ingredient])*batch;var have=int(Farm.inventory.get(ingredient,0));available=available and have>=want
    var item_row:=HBoxContainer.new()
    materials.add_child(item_row)
    Art.picture(item_row,ingredient,Vector2(22,22))
    hud.text(item_row,"%s × %d"%[Farm.PRODUCTS[ingredient]["name"],want],15)
   var estimate: Dictionary=Farm.market.cooking_preview(key,batch)
   var value_label=hud.text(box,"普通品质估算 · %d 份\n原料可卖 %d · 菜品预计 %d\n加工收益 +%d 金币 · 自动烹饪约 %.1f 秒"%[
    batch,estimate["ingredients"],estimate["sale"],estimate["profit"],estimate["seconds"]],15,hud.GREEN)
   value_label.name="CookingEstimate_"+key
   value_label.tooltip_text="按今日普通品质卖价估算。行情随日期变化，装车时锁价。星级、异色与巨型批次按现有规则另计。"
   var points: int=Farm.kitchen.mastery(Farm,key)
   var unlocked: bool=Farm.kitchen.auto_unlocked(Farm,key)
   hud.text(box,"%s · 熟练度 %d / 100"%[Farm.kitchen.mastery_label(Farm,key),points],15,hud.GREEN)
   var mastery_bar=ProgressBar.new()
   mastery_bar.name="Mastery_"+key
   mastery_bar.value=points
   mastery_bar.show_percentage=false
   mastery_bar.custom_minimum_size.y=10
   box.add_child(mastery_bar)
   hud.text(box,"自动烹饪已解锁" if unlocked else "还需 %d 熟练度解锁自动烹饪"%(100-points),14,hud.MUTED)
   var selected_key: String=key
   var manual=hud.button(box,"手动烹饪 · "+Methods.TOOLS[Methods.preferred(key)]["tool"],func():steps.begin(selected_key,batch),"",Vector2(292,36))
   manual.disabled=not available
   manual.name="ManualCook_"+key
   var automatic=hud.button(box,"自动烹饪 · %d 份"%batch,func():Farm.kitchen.start(Farm,selected_key,batch);refresh(true),"",Vector2(292,38))
   automatic.disabled=not available or not unlocked
   automatic.name="Cook_"+key
  else:
   var clue=hud.text(box,"味道线索\n"+Farm.kitchen.CLUES[key],18,hud.MUTED);clue.custom_minimum_size=Vector2(292,120);clue.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 if not Farm.cooking_trials.is_empty():
  var last: Dictionary=Farm.cooking_trials.back();result_art.texture=Art.texture(last["result"])
  var analysis: Dictionary=last.get("marks",{})
  var details:=PackedStringArray()
  if not analysis.is_empty():
   details.append("%d 分"%int(last["score"]))
   for key in Methods.POINTS:
    if analysis.has(key):details.append("%s %s"%[Methods.LABELS[key],int(analysis[key])])
  var review: String="   ".join(details) if not details.is_empty() and last["result"]!="hodgepodge" else last["hint"]
  result_text.text=("发现新食谱 · " if last["new"] else "最近试做 · ")+Farm.PRODUCTS[last["result"]]["name"]+" · "+"★".repeat(int(last.get("stars",1)))+"\n"+review
 call_deferred("_center_panel")


func _process(_delta: float) -> void:
 if not panel or not panel.visible:return
 if not _notice.is_empty() and Time.get_ticks_msec()>=_notice_until:
  _notice=""
  _refresh_countdown()
 elif not Farm.kitchen_data.is_empty():_refresh_countdown()

func _refresh_countdown() -> void:
 if Farm.kitchen_data.is_empty():
  var current_order: String=Farm.dish_mail.progress(Farm)
  status.text=current_order if not current_order.is_empty() else "炉火空闲 · 找到的配方会自动记进手账"
  if not _notice.is_empty():status.text=_notice
  progress.value=0.
  return
 var job: Dictionary=Farm.kitchen_data
 progress.value=1.-float(job["remaining"])/maxf(.001,float(job["duration"]))
 wait_time.text="已暂停" if Farm.paused else "还需 %d 秒"%ceili(job["remaining"])
 wait_note.text="摆盘完成 · 收尾后入仓" if job.has("method") else "做好后直接入仓"
 if not pages[0].visible:status.text="厨房忙碌中 · %s"%wait_time.text
 else:status.text="厨房收尾中" if job.has("method") else "炉火正在加热"
 if not _notice.is_empty():status.text=_notice

func _bait_page() -> void:
 _clear(bait_recipes)
 bait_recipes.add_theme_constant_override("separation",14)
 hud.text(bait_recipes,"手作鱼饵",25)
 hud.text(bait_recipes,"用仓库食材做鱼饵。到水边选好钓法，就能从渔具袋换饵。",17,hud.MUTED)
 for key in ["dough","fruit","mash"]:
  var id: String=key
  var recipe: Dictionary=Gear.BAITS[id]
  var card: PanelContainer=hud.panel(bait_recipes,Vector2(0,91))
  var line:=HBoxContainer.new();card.add_child(line)
  var copy:=VBoxContainer.new();copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL;line.add_child(copy)
  var costs: PackedStringArray=[]
  var can_start: bool=not Farm.paused
  for item in recipe["materials"]:
   var required: int=recipe["materials"][item]
   var stock: int=Farm.lots.eligible(item)
   costs.append("%s %d/%d"%[Farm.PRODUCTS[item]["name"],stock,required])
   can_start=can_start and stock>=required
  var owned: int=Gear.data()["bait"].get(id,0)
  hud.text(copy,"%s   ·   已有 %d 份"%[recipe["name"],owned],22)
  hud.text(copy,"   +   ".join(costs)+"  →  %d 份 · "%recipe["amount"]+recipe["effect"],16,hud.MUTED)
  var button: Button=hud.button(line,"制作 %d 份"%recipe["amount"],func():
   if Gear.cook_bait(id):hud.show_toast(recipe["name"]+"已收入渔具袋");refresh(true)
  ,"fish",Vector2(151,44))
  button.name="CraftBait_"+id
  button.disabled=not can_start
 hud.button(bait_recipes,"去渔具商人处装备",func():hud.get_parent().fishing.ui.open_merchant(),"fish",Vector2(220,43))
