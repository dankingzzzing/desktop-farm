extends Node3D
## Temporary order lens. Presentation of real, open beds only; never moves the
## player, selects a world interaction, plants, or reserves farm inventory.
signal closed

const Layout := preload("res://scripts/ranch_layout.gd")
const PAPER := Color("fffbed")
const INK := Color("284d43")
const STROKE := Color("f9edd0")
const OUTLINE := Color("253e35")
const EMPTY_STROKE := Color("cfedb0")
const TOP_RESERVE := 96.0
const BOTTOM_RESERVE := 18.0
const SIDE_RESERVE := 28.0

var game: Node3D
var active := false
var camera: Camera3D
var markers: MeshInstance3D
var shown_indices := PackedInt32Array()
var _expected: Dictionary = {}
var _centers := PackedVector3Array()
var _empty := false
var _old_camera: Camera3D
var _old_focus: WeakRef
var _old_mouse := Input.MOUSE_MODE_VISIBLE
var _old_hud := true
var _hud: CanvasLayer
var _caption: Label
var _leave: Button

func setup(host: Node3D) -> void:
 if is_instance_valid(game):return
 game=host
 name="OrderFieldLocator"
 _hud=CanvasLayer.new()
 _hud.name="OrderFieldLens"
 _hud.layer=16
 add_child(_hud)
 _hud.hide()
 var shelf:=PanelContainer.new()
 shelf.name="OrderFieldLensCard"
 shelf.theme=game.hud.root.theme
 shelf.position=Vector2(16,16)
 var skin:StyleBoxFlat=game.hud.style(PAPER,12,Color("b8c4a8"))
 skin.set_content_margin_all(12)
 skin.shadow_size=2
 shelf.add_theme_stylebox_override("panel",skin)
 _hud.add_child(shelf)
 var row:=HBoxContainer.new()
 row.add_theme_constant_override("separation",20)
 shelf.add_child(row)
 var text:=VBoxContainer.new()
 row.add_child(text)
 game.hud.text(text,"订单 · 田间定位",17,INK)
 _caption=game.hud.text(text,"",14,Color("526b55"))
 _caption.name="OrderFieldReadout"
 _leave=game.hud.button(row,"返回订单",close,"",Vector2(96,35))
 _leave.name="ReturnToOrder"
 _leave.focus_mode=Control.FOCUS_ALL
 _leave.tooltip_text="返回订单计划（Esc），不会移动角色或修改田畦。"
 get_viewport().size_changed.connect(_frame)
 Farm.changed.connect(_refresh)

func open(candidates: Array, empty: bool = false) -> bool:
 if active or not game._world_ready or game.desktop_mode:return false
 if game.pipe_editor.active or (game.intro and game.intro.active) or game.forge_station.active or game.building_editor.active or game.decorating.active or game.fishing.stage!=game.fishing.Stage.IDLE:return false
 var field:Node3D=game.field_control
 if field.airborne or field.riding.busy() or is_instance_valid(field.held) or field.resource_work.active():return false
 if game.world.lake_harbor.field==field or field._pending.is_valid():return false
 var previous:=get_viewport().get_camera_3d()
 if not is_instance_valid(previous):return false
 _empty=empty
 _expected.clear()
 for index:Variant in candidates:
  if not index is int or index<0 or index>=mini(Layout.MAX_PLOTS,Farm.plots.size()) or _expected.has(index):continue
  if not Farm.fields.is_open(Layout.field_for_plot(index)) or not Farm.construction.plot_open(index):continue
  var crop:=str(Farm.plots[index].get("crop",""))
  if crop.is_empty()!=empty:continue
  if game.world.plot_position(index).is_finite():_expected[index]=crop
 if _expected.is_empty():return false
 _old_camera=previous
 var focus:=get_viewport().gui_get_focus_owner()
 _old_focus=weakref(focus) if focus else null
 _old_mouse=Input.mouse_mode
 _old_hud=game.hud.visible
 active=true
 get_viewport().gui_release_focus()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 game.hud.hide()
 _hud.show()
 _leave.grab_focus()
 camera=Camera3D.new()
 camera.name="OrderFieldCamera"
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.keep_aspect=Camera3D.KEEP_HEIGHT
 camera.near=.05
 camera.far=150.
 add_child(camera)
 markers=MeshInstance3D.new()
 markers.name="OrderFieldOutlines"
 markers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var paint:=StandardMaterial3D.new()
 paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 paint.vertex_color_use_as_albedo=true
 paint.cull_mode=BaseMaterial3D.CULL_DISABLED
 markers.material_override=paint
 add_child(markers)
 _refresh()
 camera.make_current()
 return true

func handle_input(event: InputEvent) -> bool:
 if active and event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE:
   close()
   return true
 return false

