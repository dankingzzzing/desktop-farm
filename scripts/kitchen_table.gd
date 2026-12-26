extends HBoxContainer

const Week=preload("res://scripts/kitchen_week.gd")
const Methods=preload("res://scripts/cooking_methods.gd")
const Art=preload("res://scripts/cartoon_art.gd")
const STOVE=preload("res://assets/ui/crayon/grove_stove.png")
const HOME:=0
const PREP:=1
const PICKER:=2
# Every approved recipe starts with exactly one of these nine main foods.
const MAIN_PRODUCTS := ["wheat","flour","milk","fish","pork","chicken_meat","duck_meat","beef","rabbit_meat"]
const GOLD:=Color("ba9355")
const PARCHMENT:=Color("fbefd4")
const DARK_WOOD:=Color("5b412c")
var ui: Node
var left: VBoxContainer
var right: VBoxContainer
var choices: GridContainer
var guide: Label
var picked: Array=[]
var target:=""
var matches: Array=[]
var weekly:=false
var home:TextureRect
var prep:HBoxContainer
var picker:VBoxContainer
var picker_nav:VBoxContainer
var picker_scroll:ScrollContainer
var ingredient_group:=0
var view:=HOME

func _home() -> void:
 view=HOME
 refresh()

func _surface(parent:Node, fill:Color, edge:Color, px:=10., py:=8., radius:=14)->PanelContainer:
 var panel:=PanelContainer.new()
 panel.add_theme_stylebox_override("panel",ui._paper(fill,edge,px,py,radius))
 parent.add_child(panel)
 return panel

func _dock(control:Control,ax:float,ay:float,x:float,y:float,w:float,h:float)->void:
 control.anchor_left=ax
 control.anchor_right=ax
 control.anchor_top=ay
 control.anchor_bottom=ay
 control.offset_left=x
 control.offset_top=y
 control.offset_right=x+w
 control.offset_bottom=y+h

func _label(parent:Node,value:String,font:int,tint:Color,center:=false)->Label:
 var l:Label=ui.hud.text(parent,value,font,tint)
 if center:l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 return l

func _column(parent:Node,gap:=8)->VBoxContainer:
 var c:=VBoxContainer.new()
 c.add_theme_constant_override("separation",gap)
 parent.add_child(c)
 return c

func _row(parent:Node,gap:=8)->HBoxContainer:
 var c:=HBoxContainer.new()
 c.add_theme_constant_override("separation",gap)
 parent.add_child(c)
 return c

func _button(parent: Node,label: String,action: Callable,icon: Texture2D=null,active:=false,height:=58) -> Button:
 var b: Button=ui._skin(ui.hud.button(parent,label,action,"",Vector2(0,height)),"primary" if active else "quiet",18)
 b.size_flags_horizontal=SIZE_EXPAND_FILL
 b.icon=icon
 b.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 b.add_theme_constant_override("icon_max_width",48)
 b.add_theme_constant_override("h_separation",10)
 if icon:b.alignment=HORIZONTAL_ALIGNMENT_LEFT
 return b

func _accent(b:Button)->void:
 b.add_theme_stylebox_override("normal",ui._paper(Color("35604c"),Color("e6cc92"),12,6,14))
 b.add_theme_stylebox_override("hover",ui._paper(Color("47775b"),Color("fff2cd"),12,6,14))

