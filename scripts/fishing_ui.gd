extends Control

const Catalog=preload("res://scripts/fish_catalog.gd")
const Gear=preload("res://scripts/fishing_progress.gd")
const Creel=preload("res://scripts/fishing_creel.gd")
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
var rows: GridContainer
var book_summary: Label
var water_filter: String="all"
var result: PanelContainer
var result_title: Label
var result_fish: Label
var result_text: Label
var picture: TextureRect
var decisions: HBoxContainer
var done_buttons: HBoxContainer
var tackle: PanelContainer
var tackle_title: Label
var point_buttons: HBoxContainer
var method_buttons: HBoxContainer
var method_help: Label
var fishing_forecast: Label
var rod_select: OptionButton
var bait_select: OptionButton
var cast_button: Button
var power_track: ColorRect
var power_region: ColorRect
var power_mark: ColorRect
var power_label: Label
var _merchant_tab:=0
var shop_status: Label
var _water_day:=-1
var _water_period:=""
var _paints: Dictionary={}
var _field_hud: Dictionary={}

func setup(host: Node3D) -> void:
 fishing=host;hud=host.game.hud
 name="CreekFishingUI";mouse_filter=MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 z_index=105
 goal=hud.panel(hud.dashboard)
 goal.mouse_filter=MOUSE_FILTER_IGNORE
 goal.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
 goal.offset_left=-216;goal.offset_right=216
 # Keep this optional hint between the clock and the expanded camera strip.
 var hint_style:=hud.style() as StyleBoxFlat
 hint_style.content_margin_top=6;hint_style.content_margin_bottom=6
 goal.add_theme_stylebox_override("panel",hint_style)
 goal.offset_top=94;goal.offset_bottom=134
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
 _build_tackle()
 result=hud.panel(self,Vector2(542,382))
 result.name="FishingSettlement"
 result.add_theme_stylebox_override("panel",hud.style(PAPER,22,Color("cfac71")))
 result.set_anchors_and_offsets_preset(PRESET_CENTER)
 result.offset_left=-271;result.offset_right=271;result.offset_top=-191;result.offset_bottom=191
 var column:=VBoxContainer.new();column.add_theme_constant_override("separation",9);result.add_child(column)
 result_title=_center(column,"",30)
 picture=_image(column,null,Vector2(275,146))
 picture.size_flags_horizontal=SIZE_SHRINK_CENTER
 result_fish=_center(column,"",29)
 result_text=_center(column,"",17)
 decisions=HBoxContainer.new();decisions.alignment=BoxContainer.ALIGNMENT_CENTER
 column.add_child(decisions)
 hud.button(decisions,"留入仓库",func():fishing.decide(true),"warehouse",Vector2(169,47)).name="KeepFish"
 hud.button(decisions,"放回水中",func():fishing.decide(false),"water",Vector2(169,47)).name="ReleaseFish"
 done_buttons=HBoxContainer.new();done_buttons.alignment=BoxContainer.ALIGNMENT_CENTER
 column.add_child(done_buttons)
 hud.button(done_buttons,"再抛一竿",fishing.recast,"fish",Vector2(145,45)).name="FishAgain"
 hud.button(done_buttons,"鱼类图鉴",func():fishing.stop();open_book(),"",Vector2(135,45))
 hud.button(done_buttons,"收竿",func():fishing.stop(),"",Vector2(120,45)).name="FishingDone"
 result.hide()
 book=hud.panel(hud.root,Vector2(1000,594))
 book.name="CreekFishBook"
 book.set_anchors_and_offsets_preset(PRESET_CENTER)
 book.offset_left=-500;book.offset_right=500;book.offset_top=-297;book.offset_bottom=297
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
  _selection_style(button)
  button.button_pressed=id==water_filter
 var book_scroll:=ScrollContainer.new()
 book_scroll.custom_minimum_size=Vector2(0,358)
 book_scroll.size_flags_vertical=SIZE_EXPAND_FILL
 book_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 page.add_child(book_scroll)
 rows=GridContainer.new()
 rows.columns=2
 rows.add_theme_constant_override("h_separation",10)
 rows.add_theme_constant_override("v_separation",8)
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

