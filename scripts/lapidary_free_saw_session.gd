extends Node3D
## Physical J3 controls. Preview settings/pointer state are transient; only the
## domain receipt publishes saw progress, geometry changes, and child selection.
const Receipt=preload("res://scripts/lapidary_saw_receipt.gd")
const Supports=preload("res://scripts/lapidary_reveal_supports.gd")
const Simple=preload("res://scripts/lapidary_light_saw.gd")
const Rig := preload("res://scripts/lapidary_free_saw_rig.gd")
const PieceArt := preload("res://scripts/lapidary_free_piece_art.gd")
const OAK_AT := Vector3(.22,.8525,.02)
const ENTRY_AT := Vector3(.82,1.055,.45)
const ACTIONS := ["AngleMinus","AnglePlus","OffsetMinus","OffsetPlus","Clamp","Feed","PiecePrev","PieceNext","Exit"]
const CHECKPOINT := 125
const PAUSE_M := .22
var advanced_mode:=false
var preset:="Recommend"
var _fx_clock:=0.
var wet_fx:Node3D
var _saddles:Node3D
var _mate:MeshInstance3D
var _work_rest:=Transform3D.IDENTITY
var _reveal_tween:Tween
var checkpoint_seconds:=PAUSE_M
const LABELS := {
 "AngleMinus":"旋转 −15° · 按住 Shift 调倾角", "AnglePlus":"旋转 +15° · 按住 Shift 调倾角", "OffsetMinus":"偏移 −10 mm", "OffsetPlus":"偏移 +10 mm",
 "Clamp":"锁夹具 / 撤销尚未进给的一刀", "Feed":"按住进给 · 松手暂停", "PiecePrev":"切换上一工件", "PieceNext":"切换下一工件", "Exit":"离开工位"
}
var workshop:Node3D
var rig:Node3D
var eye:Camera3D
var entry:Node3D
var piece:MeshInstance3D
var field:Node3D
var angle_deg:=0.
var tilt_deg:=0.
var offset_m:=0.
var _eye_side:=0
var _feed_visual:=0.
var _feed_tween:Tween
var _previous_camera:Camera3D
var _mouse:=Input.MOUSE_MODE_VISIBLE
var _visible_before:Dictionary={}
var _view:Dictionary={}
var _piece_key:=""
var _active:=false
var _held_by:=""
var _clock:=0.
var _keyboard:=-1
var _note:=""
var _strip:CanvasLayer
var _status:Label

func install(owner:Node3D)->void:
 workshop=owner
 name="FreeSawSession"
 entry=Node3D.new()
 entry.name="FreeSawPhysicalEntry"
 entry.position=ENTRY_AT
 add_child(entry)
 var housing:=MeshInstance3D.new()
 var die:=BoxMesh.new();die.size=Vector3(.255,.132,.048)
 var dark:=StandardMaterial3D.new();dark.albedo_color=Color("35483f");dark.roughness=.53
 housing.mesh=die;housing.material_override=dark
 entry.add_child(housing)
 var plate:=Label3D.new()
 plate.text="自由切割";plate.font_size=29;plate.pixel_size=.0019
 plate.modulate=Color("f7dfac");plate.outline_size=3
 plate.position=Vector3(0,.005,.027);entry.add_child(plate)
 entry.hide()
 set_process(false)

func mark_owned(available:bool)->void:
 if is_instance_valid(entry):
  entry.visible=available and not _active

func entry_point()->Vector3:
 return entry.global_position if is_instance_valid(entry) else Vector3.INF

func is_open()->bool:
 return _active

func aim_point(action:String)->Vector3:
 return Rig.marker(rig,str(Simple.KEYS.get(action,action)) if not advanced_mode else action) if is_instance_valid(rig) else Vector3.INF

func points()->Dictionary:
 var result:Dictionary={}
 if is_instance_valid(rig):
  for action:String in _actions():
   result[action]=aim_point(action)
 return result

