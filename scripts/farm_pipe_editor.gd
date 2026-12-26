extends Node3D
## Temporary planning lens. The production camera, player position, clock, saves
## and current movement mode are not repurposed as editor state.
const Grid := preload("res://scripts/farm_pipe_grid.gd")
const Graph := preload("res://scripts/farm_pipe_network.gd")
const Toolbar := preload("res://scripts/farm_pipe_toolbar.gd")
const RouteArt := preload("res://scripts/farm_pipe_route_preview.gd")
const Service := preload("res://scripts/field_service_route.gd")
const NONE := Vector2i(-1,-1)
const ACTIONS := ["pipe","nozzle","remove","branch"]

var game: Node3D
var active := false
var section := -1
var action := "pipe"
var cell := NONE
var camera: Camera3D
var toolbar: PanelContainer
var survey: MeshInstance3D
var preview: Node3D
var coverage_marks: MeshInstance3D
var route_art:MeshInstance3D
var buried_art:MeshInstance3D
var _coverage_ink: StandardMaterial3D
var _diagnostic: Dictionary={}
var _diagnostic_key: Array=[]
var _mark_key: Array=[]
var _overlay: CanvasLayer
var _original_camera: Camera3D
var _original_focus: WeakRef
var _original_mouse := Input.MOUSE_MODE_VISIBLE
var _original_hud := true
var _had_first_person := false
var _notice := ""

func setup(host:Node3D) -> void:
 game=host
 name="FieldPipeEditor"
 _overlay=CanvasLayer.new()
 _overlay.name="PipeBuildControls"
 _overlay.layer=15
 add_child(_overlay)
 toolbar=Toolbar.new()
 _overlay.add_child(toolbar)
 toolbar.setup(game.hud)
 toolbar.tool_selected.connect(set_tool)
 toolbar.close_requested.connect(close)
 toolbar.valve_requested.connect(_toggle_valve)
 toolbar.supply_requested.connect(_supply_action)
 toolbar.survey_toggled.connect(_survey_toggle)
 _overlay.hide()
 get_viewport().size_changed.connect(_frame)
 Farm.changed.connect(_refresh_if_active)

func open(field:int) -> bool:
 if active:return section==field
 if not game._world_ready or game.desktop_mode:return false
 if (game.intro and game.intro.active) or game.forge_station.active or game.building_editor.active or game.decorating.active or game.fishing.stage!=game.fishing.Stage.IDLE:return false
 var walker:Node3D=game.field_control
 if walker.shore.wet() or game.world.lake_harbor.field==walker:
  game.hud.show_toast("先回到干岸或走上码头，再进入铺管。")
  return false
 if not Farm.fields.is_open(field):return false
 if not Grid.point(game.world,field,Vector2i.ZERO).is_finite():return false
 game.hud.close_modals()
 if not Farm.irrigation_network_state(field).get("editable",false):
  game.hud.show_toast(str(Farm.irrigation_network_quote(field,"pipe","6:1").get("reason","暂时不能铺管。")))
  return false
 _original_camera=get_viewport().get_camera_3d()
 if not is_instance_valid(_original_camera):return false
 var focus:=get_viewport().gui_get_focus_owner()
 _original_focus=weakref(focus) if focus else null
 get_viewport().gui_release_focus()
 _original_mouse=Input.mouse_mode
 _had_first_person=game.field_control.first_person.active
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 _original_hud=game.hud.visible
 game.hud.hide()
 section=field;action="pipe";cell=NONE;_notice=""
 active=true
 camera=Camera3D.new()
 camera.name="PipeSurveyCamera"
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 # The main camera excludes reflection-only proxy geometry.
 camera.cull_mask=_original_camera.cull_mask
 camera.keep_aspect=Camera3D.KEEP_HEIGHT
 camera.near=.05;camera.far=90.
 add_child(camera)
 camera.make_current()
 survey=_build_survey()
 add_child(survey)
 route_art=RouteArt.new()
 add_child(route_art)
 buried_art=preload("res://scripts/field_buried_survey.gd").new();add_child(buried_art)
 toolbar.set_survey_visible(true)
 coverage_marks=MeshInstance3D.new()
 coverage_marks.name="PipeCoverageMarks"
 coverage_marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _coverage_ink=StandardMaterial3D.new()
 _coverage_ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 _coverage_ink.vertex_color_use_as_albedo=true
 _coverage_ink.cull_mode=BaseMaterial3D.CULL_DISABLED
 _coverage_ink.no_depth_test=true
 _coverage_ink.render_priority=2
 add_child(coverage_marks)
 preview=Grid.new()
 preview.name="TilePreview"
 add_child(preview)
 _overlay.show()
 _frame()
 _refresh()
 _frame.call_deferred()
 return true

