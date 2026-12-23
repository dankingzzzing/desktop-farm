extends CanvasLayer

const Rules := preload("res://scripts/forge_progress.gd")
const Icons := preload("res://scripts/forge_art.gd")
const Craft := preload("res://scripts/craft_icons.gd")
const FormIcons := preload("res://scripts/forge_form_icons.gd")
const OriginBadges := preload("res://scripts/forge_origin_badges.gd")
const Goods := preload("res://scripts/cartoon_art.gd")
const Ledger := preload("res://scripts/forge_ledger.gd")
const PAPER := Color("faeed5")
const MUTED := Color("b8c9ba")
const GOLD := Color("efc482")
const RUST := Color("fa9c82")
const DESIGN_SIZE := Vector2(1440,810)
const HOLD_DELAY := .17
const PICKER_ICON_SIZE := 21

var active := false
var game: Node3D
var workshop: Node3D
var screen: Control
var _pick_titles: Dictionary = {}
var _pick_costs: Dictionary = {}
var _pick_art: Dictionary = {}
var journal_panel: Control
var branch_base: Button
var base_uid:=""
var branch_id:=""
var base_list: VBoxContainer
var base_scroll: ScrollContainer
var material_grid: GridContainer
var material_tiles:={}
var branch_icon: TextureRect
var branch_apply: Button
var branch_note: Label
var _picker_icons: Dictionary = {}
var guild_ledger: Ledger
var stock_panel: Control
var supply_panel: Control
var supply_toggle: Button
var _supplies_expanded:=true
var bench_panel: Control
var bench_actions: HBoxContainer
var completion_panel: Control
var completion_title: Label
var completion_receipt: Label
var _completion_left := 0.
const COMPLETION_SECONDS := 2.25
var treatment_note: Label
var burst: Label
var _burst_tween: Tween
var frenzy_test_button: Button
var chain_panel: Control
var chain_title: Label
var chain_count: Label
var chain_bar: ProgressBar
var _rainbow_fill: StyleBoxTexture
var exam_clock: Label
var treatment_panel: Control
var shape_note: Label
var material_note: Label
var attribute_note: Label
var pick: Dictionary = {}
var balance: Label
var book: VBoxContainer
var book_scroll: ScrollContainer
var action_hint: Label
var result: Label
var heat_button: Button
var cool_button: Button
var hammer_button: Button
var _shatter_playing := false
var finish_button: Button
var scrap_button: Button
var exit_button: Button
var _locked := false
var last_impact_us: int = 0
var _pointer := false
var _on_button := false
var _held_swing := false
var _dragging := false
var _press_origin := Vector2.ZERO
var _press_wait := 0.
var _press_zone := -1
var _aim_screen := Vector2.INF
var _button_tap_armed := false
var _strike_epoch := 0
var _guide: Control
var _hover_zone := -1
var _treatment := ""
var _treatment_time := 0.
var _fusion_id:=""
var fusion_cancel:Button
var _scrap_pending := false
var _prior_pause: bool
var _prior_hud: bool
var _prior_field: bool
var _prior_weather: bool
var _prior_rain_audio: bool

func setup(host: Node3D) -> void:
 game=host
 workshop=game.world.forge_workshop
 name="ForgeStation"
 layer=29
 screen=Control.new()
 screen.name="ForgeCanvas"
 screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
 screen.theme=game.hud.root.theme
 add_child(screen)
 screen.size=DESIGN_SIZE
 _build()
 get_viewport().size_changed.connect(_fit)
 get_window().focus_exited.connect(_cancel_input_window)
 _fit()
 set_process(false)
 hide()

func _build() -> void:
 var header:=_panel(Vector2(20,5),Vector2(231,0))
 var brand:=HBoxContainer.new()
 brand.add_theme_constant_override("separation",8)
 header.add_child(brand)
 _image(brand,"anvil",31)
 var heading:=VBoxContainer.new()
 brand.add_child(heading)
 _line(heading,"溪谷铸剑工坊",22).autowrap_mode=TextServer.AUTOWRAP_OFF
 exam_clock=_line(heading,"",16,GOLD)
 exam_clock.hide()
 _build_wallet()
 _build_chain()

 var left:=_panel(Vector2(20,80),Vector2(300,0))
 stock_panel=left.get_parent()
 stock_panel.name="ForgeStockPanel"
 left.add_theme_constant_override("separation",9)
 _line(left,"选坯开炉",22)
 _build_iron_choice(left)
 _section_rule(left,26)
 _build_branch(left)
 _section_rule(left,14)
 _build_origins(left)
 _build_journal()
 # The record has always described finished pieces, not hammer strokes.
 # It follows the stock panel through every idle/animation transition.
 stock_panel.visibility_changed.connect(func():journal_panel.visible=stock_panel.visible)

 supply_toggle=_key(screen,"武器资料","ForgeSupplies",_toggle_supplies,Vector2(161,38))
 supply_toggle.position=Vector2(28,104)
 supply_toggle.toggle_mode=true
 _guide=Control.new()
 _guide.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _guide.size=DESIGN_SIZE
 screen.add_child(_guide)
 _guide.hide()
 _guide.draw.connect(_draw_guide)
 var materials:=_panel(Vector2(28,150),Vector2(288,0))
 supply_panel=materials.get_parent()
 material_note=_line(materials,"",17,GOLD)
 attribute_note=_line(materials,"",15,MUTED)
 shape_note=_line(materials,"",15,MUTED)
 materials.add_child(HSeparator.new())
 scrap_button=_key(materials,"回收坯料","ForgeScrap",_scrap,Vector2(0,44))
 if Rules.can_test_frenzy():
  frenzy_test_button=_key(screen,"虹纹：关","ForgeTestFrenzy",_toggle_frenzy_test,Vector2(118,38))
  frenzy_test_button.position=Vector2(196,104)
  frenzy_test_button.toggle_mode=true
 supply_panel.hide()

 var footer:=_panel(Vector2(324,678),Vector2(792,0))
 bench_panel=footer.get_parent()
 var no_frame:=_flat(Color.TRANSPARENT,0)
 bench_panel.add_theme_stylebox_override("panel",no_frame)
 bench_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 footer.mouse_filter=Control.MOUSE_FILTER_IGNORE
 footer.add_theme_constant_override("separation",4)
 bench_panel.resized.connect(func():bench_panel.position.y=DESIGN_SIZE.y-bench_panel.size.y-19.)
 bench_actions=HBoxContainer.new()
 bench_actions.alignment=BoxContainer.ALIGNMENT_CENTER
 bench_actions.add_theme_constant_override("separation",10)
 bench_actions.mouse_filter=Control.MOUSE_FILTER_IGNORE
 footer.add_child(bench_actions)
 heat_button=_key(bench_actions,"加热","ForgeHeat",_heat,Vector2(202,66))
 cool_button=_key(bench_actions,"淬火","ForgeCool",_cool,Vector2(202,66))
 hammer_button=_key(bench_actions,"锤击","ForgeSwing",_swing,Vector2(208,70))
 hammer_button.button_down.connect(_tool_down)
 hammer_button.button_up.connect(func():_on_button=false)
 finish_button=_key(bench_actions,"最终加热","ForgeFinish",_finish,Vector2(172,66))
 _action_style(heat_button,"413126","9b694a")
 _action_style(cool_button,"263c39","64877e")
 _action_style(hammer_button,"e7ae62","ffda93",true)
 _action_style(finish_button,"3c4130","7d835f")
 _action_style(scrap_button,"3b3028","82694d")
 hammer_button.tooltip_text="点按锤击，按住连续锻打。虹纹期间请快速点按。"
 action_hint=_line(footer,"",16,MUTED)
 action_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 result=_line(footer,"",16,GOLD)
 result.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 for copy in [action_hint,result]:
  copy.add_theme_constant_override("outline_size",5)
  copy.add_theme_color_override("font_outline_color",Color("251e17"))
 _build_treatment()
 var receipt:=_panel(Vector2(520,678),Vector2(400,0))
 completion_panel=receipt.get_parent()
 completion_panel.name="ForgeCompletion"
 completion_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 completion_title=_line(receipt,"",26,PAPER)
 completion_title.name="ForgeCompletionTitle"
 completion_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 completion_receipt=_line(receipt,"",18,GOLD)
 completion_receipt.name="ForgeCompletionReceipt"
 completion_receipt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 completion_panel.hide()
 burst=_line(screen,"",36)
 burst.mouse_filter=Control.MOUSE_FILTER_IGNORE
 burst.name="ForgeBurst"
 burst.position=Vector2(510,269)
 burst.size=Vector2(420,54)
 burst.pivot_offset=Vector2(210,27)
 burst.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 burst.add_theme_constant_override("outline_size",8)
 burst.add_theme_color_override("font_outline_color",Color("242930"))
 burst.hide()
 guild_ledger=Ledger.new()
 screen.add_child(guild_ledger)
 guild_ledger.setup(self)
 guild_ledger.visibility_changed.connect(func():
  if active and not guild_ledger.visible:
   workshop.frame_workbench()
   # The ledger can sell the exact UID chosen on the otherwise idle workbench.
   if Farm.smithy.draft(Farm).is_empty():_refresh_stock(Farm.smithy.state(Farm)["book"])
 )