func _build_tackle() -> void:
 tackle=hud.panel(self,Vector2(423,0))
 tackle.name="FishingTackle"
 tackle.add_theme_stylebox_override("panel",hud.style(PAPER,20,Color("9da989")))
 tackle.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
 tackle.offset_left=-437;tackle.offset_right=-14;tackle.offset_top=-275
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",8)
 tackle.add_child(body)
 var title_row:=HBoxContainer.new()
 body.add_child(title_row)
 tackle_title=hud.text(title_row,"",26,INK)
 tackle_title.size_flags_horizontal=SIZE_EXPAND_FILL
 hud.button(title_row,"",func():fishing.stop(),"close",Vector2(36,36))
 hud.text(body,"抛竿落点",18,INK)
 point_buttons=HBoxContainer.new()
 body.add_child(point_buttons)
 fishing_forecast=hud.text(body,"",16,INK.lightened(.19))
 fishing_forecast.custom_minimum_size=Vector2(0,46)
 fishing_forecast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 hud.text(body,"钓法",18,INK)
 method_buttons=HBoxContainer.new()
 body.add_child(method_buttons)
 var group:=ButtonGroup.new()
 for key in Gear.METHODS:
  var id: String=key
  var button: Button=hud.button(method_buttons,Gear.METHODS[id]["name"],func():fishing.select_method(id),"",Vector2(0,42))
  button.name=id;button.size_flags_horizontal=SIZE_EXPAND_FILL
  button.toggle_mode=true;button.button_group=group
  _selection_style(button)
 method_help=hud.text(body,"",16,INK.lightened(.19))
 method_help.custom_minimum_size=Vector2(0,42)
 method_help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 rod_select=_tackle_picker(body,"鱼竿")
 rod_select.item_selected.connect(func(index: int):
  var key: String=rod_select.get_item_metadata(index)
  Gear.equip_rod(key)
  update_tackle())
 bait_select=_tackle_picker(body,"鱼饵")
 bait_select.item_selected.connect(func(index: int):
  fishing.bait_choice=bait_select.get_item_metadata(index)
  update_tackle())
 power_label=hud.text(body,"",16,INK)
 power_track=ColorRect.new()
 power_track.color=Color("e6dfc8")
 power_track.custom_minimum_size.y=13.
 power_track.mouse_filter=MOUSE_FILTER_IGNORE
 body.add_child(power_track)
 power_region=ColorRect.new()
 power_region.color=MOSS
 power_region.mouse_filter=MOUSE_FILTER_IGNORE
 power_track.add_child(power_region)
 power_mark=ColorRect.new()
 power_mark.color=Color("745334")
 power_mark.mouse_filter=MOUSE_FILTER_IGNORE
 power_track.add_child(power_mark)
 cast_button=hud.button(body,"长按 E 或左键蓄力",func():pass,"fish",Vector2(0,45))
 cast_button.name="ConfirmCast"
 cast_button.button_down.connect(fishing.begin_charge)
 cast_button.button_up.connect(fishing.release_cast)
 cast_button.add_theme_font_size_override("font_size",21)
 cast_button.add_theme_stylebox_override("normal",hud.style(Color("dbe9ca"),14,Color("abbf91")))
 tackle.hide()

func update_cast_strength() -> void:
 if not tackle.visible:return
 var ideal: float=fishing.target_power()
 var span: float=fishing.power_tolerance()
 var width:=power_track.size.x
 var margin:=clampf(ideal-span,0.,1.)
 var high:=clampf(ideal+span,0.,1.)
 power_region.position.x=margin*width
 power_region.size=Vector2((high-margin)*width,power_track.size.y)
 power_mark.position.x=clampf(fishing.cast_power*width-1.5,0.,maxf(0.,width-3.))
 power_mark.size=Vector2(3.,power_track.size.y)
 power_label.text="力度 %d%% · 目标 %d%%   %s"%[roundi(fishing.cast_power*100.),roundi(ideal*100.),"松手抛竿" if fishing.casting else "绿区对应落点"]