func _landing() -> void:
 ui._clear(home)
 var period:=Week.week(Farm)
 var data:=Week.ledger(Farm)
 var pts:=int(data.get("points",0))
 var claimed:=int(data.get("claimed",0))
 var title:=_surface(home,Color("2b4136ed"),GOLD,14,8,14)
 var name_group:=_column(title,0)
 _label(name_group,"林间小灶",25,ui.CREAM)
 _label(name_group,"第 %d 周 · 慢慢做一顿热乎饭"%[period+1],14,Color("f5dfae"))
 _dock(title,0,0,18,16,274,68)

 # Keep the scene open in the middle. The utility entrances sit at its edge.
 var utilities:=_row(home,8)
 _dock(utilities,1,0,-320,16,302,52)
 var book:=_button(utilities,"食谱手账  %d/%d"%[Farm.kitchen.known_count(Farm),Farm.kitchen.RECIPES.size()],ui._page.bind(1),Art.texture("leaf"),false,52)
 book.name="HomeBook"
 book.add_theme_font_size_override("font_size",17)
 book.add_theme_constant_override("icon_max_width",28)
 var free:=_button(utilities,"自由下锅",ui._page.bind(0),null,false,52)
 free.add_theme_font_size_override("font_size",16)

 var rewards:=_surface(home,Color("fff8e7f5"),GOLD,12,9,16)
 _dock(rewards,0,1,18,-141,568,124)
 var group:=_column(rewards,7)
 var line:=_row(group,8)
 _label(line,"香气奖励",20,DARK_WOOD)
 _label(line,str(pts),24,ui.LEAF)
 ui._flex(line)
 if claimed<Week.GOALS.size():
  var ready:bool=pts>=Week.GOALS[claimed]
  var claim:=_button(line,"领取种子 ×%d"%Week.GIFTS[claimed] if ready else "还差 %d 香气"%(Week.GOALS[claimed]-pts),_claim,null,ready,32)
  claim.size_flags_horizontal=SIZE_SHRINK_END
  claim.add_theme_font_size_override("font_size",16)
  claim.disabled=not ready
 else:
  _label(line,"奖励已领完",16,ui.NOTE)
 var track:=_row(group,5)
 for i in Week.GOALS.size():
  var reached:bool=pts>=Week.GOALS[i]
  var cell:=_surface(track,ui.SAGE if reached else Color("f2e8cd"),GOLD if i==claimed else Color("d9caab"),3,4,8)
  cell.size_flags_horizontal=SIZE_EXPAND_FILL
  var tag:=_column(cell,0)
  _label(tag,str(Week.GOALS[i]),17,ui.LEAF if reached else DARK_WOOD,true)
  _label(tag,"已领取" if i<claimed else "种子 ×%d"%Week.GIFTS[i],12,ui.NOTE,true)
 var start:=_button(home,"继续搭配    ›" if picked else "制作美食    ›",_switch.bind(0),null,true,60)
 start.name="BeginCooking"
 start.add_theme_font_size_override("font_size",26)
 _accent(start)
 _dock(start,1,1,-270,-79,252,62)

func setup(host: Node) -> void:
 ui=host
 size_flags_vertical=SIZE_EXPAND_FILL
 add_theme_constant_override("separation",0)
 home=TextureRect.new()
 home.name="StoveHome"
 home.texture=STOVE
 home.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 home.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 home.size_flags_horizontal=SIZE_EXPAND_FILL
 home.mouse_filter=MOUSE_FILTER_IGNORE
 home.clip_contents=true
 add_child(home)

 prep=HBoxContainer.new()
 prep.name="PrepStation"
 prep.size_flags_horizontal=SIZE_EXPAND_FILL
 prep.size_flags_vertical=SIZE_EXPAND_FILL
 prep.add_theme_constant_override("separation",12)
 add_child(prep)
 var order_panel:=_surface(prep,Color("f8efd8"),Color("d8c6a3"),10,9,15)
 order_panel.custom_minimum_size.x=242
 left=_column(order_panel,6)
 right=_column(prep,6)
 right.size_flags_horizontal=SIZE_EXPAND_FILL

 picker=VBoxContainer.new()
 picker.name="IngredientSelection"
 picker.size_flags_horizontal=SIZE_EXPAND_FILL
 picker.size_flags_vertical=SIZE_EXPAND_FILL
 picker.add_theme_constant_override("separation",8)
 add_child(picker)
 var header:=_row(picker,12)
 var back:=_button(header,"‹  返回锅台",_switch.bind(0),null,false,42)
 back.name="BackToPrep"
 back.size_flags_horizontal=SIZE_SHRINK_BEGIN
 guide=_label(header,"选择食材",22,ui.INK)
 guide.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 ui._flex(header)
 var done:=_button(header,"完成选择  ›",_switch.bind(0),null,true,42)
 done.name="FinishIngredients"
 done.size_flags_horizontal=SIZE_SHRINK_END
 var picker_body:=_row(picker,14)
 picker_body.size_flags_vertical=SIZE_EXPAND_FILL
 var nav_frame:=_surface(picker_body,Color("f1e5ca"),Color("dbc9a2"),10,10,14)
 nav_frame.custom_minimum_size.x=202
 picker_nav=_column(nav_frame,10)
 var cards_frame:=_surface(picker_body,Color("fff9e9"),Color("dfd3b6"),10,8,14)
 cards_frame.size_flags_horizontal=SIZE_EXPAND_FILL
 picker_scroll=ui._shelf(cards_frame)
 choices=ui._grid(picker_scroll)
 choices.columns=3
 choices.add_theme_constant_override("h_separation",10)
 choices.add_theme_constant_override("v_separation",8)
 prep.hide()
 picker.hide()

