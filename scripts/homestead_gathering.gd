extends RefCounted

const Rules:=preload("res://scripts/homestead_buildings.gd")
const Contact:=preload("res://scripts/model_contact.gd")
const TOOLS:={"wood":"res://assets/homestead/axe_cc0.glb","stone":"res://assets/homestead/pick_cc0.glb"}
const PERFECT_SPAN:=.14
const SWING_DURATION:=.42
const IDLE_LIMIT:=13.

# Both the moving pointer and the previous strike use coordinates on the same
# scale as hit(). Brackets remain legible without relying on the green fill.
class StrikeRail extends Control:
 var pos:=0.
 var mark:=0.
 var span:=0.
 var recovery:=0.
 var last_pos:=0.
 var last_center:=0.
 var stone:=false
 var can_score:=false
 var _track:=StyleBoxFlat.new()

 func _init() -> void:
  mouse_filter=Control.MOUSE_FILTER_IGNORE
  custom_minimum_size.y=30.
  _track.set_corner_radius_all(7)

 func _draw() -> void:
  var width:=size.x-12.
  if width<20.:return
  _track.bg_color=Color("c8d5d5") if stone else Color("e9d9b9")
  draw_style_box(_track,Rect2(6.,7.,width,14.))
  var ink:=Color("3e565e") if stone else Color("714929")
  for i in range(1,20):
   var x:=6.+width*i/20.
   draw_line(Vector2(x,9.),Vector2(x,17. if i%5==0 else 13.),Color(ink,.42),1.)
  var center:=6.+mark*width
  var half:=span*.5*width
  var fill:=Color("509564") if can_score else Color("86ad79")
  draw_rect(Rect2(center-half,7.,half*2.,14.),fill)
  for side in [-1.,1.]:
   var edge:=center+float(side)*half
   var inset:=edge-float(side)*5.
   draw_polyline(PackedVector2Array([Vector2(inset,5.),Vector2(edge,5.),Vector2(edge,23.),Vector2(inset,23.)]),Color("275b49"),2.,true)
  draw_line(Vector2(center,10.),Vector2(center,18.),Color("f1f5cc"),2.)
  if recovery>0.:
   var hit_x:=6.+last_pos*width
   var flash:=Color("267353") if absf(last_pos-last_center)<=span*.5 else ink
   draw_circle(Vector2(hit_x,14.),4.+8.*(1.-recovery),Color(flash,recovery),false,2.,true)
   draw_line(Vector2(6,28),Vector2(6.+width*(1.-recovery),28),ink,2.)
  var needle:=6.+pos*width
  var color:=ink if recovery<=0. else ink.lightened(.35)
  draw_line(Vector2(needle,5.),Vector2(needle,23.),Color("fff7e6"),7.)
  draw_line(Vector2(needle,5.),Vector2(needle,23.),color,4.)
  draw_colored_polygon(PackedVector2Array([Vector2(needle-6.,0.),Vector2(needle+6.,0.),Vector2(needle,8.)]),color)

var field: Node3D
var panel: PanelContainer
var title: Label
var note: Label
var rail: StrikeRail
var estimate: Label
var impact: AudioStreamPlayer
var _tools: Dictionary={}
var _source: String=""
var _clock:=0.
var _remaining:=0
var _precision:=0
var _mark:=.58
var _swing_cooldown:=0.
var _idle:=0.
var _feedback: String=""

func setup(player: Node3D) -> void:
 field=player
 var hud: CanvasLayer=player.game.hud
 panel=hud.panel(hud.root,Vector2(440,124))
 panel.name="GatherMeter"
 panel.z_index=82
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
 panel.offset_left=-220.;panel.offset_right=220.
 # Leave the toast lane free even when an event arrives mid-swing.
 panel.offset_top=-324.;panel.offset_bottom=-200.
 panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var layout:=VBoxContainer.new()
 layout.mouse_filter=Control.MOUSE_FILTER_IGNORE
 panel.add_child(layout)
 var header:=HBoxContainer.new()
 header.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layout.add_child(header)
 title=hud.text(header,"",20)
 title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 title.mouse_filter=Control.MOUSE_FILTER_IGNORE
 estimate=hud.text(header,"",16)
 estimate.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 estimate.mouse_filter=Control.MOUSE_FILTER_IGNORE
 rail=StrikeRail.new()
 rail.span=PERFECT_SPAN
 layout.add_child(rail)
 note=hud.text(layout,"",16)
 note.mouse_filter=Control.MOUSE_FILTER_IGNORE
 impact=AudioStreamPlayer.new()
 impact.volume_db=-15.
 player.add_child(impact)
 panel.hide()

func active() -> bool:
 return not _source.is_empty()

# The yard shares its south edge with the garden. Apply the same sightline
# check to buttons and pointer hits that the first-person reticle uses.
func _reachable(source: String) -> bool:
 return field.first_person.target.reachable(field.world.homestead.interaction(source))

