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
const DEEP=Color("245950")
const SEA=Color("2c7870")
const RUST=Color("a44427")
const CELADON=Color("dcebd9")
const FIGHT_CARD_SIZE:=Vector2(332.,370.)

var fishing: Node3D
var hud: CanvasLayer
var banner: PanelContainer
var goal: PanelContainer
var title: Label
var hint: Label
var cue: Control
var result_origin: Label
var result_stats: Label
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
var lens_status: Label
var _view_was_disabled:=false
var _view_tooltip:=""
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
var _hud_was_visible:=true
var _keyboard_charge: Key=KEY_NONE

func setup(host: Node3D) -> void:
 fishing=host;hud=host.game.hud
 name="CreekFishingUI";mouse_filter=MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 get_window().focus_exited.connect(_cancel_input)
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
 banner=hud.panel(self,Vector2(442,96))
 banner.name="FishingCue"
 banner.add_theme_stylebox_override("panel",hud.style(PAPER,23,Color("a7b693")))
 banner.mouse_filter=MOUSE_FILTER_IGNORE
 banner.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
 banner.offset_left=-221;banner.offset_right=221
 banner.offset_top=-134;banner.offset_bottom=-38
 var row:=HBoxContainer.new()
 row.mouse_filter=MOUSE_FILTER_IGNORE
 row.add_theme_constant_override("separation",15)
 banner.add_child(row)
 cue=Control.new()
 cue.name="FloatSignal"
 cue.custom_minimum_size=Vector2(66,66)
 cue.mouse_filter=MOUSE_FILTER_IGNORE
 cue.draw.connect(_draw_cue)
 row.add_child(cue)
 var copy:=VBoxContainer.new()
 copy.mouse_filter=MOUSE_FILTER_IGNORE
 copy.size_flags_horizontal=SIZE_EXPAND_FILL
 copy.alignment=BoxContainer.ALIGNMENT_CENTER
 row.add_child(copy)
 title=hud.text(copy,"",25,DEEP)
 hint=hud.text(copy,"",18,INK)
 banner.hide()
 _build_tackle()
 result=hud.panel(self,Vector2(542,442))
 result.name="FishingSettlement"
 result.add_theme_stylebox_override("panel",hud.style(PAPER,22,Color("cfac71")))
 result.set_anchors_and_offsets_preset(PRESET_CENTER)
 result.offset_left=-271;result.offset_right=271;result.offset_top=-221;result.offset_bottom=221
 var column:=VBoxContainer.new();column.add_theme_constant_override("separation",9);result.add_child(column)
 result_title=_center(column,"",28)
 result_origin=_center(column,"",17)
 result_origin.add_theme_color_override("font_color",SEA)
 var mat: PanelContainer=hud.panel(column)
 var wash: StyleBoxFlat=hud.style(Color("e3efe1"),16,Color("c6ddcd"))
 wash.content_margin_top=5;wash.content_margin_bottom=5;wash.shadow_size=0
 mat.add_theme_stylebox_override("panel",wash)
 picture=_image(mat,null,Vector2(275,126))
 picture.size_flags_horizontal=SIZE_SHRINK_CENTER
 result_fish=_center(column,"",29)
 result_stats=_center(column,"",19)
 result_stats.add_theme_color_override("font_color",DEEP)
 result_text=_center(column,"",17)
 decisions=HBoxContainer.new();decisions.alignment=BoxContainer.ALIGNMENT_CENTER
 column.add_child(decisions)
 _keyboard_button(decisions,"留入仓库",func():fishing.decide(true),"warehouse",Vector2(169,47)).name="KeepFish"
 _keyboard_button(decisions,"放回水中",func():fishing.decide(false),"water",Vector2(169,47)).name="ReleaseFish"
 done_buttons=HBoxContainer.new();done_buttons.alignment=BoxContainer.ALIGNMENT_CENTER
 column.add_child(done_buttons)
 _keyboard_button(done_buttons,"再抛一竿",fishing.recast,"fish",Vector2(145,45)).name="FishAgain"
 _keyboard_button(done_buttons,"鱼类图鉴",func():fishing.stop();open_book(),"",Vector2(135,45)).name="FishingBookAfterCatch"
 _keyboard_button(done_buttons,"收竿",func():fishing.stop(),"",Vector2(120,45)).name="FishingDone"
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