# Existing callers use 0 for the cooking table or 1 for the weekly menu.
# Both are now on the same cooking screen; the recipe/clue calls stay valid.
func _switch(i: int) -> void:
 view=PREP
 weekly=i==1
 refresh()

func _show_picker(group:int) -> void:
 ingredient_group=clampi(group,0,1)
 view=PICKER
 refresh()
 picker_scroll.scroll_vertical=0

func _clear_selection() -> void:
 picked.clear()
 target=""
 refresh()

func _ordered_slots() -> Array:
 var slots:Array=["","",""]
 var side:=1
 for key in picked:
  if key in MAIN_PRODUCTS:
   slots[0]=key
  elif side<3:
   slots[side]=key
   side+=1
 return slots

func pick(id: String) -> void:
 if not id in Farm.kitchen.INGREDIENTS:return
 if view==HOME:view=PREP
 if id in picked:
  picked.erase(id)
 elif id in MAIN_PRODUCTS:
  # Selecting a new main ingredient replaces the one main slot, never a side.
  for key in picked.duplicate():
   if key in MAIN_PRODUCTS:picked.erase(key)
  picked.append(id)
 elif picked.filter(func(k):return not k in MAIN_PRODUCTS).size()<2:
  picked.append(id)
 else:
  ui.notice("配品已选满，先点已选配品取回一份。")
  return
 target=""
 refresh()

func _load_recipe(id: String) -> void:
 if not Farm.kitchen.RECIPES.has(id):return
 view=PREP
 target=id
 picked=Farm.kitchen.RECIPES[id].ingredients.keys()
 refresh()

func _category(group:int)->Array[String]:
 var keys:Array[String]=[]
 for key in Farm.kitchen.INGREDIENTS:
  if (key in MAIN_PRODUCTS)==(group==0):keys.append(str(key))
 return keys

# A kitchen-card-only icon. The source atlas stays unchanged. Normalise the
# visible alpha silhouette into a common square, preserving source proportions.
const INGREDIENT_ICON_SIDE:=256
const INGREDIENT_ICON_ART:=224.
static var ingredient_icons:Dictionary={}

static func _ingredient_icon(key:String)->Texture2D:
 if ingredient_icons.has(key):return ingredient_icons[key]
 var source:=Art.texture(key)
 if source==null:return null
 var pixels:Image
 if source is AtlasTexture:
  pixels=source.atlas.get_image()
  if pixels.is_compressed():pixels.decompress()
  pixels=pixels.get_region(Rect2i(source.region))
 else:
  pixels=source.get_image()
  if pixels.is_compressed():pixels.decompress()
 if pixels.is_empty():return source
 pixels.convert(Image.FORMAT_RGBA8)
 # Ignore virtually transparent atlas speckles; keep a padded border
 # around all meaningful pixels so no drawn silhouette is cut off.
 var size:=pixels.get_size()
 var raw:=pixels.get_data()
 var low:=size
 var high:=Vector2i(-1,-1)
 for y in size.y:
  for x in size.x:
   if raw[(y*size.x+x)*4+3]>=16:
    low=Vector2i(mini(low.x,x),mini(low.y,y))
    high=Vector2i(maxi(high.x,x),maxi(high.y,y))
 if high.x<low.x or high.y<low.y:return source
 var visible:=Rect2i(low,high-low+Vector2i.ONE)
 var length:=maxi(visible.size.x,visible.size.y)
 var pad:=maxi(2,ceili(length*.015))
 var area:=visible.grow(pad).intersection(Rect2i(Vector2i.ZERO,size))
 var stamp:=pixels.get_region(area)
 var ratio:=INGREDIENT_ICON_ART/float(length)
 var scaled:=Vector2i((Vector2(area.size)*ratio).round())
 stamp.resize(maxi(1,scaled.x),maxi(1,scaled.y),Image.INTERPOLATE_LANCZOS)
 var canvas:=Image.create(INGREDIENT_ICON_SIDE,INGREDIENT_ICON_SIDE,false,Image.FORMAT_RGBA8)
 canvas.fill(Color.TRANSPARENT)
 var relative:=Vector2(visible.get_center()-area.position)*ratio
 var dest:=Vector2i((Vector2.ONE*INGREDIENT_ICON_SIDE*.5-relative).round())
 canvas.blit_rect(stamp,Rect2i(Vector2i.ZERO,stamp.get_size()),dest)
 canvas.fix_alpha_edges()
 canvas.generate_mipmaps()
 var normalized:=ImageTexture.create_from_image(canvas)
 ingredient_icons[key]=normalized
 return normalized