func start(source: String) -> void:
 if not Rules.GATHER_NODES.has(source) or Farm.paused or field._pending.is_valid() or is_instance_valid(field.held):return
 if not _reachable(source):
  field.game.hud.show_toast("绕到材料旁边再采集。")
  return
 var spec: Dictionary=Rules.GATHER_NODES[source]
 var wait: float=Farm.construction.ready_in(source)
 if wait>0.:
  field.game.hud.show_toast("%s正在更新 · %d 秒"%[spec["name"],ceili(wait)])
  return
 _source=source
 _remaining=spec["hits"]
 _clock=0.
 _precision=0
 _swing_cooldown=0.
 _mark=.58
 _idle=0.
 rail.stone=spec["material"]=="stone"
 _feedback="指针落在绿框内，精准一次多收一份" if Farm.construction.stock(spec["material"])<9999 else "仓库已满，请先腾出空间"
 _update_yield()
 _update_meter()
 field.game.hud.toast.hide()
 panel.show()

func _pulse() -> float:
 return 1.-absf(2.*fposmod(_clock,1.)-1.)

func step(delta: float) -> void:
 for tool in _tools.values():
  tool.visible=field.action_left>0. and field.gesture=="resource_"+String(tool.name)
 if not active():return
 if field.airborne or field.game.hud.modal_open() or field.game.decorating.active or not _reachable(_source):
  cancel()
  return
 _idle+=delta
 if _idle>IDLE_LIMIT:
  cancel()
  return
 _clock+=delta*float(Rules.GATHER_NODES[_source]["speed"])
 _swing_cooldown=maxf(0.,_swing_cooldown-delta)
 _update_meter()

func _update_yield() -> void:
 var spec: Dictionary=Rules.GATHER_NODES[_source]
 var amount: int=Farm.construction.gather_amount(_source,_precision)
 title.text="%s  ·  余 %d 击"%[spec["name"],_remaining]
 estimate.text="精准 %d   预计%s ×%d"%[_precision,Rules.MATERIALS[spec["material"]]["name"],amount]
 estimate.add_theme_color_override("font_color",Color("33684c") if amount>0 else Color("a84430"))

func _update_meter() -> void:
 rail.mark=_mark
 rail.pos=_pulse()
 rail.recovery=_swing_cooldown/SWING_DURATION
 rail.can_score=_swing_cooldown<=0. and absf(rail.pos-_mark)<=PERFECT_SPAN*.5
 rail.queue_redraw()
 var instruction:="回手中" if _swing_cooldown>0. else "E / 左键"
 var detail:=_feedback if _idle<IDLE_LIMIT-3. else "再等 %d 秒将退出采集"%maxi(1,ceili(IDLE_LIMIT-_idle))
 note.text=instruction+"   ·   "+detail

func hit() -> void:
 if not active() or Farm.paused or _swing_cooldown>0.:return
 if not _reachable(_source):
  cancel()
  return
 _idle=0.
 _swing_cooldown=SWING_DURATION
 rail.last_pos=_pulse()
 rail.last_center=_mark
 var perfect:=absf(rail.last_pos-_mark)<=PERFECT_SPAN*.5
 _precision+=int(perfect)
 _remaining-=1
 var spec: Dictionary=Rules.GATHER_NODES[_source]
 var material: String=spec["material"]
 if _remaining>0:_mark=.49+.15*cos(float(_remaining)*2.1)
 _feedback="精准命中！继续瞄准绿框" if perfect else ("敲开一层，下一击瞄准绿框" if rail.stone else "劈开一截，下一击瞄准绿框")
 field._face(_target())
 var tool:=_held_tool(material)
 if tool:tool.show()
 field._play("resource_"+material,SWING_DURATION)
 if not Farm.muted:
  impact.stream=preload("res://assets/audio/forge/chip.wav") if material=="stone" else preload("res://assets/audio/forge/strike.wav")
  impact.pitch_scale=(.78 if material=="wood" else 1.15)+(0.12 if perfect else 0.)
  impact.play()
 if _remaining==0:
  if Farm.construction.finish_gather(_source,_precision):
   cancel(false)
   return
  _remaining=1
  _precision-=int(perfect)
  _feedback="仓库已满，请先腾出空间" if Farm.construction.stock(material)>=9999 else "未入库，请重试最后一击"
 _update_yield()
 _update_meter()

func _held_tool(material: String) -> Node3D:
 if _tools.has(material):return _tools[material]
 var anchor:=Node3D.new()
 anchor.name=material
 field.avatar.hands[1].add_child(anchor)
 var packed: PackedScene=load(TOOLS[material])
 var imported:=packed.instantiate() as Node3D
 anchor.add_child(imported)
 if material=="stone":imported.rotation.x=-PI*.5
 var box:=Contact.bounds(anchor)
 var scale_factor:=.57/maxf(.1,box.size.y)
 imported.scale=Vector3.ONE*scale_factor
 imported.position=-Vector3(box.get_center().x,box.position.y+box.size.y*.18,box.get_center().z)*scale_factor
 anchor.rotation.x=-.87
 _tools[material]=anchor
 return anchor

func _target() -> Vector3:
 return field.world.homestead.point(_source)

func cancel(hide_tools: bool=true) -> void:
 _source=""
 panel.hide()
 if hide_tools:
  for tool in _tools.values():tool.hide()
  if field.gesture.begins_with("resource_"):field.action_left=0.
