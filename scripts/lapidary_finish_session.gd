extends Node3D
## First person control of the actual owned J3 workpiece. Finishing receipts are
## authoritative. Placement only transforms the presentation, never source vertices.
const Rig := preload("res://scripts/lapidary_finish_rig.gd")
const PieceArt := preload("res://scripts/lapidary_free_piece_art.gd")
const Geometry := preload("res://scripts/lapidary_finish_geometry.gd")
const OAK_AT := Vector3(.22,.8525,.02)
const ENTRY_AT := Vector3(.46,1.054,.45)
const RIG_LIGHT_MASK := 1 << 18
const FacetReading:=preload("res://scripts/lapidary_facet_reading.gd")
const GAME_FONT=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
const LIGHT_ACTIONS:=["Coarse","Fine","Polish","Inspect","Lamp","Mode","Exit"]
# Relative workshop resistance in play time; not Mohs values or an assay.
const WORK_RESISTANCE:={"dew":1.07,"apricot":.91,"violet":1.15}
const PASS_TIME:={"coarse":1.,"fine":.90,"polish":.77}
const STEP := 125
const INTERVAL := .24
var checkpoint_seconds:=INTERVAL
const ACTIONS := ["PiecePrev","PieceNext","FacePrev","FaceNext","Prepare","Feed","Lamp","Inspect","Exit"]
const STEPS := {"coarse":"粗磨","fine":"细磨","polish":"抛光","inspect":"待鉴定","complete":"鉴定完成"}
const LABELS := {"Coarse":"按住粗磨 · 找平切面","Fine":"按住细磨 · 收细纹理","Polish":"按住抛光 · 提亮切面",
 "Stone":"按住工件，使用当前磨盘","Mode":"专业模式：手动选工件和切面 · F2 返回","PiecePrev":"上一工件","PieceNext":"下一工件","FacePrev":"上一个真实切面","FaceNext":"下一个真实切面",
 "Prepare":"定位当前切面并准备磨盘","Feed":"按住磨盘进给 · 松开停机","Lamp":"切换斜光",
 "Inspect":"观察实际切面 / 鉴定","Exit":"离开工位"}

var workshop:Node3D
var entry:Node3D
var rig:Node3D
var eye:Camera3D
var piece:MeshInstance3D
var field:Node3D
var view:Dictionary={}
var face_index:=-1
var viewing:=false
var lamp:=false
var _available:=false
var _active:=false
var _previous:Camera3D
var _mouse:=Input.MOUSE_MODE_VISIBLE
var _visible_before:Dictionary={}
var simple_mode:=true
var observation:Dictionary={}
var _held_action:=""
var _present_certificate:=false
var _from_loupe:=false
var _held:=""
var _clock:=0.
var _key_cursor:=-1
var _note:=""
var _mesh_key:=""
var _bar:CanvasLayer
var _status:Label
var _certificate:Node3D
var _certificate_line:Label3D
var _certificate_key:=""
# Hold RMB over a V5 cut to look along its real facet under the bench lamp.
# Releasing always restores the normal view/action targets; no saved mutation.
var _study:=false
var _orbit:=Vector2.ZERO
var _contact:=0.
var _contact_reaching:=false
var _spin:=0.

func install(owner:Node3D)->void:
 workshop=owner
 name="FinishingSession"
 entry=Node3D.new();entry.name="FinishingPhysicalEntry";entry.position=ENTRY_AT;add_child(entry)
 var dark:=StandardMaterial3D.new();dark.albedo_color=Color("59553d");dark.roughness=.64
 _box(entry,Vector3(.25,.061,.044),Vector3.ZERO,dark)
 _label(entry,"磨抛鉴定",Vector3(0,0,.024),.0018,24,Color("ffe4a9"))
 entry.hide()
 set_process(false)

func mark_ready(available:bool)->void:
 _available=available
 if is_instance_valid(entry):
  entry.visible=available and not _active

func entry_point()->Vector3:
 return entry.global_position if is_instance_valid(entry) else Vector3.INF

func is_open()->bool:
 return _active