# All decorative children ignore input: each choice remains one existing
# ForgePick button and calls the same transaction as the old list.
func _card_content(button: Button, content: Container, inset: Vector4) -> void:
 content.mouse_filter=Control.MOUSE_FILTER_IGNORE
 button.add_child(content)
 content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 content.offset_left=inset.x
 content.offset_top=inset.y
 content.offset_right=-inset.z
 content.offset_bottom=-inset.w

func _unwrapped(parent: Control, copy: String, points: int, ink: Color=PAPER) -> Label:
 var label:=_line(parent,copy,points,ink)
 label.autowrap_mode=TextServer.AUTOWRAP_OFF
 return label

func _build_iron_choice(left: VBoxContainer) -> void:
 var tile:=_key(left,"","ForgePick_iron",_begin.bind("iron"),Vector2(0,60))
 pick["iron"]=tile
 var content:=HBoxContainer.new()
 content.add_theme_constant_override("separation",6)
 _card_content(tile,content,Vector4(8,3,8,3))
 var art:=Craft.picture(content,Craft.weapon("iron"),34)
 _pick_art["iron"]=art
 var copy:=VBoxContainer.new()
 copy.mouse_filter=Control.MOUSE_FILTER_IGNORE
 copy.add_theme_constant_override("separation",0)
 copy.alignment=BoxContainer.ALIGNMENT_CENTER
 content.add_child(copy)
 _pick_titles["iron"]=_unwrapped(copy,"",18)
 var cost:=HBoxContainer.new()
 cost.mouse_filter=Control.MOUSE_FILTER_IGNORE
 cost.add_theme_constant_override("separation",4)
 copy.add_child(cost)
 Craft.picture(cost,preload("res://assets/ui/coin.svg"),15)
 _pick_costs["iron"]=_unwrapped(cost,"",15)

func _section_rule(parent: Control, height: float) -> void:
 var lane:=CenterContainer.new()
 lane.mouse_filter=Control.MOUSE_FILTER_IGNORE
 lane.custom_minimum_size.y=height
 parent.add_child(lane)
 var rule:=ColorRect.new()
 rule.color=Color("74857880")
 rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
 lane.add_child(rule)
 lane.resized.connect(func():rule.custom_minimum_size=Vector2(lane.size.x,1))

func _build_origins(left: VBoxContainer) -> void:
 var divider:=Control.new()
 divider.custom_minimum_size.y=32
 divider.mouse_filter=Control.MOUSE_FILTER_IGNORE
 left.add_child(divider)
 divider.draw.connect(func():
  var mid:=divider.size*.5
  var brass:=Color("c19453")
  for side in [-1.,1.]:
   divider.draw_line(Vector2(mid.x+side*20.,mid.y),Vector2(mid.x+side*(mid.x-12.),mid.y),brass,1.2,true)
   divider.draw_circle(Vector2(mid.x+side*24.,mid.y),1.7,brass,true,-1.,true)
   divider.draw_set_transform(mid,side*.74,Vector2.ONE)
   divider.draw_line(Vector2(side*1.5,-3.),Vector2(side*1.5,11.),brass,2.4,true)
   divider.draw_rect(Rect2(side*1.5-5.3,-7.,10.6,4.8),brass)
   divider.draw_set_transform(Vector2.ZERO)
 )
 var row:=HBoxContainer.new()
 row.name="ForgeIndependentCards"
 row.add_theme_constant_override("separation",8)
 left.add_child(row)
 for id:String in Rules.INDEPENDENT:
  var tile:=_key(row,"","ForgePick_"+id,_begin.bind(id),Vector2(0,133))
  tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  var content:=VBoxContainer.new()
  content.alignment=BoxContainer.ALIGNMENT_CENTER
  content.add_theme_constant_override("separation",1)
  _card_content(tile,content,Vector4(4,4,4,4))
  var art:=Craft.picture(content,OriginBadges.texture(id),42)
  art.custom_minimum_size=Vector2(0,44)
  _pick_art[id]=art
  var title:=_unwrapped(content,"",18)
  title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  _pick_titles[id]=title
  var cost:=_unwrapped(content,"",12,PAPER)
  cost.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  _pick_costs[id]=cost
  var pill:=PanelContainer.new()
  pill.mouse_filter=Control.MOUSE_FILTER_IGNORE
  pill.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
  pill.custom_minimum_size=Vector2(88,22)
  var skin:=_flat(Color("498266"),12)
  skin.content_margin_top=0.
  skin.content_margin_bottom=0.
  pill.add_theme_stylebox_override("panel",skin)
  content.add_child(pill)
  var action:=_unwrapped(pill,"选择",15)
  action.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  pick[id]=tile

func _build_journal() -> void:
 # Bottom dock leaves the trough, forge plaque, and wallet unobstructed.
 var right:=_panel(Vector2(1170,618),Vector2(250,192))
 journal_panel=right.get_parent()
 journal_panel.name="ForgeJournalPanel"
 _line(right,"锻造记录",19,GOLD)
 right.add_child(HSeparator.new())
 book_scroll=ScrollContainer.new()
 book_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 book_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 right.add_child(book_scroll)
 book=VBoxContainer.new()
 book.add_theme_constant_override("separation",4)
 book.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 book_scroll.add_child(book)

func _action_style(button: Button,fill_hex: String,edge_hex: String,major: bool=false) -> void:
 var fill:=Color(fill_hex)
 var edge:=Color(edge_hex)
 var ink:=Color("302012") if major else PAPER
 button.add_theme_font_size_override("font_size",24 if major else 20)
 button.add_theme_constant_override("icon_max_width",25)
 button.add_theme_constant_override("h_separation",7)
 for state in ["normal","hover","pressed","disabled"]:
  var base: Color={"normal":fill,"hover":fill.lightened(.13),"pressed":fill.darkened(.13),"disabled":Color("35332b")}[state]
  var frame:=_flat(base,10)
  frame.set_border_width_all(1)
  frame.border_width_bottom=2 if state=="pressed" else 4
  frame.border_color=Color("595449") if state=="disabled" else edge
  frame.content_margin_left=9.
  frame.content_margin_right=9.
  button.add_theme_stylebox_override(state,frame)
  button.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("a09683") if state=="disabled" else ink)


