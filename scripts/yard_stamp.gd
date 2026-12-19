extends RefCounted

const Plans=preload("res://scripts/yard_plans.gd")
const Paving=preload("res://scripts/yard_paving.gd")
const Blueprint=preload("res://shaders/building_blueprint.gdshader")
var design:="walk"
var turn:=0
var pinned:=false
var anchor:=Vector2i.ZERO
var problem:=""
var _parts: Array[Node3D]=[]
var _floor: Node3D
var _outline:=ShaderMaterial.new()
var _paving:=Paving.new()
var _heights: Dictionary={}
var _search_id:=0
var searching:=false

func clear() -> void:
 cancel_search()
 for node in _parts:
  node.hide()
  node.queue_free()
 _parts.clear()
 if is_instance_valid(_floor):
  _floor.hide()
  _floor.queue_free()
 _floor=null
 _heights.clear()
 _paving=Paving.new()
 pinned=false
 problem=""

func cancel_search() -> void:
 _search_id+=1
 searching=false

# Try the open south meadow first. Spread checks across frames on crowded saves.
func suggest(ui: PanelContainer) -> void:
 if searching:return
 var yard: RefCounted=Farm.yard
 var wanted:=Plans.layout(yard,design,anchor,turn)
 var reason:=Plans.requirements(yard,wanted)
 if reason!="":ui.say(reason,true,true);return
 var spots: Array[Vector2i]=[]
 for z in [22,26,31,36,41,-20,-27,-35]:
  for x in [0,-6,6,-12,12,-18,18,-24,24]:
   spots.append(Vector2i(x,z))
 var start:=spots.find(anchor)+1 if pinned else 0
 var request:=_search_id
 var deadline:=Time.get_ticks_usec()+3000
 searching=true
 ui.say("正在寻找空地…")
 for i in spots.size():
  var cell: Vector2i=spots[(i+start)%spots.size()]
  if pinned and cell==anchor:continue
  if Plans.reason(yard,Plans.layout(yard,design,cell,turn))=="":
   pinned=true
   searching=false
   ui.focus(yard.center(cell),14. if design in Plans.SLOTS else (10. if design=="square" else 8.))
   preview(ui,cell,true)
   ui.catalog.refresh()
   return
  if Time.get_ticks_usec()>deadline:
   await ui.get_tree().process_frame
   if request!=_search_id or not is_instance_valid(ui):return
   deadline=Time.get_ticks_usec()+3000
 searching=false
 ui.say("附近没有找到其他空地。可以转向或手动选址。",true,true)

func display(on: bool) -> void:
 for node in _parts:node.visible=on
 if is_instance_valid(_floor):_floor.visible=on

func preview(ui: PanelContainer,cell: Vector2i,force: bool=false) -> void:
 display(true)
 if anchor==cell and not force and (is_instance_valid(_floor) or not _parts.is_empty()):return
 anchor=cell
 var plot:=Plans.layout(Farm.yard,design,cell,turn)
 problem=Plans.reason(Farm.yard,plot)
 var valid:=problem==""
 if _parts.is_empty():
  _outline.shader=Blueprint
  for item in plot.items:_parts.append(ui.game.decorating.model(item.key,true))
 _outline.set_shader_parameter("tint",ui.editor.BLUE if valid else ui.editor.RED)
 for i in _parts.size():
  var item: Dictionary=plot.items[i]
  var node:=_parts[i]
  node.position=ui.game.world.walk_position(Vector2(item.x,item.z))
  node.rotation.y=item.yaw
  for mesh in node.find_children("*","MeshInstance3D",true,false):
   mesh.material_overlay=null if valid else _outline
   mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if pinned and valid else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if is_instance_valid(_floor):
  _floor.hide()
  _floor.queue_free()
 _floor=null
 if plot.paths.is_empty():pass
 elif pinned and valid:_floor=_paving.build(ui.game.world,plot.paths)
 else:_floor=_paving.preview(ui.game.world,plot.paths,not valid,_heights)
 if _floor:ui.game.world.add_child(_floor)
 if not pinned and Time.get_ticks_msec()<ui._message_time:return
 if not valid:ui.say(problem,true)
 elif pinned:ui.say("已选址 · 可点击别处调整，确认后扣款。")
 else:ui.say("左键选址 · R 旋转 · 暂不扣款")