func _tackle_picker(parent: Node,caption: String) -> OptionButton:
 var row:=HBoxContainer.new()
 parent.add_child(row)
 var label: Label=hud.text(row,caption,17,INK)
 label.custom_minimum_size.x=55
 label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 var selector:=OptionButton.new()
 selector.name="RodChoice" if caption=="鱼竿" else "BaitChoice"
 selector.custom_minimum_size.y=38
 selector.size_flags_horizontal=SIZE_EXPAND_FILL
 selector.fit_to_longest_item=false
 row.add_child(selector)
 return selector

func update_tackle(message: String="") -> void:
 var water: String=fishing.spot["kind"]
 tackle_title.text=Catalog.WATERS[water]+" · 抛竿准备"
 for child in point_buttons.get_children():
  point_buttons.remove_child(child)
  child.queue_free()
 var group:=ButtonGroup.new()
 for target in fishing.cast_points:
  var point: Dictionary=target
  var zone: String=point["zone"]
  var label: String="船侧" if water=="lake" and zone=="shore" else Catalog.ZONES[zone]
  var stock:=Creel.available(point)
  var within: bool=fishing.can_reach(point)
  if point.id==fishing.school_id:label+=" · 鱼群"
  var caption:=label+"\n"+("余 %d 尾"%stock if within else "超出竿距")
  var button: Button=hud.button(point_buttons,caption,func():fishing.select_point(point),"",Vector2(0,59))
  button.name="Cast_"+zone
  button.size_flags_horizontal=SIZE_EXPAND_FILL
  button.toggle_mode=true;button.button_group=group
  button.set_pressed_no_signal(point==fishing.spot)
  _selection_style(button)
 update_forecast(message)
 _update_rig()

func update_forecast(message: String="") -> void:
 var table: Dictionary=fishing.forecast()
 var order:=table.keys()
 order.sort_custom(func(a,b):return table[a]>table[b])
 var names:=PackedStringArray()
 for key in order.slice(0,3):names.append(Catalog.SPECIES[key]["name"])
 var remaining:=Creel.available(fishing.spot)
 var within: bool=fishing.can_reach(fishing.spot)
 fishing_forecast.text="容易上钩 · "+"、".join(names)
 if fishing.spot.id==fishing.school_id:fishing_forecast.text+="\n瞄准水纹 · 咬钩更快，匹配钓法更易遇到好鱼"
 if remaining==0:fishing_forecast.text="今天已钓空，换个落点或等明天。"
 elif not within:fishing_forecast.text="需要更长的鱼竿，或换到更近的位置。"
 if message!="":fishing_forecast.text=message
 cast_button.disabled=remaining<1 or not within