func close() -> void:
 if not active:return
 active=false
 _overlay.hide()
 game.hud.visible=_original_hud
 # Select the old lens before removing the temporary one: Godot may otherwise
 # auto-select an unrelated gameplay camera, especially after a window resize.
 if is_instance_valid(_original_camera):_original_camera.make_current()
 for child:Node in [preview,survey,coverage_marks,route_art,buried_art,camera]:
  if is_instance_valid(child):
   remove_child(child)
   child.queue_free()
 camera=null;preview=null;survey=null;coverage_marks=null;route_art=null;_coverage_ink=null;section=-1;cell=NONE
 buried_art=null
 _diagnostic.clear();_diagnostic_key.clear();_mark_key.clear()
 if game.field_control.first_person.active:game.field_control.first_person.update_pointer()
 elif not _had_first_person and (_original_mouse!=Input.MOUSE_MODE_CAPTURED or game.get_window().has_focus()):Input.mouse_mode=_original_mouse
 if _original_focus:
  var focus:=_original_focus.get_ref() as Control
  if is_instance_valid(focus) and focus.is_visible_in_tree():focus.grab_focus()
 _original_focus=null;_original_camera=null

func _frame() -> void:
 if not active or not is_instance_valid(camera):return
 var viewport_size:=get_viewport().get_visible_rect().size
 if viewport_size.x<1 or viewport_size.y<1:return
 toolbar.fit_to_window()
 var first:=Grid.point(game.world,section,Vector2i.ZERO)
 var last:=Grid.point(game.world,section,Graph.GRID-Vector2i.ONE)
 # Frame the external pump, valve and grid together; never recenter on
 # purchase. Both bounds move with actual F9 field displacement.
 var station:Vector3=Service.describe(game.world,section).seat
 var low:=first.min(last).min(station+Vector3(-.08,0,-.47))
 var high:=first.max(last).max(station+Vector3(.72,.4,.46))
 var center:=(low+high)*.5
 var span:Vector3=(high-low).abs()
 # Give the map its own region to the right of the tool shelf. Keep all
 # legal cells visible at 16:9, a short wide window and the minimum window.
 var shelf_width:=clampf(toolbar.canvas_bounds().end.x+22.*toolbar.scale.x,0.,viewport_size.x*.48)
 var usable_width:=maxf(1.,viewport_size.x-shelf_width)
 camera.size=maxf(4.0,maxf(span.z*1.18+1.45,(span.x*1.15+1.5)*viewport_size.y/usable_width))
 center.x-=shelf_width*.5*camera.size/viewport_size.y
 camera.look_at_from_position(center+Vector3(0,16.,2.0),center,Vector3.UP)

func set_tool(kind:String) -> void:
 if not active or kind not in ACTIONS:return
 if kind=="branch" and Farm.irrigation_network_state(section).get("supply",{}).is_empty():return
 action=kind
 _notice=""
 _refresh()

func _key_id(at:Vector2i) -> String:
 return "%d:%d"%[at.x,at.y]

func select_cell(at:Vector2i) -> void:
 if not active or at==cell:return
 cell=at;_notice=""
 _refresh()

func apply_cell(at:Vector2i) -> bool:
 if not active or at==NONE:return false
 cell=at
 var id:=_key_id(at)
 var quote:Dictionary=Farm.irrigation_network_quote(section,action,id)
 if not quote.get("ok",false):
  _notice=str(quote.get("reason","此处不可施工。"))
  _refresh()
  return false
 if not Farm.edit_irrigation_network(section,action,id):
  _notice="这次施工未保存，没有扣款。";_refresh()
  return false
 _notice={"pipe":"水管已铺设","nozzle":"喷头已安装","remove":"管件已拆除","branch":"分水方向已更新"}[action]
 _refresh()
 return true

func _survey_toggle(show_line:bool)->void:
 if is_instance_valid(buried_art):buried_art.set_enabled(show_line)

func _supply_action(kind:String)->void:
 if not active:return
 if kind=="install" and not Farm.irrigation_network_state(section).get("active",false):
  _notice="先铺第一段管道，再安装泵站。"
  _refresh()
  return
 if kind=="branch":
  set_tool("branch")
  return
 var ok:bool=Farm.irrigation.configure(section,kind)
 _notice="设备设置已保存。" if ok else "这次未能更改，没有扣款。"
 _refresh()

