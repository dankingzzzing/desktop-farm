extends Node

const Steps=preload("res://scripts/cooking_steps.gd")
const STEP_TAGS:={"salt":"撒料","heat":"控火","mince":"剁馅","cut":"切片","flip":"颠勺"}

# The same route provider opens the actual round. Do not guess from tools or ingredients in the UI.
func route_caption(key:String,foods:Dictionary,choice:String,challenge:=false,short:=false) -> String:
 var route:Array=Farm.kitchen.routes_for(key,foods,choice,challenge)
 var labels:=PackedStringArray()
 for step in route:labels.append(STEP_TAGS[step])
 if short:return "→".join(labels)
 return "%d 步 · %s"%[route.size()," → ".join(labels)]

const Methods=preload("res://scripts/cooking_methods.gd")
const ToolRack=preload("res://scripts/cooking_tool_rack.gd")
const Icons=preload("res://scripts/craft_icons.gd")
const PANEL_SIZE:=Vector2(1084,730)
var steps: Control
var table: HBoxContainer
const Gear=preload("res://scripts/fishing_progress.gd")
const Art=preload("res://scripts/cartoon_art.gd")
const RecipeIcons42 := preload("res://scripts/recipe_icons_42.gd")
const BOOK_SHEET := preload("res://assets/ui/crayon/recipe_book.png")
# Physical rows in the artwork. Never index by the filtered recipe order.
const BOOK_TILES := [
 "beef_stew","star_milk","moon_pie","bread_pudding","veg_soup","pumpkin_soup","strawberry_milk",
 "corn_pancake","pan_fish","pork_stew","chicken_pie","duck_stew","rabbit_pot","tomato_eggs",
 "baked_pumpkin","veggie_salad","corn_chowder","egg_custard","wheat_bread","mill_bread","griddle_corn_cake",
 "claypot_beef","mortar_jam","strawberry_tart","honey_milk","honey_pancake","honey_roast_pork","cabbage_roll",
 "fish_soup","tomato_pasta","truffle_omelet","rabbit_pie","pepper_steak","roast_beef","steamed_fish",
 "crispy_fish","garden_stir_fry"
]
const ADDITION_SHEET := preload("res://assets/ui/crayon/recipe_additions.png")
const ADDITION_TILES := [
 "pumpkin_mantou","carrot_noodles","garden_chow_mein","veggie_buns","noodle_flake_soup","duck_yolk_pastry",
 "honey_pumpkin_cakes","forest_tea_cake","strawberry_bun","golden_fish_strips","corn_steamed_fish","tomato_egg_pork",
 "corn_chicken_soup","chicken_salad","fried_chicken","pumpkin_chicken","peking_duck","truffle_rabbit"
]
static var book_icons: Dictionary={}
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
var batch:=1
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
var _notice := ""
var _notice_until := 0

# The rack, pantry and pinned recipe share one stable canvas. Only the two
# collections scroll: the player's order and the stove never move off-screen.
const INK:=Color("29483e")
const NOTE:=Color("536956")
const LEAF:=Color("35604c")
const SAGE:=Color("dcebcf")
const CREAM:=Color("fffdf3")
const GRAIN:=Color("f3efdd")
const EDGE:=Color("d8ddc5")
const RUST:=Color("96451f")
const SIDE_WIDTH:=374.
var kitchen_tabs: Array[Button]=[]
var book_scroll: ScrollContainer
var book_detail: VBoxContainer
var book_filters: Array[Button]=[]
var book_group:=0
var book_key:=""
var book_listing:Control
var book_detail_frame:Control
var book_tally:Label
var book_list_count:Label
var book_folio_no:Label
var book_return_page:=3
var current_page:=3
var normal_head:HBoxContainer
var grove_nav:HBoxContainer
var normal_foot:HBoxContainer
var book_backdrop:TextureRect
var kitchen_frame:StyleBox
var grove_notice:Label

var clear_pot: Button
var pot_art: TextureRect
var order_quantity: Button
var mode_caption: Label
var pinned_clue:=""
var practice:=false
var practice_button: Button
var service_button: Button
var supply_title: Label
var practice_note: Label
var practice_ideas: VBoxContainer
const LESSONS:=[
 {"title":"晨露拌碗","tool":"mix","items":{"strawberry":2,"starberry":1,"milk":1}},
 {"title":"田园小炒","tool":"wok","items":{"tomato":1,"corn":2,"duck_egg":1}},
 {"title":"湖畔砂锅","tool":"claypot","items":{"fish":1,"tomato":1,"pumpkin":2}},
]
var batch_row: HBoxContainer
var _practice_review:=""

func _paper(fill: Color,edge: Color,pad_x:=8.,pad_y:=4.,radius:=10) -> StyleBoxFlat:
 var frame: StyleBoxFlat=hud.style(fill,radius,edge)
 frame.shadow_size=0
 frame.content_margin_left=pad_x
 frame.content_margin_right=pad_x
 frame.content_margin_top=pad_y
 frame.content_margin_bottom=pad_y
 return frame

func _skin(b: Button,kind:="quiet",font:=18) -> Button:
 var primary:=kind=="primary"
 var tab:=kind=="tab"
 var fill:=LEAF if primary else (Color.TRANSPARENT if tab else CREAM)
 var edge:=LEAF if primary else (Color.TRANSPARENT if tab else EDGE)
 b.add_theme_font_size_override("font_size",font)
 b.add_theme_color_override("font_color",CREAM if primary else INK)
 b.add_theme_color_override("font_hover_color",CREAM if primary else INK)
 b.add_theme_color_override("font_pressed_color",CREAM if primary else INK)
 b.add_theme_color_override("font_hover_pressed_color",CREAM if primary else INK)
 b.add_theme_color_override("font_disabled_color",NOTE if primary else Color("85917f"))
 b.add_theme_stylebox_override("normal",_paper(fill,edge))
 b.add_theme_stylebox_override("hover",_paper(Color("47775b") if primary else Color("edf2df"),LEAF if primary else EDGE))
 var down:=_paper(INK if primary else SAGE,INK if primary else Color("a4be93"))
 b.add_theme_stylebox_override("pressed",down)
 b.add_theme_stylebox_override("hover_pressed",down)
 b.add_theme_stylebox_override("disabled",_paper(Color("e4e8d8") if primary else Color("efeee3"),Color.TRANSPARENT))
 return b

func _tab(parent: Node,title: String,action: Callable,code: String,width: float,icon:="") -> Button:
 var b:=_skin(hud.button(parent,title,action,icon,Vector2(width,40)),"tab")
 b.name=code
 b.toggle_mode=true
 return b

func _flex(parent: Node) -> void:
 var space:=Control.new()
 space.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 space.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent.add_child(space)

func _column(parent: Node) -> VBoxContainer:
 var surface: PanelContainer=hud.panel(parent,Vector2(SIDE_WIDTH,0))
 surface.add_theme_stylebox_override("panel",_paper(GRAIN,EDGE,17,16,16))
 var column:=VBoxContainer.new()
 column.add_theme_constant_override("separation",10)
 surface.add_child(column)
 return column