func _keyboard_button(parent: Node,label: String,action: Callable,icon: String,minimum: Vector2) -> Button:
 var button: Button=hud.button(parent,label,action,icon,minimum)
 _add_keyboard_focus(button)
 return button

func _add_keyboard_focus(button: BaseButton) -> void:
 button.focus_mode=Control.FOCUS_ALL
 var outline:=StyleBoxFlat.new()
 outline.bg_color=Color.TRANSPARENT
 outline.border_color=DEEP
 outline.set_border_width_all(2)
 outline.set_corner_radius_all(9)
 button.add_theme_stylebox_override("focus",outline)

func _active_input_panel() -> PanelContainer:
 if fishing.stage==Type.Stage.PREP and tackle.is_visible_in_tree():return tackle
 if fishing.stage==Type.Stage.RESULT and result.is_visible_in_tree():return result
 return null

func picker_open() -> bool:
 return fishing.stage==Type.Stage.PREP and (rod_select.get_popup().visible or bait_select.get_popup().visible)

func has_focused_action() -> bool:
 var panel:=_active_input_panel()
 var focused:=get_viewport().gui_get_focus_owner() as BaseButton
 return panel!=null and focused!=null and panel.is_ancestor_of(focused) and focused.is_visible_in_tree() and not focused.disabled

func move_keyboard_focus(event: InputEventKey) -> bool:
 if event.keycode!=KEY_TAB or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:return false
 var panel:=_active_input_panel()
 if panel==null:return false
 if not event.pressed or event.echo:return true
 var choices: Array[BaseButton]=[]
 for child in panel.find_children("*","BaseButton",true,false):
  var button:=child as BaseButton
  if button.is_visible_in_tree() and not button.disabled and button.focus_mode==Control.FOCUS_ALL:
   choices.append(button)
 if choices.is_empty():return true
 var focused:=get_viewport().gui_get_focus_owner() as BaseButton
 # BaseButton emits button_up on focus loss too: Tab must not release a cast.
 if focused==cast_button and _keyboard_charge==KEY_NONE and fishing.casting:_cancel_input()
 var index:=choices.find(focused)
 if index<0:index=choices.size()-1 if event.shift_pressed else 0
 else:index=posmod(index+(-1 if event.shift_pressed else 1),choices.size())
 choices[index].grab_focus()
 return true

func handle_charge_key(event: InputEventKey) -> bool:
 if _keyboard_charge!=KEY_NONE and event.keycode==_keyboard_charge:
  if not event.pressed:
   _keyboard_charge=KEY_NONE
   fishing.release_cast()
  return true
 if fishing.stage!=Type.Stage.PREP or event.keycode not in [KEY_E,KEY_ENTER,KEY_KP_ENTER]:return false
 if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:return false
 if event.keycode!=KEY_E and has_focused_action():return false
 if event.pressed and not event.echo and not fishing.casting:
  fishing.begin_charge()
  if fishing.casting:_keyboard_charge=event.keycode
 return true

func _cancel_input() -> void:
 _keyboard_charge=KEY_NONE
 fishing.holding=false
 if fishing.stage==Type.Stage.PREP and fishing.casting:
  fishing.casting=false
  fishing.cast_power=0.
  update_cast_strength()

