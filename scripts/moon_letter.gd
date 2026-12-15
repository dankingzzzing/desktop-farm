extends RefCounted

const Story := preload("res://scripts/moon_story.gd")
const ElementPrep := preload("res://scripts/element_prep_ui.gd")
const LANDSCAPE := preload("res://assets/story/valley_moonrise.png")

const CHAPTER_NUMBERS := ["一","二","三","四","五","尾声"]
const CHAPTER_PAGES := {
 Story.Stage.BRIDGE:["被截下的货箱","皮卡停在旧桥前。车斗被翻过，贴着月亮邮戳的几箱货全被扣下了。\n查阅检查站的扣货单和防御系统日志，找出拦截指令的来历。", "旧桥遭遇"],
 Story.Stage.RUINS:["古印指向的遗迹","古印上的线纹与外婆灌渠图中的一角吻合。沿着旧渠尽头走，三块石碑围着一间没顶的石室。", "调查三块石碑"],
 Story.Stage.STUDY:["守护者的样本","饕影借月亮的饥饿吃了四百年。守卫拦车，是怕它再得到食物。\n守护者把一瓶样本交给你，试着找出送餐能量的两条支路。", "研究能量的去向"],
 Story.Stage.PIE:["把饭送到对的人手里","实验台找到了避开封印裂隙的支路。先恢复溪谷水车和运输线，再做月牙蜜派。", "安全送餐"],
 Story.Stage.FORGE:["守护者的铁砧","少了晚饭，饕影开始抢夺月亮的核心。守护者把封印坯送到了菜田南侧的铸剑工坊。稳住火候和应力，把它锻到 B 级。", "去工坊铸剑"],
 Story.Stage.CORE:["月心里的影子","月牙蜜派的能量已经送到。稳住供餐回路，按守护者教的方法挥剑切断三处紫线。\n接下来，它会第一次离开月亮。", "进入月心"],
 Story.Stage.EPILOGUE:["月亮又来写信了","今天的夜空刚刚好。我把昨天的碟子洗了，摆在窗边。\n要是你做了晚饭，能再给我留一份吗？\n—— 月亮", "今日的晚餐"]
}

var hud: CanvasLayer
var clock: Label
var selected_provision: String=""

func setup(owner: CanvasLayer) -> void:
 hud = owner

func tab_text() -> String:
 var phase: int = Farm.moon_story.stage(Farm)
 return Farm.moon_story.shortcut_text(Farm) if phase in [Story.Stage.LETTER,Story.Stage.REPLY] else "月亮主线"

func snapshot() -> Array:
 var story = Farm.moon_story
 var supplies: Dictionary = {}
 if story.needs_meal(Farm):
  for key in story.ingredients(Farm):supplies[key] = Farm.inventory.get(key,0)
 return [story.stage(Farm),story.can_claim_supplies(Farm),Farm.paused,supplies,story.meal_ready(Farm),
  story.cooking_meal(Farm),Farm.kitchen_data.is_empty(),Farm.delivery.get("moon_order_id",""),Farm.delivery.is_empty(),
  Farm.day if story.stage(Farm)==Story.Stage.EPILOGUE else 0,story.sent_today(Farm),
  Farm.inventory.get("pumpkin_soup",0),Farm.inventory.get("pan_fish",0),Farm.elements.snapshot()]

func build(parent: VBoxContainer) -> void:
 clock = null
 var phase: int = Farm.moon_story.stage(Farm)
 _banner(parent)
 var journal: Button=hud.button(parent,"查看主线记录",hud.journal_ui.open_moon_story,"app",Vector2(165,36))
 journal.name="OpenMoonJournal"
 journal.size_flags_horizontal=Control.SIZE_SHRINK_END
 var spread := HBoxContainer.new()
 spread.add_theme_constant_override("separation",14)
 parent.add_child(spread)
 var letter := _paper(spread,0,Color("fbf5e6"),Color("dfd4b8"))
 letter.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
 var sidebar := _paper(spread,330,Color("eef0e9"),Color("d7ddcf"))
 if phase >= Story.Stage.BRIDGE:
  _campaign_page(letter,sidebar,phase)
 elif phase < Story.Stage.REPLY:
  _write(letter,"一封从天上寄来的信",24)
  _write(letter,"你好，\n我已经四百年没吃过饭了。能给我送点好吃的吗？\n什么都行。",22)
  var from := _write(letter,"—— 月亮",19,hud.MUTED)
  from.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
  _write(letter,"信纸上沾着一点银粉。读到最后，它还在微微发亮。",16,hud.MUTED)
  _meal_sidebar(sidebar,phase)
 else:
  _write(letter,"月亮的回信",24)
  _write(letter,"番茄有一点酸，蛋很软。\n我差点忘了热饭是什么味道。谢谢你。",22)
  var from := _write(letter,"—— 月亮",19,hud.MUTED)
  from.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
  _write(letter,"你把信翻过来。背面的银粉，比上一封信多了不少。",16,hud.MUTED)
  _write(sidebar,"第一单已送达",23)
  _write(sidebar,"收到谢礼 · %d 金币"%Story.REWARD,17,hud.GREEN)
  _write(sidebar,"把信收进口袋，抬头往屋檐上方看一眼。",17,hud.MUTED)
  _action(sidebar,"抬头看月亮","WatchMoonrise",_show_moonrise)