func _shelf(parent: Node) -> ScrollContainer:
 var shelf:=ScrollContainer.new()
 shelf.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 shelf.size_flags_vertical=Control.SIZE_EXPAND_FILL
 shelf.follow_focus=true
 var margin:=StyleBoxEmpty.new()
 margin.content_margin_right=8
 shelf.add_theme_stylebox_override("panel",margin)
 parent.add_child(shelf)
 return shelf

func _grid(parent: Node) -> GridContainer:
 var grid:=GridContainer.new()
 grid.columns=2
 grid.add_theme_constant_override("h_separation",10)
 grid.add_theme_constant_override("v_separation",8)
 grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 parent.add_child(grid)
 return grid

func _change_batch(step: int) -> void:
 if not Farm.kitchen_data.is_empty():return
 batch=clampi(batch+step,1,10)
 refresh(true)

func _batch_row(parent: Node,book:=false):
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",6)
 parent.add_child(row)
 hud.text(row,"份数",18,INK)
 _flex(row)
 var prefix:="BookBatch" if book else "CookBatch"
 if not book:batch_row=row
 var less:=_skin(hud.button(row,"−",_change_batch.bind(-1),"",Vector2(38,40)),"quiet",21)
 less.name=prefix+"Less"
 less.tooltip_text="减少一份 · 最少 1 份"
 var sizes: Array=[1,5,10]
 if not sizes.has(batch):sizes.insert(1 if batch<5 else 2,batch)
 for n: int in sizes:
  var b:=_tab(row,str(n),func():batch=n;refresh(true),prefix+str(n),42)
  b.set_pressed_no_signal(n==batch)
  b.disabled=not Farm.kitchen_data.is_empty()
  if not book:batch_buttons[n]=b
 if not book:
  order_quantity=_tab(row,"",func():order_quantity.set_pressed_no_signal(true),"OrderBatch",42)
  order_quantity.hide()
 var more:=_skin(hud.button(row,"+",_change_batch.bind(1),"",Vector2(38,40)),"quiet",21)
 more.name=prefix+"More"
 more.tooltip_text="增加一份 · 最多 10 份"
 _batch_limits(row,prefix)

func _batch_limits(row: HBoxContainer,prefix: String) -> void:
 var busy:=not Farm.kitchen_data.is_empty()
 row.get_node(prefix+"Less").disabled=busy or batch<=1
 row.get_node(prefix+"More").disabled=busy or batch>=10

func build(owner_hud: CanvasLayer):
 hud=owner_hud
 panel=hud.panel(hud.root,PANEL_SIZE)
 panel.name="GardenKitchen"
 kitchen_frame=panel.get_theme_stylebox("panel")
 book_backdrop=TextureRect.new()
 book_backdrop.name="RecipeBookKitchenBackdrop"
 book_backdrop.texture=preload("res://assets/ui/crayon/grove_stove.png")
 book_backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 book_backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 book_backdrop.self_modulate=Color("62584c")
 book_backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
 book_backdrop.z_index=91
 hud.root.add_child(book_backdrop)
 book_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 book_backdrop.offset_left=-90
 book_backdrop.offset_right=90
 book_backdrop.offset_top=-90
 book_backdrop.offset_bottom=90
 book_backdrop.hide()
 panel.visibility_changed.connect(func(): book_backdrop.visible=panel.visible and current_page==1)
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.offset_left=-PANEL_SIZE.x*.5
 panel.offset_right=PANEL_SIZE.x*.5
 panel.offset_top=-PANEL_SIZE.y*.5
 panel.offset_bottom=PANEL_SIZE.y*.5
 panel.minimum_size_changed.connect(func():call_deferred("_center_panel"))
 var box:=VBoxContainer.new()
 box.add_theme_constant_override("separation",12)
 panel.add_child(box)
 var head:=HBoxContainer.new()
 head.add_theme_constant_override("separation",8)
 box.add_child(head)
 normal_head=head
 hud.text(head,"林间厨房   ",29,INK)
 kitchen_tabs.append(_tab(head,"自由下锅",_page.bind(0),"KitchenExperimentTab",132,"seed"))
 book_tab=_tab(head,"食谱手账",_page.bind(1),"KitchenCookbookTab",208,"leaf")
 kitchen_tabs.append(book_tab)
 kitchen_tabs.append(_tab(head,"厨房饵料",_page.bind(2),"KitchenBaitTab",132,"fish"))
 var start_tab:Button=_tab(head,"林间小灶",_page.bind(3),"GroveTab",138,"basket")
 kitchen_tabs.append(start_tab)
 head.move_child(start_tab,1)
 _flex(head)
 _skin(hud.button(head,"",hud.close_modals,"close",Vector2(42,42)),"tab").tooltip_text="关闭厨房"
 var nav:=HBoxContainer.new()
 nav.name="GroveKitchenUtility"
 nav.add_theme_constant_override("separation",8)
 box.add_child(nav)
 grove_nav=nav
 hud.text(nav,"林间厨房",20,INK)
 grove_notice=hud.text(nav,"",15,NOTE)
 grove_notice.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 grove_notice.clip_text=true
 var bait:=_skin(hud.button(nav,"厨房饵料",_page.bind(2),"fish",Vector2(115,36)),"tab",17)
 bait.name="GroveBait"
 var leave:=_skin(hud.button(nav,"退出厨房",hud.close_modals,"close",Vector2(110,36)),"tab",17)
 leave.name="GroveExit"
 _build_experiment(box)
 _build_book(box)
 bait_recipes=VBoxContainer.new()
 bait_recipes.size_flags_vertical=Control.SIZE_EXPAND_FILL
 box.add_child(bait_recipes)
 pages.append(bait_recipes)
 table=preload("res://scripts/kitchen_table.gd").new()
 box.add_child(table)
 table.setup(self)
 pages.append(table)
 var footer:=HBoxContainer.new()
 footer.add_theme_constant_override("separation",14)
 footer.custom_minimum_size.y=84
 box.add_child(footer)
 normal_foot=footer
 result_art=Art.picture(footer,"veg_soup",Vector2(58,58))
 var notes:=VBoxContainer.new()
 notes.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 notes.alignment=BoxContainer.ALIGNMENT_CENTER
 footer.add_child(notes)
 status=hud.text(notes,"",18,INK)
 status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 result_text=hud.text(notes,"",17,NOTE)
 result_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 panel.hide()
 _page(0)
 Farm.changed.connect(refresh)
 steps=Steps.new()
 steps.z_index=110
 hud.root.add_child(steps)
 steps.setup(hud)