func open(player:Node3D)->bool:
 if _active or not workshop.placed or not player.first_person.active:
  return false
 if (not workshop.is_near(player.position) or (workshop.large_hall and not player.can_reach(entry_point(),player.REACH))) or is_instance_valid(workshop.desk_lens):
  return false
 _view=Farm.lapidary.saw_view()
 if not _view.get("enabled",false):
  return false
 field=player
 field.velocity=Vector2.ZERO
 field.prompt.hide()
 _active=true
 advanced_mode=false;preset="Recommend"
 checkpoint_seconds=float(Farm.lapidary.workshop_tool_profile().get("cut_checkpoint_s",PAUSE_M))
 _piece_key=""
 _held_by="";_clock=0.;_keyboard=-1
 angle_deg=0.;tilt_deg=0.;offset_m=0.;_eye_side=0;_feed_visual=0.
 _note=""
 _previous_camera=get_viewport().get_camera_3d()
 _mouse=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 for sibling in [workshop.live_piece,workshop.mineral_study,entry,workshop.get_node_or_null("IdleSawHousing"),(workshop.wheel if workshop.large_hall else null),
  workshop.get_node_or_null("AppraisalBase"),workshop.get_node_or_null("Velvet"),
  field.game.hud.control_hint,field.first_person._reticle]:
  if is_instance_valid(sibling):
   _visible_before[sibling]=sibling.visible
   sibling.hide()
 rig=Rig.mount(self)
 rig.position=OAK_AT
 wet_fx=Simple.wet_contact(rig);Simple.relabel(rig,false,preset)
 piece=MeshInstance3D.new();piece.name="ActiveCutWorkpiece"
 rig.add_child(piece)
 eye=Camera3D.new();eye.name="FreeSawFirstPerson";eye.near=.045;eye.fov=56.
 if is_instance_valid(_previous_camera):
  eye.cull_mask=_previous_camera.cull_mask
  eye.size=_previous_camera.size
 add_child(eye)
 _frame_tool()
 eye.make_current()
 if not get_viewport().size_changed.is_connected(_frame_tool):
  get_viewport().size_changed.connect(_frame_tool)
 var window:=get_window()
 if not window.focus_exited.is_connected(_focus_lost):window.focus_exited.connect(_focus_lost)
 _make_strip()
 _refresh(true,true)
 if _draft().is_empty():_preset("Recommend")
 set_process(true)
 return true

func _frame_tool()->void:
 if not is_instance_valid(eye):
  return
 var span:=get_viewport().get_visible_rect().size
 var compact:=span.y>0. and span.x/span.y<1.55
 eye.fov=58. if compact else 53.
 eye.look_at_from_position(to_global(OAK_AT+Vector3((.245 if workshop.large_hall else .050)+float(_eye_side)*.38,.618 if workshop.large_hall else .805,1.15)),
  to_global(OAK_AT+Vector3(.000,.145,.064)))

func close()->void:
 if not _active:
  return
 _stop_feed();_clear_reveal()
 if _feed_tween and _feed_tween.is_valid():_feed_tween.kill()
 _feed_tween=null
 set_process(false)
 _active=false
 for item in _visible_before:
  if is_instance_valid(item):
   item.visible=bool(_visible_before[item])
 _visible_before.clear()
 if get_viewport().size_changed.is_connected(_frame_tool):
  get_viewport().size_changed.disconnect(_frame_tool)
 if is_instance_valid(_previous_camera):
  _previous_camera.make_current()
 if is_instance_valid(eye):
  remove_child(eye);eye.queue_free();eye=null
 if is_instance_valid(rig):
  remove_child(rig);rig.queue_free();rig=null
 if is_instance_valid(_strip):
  remove_child(_strip);_strip.queue_free();_strip=null;_status=null
 piece=null
 var window:=get_window()
 if is_instance_valid(window) and window.focus_exited.is_connected(_focus_lost):window.focus_exited.disconnect(_focus_lost)
 if DisplayServer.get_name()!="headless" and is_instance_valid(window) and window.has_focus():
  Input.mouse_mode=_mouse
 if is_instance_valid(field):
  var walk=field.first_person
  if walk.active:
   if walk.can_walk(true):
    walk.sync_camera()
   else:
    walk.leave()
  field._update_prompt()
 field=null
 _previous_camera=null