func close() -> void:
 if not active:return
 active=false
 _hud.hide()
 if is_instance_valid(_old_camera):_old_camera.make_current()
 for node:Node3D in [camera,markers]:
  if is_instance_valid(node):
   remove_child(node)
   node.queue_free()
 camera=null
 markers=null
 shown_indices.clear()
 _centers.clear()
 _expected.clear()
 game.hud.visible=_old_hud
 if game.field_control.first_person.active:game.field_control.first_person.update_pointer()
 elif _old_mouse!=Input.MOUSE_MODE_CAPTURED or game.get_window().has_focus():Input.mouse_mode=_old_mouse
 closed.emit()
 if _old_focus:
  var focus:=_old_focus.get_ref() as Control
  if is_instance_valid(focus) and focus.is_visible_in_tree():focus.grab_focus()
 _old_camera=null
 _old_focus=null

func _refresh() -> void:
 if not active:return
 var next:=PackedInt32Array()
 var points:=PackedVector3Array()
 var original:=_expected.keys()
 original.sort()
 for i:int in original:
  if i>=Farm.plots.size() or not Farm.fields.is_open(Layout.field_for_plot(i)) or not Farm.construction.plot_open(i):continue
  if str(Farm.plots[i].get("crop",""))!=_expected[i]:continue
  var center:Vector3=game.world.to_global(game.world.plot_position(i))
  if not center.is_finite():continue
  next.append(i)
  points.append(center)
 if next==shown_indices and points==_centers:return
 shown_indices=next
 _centers=points
 if next.is_empty():
  markers.mesh=null
  _caption.text="这些田畦已变化，请返回更新计划。"
  return
 _caption.text=("备选空畦 · %d 畦（断线，仅供参考）" if _empty else "订单候选 · %d 畦（实线）")%next.size()
 var geometry:=SurfaceTool.new()
 geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in next.size():
  _mark_bed(geometry,next[j],points[j])
 markers.mesh=geometry.commit()
 _frame()

func _mark_bed(tool: SurfaceTool,index: int,center: Vector3) -> void:
 # Four corner brackets leave the crops untouched and do not obscure the
 # irrigated soil. Short gaps and a hollow lozenge depict a truly empty bed.
 var extent:=Vector2(1.04,1.09)
 for sx:float in [-1.,1.]:
  for sy:float in [-1.,1.]:
   var point:=extent*Vector2(sx,sy)
   for arm:Vector2 in [Vector2(-sx,0.),Vector2(0.,-sy)]:
    var start:=_lift(index,point,center)
    _stroke(tool,start,_lift(index,point+arm*(.14 if _empty else .43),center))
    if _empty:_stroke(tool,_lift(index,point+arm*.245,center),_lift(index,point+arm*.39,center))
 if _empty:
  var diamond:=[Vector2(0,-.24),Vector2(.24,0),Vector2(0,.24),Vector2(-.24,0)]
  for j in 4:_stroke(tool,_lift(index,diamond[j],center),_lift(index,diamond[(j+1)%4],center))

func _lift(index: int,offset: Vector2,center: Vector3) -> Vector3:
 var shifted:=Layout.plot_offset(index,offset)
 return to_local(center+game.world.global_basis*Vector3(shifted.x,.156,shifted.y))

func _stroke(tool: SurfaceTool,a: Vector3,b: Vector3) -> void:
 _ribbon(tool,a,b,.095,OUTLINE)
 _ribbon(tool,a+Vector3.UP*.002,b+Vector3.UP*.002,.044,EMPTY_STROKE if _empty else STROKE)

func _ribbon(tool: SurfaceTool,a: Vector3,b: Vector3,width: float,color: Color) -> void:
 var side:=(b-a).cross(Vector3.UP).normalized()*width*.5
 for vertex:Vector3 in [a-side,a+side,b-side,b-side,a+side,b+side]:
  tool.set_color(color)
  tool.add_vertex(vertex)

func _frame() -> void:
 if not active or not is_instance_valid(camera) or _centers.is_empty():return
 var rect:=get_viewport().get_visible_rect().size
 if rect.x<1 or rect.y<1:return
 var aim:=Vector3(0.,24.,4.3)
 var up:=aim.normalized().cross(Vector3.RIGHT).normalized()
 var box:=AABB(_centers[0],Vector3.ZERO)
 for point:Vector3 in _centers:
  box=box.expand(point)
 var span:=box.size
 var w:=maxf(1.,rect.x-2.*clampf(SIDE_RESERVE,0.,rect.x*.14))
 var top:=minf(TOP_RESERVE,rect.y*.30)
 var bottom:=minf(BOTTOM_RESERVE,rect.y*.10)
 var h:=maxf(1.,rect.y-top-bottom)
 camera.size=maxf(4.3,maxf((span.z+span.y*.25+3.3)*rect.y/h,(span.x+3.2)*rect.y/w))
 var center:=box.get_center()+up*((top-bottom)*.5*camera.size/rect.y)
 camera.look_at_from_position(center+aim,center,Vector3.UP)