func _build_chain() -> void:
 var panel:=_panel(Vector2(601,62),Vector2(238,0))
 panel.add_theme_constant_override("separation",3)
 var glaze:=_flat(Color("312942"),9)
 glaze.set_border_width_all(1)
 glaze.border_color=Color("967da9")
 glaze.content_margin_left=10.
 glaze.content_margin_right=10.
 glaze.content_margin_top=4.
 glaze.content_margin_bottom=5.
 panel.get_parent().add_theme_stylebox_override("panel",glaze)
 chain_panel=panel.get_parent()
 chain_panel.name="ForgeFrenzy"
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",7)
 panel.add_child(row)
 _image(row,"crit",18)
 chain_title=_line(row,"虹纹狂热",16,Color("ead7ff"))
 chain_title.autowrap_mode=TextServer.AUTOWRAP_OFF
 chain_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 chain_count=_line(row,"",16,Color("f3d3ff"))
 chain_count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 chain_count.autowrap_mode=TextServer.AUTOWRAP_OFF
 chain_bar=ProgressBar.new()
 chain_bar.show_percentage=false
 chain_bar.custom_minimum_size.y=4
 chain_bar.add_theme_stylebox_override("background",_flat(Color("4c594f"),5))
 var colors:=Gradient.new()
 colors.offsets=PackedFloat32Array([0.,.22,.46,.73,1.])
 colors.colors=PackedColorArray([Color("fcaa97"),Color("f7d080"),Color("b7de85"),Color("7dd9dd"),Color("cfa4ff")])
 var lights:=GradientTexture2D.new()
 lights.gradient=colors
 lights.width=250
 lights.height=16
 lights.fill_to=Vector2(1.,0.)
 _rainbow_fill=StyleBoxTexture.new()
 _rainbow_fill.texture=lights
 panel.add_child(chain_bar)
 chain_bar.add_theme_stylebox_override("fill",_rainbow_fill)

func _build_treatment() -> void:
 var panel:=_panel(Vector2(500,721),Vector2(280,0))
 treatment_panel=panel.get_parent()
 treatment_panel.name="ForgeTempering"
 treatment_note=_line(panel,"",17,PAPER)
 treatment_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 treatment_note.autowrap_mode=TextServer.AUTOWRAP_OFF
 treatment_panel.resized.connect(func():
  treatment_panel.position.x=(DESIGN_SIZE.x-treatment_panel.size.x)*.5
  treatment_panel.position.y=DESIGN_SIZE.y-treatment_panel.size.y-24.
 )
 fusion_cancel=_key(panel,"取消融合 · Esc","ForgeFusionCancel",_cancel_fusion,Vector2(160,42))
 fusion_cancel.hide()
 treatment_panel.hide()

func _build_wallet() -> void:
 var wallet:=_panel(Vector2(1164,5),Vector2(256,0))
 var cash:=HBoxContainer.new()
 cash.alignment=BoxContainer.ALIGNMENT_END
 wallet.add_child(cash)
 Craft.picture(cash,preload("res://assets/ui/coin.svg"),24)
 balance=_line(cash,"",20,GOLD)
 balance.autowrap_mode=TextServer.AUTOWRAP_OFF
 balance.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 var actions:=HBoxContainer.new()
 actions.add_theme_constant_override("separation",8)
 wallet.add_child(actions)
 _key(actions,"工会","ForgeOpenGuild",_open_guild,Vector2(94,38))
 exit_button=_key(actions,"退出 · Esc","ForgeExit",leave,Vector2(140,38))
 Farm.changed.connect(_refresh_balance)
 _refresh_balance()

func _refresh_balance() -> void:
 balance.text="金币：%d"%Farm.coins
 balance.add_theme_font_size_override("font_size",16 if balance.text.length()>15 else 20)

func _build_branch(left: VBoxContainer) -> void:
 var heading:=HBoxContainer.new()
 left.add_child(heading)
 _line(heading,"材料转铸",20,GOLD).autowrap_mode=TextServer.AUTOWRAP_OFF
 var cost:=_line(heading,"消耗 1 份材料",14,MUTED)
 cost.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 cost.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 branch_base=_key(left,"","ForgeBranchBase",_toggle_bases,Vector2(0,40))
 branch_base.icon=FormIcons.texture({"id":"iron","hits":9})
 branch_base.add_theme_constant_override("icon_max_width",34)
 branch_base.add_theme_font_size_override("font_size",16)
 branch_base.clip_text=true
 base_scroll=ScrollContainer.new()
 base_scroll.custom_minimum_size.y=98
 base_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 left.add_child(base_scroll)
 base_list=VBoxContainer.new()
 base_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 base_scroll.add_child(base_list)
 base_scroll.hide()
 material_grid=GridContainer.new()
 material_grid.columns=4
 material_grid.add_theme_constant_override("h_separation",6)
 material_grid.add_theme_constant_override("v_separation",6)
 left.add_child(material_grid)
 for id: String in Rules.FORMAL_SERIES:
  if not Rules.is_branch(id):continue
  var item:=String(Rules.STOCK[id].item)
  var tile:=_key(material_grid,"","ForgeMaterial_"+id,_choose_material.bind(id),Vector2(0,50))
  tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  tile.toggle_mode=true
  var art:=Craft.picture(tile,Goods.texture(item),36)
  art.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP,Control.PRESET_MODE_KEEP_SIZE)
  art.offset_top=2
  art.offset_bottom=38
  var selected:=_flat(Color("625637"),7)
  selected.set_border_width_all(2)
  selected.border_color=GOLD
  for state in ["pressed","hover_pressed"]:tile.add_theme_stylebox_override(state,selected)
  var qty:=_line(tile,"",14)
  qty.autowrap_mode=TextServer.AUTOWRAP_OFF
  qty.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  qty.offset_left=1
  qty.offset_right=-1
  qty.offset_bottom=-1
  qty.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  qty.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
  qty.add_theme_color_override("font_outline_color",Color("202f29"))
  qty.add_theme_constant_override("outline_size",4)
  material_tiles[id]={"tile":tile,"qty":qty}
 var preview:=HBoxContainer.new()
 left.add_child(preview)
 branch_icon=Craft.picture(preview,null,30)
 branch_note=_line(preview,"",16,GOLD)
 branch_note.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 branch_note.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 branch_apply=_key(left,"确认转铸","ForgeBranchConfirm",_begin_selected_branch,Vector2(0,38))
 branch_apply.add_theme_stylebox_override("normal",_flat(GOLD,7))
 branch_apply.add_theme_stylebox_override("hover",_flat(GOLD.lightened(.16),7))
 for state in ["font_color","font_hover_color"]:branch_apply.add_theme_color_override(state,Color("273930"))

func _option(parent: Node,id: String,width: float) -> OptionButton:
 var button:=OptionButton.new()
 button.name=id
 button.custom_minimum_size=Vector2(width,35)
 button.fit_to_longest_item=false
 button.clip_text=true
 button.add_theme_constant_override("icon_max_width",PICKER_ICON_SIZE)
 button.add_theme_font_size_override("font_size",15)
 button.add_theme_stylebox_override("normal",_flat(Color("41554a"),6))
 button.add_theme_stylebox_override("hover",_flat(Color("566955"),6))
 button.add_theme_stylebox_override("disabled",_flat(Color("344039"),6))
 button.add_theme_color_override("font_color",PAPER)
 button.add_theme_color_override("font_disabled_color",MUTED)
 var menu:=button.get_popup()
 # The dropdown is a separate Window; its rows don't use the button's theme limits.
 menu.add_theme_constant_override("icon_max_width",PICKER_ICON_SIZE)
 menu.add_theme_constant_override("v_separation",7)
 menu.add_theme_font_size_override("font_size",15)
 menu.add_theme_stylebox_override("panel",_flat(Color("283b34"),7))
 menu.add_theme_color_override("font_color",PAPER)
 parent.add_child(button)
 return button

# Keep the menu geometry independent of the full-size inventory illustrations.
func _picker_icon(id: String) -> Texture2D:
 if _picker_icons.has(id):return _picker_icons[id]
 var source: Texture2D=Goods.texture(id)
 if source==null:return null
 var icon:=source.get_image()
 if icon==null or icon.is_empty():return null
 if icon.is_compressed() and icon.decompress()!=OK:return null
 var size_px:=icon.get_size()
 var longest:=maxi(size_px.x,size_px.y)
 if longest<=PICKER_ICON_SIZE:
  _picker_icons[id]=source
 else:
  var scaled:=Vector2(size_px)*(float(PICKER_ICON_SIZE)/float(longest))
  icon.resize(maxi(1,roundi(scaled.x)),maxi(1,roundi(scaled.y)),Image.INTERPOLATE_LANCZOS)
  _picker_icons[id]=ImageTexture.create_from_image(icon)
 return _picker_icons[id]