func _make_strip()->void:
 _strip=CanvasLayer.new();_strip.layer=98
 add_child(_strip)
 var full:=Control.new();full.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _strip.add_child(full)
 full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var bar:=PanelContainer.new();bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
 full.add_child(bar)
 bar.anchor_left=.12;bar.anchor_right=.88;bar.anchor_top=1.;bar.anchor_bottom=1.
 bar.offset_top=-84.;bar.offset_bottom=-20.
 var style:=StyleBoxFlat.new();style.bg_color=Color("23332b");style.border_color=Color("c4c397")
 style.set_border_width_all(1);style.set_corner_radius_all(10)
 style.content_margin_left=10.;style.content_margin_right=10.
 bar.add_theme_stylebox_override("panel",style)
 _status=Label.new();_status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _status.add_theme_font_size_override("font_size",21)
 _status.add_theme_constant_override("line_spacing",2)
 _status.clip_text=true
 _status.add_theme_color_override("font_color",Color("fff2d2"))
 bar.add_child(_status)

func _plane_normal()->Vector3:
 var angle:=deg_to_rad(angle_deg)
 var tilt:=deg_to_rad(tilt_deg)
 return Vector3(cos(angle)*cos(tilt),sin(tilt),sin(angle)*cos(tilt)).normalized()

func _span()->Vector2:
 var lo:=INF;var hi:=-INF
 var n:=_plane_normal()
 var active:Dictionary=_view.get("active",{})
 for v:Vector3 in active.get("vertices",PackedVector3Array()):
  var d:=n.dot(v)
  lo=minf(lo,d);hi=maxf(hi,d)
 return Vector2(lo,hi)

func _check_offset(recenter:bool)->void:
 var span:=_span()
 if span.x>=span.y:
  return
 var margin:=minf(.012,(span.y-span.x)*.17)
 if recenter or offset_m<span.x+margin or offset_m>span.y-margin:
  offset_m=snappedf((span.x+span.y)*.5,.001)

func _draft()->Dictionary:
 return _view.get("draft",{})

func _refresh(reset:bool=false, snap:bool=true)->void:
 _view=Farm.lapidary.saw_view()
 if not _view.get("enabled",false):
  close()
  return
 var draft:=_draft()
 if draft.is_empty():
  _check_offset(reset)
 else:
  var plane:Vector3=draft.normal
  angle_deg=wrapf(rad_to_deg(atan2(plane.z,plane.x)),-180.,180.)
  tilt_deg=rad_to_deg(asin(clampf(plane.y,-1.,1.)))
  offset_m=float(draft.offset_m)
 var key:String="%s/%s"%[_view.specimen.id,_view.selected]
 if _piece_key!=key:
  _piece_key=key
  piece.mesh=PieceArt.mesh(_view.active,int(_view.specimen.seed),str(_view.lot))
  piece.position=Vector3(0,Rig.DECK_TOP-piece.get_aabb().position.y,0)
 var progress:float=float(draft.get("progress_q",0))/1000.
 if _feed_tween and _feed_tween.is_valid():_feed_tween.kill()
 _feed_tween=null
 if snap or is_equal_approx(_feed_visual,progress) or DisplayServer.accessibility_should_reduce_animation()==1:
  _draw_feed(progress)
 else:
  _feed_tween=create_tween()
  _feed_tween.tween_method(_draw_feed,_feed_visual,progress,.13)
 _report()

func _draw_feed(value:float)->void:
 _feed_visual=value
 _show_pose()

func _show_pose()->void:
 if not is_instance_valid(rig) or not is_instance_valid(piece) or piece.mesh==null:
  return
 var draft:=_draft()
 var face:Vector3=draft.get("normal",_plane_normal())
 Rig.set_pose(rig,face,offset_m,_feed_visual,not draft.is_empty(),piece.position,piece.get_aabb(),_view.active.get("vertices",PackedVector3Array()))

func _clear_reveal()->void:
 if is_instance_valid(_saddles):
  _saddles.get_parent().remove_child(_saddles);_saddles.queue_free();_saddles=null
 if _reveal_tween and _reveal_tween.is_valid():_reveal_tween.kill()
 _reveal_tween=null
 if is_instance_valid(_mate):
  _mate.get_parent().remove_child(_mate);_mate.queue_free();_mate=null
  if is_instance_valid(piece):
   piece.transform=_work_rest
   _show_pose()