func _build_tackle() -> void:
 tackle=hud.panel(self,Vector2(423,0))
 tackle.name="FishingTackle"
 tackle.add_theme_stylebox_override("panel",hud.style(PAPER,20,Color("9da989")))
 tackle.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
 tackle.offset_left=-437;tackle.offset_right=-14;tackle.offset_top=-250
 var body:=VBoxContainer.new()
 body.add_theme_constant_override("separation",7)
 tackle.add_child(body)
 var title_row:=HBoxContainer.new()
 body.add_child(title_row)
 tackle_title=hud.text(title_row,"",26,INK)
 tackle_title.size_flags_horizontal=SIZE_EXPAND_FILL
 lens_status=hud.text(title_row,"",16,INK.lightened(.19))
 lens_status.name="AnglerLensStatus"
 lens_status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 lens_status.tooltip_text="沿用当前视角 · 收竿后可在农场视角按钮切换"
 var close:=_keyboard_button(title_row,"",func():fishing.stop(),"close",Vector2(36,36))
 close.name="CloseFishingTackle"
 close.accessibility_name="收竿"
 close.tooltip_text="收竿 · Esc"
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
  var button:=_keyboard_button(method_buttons,Gear.METHODS[id]["name"],func():fishing.select_method(id),"",Vector2(0,42))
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
 power_track.custom_minimum_size.y=17.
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
 cast_button=_keyboard_button(body,"按住蓄力 · 松开抛竿",func():pass,"fish",Vector2(0,45))
 cast_button.name="ConfirmCast"
 cast_button.tooltip_text="按住 E、左键或聚焦后按住回车，松开抛竿"
 power_track.resized.connect(update_cast_strength)
 cast_button.button_down.connect(func():
  if _keyboard_charge==KEY_NONE:fishing.begin_charge())
 cast_button.button_up.connect(func():
  if _keyboard_charge==KEY_NONE:fishing.release_cast())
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
 var aimed: bool=absf(ideal-fishing.cast_power)<=span
 var action:="对准绿带松手"
 if fishing.casting:
  action="现在松手" if aimed else ("继续蓄力" if fishing.cast_power<ideal else "已越过目标")
 power_mark.color=DEEP if aimed else Color("874125")
 power_region.color=Color("a5c986") if aimed else MOSS
 power_label.text="力度 %d%% · 目标 %d%%　%s"%[roundi(fishing.cast_power*100.),roundi(ideal*100.),action]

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
 selector.accessibility_name=caption
 _add_keyboard_focus(selector)
 selector.get_popup().about_to_popup.connect(_cancel_input)
 row.add_child(selector)
 return selector

func update_tackle(message: String="") -> void:
 tackle_title.text=_water_name()
 var focused:=get_viewport().gui_get_focus_owner()
 var focused_zone:=str(focused.name) if focused!=null and focused.get_parent()==point_buttons else ""
 for child in point_buttons.get_children():
  point_buttons.remove_child(child)
  child.queue_free()
 var group:=ButtonGroup.new()
 for target in fishing.cast_points:
  var point: Dictionary=target
  var zone: String=point["zone"]
  var label:=_zone_name(zone)
  var stock:=Creel.available(point)
  var within: bool=fishing.can_reach(point)
  if point.id==fishing.school_id:label+=" · 鱼群"
  var caption:=label+"\n"+("余 %d 尾"%stock if within else "超出竿距")
  var button:=_keyboard_button(point_buttons,caption,func():fishing.select_point(point),"",Vector2(0,59))
  button.name="Cast_"+zone
  button.size_flags_horizontal=SIZE_EXPAND_FILL
  button.toggle_mode=true;button.button_group=group
  button.set_pressed_no_signal(point==fishing.spot)
  _selection_style(button)
  if button.name==focused_zone:button.grab_focus()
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
 if fishing.stage==Type.Stage.PREP and not picker_open() and (_water_day!=Farm.day or _water_period!=str(Farm.is_night())+Farm.weather):
  update_tackle()
 var records: Variant=Farm.progress_data.get("fish_records",{})
 var has_catch: bool=records is Dictionary and not records.is_empty()
 goal.visible=fishing.farmer.active and fishing.game.world.lake_harbor.field==null and not has_catch and fishing.stage==Type.Stage.IDLE and not hud.modal_open() and not fishing.farmer.resource_work.active()

func show_session() -> void:
 _hud_was_visible=hud.root.visible
 _keyboard_charge=KEY_NONE
 hud.root.show()
 if fishing.farmer.prompt:fishing.farmer.prompt.hide()
 goal.hide();banner.hide();result.hide()
 lens_status.text="第一人称" if fishing.first_person else "第三人称"
 _view_was_disabled=hud.field_toggle.disabled
 _view_tooltip=hud.field_toggle.tooltip_text
 hud.field_toggle.disabled=true
 hud.field_toggle.tooltip_text="收竿后可切换视角"
 _field_hud.clear()
 for control in [hud.care_dock,hud.side_tools,hud.control_hint,hud.tutorial,hud.management_toggle,hud.view_toggle,hud.view_strip]:
  _field_hud[control]=control.visible
  control.hide()
 queue_redraw()