func _flat(fill: Color,corner: int) -> StyleBoxFlat:
 var sheet:=StyleBoxFlat.new()
 sheet.bg_color=fill
 sheet.set_corner_radius_all(corner)
 return sheet

func _panel(at: Vector2,extent: Vector2) -> VBoxContainer:
 var panel:=PanelContainer.new()
 panel.position=at
 panel.size=extent
 panel.custom_minimum_size=extent
 var trim:=_flat(Color("293531f0"),13)
 trim.set_border_width_all(1)
 trim.border_color=Color("a1aa8e")
 trim.content_margin_left=15.
 trim.content_margin_right=15.
 trim.content_margin_top=13.
 trim.content_margin_bottom=13.
 panel.add_theme_stylebox_override("panel",trim)
 screen.add_child(panel)
 var contents:=VBoxContainer.new()
 contents.add_theme_constant_override("separation",7)
 panel.add_child(contents)
 panel.minimum_size_changed.connect(panel.reset_size)
 return contents

func _line(parent: Node,copy: String,point_size: int,tint: Color=PAPER) -> Label:
 var label: Label=game.hud.text(parent,copy,point_size,tint)
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 label.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return label

func _image(parent: Node,icon: String,size: float) -> TextureRect:
 var picture:=TextureRect.new()
 picture.texture=Icons.icon(icon)
 picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 picture.custom_minimum_size=Vector2.ONE*size
 picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent.add_child(picture)
 return picture

func _key(parent: Node,copy: String,id: String,callback: Callable,extent: Vector2) -> Button:
 var button: Button=game.hud.button(parent,copy,callback,"",extent)
 button.name=id
 var icons: Dictionary={"ForgeHeat":"heat","ForgeCool":"quench","ForgeBellows":"heat","ForgeTurnFace":"return","ForgeSwing":"hammer","ForgeFinish":"sell",
  "ForgeScrap":"scrap","ForgeExit":"return","ForgePull":"return","ForgeInfuse":"star","ForgeEat":"buff"}
 if icons.has(id):
  button.icon=Icons.icon(icons[id])
  button.add_theme_constant_override("icon_max_width",23)
  button.add_theme_constant_override("h_separation",4)
 button.add_theme_font_size_override("font_size",17)
 var shades: Dictionary={"normal":Color("46564b"),"hover":Color("61705b"),"pressed":Color("788164"),"disabled":Color("374239")}
 for state in shades:
  var frame:=_flat(shades[state],7)
  frame.set_border_width_all(1)
  frame.border_color=Color("697865")
  button.add_theme_stylebox_override(state,frame)
 button.add_theme_color_override("font_color",PAPER)
 button.add_theme_color_override("font_hover_color",PAPER)
 button.add_theme_color_override("font_pressed_color",PAPER)
 button.add_theme_color_override("font_disabled_color",Color("9ca89b"))
 return button

func _fit() -> void:
 var available:=get_viewport().get_visible_rect().size
 var zoom:=minf(available.x/DESIGN_SIZE.x,available.y/DESIGN_SIZE.y)
 screen.position=(available-DESIGN_SIZE*zoom)*.5
 screen.scale=Vector2.ONE*zoom
 # Anchor the idle docks at the physical lower edge even on taller viewports.
 if stock_panel and zoom>0.0:
  var bottom:float=(available.y-screen.position.y)/zoom
  stock_panel.custom_minimum_size.y=maxf(0.0,bottom-stock_panel.position.y)
  journal_panel.position.y=bottom-journal_panel.size.y

func enter(from_panorama: bool=false) -> bool:
 if active or not workshop.is_visible_in_tree():return false
 var field: Node3D=game.field_control
 if from_panorama:
  if field.active:return false
 elif not field.active or field.airborne or not workshop.can_use_from(field.position) or field.riding.busy() or is_instance_valid(field.held) or field._pending.is_valid():
  return false
 if game.fishing.stage!=game.fishing.Stage.IDLE:return false
 field.resource_work.cancel()
 game.hud.close_modals()
 game.hud.toast.hide()
 _prior_pause=Farm.paused
 _prior_hud=game.hud.root.visible
 _prior_field=field.visible
 _prior_weather=game.weather_fx.visible
 _prior_rain_audio=game.weather_fx.rain_audio.stream_paused
 Farm.paused=true
 field.hide()
 game.weather_fx.hide()
 game.weather_fx.rain_audio.stream_paused=true
 game.weather_fx.ripple_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
 game.hud.root.hide()
 active=true
 workshop.focus(true)
 _scrap_pending=false
 _supplies_expanded=true
 _close_supplies()
 show()
 _fit()
 set_process(true)
 _notice("剑坯会保存，回来可以接着锻打。" if not Farm.smithy.draft(Farm).is_empty() else "可从左边购买坯料，或用库中的 +9 基础剑转铸。")
 _refresh()
 if not Farm.smithy.draft(Farm).is_empty():
  var phase:=String(Farm.smithy.draft(Farm).get("phase",""))
  if phase in ["heated","final_heated"]:workshop.start_treatment("heat")
  else:workshop.place_workpiece()
  if Farm.smithy.is_frenzy(Farm.smithy.draft(Farm)):workshop.workpiece_prism(true,randf_range(0.,TAU))
  if phase=="finished":_store_and_present() # Resume a durable completed draft (including a legacy save).
 return true

func leave() -> void:
 if not active or _locked or _shatter_playing:return
 if _fusion_id!="":
  _cancel_fusion()
  return
 guild_ledger.hide()
 if _treatment!="":
  return
 if not Farm.smithy.draft(Farm).is_empty() and not Farm.save_game():
  _notice("存档暂时写不进去。可重试退出工位。",RUST)
  return
 var job: Dictionary=Farm.smithy.draft(Farm)
 if not job.is_empty():job["frenzy"]=0.
 _reset_frenzy_test()
 active=false
 set_process(false)
 _clear_press()
 last_impact_us=0
 if _burst_tween and _burst_tween.is_valid():_burst_tween.kill()
 burst.hide()
 hide()
 workshop.focus(false)
 game.world.camera.make_current()
 game.field_control.visible=_prior_field
 game.field_control.velocity=Vector2.ZERO
 game.field_control.avatar.reset_feet()
 game.weather_fx.visible=_prior_weather
 game.weather_fx.rain_audio.stream_paused=_prior_rain_audio
 game.hud.root.visible=_prior_hud
 Farm.paused=_prior_pause
 game.hud.refresh()

func _draw_guide() -> void:
 var ink:=Color("192e29ed")
 # Keep the metal clear during the swing. Only mark the aimed contact.
 var aiming:=_hover_zone>=0 and not _locked
 if aiming:
  var at: Vector2=screen.get_global_transform_with_canvas().affine_inverse()*workshop.zone_screen(_hover_zone)
  for side in [0.,PI]:
   _guide.draw_arc(at,14.,side-.85,side+.85,16,ink,4.,true)
   _guide.draw_arc(at,14.,side-.85,side+.85,16,GOLD,2.,true)
  _guide.draw_circle(at,3.5,ink,true,-1.,true)
  _guide.draw_circle(at,2.,GOLD,true,-1.,true)

func _update_guide(job: Dictionary) -> void:
 _guide.visible=_on_anvil(job) and not supply_panel.visible and not _tap_only(job)
 var target: int=-1
 if _guide.visible and not _locked and not (_held_swing and (_pointer or _on_button)):
  target=_press_zone if _pointer else workshop.strike_zone(get_viewport().get_mouse_position())
 if target!=_hover_zone:
  _hover_zone=target
  _guide.queue_redraw()

