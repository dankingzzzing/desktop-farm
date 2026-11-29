extends Node
var hud: CanvasLayer
var plot_panel: PanelContainer
var book_panel: PanelContainer
var plot_index := -1
var plot_title: Label
var plot_state: Label
var moisture: ProgressBar
var modes: HBoxContainer
var growth: ProgressBar
var choose: OptionButton
var actions: Dictionary = {}
var crop_keys: Array = []
var book_grid: GridContainer
var book_detail: VBoxContainer
var crop_art: TextureRect
var forecast: Label
var seed_cards: Dictionary={}
var book_tab := "animals"
var book_key := "cow"

func build(owner_hud: CanvasLayer) -> void:
 hud=owner_hud;crop_keys=Farm.CROP_DATA.keys()
 plot_panel=hud.panel(hud.root,Vector2(820,760));plot_panel.name="FieldCare"
 plot_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 plot_panel.offset_left=-410;plot_panel.offset_right=410;plot_panel.offset_top=-380;plot_panel.offset_bottom=380
 var body:=VBoxContainer.new();body.add_theme_constant_override("separation",12);plot_panel.add_child(body)
 var top:=HBoxContainer.new();body.add_child(top);hud.icon(top,"seed",32)
 plot_title=hud.text(top,"我的小菜园",25);plot_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hud.button(top,"",hud.close_modals,"close",Vector2(38,38))
 var summary:=HBoxContainer.new();summary.add_theme_constant_override("separation",16);body.add_child(summary)
 crop_art=hud.icon(summary,"carrot",82);crop_art.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var details:=VBoxContainer.new();details.size_flags_horizontal=Control.SIZE_EXPAND_FILL;summary.add_child(details)
 plot_state=hud.text(details,"",18);plot_state.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;plot_state.custom_minimum_size=Vector2(640,46)
 forecast=hud.text(details,"",14,hud.MUTED);forecast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;forecast.custom_minimum_size.x=640
 growth=ProgressBar.new();growth.custom_minimum_size=Vector2(760,14);growth.show_percentage=false
 growth.add_theme_stylebox_override("background",hud.style(Color("e9e5d2"),8));growth.add_theme_stylebox_override("fill",hud.style(Color("a1bc7d"),8));body.add_child(growth)
 moisture=ProgressBar.new();moisture.show_percentage=false;moisture.custom_minimum_size=Vector2(760,8);body.add_child(moisture)
 moisture.add_theme_stylebox_override("background",hud.style(Color("e9eee7"),4));moisture.add_theme_stylebox_override("fill",hud.style(Color("91b9b5"),4))
 hud.text(body,"种子手账  /  菜园日常与幻想种植",18)
 var seed_scroll:=ScrollContainer.new();seed_scroll.custom_minimum_size.y=170;seed_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;body.add_child(seed_scroll)
 var seed_row:=GridContainer.new();seed_row.columns=6;seed_row.add_theme_constant_override("h_separation",12);seed_row.add_theme_constant_override("v_separation",6);seed_scroll.add_child(seed_row)
 choose=OptionButton.new();choose.hide();body.add_child(choose)
 for key in crop_keys:
  choose.add_item(Farm.CROP_DATA[key]["name"])
  var card:=VBoxContainer.new();seed_row.add_child(card);card.add_theme_constant_override("separation",3)
  var pick:=Button.new();pick.custom_minimum_size=Vector2(112,52);pick.tooltip_text=Farm.CROP_DATA[key]["tip"];card.add_child(pick)
  var icon:=TextureRect.new();icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.texture=hud.Cartoon.texture(key);icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);icon.offset_left=18;icon.offset_right=-18;icon.offset_top=6;icon.offset_bottom=-6;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;pick.add_child(icon)
  pick.pressed.connect(func():Farm.selected_crop=key;refresh())
  seed_cards[key]=pick
  var label: Label=hud.text(card,Farm.CROP_DATA[key]["name"],13);label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 choose.item_selected.connect(func(i):Farm.selected_crop=crop_keys[i];refresh())
 modes=HBoxContainer.new();modes.add_theme_constant_override("separation",10);body.add_child(modes)
 for i in Farm.cultivation.MODES.size():
  var mode_index: int=i;var spec: Dictionary=Farm.cultivation.MODES[i]
  var pick=hud.button(modes,spec["name"],func():Farm.planting_mode=mode_index;refresh(),"",Vector2(245,40));pick.name="CultivationMode%d"%i;pick.tooltip_text=spec["tip"]
 var grid:=GridContainer.new();grid.columns=2;grid.add_theme_constant_override("h_separation",12);grid.add_theme_constant_override("v_separation",10);body.add_child(grid)
 for spec in [["plant","种下这一畦","seed"],["water","给菜苗喝水","water"],["weed","拔除杂草","leaf"],["pest","捉走小虫","paw"],["harvest","收下成熟蔬菜","basket"],["all","所有空田播同种","seed"]]:
  var action: String=spec[0]
  actions[action]=hud.button(grid,spec[1],func():act(action),spec[2],Vector2(375,44))
 var spacer:=Control.new();spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(spacer)
 hud.text(body,"杂草与小虫也可直接点击清理。雨天会自动浇水。",13,hud.MUTED)
 hud.button(body,"打开作物手帐 · 查看种植与今日价格",func():open_book("crops"),"leaf",Vector2(760,40))
 plot_panel.hide()
 book_panel=hud.panel(hud.root,Vector2(1060,680));book_panel.name="FieldGuide"
 book_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 book_panel.offset_left=-530;book_panel.offset_right=530;book_panel.offset_top=-340;book_panel.offset_bottom=340
 var book:=VBoxContainer.new();book.add_theme_constant_override("separation",16);book_panel.add_child(book)
 var title:=HBoxContainer.new();book.add_child(title)
 var label: Label=hud.text(title,"牧场图鉴",28);label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 hud.button(title,"",hud.close_modals,"close",Vector2(36,36))
 var tabs:=HBoxContainer.new();tabs.add_theme_constant_override("separation",12);book.add_child(tabs)
 hud.button(tabs,"动物 · 11种",func():book_tab="animals";book_key="cow";_book_refresh(),"paw",Vector2(230,43))
 hud.button(tabs,"异色手帐",func():hud.actions.open_guide(),"heart",Vector2(230,43))
 hud.button(tabs,"作物 · %d种"%Farm.CROP_DATA.size(),func():book_tab="crops";book_key=Farm.selected_crop;_book_refresh(),"seed",Vector2(230,43))
 var content:=HBoxContainer.new();content.add_theme_constant_override("separation",20);content.size_flags_vertical=Control.SIZE_EXPAND_FILL;book.add_child(content)
 book_grid=GridContainer.new();book_grid.columns=4;book_grid.custom_minimum_size=Vector2(640,450);book_grid.add_theme_constant_override("h_separation",9);book_grid.add_theme_constant_override("v_separation",9);content.add_child(book_grid)
 book_detail=VBoxContainer.new();book_detail.custom_minimum_size=Vector2(300,450);book_detail.add_theme_constant_override("separation",13);content.add_child(book_detail)
 hud.text(book,"观察已经陪伴的动物、种过的作物与累计收获。",13,hud.MUTED)
 book_panel.hide();Farm.changed.connect(refresh)