func _build_experiment(box: VBoxContainer) -> void:
 var bench:=HBoxContainer.new()
 bench.add_theme_constant_override("separation",18)
 bench.size_flags_vertical=Control.SIZE_EXPAND_FILL
 box.add_child(bench)
 pages.append(bench)
 var left:=VBoxContainer.new()
 left.add_theme_constant_override("separation",9)
 left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 bench.add_child(left)
 rack=ToolRack.new()
 rack.picked.connect(_select_group)
 left.add_child(rack)
 rack.custom_minimum_size.y=176
 mode_row=HBoxContainer.new()
 mode_row.add_theme_constant_override("separation",8)
 mode_row.custom_minimum_size.y=40
 left.add_child(mode_row)
 mode_caption=hud.text(mode_row,"先从台面上选一件厨具。",18,NOTE)
 for id in Methods.ORDER:
  var mode:=_tab(mode_row,Methods.TOOLS[id]["name"],_select_method.bind(id),"CookwareMode_"+id,100)
  mode.icon=Icons.cookware(id)
  mode.add_theme_constant_override("icon_max_width",23)
  mode.hide()
  mode_buttons[id]=mode
 _flex(mode_row)
 service_button=_tab(mode_row,"正式出品",_set_practice.bind(false),"KitchenService",104)
 service_button.tooltip_text="按仓库库存备料。确认出品才消耗，收尾后入仓。"
 practice_button=_tab(mode_row,"创意练习",_set_practice.bind(true),"KitchenPractice",104)
 practice_button.tooltip_text="可用任意 1–6 种练习食材。不扣库存、不发奖励，保留搭配。"
 pantry_tabs=HBoxContainer.new()
 pantry_tabs.add_theme_constant_override("separation",5)
 left.add_child(pantry_tabs)
 hud.text(pantry_tabs,"备料台   ",23,INK)
 for spec in [["all","全部"],["vegetables","菜与谷"],["dairy","蛋奶蜜"],["meat","肉与鱼"],["fruit","果与菌"]]:
  var id: String=spec[0]
  _tab(pantry_tabs,spec[1],_filter_pantry.bind(id),"PantryFilter_"+id,90)
 pantry=_grid(_shelf(left))
 var column:=_column(bench)
 pot_controls=VBoxContainer.new()
 pot_controls.size_flags_vertical=Control.SIZE_EXPAND_FILL
 pot_controls.add_theme_constant_override("separation",12)
 column.add_child(pot_controls)
 var bowl:=HBoxContainer.new()
 pot_controls.add_child(bowl)
 pot_art=Art.picture(bowl,"veg_soup",Vector2(54,54))
 pot_title=hud.text(bowl,"今天试什么？",23,INK)
 pot_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 clear_pot=_skin(hud.button(bowl,"清空",func():selected.clear();refresh(true),"",Vector2(60,38)),"tab",17)
 clear_pot.name="ClearCookingPot"
 supply_title=hud.text(pot_controls,"",17,NOTE)
 supply_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 pot_rows=_grid(pot_controls)
 pot_rows.size_flags_vertical=Control.SIZE_EXPAND_FILL
 practice_ideas=VBoxContainer.new()
 practice_ideas.add_theme_constant_override("separation",6)
 pot_controls.add_child(practice_ideas)
 hud.text(practice_ideas,"搭配灵感  /  点选替换，可再改",17,NOTE)
 var options:=HBoxContainer.new()
 options.add_theme_constant_override("separation",5)
 practice_ideas.add_child(options)
 for idea in LESSONS:
  var b:=_skin(hud.button(options,idea.title,_use_idea.bind(idea),"",Vector2(0,40)),"quiet",17)
  b.name="PracticeIdea_"+idea.tool
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  b.tooltip_text="只替换练习搭配 · "+Methods.TOOLS[idea.tool]["tool"]
 practice_ideas.hide()
 pot_hint=hud.text(pot_controls,"",18,NOTE)
 pot_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 pot_hint.custom_minimum_size.y=80
 quality_toggle=_skin(hud.button(pot_controls,"食材选择：普通优先",func():Farm.cooking_best=not Farm.cooking_best;refresh(true),"",Vector2(320,42)))
 quality_toggle.name="CookingQualityPolicy"
 quality_toggle.tooltip_text="切换普通品质或精品优先"
 _batch_row(pot_controls)
 practice_note=hud.text(pot_controls,"先练一份，满意后切回正式出品。\n搭配会保留，食材按仓库重新核对。",17,LEAF)
 practice_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 practice_note.hide()
 cook_button=_skin(hud.button(pot_controls,"开始试做",_experiment,"",Vector2(320,52)),"primary",21)
 cook_button.name="StartExperiment"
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
 var track:=_paper(Color("e3e1cb"),Color("ded8c5"),0,0,5)
 progress.add_theme_stylebox_override("background",track)
 var fill:=_paper(Color("709461"),Color("709461"),0,0,5)
 progress.add_theme_stylebox_override("fill",fill)
 wait_box.add_child(progress)
 wait_time=hud.text(wait_box,"",20)
 wait_time.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 wait_note=hud.text(wait_box,"做好后直接入仓。",16,hud.MUTED)
 wait_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 wait_box.hide()

func _book_rule(host: Node) -> void:
 var rule:=ColorRect.new()
 rule.color=Color("b6946180")
 rule.custom_minimum_size.y=1
 rule.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 rule.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
 host.add_child(rule)

func _book_box(host: Node,fill: Color,edge: Color,px: int,py: int) -> VBoxContainer:
 var frame:=PanelContainer.new()
 frame.add_theme_stylebox_override("panel",_paper(fill,edge,px,py,9))
 host.add_child(frame)
 var content:=VBoxContainer.new()
 content.add_theme_constant_override("separation",9)
 frame.add_child(content)
 return content

func _book_list() -> void:
 book_detail_frame.hide()
 book_listing.show()

func _book_close() -> void:
 _page(book_return_page)

