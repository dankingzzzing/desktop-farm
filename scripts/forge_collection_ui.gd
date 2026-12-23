extends CanvasLayer
## Short-lived picker for a single wall mount. Ownership and persistence belong to Gallery.
signal closed

const Gallery := preload("res://scripts/forge_collection.gd")
const Armory := preload("res://scripts/forge_armory_ui.gd")
const FormIcons := preload("res://scripts/forge_form_icons.gd")
const INK := Color("f7efda")
const QUIET := Color("bacabf")
const GOLD := Color("efc884")

var farm: Node
var slot := -1
var selected_uid := ""
var installed_uid := ""
var canvas: ColorRect
var panel: PanelContainer
var list: ItemList
var place_button: Button
var take_button: Button
var note: Label
var current: Label
var piece_title: Label
var model_host: VBoxContainer
var preview := Armory.new()
var records: Dictionary = {}
var _closing := false

func open(farm_state: Node, mount_index: int) -> void:
 if canvas or mount_index < 0 or mount_index >= Gallery.SLOT_COUNT: return
 farm = farm_state
 slot = mount_index
 name = "ForgeCollectionPicker"
 layer = 56
 canvas = ColorRect.new()
 canvas.color = Color(0.05,0.09,0.08,0.58)
 canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 canvas.mouse_filter = Control.MOUSE_FILTER_STOP
 var game := get_tree().current_scene
 if game != null and "hud" in game and game.hud != null and is_instance_valid(game.hud.root):
  canvas.theme = game.hud.root.theme
 add_child(canvas)
 panel = PanelContainer.new()
 panel.name = "MountCard"
 panel.add_theme_stylebox_override("panel",_box(Color("263a33"),Color("8e9377"),17,20))
 canvas.add_child(panel)
 var column := VBoxContainer.new()
 column.add_theme_constant_override("separation",9)
 panel.add_child(column)
 var heading := HBoxContainer.new()
 column.add_child(heading)
 var caption := _label(heading,"收藏室  /  展位 %02d" % (slot+1),24,GOLD)
 caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 var close_button := _button(heading,"关闭","ClosePicker",_close,false)
 close_button.tooltip_text = "关闭  ·  Esc"
 current = _label(column,"",16,QUIET)
 column.add_child(HSeparator.new())
 var spread := HBoxContainer.new()
 spread.add_theme_constant_override("separation",18)
 spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
 column.add_child(spread)
 var left := VBoxContainer.new()
 left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 spread.add_child(left)
 _label(left,"我的成品",18,INK)
 list = ItemList.new()
 list.name = "OwnedSwords"
 list.custom_minimum_size.x = 244
 list.size_flags_vertical = Control.SIZE_EXPAND_FILL
 list.fixed_icon_size = Vector2i(42,42)
 list.max_text_lines = 2
 list.add_theme_stylebox_override("selected_focus",_box(Color("4d6354"),Color("d0ac6b"),6,4))
 list.allow_reselect = true
 list.allow_rmb_select = false
 list.add_theme_font_size_override("font_size",16)
 list.add_theme_color_override("font_color",INK)
 list.add_theme_stylebox_override("panel",_box(Color("1f302b"),Color("46584d"),8,4))
 list.add_theme_stylebox_override("selected",_box(Color("4d6354"),Color("d0ac6b"),6,4))
 list.add_theme_stylebox_override("selected_focus",_box(Color("4d6354"),Color("d0ac6b"),6,4))
 list.item_selected.connect(_picked)
 left.add_child(list)
 var right := VBoxContainer.new()
 right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 spread.add_child(right)
 piece_title = _label(right,"成品预览",18,INK)
 model_host = VBoxContainer.new()
 model_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
 right.add_child(model_host)
 # Reuse the armory's actual approved 3D-model renderer, not an icon or a proxy.
 preview._preview(model_host)
 model_host.get_child(0).custom_minimum_size = Vector2(210,198)
 var footer := HBoxContainer.new()
 footer.add_theme_constant_override("separation",9)
 column.add_child(footer)
 note = _label(footer,"",15,QUIET)
 note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 take_button = _button(footer,"取下","TakeDown",_take_down,false)
 place_button = _button(footer,"挂上","PlaceSword",_place,true)
 canvas.resized.connect(_fit)
 _fit()
 _refresh()
 if list.item_count > 0: list.grab_focus()
 else: close_button.grab_focus()

func _fit() -> void:
 if not is_instance_valid(panel): return
 var area := canvas.size
 if area.x <= 0.0 or area.y <= 0.0: return
 var preferred_scale := clampf(minf(area.x/1440.0,area.y/810.0),0.85,1.5)
 var scale_factor := minf(preferred_scale,minf((area.x-20.0)/640.0,(area.y-20.0)/412.0))
 panel.size = Vector2(640,412)
 panel.scale = Vector2.ONE * maxf(0.1,scale_factor)
 panel.position = ((area - panel.size * panel.scale)*0.5).round()