func open_plot(i: int) -> void:
 if i<0 or i>=Farm.plots.size():return
 hud.close_modals();plot_index=i;plot_panel.show();hud._modal_backdrop.show();hud.present_panel(plot_panel);refresh()

func open_book(tab: String = "animals") -> void:
 hud.close_modals();book_tab=tab;book_key="cow" if tab=="animals" else Farm.selected_crop
 book_panel.show();hud._modal_backdrop.show();_book_refresh()

func close() -> void:
 plot_panel.hide();book_panel.hide()

func act(action: String) -> void:
 if plot_index<0:return
 if action=="plant":Farm.plant_plot(plot_index)
 elif action=="all":Farm.plant_empty()
 else:Farm.tend_plot(plot_index,action)
 refresh()

func refresh() -> void:
 if not plot_panel.visible or plot_index<0 or plot_index>=Farm.plots.size():return
 var p: Dictionary=Farm.plots[plot_index];var crop: String=p["crop"]
 var empty:=crop=="";var mature: bool=not empty and float(p["progress"])>=1
 plot_title.text="第 %02d 畦 · %s"%[plot_index+1,"待播种" if empty else Farm.CROP_DATA[crop]["name"]]
 var notes: Array[String]=[]
 if p.get("weeds",false):notes.append("需要除草")
 if p.get("pests",false):notes.append("叶间有小虫")
 if not p["watered"]:notes.append("土壤偏干")
 plot_state.text="选好种子，再种下一轮期待。" if empty else ("成熟了，可以收获。" if mature else "正在生长 · "+("照顾得很好" if notes.is_empty() else " / ".join(notes)))
 var selected: String=Farm.selected_crop if empty else crop
 crop_art.texture=hud.Cartoon.texture(selected)
 if empty and Farm.planting_mode==2 and selected not in Farm.cultivation.GIANT_CROPS:Farm.planting_mode=0
 var info: Dictionary=Farm.CROP_DATA[selected]
 var cfg: Dictionary=Farm.cultivation.PROFILES[selected]
 var remaining:=ceili((1.-float(p["progress"]))*float(info["grow_seconds"])/(1.+float(cfg["bonus"]) if p["watered"] else .58))
 var result: Dictionary=Farm.cultivation.result(p) if mature else {}
 var span: Vector2i=cfg["range"]
 forecast.text=("基础 %d 秒 · 产量 %d–%d 份 · 湿润生长 +%d%% · 每次供水约 %d 秒"%[info["grow_seconds"],span.x,span.y,int(cfg["bonus"]*100),cfg["water"]]) if empty else ("进度 %d%% · 水分 %d%% · %s"%[int(p["progress"]*100),int(p.get("moisture",0.)),("★".repeat(int(result["stars"]))+" · %d 份"%int(result["amount"])) if mature else "按当前状态约 %d 秒"%remaining])
 if not empty and p.get("giant",false):plot_title.text+=" · 巨果"
 if not empty and p.get("variant","plain")!="plain":plot_title.text+=" · 异色"
 moisture.value=float(p.get("moisture",0.));moisture.visible=not empty
 modes.visible=empty
 for i in modes.get_child_count():
  var b=modes.get_child(i);b.add_theme_stylebox_override("normal",hud.style(Color("dde8d2") if Farm.planting_mode==i else Color("f5f4e9"),9))
  b.disabled=i==2 and selected not in Farm.cultivation.GIANT_CROPS
 growth.value=0. if empty else float(p["progress"])*100
 choose.select(crop_keys.find(Farm.selected_crop));choose.disabled=not empty
 for key in seed_cards:
  seed_cards[key].disabled=not empty or Farm.journey.level()<int(Farm.CROP_DATA[key].get("level",1))
  seed_cards[key].add_theme_stylebox_override("normal",hud.style(Color("dce8c8") if key==Farm.selected_crop else Color("f6efd9"),12))
 actions["plant"].visible=empty;actions["plant"].disabled=Farm.seeds<Farm.cultivation.seed_cost(selected) or Farm.journey.level()<int(info.get("level",1))
 actions["plant"].text="种下"+info["name"]+" · 种子 -%d"%Farm.cultivation.seed_cost(selected)
 actions["all"].visible=empty;actions["all"].disabled=Farm.seeds<=0
 actions["water"].visible=not empty;actions["water"].disabled=float(p.get("moisture",0.))>82. or mature
 actions["water"].text="水分 %d%% · 暂时充足"%int(p.get("moisture",0.)) if float(p.get("moisture",0.))>82. else "补浇水 · 湿润生长 +%d%%"%int(cfg["bonus"]*100)
 actions["weed"].visible=p.get("weeds",false);actions["weed"].disabled=false
 actions["pest"].visible=p.get("pests",false);actions["pest"].disabled=false
 actions["harvest"].visible=not empty;actions["harvest"].disabled=not mature
 actions["harvest"].text="收下 %d 份%s"%[int(result["amount"]),info["name"]] if mature else "慢慢长大 · %d%%"%int(p["progress"]*100)