func aim_point(action:String)->Vector3:
 return Rig.marker(rig,action) if is_instance_valid(rig) else Vector3.INF

func _actions()->Array:return LIGHT_ACTIONS if simple_mode else ACTIONS

func set_simple_mode(enabled:bool)->void:
 _stop_feed()
 simple_mode=enabled;_key_cursor=-1;_note=""
 if is_instance_valid(rig):
  Rig.set_guided(rig,enabled)
  _sync(true)

func points()->Dictionary:
 var result:Dictionary={}
 if is_instance_valid(rig):
  for action:String in _actions():result[action]=aim_point(action)
 return result

func open(player:Node3D,appraise:bool=false)->bool:
 if _active or not _available or not workshop.placed or not player.first_person.active or workshop.free_saw.is_open():
  return false
 var station_point:Vector3=workshop.appraisal_entry_point() if appraise else entry_point()
 if not workshop.is_near(player.position) or not player.can_reach(station_point,player.REACH) or is_instance_valid(workshop.desk_lens):
  return false
 view=Farm.lapidary.finish_view()
 if not view.get("enabled",false):return false
 field=player
 field.velocity=Vector2.ZERO
 field.prompt.hide()
 _active=true
 checkpoint_seconds=float(Farm.lapidary.workshop_tool_profile().get("finish_checkpoint_s",INTERVAL))
 face_index=-1
 _from_loupe=appraise
 viewing=appraise;lamp=appraise;simple_mode=true;observation={};_present_certificate=false
 _held="";_clock=0.;_key_cursor=-1;_note="";_mesh_key="";_certificate_key=""
 _contact=0.;_contact_reaching=false;_spin=0.;_pose_key="";_study=false;_orbit=Vector2.ZERO
 _previous=get_viewport().get_camera_3d()
 _mouse=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 for sibling in [workshop.get_node_or_null("IdleFinishingTools"),workshop.appraisal_tab,workshop.live_piece,workshop.mineral_study,entry,workshop.free_saw.entry,
  workshop.get_node_or_null("AppraisalBase"),workshop.get_node_or_null("Velvet"),
  field.game.hud.control_hint,field.first_person._reticle]:
  if is_instance_valid(sibling):
   _visible_before[sibling]=sibling.visible;sibling.hide()
 rig=Rig.mount(self,true,Rig.HALL_APPRAISAL_OFFSET if workshop.large_hall else 0.);rig.position=OAK_AT
 piece=MeshInstance3D.new();piece.name="FinishingWorkpiece";piece.layers|=RIG_LIGHT_MASK;rig.add_child(piece)
 eye=Camera3D.new();eye.name="FinishingFirstPerson";eye.near=.045
 if is_instance_valid(_previous):
  eye.cull_mask=_previous.cull_mask|RIG_LIGHT_MASK
  eye.size=_previous.size
 add_child(eye)
 eye.make_current()
 get_viewport().size_changed.connect(_frame)
 var window:=get_window()
 window.focus_exited.connect(_focus_lost)
 _make_bar()
 _make_certificate()
 _sync(true)
 set_process(true)
 return true

func _frame()->void:
 if not is_instance_valid(eye):return
 var size:=get_viewport().get_visible_rect().size
 var compact:=size.y>0. and size.x/size.y<1.55
 eye.fov=56. if compact else 50.
 var from:=Vector3(.05,.805,1.22)
 var to:=Vector3(.005,.145,.049)
 if viewing:
  from=Vector3(.255,.717,.993)
  to=Vector3(.125,.204,.076)
  eye.fov=58. if compact else 52.
  if workshop.large_hall:
   # Keep the loupe/keypad in frame together; the grinder stays fixed.
   from.x+=.26;to.x+=.25
   if _from_loupe:
    # Entering at D frames the actual finished facet, not the old C wheel.
    # A mild shift keeps the same visible action buttons even on narrow windows.
    from.x+=.105;to.x+=.12
 if workshop.large_hall:from.y-=.22
 if _study and is_instance_valid(piece) and piece.mesh!=null:
  var target:=piece.to_global(piece.get_aabb().get_center())
  var heading:=Vector3(sin(_orbit.x)*cos(_orbit.y),sin(_orbit.y),cos(_orbit.x)*cos(_orbit.y))
  var distance:=clampf(piece.get_aabb().size.length()*1.67,.33,.70)
  eye.fov=42.
  eye.look_at_from_position(target+rig.global_basis*heading*distance,target)
  return
 eye.look_at_from_position(to_global(OAK_AT+from),to_global(OAK_AT+to))

