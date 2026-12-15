extends RefCounted

const Rules:=preload("res://scripts/homestead_buildings.gd")
const Contact:=preload("res://scripts/model_contact.gd")
const TOOLS:={"wood":"res://assets/homestead/axe_cc0.glb","stone":"res://assets/homestead/pick_cc0.glb"}
const PERFECT_SPAN:=.14

var field: Node3D
var panel: PanelContainer
var title: Label
var note: Label
var rail: ColorRect
var target_band: ColorRect
var cursor: ColorRect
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
 panel=hud.panel(hud.root,Vector2(407,108))
 panel.z_index=82
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
 panel.offset_left=-203.;panel.offset_right=204.
 panel.offset_top=-230.;panel.offset_bottom=-121.
 panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var layout:=VBoxContainer.new()
 layout.mouse_filter=Control.MOUSE_FILTER_IGNORE
 panel.add_child(layout)
 title=hud.text(layout,"",21)
 title.mouse_filter=Control.MOUSE_FILTER_IGNORE
 rail=ColorRect.new()
 rail.color=Color("e1d8bd")
 rail.custom_minimum_size.y=14.
 rail.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layout.add_child(rail)
 target_band=ColorRect.new()
 target_band.color=Color("88a67a")
 target_band.mouse_filter=Control.MOUSE_FILTER_IGNORE
 rail.add_child(target_band)
 cursor=ColorRect.new()
 cursor.color=Color("6c4932")
 cursor.mouse_filter=Control.MOUSE_FILTER_IGNORE
 rail.add_child(cursor)
 note=hud.text(layout,"",15)
 note.mouse_filter=Control.MOUSE_FILTER_IGNORE
 impact=AudioStreamPlayer.new()
 impact.volume_db=-15.
 player.add_child(impact)
 panel.hide()

func active() -> bool:
 return not _source.is_empty()

func start(source: String) -> void:
 if not Rules.GATHER_NODES.has(source) or Farm.paused or field._pending.is_valid() or is_instance_valid(field.held):return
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
 _feedback="等游标进入绿色区域，再按 E 或左键。"
 field.game.hud.toast.hide()
 panel.show()

func _pulse() -> float:
 return 1.-absf(2.*fposmod(_clock,1.)-1.)

func step(delta: float) -> void:
 for tool in _tools.values():
  tool.visible=field.action_left>0. and field.gesture=="resource_"+String(tool.name)
 if not active():return
 if field.airborne or field.game.hud.modal_open() or field.game.decorating.active or not field.can_reach(_target()):
  cancel()
  return
 _idle+=delta
 if _idle>13.:
  cancel()
  return
 _clock+=delta*float(Rules.GATHER_NODES[_source]["speed"])
 _swing_cooldown=maxf(0.,_swing_cooldown-delta)
 var width:=rail.size.x
 target_band.position=Vector2((_mark-PERFECT_SPAN*.5)*width,0.)
 target_band.size=Vector2(PERFECT_SPAN*width,rail.size.y)
 cursor.position=Vector2(_pulse()*width-2.,0.)
 cursor.size=Vector2(4.,rail.size.y)
 title.text="%s   ·   还需 %d 次 · 精准 %d"%[Rules.GATHER_NODES[_source]["name"],_remaining,_precision]
 note.text=_feedback

func hit() -> void:
 if not active() or Farm.paused or _swing_cooldown>0.:return
 if not field.can_reach(_target()):
  cancel()
  return
 _idle=0.
 _swing_cooldown=.42
 var perfect:=absf(_pulse()-_mark)<=PERFECT_SPAN*.5
 _precision+=int(perfect)
 _remaining-=1
 var spec: Dictionary=Rules.GATHER_NODES[_source]
 var material: String=spec["material"]
 _mark=.49+.15*cos(float(_remaining)*2.1)
 _feedback="精准！额外开出一份。继续找落点。" if perfect else "敲开一层。等游标进入绿色区域可多收一份。"
 field._face(_target())
 var tool:=_held_tool(material)
 if tool:tool.show()
 field._play("resource_"+material,.42)
 if not Farm.muted:
  impact.stream=preload("res://assets/audio/forge/chip.wav") if material=="stone" else preload("res://assets/audio/forge/strike.wav")
  impact.pitch_scale=(.78 if material=="wood" else 1.15)+(0.12 if perfect else 0.)
  impact.play()
 if _remaining==0:
  if Farm.construction.finish_gather(_source,_precision):
   cancel(false)
  else:
   _remaining=1
   _precision-=int(perfect)
   _feedback="材料还在原处。腾出库存后可以继续。"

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
