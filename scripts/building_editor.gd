extends CanvasLayer

const HOLD_SECONDS:=.28
const STEP:=.5
const BLUE:=Color("3caef4")
const RED:=Color("ff5e68")
const Blueprint=preload("res://shaders/building_blueprint.gdshader")

var game: Node3D
var layout: RefCounted
var toolbar: PanelContainer
var yard: PanelContainer
var choices: OptionButton
var status: Label
var turn_button:Button
var apply_button: Button
var active:=false
var selected: String=""
var ghost: Node3D
var candidate:=Vector2.ZERO
var candidate_turn:=0
var placement: Dictionary={}
var _shape: ShaderMaterial
var _ground: ShaderMaterial
var _preview_sources: Array[Node3D]=[]
var _held:=false
var _dragging:=false
var _elapsed:=0.
var _pointer:=Vector2.ZERO
var _grab:=Vector2.ZERO
var _drag_origin:=Vector2.ZERO
var _was_paused:=false
var _was_field:=false
var _was_desktop:=false
var _hud_visible:=true
var _saved_view: Dictionary={}

func setup(host: Node3D) -> void:
 game=host
 layout=game.world.buildings
 name="MoveBuildings"
 layer=12
 var hud: CanvasLayer=game.hud
 toolbar=hud.panel(self,Vector2(678,0))
 toolbar.theme=hud.root.theme
 toolbar.anchor_left=.5;toolbar.anchor_right=.5
 toolbar.offset_left=-339.;toolbar.offset_right=339.;toolbar.offset_top=24.
 toolbar.grow_horizontal=Control.GROW_DIRECTION_BOTH
 var rows:=VBoxContainer.new()
 rows.add_theme_constant_override("separation",9)
 toolbar.add_child(rows)
 var title_row:=HBoxContainer.new()
 title_row.add_theme_constant_override("separation",12)
 rows.add_child(title_row)
 var title: Label=hud.text(title_row,"移动建筑",23)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 choices=OptionButton.new()
 choices.name="LocateBuilding"
 choices.fit_to_longest_item=false
 choices.custom_minimum_size=Vector2(194,41)
 choices.focus_mode=Control.FOCUS_NONE
 choices.add_item("定位建筑")
 for id in layout.sites:
  choices.add_item(layout.sites[id].title)
  choices.set_item_metadata(choices.item_count-1,id)
 choices.item_selected.connect(_locate)
 title_row.add_child(choices)
 var locate: Button=hud.button(title_row,"定位",_locate_selected,"",Vector2(72,41))
 locate.name="FocusBuilding"
 hud.button(title_row,"庭院  G",open_yard,"leaf",Vector2(117,41)).name="OpenGardenStudio"
 var close_button: Button=hud.button(title_row,"退出",close,"",Vector2(72,41))
 close_button.name="CloseBuildingEditor"
 hud.text(rows,"拖动或 WASD 移动 · R 转向 · Enter 放置 · Esc 撤销 · 滚轮缩放",16)
 var action_row:=HBoxContainer.new()
 action_row.add_theme_constant_override("separation",10)
 rows.add_child(action_row)
 status=hud.text(action_row,"",16)
 status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 status.custom_minimum_size.x=150
 status.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 turn_button=hud.button(action_row,"转向  R",_turn,"",Vector2(91,42))
 turn_button.name="TurnBuilding"
 apply_button=hud.button(action_row,"放置  Enter",confirm,"",Vector2(129,42))
 apply_button.name="ConfirmBuildingMove"
 var cancel_button: Button=hud.button(action_row,"取消",_cancel_preview,"",Vector2(72,42))
 cancel_button.name="CancelBuildingMove"
 _shape=ShaderMaterial.new();_shape.shader=Blueprint
 _ground=_shape.duplicate();_ground.set_shader_parameter("footprint",true)
 toolbar.hide()
 yard=preload("res://scripts/yard_editor.gd").new()
 add_child(yard)
 yard.setup(self)
 game.get_window().focus_exited.connect(_cancel_drag)

func open_yard(tab: int=0,item: String="") -> void:
 if not active:open()
 if active:yard.start(tab,item)

func open_decor(item: String) -> void:
 open_yard(1,item)

func toggle() -> void:
 if active:close()
 else:open()