func _update_rig() -> void:
 for button in method_buttons.get_children():button.set_pressed_no_signal(String(button.name)==fishing.method)
 method_help.text=Gear.METHODS[fishing.method]["detail"]
 var gear:=Gear.data()
 rod_select.clear()
 for key in Gear.RODS:
  if not gear["rods"].get(key,false):continue
  var spec: Dictionary=Gear.RODS[key]
  var index:=rod_select.item_count
  rod_select.add_item("%s · %.1f m"%[spec["name"],spec["reach"]])
  rod_select.set_item_metadata(index,key)
  if gear["rod"]==key:rod_select.select(index)
 bait_select.clear()
 for key in Gear.BAITS:
  if key!="none" and (int(gear["bait"].get(key,0))<1 or not Gear.compatible(key,fishing.method)):continue
  var index:=bait_select.item_count
  bait_select.add_item(Gear.bait_label(key))
  bait_select.set_item_metadata(index,key)
  if fishing.bait_choice==key:bait_select.select(index)
 update_cast_strength()
 _water_day=Farm.day
 _water_period=str(Farm.is_night())+Farm.weather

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
 var records:=Creel.records()
 var found:=0
 for key in Catalog.SPECIES:
  var spec: Dictionary=Catalog.SPECIES[key]
  var entry:=Creel.record_for(key)
  var caught:=int(entry.get("count",0))>0
  if caught:found+=1
  if water_filter!="all" and water_filter not in spec["waters"]:continue
  var band: PanelContainer=hud.panel(rows,Vector2(0,118))
  band.size_flags_horizontal=SIZE_EXPAND_FILL
  band.add_theme_stylebox_override("panel",hud.style(Color("f7f4e5"),14,Color("d8ddc5")))
  var line:=HBoxContainer.new();line.add_theme_constant_override("separation",8);band.add_child(line)
  var art:=_image(line,Catalog.art(key),Vector2(115,73))
  if not caught:art.modulate=Color(.33,.42,.36,.53)
  var information:=VBoxContainer.new();information.size_flags_horizontal=SIZE_EXPAND_FILL;line.add_child(information)
  var lake_only: bool=spec["waters"]==["lake"]
  var heading: String=spec["name"] if caught else "待收录"
  if lake_only:heading+=" · 湖泊限定"
  hud.text(information,heading,20,INK)
  var habitat: Label=hud.text(information,Catalog.habitat(key),15,INK.lightened(.23))
  habitat.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  var names:=PackedStringArray()
  for bait in spec["baits"].slice(0,2):names.append(Gear.BAITS[bait]["name"])
  var advice: Label=hud.text(information,Gear.METHODS[spec["method"]]["name"]+" · "+" / ".join(names),15,INK.lightened(.23))
  advice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  if caught:
   var best: float=entry.get("best",0.)
   var weight: float=entry.get("mass",Catalog.mass(key,best))
   var best_label: Label=hud.text(information,"%d 尾 · 放流 %d · 最长 %.1f cm · %s"%[entry["count"],entry.get("released",0),best,_weight(weight)],15,INK)
   best_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var combined:=0
 for key in records:
  if Catalog.SPECIES.has(key):combined+=int(Creel.record_for(key).get("count",0))
 book_summary.text="已收录 %d / %d 种　累计钓获 %d 尾　湖泊鱼种可乘船寻找"%[found,Catalog.SPECIES.size(),combined]

var _goal_tick: float = 0.0

func update_goal(delta: float=0.0) -> void:
 _goal_tick-=delta
 if _goal_tick>0.0:return
 _goal_tick=.25
 if fishing.stage==Type.Stage.PREP and (_water_day!=Farm.day or _water_period!=str(Farm.is_night())+Farm.weather):
  update_tackle()
 var records: Variant=Farm.progress_data.get("fish_records",{})
 var has_catch: bool=records is Dictionary and not records.is_empty()
 goal.visible=fishing.farmer.active and not has_catch and fishing.stage==Type.Stage.IDLE and not hud.modal_open() and not fishing.farmer.resource_work.active()

func show_session() -> void:
 goal.hide();banner.hide();result.hide()
 _field_hud.clear()
 for control in [hud.care_dock,hud.side_tools,hud.control_hint,hud.tutorial,hud.management_toggle,hud.view_toggle,hud.view_strip]:
  _field_hud[control]=control.visible
  control.hide()
 queue_redraw()

func hide_session() -> void:
 banner.hide();result.hide();tackle.hide()
 for control in _field_hud:control.visible=_field_hud[control]
 _field_hud.clear()
 queue_redraw()

func show_stage(stage: int) -> void:
 tackle.visible=stage==Type.Stage.PREP
 banner.visible=stage!=Type.Stage.PREP and stage!=Type.Stage.RESULT
 match stage:
  Type.Stage.CAST:
   var at: String=Catalog.WATERS[fishing.spot["kind"]]
   _copy(at+"抛竿",Gear.METHODS[fishing.method]["name"]+" · "+Gear.BAITS[fishing._bait]["name"])
  Type.Stage.WAIT:
   match fishing.method:
    "bottom":_copy("看住竿尖","饵会沉下去 · 竿尖下弯时准备提竿")
    "lure":_copy("让亮片游起来","Q 挑动拟饵 · 注意咬钩提示")
    _:_copy("看住水面的浮漂","已拨过浮漂 · 等待鱼咬钩" if fishing.bait_nudged else "Q 轻拨浮漂 · 出现感叹号时提竿")
   if fishing.school_hit:title.text="命中鱼群 · "+title.text
  Type.Stage.BITE:_copy("鱼咬钩了！","现在按左键提竿")
  Type.Stage.FIGHT:_copy("稳住鱼线","左键加力 · 松手减力 · R 放线")
  Type.Stage.LAND:_copy("拉上来了！","收紧鱼线，接住渔获")
 queue_redraw()