func _process(delta: float) -> void:
 var forge=Farm.smithy
 var job: Dictionary=forge.draft(Farm)
 var remaining: float=forge.guild.exam_left(Farm)
 var exam: Dictionary=forge.guild.data(Farm)["contract"]
 exam_clock.visible=not exam.is_empty() and int(exam.get("exam",-1))>=0
 if exam_clock.visible:
  exam_clock.text="考核余时 %d 秒"%ceili(remaining) if remaining>0. else "考核时间已到"
  exam_clock.add_theme_color_override("font_color",RUST if remaining<10. else GOLD)
 if _completion_left>0.:
  # The real transaction has already committed. This timer is presentation only.
  _completion_left=maxf(0.,_completion_left-delta)
  if _completion_left==0.:
   completion_panel.hide()
   _locked=false
   workshop.frame_workbench()
   _notice("")
   _refresh()
  return
 # The authoritative workpiece is already gone; let its captured shards finish naturally.
 if _shatter_playing:
  var fragments: Node=workshop._blade._remnants
  if is_instance_valid(fragments) and fragments.is_processing():return
  _shatter_playing=false
  _refresh()
  return
 _sync_frenzy_test_button(job)
 if float(job.get("frenzy",0.))>0.:
  job["frenzy"]=maxf(0.,float(job["frenzy"])-delta)
  _chain_status(job)
  if not forge.is_frenzy(job):
   _cancel_input_window()
   workshop.workpiece_prism(false)
   _notice("免碎已结束 · 下一锤恢复常规风险。",RUST)
   _refresh()
 if guild_ledger.visible:
  _guide.hide()
  if guild_ledger.exam_open and remaining<=0.:guild_ledger.refresh()
  return
 workshop.set_appraisal_odds_visible(_on_anvil(job))
 _update_guide(job)
 workshop.hold_tongs(_dragging or _treatment!="")
 if _treatment!="":_tick_treatment(delta)
 if not get_window().has_focus():
  _clear_press()
  return
 if not forge.is_frenzy(job) and workshop._blade._prism_on:
  workshop.workpiece_prism(false)
 if (_pointer or _on_button) and not _dragging and not _held_swing and not _tap_only(job):
  _press_wait+=delta
  if _press_wait>=HOLD_DELAY and not workshop.workpiece_moving():
   _held_swing=true
   _button_tap_armed=false
   _request_swing(false,_press_zone,_aim_screen)

func _toggle_supplies() -> void:
 _supplies_expanded=supply_toggle.button_pressed
 _sync_supplies()

func _sync_supplies() -> void:
 var expanded:=supply_toggle.visible and _supplies_expanded and not _dragging
 supply_toggle.set_pressed_no_signal(expanded)
 supply_panel.visible=expanded

func _close_supplies() -> void:
 supply_toggle.set_pressed_no_signal(false)
 supply_panel.hide()

func _busy() -> bool:
 return not active or _locked or _shatter_playing or _dragging or _treatment!="" or _fusion_id!=""

# A blurred window or an ended frenzy invalidates a strike still in flight.
# Do not synthesize a normal-risk strike from a stale button release.
func _cancel_input_window() -> void:
 if not active:return
 _strike_epoch+=1
 _clear_press()

func _clear_press() -> void:
 var was_dragging:=_dragging
 if _dragging:
  workshop.set_drop_hover("")
  workshop.place_workpiece()
 _pointer=false
 _on_button=false
 _held_swing=false
 _button_tap_armed=false
 _dragging=false
 _press_wait=0.
 _press_zone=-1
 _aim_screen=Vector2.INF
 if was_dragging:_sync_supplies()
 hammer_button.text="锤击"

func handle_input(event: InputEvent) -> void:
 if guild_ledger.visible:
  if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
   guild_ledger.hide()
   get_viewport().set_input_as_handled()
  return
 if event is InputEventKey and event.pressed and not event.echo:
  match event.keycode:
   KEY_ESCAPE:
    if _dragging:_clear_press()
    else:leave()
   KEY_F11:game.toggle_fullscreen()
  get_viewport().set_input_as_handled()
  return
 if not _pointer:return
 if event is InputEventMouseMotion and _held_swing:
  if workshop.hit_test(event.position):
   _aim_screen=event.position
   _press_zone=workshop.strike_zone(event.position)
 elif event is InputEventMouseMotion and not _locked and not _held_swing:
  var limit:=11.*screen.scale.x
  if _dragging or event.position.distance_squared_to(_press_origin)>limit*limit:
   if not _dragging:_close_supplies()
   _dragging=true
   workshop.drag_workpiece(event.position)
   var job: Dictionary=Farm.smithy.draft(Farm)
   var target: String=workshop.device_at(event.position)
   workshop.set_drop_hover(target if target!="" and Farm.smithy.can_treat(job,target) else "")
   get_viewport().set_input_as_handled()
 elif event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
   _clear_press()
   get_viewport().set_input_as_handled()
  elif event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
   _pointer=false
   if _dragging:
    _dragging=false
    workshop.set_drop_hover("")
    var zone: String=workshop.device_at(event.position)
    if zone!="" and Farm.smithy.can_treat(Farm.smithy.draft(Farm),zone):_begin_treatment(zone)
    else:
     workshop.place_workpiece()
     _sync_supplies()
   elif not _held_swing:_request_swing(true,_press_zone,_aim_screen)
   get_viewport().set_input_as_handled()

func click_bench(event: InputEvent) -> void:
 if guild_ledger.visible:return
 if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT:return
 if _treatment!="":return
 var job: Dictionary=Farm.smithy.draft(Farm)
 if not Farm.smithy.can_strike(job) or not workshop.hit_test(event.position):return
 # Discard a press that began during another swing even if released after it.
 if _swing_input_blocked():
  get_viewport().set_input_as_handled()
  return
 if _tap_only(job):
  _request_swing(true,workshop.strike_zone(event.position),event.position)
 else:
  _pointer=true
  _held_swing=false
  _press_wait=0.
  _press_origin=event.position
  _aim_screen=event.position
  _press_zone=workshop.strike_zone(event.position)
 get_viewport().set_input_as_handled()

func _tool_down() -> void:
 if _swing_input_blocked():
  _on_button=false
  _button_tap_armed=false
  return
 _held_swing=_tap_only(Farm.smithy.draft(Farm))
 _on_button=not _held_swing
 _button_tap_armed=not _held_swing
 _press_zone=-1
 _aim_screen=Vector2.INF
 _press_wait=0.
 if _held_swing:_request_swing()

func _reset_frenzy_test() -> void:
 if not Farm.smithy.manual_frenzy:return
 Farm.smithy.manual_frenzy=false
 _cancel_input_window()
 workshop.workpiece_prism(false)

func _sync_frenzy_test_button(job: Dictionary) -> void:
 if not frenzy_test_button:return
 var forge=Farm.smithy
 if forge.manual_frenzy and not forge.can_strike(job):_reset_frenzy_test()
 var on: bool=forge.manual_frenzy
 frenzy_test_button.set_pressed_no_signal(on)
 frenzy_test_button.visible=not job.is_empty() and _treatment.is_empty() and not _shatter_playing
 frenzy_test_button.text="虹纹：开" if on else "虹纹：关"
 # Never replace or extend a natural rainbow window. Switching off cancels a pending fast impact.
 frenzy_test_button.disabled=not on and (_busy() or not _on_anvil(job) or forge.is_frenzy(job))
 frenzy_test_button.tooltip_text="关闭后恢复正常锻打" if on else ("等待自然狂热结束" if forge.is_frenzy(job) else ("先选一把可锻打的剑坯" if not forge.can_strike(job) else "手动保持虹纹狂热，退出工位即关闭"))

func _toggle_frenzy_test() -> void:
 if not Rules.can_test_frenzy() or not active:return
 var forge=Farm.smithy
 var job: Dictionary=forge.draft(Farm)
 if forge.manual_frenzy:
  _reset_frenzy_test()
  _notice("狂热测试已关闭，恢复正常锻打。")
 elif not _busy() and _on_anvil(job) and not forge.is_frenzy(job):
  _clear_press()
  forge.manual_frenzy=true
  workshop.workpiece_prism(true,randf_range(0.,TAU))
  _show_burst("虹纹狂热",GOLD)
  _notice("狂热测试已开启；再点一次即可关闭。")
 _refresh()