func _build_book(box: VBoxContainer) -> void:
 var page:=VBoxContainer.new()
 page.name="GroveRecipeFolio"
 page.size_flags_vertical=Control.SIZE_EXPAND_FILL
 page.add_theme_constant_override("separation",12)
 box.add_child(page)
 pages.append(page)
 var head:=HBoxContainer.new()
 head.add_theme_constant_override("separation",15)
 page.add_child(head)
 var imprint:Label=hud.text(head,"小灶  /  手记",16,Color("736648"))
 imprint.custom_minimum_size.x=124
 _book_rule(head)
 var ribbon:=PanelContainer.new()
 var title_skin:=_paper(Color("456544"),Color("b59a62"),30,6,8)
 title_skin.border_width_bottom=3
 ribbon.add_theme_stylebox_override("panel",title_skin)
 head.add_child(ribbon)
 var title:Label=hud.text(ribbon,"食 谱 手 账",29,Color("fff7d7"))
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _book_rule(head)
 var endcap:=HBoxContainer.new()
 endcap.custom_minimum_size.x=124
 endcap.alignment=BoxContainer.ALIGNMENT_END
 head.add_child(endcap)
 var close:=_skin(hud.button(endcap,"返回",_book_close,"close",Vector2(90,41)),"quiet",17)
 close.name="CloseRecipeFolio"
 close.focus_mode=Control.FOCUS_ALL
 close.tooltip_text="合上手账，回到刚才的厨房页面"
 var spread:=HBoxContainer.new()
 spread.name="OpenPages"
 spread.add_theme_constant_override("separation",12)
 spread.size_flags_vertical=Control.SIZE_EXPAND_FILL
 page.add_child(spread)
 var rail:=_book_box(spread,Color("f0e9d5"),Color("d2c3a2"),8,16)
 rail.get_parent().custom_minimum_size.x=144
 var index_caption:Label=hud.text(rail,"页签索引",19,INK)
 index_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _book_rule(rail)
 for caption in ["全部食谱","已收录","待发现","能做"]:
  var i:=book_filters.size()
  var b:=_tab(rail,caption,_filter_book.bind(i),"RecipeFilter"+str(i),0)
  b.focus_mode=Control.FOCUS_ALL
  b.custom_minimum_size.y=47
  b.add_theme_font_size_override("font_size",18)
  b.add_theme_stylebox_override("normal",_paper(Color("f8f3e4"),Color("d4c8ae"),7,5,6))
  b.add_theme_stylebox_override("hover",_paper(Color("e5e6ca"),Color("a5ae87"),7,5,6))
  var down:=_paper(Color("416449"),Color("36573d"),7,5,6)
  b.add_theme_stylebox_override("pressed",down)
  b.add_theme_stylebox_override("hover_pressed",down)
  b.add_theme_color_override("font_pressed_color",CREAM)
  b.add_theme_color_override("font_hover_pressed_color",CREAM)
  book_filters.append(b)
 var blank:=Control.new()
 blank.size_flags_vertical=Control.SIZE_EXPAND_FILL
 blank.mouse_filter=Control.MOUSE_FILTER_IGNORE
 rail.add_child(blank)
 var sprig:=Art.picture(rail,"wheat",Vector2(52,52))
 sprig.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 var idx:Label=hud.text(rail,"收 录 进 度",14,NOTE)
 idx.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 book_tally=hud.text(rail,"",24,INK)
 book_tally.name="RecipeBookProgress"
 book_tally.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 var listing:=_book_box(spread,Color("fdfaf0"),Color("d8cbaa"),12,12)
 listing.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
 book_listing=listing.get_parent()
 var list_head:=HBoxContainer.new()
 listing.add_child(list_head)
 hud.text(list_head,"菜谱目录",20,INK)
 _flex(list_head)
 book_list_count=hud.text(list_head,"",15,NOTE)
 book_list_count.tooltip_text="选择菜谱可翻阅做法或味道线索。"
 book_scroll=_shelf(listing)
 cookbook=_grid(book_scroll)
 cookbook.columns=3
 cookbook.add_theme_constant_override("h_separation",11)
 cookbook.add_theme_constant_override("v_separation",12)
 var detail:=_book_box(spread,Color("f8f2df"),Color("cabb96"),15,12)
 detail.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
 book_detail_frame=detail.get_parent()
 book_detail_frame.hide()
 var dhead:=HBoxContainer.new()
 detail.add_child(dhead)
 var back:=_skin(hud.button(dhead,"返回目录",_book_list,"",Vector2(101,37)),"quiet",16)
 back.name="BackToRecipeCards"
 back.focus_mode=Control.FOCUS_ALL
 hud.text(dhead,"灶边笔记",20,INK)
 _flex(dhead)
 book_folio_no=hud.text(dhead,"",15,NOTE)
 _book_rule(detail)
 var scroll:=_shelf(detail)
 scroll.name="RecipeDetailScroll"
 book_detail=VBoxContainer.new()
 book_detail.name="RecipeDetails"
 book_detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 book_detail.size_flags_vertical=Control.SIZE_EXPAND_FILL
 book_detail.add_theme_constant_override("separation",10)
 scroll.add_child(book_detail)

func _filter_pantry(group: String) -> void:
 pantry_group=group
 pantry.get_parent().scroll_vertical=0
 refresh(true)

func _filter_book(group: int) -> void:
 _book_list()
 book_group=group
 book_scroll.scroll_vertical=0
 book_key=""
 _refresh_book(not Farm.kitchen_data.is_empty())

func _portions(key: String) -> int:
 var capacity:=10
 var ingredients: Dictionary=Farm.kitchen.RECIPES[key].ingredients
 for id in ingredients:
  capacity=mini(capacity,floori(float(Farm.inventory.get(id,0))/int(ingredients[id])))
 return maxi(0,capacity)

func _set_max_batch(key: String) -> void:
 if book_key!=key or not Farm.kitchen_data.is_empty():return
 var amount:=_portions(key)
 if amount>0:
  batch=amount
  refresh(true)

static func _book_icon(key: String) -> Texture2D:
 if RecipeIcons42.has(key):return RecipeIcons42.texture(key)
 if book_icons.has(key):return book_icons[key]
 var index:=BOOK_TILES.find(key)
 var sheet:Texture2D=BOOK_SHEET
 if index<0:
  index=ADDITION_TILES.find(key)
  sheet=ADDITION_SHEET
 if index<0:return Art.texture(key)
 var columns:=floori(sheet.get_width()/128.0)
 var tile:=AtlasTexture.new()
 tile.atlas=sheet
 tile.region=Rect2((index%columns)*128,floori(float(index)/columns)*128,128,128)
 tile.filter_clip=true
 book_icons[key]=tile
 return tile

func _refresh_book(busy: bool) -> void:
 # Recipe numbers always refer to their original place, even after filtering.
 var known:=PackedStringArray()
 var unknown:=PackedStringArray()
 var available:=PackedStringArray()
 for key in Farm.kitchen.RECIPES:
  if Farm.recipe_book.has(key):
   known.append(key)
   if _portions(key)>0:available.append(key)
  else:unknown.append(key)
 book_filters[1].text="已收录 · "+str(known.size())
 book_filters[2].text="待发现  "+str(unknown.size())
 book_filters[3].text="能做 · "+str(available.size())
 book_filters[3].tooltip_text="已收录且库存够做至少一份原方的食谱"
 for i in book_filters.size():book_filters[i].set_pressed_no_signal(i==book_group)
 var visible_keys: PackedStringArray=[known+unknown,known,unknown,available][book_group]
 if book_key not in visible_keys:book_key="" if visible_keys.is_empty() else visible_keys[0]
 _clear(cookbook)
 book_tally.text="%d / %d"%[known.size(),Farm.kitchen.RECIPES.size()]
 book_list_count.text="%d 道"%visible_keys.size()
 for key in visible_keys:
  var recorded:=Farm.recipe_book.has(key)
  var label:String=Farm.PRODUCTS[key]["name"]
  var b:=_tab(cookbook,label,_choose_recipe.bind(key),"RecipePage_"+key,0)
  b.focus_mode=Control.FOCUS_ALL
  b.alignment=HORIZONTAL_ALIGNMENT_CENTER
  b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
  b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
  b.expand_icon=true
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  b.custom_minimum_size.y=196
  b.icon=_book_icon(key)
  b.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  b.add_theme_constant_override("icon_max_width",126)
  b.add_theme_constant_override("h_separation",10)
  b.add_theme_font_size_override("font_size",19)
  b.add_theme_color_override("font_color",INK)
  b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
  b.clip_text=true
  for state in ["normal","hover","pressed","hover_pressed"]:
   var active:bool=state in ["pressed","hover_pressed"]
   var fill:=Color("e4ecd7") if active else (Color("f3efdc") if state=="hover" else Color("fffcf2"))
   var edge:=Color("80966a") if active else Color("dcd2b7")
   var sheet:=_paper(fill,edge,9,5,7)
   sheet.border_width_bottom=4 if active else 2
   sheet.content_margin_top=30
   sheet.content_margin_bottom=12
   b.add_theme_stylebox_override(state,sheet)
  var chip:=PanelContainer.new()
  chip.name="EntrySeal"
  chip.mouse_filter=Control.MOUSE_FILTER_IGNORE
  chip.add_theme_stylebox_override("panel",_paper(Color("e1edd6") if recorded else Color("f4ecd8"),Color("cbceb1") if recorded else Color("ded0ae"),6,2,4))
  b.add_child(chip)
  chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
  chip.offset_left=8
  chip.offset_right=76
  chip.offset_top=6
  chip.offset_bottom=30
  var tag:String=("可做%d份"%_portions(key) if book_group==3 else "已收录") if recorded else "待发现"
  var seal:Label=hud.text(chip,tag,15,LEAF if recorded else Color("79643a"))
  seal.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  seal.mouse_filter=Control.MOUSE_FILTER_IGNORE
  var num:Label=hud.text(b,"№ %02d"%(Farm.kitchen.RECIPES.keys().find(key)+1),14,Color("7a765e"))
  num.mouse_filter=Control.MOUSE_FILTER_IGNORE
  num.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
  num.offset_left=-63
  num.offset_top=6
  num.offset_right=-10
  num.offset_bottom=31
  num.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
  b.tooltip_text=Farm.kitchen.RECIPES[key]["note"] if recorded else Farm.kitchen.CLUES[key]
  b.set_pressed_no_signal(book_key==key)
 _show_recipe(busy)