func _card_button(parent:Node,key:String)->Button:
 var qty:=int(Farm.inventory.get(key,0))
 var active:=key in picked
 var b:=_button(parent,Farm.PRODUCTS[key].name+"\n已有："+str(qty),pick.bind(key),_ingredient_icon(key),false,78)
 b.name="Ingredient_"+key
 b.expand_icon=true
 b.alignment=HORIZONTAL_ALIGNMENT_LEFT
 b.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
 b.vertical_icon_alignment=VERTICAL_ALIGNMENT_CENTER
 b.add_theme_constant_override("icon_max_width",63)
 b.add_theme_constant_override("h_separation",9)
 b.add_theme_font_size_override("font_size",16)
 b.custom_minimum_size.x=190
 b.tooltip_text=Farm.PRODUCTS[key].name+" · 持有 "+str(qty)+( " · 点击取回" if active else " · 点击添加")
 var normal:StyleBoxFlat=ui._paper(Color("f5dfad") if active else PARCHMENT,GOLD if active else Color("dcc9a2"),9,4,12)
 normal.set_border_width_all(2 if active else 1)
 b.add_theme_stylebox_override("normal",normal)
 var hover:StyleBoxFlat=ui._paper(Color("f6e5b9"),GOLD,9,4,12)
 hover.set_border_width_all(2)
 b.add_theme_stylebox_override("hover",hover)
 b.add_theme_stylebox_override("pressed",ui._paper(ui.SAGE,ui.LEAF,9,4,12))
 b.add_theme_stylebox_override("hover_pressed",ui._paper(ui.SAGE,ui.LEAF,9,4,12))
 b.add_theme_stylebox_override("disabled",ui._paper(Color("ebe6d9"),Color("cec6b5"),9,4,12))
 b.add_theme_color_override("font_color",DARK_WOOD if not active else ui.INK)
 b.add_theme_color_override("font_hover_color",ui.INK)
 b.disabled=qty<1 and not active
 if active:
  # A second inset outline gives a clear selected state without changing icon size.
  var inset:=Panel.new()
  inset.mouse_filter=MOUSE_FILTER_IGNORE
  var ring:=StyleBoxFlat.new()
  ring.draw_center=false
  ring.border_color=Color("fffbdd")
  ring.set_border_width_all(2)
  ring.set_corner_radius_all(9)
  inset.add_theme_stylebox_override("panel",ring)
  b.add_child(inset)
  inset.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
  inset.offset_left=4
  inset.offset_top=4
  inset.offset_right=-4
  inset.offset_bottom=-4
 return b

func _refresh_picker()->void:
 ui._clear(picker_nav)
 ui._clear(choices)
 var slots:=_ordered_slots()
 guide.text="选择食材 · %s"%("主品" if ingredient_group==0 else "配品")
 _label(picker_nav,"食材分类",19,DARK_WOOD)
 for i in 2:
  var count:=1 if i==0 and slots[0]!="" else (int(slots[1]!="")+int(slots[2]!="") if i==1 else 0)
  var tab:=_button(picker_nav,("主品" if i==0 else "配品")+"    %d/%d"%[count,1 if i==0 else 2],_show_picker.bind(i),null,ingredient_group==i,60)
  tab.name="IngredientGroup"+str(i)
  tab.alignment=HORIZONTAL_ALIGNMENT_LEFT
  tab.add_theme_font_size_override("font_size",21)
  if ingredient_group==i:
   tab.add_theme_stylebox_override("normal",ui._paper(Color("a36b37"),Color("ddc28b"),14,7,10))
   tab.add_theme_stylebox_override("hover",ui._paper(Color("b47d47"),Color("fce6b4"),14,7,10))
 var help:=_label(picker_nav,"选一种主品\n再选一至两种配品。",16,ui.NOTE)
 help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _label(picker_nav,"当前搭配",17,DARK_WOOD)
 for i in 3:
  var name_text:String=Farm.PRODUCTS[slots[i]].name if slots[i]!="" else "未选择"
  var fill:Color=ui.INK if slots[i]!="" else ui.NOTE
  _label(picker_nav,("主品" if i==0 else "配品")+" · "+name_text,15,fill)
 var gap:=Control.new()
 gap.size_flags_vertical=SIZE_EXPAND_FILL
 picker_nav.add_child(gap)
 var clear:=_button(picker_nav,"清空搭配",_clear_selection,null,false,40)
 clear.disabled=picked.is_empty()
 for key in _category(ingredient_group):_card_button(choices,key)