func _toggle_valve() -> void:
 if not active:return
 if not game.toggle_field_irrigation(section):
  _notice=str(Farm.irrigation_status(section).get("reason","水阀未改变。"))
 else:_notice="水阀已打开。" if Farm.irrigation_network_state(section).open else "水阀已关闭。"
 _refresh()

func _refresh_if_active() -> void:
 if active:_refresh()

func _refresh() -> void:
 var id:="" if cell==NONE else _key_id(cell)
 var quote:Dictionary={} if id.is_empty() else Farm.irrigation_network_quote(section,action,id)
 var net:Dictionary=Farm.irrigation_network_state(section)
 # Farm.changed also covers the clock and wallet. Identical snapshots must not
 # traverse the graph again, rebuild a mesh or simulate an actual work order.
 var snapshot:Array=[section,action,cell,net.active,net.open,net.pipes,net.nozzles,net.supply.get("gates",{}),bool(quote.get("ok",false))]
 if snapshot!=_diagnostic_key:
  _diagnostic_key=snapshot
  _diagnostic=Graph.diagnose_edit(net,cell,action,section,quote)
 if is_instance_valid(buried_art):buried_art.refresh(game.world,section,net)
 if is_instance_valid(route_art):route_art.refresh(game.world,section,id,_diagnostic,net)
 _paint_coverage(_diagnostic)
 if is_instance_valid(preview):
  if cell==NONE:preview.clear_preview()
  else:preview.set_preview(game.world,section,_survey_route(quote,net),bool(quote.get("ok",false)),action)
 toolbar.refresh(section,action,id,quote,_notice,_diagnostic,net)

# Ghost the exact adjoining couplings before purchase, without authoring a route
# for the player. Separated strokes never suggest diagonal or imaginary pipes.
func _survey_route(quote:Dictionary,net:Dictionary) -> Array:
 if action!="pipe" or not quote.get("ok",false):return [cell]
 var route:Array=[]
 for step:Vector2i in Graph.STEPS:
  var near_at:=cell+step
  var id:=_key_id(near_at)
  if id==Graph.SOURCE or id in net.pipes:
   if not route.is_empty():route.append(NONE)
   route.append(near_at);route.append(cell)
 return route if not route.is_empty() else [cell]

# Temporary chalk glyphs alongside the matching crop bed. Their shape carries
# the meaning even in grayscale: connected ring, broken X, projected + / −.
# No collisions, 3D labels, per-frame animation or persistent objects.
func _paint_coverage(d:Dictionary) -> void:
 if not is_instance_valid(coverage_marks):return
 var anchor:=Grid.point(game.world,section,Vector2i.ZERO)
 var marks:Array=[]
 for bed:int in range(section*Grid.Layout.PLOTS_PER_FIELD,(section+1)*Grid.Layout.PLOTS_PER_FIELD):
  var kind:=""
  if bed in d.gained:kind="gain"
  elif bed in d.lost:kind="lose"
  elif bed in d.before:kind="on"
  elif bed in d.disconnected_before:kind="off"
  if not kind.is_empty():marks.append([bed,kind])
 var key:Array=[section,anchor,marks]
 if key==_mark_key:return
 _mark_key=key
 if marks.is_empty():
  coverage_marks.mesh=null
  coverage_marks.hide()
  return
 var mesh:=ImmediateMesh.new()
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_coverage_ink)
 for marker:Array in marks:
  var local_id:int=int(marker[0])%Grid.Layout.PLOTS_PER_FIELD
  var center:=Vector2i(1+2*(local_id%3),1 if local_id<3 else 3)
  var p:=coverage_marks.to_local(Grid.point(game.world,section,center))+Vector3(.37,.18,0)
  var kind:String=marker[1]
  var color:Color={"on":Color("84e6d2"),"off":Color("efb272"),"gain":Color("93ffcf"),"lose":Color("ffab76")}[kind]
  var r:=.145
  if kind=="on":
   for edge:int in 16:
    var a:=Vector2.from_angle(TAU*edge/16.)*r
    var b:=Vector2.from_angle(TAU*(edge+1)/16.)*r
    _stroke(mesh,p+Vector3(a.x,0,a.y),p+Vector3(b.x,0,b.y),.038,color)
  elif kind=="off":
   for sign_x:float in [-1.,1.]:_stroke(mesh,p+Vector3(-r*sign_x,0,-r),p+Vector3(r*sign_x,0,r),.05,color)
  else:
   _stroke(mesh,p-Vector3.RIGHT*r,p+Vector3.RIGHT*r,.065,color)
   if kind=="gain":_stroke(mesh,p-Vector3.BACK*r,p+Vector3.BACK*r,.065,color)
 mesh.surface_end()
 coverage_marks.mesh=mesh
 coverage_marks.show()