func _campaign_page(letter: VBoxContainer,sidebar: VBoxContainer,phase: int) -> void:
 var copy: Array = CHAPTER_PAGES[phase]
 _write(letter,copy[0],24)
 _write(letter,copy[1],20)
 _write(sidebar,copy[2],23)
 match phase:
  Story.Stage.BRIDGE:
   _write(sidebar,"躲过冲撞后，趁守卫停下时攻击。",17,hud.MUTED)
   _story_travel(sidebar,"前往工业运输检查站","bridge")
   var replay: Button = hud.button(letter,"重看第一夜",_show_moonrise,"",Vector2(167,38))
   replay.name = "ReplayMoonrise"
  Story.Stage.RUINS:
   _write(sidebar,"沿着发光的古印去读石碑，再与守护者交谈。",17,hud.MUTED)
   _story_travel(sidebar,"前往月影古代遗迹","ruins")
  Story.Stage.STUDY:
   _write(sidebar,"带一份胡萝卜和一份小麦。样本操作在实验台最右侧的「月亮样本」。",17,hud.MUTED)
   _action(sidebar,"去实验台","OpenMoonSample",hud.lab_ui.open_moon_sample)
  Story.Stage.PIE:
   if not Farm.moon_story.water_route_open(Farm):
    _story_travel(sidebar,"前往溪谷林场","escort")
   elif Farm.delivery.get("moon_order_id") == Story.SAFE_DELIVERY_ID:
    clock = _write(sidebar,"",18,hud.GREEN)
    update_clock()
   else:
    _meal_line(sidebar)
    _meal_preparation(sidebar)
  Story.Stage.FORGE:
   _write(sidebar,"顺石板路走进工坊，在铁砧前按 E。选择封印坯，用鼠标落锤，达到 B 级即可交付。",17,hud.MUTED)
   _action(sidebar,"查看工坊位置","LocateMoonForge",func():hud.get_parent().locate_forge())
  Story.Stage.CORE:
   _write(sidebar,"带上封印剑。先稳住回路，再切断紫线，最后向饕影出手。",17,hud.MUTED)
   _travel(sidebar,"带剑前往月心","core",true)
  Story.Stage.EPILOGUE:
   var replay: Button = hud.button(letter,"重看月亮复原",_show_ending,"",Vector2(190,38))
   replay.name = "ReplayMoonEnding"
   if Farm.delivery.get("moon_order_id","") == Story.DAILY_ID:
    _write(sidebar,"晚饭已装车。送达后会收到账款。",17,hud.MUTED)
    clock = _write(sidebar,"",18,hud.GREEN)
    update_clock()
   elif Farm.moon_story.sent_today(Farm):
    _write(sidebar,"今天的晚饭已经送到。明天会收到另一道菜的订单。",17,hud.GREEN)
   else:
    _meal_line(sidebar)
    _write(sidebar,"送达可得 %d 金币。"%Story.DAILY_REWARD,17,hud.GREEN)
    _meal_preparation(sidebar)

func _story_travel(parent: VBoxContainer,title: String,route: String) -> void:
 var launch := _action(parent,title,"EnterMoonExpedition",func():
  if not hud.get_parent().open_story_expedition(route):_launch_error(parent))
 launch.disabled = not Farm.moon_story.can_story_travel(Farm,route)