func _choose_recipe(key: String) -> void:
 book_key=key
 book_listing.hide()
 book_detail_frame.show()
 for b: Button in cookbook.get_children():b.set_pressed_no_signal(b.name=="RecipePage_"+key)
 (book_detail.get_parent() as ScrollContainer).scroll_vertical=0
 _show_recipe(not Farm.kitchen_data.is_empty())

func _try_clue() -> void:
 table._clear_selection()
 table._switch(0)
 _page(3)
 pinned_clue=book_key
 refresh(true)

func _show_recipe(busy: bool) -> void:
 _clear(book_detail)
 var key:=book_key
 var ordinal:int=Farm.kitchen.RECIPES.keys().find(key)
 book_folio_no.text="第 %02d 页"%(ordinal+1) if ordinal>=0 else ""
 if key.is_empty() or not Farm.recipe_book.has(key):
  var empty:=key.is_empty()
  var blank:=VBoxContainer.new()
  blank.size_flags_vertical=Control.SIZE_EXPAND_FILL
  blank.alignment=BoxContainer.ALIGNMENT_CENTER
  blank.add_theme_constant_override("separation",18)
  book_detail.add_child(blank)
  var hint_icon:=TextureRect.new()
  hint_icon.texture=Art.texture("leaf") if empty else _book_icon(key)
  hint_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  hint_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  hint_icon.custom_minimum_size=Vector2(115,115)
  blank.add_child(hint_icon)
  var heading: String="手账已集齐" if book_group==2 else "还没收录食谱"
  if book_group==3:heading="暂无能做的原方"
  if not empty:heading=Farm.PRODUCTS[key].name+" · 待发现"
  hud.text(blank,heading,26,INK).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  var note: String="试试为主料搭配不同配料，发现新的菜谱。" if empty else Farm.kitchen.CLUES[key]
  if book_group==3:note="去已收录页查看缺少的食材。" if not Farm.recipe_book.is_empty() else "先去自由下锅试做，成功后食谱会记在这里。"
  var clue: Label=hud.text(blank,note,20,NOTE)
  clue.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  clue.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  if book_group==3 and not Farm.recipe_book.is_empty():
   _skin(hud.button(book_detail,"查看已收录",_filter_book.bind(1),"",Vector2(0,52)),"primary",20)
   return
  _skin(hud.button(book_detail,"去自由下锅" if empty else "带着线索去试做",_try_clue,"",Vector2(0,52)),"primary",20).name="TryKitchenClue"
  return
 var recipe: Dictionary=Farm.kitchen.RECIPES[key]
 var head:=HBoxContainer.new()
 head.add_theme_constant_override("separation",8)
 book_detail.add_child(head)
 var dish:=TextureRect.new()
 dish.texture=_book_icon(key)
 dish.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 dish.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 dish.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 dish.custom_minimum_size=Vector2(70,70)
 dish.mouse_filter=Control.MOUSE_FILTER_IGNORE
 head.add_child(dish)
 var title:=VBoxContainer.new()
 title.alignment=BoxContainer.ALIGNMENT_CENTER
 head.add_child(title)
 hud.text(title,Farm.PRODUCTS[key]["name"],24,INK)
 hud.text(title,"最佳  "+"★".repeat(int(Farm.recipe_book[key].get("best_stars",1))),17,Color("8e5a23"))
 _flex(head)
 var capacity:=_portions(key)
 var maximum:=_skin(hud.button(head,"选满 %d 份"%capacity if capacity else "缺食材",_set_max_batch.bind(key),"",Vector2(98,38)),"quiet",16)
 maximum.name="BookBatchMax"
 maximum.tooltip_text="按现有食材选择原方份数，每锅最多 10 份。仅调整份数，不会下锅。"
 maximum.disabled=busy or capacity==0 or capacity==batch
 _batch_row(book_detail,true)
 if Farm.kitchen.Accents.NOTES.has(key):
  var flavors:=HBoxContainer.new()
  book_detail.add_child(flavors)
  hud.text(flavors,"风味手记",17,NOTE)
  for id in Farm.kitchen.Accents.NOTES[key]:
   var recorded:bool=Farm.kitchen.recorded_accents(Farm,key).has(id)
   var b:=_skin(hud.button(flavors,("✓ " if recorded else "+ ")+str(Farm.PRODUCTS[id]["name"]),_plan_accent.bind(key,id),id,Vector2(0,35)),"quiet",16)
   b.name="TryAccent_"+str(id)
   b.disabled=busy
   b.tooltip_text="%s风味 · 将原方和%s × %d 加入待选，尚不扣料。"%[Farm.kitchen.Accents.note(key,id),Farm.PRODUCTS[id].name,batch]
 var materials:=VBoxContainer.new()
 materials.size_flags_vertical=Control.SIZE_EXPAND_FILL
 book_detail.add_child(materials)
 var available:=not busy
 for ingredient in recipe["ingredients"]:
  var want: int=int(recipe["ingredients"][ingredient])*batch
  var have:=int(Farm.inventory.get(ingredient,0))
  available=available and have>=want
  var row:=HBoxContainer.new()
  materials.add_child(row)
  Art.picture(row,ingredient,Vector2(30,30))
  hud.text(row,"%s × %d"%[Farm.PRODUCTS[ingredient]["name"],want],18,INK)
  _flex(row)
  hud.text(row,"库存 %d"%have if have>=want else "还缺 %d"%(want-have),17,NOTE if have>=want else RUST)
 var estimate: Dictionary=Farm.market.cooking_preview(key,batch)
 var value_label: Label=hud.text(book_detail,"原方普通品质 · %d 份  /  加工收益 %+d 金币\n原料可卖 %d  ·  菜品预计 %d\n本锅工序：%s"%[
  batch,estimate["profit"],estimate["ingredients"],estimate["sale"],route_caption(key,recipe.ingredients,Methods.preferred(key))],17,LEAF)
 value_label.name="CookingEstimate_"+key
 value_label.tooltip_text="按今日普通品质卖价估算。行情随日期变化，装车时锁价。星级、异色与巨型批次按现有规则另计。"
 var points: int=Farm.kitchen.mastery(Farm,key)
 var unlocked: bool=Farm.kitchen.auto_unlocked(Farm,key)
 hud.text(book_detail,"%s · 熟练度 %d / 100"%[Farm.kitchen.mastery_label(Farm,key),points],17,INK)
 var mastery_bar:=ProgressBar.new()
 mastery_bar.name="Mastery_"+key
 mastery_bar.value=points
 mastery_bar.show_percentage=false
 mastery_bar.custom_minimum_size.y=8
 mastery_bar.add_theme_stylebox_override("background",progress.get_theme_stylebox("background"))
 mastery_bar.add_theme_stylebox_override("fill",progress.get_theme_stylebox("fill"))
 book_detail.add_child(mastery_bar)
 var actions:=HBoxContainer.new()
 actions.add_theme_constant_override("separation",8)
 book_detail.add_child(actions)
 var lesson:=_skin(hud.button(actions,"练习原方",_practice_recipe.bind(key),"",Vector2(99,50)),"quiet",18)
 lesson.name="PracticeRecipe_"+key
 lesson.disabled=busy
 lesson.tooltip_text="按原方和推荐厨具练一份，无需备料，不消耗库存，不入仓。"
 var manual:=_skin(hud.button(actions,"手动烹饪 · "+Methods.TOOLS[Methods.preferred(key)]["tool"],func():play_recipe(key,batch),"",Vector2(0,50)),"primary",20)
 manual.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 manual.disabled=not available
 manual.name="ManualCook_"+key
 var auto_title: String="原方复做 · %d 份"%batch if unlocked else "复做一份 · 满熟练度可批量"
 var automatic:=_skin(hud.button(book_detail,auto_title,func():repeat_recipe(key,batch),"",Vector2(0,42)))
 automatic.tooltip_text="完成本锅全部工序后出餐，不增加熟练度。满熟练度可一次做多份。"
 automatic.disabled=not available or (not unlocked and batch!=1)
 automatic.name="Cook_"+key