func hide_session() -> void:
 hud.field_toggle.disabled=_view_was_disabled
 hud.field_toggle.tooltip_text=_view_tooltip
 _keyboard_charge=KEY_NONE
 banner.hide();result.hide();tackle.hide()
 for control in _field_hud:control.visible=_field_hud[control]
 _field_hud.clear()
 hud.root.visible=_hud_was_visible
 queue_redraw()

func _water_name() -> String:
 return "湖上船钓" if fishing.spot.kind=="lake" else Catalog.WATERS[fishing.spot.kind]

func _zone_name(zone: String) -> String:
 return "船侧" if fishing.spot.kind=="lake" and zone=="shore" else Catalog.ZONES[zone]

func show_stage(stage: int) -> void:
 tackle.visible=stage==Type.Stage.PREP
 banner.visible=stage in [Type.Stage.CAST,Type.Stage.WAIT,Type.Stage.BITE,Type.Stage.LAND]
 match stage:
  Type.Stage.CAST:
   _copy("抛投中 · "+_zone_name(fishing.spot.zone),Gear.METHODS[fishing.method].name+" · "+Gear.BAITS[fishing._bait].name)
  Type.Stage.WAIT,Type.Stage.BITE:update_signal()
  Type.Stage.LAND:_copy("收竿，接住了！","接下来可选择留鱼或放流")
 cue.queue_redraw()
 queue_redraw()

func update_signal() -> void:
 cue.queue_redraw()
 if fishing.stage==Type.Stage.BITE:
  _copy("咬钩了！左键提竿","还剩 %.1f 秒 · 按住会继续加力"%(ceilf(fishing.hook_left()*10.)*.1))
  return
 var school: String="命中鱼群 · " if fishing.school_hit else ""
 match fishing.method:
  "bottom":_copy(school+"留意竿尖","见提竿提示按左键")
  "lure":
   var rest: float=fishing._jig_ready-fishing.elapsed
   var note: String="Q 挑动" if rest<=0. else ("%.1f 秒后可按 Q"%(ceilf(rest*10.)*.1))
   _copy(school+"留意拟饵",note+" · 见提竿提示按左键")
  _:
   var see: String=" · V 还原局部放大" if fishing.framing.observing_float else " · V 看漂（局部放大）"
   var twitch: String="已轻拨" if fishing.bait_nudged else "Q 轻拨"
   _copy(school+"留意浮漂",twitch+(see if fishing.first_person else "")+" · 见提竿提示按左键")

# The HUD icon describes the current tackle, not an extra fish or wave.
func _draw_cue() -> void:
 var c:=cue.size*.5
 var bite: bool=fishing.stage==Type.Stage.BITE
 cue.draw_circle(c,29.,Color("fae1ac") if bite else CELADON,true,-1.,true)
 if bite:
  var ratio: float=clampf(fishing.hook_left()/fishing._hook_seconds,0.,1.)
  cue.draw_arc(c,29.,-PI*.5,TAU*ratio-PI*.5,60,RUST,3.,true)
 if fishing.stage==Type.Stage.LAND:
  cue.draw_polyline(PackedVector2Array([c+Vector2(-11.,2.),c+Vector2(-3.,10.),c+Vector2(13.,-7.)]),DEEP,3.,true)
  return
 match fishing.method:
  "bottom":
   cue.draw_polyline(PackedVector2Array([c+Vector2(-13.,13.),c+Vector2(-6.,1.),c+Vector2(3.,-7.),c+Vector2(13.,-9.)]),DEEP,3.,true)
   cue.draw_line(c+Vector2(13.,-9.),c+Vector2(13.,9.),SEA,1.5,true)
   cue.draw_circle(c+Vector2(13.,10.),3.,DEEP,true,-1.,true)
  "lure":
   var lozenge:=PackedVector2Array([c+Vector2(-10.,8.),c+Vector2(-1.,-10.),c+Vector2(11.,-8.),c+Vector2(9.,4.),c+Vector2(-10.,8.)])
   cue.draw_colored_polygon(lozenge.slice(0,4),GOLD)
   cue.draw_polyline(lozenge,DEEP,2.,true)
   cue.draw_arc(c+Vector2(11.,7.),5.,0.,PI,12,DEEP,2.,true)
  _:
   var p:=c+Vector2(0.,1. if bite else -3.)
   cue.draw_line(p-Vector2(0.,15.),p+Vector2(0.,15.),DEEP,2.5,true)
   cue.draw_circle(p-Vector2(0.,15.),2.5,RUST,true,-1.,true)
   cue.draw_circle(p,9.,DEEP,true,-1.,true)
   cue.draw_circle(p,7.,PAPER,true,-1.,true)
   cue.draw_arc(p,3.5,PI,TAU,18,Color("dc7649"),7.,true)
   cue.draw_line(p+Vector2(-13.,9.),p+Vector2(13.,9.),SEA,2.,true)