func _refresh() -> void:
 var all_slots := Gallery.slots(farm)
 installed_uid = all_slots[slot]
 var mounted := Gallery.item_at(farm,slot)
 current.text = "当前：空展位" if mounted.is_empty() else "正在展出：%s" % str(farm.smithy.title(mounted))
 take_button.visible = not mounted.is_empty()
 records.clear()
 list.clear()
 var default_index := 0
 var preferred := installed_uid if selected_uid.is_empty() else selected_uid
 for piece:Dictionary in farm.smithy.owned_weapons(farm):
  var uid := str(piece.get("uid",""))
  if uid.is_empty(): continue
  var index := list.item_count
  var where := all_slots.find(uid)
  var status := "  ·  展位 %02d" % (where+1) if where >= 0 else ""
  var number := uid.trim_prefix("forge-").lstrip("0")
  if number.is_empty(): number = "0"
  var label_text := "%s   ·   #%s%s" % [str(farm.smithy.title(piece)),number,status]
  list.add_item(label_text,FormIcons.texture(piece))
  list.set_item_metadata(index,uid)
  list.set_item_tooltip(index,label_text)
  records[uid] = piece
  if uid == preferred: default_index = index
 if list.item_count == 0:
  selected_uid = ""
  model_host.hide()
  piece_title.text = "暂无成品"
  note.text = "锻造收工后，选择「收入武器库」即可在此挂剑。"
  place_button.disabled = true
  return
 model_host.show()
 list.select(default_index)
 list.ensure_current_is_visible()
 _picked(default_index)

func _picked(index:int) -> void:
 if index < 0 or index >= list.item_count: return
 selected_uid = str(list.get_item_metadata(index))
 var piece: Dictionary = records.get(selected_uid,{})
 if piece.is_empty(): return
 piece_title.text = str(farm.smithy.title(piece))
 var elsewhere := Gallery.slots(farm).find(selected_uid)
 place_button.text = "换上" if not installed_uid.is_empty() else "挂上"
 if selected_uid == installed_uid:
  place_button.disabled = true
  note.text = "已挂在这里。"
 elif elsewhere >= 0:
  place_button.disabled = false
  note.text = "将从展位 %02d 移至此处。" % (elsewhere+1)
 else:
  place_button.disabled = false
  note.text = "展出不会消耗武器。"
 preview._display(piece)

func _place() -> void:
 if _closing or selected_uid.is_empty() or place_button.disabled: return
 if Gallery.place(farm,slot,selected_uid):
  _close()
 else:
  _refresh()
  note.text = "未能挂上。请确认成品仍在武器库并重试。"

func _take_down() -> void:
 if _closing: return
 if Gallery.take_down(farm,slot):
  _close()
 else:
  _refresh()
  note.text = "未能取下。请重试。"

func _input(event:InputEvent) -> void:
 if is_instance_valid(canvas) and not _closing and event.is_action_pressed("ui_cancel"):
  get_viewport().set_input_as_handled()
  _close()

func _close() -> void:
 if _closing: return
 _closing = true
 hide()
 closed.emit()
 queue_free()

func _exit_tree() -> void:
 preview.release()

func _label(parent:Control,copy:String,points:int,tint:Color) -> Label:
 var label := Label.new()
 label.text = copy
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 label.add_theme_font_size_override("font_size",points)
 label.add_theme_color_override("font_color",tint)
 parent.add_child(label)
 return label

func _button(parent:Control,copy:String,node_name:String,action:Callable,primary:bool) -> Button:
 var b := Button.new()
 b.name = node_name
 b.text = copy
 b.custom_minimum_size = Vector2(77,39)
 b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 var bg := Color("ddb877") if primary else Color("3f5147")
 var rim := Color("e2c388") if primary else Color("788572")
 b.add_theme_font_size_override("font_size",17)
 for state:String in ["normal","hover","pressed","disabled"]:
  var tone := bg
  if state == "hover": tone = bg.lightened(0.10)
  elif state == "pressed": tone = bg.darkened(0.13)
  elif state == "disabled": tone = Color("39463e")
  b.add_theme_stylebox_override(state,_box(tone,rim.darkened(0.28) if state=="disabled" else rim,7,4))
  var color := Color("30271d") if primary else INK
  b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("a4ac9e") if state=="disabled" else color)
 b.pressed.connect(action)
 parent.add_child(b)
 return b

func _box(fill:Color,edge:Color,radius:int,margin:int) -> StyleBoxFlat:
 var box := StyleBoxFlat.new()
 box.bg_color = fill
 box.border_color = edge
 box.set_border_width_all(1)
 box.set_corner_radius_all(radius)
 box.set_content_margin_all(margin)
 return box