func _over_toolbar(pos:Vector2) -> bool:
 return toolbar.is_visible_in_tree() and toolbar.canvas_bounds().has_point(pos)

func handle_input(event:InputEvent) -> bool:
 if not active:return false
 if toolbar.supply_menu.get_popup().visible:return false
 if event is InputEventMouseMotion:
  if _over_toolbar(event.position):
   select_cell(NONE)
   return false
  select_cell(Grid.pick(game.world,section,event.position))
  return true
 if event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_RIGHT:
   if event.pressed:close()
   return true
  if _over_toolbar(event.position):return false
  if event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
   var target:=Grid.pick(game.world,section,event.position)
   select_cell(target)
   if target!=NONE:
    get_viewport().gui_release_focus()
    apply_cell(target)
  return true
 if event is InputEventKey:
  if event.keycode in [KEY_TAB,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
   var focus:=get_viewport().gui_get_focus_owner()
   if event.keycode==KEY_TAB or (is_instance_valid(focus) and toolbar.is_ancestor_of(focus)):return false
  if event.pressed and not event.echo:
   match event.keycode:
    KEY_ESCAPE:close()
    KEY_1:set_tool("pipe")
    KEY_2:set_tool("nozzle")
    KEY_3:set_tool("remove")
    KEY_4:set_tool("branch")
    KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:apply_cell(cell)
    KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
     get_viewport().gui_release_focus()
     var offset:Vector2i={KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}[event.keycode]
     var previous:=Graph.position(Graph.SOURCE) if cell==NONE else cell
     select_cell((previous+offset).clamp(Vector2i.ZERO,Graph.GRID-Vector2i.ONE))
  return true
 return false

# One static batch of survey marks. A ring marks the fixed inlet, diamonds
# identify nozzle pads, and paired slashes mark crop footprints; not just colors.
func _build_survey() -> MeshInstance3D:
 var geo:=ImmediateMesh.new()
 var ink:=StandardMaterial3D.new()
 ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ink.vertex_color_use_as_albedo=true
 ink.cull_mode=BaseMaterial3D.CULL_DISABLED
 ink.no_depth_test=true
 ink.render_priority=1
 geo.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
 for y in Graph.GRID.y:
  for x in Graph.GRID.x:
   var at:=Vector2i(x,y)
   var p:=to_local(Grid.point(game.world,section,at))+Vector3.UP*.028
   var id:=_key_id(at)
   var base:=Color("b9b6a0")
   var is_source:=id==Graph.SOURCE
   var is_pad:=Graph.outlet_plot(section,id)>=0
   var span:=.095
   if not Graph.buildable(id) and not is_source:
    _stroke(geo,p+Vector3(-.08,0,-.08),p+Vector3(.08,0,.08),.012,Color("a59d87"))
    _stroke(geo,p+Vector3(-.08,0,.08),p+Vector3(.08,0,-.08),.012,Color("a59d87"))
   else:
    var count:=16 if is_source else 4
    if is_source:base=Color("44d9e6");span=.24
    elif is_pad:base=Color("b5ad7e");span=.122
    for i in count:
     var a:=Vector2.from_angle(TAU*i/count)
     var b:=Vector2.from_angle(TAU*(i+1)/count)
     _stroke(geo,p+Vector3(a.x,0,a.y)*span,p+Vector3(b.x,0,b.y)*span,.025 if is_source else .012,base)
    if is_source:
     _stroke(geo,p+Vector3(-span*.45,0,0),p+Vector3(span*.45,0,0),.028,base)
     _stroke(geo,p+Vector3(0,0,-span*.45),p+Vector3(0,0,span*.45),.028,base)
 geo.surface_end()
 var marks:=MeshInstance3D.new()
 marks.name="SurveyMarks"
 marks.mesh=geo
 marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return marks

func _stroke(geo:ImmediateMesh,a:Vector3,b:Vector3,width:float,color:Color) -> void:
 var side:=(b-a).cross(Vector3.UP).normalized()*width*.5
 for v:Vector3 in [a-side,a+side,b+side,b+side,b-side,a-side]:
  geo.surface_set_color(color)
  geo.surface_add_vertex(v)