func repeat_recipe(key:String,count:int) -> void:
 if steps.visible or not Farm.kitchen_data.is_empty() or not Farm.recipe_book.has(key):return
 if count<1 or count>10 or (count>1 and not Farm.kitchen.auto_unlocked(Farm,key)):return
 steps.play_round(key,count,Farm.kitchen.RECIPES[key].ingredients,Methods.preferred(key),-1,false,false,true)

func _practice_recipe(key: String) -> void:
 if steps.visible or not Farm.kitchen_data.is_empty() or not Farm.recipe_book.has(key):return
 selected=Farm.kitchen.RECIPES[key].ingredients.duplicate()
 method=Methods.preferred(key)
 practice=true
 pinned_clue=""
 _notice=""
 _page(0)
 steps.play_round(key,1,selected,method,-1,false,true)

func _plan_accent(key: String,id: String) -> void:
 if steps.visible or not Farm.kitchen_data.is_empty() or not Farm.recipe_book.has(key) or Farm.kitchen.Accents.note(key,id).is_empty():return
 selected=Farm.kitchen.RECIPES[key].ingredients.duplicate()
 selected[id]=1
 method=Methods.preferred(key)
 practice=false
 pinned_clue=""
 _page(0)

func _page(index: int):
 if index==1 and current_page!=1:
  book_return_page=current_page
  _book_list()
 current_page=index
 book_backdrop.visible=panel.visible and index==1
 for i in pages.size():pages[i].visible=i==index
 for i in kitchen_tabs.size():kitchen_tabs[i].set_pressed_no_signal(i==index)
 normal_head.visible=index not in [1,3]
 grove_nav.visible=index==3
 normal_foot.visible=index not in [1,3]
 if index==1:
  panel.add_theme_stylebox_override("panel",_paper(Color("f6edd5"),Color("96784f"),16,14,13))
 elif index==3:
  panel.add_theme_stylebox_override("panel",_paper(Color("f4eedb"),Color("a08b68"),14,10,12))
 else:panel.add_theme_stylebox_override("panel",kitchen_frame)
 panel.custom_minimum_size=Vector2(1084,642) if index==3 else PANEL_SIZE
 if index not in [0,3]:pinned_clue=""
 refresh(true)

func open():
 if not Farm.construction.built("kitchen"):
  hud.buildings.open("kitchen")
  return
 _notice=""
 pinned_clue=""
 grove_notice.text=""
 table._home()
 hud.close_modals();hud.toast.hide();panel.show();hud.present_panel(panel);hud._modal_backdrop.show();_page(3);hud.call_deferred("_fit_layout")

func _center_panel() -> void:
 if not panel or not panel.visible:return
 var space:=panel.get_combined_minimum_size().max(panel.custom_minimum_size)
 panel.offset_left=-space.x*.5
 panel.offset_right=space.x*.5
 panel.offset_top=-space.y*.5
 panel.offset_bottom=space.y*.5
 hud.call_deferred("_fit_layout")

func notice(value: String) -> void:
 _notice=value
 _notice_until=Time.get_ticks_msec()+4200
 status.text=value
 if is_instance_valid(grove_notice):grove_notice.text=value

func open_order_recipe(recipe: String,amount: int) -> void:
 if not Farm.kitchen.RECIPES.has(recipe):return
 open()
 if not panel.visible:return
 pinned_clue=""
 practice=false
 selected=Farm.kitchen.RECIPES[recipe]["ingredients"].duplicate()
 batch=clampi(amount,1,10)
 method=Methods.preferred(recipe)
 _page(0)

func _set_practice(value: bool) -> void:
 if steps.visible or not Farm.kitchen_data.is_empty():return
 var leaving:=practice and not value
 practice=value
 _notice=""
 if leaving and not selected.is_empty():notice("搭配已保留 · 正式出品要扣食材，没对上食谱会做成大杂烩。")
 refresh(true)

func _use_idea(idea: Dictionary) -> void:
 if not practice or steps.visible or not Farm.kitchen_data.is_empty():return
 selected=idea.items.duplicate()
 method=idea.tool
 pinned_clue=""
 _filter_pantry("all")

func finish_practice(review: String) -> void:
 _practice_review=review
 refresh(true)

