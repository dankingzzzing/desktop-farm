extends Control

const Catalog=preload("res://scripts/fish_catalog.gd")
const Gear=preload("res://scripts/fishing_progress.gd")
const Type=preload("res://scripts/fishing.gd")
const FONT=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
const INK=Color("364d46")
const PAPER=Color("fff9e8")
const MOSS=Color("88a780")
const GOLD=Color("d49d55")

var fishing: Node3D
var hud: CanvasLayer
var banner: PanelContainer
var goal: PanelContainer
var title: Label
var hint: Label
var book: PanelContainer
var merchant: PanelContainer
var shop_rows: VBoxContainer
var rows: VBoxContainer
var book_summary: Label
var water_filter: String="all"
var result: PanelContainer
var result_title: Label
var result_fish: Label
var result_text: Label
var picture: TextureRect
var _paints: Dictionary={}
var _field_hud: Dictionary={}

func setup(host: Node3D) -> void:
 fishing=host;hud=host.game.hud
 name="CreekFishingUI";mouse_filter=MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 z_index=105
 goal=hud.panel(self)
 goal.mouse_filter=MOUSE_FILTER_IGNORE
 goal.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
 goal.offset_left=-216;goal.offset_right=216
 goal.offset_top=94;goal.offset_bottom=147
 _center(goal,"溪边的第一尾鱼 · 往农场西侧走",18)
 goal.hide()
 banner=hud.panel(self,Vector2(460,94))
 banner.mouse_filter=MOUSE_FILTER_IGNORE
 banner.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
 banner.offset_left=-230;banner.offset_right=230
 banner.offset_top=-210;banner.offset_bottom=-116
 var copy:=VBoxContainer.new()
 copy.mouse_filter=MOUSE_FILTER_IGNORE
 banner.add_child(copy)
 title=_center(copy,"",25)
 hint=_center(copy,"",17)
 banner.hide()
 result=hud.panel(self,Vector2(530,363))
 result.name="FishingSettlement"
 result.add_theme_stylebox_override("panel",hud.style(PAPER,22,Color("cfac71")))
 result.set_anchors_and_offsets_preset(PRESET_CENTER)
 result.offset_left=-265;result.offset_right=265;result.offset_top=-195;result.offset_bottom=168
 var column:=VBoxContainer.new();column.add_theme_constant_override("separation",9);result.add_child(column)
 result_title=_center(column,"",30)
 picture=_image(column,null,Vector2(200,112))
 picture.size_flags_horizontal=SIZE_SHRINK_CENTER
 result_fish=_center(column,"",29)
 result_text=_center(column,"",17)
 var buttons:=HBoxContainer.new();buttons.alignment=BoxContainer.ALIGNMENT_CENTER
 column.add_child(buttons)
 hud.button(buttons,"继续散步",func():fishing.stop(),"",Vector2(166,43)).name="FishingDone"
 hud.button(buttons,"鱼类图鉴",func():fishing.stop();open_book(),"fish",Vector2(166,43))
 result.hide()
 book=hud.panel(hud.root,Vector2(840,480))
 book.name="CreekFishBook"
 book.set_anchors_and_offsets_preset(PRESET_CENTER)
 book.offset_left=-420;book.offset_right=420;book.offset_top=-253;book.offset_bottom=227
 var page:=VBoxContainer.new();page.add_theme_constant_override("separation",12);book.add_child(page)
 var header:=HBoxContainer.new();page.add_child(header)
 hud.text(header,"溪谷鱼类图鉴",32,INK).size_flags_horizontal=SIZE_EXPAND_FILL
 hud.button(header,"",hud.close_modals,"close",Vector2(40,40))
 book_summary=hud.text(page,"",17,INK.lightened(.22))
 var filters:=HBoxContainer.new()
 filters.add_theme_constant_override("separation",9)
 page.add_child(filters)
 var exclusive_group:=ButtonGroup.new()
 for pair in [["all","全部"],["creek","溪流"],["pond","池塘"],["lake","湖泊"]]:
  var id: String=pair[0]
  var button: Button=hud.button(filters,pair[1],func():water_filter=id;_refresh_book(),"",Vector2(108,35))
  button.name="FishWater_"+id
  button.toggle_mode=true
  button.button_group=exclusive_group
  button.button_pressed=id==water_filter
 var book_scroll:=ScrollContainer.new()
 book_scroll.custom_minimum_size=Vector2(0,358)
 book_scroll.size_flags_vertical=SIZE_EXPAND_FILL
 book_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 page.add_child(book_scroll)
 rows=VBoxContainer.new();rows.add_theme_constant_override("separation",5)
 rows.size_flags_horizontal=SIZE_EXPAND_FILL
 book_scroll.add_child(rows)
 book.hide()
 _build_merchant()
 hud.button(hud.management,"溪谷鱼类图鉴",open_book,"fish",Vector2(190,42)).name="OpenFishingBook"
 hud.button(hud.management,"渔具商人",open_merchant,"fish",Vector2(190,42)).name="OpenFishingMerchant"