func _tap_only(job: Dictionary) -> bool:
 return Farm.smithy.is_frenzy(job)

func _notice(copy: String,tint: Color=GOLD) -> void:
 result.text=copy
 result.add_theme_color_override("font_color",tint)

func _begin(id: String) -> void:
 if _busy():return
 if id in Rules.INDEPENDENT:
  _start_fusion(id)
  return
 if not Farm.smithy.begin(Farm,id):
  _notice("坯料尚未备齐，或存档暂时写不进去。",RUST)
  return
 _scrap_pending=false
 _notice("坯料已放上铁砧。")
 _refresh()
 workshop.place_workpiece()

func _start_fusion(id:String) -> void:
 if _busy() or not Farm.smithy.can_begin(Farm,id):return
 _clear_press()
 _fusion_id=id
 _scrap_pending=false
 _refresh()
 treatment_note.text="种子汇聚，生命萌发…" if id=="world_tree_blade" else "溪鱼化流，水灵汇聚…"
 fusion_cancel.show()
 treatment_panel.show()
 workshop.play_fusion(id,_finish_fusion.bind(id))

func _cancel_fusion() -> void:
 if _fusion_id=="":return
 _fusion_id=""
 workshop.cancel_fusion()
 treatment_panel.hide()
 fusion_cancel.hide()
 _notice("融合已取消，未扣除金币及材料。",MUTED)
 _refresh()

func _finish_fusion(id:String) -> void:
 if not active or _fusion_id!=id:return
 _fusion_id=""
 workshop.cancel_fusion()
 fusion_cancel.hide()
 treatment_panel.hide()
 if not Farm.smithy.begin(Farm,id):
  _notice("融合未能保存，未扣除金币及材料。",RUST)
  _refresh()
  return
 _notice("材料融合完成，已获得 +0 剑胚。",GOLD)
 _refresh()
 workshop.place_workpiece()
 _show_burst("融合完成",GOLD)


func _heat() -> void:
 _begin_treatment("heat")

func _cool() -> void:
 _begin_treatment("normalize" if Farm.smithy.can_treat(Farm.smithy.draft(Farm),"normalize") else "quench")

func _begin_treatment(mode: String) -> void:
 var job: Dictionary=Farm.smithy.draft(Farm)
 if _busy() or workshop.workpiece_moving() or not Farm.smithy.can_treat(job,mode):return
 _clear_press()
 _scrap_pending=false
 workshop.workpiece_prism(false)
 _treatment=mode
 _treatment_time=-1.
 treatment_note.text="工序移位中…"
 fusion_cancel.hide()
 treatment_panel.show()
 workshop.start_treatment(mode)
 _refresh()
 _tick_treatment(0.)

func _tick_treatment(delta: float) -> void:
 if _treatment_time<0. and not workshop.workpiece_moving():_treatment_time=0.
 if _treatment_time<0.:return
 _treatment_time+=delta
 var seconds:=2.0 if _treatment=="heat" else 1.6
 var fraction:=clampf(_treatment_time/seconds,0.,1.)
 var warmth:=roundi(100.*fraction) if _treatment=="heat" else roundi(100.*(1.-fraction))
 workshop.treatment_frame(_treatment,_treatment_time,warmth)
 treatment_note.text={"heat":"加热中…","normalize":"正火冷却中…","quench":"淬火中…"}.get(_treatment,"处理中…")
 if fraction>=1.:_take_out()

func _take_out() -> void:
 if _treatment=="" or _treatment_time<0. or workshop.workpiece_moving():return
 var mode:=_treatment
 var ok:bool=Farm.smithy.complete_treatment(Farm,mode)
 _treatment=""
 treatment_panel.hide()
 workshop.stop_treatment(not (ok and mode=="heat"))
 if not ok or mode!="heat":workshop.place_workpiece()
 _notice({"heat":"加热完成","normalize":"正火完成","quench":"淬火完成"}.get(mode,"处理完成") if ok else "处理未能保存，请重试。",GOLD if ok else RUST)
 _refresh()
 if ok and mode=="quench":_store_and_present()

func _swing() -> void:
 if not _button_tap_armed:return
 _button_tap_armed=false
 _request_swing()

func _swing_input_blocked() -> bool:
 return _locked or _shatter_playing or workshop.workpiece_moving()

func _request_swing(deliberate: bool=true,zone: int=-1,screen_point: Vector2=Vector2.INF) -> void:
 if not active or guild_ledger.visible or _dragging or _treatment!="" or _swing_input_blocked():return
 var forge=Farm.smithy
 var job: Dictionary=forge.draft(Farm)
 var chart: Dictionary=forge.odds(job)
 var fast:=_tap_only(job)
 if chart.is_empty() or (not deliberate and (fast or chart["shatter"]==1000)):return
 _scrap_pending=false
 _locked=true
 _refresh()
 hammer_button.text="挥锤中"
 workshop.play_swing(_land_hit.bind(job,fast,_strike_epoch),_end_swing,fast,zone,screen_point)

func _land_hit(old: Dictionary,fast: bool,epoch: int) -> String:
 var period: float=workshop.FRENZY_PERIOD if fast else workshop.SWING_PERIOD
 var impact_after:=last_impact_us+roundi(period*1000000.)
 while Time.get_ticks_usec()<impact_after:
  await get_tree().process_frame
 var forge=Farm.smithy
 # An animation can land after the timer. Never turn a safe click into a paid risk.
 if not active or epoch!=_strike_epoch or (fast and not forge.is_frenzy(forge.draft(Farm))):return ""
 var had_frenzy: bool=forge.is_frenzy(old)
 last_impact_us=Time.get_ticks_usec()
 var job: Dictionary=forge.strike_result(Farm)
 if job.is_empty():
  _notice("本锤未能存档，强化未变动。",RUST)
  return ""
 var outcome: String=job["last"]
 var tint:=Color(Rules.OUTCOME_COLORS[outcome])
 var changed: bool=forge.visual_milestone(job)>forge.visual_milestone(old)
 var started: bool=forge.is_frenzy(job) and not had_frenzy
 workshop.impact(outcome,fast)
 workshop.pulse_appraisal_outcome(outcome)
 if outcome=="shatter":
  # impact() already fractured the pre-hit mesh. Do not redisplay a draft or hide that mesh mid-burst.
  _shatter_playing=true
  _clear_press()
  _scrap_pending=false
  stock_panel.hide()
  bench_actions.hide()
  action_hint.hide()
  chain_panel.hide()
  _guide.hide()
  _close_supplies()
  supply_toggle.hide()
  scrap_button.disabled=true
  exit_button.disabled=true
  _sync_frenzy_test_button({})
  _show_chances({}, {})
  workshop.workpiece_prism(false)
  workshop.set_next_estimate("")
  workshop.set_appraisal("0 金币",forge.title(old),"武器已损毁","当前估价")
  workshop.show_gain(forge.price(old),0,false,fast)
  _notice("%s · 已碎裂，无可回收材料。"%forge.title(old),tint)
  _show_burst("坯料碎裂",tint)
  return outcome
 else:
  _notice(Rules.OUTCOME_NAMES[outcome],tint)
  if started:
   workshop.workpiece_prism(true,randf_range(0.,TAU))
   _show_burst("虹纹狂热",GOLD)
  elif changed:
   _show_burst("造型进化 +%d"%int(job["hits"]),GOLD)
  elif outcome=="crit" and not fast:_show_burst("大成功",tint)
  elif outcome=="chip":_show_burst("保持",tint)
 _refresh()
 workshop._blade.recoil(outcome,fast)
 workshop.show_gain(forge.price(old),forge.price(job),changed,fast)
 return outcome