func play_recipe(key: String,count: int,period: int=-1) -> void:
 steps.play_round(key,count,Farm.kitchen.RECIPES[key].ingredients,Methods.preferred(key),period)

func _experiment():
 if method.is_empty() or steps.visible:return
 if practice:steps.begin_practice(selected,method)
 elif steps.play_round(Farm.kitchen.match_recipe(selected,method),batch,selected,method,-1,true):pinned_clue=""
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
 if step>0 and not practice and value*batch>int(Farm.inventory.get(key,0)):return
 if value>0:selected[key]=value
 else:selected.erase(key)
 refresh(true)

func _clear(parent: Node):
 for child in parent.get_children():parent.remove_child(child);child.queue_free()

func refresh(force: bool=false):
 if not panel or not panel.visible:return
 var busy=not Farm.kitchen_data.is_empty()
 rack.available=not busy
 wait_box.visible=busy
 pot_controls.visible=not busy
 if busy:
  var job: Dictionary=Farm.kitchen_data
  var key: String=job["recipe"]
  var revealed: bool=Farm.recipe_book.has(key) and not job.get("trial",false)
  wait_art.texture=_book_icon(key if revealed else "veg_soup")
  wait_title.text=("%s · %d 份"%[Farm.PRODUCTS[key]["name"],job["amount"]]) if revealed else "神秘的一锅"
 _refresh_countdown()
 quality_toggle.text="食材选择：精品优先" if Farm.cooking_best else "食材选择：普通优先"
 quality_toggle.disabled=busy
 var stamp=JSON.stringify([Farm.cooking_best,Farm.inventory_lots,Farm.inventory,busy,Farm.recipe_book,Farm.recipe_mastery,Farm.cooking_trials.size(),selected,batch,Farm.day,pantry_group,method,practice])
 if not force and stamp==_stamp:return
 _stamp=stamp
 if bait_recipes.visible:_bait_page()
 book_tab.text="食谱手账 · %d / %d"%[Farm.kitchen.known_count(Farm),Farm.kitchen.RECIPES.size()]
 if pages[0].visible:_refresh_pantry(busy)
 elif pages[1].visible:_refresh_book(busy)
 elif table.visible:table.refresh()
 if bait_recipes.visible:
  result_art.texture=Art.texture("fish")
  result_text.text="制好的鱼饵会收入渔具袋。到了水边，选好钓法后就能换饵。"
 elif practice and pages[0].visible and not busy:
  result_art.texture=Art.texture("leaf")
  result_text.text=_practice_review if not _practice_review.is_empty() else "试试同一种食材，分别用铸铁锅煎和石臼捣。切配可以跳过，每一步也能重来。"
  if not pinned_clue.is_empty() and not Farm.recipe_book.has(pinned_clue):result_text.text="手账线索  ·  "+Farm.kitchen.CLUES[pinned_clue]
 elif not pinned_clue.is_empty() and not Farm.recipe_book.has(pinned_clue):
  result_art.texture=Art.texture("leaf")
  result_text.text="手账线索  ·  "+Farm.kitchen.CLUES[pinned_clue]
 elif Farm.cooking_trials.is_empty():
  result_art.texture=Art.texture("fish")
  result_text.text="选一种主料，再加一至两种配料，配方匹配后自动进入相应烹饪。"
 else:
  var last: Dictionary=Farm.cooking_trials.back();result_art.texture=_book_icon(last["result"])
  var analysis: Dictionary=last.get("marks",{})
  var details:=PackedStringArray()
  if not analysis.is_empty():
   details.append("%d 分"%int(last["score"]))
   for key in Methods.POINTS:
    if analysis.has(key):details.append("%s %s"%[Methods.LABELS[key],int(analysis[key])])
  var review: String="   ".join(details) if not details.is_empty() and last["result"]!="hodgepodge" else last["hint"]
  result_text.text=("新风味 · " if last.get("new_accent",false) else ("发现新食谱 · " if last["new"] else "最近试做 · "))+Farm.kitchen.dish_name(Farm,last["result"],last.get("accent",""))+" · "+"★".repeat(int(last.get("stars",1)))+"\n"+review
 call_deferred("_center_panel")