func _travel(parent: VBoxContainer,title: String,destination: String,pack_food: bool=false) -> void:
 if destination in Farm.elements.COMBAT_ROUTES:
  var preparation:=ElementPrep.new()
  parent.add_child(preparation);preparation.build(hud)
 if pack_food:
  var meals := OptionButton.new()
  meals.name = "MoonProvision"
  meals.custom_minimum_size.y = 39.
  meals.add_item("不带补给")
  meals.set_item_metadata(0,"")
  meals.select(0)
  for key in ["pumpkin_soup","pan_fish"]:
   meals.add_item("南瓜浓汤 · 抵挡一次受击" if key=="pumpkin_soup" else "香煎溪鱼 · 更快再次闪避")
   var index := meals.item_count-1
   meals.set_item_metadata(index,key)
   var stocked := int(Farm.inventory.get(key,0))>0
   meals.set_item_disabled(index,not stocked)
   if stocked and selected_provision==key:meals.select(index)
  meals.item_selected.connect(func(index: int):selected_provision=String(meals.get_item_metadata(index)))
  meals.tooltip_text = "远征成功后结算一份。离开或重试会保留补给。"
  parent.add_child(meals)
 var launch := _action(parent,title,"EnterMoonExpedition",func():
  var meal := selected_provision if pack_food else ""
  var game = hud.get_parent()
  if not game.moon_expedition.enter(destination,meal):_launch_error(parent))
 launch.disabled = not Farm.moon_story.can_travel(Farm,destination)
 if Farm.paused:_write(parent,"牧场暂停中。合上信箱后按空格继续。",16,hud.MUTED)
 elif not Farm.delivery.is_empty():_write(parent,"等皮卡完成手上的订单再出发。",16,hud.MUTED)

func _launch_error(parent: VBoxContainer) -> void:
 if parent.has_node("TravelError"):return
 _write(parent,"请结束当前动作、回到岸上，再开皮卡。",16,hud.MUTED).name="TravelError"

func _banner(parent: VBoxContainer) -> void:
 var frame := Control.new()
 frame.custom_minimum_size.y = 154.
 frame.clip_contents = true
 frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
 parent.add_child(frame)
 var art := TextureRect.new()
 art.texture = LANDSCAPE
 art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
 art.mouse_filter = Control.MOUSE_FILTER_IGNORE
 frame.add_child(art)
 art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var ink := ColorRect.new()
 ink.color = Color("151e34a0")
 ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
 frame.add_child(ink)
 ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var copy := VBoxContainer.new()
 copy.add_theme_constant_override("separation",8)
 frame.add_child(copy)
 copy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 copy.offset_left = 25.0
 copy.offset_right = -25.0
 copy.offset_top = 22.0
 _write(copy,"月亮饿了",19,Color("cbd8ef"))
 var index: int = Farm.moon_story.chapter(Farm)-1
 var heading := "第%s章"%CHAPTER_NUMBERS[index] if index<5 else "终章之后"
 _write(copy,"%s · %s"%[heading,Story.CHAPTER_TITLES[index]],34,Color("fff0d6"))

func _paper(parent: Control,width: float,fill: Color,border: Color) -> VBoxContainer:
 var panel: PanelContainer = hud.panel(parent,Vector2(width,0))
 var frame: StyleBoxFlat = hud.style(fill,13,border)
 frame.shadow_size = 0
 frame.content_margin_left = 21.0
 frame.content_margin_right = 21.0
 frame.content_margin_top = 17.0
 frame.content_margin_bottom = 17.0
 panel.add_theme_stylebox_override("panel",frame)
 var body := VBoxContainer.new()
 body.add_theme_constant_override("separation",13)
 panel.add_child(body)
 return body

func _write(parent: Node,value: String,font_size: int,color: Color=Color("43594d")) -> Label:
 var label: Label = hud.text(parent,value,font_size,color)
 label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 return label

func _action(parent: Node,title: String,id: String,action: Callable) -> Button:
 var button: Button = hud.button(parent,title,action,"",Vector2(0,43))
 button.name = id
 button.add_theme_font_size_override("font_size",18)
 for state in ["normal","hover","pressed"]:
  var fill := Color("365d70") if state == "normal" else Color("416c7f")
  var style: StyleBoxFlat = hud.style(fill,9,fill)
  style.shadow_size = 0
  style.content_margin_top = 5.0
  style.content_margin_bottom = 5.0
  button.add_theme_stylebox_override(state,style)
 for key in ["font_color","font_hover_color","font_pressed_color"]:
  button.add_theme_color_override(key,Color("fffae8"))
 return button