func _show_burst(copy: String,tint: Color) -> void:
 if _burst_tween and _burst_tween.is_valid():_burst_tween.kill()
 burst.text=copy
 burst.add_theme_color_override("font_color",tint)
 burst.modulate.a=1.
 burst.scale=Vector2.ONE*.84
 burst.show()
 _burst_tween=create_tween()
 _burst_tween.tween_property(burst,"scale",Vector2.ONE,.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
 _burst_tween.tween_interval(.36)
 _burst_tween.tween_property(burst,"modulate:a",0.,.24)
 _burst_tween.tween_callback(burst.hide)

func _end_swing() -> void:
 _locked=false
 if not active or _shatter_playing:return
 # Only genuine continuous hold, started while idle, can repeat.
 if (_pointer or _on_button) and _held_swing:_request_swing(false,_press_zone,_aim_screen)
 if not _locked:_refresh()

func _finish() -> void:
 if _busy():return
 var forge=Farm.smithy
 var job:Dictionary=forge.draft(Farm)
 if forge.finished(job):
  # This action exists only when a previous save genuinely failed.
  _store_and_present()
  return
 if not forge.can_strike(job) and not forge.at_cap(job):return
 if workshop.workpiece_moving():return
 if not forge.request_finish(Farm):
  _notice("收工未能保存，请重试。",RUST)
  return
 _clear_press()
 _refresh()
 if forge.finished(forge.draft(Farm)):_store_and_present()
 else:_heat()

func _store_and_present() -> void:
 if not active or _locked:return
 var forge=Farm.smithy
 var completed:Dictionary=forge.draft(Farm).duplicate(true)
 if not forge.finished(completed):return
 _clear_press()
 _locked=true
 if not forge.store_finished(Farm):
  _locked=false
  _notice("未能写入武器库。成品已保留，可重试入库。",RUST)
  _refresh()
  return
 _scrap_pending=false
 workshop.workpiece_prism(false)
 workshop.show_blade(completed,forge.form(completed),forge.tint(completed))
 workshop.set_next_estimate("")
 workshop.set_appraisal(_coins(forge.price(completed))+" 金币",forge.title(completed),"已收入武器库","成品估价")
 workshop.set_appraisal_odds_visible(false)
 workshop.frame_finished_work()
 workshop._hammer.hide()
 workshop._rim.hide()
 bench_panel.hide()
 _guide.hide()
 chain_panel.hide()
 stock_panel.hide()
 supply_toggle.hide()
 _close_supplies()
 _sync_frenzy_test_button({})
 exit_button.disabled=true
 completion_title.text=forge.title(completed)
 completion_receipt.text="估价 %d 金币  ·  已收入武器库"%forge.price(completed)
 completion_panel.show()
 _completion_left=COMPLETION_SECONDS

func _open_guild() -> void:
 if _busy():return
 _clear_press()
 guild_ledger.open("guild")

# Reuse the existing material picker and its transaction. The selected UID, not
# the first matching sword of this family, is the base for this conversion.
func pick_branch_base(uid: String) -> bool:
 if _busy() or uid.is_empty() or not Farm.smithy.draft(Farm).is_empty():return false
 for piece: Dictionary in Farm.smithy.eligible_bases(Farm):
  if str(piece.uid)!=uid:continue
  guild_ledger.hide()
  base_uid=uid
  branch_id=""
  _refresh()
  _notice("已选中武器库中的这把 +9 基础剑，请选择转铸材料。")
  return true
 return false

func _scrap() -> void:
 if _busy():return
 var job: Dictionary=Farm.smithy.draft(Farm)
 if job.is_empty():return
 if not _scrap_pending:
  _scrap_pending=true
  _notice("再点一次确认回收当前坯料。",RUST)
  _refresh()
  return
 if not Farm.smithy.scrap_draft(Farm):
  _notice("回收尚未写入存档。请再试。",RUST)
  return
 _clear_press()
 _scrap_pending=false
 _notice("回收坯料 +4 金币")
 _refresh()

func _show_chances(job: Dictionary,chart: Dictionary) -> void:
 workshop.set_appraisal_odds(chart)
 workshop.set_appraisal_odds_visible(_on_anvil(job))


func _refresh() -> void:
 _refresh_balance()
 if _shatter_playing or _completion_left>0.:return
 var forge=Farm.smithy
 var job: Dictionary=forge.draft(Farm)
 _sync_frenzy_test_button(job)
 var working:=not job.is_empty()
 var on_bench:=_treatment.is_empty() and _fusion_id.is_empty()
 var book_data: Dictionary=forge.state(Farm)["book"]
 bench_panel.visible=on_bench
 bench_actions.visible=working
 stock_panel.visible=not working and on_bench
 supply_toggle.visible=working and on_bench and not forge.finished(job)
 if not working:_supplies_expanded=true
 _sync_supplies()
 var chart: Dictionary=forge.odds(job)
 _show_chances(job,chart)
 if working:
  _refresh_material(job)
 else:_refresh_stock(book_data)
 _refresh_appraisal(job)
 var form_id: int=forge.form(job) if working else 0
 var color: Color=forge.tint(job) if working else Color.WHITE
 workshop.show_blade(job,form_id,color)
 if _treatment!="":
  workshop._rim.hide()
  workshop._hammer.hide()
 _chain_status(job)
 action_hint.visible=working
 var phase:=String(job.get("phase",""))
 var heat_available:=working and forge.can_treat(job,"heat")
 var normalize_available:=working and forge.can_treat(job,"normalize")
 var quench_available:=working and forge.can_treat(job,"quench")
 var forging:=working and phase=="forge"
 var done:=working and forge.finished(job)
 var final_heat:=forging and forge.family(job) not in Rules.INDEPENDENT
 action_hint.text="点按锤击 · 长按连打" if forging else {"cold":"冷剑胚 · 先加热","heated":"加热完成 · 开始正火","finishing":"继续最终加热","final_heated":"最终加热完成 · 淬火","finished":"成品已完成 · 等待入库"}.get(phase,"")
 if forging and forge.at_cap(job):action_hint.text="已达强化上限 · 最终加热后淬火" if final_heat else "已达强化上限 · 可完成锻造"
 elif forging and forge.is_frenzy(job):action_hint.text="虹纹免碎 · 快速点按，结束后恢复常规概率"
 heat_button.visible=heat_available
 heat_button.disabled=_busy() or not heat_available
 heat_button.text="最终加热" if phase=="finishing" else "加热"
 heat_button.tooltip_text="自动完成加热"
 cool_button.visible=normalize_available or quench_available
 cool_button.text="正火" if normalize_available else "淬火"
 cool_button.tooltip_text="自动完成当前处理工序"
 cool_button.disabled=_busy() or not cool_button.visible
 hammer_button.visible=forging and not forge.at_cap(job)
 hammer_button.text="挥锤中" if _locked else "锤击"
 hammer_button.disabled=chart.is_empty() or _treatment!=""
 finish_button.visible=forging or done
 finish_button.disabled=_busy() or not finish_button.visible
 finish_button.text="重试入库" if done else ("最终加热" if final_heat else "完成锻造")
 finish_button.icon=heat_button.icon if final_heat else Icons.icon("sell")
 finish_button.tooltip_text="加热后不能继续锻打，淬火后完成锻造。" if final_heat else ("重新尝试保存这把成品。" if done else "展示成品并自动收入武器库。")
 scrap_button.visible=working and not done
 scrap_button.disabled=_busy() or not working
 scrap_button.text="确认回收" if _scrap_pending else "回收坯料"
 exit_button.disabled=_locked or _treatment!=""

func _refresh_material(job: Dictionary) -> void:
 var forge=Farm.smithy
 var stock: Dictionary=Rules.STOCK[job["id"]]
 var fruit: Dictionary=Rules.GIANTS.get(job.get("giant",""),{})
 var affinity: String=stock["element"]
 if not fruit.is_empty():affinity+=" / "+String(fruit["prefix"])
 material_note.text="%s · %s"%[Rules.Guild.TYPES.get(forge.weapon_kind(job),"旧工件"),affinity]
 attribute_note.text=fruit.get("lore",stock["lore"])
 var next_shape: int=forge.next_visual_change(job)
 if forge.at_cap(job):shape_note.text="基础剑已封顶" if job.id=="iron" else "已达终阶"
 elif next_shape>=0:shape_note.text="下次造型进化 +%d"%next_shape
 else:shape_note.text="保持当前造型 · +9 淬火入库后可转铸" if job.id=="iron" else "造型已定型 · 可继续强化"

func _refresh_appraisal(job: Dictionary) -> void:
 if job.is_empty():
  workshop.set_next_estimate("")
  workshop.set_appraisal("—","铁砧空闲","选坯或转铸后开始锻打","工坊估价")
  return
 var forge=Farm.smithy
 var name_copy: String=forge.title(job)
 var phase:=String(job.get("phase",""))
 var detail: String={"cold":"冷剑胚 · 待加热","heated":"加热完成 · 正火","finishing":"待最终加热","final_heated":"加热完成 · 待最终淬火","finished":"成品已完成"}.get(phase,"")
 var metric: String="当前估价"
 if not _treatment.is_empty():detail="工序进行中"
 elif phase=="forge" and forge.at_cap(job):detail="已达强化上限"
 var next_job:=job.duplicate(true)
 next_job["hits"]=int(job.hits)+1
 workshop.set_next_estimate("" if forge.at_cap(job) or forge.finished(job) else "下一等级："+_coins(forge.price(next_job))+" 金币")
 workshop.set_appraisal(_coins(forge.price(job))+" 金币",name_copy,detail,metric)

func _refresh_stock(book_data: Dictionary) -> void:
 var forge=Farm.smithy
 for key in pick:
  var spec: Dictionary=Rules.STOCK[key]
  var row: Button=pick[key]
  row.disabled=_busy() or not forge.can_begin(Farm,key)
  var materials: String="" if spec["item"]=="" else " + "+String(Farm.PRODUCTS[spec["item"]]["name"])
  if spec.has("seeds"):materials=" + 种子 × %d"%spec.seeds
  _pick_titles[key].text=String(spec["name"])
  _pick_costs[key].text="%d 金币%s"%[spec["cost"],materials]
  row.accessibility_name="%s，%s"%[_pick_titles[key].text,_pick_costs[key].text]
  row.modulate=Color("a3aba5") if row.disabled else Color.WHITE
  if key=="iron":row.tooltip_text="基础剑最多强化至 +9，沿用 +6 造型。淬火后收入武器库，即可用于材料转铸。"
  else:row.tooltip_text=String(spec.lore)+"\n独立锻造，不消耗基础剑。"
 _refresh_branch_form()
 for child in book.get_children():
  book.remove_child(child)
  child.queue_free()
 var discoveries: Dictionary=forge.state(Farm).get("discovered",{})
 var records:=book_data.values()
 records.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return a.order>b.order)
 book_scroll.scroll_vertical=0
 for record in records:
  var family_id: String=forge.family(record)
  if family_id not in Rules.FORMAL_SERIES:continue
  if family_id in Rules.INDEPENDENT and not discoveries.has(family_id):continue
  var row:=HBoxContainer.new()
  book.add_child(row)
  Craft.picture(row,FormIcons.texture(record),28)
  var named:=_line(row,forge.title(record),16,MUTED)
  named.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 if book.get_child_count()==0:_line(book,"完成的武器会记在这里。",16,MUTED)