func _refresh_match()->void:
 matches.clear()
 for id in Farm.kitchen.RECIPES:
  var items:Dictionary=Farm.kitchen.RECIPES[id].ingredients
  if picked.size()==items.size() and picked.all(func(k):return items.has(k)):matches.append(id)
 if target not in matches:target=matches[0] if not matches.is_empty() else ""

func _refresh_week()->void:
 ui._clear(left)
 var period:=Week.week(Farm)
 var menu:=Week.menu(Farm,period)
 var log:=Week.current(Farm)
 var title:=_row(left,5)
 _label(title,"本周点菜",22,ui.INK)
 ui._flex(title)
 _label(title,"%d / 6"%log.get("served",[]).size(),18,DARK_WOOD)
 _label(left,"第 %d 天换菜 · 首份 +15 香气"%(period*7+8),13,ui.NOTE)
 for key in menu.slice(0,6):
  var served:bool=key in log.get("served",[])
  var b:=_button(left,Farm.PRODUCTS[key].name+("\n已上桌" if served else "\n首份 +15 香气"),_load_recipe.bind(key),ui._book_icon(key),target==key,45)
  b.name="Weekly_"+key
  b.add_theme_font_size_override("font_size",14)
  b.expand_icon=true
  b.add_theme_constant_override("icon_max_width",42)
  b.tooltip_text="点击备齐原方 · "+Farm.kitchen.CLUES[key]
 var spring:=Control.new()
 spring.size_flags_vertical=SIZE_EXPAND_FILL
 left.add_child(spring)
 var challenge_key:String=menu[6]
 var challenge:=_button(left,"五步挑战 · "+("已完成" if log.get("challenge",false) else "难度略高")+"\n"+Farm.PRODUCTS[challenge_key].name,_challenge,ui._book_icon(challenge_key),false,59)
 challenge.name="WeeklyChallenge"
 challenge.add_theme_font_size_override("font_size",15)
 challenge.expand_icon=true
 challenge.add_theme_constant_override("icon_max_width",45)
 challenge.disabled=not Farm.kitchen_data.is_empty() or log.get("challenge",false)
 var route:String=ui.route_caption(challenge_key,Farm.kitchen.RECIPES[challenge_key].ingredients,Methods.preferred(challenge_key),true,true)
 var stages:=_label(left,route,14,DARK_WOOD,true)
 stages.name="WeeklyChallengeRoute"
 stages.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 challenge.tooltip_text="免费供料 · 完成五道工序且达到 80 分，获得 35 香气。"
 _label(left,"挑战 +35 · 首次收录 +10 · 全册 +80",13,ui.NOTE)

func _stove_preview(parent:Node)->void:
 var stove:=TextureRect.new()
 stove.name="WarmStove"
 var crop:=AtlasTexture.new()
 crop.atlas=STOVE
 crop.region=Rect2(0,325,STOVE.get_width(),STOVE.get_height()-325)
 stove.texture=crop
 stove.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 stove.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 stove.size_flags_vertical=SIZE_EXPAND_FILL
 stove.mouse_filter=MOUSE_FILTER_IGNORE
 stove.clip_contents=true
 stove.custom_minimum_size.y=130
 parent.add_child(stove)

 # A compact recipe ticket sits on the cutting board instead of obscuring the wok.
 var card:=_surface(stove,Color("fff4ddeb"),GOLD,12,6,13)
 _dock(card,.5,0,-170,9,340,79)
 var candidate:=_row(card,10)
 if target!="":
  var thumb:=TextureRect.new()
  thumb.texture=ui._book_icon(target)
  thumb.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  thumb.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  thumb.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  thumb.custom_minimum_size=Vector2(66,60)
  candidate.add_child(thumb)
 var details:=_column(candidate,1)
 details.size_flags_horizontal=SIZE_EXPAND_FILL
 if target!="":
  _label(details,Farm.PRODUCTS[target].name,21,DARK_WOOD)
  _label(details,Methods.TOOLS[Methods.preferred(target)].tool+" · "+("已收录" if Farm.recipe_book.has(target) else "待试做"),15,ui.NOTE)
 else:
  _label(details,"今天做什么好？",21,DARK_WOOD,true)
  _label(details,"一种主品  ＋  一至两种配品",15,ui.NOTE,true)

