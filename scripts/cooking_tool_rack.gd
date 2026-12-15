extends Control

signal picked(method: String)

const Methods := preload("res://scripts/cooking_methods.gd")
const Worktop := preload("res://scripts/cooking_worktop.gd")
const Tools := preload("res://scripts/cooking_tools.gd")
const Contact := preload("res://scripts/model_contact.gd")
const Icons := preload("res://scripts/craft_icons.gd")
const SPACING := 2.20
const FLOOR := .18

var worktop: Worktop
var slots: Dictionary={}
var current := ""
var hovered := ""
var labels: Dictionary={}
var available := true:
 set(value):
  available=value
  for button: Button in labels.values():button.disabled=not value

func _ready() -> void:
 name="CookwareRack"
 custom_minimum_size.y=228.
 clip_contents=true
 focus_mode=Control.FOCUS_ALL
 mouse_filter=Control.MOUSE_FILTER_STOP
 resized.connect(_render)
 visibility_changed.connect(_render)
 mouse_exited.connect(_hover.bind(""))
 call_deferred("_render")

func _build() -> void:
 worktop=Worktop.new()
 worktop.draw_counter=false
 add_child(worktop)
 worktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 worktop.offset_bottom=-47
 var camera:=worktop.camera
 camera.keep_aspect=Camera3D.KEEP_WIDTH
 var span:=Methods.RACK_ORDER.size()*SPACING+.18
 camera.size=span
 camera.look_at_from_position(Vector3(0,5.70,5.80),Vector3(0,.59,.03))
 worktop.box(worktop.world,Vector3(0,.076,.03),Vector3(span,.20,3.06),Color("8f6c53"))
 worktop.box(worktop.world,Vector3(0,.038,1.48),Vector3(span,.13,.16),Color("5f493d"))
 for index in Methods.RACK_ORDER.size():
  var id: String=Methods.RACK_ORDER[index]
  var x: float=(float(index)-(Methods.RACK_ORDER.size()-1)*.5)*SPACING
  var tools:=Tools.new(worktop,id,"",[],true)
  if tools.spoon and id!="mortar":
   tools.spoon.get_parent().remove_child(tools.spoon)
   tools.spoon.queue_free()
  var model:=tools.tool
  var fitting:=Basis(Vector3.UP,-.24 if id=="pan" else (-.15 if index%2 else .17))
  var box: AABB=Transform3D(fitting,Vector3.ZERO)*Contact.bounds(model)
  var factors:=Vector3(1.88,1.32,1.72)/box.size
  var ratio:=minf(factors.x,minf(factors.y,factors.z))
  var offset:=Vector3(x-box.get_center().x*ratio,FLOOR-box.position.y*ratio,-box.get_center().z*ratio)
  model.transform=Transform3D(fitting.scaled(Vector3.ONE*ratio),offset)
  box=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*ratio),offset)*box
  slots[id]=box.grow(.11)
  worktop.box(worktop.world,Vector3(x,.170,.02),Vector3(1.98,.018,2.14),Color("ad8766").lerp(Color("bb9974"),float(index%3)*.20))
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",4)
 add_child(row)
 row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
 row.offset_top=-44
 row.offset_bottom=0
 for id in Methods.RACK_ORDER:
  var label:=Button.new()
  label.name="CookwareGroup_"+id
  label.text=Methods.RACK[id]["name"]
  label.icon=Icons.cookware(id)
  label.toggle_mode=true
  label.set_pressed_no_signal(id==current)
  label.add_theme_font_size_override("font_size",18)
  label.add_theme_constant_override("icon_max_width",24)
  label.add_theme_constant_override("h_separation",6)
  label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  label.disabled=not available
  label.pressed.connect(_select.bind(id))
  row.add_child(label)
  labels[id]=label
func _render() -> void:
 if not worktop:
  if not is_visible_in_tree():return
  _build()
 worktop.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
 queue_redraw()

func choose(method: String) -> void:
 current=Methods.rack_key(method)
 for key in labels:labels[key].set_pressed_no_signal(key==current)
 queue_redraw()

func spot(method: String) -> Vector2:
 return worktop.screen(slots[Methods.rack_key(method)].get_center())

func _select(group: String) -> void:
 if not available:return
 picked.emit(group)

func _hit(point: Vector2) -> String:
 var pixel:=point*Vector2(worktop.viewport.size)/worktop.size.max(Vector2.ONE)
 var origin:=worktop.camera.project_ray_origin(pixel)
 var ray:=worktop.camera.project_ray_normal(pixel)
 var closest:=INF
 var id:=""
 for key in slots:
  var box: AABB=slots[key]
  var contact: Variant=box.intersects_ray(origin,ray)
  if contact==null:continue
  var distance: float=origin.distance_squared_to(contact)
  if distance>=closest:continue
  id=key
  closest=distance
 if id!="":return id
 var at:=worktop.surface(point,FLOOR)
 if absf(at.z)>1.21:return ""
 var index:=roundi(at.x/SPACING+(Methods.RACK_ORDER.size()-1)*.5)
 return Methods.RACK_ORDER[index] if index>=0 and index<Methods.RACK_ORDER.size() else ""

func _hover(method: String) -> void:
 hovered=method
 tooltip_text="" if method.is_empty() else "%s · 点击选择做法"%Methods.RACK[method]["name"]
 mouse_default_cursor_shape=Control.CURSOR_ARROW if method.is_empty() or not available else Control.CURSOR_POINTING_HAND
 queue_redraw()

func _gui_input(event: InputEvent) -> void:
 if not available:return
 if event is InputEventMouseMotion:
  var id:=_hit(event.position)
  if hovered!=id:_hover(id)
 elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
  var id:=_hit(event.position)
  if id.is_empty():return
  grab_focus()
  _select(id)
  accept_event()
 elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
  var step:=1 if event.is_action_pressed("ui_right") else -1
  _select(Methods.RACK_ORDER[posmod(Methods.RACK_ORDER.find(current)+step,Methods.RACK_ORDER.size())])
  accept_event()

func _draw() -> void:
 if not worktop:return
 for id in [hovered,current]:
  if not slots.has(id):continue
  var center:=spot(id)
  var tint:=Color("f5ca86") if id==current else Color("f0e3c7")
  draw_line(Vector2(center.x-24.,worktop.size.y-6.),Vector2(center.x+24.,worktop.size.y-6.),tint,3.,true)