func open() -> void:
 if active or not game._world_ready or (game.intro and game.intro.active):return
 game.hud.close_modals()
 _was_desktop=game.desktop_mode
 _was_field=game.field_control.active
 _was_paused=Farm.paused
 _hud_visible=game.hud.root.visible
 if _was_desktop:game.toggle_desktop()
 _saved_view=game.frame_snapshot()
 game._select(null)
 game.hud.root.hide()
 Farm.paused=true
 active=true
 game.field_control.first_person.update_pointer()
 game.field_control.hide()
 game._camera_pitch=52.
 game._camera_yaw=0.
 game._camera_size=maxf(game._camera_size,24.)
 game._update_camera()
 selected=""
 choices.select(0)
 toolbar.show()
 _set_status("点击地图上的建筑，或从上方列表定位。")

func close() -> void:
 if not active:return
 yard.stop()
 active=false
 _held=false
 _dragging=false
 _remove_ghost()
 toolbar.hide()
 game.hud.root.visible=_hud_visible
 Farm.paused=_was_paused
 game.restore_frame(_saved_view)
 if _was_desktop:game.toggle_desktop()
 game.hud.refresh()

func _locate(index: int) -> void:
 if index>0:
  _select(choices.get_item_metadata(index))
  _locate_selected()

func _locate_selected() -> void:
 if selected.is_empty():return
 var area: Rect2=layout.footprint(selected)
 var point:=area.get_center()
 if ghost:point+=candidate-layout.horizontal(selected)
 game._camera_target=game.world.walk_position(point)+Vector3.UP*.3
 game._camera_size=maxf(12.,maxf(area.size.x,area.size.y)*1.8)
 game._pan=Vector3.ZERO
 game._view_mode=0
 game._update_camera()

func _pick(screen: Vector2) -> String:
 var ground: Vector3=game._ground_pick(screen)
 var point:=Vector2(ground.x,ground.z)
 var camera: Camera3D=game.world.camera
 var origin:=camera.project_ray_origin(screen)
 var ray:=camera.project_ray_normal(screen)
 var best:=""
 var floor_site:=""
 var distance:=origin.distance_squared_to(ground)
 for id in layout.sites:
  if layout.footprint(id).has_point(point):floor_site=id
  var model: Node3D=game.world.shelter_nodes.get(id)
  if id=="farmhouse":
   model=game.world.get_node("Farmhouse")
   if layout.house_wing_enabled:
    var wing:=game.world.homestead.sites.house.variants.get_node_or_null("LivingWing") as Node3D
    if is_instance_valid(wing) and wing.is_visible_in_tree():
     var wing_hit:Variant=game.world._geometry_bounds(wing).intersects_ray(origin,ray)
     if wing_hit!=null and origin.distance_squared_to(wing_hit)<distance:
      distance=origin.distance_squared_to(wing_hit);best=id
  elif id=="warehouse":model=game.world.get_node("FarmWarehouse")
  if not is_instance_valid(model) or not model.is_visible_in_tree():continue
  var bounds: AABB=game.world._geometry_bounds(model)
  var hit: Variant=bounds.intersects_ray(origin,ray)
  if hit==null:continue
  var depth:=origin.distance_squared_to(hit)
  if depth<distance:distance=depth;best=id
 return floor_site if best.is_empty() else best

func _select(id: String) -> void:
 _remove_ghost()
 selected=id
 choices.select(layout.sites.keys().find(id)+1)
 if id.is_empty():
  _set_status("点击地图上的建筑，或从上方列表定位。")
  return
 candidate=layout.horizontal(id)
 candidate_turn=layout.turns(id)
 placement={"shift":layout.displacement(id)}
 _make_ghost()
 _show_placement()

func _remove_ghost() -> void:
 if is_instance_valid(ghost):
  ghost.hide()
  ghost.queue_free()
 for node in _preview_sources:
  if is_instance_valid(node):node.show()
 _preview_sources.clear()
 ghost=null