func _copy(heading: String,body: String) -> void:
 if hint.text!=body:hint.text=body
 if title.text==heading:return
 title.text=heading
 title.add_theme_color_override("font_color",RUST if fishing.stage==Type.Stage.BITE else DEEP)

func show_result(catch_data: Dictionary) -> void:
 banner.hide()
 result_title.text="发现新鱼种" if catch_data["first"] else ("刷新体长纪录" if catch_data["best"] else "今天的渔获")
 result_title.add_theme_color_override("font_color",GOLD.darkened(.32) if catch_data["first"] else INK)
 result_fish.text=Catalog.SPECIES[catch_data["species"]]["name"]
 picture.texture=Catalog.art(catch_data["species"])
 result_origin.text="%s · %s   /   %s · %s"%[_water_name(),_zone_name(fishing.spot.zone),Gear.METHODS[fishing.method].name,Gear.BAITS[fishing._bait].name]
 result_stats.text="%.1f cm · %s · %s · 估售价 %d 金币"%[catch_data["length"],_weight(catch_data["mass"]),"★".repeat(catch_data["stars"]),Farm.lots.unit_value("fish",catch_data)]
 result_text.text=Creel.survey_hint(catch_data.species)+"\nTab 选择 · 回车确认\nE／Esc 或未选中按钮时回车，收竿并自动入仓"
 decisions.show()
 done_buttons.hide()
 result.show()
 preload("res://scripts/ui_motion.gd").reveal(result)
 queue_redraw()

func show_disposition(kept: bool,xp: int) -> void:
 result_title.text="渔获已入仓" if kept else "已放回水中"
 result_title.add_theme_color_override("font_color",DEEP)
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
 if fishing.stage==Type.Stage.BITE:_draw_bite_marker()
 if fishing.stage!=Type.Stage.FIGHT:return
 var bounds:=fight_bounds()
 draw_set_transform(bounds.position,0.,Vector2.ONE*bounds.size.x/FIGHT_CARD_SIZE.x)
 _fight_card()
 draw_set_transform(Vector2.ZERO)