func close()->void:
 if not _active:return
 _stop_feed()
 _active=false;set_process(false)
 for sibling in _visible_before:
  if is_instance_valid(sibling):sibling.visible=bool(_visible_before[sibling])
 _visible_before.clear()
 mark_ready(_available)
 if is_instance_valid(workshop):workshop._sync()
 var window:=get_window()
 if get_viewport().size_changed.is_connected(_frame):get_viewport().size_changed.disconnect(_frame)
 if is_instance_valid(window) and window.focus_exited.is_connected(_focus_lost):window.focus_exited.disconnect(_focus_lost)
 if is_instance_valid(_previous):_previous.make_current()
 for child in [eye,rig,_bar]:
  if is_instance_valid(child):remove_child(child);child.queue_free()
 eye=null;rig=null;piece=null;_bar=null;_status=null;_certificate=null;_certificate_line=null
 if DisplayServer.get_name()!="headless" and is_instance_valid(window) and window.has_focus():
  Input.mouse_mode=_mouse
 if is_instance_valid(field):
  var walk=field.first_person
  if walk.active:
   if walk.can_walk(true):walk.sync_camera()
   else:walk.leave()
  field._update_prompt()
 field=null;_previous=null

func _sync(reset:bool=false)->void:
 view=Farm.lapidary.finish_view()
 if not view.get("enabled",false):
  close();return
 var selected_faces:Array=view.get("faces",[])
 var indexed:int=int(view.get("face",-1))
 if int(view.get("draft",{}).get("face_index",-1))>=0:indexed=int(view.draft.face_index)
 if indexed>=0:
  face_index=indexed
 elif reset or face_index<0 or face_index>=selected_faces.size():
  face_index=0 if not selected_faces.is_empty() else -1
  if simple_mode:
   for i in selected_faces.size():
    if float(selected_faces[i].area_m2)>float(selected_faces[face_index].area_m2):face_index=i
 var key:String="%s/%s/%d"%[view.specimen.id,view.selected,view.history.size()]
 if key!=_mesh_key:
  _mesh_key=key
  piece.mesh=PieceArt.mesh(view.active,int(view.specimen.seed),str(view.lot),view.get("facet",{}))
 # PieceArt creates a separate material just for the actual worked plane.
 # No shared stone/preview or sibling shader uniform is ever edited.
 var work:=piece.mesh as ArrayMesh
 if work!=null and str(view.stage)=="polish":
  var idx:=work.surface_find_by_name("FinishedFacet")
  if idx>=0:
   var local_mat:=work.surface_get_material(idx) as ShaderMaterial
   if local_mat:local_mat.set_shader_parameter("finish_progress",float(view.get("draft",{}).get("progress_q",0))*.001)
 _pose()
 _frame()
 _show_certificate()
 _report()

func _descriptor()->Dictionary:
 var list:Array=view.get("faces",[])
 if face_index>=0 and face_index<list.size():return list[face_index]
 return {}

func _axes(n:Vector3)->Basis:
 var side:=Vector3.RIGHT-n*n.x
 if side.length_squared()<.001:side=Vector3.FORWARD-n*n.dot(Vector3.FORWARD)
 side=side.normalized()
 return Basis(side,n.cross(side).normalized(),n)