func _meal_line(parent: VBoxContainer) -> void:
 var id: String = Farm.moon_story.current_recipe(Farm)
 var food := HBoxContainer.new()
 food.add_theme_constant_override("separation",10)
 parent.add_child(food)
 hud.icon(food,id,50)
 var name_label := _write(food,"%s × 1"%Farm.PRODUCTS[id]["name"],22)
 name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _meal_sidebar(parent: VBoxContainer,phase: int) -> void:
 var story = Farm.moon_story
 _meal_line(parent)
 match phase:
  Story.Stage.LETTER:
   _write(parent,"月亮说什么都行。先做一份家常菜吧。",17,hud.MUTED)
   _action(parent,"接下第一单","AcceptMoonOrder",func():story.accept(Farm))
  Story.Stage.PREPARE:
   _meal_preparation(parent)
  Story.Stage.SHIPPING:
   _write(parent,"皮卡已经出发。过一会儿，看看信箱里有没有回音。",17,hud.MUTED)
   clock = _write(parent,"",18,hud.GREEN)
   update_clock()

func _meal_preparation(parent: VBoxContainer) -> void:
 var story = Farm.moon_story
 if story.meal_ready(Farm):
  _write(parent,"晚饭已经入仓，可以装上一份。",17,hud.GREEN)
  var submit := _action(parent,"装车送给月亮","DispatchMoonOrder",_dispatch)
  submit.disabled = not story.can_dispatch(Farm)
  if Farm.paused:_write(parent,"牧场已暂停。合上信箱后按空格继续。",16,hud.MUTED)
  elif not Farm.delivery.is_empty():_write(parent,"皮卡正在送货，等它回来就能装车。",16,hud.MUTED)
  return
 if story.cooking_meal(Farm):
  clock = _write(parent,"",18,hud.GREEN)
  update_clock()
  return
 var needed: Dictionary = story.ingredients(Farm)
 for key in needed:
  var row := HBoxContainer.new()
  row.add_theme_constant_override("separation",10)
  parent.add_child(row)
  hud.icon(row,key,28)
  var have := mini(int(Farm.inventory.get(key,0)),int(needed[key]))
  _write(row,"%s   %d / %d"%[Farm.PRODUCTS[key]["name"],have,needed[key]],17)
 var recipe: String = story.current_recipe(Farm)
 var prep := _action(parent,"去做"+String(Farm.PRODUCTS[recipe]["name"]),"CookMoonOrder",func():hud.kitchen_ui.open_moon_recipe())
 prep.disabled = not story.can_cook(Farm)
 if Farm.paused:_write(parent,"牧场已暂停。合上信箱后按空格继续。",16,hud.MUTED)
 elif not Farm.kitchen_data.is_empty():_write(parent,"炉上还有一锅，等它做完再来。",16,hud.MUTED)
 elif prep.disabled:
  var note := "成熟番茄可以直接收获。鸡蛋在鸡舍的蛋窝里。" if recipe==Story.RECIPE else "把上面缺少的食材补齐就能开火。"
  _write(parent,note,16,hud.MUTED)
 if story.can_claim_supplies(Farm):
  var supplies: Button = hud.button(parent,"领用邻居的备料",func():story.claim_supplies(Farm),"",Vector2(0,35))
  supplies.name = "ClaimMoonIngredients"
  supplies.tooltip_text = "补足首单缺少的番茄和鸡蛋，可领取一次。"

func update_clock() -> void:
 if not is_instance_valid(clock) or not clock.is_visible_in_tree():return
 var ship: bool = Farm.moon_story.is_shipment(Farm.delivery)
 var seconds := ceili(float(Farm.delivery.get("seconds",0.))) if ship else ceili(float(Farm.kitchen_data.get("remaining",0.)))
 var next := "牧场已暂停" if Farm.paused else ("%s · 约 %d 秒"%["送餐中" if ship else "锅里正煮着",seconds])
 if clock.text != next:clock.text = next

func _dispatch() -> void:
 if Farm.moon_story.dispatch(Farm):hud.close_modals()

func _show_moonrise() -> void:
 if not Farm.moon_story.read_reply(Farm):return
 hud.close_modals()
 hud.moonrise.play()


func _show_ending() -> void:
 hud.close_modals()
 hud.moonrise.play(true)