func _make_ghost() -> void:
 if ghost:return
 ghost=Node3D.new()
 ghost.name="BuildingBlueprint"
 game.world.add_child(ghost)
 for member in layout.sites[selected].members:
  if is_instance_valid(member.node) and not member.node.is_queued_for_deletion():_copy_meshes(member.node)
 # The working cottage door is intentionally a sibling of the shell. Hide and
 # preview it with the shell rather than leaving a floating door at the old site.
 if selected=="farmhouse" and is_instance_valid(game.world.homestead.farmhouse_door):
  _copy_meshes(game.world.homestead.farmhouse_door)
 var upgrades: Node3D=game.world.homestead.upgrade_model(selected)
 if upgrades:_copy_meshes(upgrades)
 var source: Rect2=layout.sites[selected].foundation_rect
 for row in Farm.progress_data.get("decor",[]):
  var point:=Vector2(row.x,row.z)
  if layout.footprint(selected).has_point(point) and game.decorating.nodes.has(int(row.id)):
   _copy_meshes(game.decorating.nodes[int(row.id)])
 _add_grid(source)
 for node in _preview_sources:node.hide()

func _copy_meshes(node: Node3D) -> void:
 if not node.is_visible_in_tree():return
 var preview: GeometryInstance3D
 if node is MeshInstance3D and node.mesh:
  preview=MeshInstance3D.new()
  preview.mesh=node.mesh
 elif node is MultiMeshInstance3D and node.multimesh and node.multimesh.instance_count>0:
  preview=MultiMeshInstance3D.new()
  preview.multimesh=node.multimesh
 if preview:
  ghost.add_child(preview)
  preview.global_transform=node.global_transform
  preview.material_override=_shape
  preview.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if preview or node is Label3D or node is Light3D:_preview_sources.append(node)
 for child in node.get_children():
  if child is Node3D:_copy_meshes(child)

func _add_grid(area: Rect2) -> void:
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var across:=ceili(area.size.x/.62)
 var down:=ceili(area.size.y/.62)
 var tx:Transform3D=layout.pose_for(selected)
 for z in down:
  for x in across:
   for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
    var uv:=Vector2((x+corner.x)/across,(z+corner.y)/down)
    surface.set_uv(uv)
    surface.add_vertex(tx*game.world.ground_position(area.position+area.size*uv)+Vector3.UP*.050)
 var grid:=MeshInstance3D.new()
 grid.name="BlueprintFootprint"
 grid.mesh=surface.commit()
 grid.material_override=_ground
 grid.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ghost.add_child(grid)

func _turn() -> void:
 if selected not in layout.ROTATABLE:return
 _make_ghost()
 candidate_turn=posmod(candidate_turn+1,4)
 placement=layout.check(selected,candidate,game.residents,candidate_turn)
 _show_placement()

func _dirty() -> bool:
 return not selected.is_empty() and (candidate_turn!=layout.turns(selected) or not candidate.is_equal_approx(layout.horizontal(selected)))

func _move_to(target: Vector2) -> void:
 if ghost and candidate.is_equal_approx(target):return
 _make_ghost()
 candidate=target
 placement=layout.check(selected,candidate,game.residents,candidate_turn)
 _show_placement()

func _show_placement() -> void:
 var shift: Vector3=layout.displacement(selected)
 var proposed:=Vector3(candidate.x,shift.y,candidate.y)
 if placement.has("shift"):
  proposed=placement.shift
 else:
  var drag_offset: Vector2=candidate-layout.horizontal(selected)
  var center: Vector2=layout.footprint(selected).get_center()
  var from: Vector3=game.world.walk_position(center)
  var to: Vector3=game.world.walk_position(center+drag_offset)
  proposed.y+=to.y-from.y
 ghost.transform=layout.pose(selected,proposed,candidate_turn)*layout.pose_for(selected).affine_inverse()
 var color:=RED if placement.has("error") else BLUE
 for material in [_shape,_ground]:material.set_shader_parameter("tint",color)
 var title: String=layout.sites[selected].title
 title+=" · %d°"%(candidate_turn*90) if selected in layout.ROTATABLE else " · 仅平移"
 if placement.has("error"):_set_status(title+" · "+placement.error,true)
 elif not _dirty():_set_status(title+" · 已选中")
 else:_set_status(title+" · 可以放置")

func _set_status(message: String,error: bool=false) -> void:
 status.text=message
 status.tooltip_text=message
 status.add_theme_color_override("font_color",Color("a7363b") if error else Color("305d74"))
 turn_button.disabled=selected not in layout.ROTATABLE
 turn_button.tooltip_text="将入口转动 90°" if not turn_button.disabled else "可转向农舍和仓库；连续田区及牧圈只可平移"
 apply_button.disabled=not ghost or not _dirty() or placement.has("error")

func _cancel_preview() -> void:
 _held=false
 _dragging=false
 if selected.is_empty():return
 _remove_ghost()
 candidate=layout.horizontal(selected)
 candidate_turn=layout.turns(selected)
 _set_status(layout.sites[selected].title+" · 已取消移动")