func _center(data:Dictionary,f:Dictionary)->Vector3:
 # The weighted center of the chosen physical facet, not the closest point
 # to the stone origin (which may lie outside a small irregular cut facet).
 var vertices:PackedVector3Array=data.get("vertices",PackedVector3Array())
 var indices:PackedInt32Array=data.get("indices",PackedInt32Array())
 var tags:PackedInt32Array=data.get("surfaces",PackedInt32Array())
 var n:Vector3=f.normal
 var offset:float=f.offset_m
 var moment:=Vector3.ZERO
 var area:=0.
 for i in tags.size():
  if tags[i]!=1:continue
  var a:=vertices[indices[3*i]]
  var b:=vertices[indices[3*i+1]]
  var c:=vertices[indices[3*i+2]]
  var k:=(c-a).cross(b-a)
  if k.length_squared()<1.e-22 or k.normalized().dot(n)<.999:
   continue
  if maxf(absf(n.dot(a)-offset),maxf(absf(n.dot(b)-offset),absf(n.dot(c)-offset)))>.00008:
   continue
  var double_area:=k.length()
  moment+=(a+b+c)*(double_area/3.)
  area+=double_area
 return moment/area if area>0. else n*offset

var _pose_key:=""
var _cached_center:=Vector3.ZERO
var _cached_basis:=Basis.IDENTITY
var _cached_bottom:=0.
var _cached_foot:=Vector2.ZERO
func _pose() -> void:
 if not is_instance_valid(rig) or not is_instance_valid(piece) or piece.mesh==null:
  return
 var fac:=_descriptor()
 if fac.is_empty():return
 var stage:String=view.stage
 var draft:Dictionary=view.get("draft",{})
 var rest:=viewing or stage in ["inspect","complete"]
 var normal:Vector3=Rig.INSPECT_NORMAL if rest else Vector3.DOWN
 var key:="%s:%s:%s"%[_mesh_key,fac.key,str(rest)]
 if key!=_pose_key:
  # At a hand-sized working distance the old inspection beam clipped a freshly polished V4 facet.
  var light:=rig.get_node("RakingFixture/ShadePivot/RakingLamp") as SpotLight3D
  var modern:=int(view.active.get("geometry_version",1)) in [4,5]
  light.light_energy=.17 if modern else .88
  var final_jade:=modern and stage in ["inspect","complete"]
  light.light_specular=(.020 if final_jade else .24) if modern else .85
  # The existing 88 mm diffuser is not a point source. The engine's actual
  # light controls the moving reflection; never paint a highlight into jade.
  light.light_size=(.022 if final_jade else .038) if modern else 0.
  if final_jade and int(view.active.get("geometry_version",1))==5:
   light.light_specular=.031
   light.light_size=.019
  _pose_key=key
  _cached_center=_center(view.active,fac)
  _cached_basis=_axes(normal)*_axes(Vector3(fac.normal)).transposed()
  _cached_bottom=INF
  var foot:=Vector3.ZERO
  for v:Vector3 in view.active.vertices:
   var offset:=_cached_basis*(v-_cached_center)
   if offset.y<_cached_bottom:
    _cached_bottom=offset.y;foot=offset
  _cached_foot=Vector2(foot.x,foot.z)
 piece.basis=_cached_basis
 var loc:Vector3=Rig.inspect_local(rig) if rest else Rig.PROCESS_POINT
 if rest:
  var seat_y:=clampf(loc.y+_cached_bottom,Rig.INSPECT_BED_Y,.175)
  loc.y=seat_y-_cached_bottom
  # The facet centre can lie well away from the lowest vertex of an uneven
  # wedge. Seat that actual foot INSIDE the 102 mm felt radius, not beside it.
  var shift:=_cached_foot-_cached_foot.limit_length(.056)
  loc-=Vector3(shift.x,0.,shift.y)
  Rig.set_sample_rest(rig,seat_y,loc)
 else:
  # Regulation handle lowers the actual planar facet to the lap. Hold keeps it
  # in contact; release lifts it without claiming additional sanding or progress.
  loc.y+=lerpf(.044,0.,_contact)
 piece.position=loc-_cached_basis*_cached_center
 Rig.set_pose(rig,stage,float(draft.get("progress_q",0))/1000.,_contact_reaching and not draft.is_empty(),
  lamp and rest,loc,normal)

func _focus_lost()->void:
 if _study:_study=false;_frame()
 if _held.is_empty():return
 _stop_feed()
 _note="焦点离开 · 保留最近存盘处"
 _report()