func _copy(heading: String,body: String) -> void:
 title.text=heading;hint.text=body

func show_result(catch_data: Dictionary) -> void:
 banner.hide()
 result_title.text="发现新鱼种" if catch_data["first"] else ("刷新体长纪录" if catch_data["best"] else "今天的渔获")
 result_title.add_theme_color_override("font_color",GOLD.darkened(.32) if catch_data["first"] else INK)
 result_fish.text=Catalog.SPECIES[catch_data["species"]]["name"]
 picture.texture=Catalog.art(catch_data["species"])
 result_text.text="%.1f cm · %s · %s · 估售价 %d 金币"%[catch_data["length"],_weight(catch_data["mass"]),"★".repeat(catch_data["stars"]),Farm.lots.unit_value("fish",catch_data)]
 result_text.text+="\n"+Creel.survey_hint(catch_data.species)
 decisions.show()
 done_buttons.hide()
 result.show()
 preload("res://scripts/ui_motion.gd").reveal(result)
 queue_redraw()

func show_disposition(kept: bool,xp: int) -> void:
 result_title.text="渔获已入仓" if kept else "已放回水中"
 result_text.text="%s · 钓鱼经验 +%d"%["落点还剩 %d 尾"%Creel.available(fishing.spot) if kept else "已记入图鉴，鱼群余量保留",xp]
 if not kept:
  var report: String=fishing.catch_data.get("survey_reward","")
  result_text.text+="\n"+(report if report!="" else "今日护溪 · 已放流 %d / 2 种"%Creel.releases_today().size())
 decisions.hide()
 done_buttons.show()

func result_error() -> void:
 result_text.text="存档写入失败，请重新选择。"

