extends RefCounted

# Two clicks or one drag select an inclusive rectangle. The cyan ground
# overlay is disposable and never calls the road purchase path.
const Plans=preload("res://scripts/yard_plans.gd")
const Paving=preload("res://scripts/yard_paving.gd")
var slot:=""
var start:=Vector2i.ZERO
var end:=Vector2i.ZERO
var started:=false
var dragging:=false
var ready:=false
var draft: Dictionary={}
var _overlay: Node3D
var _samples: Dictionary={}

func reset() -> void:
 slot=""
 started=false
 dragging=false
 ready=false
 draft.clear()
 _samples.clear()
 _remove()

func _remove() -> void:
 if is_instance_valid(_overlay):
  _overlay.hide()
  _overlay.queue_free()
 _overlay=null

func press(ui: PanelContainer,at: Vector2i) -> void:
 if started and not ready:
  _update(ui,at)
  _finish(ui)
  return
 start=at
 started=true
 dragging=true
 ready=false
 draft={}
 _update(ui,at)
 ui.catalog.refresh()

func motion(ui: PanelContainer,screen: Vector2) -> void:
 if not started or ready or ui._cover(screen):return
 var p: Vector2=ui.editor._cursor_ground(screen)
 if p.is_finite():_update(ui,Farm.yard.cell(p))

func release(ui: PanelContainer,screen: Vector2) -> void:
 if not dragging:return
 dragging=false
 if ui._cover(screen):
  ui.cancel_action()
  return
 var p: Vector2=ui.editor._cursor_ground(screen)
 if not p.is_finite():
  ui.cancel_action()
  return
 _update(ui,Farm.yard.cell(p))
 if start!=end:_finish(ui)
 else:ui.say("已选起点，再点一次确定另一角。")

func _finish(ui: PanelContainer) -> void:
 ready=true
 dragging=false
 ui.catalog.refresh()
 if not draft.has("error"):ui.say("已圈选 · 确认保存后可在其他空地复建。")

func _update(ui: PanelContainer,at: Vector2i) -> void:
 if end==at and not draft.is_empty():return
 end=at
 _remove()
 draft=Plans.capture(Farm.yard,start,end)
 var size: Vector2i=(end-start).abs()+Vector2i.ONE
 if size.x<=Plans.SIDE and size.y<=Plans.SIDE:
  var grid: Dictionary={}
  var low:=start.min(end)
  for z in size.y:
   for x in size.x:grid[low+Vector2i(x,z)]="stone"
  _overlay=Paving.new().preview(ui.game.world,grid,draft.has("error"),_samples)
  ui.game.world.add_child(_overlay)
 if draft.has("error"):ui.say(draft.error,true)
 else:ui.say("%d × %d 格  ·  %d 格路面  ·  %d 件摆设"%[size.x,size.y,draft.tiles.size(),draft.items.size()])