func _stop_feed()->void:
 _held="";_held_action="";_clock=0.;_contact_reaching=false

func _process(delta:float)->void:
 if not _active:return
 if not is_instance_valid(field) or not field.active or not field.first_person.active or field.game.hud.modal_open() or Farm.paused:
  close();return
 if not field.game.qa_mode and not get_window().has_focus():_focus_lost()
 var goal:=1. if _contact_reaching else 0.
 var old:=_contact
 _contact=move_toward(_contact,goal,delta*12.)
 if not is_equal_approx(old,_contact):_pose()
 if _held.is_empty() or _contact<.995:return
 if DisplayServer.accessibility_should_reduce_animation()!=1:
  _spin=fposmod(_spin+delta*9.8,TAU)
  rig.get_node("LapRotor").rotation.y=_spin
 var draft:Dictionary=view.get("draft",{})
 if draft.is_empty():_stop_feed();_pose();return
 _clock+=minf(delta,.1)
 var seconds:=checkpoint_seconds
 if simple_mode:seconds*=float(WORK_RESISTANCE.get(str(view.lot),1.))*float(PASS_TIME.get(str(view.stage),1.))
 if _clock<seconds:return
 _clock-=seconds
 var progress:=mini(1000,int(draft.progress_q)+STEP)
 if not Farm.lapidary.finish_advance(int(draft.token),progress):
  _stop_feed();_note=Farm.lapidary.reason;_sync();return
 if progress>=1000:
  _stop_feed();_note="本步已存盘 · 提起石料后可查看切面"
  _click_sound(1.20 if str(view.stage)=="polish" else .93)
  if simple_mode and str(view.stage)=="polish":
   viewing=true;lamp=true;_note="成品就位 · 按实体鉴定键记录观察"
 _sync()

func handle_input(event:InputEvent)->bool:
 if not _active:return false
 if event is InputEventKey:
  var key:="key/%d"%event.keycode
  if not event.pressed:
   if _held==key:_stop_feed();_report()
   return true
  if event.echo:return true
  match event.keycode:
   KEY_ESCAPE:close()
   KEY_F2:set_simple_mode(not simple_mode)
   KEY_F:
    if simple_mode:_action("Lamp",key)
   KEY_1,KEY_2,KEY_3:
    if simple_mode:_action(LIGHT_ACTIONS[int(event.keycode)-KEY_1],key)
   KEY_TAB:
    if _key_cursor<0:_key_cursor=_actions().size()-1 if event.shift_pressed else 0
    else:_key_cursor=posmod(_key_cursor+(-1 if event.shift_pressed else 1),_actions().size())
    _report()
   KEY_E,KEY_ENTER,KEY_KP_ENTER:
    if _key_cursor>=0:_action(_actions()[_key_cursor],key)
  return true
 if event is InputEventMouseMotion:
  if _study:
   _orbit.x=clampf(_orbit.x-event.relative.x*.007,-.88,.88)
   _orbit.y=clampf(_orbit.y+event.relative.y*.005,.16,.86)
   _frame();return true
  var hover:=_target(event.position)
  if _held=="mouse" and hover!=_held_action:_stop_feed()
  _report(hover)
  return true
 if event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_RIGHT:
   if _study and not event.pressed:
    _study=false;_frame();_report();return true
   if event.pressed and _held.is_empty() and (viewing or str(view.get("stage","")) in ["inspect","complete"]) and int(view.get("active",{}).get("geometry_version",1))==5 and is_instance_valid(piece) and piece.mesh!=null:
    var inv:=piece.global_transform.affine_inverse()
    var hit:Variant=piece.get_aabb().intersects_ray(inv*eye.project_ray_origin(event.position),inv.basis*eye.project_ray_normal(event.position))
    if hit is Vector3:
     _study=true;_orbit=Vector2(.16,.41);_frame();_report();return true
   return true
  if event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed:
    _key_cursor=-1
    var choice:=_target(event.position)
    if not choice.is_empty():_action(choice,"mouse")
   elif _held=="mouse":_stop_feed();_report()
  return true
 return false