func _weight(kg: float) -> String:
 return "%d g"%roundi(kg*1000.) if kg<1. else "%.2f kg"%kg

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
 draw_set_transform(Vector2(size.x-(358.+23.)*fight_scale,size.y*.5-264.*fight_scale)+kick,0.,Vector2.ONE*fight_scale)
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
 var distance: float=fishing.bobber.position.distance_to(fishing.farmer.position)
 var difficulty: String="%s · %.1f 米"%[fishing._profile["name"],distance]
 draw_string(FONT,origin+Vector2(99,151),"鱼势 · "+difficulty,HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
 draw_string(FONT,origin+Vector2(99,186),"R 放线" if fishing._release_cd<=0. else "放线恢复中",HORIZONTAL_ALIGNMENT_LEFT,-1,20,INK)
 draw_string(FONT,origin+Vector2(99,218),"磨损  %d%%"%roundi(fishing.line_wear*100.),HORIZONTAL_ALIGNMENT_LEFT,-1,18,tint)
 _meter(Rect2(origin+Vector2(99,227),Vector2(222,9)),fishing.line_wear,Color("c57853"))
 draw_string(FONT,origin+Vector2(99,259),"鱼的体力  %d%%"%roundi(fishing.fish_energy*100.),HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
 _meter(Rect2(origin+Vector2(99,268),Vector2(222,9)),fishing.fish_energy,Color("7fa7a1"))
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
 shop_status=hud.text(page,"",19,INK.lightened(.16))
 var tabs:=HBoxContainer.new()
 page.add_child(tabs)
 var group:=ButtonGroup.new()
 for index in 2:
  var tab:=index
  var button: Button=hud.button(tabs,["鱼竿","鱼饵与拟饵"][tab],func():_merchant_tab=tab;_refresh_merchant(true),"",Vector2(162,42))
  button.toggle_mode=true;button.button_group=group
  button.set_pressed_no_signal(tab==_merchant_tab)
  _selection_style(button)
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

func _refresh_merchant(reset_scroll: bool=false) -> void:
 for child in shop_rows.get_children():
  shop_rows.remove_child(child)
  child.queue_free()
 var data:=Gear.data()
 var rank:=Gear.level()
 var experience: String="%d / %d"%[data["xp"],Gear.LEVELS[rank]] if rank<Gear.LEVELS.size() else "%d · 满级"%data["xp"]
 shop_status.text="钓鱼 Lv.%d · 经验 %s    /    %d 金币"%[rank,experience,Farm.coins]
 if reset_scroll:shop_rows.get_parent().scroll_vertical=0
 if _merchant_tab==1:
  _bait_shelf(data)
  return
 for key in Gear.RODS:
  var id: String=key
  var spec: Dictionary=Gear.RODS[id]
  var row:=_shop_row(spec["name"],"Lv.%d · 竿距 %.1f m · %s"%[spec["level"],spec["reach"],spec["detail"]])
  var owned: bool=data["rods"].get(id,false)
  var equipped: bool=data["rod"]==id
  var button: Button=hud.button(row,"使用中" if equipped else ("装备" if owned else "%d 金币"%spec["cost"]),func():Gear.equip_rod(id);_refresh_merchant(),"",Vector2(156,40))
  button.name="BuyRod_"+id
  button.disabled=equipped or (not owned and (Gear.level()<spec["level"] or Farm.coins<spec["cost"]))

func _bait_shelf(data: Dictionary) -> void:
 for key in Gear.BAITS:
  var id: String=key
  var spec: Dictionary=Gear.BAITS[id]
  var count: int=data["bait"].get(id,0)
  var methods:=PackedStringArray()
  for key_method in spec.get("methods",[]):methods.append(Gear.METHODS[key_method]["name"])
  var uses:=("不限钓法" if methods.is_empty() else " / ".join(methods))
  var heading: String=Gear.bait_label(id) if count>0 or id=="none" else spec["name"]+" · 缺货"
  var row:=_shop_row(heading,uses+" · "+spec["effect"])
  if spec.has("cost"):
   var reusable:=bool(spec.get("reusable",false))
   var label:=("已拥有" if count>0 else "买入 · %d"%spec["cost"]) if reusable else "买 3 份 · %d"%spec["cost"]
   var buy: Button=hud.button(row,label,func():Gear.buy_bait(id);_refresh_merchant(),"coin",Vector2(154,40))
   buy.name="BuyBait_"+id
   buy.disabled=Farm.coins<spec["cost"] or (reusable and count>0)
  var select: Button=hud.button(row,"已装备" if data["selected"]==id else "装备",func():Gear.select_bait(id);_refresh_merchant(),"",Vector2(106,40))
  select.disabled=data["selected"]==id or (count<1 and id!="none")

func _shop_row(heading: String,description: String) -> HBoxContainer:
 var card: PanelContainer=hud.panel(shop_rows,Vector2(0,70))
 card.add_theme_stylebox_override("panel",hud.style(Color("f7f4e5"),14,Color("d8ddc5")))
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",10)
 card.add_child(row)
 var copy:=VBoxContainer.new();copy.size_flags_horizontal=SIZE_EXPAND_FILL;row.add_child(copy)
 hud.text(copy,heading,20,INK)
 var detail: Label=hud.text(copy,description,16,INK.lightened(.24))
 detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 return row

func _selection_style(button: Button) -> void:
 button.add_theme_stylebox_override("pressed",hud.style(Color("dae7c9"),13,Color("a8bb93")))
 button.add_theme_color_override("font_hover_pressed_color",INK)
 button.add_theme_color_override("font_pressed_color",INK)

func _panel(rect: Rect2,color: Color,radius: float) -> void:
 var key:=Vector2i(color.to_rgba32(),roundi(radius))
 if not _paints.has(key):
  var box:=StyleBoxFlat.new()
  box.bg_color=color;box.set_corner_radius_all(roundi(radius))
  _paints[key]=box
 draw_style_box(_paints[key],rect)