func _cancel_drag() -> void:
 if _held:_cancel_preview()

func confirm() -> void:
 if selected.is_empty() or not ghost:return
 var result: Dictionary=layout.commit(selected,candidate,game,candidate_turn)
 var title: String=layout.sites[selected].title
 _held=false
 _dragging=false
 _remove_ghost()
 candidate=layout.horizontal(selected)
 candidate_turn=layout.turns(selected)
 if result.has("error"):_set_status("移动失败 · "+result.error,true)
 elif result.has("unchanged"):_set_status(title+" · 位置未改变")
 else:_set_status(title+" · 已搬迁并保存")

func _cursor_ground(screen: Vector2) -> Vector2:
 var point: Vector3=game._ground_pick(screen)
 return Vector2(point.x,point.z)

func _drag_to(screen: Vector2) -> void:
 var ground:=_cursor_ground(screen)
 if not ground.is_finite():return
 var moved: Vector2=(_drag_origin+ground-_grab-layout.horizontal(selected)).snapped(Vector2.ONE*STEP)
 _move_to(layout.horizontal(selected)+moved)

func _process(delta: float) -> void:
 if not active or not _held or _dragging:return
 _elapsed+=delta
 if _elapsed<HOLD_SECONDS:return
 _dragging=true
 _drag_to(_pointer)

func press(screen: Vector2) -> void:
 if yard.visible:
  yard.press(screen)
  return
 _grab=_cursor_ground(screen)
 if not _grab.is_finite():return
 var on_preview:=false
 if ghost:
  var source: Rect2=layout.sites[selected].foundation_rect
  on_preview=layout.proposed_rect(selected,source,candidate,candidate_turn).has_point(_grab)
 if not on_preview:_select(_pick(screen))
 if selected.is_empty():return
 _drag_origin=candidate
 _pointer=screen
 _elapsed=0.
 _held=true
 _dragging=false

func captured_mouse(event: InputEvent) -> bool:
 if yard.visible:return yard.capture(event)
 if not _held:return false
 if event is InputEventMouseMotion:
  _pointer=event.position
  if _dragging:_drag_to(_pointer)
  return true
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
  _held=false
  if _dragging:
   var hovered:=get_viewport().gui_get_hovered_control()
   if hovered and (hovered==toolbar or toolbar.is_ancestor_of(hovered)):_cancel_preview()
   elif not _cursor_ground(event.position).is_finite():
    _cancel_preview()
    _set_status("移动失败 · 无法在此落位",true)
   else:
    _drag_to(event.position)
    confirm()
  _dragging=false
  return true
 return false

func handle_key(event: InputEventKey) -> bool:
 if yard.visible:return yard.key_event(event)
 if choices.get_popup().visible:return false
 if not event.pressed:return true
 var key:=event.physical_keycode if event.physical_keycode!=0 else event.keycode
 if key==KEY_R:
  if not event.echo:_turn()
  return true
 if key==KEY_G and not event.echo:
  open_yard()
  return true
 if key in [KEY_F9,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_F11]:
  if event.echo:return true
  match key:
   KEY_F9:close()
   KEY_ESCAPE:
    if _held or (ghost and _dirty()):_cancel_preview()
    else:close()
   KEY_ENTER,KEY_KP_ENTER:confirm()
   KEY_F11:game.toggle_fullscreen()
  return true
 if not _held and not selected.is_empty() and key in [KEY_W,KEY_A,KEY_S,KEY_D]:
  var basis: Basis=game.world.camera.global_basis
  var axis: Vector3=basis.x if key in [KEY_A,KEY_D] else basis.z
  var direction:=Vector2(signf(axis.x),0) if absf(axis.x)>absf(axis.z) else Vector2(0,signf(axis.z))
  if key in [KEY_A,KEY_W]:direction=-direction
  _move_to(candidate+direction*STEP)
  var center: Vector2=layout.footprint(selected).get_center()+candidate-layout.horizontal(selected)
  var p: Vector3=game.world.walk_position(center)
  if not get_viewport().get_visible_rect().grow(-120).has_point(game.world.camera.unproject_position(p)):
   game._pan+=Vector3(direction.x,0,direction.y)*STEP
   game._clamp_pan()
   game._camera_dirty=true
 return true