func _clear(parent: Node) -> void:
 for child in parent.get_children():parent.remove_child(child);child.queue_free()

func _picture(parent: Node,key: String,size: int) -> void:
 var path: String="res://assets/ui/animals/%s.png"%key if book_tab=="animals" else "res://assets/ui/crops/%s.png"%key
 var image:=TextureRect.new();image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.texture=hud.Cartoon.texture(key) if book_tab=="crops" else load(path) if ResourceLoader.exists(path) else load("res://assets/ui/seed.svg")
 image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 image.custom_minimum_size=Vector2(size,size);parent.add_child(image)

func _book_refresh() -> void:
 _clear(book_grid);_clear(book_detail)
 var data: Dictionary=Farm.CATALOG if book_tab=="animals" else Farm.CROP_DATA
 for key in data:
  var card: PanelContainer=hud.panel(book_grid,Vector2(150,140))
  card.add_theme_stylebox_override("panel",hud.style(Color("e8efda") if key==book_key else Color("f5eedc"),12))
  var body:=VBoxContainer.new();body.add_theme_constant_override("separation",2);card.add_child(body)
  _picture(body,key,64)
  var discovered: bool=Farm.discovered_animals.get(key,false) if book_tab=="animals" else Farm.discovered_crops.get(key,false)
  hud.button(body,data[key]["name"]+(" · 已记录" if discovered else ""),func():book_key=key;_book_refresh(),"",Vector2(112,34))
 _picture(book_detail,book_key,180)
 var item: Dictionary=data[book_key]
 hud.text(book_detail,item["name"],25)
 if book_tab=="animals":
  var count:=0
  for a in Farm.animals:
   if a["type"]==book_key:count+=1
  hud.text(book_detail,"正在陪伴：%d 位"%count,17)
  hud.text(book_detail,"野生动物 · 请保持自然栖息地" if book_key=="goata" else ("长大后才会产蛋" if book_key=="chick" else "产出："+Farm.PRODUCTS[item["product"]]["name"]),17)
  var zones:= {"cow":"牛棚","sheep":"羊舍","pig":"猪舍","chicken":"鸡舍","chick":"鸡舍","rabbit":"兔子繁育小院","duck":"池塘岸边鸭窝","cat":"猫舍","dog":"狗舍","alpaca":"双羊驼小木屋","goata":"野生溪谷与岩坡"}
  hud.text(book_detail,"住处："+zones[book_key],16)
  var note: Label=hud.text(book_detail,"饿了会去吃东西，口渴会喝水；雨天回自己的小屋休息。鸭子会上岸进窝，雨停后再回池塘游泳。",16,hud.MUTED)
  note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.custom_minimum_size=Vector2(285,90)
  if book_key in ["chick","duck"]:note.text="黄鸭是宝宝鸭，会和小鸡一样跟着家长活动，累计在线约 2 小时长大。鸡鸭小屋各有 8 个床位。窝里的蛋可点击收取，每只成年鸡鸭每天最多一枚；留蛋游玩约 8 分钟尝试孵化，满员时保留蛋。"
  elif book_key=="goata":note.text="山羊是野生动物，不占家养名额，也不能购买或采奶。它们在溪谷岩坡觅食、喝水，并按各自节律休息。"
 else:
  var note: Label=hud.text(book_detail,item["tip"],16,hud.MUTED);note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.custom_minimum_size=Vector2(285,92)
  var cfg: Dictionary=Farm.cultivation.PROFILES[book_key];var span: Vector2i=cfg["range"]
  hud.text(book_detail,"基础 %d 秒 · 产量 %d–%d 份"%[item["grow_seconds"],span.x,span.y],16)
  hud.text(book_detail,"湿润生长 +%d%% · 单次供水约 %d 秒"%[int(cfg["bonus"]*100),cfg["water"]],15)
  hud.text(book_detail,"Lv.%d 解锁 · 基础 %d 颗种子"%[int(item.get("level",1)),int(item.get("seed_cost",1))],15)
  hud.text(book_detail,"今日售价 %d 金币 / 份 · 每天浮动"%Farm.unit_price(book_key),16)
  hud.text(book_detail,"累计收获 %d 份"%int(Farm.harvest_records.get(book_key,0)),16)
  hud.button(book_detail,"选为下次播种的种子",func():Farm.selected_crop=book_key;hud.show_toast("下次播种："+item["name"]),"seed",Vector2(285,42))