func _target(screen:Vector2)->String:
 if not is_instance_valid(eye) or not is_instance_valid(rig):return ""
 var origin:=eye.project_ray_origin(screen)
 var direction:=eye.project_ray_normal(screen)
 var closest:=INF
 var result:=""
 var controls:Dictionary=rig.get_meta("controls",{})
 for action:String in _actions():
  var anchor:Node3D=controls.get(action)
  if not is_instance_valid(anchor):continue
  var half:Vector3=anchor.get_meta("j4_finish_hit_half",anchor.get_meta("j3_saw_hit_half",Vector3(.036,.031,.032)))
  var world_to_anchor:=anchor.global_transform.affine_inverse()
  var hit:Variant=AABB(-half,half*2.).intersects_ray(world_to_anchor*origin,world_to_anchor.basis*direction)
  if hit is Vector3:
   var d:=origin.distance_squared_to(anchor.global_transform*Vector3(hit))
   if d<closest:result=action;closest=d
 if result.is_empty() and simple_mode and str(view.get("stage","")) in ["coarse","fine","polish"] and is_instance_valid(piece) and piece.mesh!=null:
  var inv:=piece.global_transform.affine_inverse()
  var mesh_hit:Variant=piece.mesh.get_aabb().intersects_ray(inv*origin,inv.basis*direction)
  if mesh_hit is Vector3:return "Stone"
  inv=rig.global_transform.affine_inverse()
  var a:Variant=Plane(Vector3.UP,Rig.PROCESS_POINT.y).intersects_ray(inv*origin,inv.basis*direction)
  if a is Vector3 and Vector3(a).distance_to(Rig.PROCESS_POINT)<Rig.LAP_RADIUS:return "Stone"
 return result

func _action(id:String,by:String)->void:
 if id=="Exit":close();return
 if not _held.is_empty():return
 _note=""
 var draft:Dictionary=view.draft
 var stage:String=view.stage
 match id:
  "Mode":
   set_simple_mode(not simple_mode);return
  "Stone","Coarse","Fine","Polish":
   if not simple_mode:return
   if stage not in ["coarse","fine","polish"]:
    _note="加工已完成 · 请查看鉴定台";_report();return
   if id!="Stone" and id.to_lower()!=stage:
    _note="当前请先"+str(STEPS[stage])+"，不会跳过或重新扣料";_report();return
   if draft.is_empty():
    if not Farm.lapidary.finish_prepare(face_index):
     _note=Farm.lapidary.reason;_sync();return
    _sync()
   if not view.get("draft",{}).is_empty():
    _held_action=id;_held=by;_clock=0.;_contact_reaching=true;viewing=false;lamp=false
    _pose();_frame();_report(id)
   return
  "PiecePrev","PieceNext":
   if view.get("locked",false) or not draft.is_empty():
    _note="已为本轮锁定这块工件"
   else:
    var ids:Array=view.pieces.keys();ids.sort()
    if ids.size()>1:
     var selected:String=ids[posmod(ids.find(view.selected)+(-1 if id=="PiecePrev" else 1),ids.size())]
     if Farm.lapidary.saw_select(selected):_sync(true);return
     _note=Farm.lapidary.reason
  "FacePrev","FaceNext":
   if not draft.is_empty() or not view.history.is_empty():
    _note="刀面已定位 · 继续当前切面的加工"
   elif view.faces.size()<=1:
    _note="这块工件只有一个真实切面"
   else:
    face_index=posmod(face_index+(-1 if id=="FacePrev" else 1),view.faces.size())
  "Prepare":
   if stage in ["inspect","complete"]:
    _note="加工已完成 · 请选择观察或鉴定"
   elif draft.is_empty():
    if not Farm.lapidary.finish_prepare(face_index):_note=Farm.lapidary.reason
    else:viewing=false;_note="夹持完成 · 按住进给使切面接触磨盘"
   elif int(draft.progress_q)==0:
    if not Farm.lapidary.finish_cancel(int(draft.token)):_note=Farm.lapidary.reason
    else:_note="已解除这一步的定位"
   else:_note="已开始加工 · 保留本步进度"
   _sync();return
  "Feed":
   if draft.is_empty():_note="请先定位实体切面"
   else:
    viewing=false;_held_action="Feed";_held=by;_clock=0.;_contact_reaching=true
    _pose();_frame()
  "Lamp":
   lamp=not lamp
   if lamp:viewing=true
   _frame()
  "Inspect":
   viewing=not viewing
   if stage=="inspect":
    if Farm.lapidary.finish_certify():
     _click_sound(1.42)
     viewing=true;lamp=true;_present_certificate=true;_note="鉴定证卡已存盘，不产生收入"
    else:_note=Farm.lapidary.reason
    _sync();return
   _frame()
 _pose();_report(id)