func _reveal_cut(source_origin:Vector3)->void:
 if advanced_mode or not is_instance_valid(piece) or _view.history.is_empty():return
 var event:Dictionary=_view.history.back()
 var selected:String=_view.selected
 if not (selected in [event.negative,event.positive]):return
 var peer:String=event.positive if selected==event.negative else event.negative
 if not _view.pieces.has(peer):return
 _work_rest=piece.transform
 var raw:Dictionary=_view.pieces[peer]
 _mate=MeshInstance3D.new();_mate.name="CompanionCut";rig.add_child(_mate)
 _mate.mesh=PieceArt.mesh(raw,int(_view.specimen.seed),str(_view.lot))
 _mate.set_meta("workpiece_id",peer)
 piece.set_meta("workpiece_id",selected)
 var n:Vector3=Receipt.normal_of(event)
 var front:=n if selected==event.negative else -n
 # Roll the true cut normals toward the work lamp and the viewer, without
 # changing either stone's local-coordinate geometry, labels or receipt.
 var a:=Simple.display_pose(_view.active.vertices,front,-1.)
 var b:=Simple.display_pose(raw.vertices,-front,1.)
 var home:=Transform3D(Basis.IDENTITY,source_origin)
 var saddle:Node3D=null
 if int(_view.active.get("geometry_version",1))==5:
  _saddles=Supports.install(rig,[[a,_view.active],[b,raw]])
  saddle=_saddles
 var apply:=func(t:float)->void:
  var move:=t
  if is_instance_valid(saddle):
   Rig.set_receiving_park(rig,smoothstep(0.,.67,t))
   move=smoothstep(.38,1.,t)
   saddle.scale.y=maxf(.0001,smoothstep(.79,1.,t))
  piece.transform=Simple.deck_pose(home,a,move,_view.active.vertices)
  _mate.transform=Simple.deck_pose(home,b,move,raw.vertices)
 if DisplayServer.accessibility_should_reduce_animation()==1:apply.call(1.)
 else:
  apply.call(0.)
  _reveal_tween=create_tween()
  _reveal_tween.tween_method(apply,0.,1.,.47).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _actions()->Array:
 return ACTIONS if advanced_mode else Simple.ACTIONS

func _preset(which:String)->void:
 if not _draft().is_empty():
  _note="上次进给已保留；本刀完成后可换方向。"
  _report();return
 var active:Dictionary=_view.get("active",{})
 var plan:=Simple.choose_plane(which,active)
 if not plan.is_finite():
  _note="这条预设线无法留下两个完整切件；请换方向或用精调。"
  _report();return
 preset=which;angle_deg=plan.x;tilt_deg=0.;offset_m=plan.z
 Simple.relabel(rig,false,preset);_show_pose();_report()

func _switch_mode()->void:
 _clear_reveal()
 _stop_feed();_keyboard=-1;_note="";advanced_mode=not advanced_mode
 Simple.relabel(rig,advanced_mode,preset)
 if not advanced_mode and _draft().is_empty():_preset(preset)
 _report()

func _on_stone(screen:Vector2)->bool:
 if not is_instance_valid(piece) or piece.mesh==null:return false
 var tr:=piece.global_transform.affine_inverse()
 return piece.get_aabb().intersects_ray(tr*eye.project_ray_origin(screen),tr.basis*eye.project_ray_normal(screen))!=null

func _stop_feed()->void:
 _fx_clock=0.
 if is_instance_valid(wet_fx):wet_fx.hide()
 _held_by=""
 _clock=0.

func _focus_lost()->void:
 if _held_by.is_empty():return
 _stop_feed()
 _note="窗口失去焦点，已保留最近存盘的进给位置"
 _report()