func _refresh_pantry(busy: bool) -> void:
 for b in pantry_tabs.get_children():
  if b is Button:b.set_pressed_no_signal(b.name=="PantryFilter_"+pantry_group)
 var portions:=1 if practice else batch
 practice_button.set_pressed_no_signal(practice)
 service_button.set_pressed_no_signal(not practice)
 practice_button.disabled=busy
 service_button.disabled=busy
 quality_toggle.visible=not practice
 batch_row.visible=not practice
 practice_note.visible=practice
 practice_ideas.visible=practice
 supply_title.text="练习用量  /  任选 1–6 种，每种 1–9 个" if practice else "整锅用量  /  每份 2–6 种，每种 1–9 个"
 _batch_limits(batch_row,"CookBatch")
 for n in batch_buttons:
  batch_buttons[n].set_pressed_no_signal(n==batch)
  batch_buttons[n].disabled=busy
 order_quantity.visible=not batch_buttons.has(batch)
 if order_quantity.visible:
  batch_row.move_child(order_quantity,4 if batch<5 else 5)
 order_quantity.text=str(batch)
 order_quantity.set_pressed_no_signal(order_quantity.visible)
 pot_art.texture=Art.texture("veg_soup") if method.is_empty() else Icons.cookware(method)
 _clear(pantry)
 for key in Farm.kitchen.INGREDIENTS:
  if pantry_group!="all" and preload("res://scripts/market_catalog.gd").group_for(key)!=pantry_group:continue
  var active:=selected.has(key)
  var shortfall: int=0 if practice else int(selected.get(key,0))*batch-int(Farm.inventory.get(key,0))
  var card: PanelContainer=hud.panel(pantry,Vector2(0,73))
  card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var fill:=Color("f8e8d7") if shortfall>0 else (SAGE if active else CREAM)
  var edge:=Color("d49767") if shortfall>0 else (Color("a4bd90") if active else EDGE)
  card.add_theme_stylebox_override("panel",_paper(fill,edge,10,6))
  var row:=HBoxContainer.new()
  row.add_theme_constant_override("separation",6)
  card.add_child(row)
  Art.picture(row,key,Vector2(44,44))
  var supply: String="还缺 %d"%shortfall if shortfall>0 else "库存 %d"%int(Farm.inventory.get(key,0))
  if practice:
   supply="可切配" if Steps.Worktop.CUT_ART.has(key) else ("敲蛋入锅" if key in ["egg","duck_egg"] else "直接投料")
  var label: Label=hud.text(row,"%s\n%s"%[Farm.PRODUCTS[key]["name"],supply],18,RUST if shortfall>0 else INK)
  label.tooltip_text="练习食材不扣库存" if practice else Farm.lots.note(key)
  label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var less:=_skin(hud.button(row,"−",adjust.bind(key,-1),"",Vector2(40,40)),"quiet",22)
  less.disabled=busy or not active
  var count: Label=hud.text(row,str(selected.get(key,0)),20,INK)
  count.custom_minimum_size.x=19
  count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  var more:=_skin(hud.button(row,"+",adjust.bind(key,1),"",Vector2(40,40)),"quiet",22)
  more.name="AddIngredient_"+key
  more.disabled=busy or (not active and selected.size()>=6) or int(selected.get(key,0))>=9 or (not practice and int(Farm.inventory.get(key,0))<(int(selected.get(key,0))+1)*batch)
  if not active and selected.size()>=6:more.tooltip_text="这一锅已满六种，先减去一种食材。"
 _clear(pot_rows)
 pot_title.text="%d 种食材 · %d 份"%[selected.size(),portions] if not selected.is_empty() else "今天试什么？"
 clear_pot.disabled=selected.is_empty() or busy
 for key in selected:
  var row:=HBoxContainer.new()
  pot_rows.add_child(row)
  row.custom_minimum_size=Vector2(149,34)
  Art.picture(row,key,Vector2(29,29))
  hud.text(row,"%s × %d"%[Farm.PRODUCTS[key]["name"],int(selected[key])*portions],17,INK)
 rack.choose(method)
 for b: Button in rack.labels.values():
  if not b.has_theme_stylebox_override("normal"):_skin(b,"tab")
 mode_caption.text="炉火正旺，等这锅做好再选厨具。" if busy else ("先从台面上选一件厨具。" if method.is_empty() else "选择做法  ")
 for id in mode_buttons:
  var mode: Button=mode_buttons[id]
  mode.visible=not busy and not method.is_empty() and Methods.rack_key(id)==Methods.rack_key(method)
  mode.set_pressed_no_signal(id==method)
 pot_hint.text="点食材旁的 + 备料，− 放回仓库。" if method.is_empty() else "%s · %s"%[Methods.TOOLS[method]["tool"],Methods.TOOLS[method]["hint"]]
 if not method.is_empty() and not selected.is_empty():
  var key:String=Farm.kitchen.match_recipe(selected,method)
  var add:String=Farm.kitchen.accent_for(key,selected)
  if not add.is_empty():
   var flavor:String=Farm.kitchen.Accents.note(key,add)
   var ingredient:String=Farm.PRODUCTS[add].name
   if practice:pot_hint.text="%s风味 · 试配%s，不扣库存。"%[flavor,ingredient]
   else:pot_hint.text="%s风味 · 本锅额外用%s × %d（普通卖价 %d 金币）；成品按原菜出售。"%[flavor,ingredient,batch,Farm.market.price(add)*batch]
  elif Farm.kitchen.Accents.NOTES.has(key):
   var names:=PackedStringArray()
   for id in Farm.kitchen.Accents.NOTES[key]:names.append(Farm.PRODUCTS[id]["name"])
   pot_hint.text="可照原方，也可任选加一份："+" / ".join(names)
  if not practice and selected.size()>=2:
   # Reveal the workflow only once the player has actually picked a combination.
   pot_hint.text+="\n本锅工序："+route_caption(key,selected,method)
 var missing:=PackedStringArray()
 for key in selected:
  var need: int=int(selected[key])*batch-int(Farm.inventory.get(key,0))
  if not practice and need>0:missing.append("%s × %d"%[Farm.PRODUCTS[key]["name"],need])
 if not missing.is_empty():pot_hint.text="还缺 "+"、".join(missing)+"。可以减少份数。"
 pot_hint.add_theme_color_override("font_color",RUST if not missing.is_empty() else NOTE)
 var minimum:=1 if practice else 2
 cook_button.disabled=busy or method.is_empty() or selected.size()<minimum or selected.size()>6 or not missing.is_empty()
 if not missing.is_empty():cook_button.text="库存不足 · 已选 %d 份"%batch
 elif method.is_empty():cook_button.text="先选择厨具"
 elif selected.size()<minimum:cook_button.text="再选 %d 种食材"%(minimum-selected.size())
 elif practice:cook_button.text="开始练习 · 不扣库存"
 else:cook_button.text="进入操作台 · %d 份"%batch

func _process(_delta: float) -> void:
 if not panel or not panel.visible:return
 if not _notice.is_empty() and Time.get_ticks_msec()>=_notice_until:
  _notice=""
  if is_instance_valid(grove_notice):grove_notice.text=""
  _refresh_countdown()
 elif not Farm.kitchen_data.is_empty():_refresh_countdown()

func _refresh_countdown() -> void:
 if Farm.kitchen_data.is_empty():
  var current_order: String=Farm.dish_mail.progress(Farm)
  status.text=current_order if not current_order.is_empty() else "炉火空闲 · 找到的配方会自动记进手账"
  if practice and pages[0].visible:status.text="创意练习  ·  不消耗库存，不入仓，不解锁食谱与熟练度"
  if not _notice.is_empty():status.text=_notice
  progress.value=0.
  return
 var job: Dictionary=Farm.kitchen_data
 progress.value=1.-float(job["remaining"])/maxf(.001,float(job["duration"]))
 if job.get("waiting_for_save",false):
  progress.value=1.
  wait_time.text="已暂停" if Farm.paused else "%d 秒后重试入仓"%ceili(job["remaining"])
  wait_note.text="未能保存，成品保留在锅中。"
  if Farm.save_blocked():wait_time.text=Farm.save_status_text()
  status.text="等待保存 · "+wait_time.text
  return
 wait_time.text="已暂停" if Farm.paused else "还需 %d 秒"%ceili(job["remaining"])
 wait_note.text="摆盘完成 · 收尾后入仓" if job.has("method") else "做好后直接入仓"
 if not pages[0].visible:status.text="厨房忙碌中 · %s"%wait_time.text
 else:status.text="厨房收尾中" if job.has("method") else "炉火正在加热"
 if not _notice.is_empty():status.text=_notice

func _bait_page() -> void:
 _clear(bait_recipes)
 bait_recipes.add_theme_constant_override("separation",14)
 hud.text(bait_recipes,"手作鱼饵",25)
 hud.text(bait_recipes,"从仓库取材，按想钓的鱼来挑鱼饵。",18,NOTE)
 for key in ["dough","fruit","mash"]:
  var id: String=key
  var recipe: Dictionary=Gear.BAITS[id]
  var card: PanelContainer=hud.panel(bait_recipes,Vector2(0,97))
  card.add_theme_stylebox_override("panel",_paper(GRAIN,EDGE,18,12,13))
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
  hud.text(copy,"   +   ".join(costs)+"  →  %d 份 · "%recipe["amount"]+recipe["effect"],18,NOTE).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  var button: Button=_skin(hud.button(line,"制作 %d 份"%recipe["amount"],func():
   if Gear.cook_bait(id):hud.show_toast(recipe["name"]+"已收入渔具袋");refresh(true)
  ,"fish",Vector2(151,44)),"quiet",19)
  button.name="CraftBait_"+id
  button.disabled=not can_start
 var merchant:=_skin(hud.button(bait_recipes,"去渔具商人处装备  ›",func():hud.get_parent().fishing.ui.open_merchant(),"",Vector2(232,46)),"quiet",19)
 merchant.size_flags_horizontal=Control.SIZE_SHRINK_END