func _click_sound(tone:float)->void:
 if Farm.muted or (not field.game.qa_mode and not get_window().has_focus()):return
 var chime:=AudioStreamPlayer3D.new()
 chime.stream=preload("res://assets/audio/harvest_soft.wav")
 chime.pitch_scale=tone;chime.volume_db=-22.
 rig.add_child(chime);chime.position=Rig.inspect_local(rig) if viewing else Rig.PROCESS_POINT
 chime.finished.connect(chime.queue_free);chime.play()

func _make_bar()->void:
 _bar=CanvasLayer.new();_bar.layer=98;add_child(_bar)
 var full:=Control.new();full.mouse_filter=Control.MOUSE_FILTER_IGNORE;_bar.add_child(full)
 full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var bar:=PanelContainer.new();bar.mouse_filter=Control.MOUSE_FILTER_IGNORE;full.add_child(bar)
 bar.anchor_left=.10;bar.anchor_right=.90;bar.anchor_top=1.;bar.anchor_bottom=1.
 bar.offset_top=-84.;bar.offset_bottom=-20.
 var frame:=StyleBoxFlat.new();frame.bg_color=Color("293830");frame.border_color=Color("c7bf95")
 frame.set_border_width_all(1);frame.set_corner_radius_all(11)
 bar.add_theme_stylebox_override("panel",frame)
 _status=Label.new();_status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _status.add_theme_font_override("font",GAME_FONT)
 _status.add_theme_font_size_override("font_size",19)
 _status.add_theme_color_override("font_color",Color("fff2ce"))
 _status.clip_text=true
 bar.add_child(_status)

func _report(hover:String="")->void:
 if not is_instance_valid(_status):return
 var ready:String=str(STEPS.get(str(view.get("stage","coarse")),"粗磨"))
 var desc:=_descriptor()
 var mm2:=float(desc.get("area_m2",0.))*1.0e6
 var percent:=0 if view.get("draft",{}).is_empty() else roundi(float(view.draft.progress_q)*.1)
 var progress:String="已完成 %d/3"%view.get("history",[]).size() if view.get("draft",{}).is_empty() else "本步已存 %d%%"%percent
 var line:="%s · 切面 %d/%d · %.0f mm² · %s"%[ready,face_index+1,view.get("faces",[]).size(),mm2,progress]
 var note:="选实物切面 → 定位 → 按住进给 · Esc 离台"
 if simple_mode:
  note="按住工件或当前磨盘键；松手暂停 · 1/2/3 磨盘 · F2 专业"
 else:note+=" · F2 轻操作"
 if ready=="待鉴定":note="按实体「鉴定」按钮签发此工件的实测证卡"
 if ready=="鉴定完成":note="证卡已保存 · 斜光下可以继续看实物"
 if not _held.is_empty():note="磨盘在接触原石 · 松手停机"
 elif not _note.is_empty():note=_note
 elif _key_cursor>=0:note=str(LABELS[_actions()[_key_cursor]])+" · E/Enter"
 elif LABELS.has(hover):note=str(LABELS[hover])
 if not observation.is_empty() and not view.get("certificate",{}).is_empty():
  var cert:Dictionary=view.certificate
  line="工坊鉴定 · 三道完工 · %.1f g · %s · 透感：%s"%[float(cert.mass_mg)/1000.,observation.tone,observation.clarity]
  if hover.is_empty() and _key_cursor<0:
   var span:="局部明显" if float(observation.trace_peak)>=.31 else "轻微" if float(observation.trace_peak)>=.055 else "未见明显"
   note="切面纹隙：%s · 加工磨耗 %.2f cm³ · 可收藏或出售"%[span,float(cert.dust_mm3)*.001]
 if viewing and int(view.get("active",{}).get("geometry_version",1))==5 and _held.is_empty() and hover.is_empty():
  note="按住成品右键拖动看掠光；松手回到工位" if not _study else "沿切面转动视角 · 松开右键返回"
 _status.text=line+"\n"+note