func _process(delta:float)->void:
 if not _active:
  return
 if not is_instance_valid(field) or not field.active or not field.first_person.active or field.game.hud.modal_open() or Farm.paused:
  close()
  return
 var window:=get_window()
 if not field.game.qa_mode and (not is_instance_valid(window) or not window.has_focus()):
  _focus_lost()
  return
 if _held_by.is_empty():
  return
 var draft:=_draft()
 if draft.is_empty():
  _stop_feed()
  return
 if is_instance_valid(wet_fx):
  _fx_clock-=minf(delta,.1)
  if _fx_clock<=0.:
   _fx_clock=.067
   var head:=rig.get_node("BladeHead") as Node3D
   var p:=Simple.touch_point(piece,head,_view.active)
   wet_fx.visible=p.is_finite()
   if p.is_finite():wet_fx.position=p
  if wet_fx.visible and DisplayServer.accessibility_should_reduce_animation()!=1:
   var t:=float(Time.get_ticks_msec())*.001
   wet_fx.rotation.y=sin(t*18.)*.17
   var grit:=wet_fx.get_node_or_null("StoneDust") as MeshInstance3D
   if grit:grit.position=Vector3(.004*sin(t*19.),.008*sin(t*27.),.002*sin(t*15.))
 _clock+=minf(delta,.1)
 if _clock<checkpoint_seconds:
  return
 _clock-=checkpoint_seconds
 var source_origin:=piece.position
 var target:=mini(1000,int(draft.progress_q)+CHECKPOINT)
 if not Farm.lapidary.saw_advance(int(draft.token),target):
  _stop_feed()
  _note=Farm.lapidary.reason
  _refresh()
  return
 if target>=1000:
  _stop_feed()
  if not Farm.paused and not Farm.muted and DisplayServer.get_name()!='headless':
   var sound:=AudioStreamPlayer3D.new();rig.add_child(sound);sound.stream=preload("res://assets/audio/harvest_soft.wav");sound.volume_db=-19.;sound.pitch_scale=1.42;sound.finished.connect(sound.queue_free);sound.play()
  _note="这一刀已存盘 · 两块工件可分别选择"
 _refresh(target>=1000,target>=1000)
 if target>=1000 and not advanced_mode and is_instance_valid(piece) and _draft().is_empty():
  _preset(preset);_reveal_cut(source_origin)

func handle_input(event:InputEvent)->bool:
 if not _active:
  return false
 if event is InputEventKey:
  if not event.pressed:
   if event.keycode in [KEY_E,KEY_ENTER,KEY_KP_ENTER] and _held_by=="key":
    _stop_feed();_report()
   return true
  if event.echo:
   return true
  match event.keycode:
   KEY_F2:_switch_mode()
   KEY_1,KEY_2,KEY_3:
    if not advanced_mode:_action(["Recommend","Along","Across"][event.keycode-KEY_1],"key")
   KEY_ESCAPE:close()
   KEY_Q,KEY_R:
    _eye_side=clampi(_eye_side+(-1 if event.keycode==KEY_Q else 1),-1,1)
    _frame_tool()
   KEY_TAB:
    if _keyboard<0:
     _keyboard=_actions().size()-1 if event.shift_pressed else 0
    else:
     _keyboard=posmod(_keyboard+(-1 if event.shift_pressed else 1),_actions().size())
    _report()
   KEY_E,KEY_ENTER,KEY_KP_ENTER:
    if _keyboard>=0:
     _action(_actions()[_keyboard],"key",event.shift_pressed)
    elif not advanced_mode:_action("Feed","key")
  return true
 if event is InputEventMouseMotion:
  if advanced_mode and _held_by=="mouse" and _target(event.position)!="Feed":
   _stop_feed();_report()
  elif _held_by.is_empty():
   _report(_target(event.position))
  return true
 if event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed:
    _keyboard=-1
    var action:=_target(event.position)
    if action.is_empty() and not advanced_mode and _on_stone(event.position):action="Feed"
    if not action.is_empty():
     _action(action,"mouse",event.shift_pressed)
   elif _held_by=="mouse":
    _stop_feed();_report()
  return true
 return false

func _target(screen:Vector2)->String:
 if not is_instance_valid(eye) or not is_instance_valid(rig):
  return ""
 var origin:=eye.project_ray_origin(screen)
 var direction:=eye.project_ray_normal(screen)
 var best:=""
 var along:=INF
 var controls:Dictionary=rig.get_meta("controls")
 for action:String in _actions():
  var anchor:Node3D=controls.get(action if advanced_mode else Simple.KEYS[action])
  if not is_instance_valid(anchor):
   continue
  var half:Vector3=anchor.get_meta("j3_saw_hit_half")
  var frame:=anchor.global_transform.affine_inverse()
  var hit:Variant=AABB(-half,half*2.).intersects_ray(frame*origin,frame.basis*direction)
  if hit!=null:
   var distance:=origin.distance_squared_to(anchor.global_transform*Vector3(hit))
   if distance<along:
    along=distance;best=action
 return best