func _center(parent: Node,value: String,font_size: int) -> Label:
 var label: Label=hud.text(parent,value,font_size,INK)
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 label.mouse_filter=MOUSE_FILTER_IGNORE
 return label

func _image(parent: Node,texture: Texture2D,minimum: Vector2) -> TextureRect:
 var image:=TextureRect.new()
 image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 image.texture=texture;image.custom_minimum_size=minimum
 image.mouse_filter=MOUSE_FILTER_IGNORE
 parent.add_child(image)
 return image

func open_book() -> void:
 hud.close_modals()
 _refresh_book()
 book.show()
 hud.present_panel(book)
 hud._modal_backdrop.show()
 hud.call_deferred("_fit_layout")

func _refresh_book() -> void:
 for row in rows.get_children():
  rows.remove_child(row)
  row.queue_free()
 var records: Dictionary=Farm.progress_data.get("fish_records",{}) if Farm.progress_data.get("fish_records",{}) is Dictionary else {}
 var found:=0
 for key in Catalog.SPECIES:
  var spec: Dictionary=Catalog.SPECIES[key]
  var entry: Dictionary=records.get(key,{}) if records.get(key,{}) is Dictionary else {}
  var caught:=int(entry.get("count",0))>0
  if caught:found+=1
  if water_filter!="all" and water_filter not in spec["waters"]:continue
  var band: PanelContainer=hud.panel(rows,Vector2(0,72))
  var line:=HBoxContainer.new();line.add_theme_constant_override("separation",16);band.add_child(line)
  var art:=_image(line,Catalog.art(key),Vector2(86,47))
  if not caught:art.modulate=Color(.31,.40,.33,.39)
  var information:=VBoxContainer.new();information.size_flags_horizontal=SIZE_EXPAND_FILL;line.add_child(information)
  var lake_only: bool=spec["waters"]==["lake"]
  var heading: String=spec["name"] if caught else "尚未发现"
  if lake_only:heading+="  ·  湖泊限定"
  hud.text(information,heading,21,INK)
  hud.text(information,spec["habitat"],16,INK.lightened(.23))
  if caught:
   hud.text(information,spec["detail"],15,INK.lightened(.29))
   hud.text(line,"%s\n%d 尾 · %.1f cm"%["★".repeat(int(entry.get("stars",1))),entry["count"],entry["best"]],16,INK)
 book_summary.text="已收录 %d / %d　　湖泊限定鱼种需划船前往深水。"%[found,Catalog.SPECIES.size()]

var _goal_tick: float = 0.0

func update_goal(delta: float=0.0) -> void:
 _goal_tick-=delta
 if _goal_tick>0.0:return
 _goal_tick=.25
 var records: Variant=Farm.progress_data.get("fish_records",{})
 var has_catch: bool=records is Dictionary and not records.is_empty()
 goal.visible=fishing.farmer.active and not has_catch and fishing.stage==Type.Stage.IDLE and not hud.modal_open()

func show_session() -> void:
 goal.hide();banner.show();result.hide()
 _field_hud.clear()
 for control in [hud.care_dock,hud.side_tools,hud.control_hint,hud.tutorial,hud.management_toggle,hud.view_toggle,hud.view_strip]:
  _field_hud[control]=control.visible
  control.hide()
 queue_redraw()

func hide_session() -> void:
 banner.hide();result.hide()
 for control in _field_hud:control.visible=_field_hud[control]
 _field_hud.clear()
 queue_redraw()