func _draw_bite_marker() -> void:
 var camera: Camera3D=fishing.game.world.camera
 var target: Vector3=fishing.bobber.global_position+Vector3.UP*.23
 if fishing.method=="bottom":
  var tip: Marker3D=fishing.farmer.avatar.rod_tip
  if not is_instance_valid(tip) or not tip.is_inside_tree():return
  target=tip.global_position+Vector3.UP*.08
 if camera.is_position_behind(target):return
 var anchor:=get_global_transform_with_canvas().affine_inverse()*camera.unproject_position(target)
 anchor.y-=19.
 var radius:=15. if fishing.framing.observing_float and fishing.method=="float" else 18.
 var inner:=Rect2(Vector2(radius,94.+radius),Vector2(size.x-radius*2.,size.y-94.-radius*2.))
 if not inner.has_point(anchor) or banner.get_rect().grow(radius).has_point(anchor):return
 draw_circle(anchor,radius,Color("6d4b33"),true,-1.,true)
 draw_circle(anchor,radius-2.,Color("ffe5a5"),true,-1.,true)
 var font_size:=22 if radius<18. else 25
 var glyph_width:=FONT.get_string_size("!",HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
 draw_string(FONT,anchor+Vector2(-glyph_width*.5,font_size*.33),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,INK)

func fight_bounds() -> Rect2:
 var fit:=minf(1.16,minf(size.x/1120.,maxf(1.,size.y-118.)/FIGHT_CARD_SIZE.y))
 var extent:=FIGHT_CARD_SIZE*fit
 return Rect2(Vector2(size.x-extent.x-16.,maxf(102.,(size.y-extent.y)*.5)),extent)

func tension_advice() -> String:
 if fishing.tension_danger():return "过紧 · 松开左键"
 if fishing.tension<=fishing.target-fishing.window:return "按住左键加力"
 if fishing.tension>=fishing.target+fishing.window:return "松开左键减力"
 return "张力合适"

func pump_advice() -> String:
 if fishing.pump_feedback>0.:return "提竿成功 · 收线加速"
 if fishing.ready_to_pump():return "空格　借力提竿"
 if fishing.pull_direction!=Vector2.ZERO:
  if fishing.countering:return "稳住方向，等鱼停止挣扎"
  if fishing.first_person and fishing.pull_direction.x!=0.:return "鼠标反向带竿，也可用方向键"
  return "先按住反方向，稳住鱼势"
 if fishing._pump_cd>0.:return "提竿歇力中　%.1f 秒"%(ceilf(fishing._pump_cd*10.)*.1)
 if fishing.target>=.55:return "等绿带降到下半段附近"
 return "保持在绿带内，蓄力提竿"

# Primary text follows the command that is useful now; bars report state separately.
func fight_action() -> PackedStringArray:
 if fishing.tension_danger():
  return PackedStringArray(["松开左键","张力过高，先保护鱼线"])
 var active: Vector2=fishing.pull_direction
 var index: int=Type.DIRECTIONS.find(active)
 if index>=0:
  var opposite: int=(index+2)%4
  var names:=["上","右","下","左"]
  var arrows:=["↑","→","↓","←"]
  var keys:=["W","D","S","A"]
  var key: String=keys[opposite]+" / "+arrows[opposite]
  if fishing.countering:
   if fishing._brace_from_mouse:
    return PackedStringArray(["鼠标已反牵"+arrows[opposite],"方向正确，留意线张力"])
   return PackedStringArray(["继续按住 "+key,"方向正确，留意线张力"])
  if fishing.first_person and active.x!=0.:
   return PackedStringArray(["鼠标向"+names[opposite]+"移 "+arrows[opposite],"鱼向"+names[index]+"冲，或按住 "+key])
  return PackedStringArray(["按住 "+key,"鱼向"+names[index]+"冲，往反方向带竿"])
 if fishing.pump_feedback>0.:
  return PackedStringArray(["提竿成功","暂时加快收线，留意线张力"])
 if fishing.ready_to_pump():
  return PackedStringArray(["空格 · 借力提竿","张力稳定时再借力"])
 var status:=tension_advice()
 if status=="张力合适":
  return PackedStringArray(["稳住线张力","按住左键加力，松开减力"])
 return PackedStringArray([status,"让指针回到两道刻线之间"])

func _fight_card() -> void:
 var hot: bool=fishing.tension_danger()
 var worn: bool=fishing.line_wear>=.65
 var struggle: bool=fishing.pull_direction!=Vector2.ZERO
 var urgent: bool=fishing.fight_left()<=6.
 var width:=FIGHT_CARD_SIZE.x
 _panel(Rect2(Vector2.ZERO,FIGHT_CARD_SIZE),RUST if hot else Color("99ac8c"),18.)
 _panel(Rect2(Vector2(2.,2.),FIGHT_CARD_SIZE-Vector2(4.,4.)),PAPER,16.)
 draw_string(FONT,Vector2(17,31),_water_name()+" · 搏鱼",HORIZONTAL_ALIGNMENT_LEFT,-1,20,DEEP)
 _panel(Rect2(width-91.,10.,74.,28.),Color("f8dbc4") if urgent else CELADON,12.)
 draw_string(FONT,Vector2(width-91.,30.),"余 %d 秒"%ceili(fishing.fight_left()),HORIZONTAL_ALIGNMENT_CENTER,74,15,RUST if urgent else DEEP)
 draw_line(Vector2(17,46),Vector2(width-17.,46),Color("d7d8ba"),1.25,true)
 var action:=fight_action()
 draw_string(FONT,Vector2(17,78),action[0],HORIZONTAL_ALIGNMENT_LEFT,-1,25,RUST if hot else DEEP)
 draw_string(FONT,Vector2(17,104),action[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)
 if struggle:
  var counter: float=fishing._counter_for/Type.COUNTER_TIME
  _meter(Rect2(18,113,296,6),counter,SEA)

 var tension_state: String="危险" if hot else ("偏松" if fishing.tension<=fishing.target-fishing.window else ("偏紧" if fishing.tension>=fishing.target+fishing.window else "合适"))
 draw_string(FONT,Vector2(17,147),"线张力 · "+tension_state,HORIZONTAL_ALIGNMENT_LEFT,-1,18,RUST if hot else DEEP)
 draw_string(FONT,Vector2(178,147),"两道刻线间为目标区",HORIZONTAL_ALIGNMENT_RIGHT,136,14,INK)
 _tension_rail(Rect2(18,158,296,13),hot)
 draw_string(FONT,Vector2(17,201),"线磨损  %d%%"%roundi(fishing.line_wear*100.),HORIZONTAL_ALIGNMENT_LEFT,-1,16,RUST if worn else INK)
 _meter(Rect2(18,208,133,8),fishing.line_wear,RUST if worn else Color("cc875e"))
 draw_string(FONT,Vector2(178,201),"鱼体力  %d%%"%roundi(fishing.fish_energy*100.),HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)
 _meter(Rect2(178,208,136,8),fishing.fish_energy,SEA)
 var threshold:=178.+136.*Type.ENERGY_GATE
 draw_line(Vector2(threshold,205),Vector2(threshold,219),INK,2.,true)

 var distance: float=fishing.bobber.position.distance_to(fishing.farmer.position)
 draw_string(FONT,Vector2(17,247),"鱼势 · %s  /  %.1f 米"%[fishing._profile.name,distance],HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)
 var relief: String="R 放线护线 · 略退进度" if fishing._release_cd<=0. else "放线恢复 · %.1f 秒"%(ceilf(fishing._release_cd*10.)*.1)
 draw_string(FONT,Vector2(17,272),relief,HORIZONTAL_ALIGNMENT_LEFT,-1,16,RUST if hot and fishing._release_cd<=0. else INK)
 if not struggle and fishing._pump_cd>0. and fishing.pump_feedback<=0.:
  draw_string(FONT,Vector2(17,296),pump_advice(),HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)
 draw_line(Vector2(17,310),Vector2(width-17.,310),Color("d7d8ba"),1.25,true)
 var stalled: bool=fishing.fish_energy>Type.ENERGY_GATE and fishing.progress>=Type.REEL_LIMIT
 draw_string(FONT,Vector2(17,337),"收线  %d%%"%roundi(fishing.progress*100.),HORIZONTAL_ALIGNMENT_LEFT,-1,20,DEEP)
 if stalled:draw_string(FONT,Vector2(146,337),"体力降至 %d%% 可收完"%roundi(Type.ENERGY_GATE*100.),HORIZONTAL_ALIGNMENT_RIGHT,168,15,RUST)
 _meter(Rect2(18,346,296,11),fishing.progress,GOLD)

func _tension_rail(rail: Rect2,hot: bool) -> void:
 _panel(rail,Color("e5dfc9"),6.)
 var low:=rail.position.x+maxf(0.,fishing.target-fishing.window)*rail.size.x
 var high:=rail.position.x+minf(1.,fishing.target+fishing.window)*rail.size.x
 _panel(Rect2(low,rail.position.y,high-low,rail.size.y),Color("9bc492"),4.)
 for x in [low,high]:
  draw_line(Vector2(x,rail.position.y-2.),Vector2(x,rail.end.y+2.),DEEP,2.,true)
 var p:=Vector2(rail.position.x+fishing.tension*rail.size.x,rail.get_center().y)
 draw_circle(p,8.,INK,true,-1.,true)
 draw_circle(p,5.25,Color("ff9468") if hot else PAPER,true,-1.,true)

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