func _refresh_branch_form() -> void:
 var bases: Array=Farm.smithy.eligible_bases(Farm)
 for row in base_list.get_children():
  base_list.remove_child(row)
  row.queue_free()
 if bases.size()==1:base_uid=bases[0].uid
 var found:=false
 for piece: Dictionary in bases:
  var uid:=str(piece.uid)
  var number:=str(int(uid.trim_prefix("forge-")))
  var title:="+9 基础剑  #%s"%number
  if uid==base_uid:
   found=true
   branch_base.text=title+("  ▾" if bases.size()>1 else "")
  if bases.size()>1:
   var row:=_key(base_list,title,"Base"+number,_choose_base.bind(uid),Vector2(0,39))
   row.icon=branch_base.icon
   row.add_theme_constant_override("icon_max_width",28)
   row.add_theme_font_size_override("font_size",15)
   row.clip_text=true
   row.tooltip_text=title
 if not found:
  base_uid=""
  branch_base.text="暂无 +9 基础剑" if bases.is_empty() else "选择 +9 基础剑  ▾"
 branch_base.disabled=bases.size()<2
 branch_base.tooltip_text=branch_base.text
 base_scroll.hide()
 material_grid.show()
 for id: String in material_tiles:
  var item:=String(Rules.STOCK[id].item)
  var amount:=int(Farm.inventory.get(item,0))
  var tile: Button=material_tiles[id].tile
  tile.disabled=amount<1
  tile.modulate=Color("919791") if tile.disabled else Color.WHITE
  tile.tooltip_text="%s × %d → %s"%[Farm.PRODUCTS[item].name,amount,Farm.smithy.title({"id":id,"hits":9})]
  material_tiles[id].qty.text=_coins(amount) if amount<10000 else "9999+"
  if tile.disabled and branch_id==id:branch_id=""
 _update_branch_action()

func _toggle_bases() -> void:
 base_scroll.visible=not base_scroll.visible
 material_grid.visible=not base_scroll.visible
 _update_branch_action()

func _choose_base(uid: String) -> void:
 base_uid=uid
 _refresh_branch_form()

func _choose_material(id: String) -> void:
 branch_id="" if branch_id==id else id
 _update_branch_action()

func _update_branch_action() -> void:
 for id in material_tiles:
  material_tiles[id].tile.set_pressed_no_signal(branch_id==id)
 branch_apply.disabled=_busy() or base_scroll.visible or not Farm.smithy.can_branch(Farm,branch_id,base_uid)
 branch_icon.visible=false
 branch_note.add_theme_color_override("font_color",MUTED)
 if base_scroll.visible:branch_note.text="再次点击上方剑卡可取消"
 elif base_uid.is_empty():
  branch_note.text="基础剑锻至 +9 后收入武器库" if branch_base.disabled else "请选择一把基础剑"
 elif branch_id.is_empty():branch_note.text="选择材料，预览转铸结果"
 else:
  var preview:={"id":branch_id,"hits":9}
  branch_icon.texture=FormIcons.texture(preview)
  branch_icon.show()
  branch_note.add_theme_color_override("font_color",GOLD)
  branch_note.text="转为  "+Farm.smithy.title(preview)

func _begin_selected_branch() -> void:
 if _busy() or not Farm.smithy.draft(Farm).is_empty():return
 var uid:=base_uid
 var id:=branch_id
 if uid=="" or id=="":return
 if not Farm.smithy.begin_branch(Farm,id,uid):
  _notice("转铸未完成，未扣除材料。请重新核对选择。",RUST)
  _refresh()
  return
 _clear_press()
 _scrap_pending=false
 base_uid=""
 branch_id=""
 _notice("转铸完成：%s · 可继续锻打或最终加热。"%Farm.smithy.title(Farm.smithy.draft(Farm)))
 _refresh()
 workshop.place_workpiece()

func _chain_status(job: Dictionary) -> void:
 chain_panel.visible=Farm.smithy.is_frenzy(job)
 if not chain_panel.visible:return
 if Farm.smithy.manual_frenzy:
  chain_title.text="虹纹狂热 · 免碎"
  chain_count.text="手动测试"
  chain_bar.value=100.
  return
 var remaining: float=job["frenzy"]
 chain_title.text="虹纹狂热 · 免碎"
 chain_title.text="免碎即将结束" if remaining<=.6 else "虹纹狂热 · 免碎"
 chain_count.text="%.1f 秒"%(ceilf(remaining*10.)*.1)
 chain_bar.value=100.*remaining/float(job.get("frenzy_total",Rules.FRENZY_SECONDS))

func _on_anvil(job: Dictionary) -> bool:
 return Farm.smithy.can_strike(job) and _treatment.is_empty() and not _dragging and not workshop.workpiece_moving() and not guild_ledger.visible

func _coins(value: int) -> String:
 return str(value) if value<1000000 else "%.2f 万"%(float(value)/10000.)