func show_stage(stage: int) -> void:
 match stage:
  Type.Stage.CAST:
   var at: String={"creek":"溪边","pond":"塘边","lake":"深湖"}.get(fishing.spot["kind"],"")
   _copy(at+"抛竿",Gear.BAITS[fishing._bait]["name"]+" · Esc 收竿")
  Type.Stage.WAIT:
   _copy("看住水面的浮漂","已拨过浮漂 · 等待鱼咬钩" if fishing.bait_nudged else "Q 轻拨浮漂 · 出现感叹号时提竿")
  Type.Stage.BITE:_copy("鱼咬钩了！","现在按左键提竿")
  Type.Stage.FIGHT:_copy("稳住鱼线","左键加力 · 松手减力 · R 放线")
  Type.Stage.LAND:_copy("拉上岸了！","鱼线收紧，准备接住渔获")
 queue_redraw()

func _copy(heading: String,body: String) -> void:
 title.text=heading;hint.text=body

func show_result(catch_data: Dictionary) -> void:
 banner.hide()
 result_title.text="发现新鱼种" if catch_data["first"] else "今天的渔获"
 result_title.add_theme_color_override("font_color",GOLD.darkened(.32) if catch_data["first"] else INK)
 result_fish.text=Catalog.SPECIES[catch_data["key"]]["name"]
 picture.texture=Catalog.art(catch_data["key"])
 result_text.text="%.1f cm  ·  %s  ·  钓鱼经验 +%d"%[catch_data["length"],"★".repeat(catch_data["stars"]),catch_data["xp"]]
 result.show()
 preload("res://scripts/ui_motion.gd").reveal(result)
 queue_redraw()