func _refresh_prep()->void:
 _refresh_week()
 ui._clear(right)
 var busy:bool=not Farm.kitchen_data.is_empty()
 var title:=_row(right,8)
 var back:=_button(title,"‹  小灶首页",_home,null,false,34)
 back.size_flags_horizontal=SIZE_SHRINK_BEGIN
 _label(title,"锅台备菜",22,ui.INK)
 ui._flex(title)
 var clear:=_button(title,"清空搭配",_clear_selection,null,false,34)
 clear.size_flags_horizontal=SIZE_SHRINK_END
 clear.disabled=picked.is_empty()
 _stove_preview(right)

 var formula:Dictionary=Farm.kitchen.RECIPES[target].ingredients if target!="" else {}
 var order:=_ordered_slots()
 var enough:=true
 var slots:=_row(right,8)
 for i in 3:
  var cell:=_surface(slots,Color("f9eed6"),GOLD if order[i]!="" else Color("ded1b6"),6,4,11)
  cell.size_flags_horizontal=SIZE_EXPAND_FILL
  var col:=_column(cell,2)
  _label(col,"主品" if i==0 else "配品 "+str(i),15,DARK_WOOD,true)
  var key:String=order[i]
  if key=="":
   var blank:=_button(col,"＋ 选择食材",_show_picker.bind(0 if i==0 else 1),null,false,57)
   blank.name="FoodSlot"+str(i)
   blank.add_theme_font_size_override("font_size",16)
   continue
  var cost:int=formula.get(key,1)
  var ok:=int(Farm.inventory.get(key,0))>=cost
  enough=enough and ok
  var slot:=_button(col,Farm.PRODUCTS[key].name+" ×"+str(cost),_show_picker.bind(0 if i==0 else 1),_ingredient_icon(key),false,57)
  slot.name="FoodSlot"+str(i)
  slot.add_theme_font_size_override("font_size",16)
  slot.expand_icon=true
  slot.add_theme_constant_override("icon_max_width",52)
  slot.tooltip_text="点击打开选材 · 已选则可取回"
  if not ok:slot.add_theme_color_override("font_color",ui.RUST)
 if matches.size()>1:
  var methods:=_row(right,6)
  for key in matches:_button(methods,Methods.TOOLS[Methods.preferred(key)].name,_load_recipe.bind(key),null,target==key,32)

 var known:bool=Farm.recipe_book.has(target)
 var tip:="点击槽位选择食材，份量自动配齐。"
 if target!="":
  tip=("已收录 · " if known else "新菜 · ")+ui.route_caption(target,formula,Methods.preferred(target))
 elif picked.size()>=2 and order[0]!="":tip="尚未配成菜，可在食谱手账中查看线索。"
 elif not picked.is_empty() and order[0]=="":tip="还缺一种主品，点击左侧主品槽进行选择。"
 var note:=_label(right,tip,15,ui.NOTE,true)
 note.name="PrepRecipeRoute"
 note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 note.custom_minimum_size.y=24
 var actions:=_row(right,9)
 var cook:=_button(actions,"炉火正忙" if busy else ("还缺食材" if not enough else ("再练手艺  ›" if known else "开火试做  ›")),_cook,null,true,48)
 cook.name="StartRecipe"
 _accent(cook)
 cook.disabled=busy or target=="" or not enough
 if known:
  var quick:=_button(actions,"原方复做 · 1 份",_quick,null,false,48)
  quick.name="QuickRecipe"
  actions.move_child(quick,0)
  quick.disabled=cook.disabled
  quick.tooltip_text="做完本锅全部工序后出餐，不增加熟练度。"

func refresh() -> void:
 if not is_instance_valid(home):return
 _refresh_match()
 home.visible=view==HOME
 prep.visible=view==PREP
 picker.visible=view==PICKER
 if view==HOME:_landing()
 elif view==PREP:_refresh_prep()
 elif view==PICKER:_refresh_picker()

func _cook() -> void:
 if target!="":ui.play_recipe(target,1)

func _quick() -> void:
 if target!="":ui.repeat_recipe(target,1)

func _challenge() -> void:
 var period:=Week.week(Farm)
 ui.play_recipe(Week.menu(Farm,period)[6],1,period)

func _claim() -> void:
 if not Week.claim(Farm):ui.notice("未领取，请检查香气与存档状态。")
 else:ui.notice("种子已收入农场。")
 refresh()