func _action(id:String,by:String,shift:bool=false)->void:
 if id=="Exit":
  close();return
 if id=="Mode":_switch_mode();return
 if not _held_by.is_empty():
  return
 _note=""
 _clear_reveal()
 if not advanced_mode and id in ["Recommend","Along","Across"]:_preset(id);return
 var draft:=_draft()
 if id=="Clamp":
  if draft.is_empty():
   if int(_view.get("remaining",1))<=0:
    _note="已到本轮连续切割上限，可查看各块已完成工件"
   elif not Farm.lapidary.saw_prepare(_plane_normal(),offset_m):
    _note=Farm.lapidary.reason
  elif int(draft.progress_q)==0:
   if not Farm.lapidary.saw_cancel(int(draft.token)):
    _note=Farm.lapidary.reason
  else:
   _note="已进给，当前切面已固定 · 可松手继续"
  _refresh()
  return
 if id=="Feed":
  if draft.is_empty() and not advanced_mode:
   if not Farm.lapidary.saw_prepare(_plane_normal(),offset_m):
    _note=Farm.lapidary.reason;_report(id);return
   _refresh();draft=_draft()
  if draft.is_empty():
   _note="先调整切面并锁紧夹具"
  else:
   _held_by=by
   _clock=0.
  _report(id)
  return
 if not draft.is_empty():
  _note="夹具已锁定：未进给可再按夹具解除；已进给需先完成这一刀"
  _report(id);return
 match id:
  "AngleMinus","AnglePlus":
   var step:float=-15. if id=="AngleMinus" else 15.
   if shift:tilt_deg=clampf(tilt_deg+step,-30.,30.)
   else:angle_deg=wrapf(angle_deg+step,-180.,180.)
   _check_offset(false)
  "OffsetMinus","OffsetPlus":
   var span:=_span()
   var margin:=minf(.012,(span.y-span.x)*.17)
   if span.x<span.y:
    offset_m=clampf(snappedf(offset_m+(-.010 if id=="OffsetMinus" else .010),.001),span.x+margin,span.y-margin)
  "PiecePrev","PieceNext":
   var ids:Array=_view.pieces.keys();ids.sort()
   if ids.size()>1:
    var now:=ids.find(_view.selected)
    var choice:String=ids[posmod(now+(-1 if id=="PiecePrev" else 1),ids.size())]
    if not Farm.lapidary.saw_select(choice):
     _note=Farm.lapidary.reason
    _refresh(true)
    if not advanced_mode:_preset(preset)
    return
   _note="还没有可以切换的第二块工件"
 _show_pose();_report(id)

func _report(hover:String="")->void:
 if not is_instance_valid(_status):
  return
 var draft:=_draft()
 var progress:=int(draft.get("progress_q",0))
 if not advanced_mode:
  var what:=str(Simple.LABELS.get(preset,"推荐")) if draft.is_empty() else "已固定切线"
  var hint:="按住石料或进给键切割，松开暂停 · F2 精调"
  if not _held_by.is_empty():hint="锯片正在自动进给 · 松开暂停"
  elif not _note.is_empty():hint=_note
  elif _keyboard>=0:hint=str(Simple.LABELS[_actions()[_keyboard]])+" · E 或 Enter"
  elif not hover.is_empty():hint=str(Simple.LABELS.get(hover,""))+" · "+hint
  _status.text="%s · 已存 %d%% · 切件 %d 块\n%s"%[what,roundi(progress/10.),_view.get("pieces",{}).size(),hint]
  return
 var common:="旋转 %d° / 倾角 %d° / 偏移 %d mm    ·    已存 %d%%    ·    工件 %d 件"%[
  roundi(angle_deg),roundi(tilt_deg),roundi(offset_m*1000.),roundi(progress/10.),_view.get("pieces",{}).size()]
 var hint:="调角、调距 → 锁夹 → 按住进给 · Q/R 侧看 · Esc 离台"
 if not draft.is_empty():
  hint="已锁夹具 · 按住进给；松手保留最近存盘处"
 if not _held_by.is_empty():
  hint="进给中 · 显示已存盘进度"
 elif not _note.is_empty():
  hint=_note
 elif _keyboard>=0:
  hint=LABELS[ACTIONS[_keyboard]]+" · E 或 Enter"
 elif not hover.is_empty():
  hint=LABELS[hover]
 _status.text=common+"\n"+hint