func _make_certificate()->void:
 _certificate=Node3D.new();_certificate.name="PhysicalFinishingCertificate";rig.add_child(_certificate)
 _certificate.position=Vector3(.155 if workshop.large_hall else -.30,.273,-.225 if workshop.large_hall else -.245)
 _certificate.rotation.x=-.18
 var oak:=StandardMaterial3D.new();oak.albedo_color=Color("776049");oak.roughness=.72
 var paper:=StandardMaterial3D.new();paper.albedo_color=Color("f2e1ae");paper.roughness=.82
 _box(_certificate,Vector3(.036,.21,.030),Vector3(0,-.174,-.017),oak)
 _box(_certificate,Vector3(.156,.024,.067),Vector3(0,-.282,-.038),oak)
 _box(_certificate,Vector3(.400,.208,.021),Vector3.ZERO,oak)
 _box(_certificate,Vector3(.382,.189,.003),Vector3(0,0,.012),paper)
 _label(_certificate,"工坊鉴定",Vector3(0,.060,.015),.00158,24,Color("284235"))
 _certificate_line=_label(_certificate,"",Vector3(0,-.020,.015),.00103,21,Color("473925"))
 _certificate.hide()

func _show_certificate()->void:
 if not is_instance_valid(_certificate):return
 var c:Dictionary=view.get("certificate",{})
 _certificate.visible=not c.is_empty()
 if c.is_empty():return
 var key:String=str(c.specimen_id)+"/"+str(c.piece_id)
 if key==_certificate_key:return
 _certificate_key=key
 observation=FacetReading.inspect(view.active,_descriptor(),str(view.lot),int(view.specimen.seed))
 var mass_mg:float=float(c.mass_mg)
 var mass:="%.2f kg"%(mass_mg*.000001) if mass_mg>=1000000. else "%.1f g"%(mass_mg*.001)
 _certificate_line.text="体积  %.2f cm³\n重量  %s\n磨耗  %.2f cm³ · %d 道"%[
  float(c.volume_mm3)*.001,mass,float(c.dust_mm3)*.001,c.stages.size()]
 if not observation.is_empty():
  _certificate_line.text+="\n%s · 透感：%s"%[observation.tone,observation.clarity]
  var palette:PackedStringArray=observation.swatches
  for j in palette.size():
   var pigment:=StandardMaterial3D.new();pigment.albedo_color=Color(palette[j]);pigment.roughness=.8
   _box(_certificate,Vector3(.014,.021,.002),Vector3(-.171+j*.017,.063,.015),pigment)
 if _present_certificate:
  _present_certificate=false
  if DisplayServer.accessibility_should_reduce_animation()!=1:
   var settled:=_certificate.position
   _certificate.position=settled+Vector3.DOWN*.032
   var rise:=_certificate.create_tween()
   rise.tween_property(_certificate,"position",settled,.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _box(parent:Node3D,dim:Vector3,at:Vector3,material:Material)->void:
 var obj:=MeshInstance3D.new();var form:=BoxMesh.new();form.size=dim
 obj.mesh=form;obj.material_override=material;obj.position=at;parent.add_child(obj)

func _label(parent:Node3D,copy:String,at:Vector3,size:float,font_size:int,tint:Color)->Label3D:
 var label:=Label3D.new();label.text=copy;label.position=at;label.pixel_size=size;label.font_size=font_size
 label.font=GAME_FONT;label.modulate=tint;label.outline_size=0;parent.add_child(label)
 return label