func _draw() -> void:
 if not fishing:return
 if fishing.stage==Type.Stage.BITE:
  var surface: Vector3=fishing.bobber.position+Vector3.UP*.47
  var local_point: Vector2=get_global_transform_with_canvas().affine_inverse()*fishing.game.world.camera.unproject_position(surface)
  var lift:=sin(fishing.elapsed*9.)*4.
  local_point.y-=lift
  draw_circle(local_point,25.,Color("6d4b33"),true,-1.,true)
  draw_circle(local_point,22.,Color("ffe5a5"),true,-1.,true)
  draw_string(FONT,local_point+Vector2(-9.,10.),"！",HORIZONTAL_ALIGNMENT_LEFT,-1,29,INK)
 if fishing.stage!=Type.Stage.FIGHT:return
 var fight_scale:=clampf(minf(size.x/1260.,size.y/719.),.61,1.43)
 var heat: float=clampf(fishing.line_wear*.71+fishing.strain*.87,0.,1.)
 var kick:=Vector2(sin(fishing.elapsed*67.),cos(fishing.elapsed*73.))*smoothstep(.39,.95,heat)*2.6
 draw_set_transform(Vector2(size.x-(358.+23.)*fight_scale,size.y*.5-280.*fight_scale)+kick,0.,Vector2.ONE*fight_scale)
 var origin:=Vector2.ZERO
 _panel(Rect2(origin-Vector2.ONE*2.,Vector2(362,572)),Color("a4ae90").lerp(Color("d07a49"),heat),20.)
 _panel(Rect2(origin,Vector2(358,568)),PAPER,18.)
 draw_line(origin+Vector2(22,54),origin+Vector2(334,54),Color("d7d8ba"),1.25,true)
 draw_string(FONT,origin+Vector2(22,40),("深湖搏鱼" if fishing.spot["kind"]=="lake" else "溪谷搏鱼")+" · 鱼线张力",HORIZONTAL_ALIGNMENT_LEFT,-1,29,INK)
 var rail:=Rect2(origin+Vector2(24,63),Vector2(60,218))
 _panel(rail,Color("e5dfc9"),12.)
 var window: float=fishing.window
 var upper:=minf(1.,fishing.target+window)
 var lower:=maxf(0.,fishing.target-window)
 var band:=Rect2(rail.position+Vector2(4,(1.-upper)*rail.size.y),Vector2(52,(upper-lower)*rail.size.y))
 _panel(band,MOSS,8.)
 var point:=rail.position+Vector2(30,(1.-fishing.tension)*rail.size.y)
 draw_circle(point,12.,Color("87552d"),true,-1.,true)
 draw_circle(point,9.,Color("ffcf71"),true,-1.,true)
 var match_state: bool=absf(fishing.target-fishing.tension)<window
 var phase: String="已拉回" if fishing.countering else ("鱼在挣扎！" if fishing.pull_direction!=Vector2.ZERO else ("拉力匹配" if match_state else "追踪绿色带"))
 var tint:=MOSS.darkened(.40) if fishing.countering else (Color("b75b39") if fishing.burst>.48 or heat>.45 else INK)
 if heat>.63 and not fishing.countering:phase="线绷太紧！"
 draw_string(FONT,origin+Vector2(99,110),phase,HORIZONTAL_ALIGNMENT_LEFT,-1,23,tint)
 var difficulty: String="强劲" if fishing._fight_power>=1.8 else ("灵活" if fishing._fight_power>=1.3 else "轻巧")
 draw_string(FONT,origin+Vector2(99,151),"鱼势 · "+difficulty,HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
 draw_string(FONT,origin+Vector2(99,186),"R 放线" if fishing._release_cd<=0. else "放线恢复中",HORIZONTAL_ALIGNMENT_LEFT,-1,20,INK)
 draw_string(FONT,origin+Vector2(99,226),"磨损  %d%%"%roundi(fishing.line_wear*100.),HORIZONTAL_ALIGNMENT_LEFT,-1,18,tint)
 _meter(Rect2(origin+Vector2(99,242),Vector2(222,10)),fishing.line_wear,Color("c57853"))
 _draw_steering(origin+Vector2(23,305))
 var pump: bool=fishing.ready_to_pump()
 var pulled: bool=fishing.pump_feedback>0.
 var pump_tint:=Color("dbe7c5") if pump or pulled else Color("ede8d4")
 _panel(Rect2(origin+Vector2(23,448),Vector2(311,42)),pump_tint,9.)
 var prompt: String="提竿成功 · 收线加速" if pulled else ("SPACE  借力提竿" if pump else "稳住绿区，等待提竿时机")
 draw_string(FONT,origin+Vector2(36,476),prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
 draw_string(FONT,origin+Vector2(23,511),"收线进度  %d%%"%roundi(fishing.progress*100.),HORIZONTAL_ALIGNMENT_LEFT,-1,23,INK)
 var progress_track:=Rect2(origin+Vector2(23,526),Vector2(310,19))
 var gold:=GOLD.lerp(Color("d66d35"),heat)
 _meter(progress_track,fishing.progress,gold)
 _progress_fx(progress_track,heat)
 draw_set_transform(Vector2.ZERO)

func _progress_fx(track: Rect2,heat: float) -> void:
 var resisting: bool=fishing.countering
 if heat<.36 and not resisting:return
 var power:=maxf(smoothstep(.35,.86,heat),.58 if resisting else 0.)
 var head:=track.position+Vector2(track.size.x*fishing.progress,track.size.y*.44)
 var tint:=Color("f3914a") if not resisting else Color("d6ae52")
 for i in 9:
  var time:=fposmod(fishing.elapsed*(1.44+i*.053)+i*.163,1.)
  var drift:=Vector2(sin(float(i)*2.62)*time*19.,-time*(14.+i*2.3))
  var p:=head+drift
  var radius: float=(2.+sin(float(i)*7.)*.9)*(1.1-time)
  draw_circle(p,radius,Color(tint,(1.-time)*power),true,-1.,true)
 var tip:=head+Vector2(0.,-3.)
 draw_circle(tip,5.+sin(fishing.elapsed*17.)*1.5,Color(tint,power*.26),true,-1.,true)

func _draw_steering(origin: Vector2) -> void:
 var active: Vector2=fishing.pull_direction
 var glyphs:=["↑","→","↓","←"]
 var keys:=["W","D","S","A"]
 var directions:=Type.DIRECTIONS
 var index: int=directions.find(active)
 if index<0:
  _panel(Rect2(origin-Vector2(0,21),Vector2(311,129)),Color("ebead6"),12.)
  draw_string(FONT,origin+Vector2(16,20),"稳住张力",HORIZONTAL_ALIGNMENT_LEFT,-1,22,INK)
  draw_string(FONT,origin+Vector2(16,58),"收线中断后，鱼才会再次挣扎。",HORIZONTAL_ALIGNMENT_LEFT,-1,17,INK)
  return
 var heading: String="鱼向%s挣扎 · 按 %s"%[glyphs[index],keys[(index+2)%4]]
 draw_string(FONT,origin+Vector2(0,8),heading,HORIZONTAL_ALIGNMENT_LEFT,-1,23,INK)
 for i in directions.size():
  var p:=origin+Vector2(i*79,31)
  var opposite: bool=index>=0 and directions[i]==-active
  _panel(Rect2(p,Vector2(66,60)),MOSS if opposite and fishing.countering else Color("f3cc85") if opposite else Color("eae4cf"),10.)
  draw_string(FONT,p+Vector2(11,37),glyphs[i]+" "+keys[i],HORIZONTAL_ALIGNMENT_LEFT,-1,23,INK)
 draw_string(FONT,origin+Vector2(0,125),"按住反方向 · 可用方向键",HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)

func _meter(track: Rect2,fraction: float,color: Color) -> void:
 _panel(track,Color("e5dfc9"),7.)
 track.size.x*=clampf(fraction,0.,1.)
 if track.size.x>1.:_panel(track,color,7.)

func _build_merchant() -> void:
 merchant=hud.panel(hud.root,Vector2(940,598))
 merchant.name="FishingMerchant"
 merchant.set_anchors_and_offsets_preset(PRESET_CENTER)
 merchant.offset_left=-470;merchant.offset_right=470
 merchant.offset_top=-299;merchant.offset_bottom=299
 var page:=VBoxContainer.new();merchant.add_child(page)
 var header:=HBoxContainer.new();page.add_child(header)
 hud.text(header,"渔具商人",32,INK).size_flags_horizontal=SIZE_EXPAND_FILL
 hud.button(header,"",hud.close_modals,"close",Vector2(40,40))
 var scroll:=ScrollContainer.new();scroll.size_flags_vertical=SIZE_EXPAND_FILL
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 page.add_child(scroll)
 shop_rows=VBoxContainer.new();shop_rows.size_flags_horizontal=SIZE_EXPAND_FILL
 shop_rows.add_theme_constant_override("separation",7)
 scroll.add_child(shop_rows)
 merchant.hide()

func open_merchant() -> void:
 hud.close_modals()
 merchant.show();hud.present_panel(merchant);hud._modal_backdrop.show();hud.call_deferred("_fit_layout")
 _refresh_merchant()

func _refresh_merchant() -> void:
 for child in shop_rows.get_children():
  shop_rows.remove_child(child)
  child.queue_free()
 var data:=Gear.data()
 hud.text(shop_rows,"钓鱼 Lv.%d   ·   %d 经验   ·   %d 金币"%[Gear.level(),data["xp"],Farm.coins],22,INK)
 hud.text(shop_rows,"鱼竿",23,INK)
 for key in Gear.RODS:
  var id: String=key
  var spec: Dictionary=Gear.RODS[id]
  var row:=_shop_row(spec["name"],"需要 Lv.%d · 安全带 +%d%%"%[spec["level"],roundi(spec["window"]*100.)])
  var owned: bool=data["rods"].get(id,false)
  var equipped: bool=data["rod"]==id
  var button: Button=hud.button(row,"使用中" if equipped else ("装备" if owned else "%d 金币"%spec["cost"]),func():Gear.equip_rod(id);_refresh_merchant(),"",Vector2(156,40))
  button.disabled=equipped or (not owned and (Gear.level()<spec["level"] or Farm.coins<spec["cost"]))
 hud.text(shop_rows,"鱼饵与浮漂剂",23,INK)
 for key in Gear.BAITS:
  var id: String=key
  var spec: Dictionary=Gear.BAITS[id]
  var count: int=data["bait"].get(id,0)
  var row:=_shop_row(spec["name"]+("   ×%d"%count if id!="none" else ""),spec["effect"])
  if spec.has("cost"):
   var buy: Button=hud.button(row,"买 3 份 · %d"%spec["cost"],func():Gear.buy_bait(id);_refresh_merchant(),"coin",Vector2(154,40))
   buy.disabled=Farm.coins<spec["cost"]
  var select: Button=hud.button(row,"已装备" if data["selected"]==id else "装备",func():Gear.select_bait(id);_refresh_merchant(),"",Vector2(106,40))
  select.disabled=data["selected"]==id or (count<1 and id!="none")

func _shop_row(heading: String,description: String) -> HBoxContainer:
 var row:=HBoxContainer.new();row.custom_minimum_size.y=54;shop_rows.add_child(row)
 var copy:=VBoxContainer.new();copy.size_flags_horizontal=SIZE_EXPAND_FILL;row.add_child(copy)
 hud.text(copy,heading,20,INK)
 hud.text(copy,description,16,INK.lightened(.24))
 return row

func _panel(rect: Rect2,color: Color,radius: float) -> void:
 var key:=Vector2i(color.to_rgba32(),roundi(radius))
 if not _paints.has(key):
  var box:=StyleBoxFlat.new()
  box.bg_color=color;box.set_corner_radius_all(roundi(radius))
  _paints[key]=box
 draw_style_box(_paints[key],rect)
