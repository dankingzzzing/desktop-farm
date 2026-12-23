extends Node3D
## J6 physical stock intake. Looking, rotating, lighting and quoting never
## change a save. The held confirmation uses the exact visible footprint ID.
const Rig=preload("res://scripts/lapidary_market_intake_rig.gd")
const Domain=preload("res://scripts/lapidary_domain.gd")
const Jade=preload("res://scripts/lapidary_jade_recipe.gd")
const Rough=preload("res://scripts/lapidary_rough_v1.gd")
const Mineral=preload("res://scripts/lapidary_mineral_field_v1.gd")
const OAK_AT:=Vector3(-1.386,.8525,.073)
const ENTRY_AT:=Vector3(-1.431,1.046,.472)
const LOTS:=["dew","apricot","violet"]
const REFERENCE_SEEDS:=[33137,88217,108607]
const ACTIONS:=Rig.ACTIONS
const CONFIRM_SECONDS:=.43
const STOW:=["Iron","MachineEnamel","Wheel","Brass","MintLens","GlazedPot","Thyme","CreamFlowers"]
var workshop:Node3D
var field:Node3D
var _farm:Node
var rig:Node3D
var entry:Node3D
var eye:Camera3D
var pivot:Node3D
var sample:MeshInstance3D
var side_light:SpotLight3D
var last_purchase:Dictionary={}
var _shown:Dictionary={}
var _quote:Dictionary={}
var _index:=0
var _eye_close:=false
var _yaw:=0.
var advanced_mode:=false
var lifted:=false
var _drag:=false
var _pitch:=0.
var _zoom:=0
var _lifting:Tween
var gloves:Node3D
var _spin:Tween
var _active:=false
var _held_by:=""
var _time:=0.
var _marked:=-1
var _note:=""
var _bar:CanvasLayer
var _status:Label
var _previous_camera:Camera3D
var _previous_mouse:=Input.MOUSE_MODE_VISIBLE
var _visible_before:Dictionary={}

func install(owner:Node3D)->void:
 workshop=owner
 name="MarketIntakeSession"
 entry=Rig.mount_entry(self,ENTRY_AT)
 set_process(false)

func entry_point()->Vector3:
 return entry.global_position if is_instance_valid(entry) else Vector3.INF

func is_open()->bool:return _active

func preview_view()->Dictionary:return _shown.duplicate(true)

func quote_view()->Dictionary:return _quote.duplicate(true)

func confirm_progress()->float:return _time/CONFIRM_SECONDS if not _held_by.is_empty() else 0.

static func same_item(left:Dictionary,right:Dictionary)->bool:
 var key:=str(left.get("id",""))
 var seed:=int(left.get("seed",0))
 return key!="" and seed>0 and key==str(right.get("id","")) and \
  seed==int(right.get("seed",0)) and str(left.get("lot",""))==str(right.get("lot","")) and \
  int(left.get("price",-1))==int(right.get("price",-2))

func points()->Dictionary:
 var result:Dictionary={}
 if is_instance_valid(rig):
  for a:String in _actions(): result[a]=aim_point(a)
 return result

func aim_point(action:String)->Vector3:
 if not is_instance_valid(rig):return Vector3.INF
 var control:Node3D=rig.get_meta("controls",{}).get(action)
 return control.global_position if is_instance_valid(control) else Vector3.INF

func open(player:Node3D)->bool:
 if _active or not is_instance_valid(workshop) or not workshop.placed or not is_instance_valid(player):
  return false
 if not player.first_person.active or (not workshop.is_near(player.position) or (workshop.large_hall and not player.can_reach(entry_point(),player.REACH))) or is_instance_valid(workshop.desk_lens):
  return false
 if is_instance_valid(workshop.active_lapidary_station()):return false
 var found:=get_node_or_null("/root/Farm")
 if not is_instance_valid(found) or found.get("lapidary")==null:return false
 _farm=found
 field=player
 field.velocity=Vector2.ZERO
 field.prompt.hide()
 _active=true
 advanced_mode=false;lifted=false;_drag=false;_pitch=0.;_zoom=0
 _index=0;_eye_close=false;_yaw=0.;_note="";_marked=-1
 _quote={};last_purchase={}
 _held_by="";_time=0.
 _previous_camera=get_viewport().get_camera_3d()
 _previous_mouse=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 for item in [entry,workshop.live_piece,workshop.mineral_study,
  field.game.hud.control_hint,field.first_person._reticle]:
  _stow(item)
 if workshop.large_hall:
  _stow(workshop.get_node_or_null("RawDisplayCase"))
 else:
  for key:String in STOW:_stow(workshop.get_node_or_null(key))
 rig=Rig.mount(self)
 rig.position=OAK_AT
 pivot=rig.get_node("SamplePivot")
 gloves=Rig.pickup_gloves(rig)
 side_light=rig.get_node("IntakeSideLight")
 eye=Camera3D.new();eye.name="MarketIntakeEye";eye.near=.045
 if is_instance_valid(_previous_camera):eye.cull_mask=_previous_camera.cull_mask
 add_child(eye)
 _frame()
 eye.make_current()
 if not get_viewport().size_changed.is_connected(_frame):get_viewport().size_changed.connect(_frame)
 var window:=get_window()
 if is_instance_valid(window) and not window.focus_exited.is_connected(_lost_focus):
  window.focus_exited.connect(_lost_focus)
 _make_status()
 _select()
 _lift(true)
 set_process(true)
 return true

func _actions()->Array:
 return ACTIONS if (not _active or advanced_mode) else ["Previous","Next","Inspect","Lamp","Quote","Confirm","Exit"]

func _layout()->void:
 var controls:Dictionary=rig.get_meta("controls")
 for id:String in controls:
  var anchor:Node3D=controls[id]
  anchor.visible=id in _actions()
  var glyph:=anchor.get_node("Cap/Glyph") as Label3D
  glyph.text=("精调" if id=="Quote" else ("放下" if lifted else "拿起")) if not advanced_mode and id in ["Quote","Inspect"] else str(Rig.CAPS[id])
 _refresh_status()

func _carry_y(y:float)->void:
 var f:=clampf((y-Rig.SAMPLE_AT.y)/.077,0.,1.)
 pivot.position=Rig.SAMPLE_AT+Vector3(0,.077*f,.036*f)
 if is_instance_valid(gloves):
  var bounds:=sample.get_aabb() if is_instance_valid(sample) else AABB(Vector3.ZERO,Vector3(.25,.2,.20))
  gloves.position=pivot.position+Vector3(0,.015-.018*(1.-f),.033+(1.-f)*.145)
  var spread:=clampf(bounds.size.x*.40,.072,.16)
  gloves.get_node("Left").position.x=-spread
  gloves.get_node("Right").position.x=spread
  gloves.visible=f>.045

func _recenter()->void:
 if not is_instance_valid(sample) or not is_instance_valid(pivot):return
 var b:=sample.get_aabb();var c:=b.get_center()
 sample.position=pivot.basis.inverse()*(c+Vector3.UP*(-b.position.y))-c

func _set_down()->void:
 if not _active or lifted or not is_instance_valid(_farm):return
 if not _farm.muted and DisplayServer.get_name()!="headless":
  var sound:=AudioStreamPlayer3D.new();rig.add_child(sound);sound.position=Rig.SAMPLE_AT;sound.stream=preload("res://assets/audio/plant_soft.wav");sound.volume_db=-22.;sound.pitch_scale=.76;sound.finished.connect(sound.queue_free);sound.play()
 if DisplayServer.accessibility_should_reduce_animation()==1:return
 var felt:=rig.get_node_or_null("Felt") as MeshInstance3D
 if felt:
  var settle:=felt.create_tween();felt.position.y=-.0015;settle.tween_property(felt,"position:y",0.,.14).set_trans(Tween.TRANS_SINE)

func _lift(yes:bool,animated:bool=true)->void:
 var lowering:=lifted and not yes
 lifted=yes;_drag=false
 if _lifting and _lifting.is_valid():_lifting.kill()
 if not yes:
  pivot.rotation.x=0.;_pitch=0.;_recenter()
 var dest:=Rig.SAMPLE_AT+Vector3(0,.077,.036) if yes else Rig.SAMPLE_AT
 if not animated or DisplayServer.accessibility_should_reduce_animation()==1:
  _carry_y(dest.y)
  if lowering:_set_down()
 else:
  _lifting=create_tween()
  _lifting.tween_method(_carry_y,pivot.position.y,dest.y,.23).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
  if lowering:_lifting.tween_callback(_set_down)
 _layout()

func _switch_mode()->void:
 _cancel_hold(false);_drag=false;_quote={};_marked=-1;_note=""
 advanced_mode=not advanced_mode;_zoom=0;_eye_close=false
 _lift(not advanced_mode);_frame()

func _stone_hit(screen:Vector2)->bool:
 if not is_instance_valid(sample) or not is_instance_valid(eye):return false
 var tr:=sample.global_transform.affine_inverse()
 return sample.get_aabb().intersects_ray(tr*eye.project_ray_origin(screen),tr.basis*eye.project_ray_normal(screen))!=null

func _stow(item:Variant)->void:
 if not is_instance_valid(item) or _visible_before.has(item):return
 _visible_before[item]=item.visible
 item.hide()

func _frame()->void:
 if not is_instance_valid(eye):return
 if not _held_by.is_empty():_cancel_hold(true);_refresh_status()
 var viewport_size:=get_viewport().get_visible_rect().size
 var tight:=viewport_size.y>0. and viewport_size.x/viewport_size.y<1.6
 eye.fov=(52. if tight else 49.) if _eye_close else (59. if tight else 56.)
 if not advanced_mode:eye.fov-=3.0+float(_zoom)*4.3
 var from:=OAK_AT+Vector3(.015,.778,1.074)
 if _eye_close:from=OAK_AT+Vector3(.015,.729,1.014)
 if workshop.large_hall:from.y-=.18
 eye.look_at_from_position(to_global(from),to_global(OAK_AT+Vector3(0,.143,.063)))

func close()->void:
 if not _active:return
 _active=false
 _drag=false
 if _lifting and _lifting.is_valid():_lifting.kill()
 _lifting=null
 set_process(false)
 _cancel_hold(false)
 _quote={}
 _shown={}
 if _spin and _spin.is_valid():_spin.kill()
 _spin=null
 if get_viewport().size_changed.is_connected(_frame):get_viewport().size_changed.disconnect(_frame)
 var window:=get_window()
 if is_instance_valid(window) and window.focus_exited.is_connected(_lost_focus):
  window.focus_exited.disconnect(_lost_focus)
 if is_instance_valid(_previous_camera):_previous_camera.make_current()
 for item in _visible_before:
  if is_instance_valid(item):item.visible=bool(_visible_before[item])
 _visible_before.clear()
 for node in [eye,rig,_bar]:
  if is_instance_valid(node):
   remove_child(node);node.queue_free()
 gloves=null;eye=null;rig=null;_bar=null;sample=null;pivot=null;side_light=null;_status=null
 if DisplayServer.get_name()!="headless" and is_instance_valid(window) and window.has_focus():
  Input.mouse_mode=_previous_mouse
 if is_instance_valid(field):
  var walk=field.first_person
  if walk.active:
   if walk.can_walk(true):walk.sync_camera()
   else:walk.leave()
  field._update_prompt()
 field=null
 _farm=null
 _previous_camera=null

func _select()->void:
 var lot:String=LOTS[_index]
 var authoritative:Dictionary=_farm.lapidary.stock_view(lot)
 _shown=authoritative.duplicate(true)
 var listed_seed:=int(_shown.get("seed",0))
 var candidate:=listed_seed>0
 var seed:=listed_seed if candidate else int(REFERENCE_SEEDS[_index])
 var version:=int(_shown.get("version",1)) if candidate else (Jade.LATEST if lot=="dew" else 1)
 var profile:=Jade.profile(seed,lot,version) if version>=2 else Rough.profile(seed,lot)
 if is_instance_valid(sample):pivot.remove_child(sample);sample.queue_free()
 sample=MeshInstance3D.new()
 sample.name="MarketSeededStock"
 sample.mesh=Jade.mesh(profile) if version>=2 else Rough.mesh(profile)
 sample.material_override=Jade.material(profile,0) if version>=2 else Mineral.material(seed,lot,profile.extent,0)
 sample.layers|=Rig.LIGHT_LAYER
 sample.set_meta("specimen_id",str(_shown.get("id","")) if candidate else "")
 sample.set_meta("specimen_seed",seed)
 sample.set_meta("market_lot",lot)
 sample.set_meta("reference_only",not candidate or not bool(_shown.get("can_buy",false)))
 pivot.add_child(sample)
 var bounds:AABB=profile.aabb
 # No centering/scaling of the geometric data. Only shift entire specimen
 # up so its bottom actually sits on the rotating felt round.
 sample.position.y=-bounds.position.y
 if is_instance_valid(gloves):_recenter();_carry_y(pivot.position.y)
 var card:=rig.get_node("PriceCard") as Label3D
 card.text="%s\n%d 金币" % [Domain.LOTS[lot].name,int(_shown.get("price",Domain.LOTS[lot].cost))]
 _refresh_status()

func _rotate(amount:float)->void:
 if _spin and _spin.is_valid():_spin.kill()
 _yaw+=amount
 if DisplayServer.accessibility_should_reduce_animation()==1:
  pivot.rotation.y=_yaw
  return
 _spin=create_tween()
 _spin.tween_property(pivot,"rotation:y",_yaw,.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _make_status()->void:
 _bar=CanvasLayer.new();_bar.layer=98;add_child(_bar)
 var full:=Control.new();full.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _bar.add_child(full);full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var box:=PanelContainer.new();box.mouse_filter=Control.MOUSE_FILTER_IGNORE;full.add_child(box)
 box.anchor_left=.11;box.anchor_right=.89;box.anchor_top=1.;box.anchor_bottom=1.
 box.offset_top=-62.;box.offset_bottom=-12.
 var backing:=StyleBoxFlat.new()
 backing.bg_color=Color("#263d35f0")
 backing.set_corner_radius_all(7)
 backing.content_margin_left=10.;backing.content_margin_right=10.
 backing.content_margin_top=4.;backing.content_margin_bottom=4.
 box.add_theme_stylebox_override("panel",backing)
 _status=Label.new()
 _status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _status.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 _status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 _status.add_theme_font_override("font",Rig.FONT)
 _status.add_theme_font_size_override("font_size",20)
 _status.add_theme_color_override("font_color",Color("f5e8c6"))
 box.add_child(_status)

func _refresh_confirm_cap()->void:
 if not is_instance_valid(rig):return
 var c:Node3D=rig.get_meta("controls",{}).get("Confirm")
 if not is_instance_valid(c):return
 var cap:=c.get_node("Cap") as MeshInstance3D
 var glyph:=cap.get_node("Glyph") as Label3D
 var title:="仅观察" if not bool(_shown.get("can_buy",false)) else "先报价"
 var tint:=Color("676b60")
 if not _quote.is_empty():
  title="确认中" if not _held_by.is_empty() else "长按购买"
  tint=Color("8d6b42")
 if not advanced_mode and bool(_shown.get("can_buy",false)):
  title="购买";tint=Color("8d6b42")
 if glyph.text!=title:
  glyph.text=title
  (cap.material_override as StandardMaterial3D).albedo_color=tint

func _refresh_status(id:String="")->void:
 if not is_instance_valid(_status):return
 _refresh_confirm_cap()
 var lot:String=LOTS[_index]
 var prefix:="%s · %d 金币" % [Domain.LOTS[lot].name,int(_shown.get("price",Domain.LOTS[lot].cost))]
 if not bool(_shown.get("can_buy",false)):prefix+=" · 仅观察"
 if not advanced_mode:
  var tip:="拖动转石 · 滚轮放大 · F 照光 · 点购买扣款" if lifted else "E 拿起观察 · F 照光 · 点购买扣款"
  _status.text=prefix+"\n"+(_note if not _note.is_empty() else tip)
  return
 var line:="免费试转与照光。选定后先报价，长按购买才会扣款。"
 if _held_by!="":
  line="购买确认 %d%% · 松开不扣款" % clampi(int(confirm_progress()*100.),0,99)
 elif not _note.is_empty():line=_note
 elif not _quote.is_empty():line="已报价 %d 金币 · 仍未扣款，长按购买确认。" % int(_quote.price)
 elif id!="":line="当前按钮：%s · 点击或按 Enter" % Rig.CAPS[id]
 _status.text=prefix+"\n"+line

func _lost_focus()->void:
 _drag=false
 if _held_by!="":
  _cancel_hold(true)
  _note="离开窗口，未扣款。"
  _refresh_status()

func _cap_feedback(id:String,down:bool=false)->void:
 if not is_instance_valid(rig):return
 var button:Node3D=rig.get_meta("controls",{}).get(id)
 if not is_instance_valid(button):return
 var cap:=button.get_node_or_null("Cap") as MeshInstance3D
 if not is_instance_valid(cap):return
 if cap.has_meta("cap_tween"):
  var old:Tween=cap.get_meta("cap_tween")
  if old and old.is_valid():old.kill()
 cap.position.y=-.001 if down else .002
 if not down:
  var ease:=cap.create_tween()
  cap.set_meta("cap_tween",ease)
  ease.tween_property(cap,"position:y",.005,.11)

func _cancel_hold(released:bool)->void:
 if not _held_by.is_empty():
  _cap_feedback("Confirm")
  if released:_note="确认已取消，未扣款。"
 _held_by="";_time=0.

func _process(delta:float)->void:
 if not _active:return
 if not is_instance_valid(field) or not field.active or not field.first_person.active or field.game.hud.modal_open() or not is_instance_valid(_farm) or _farm.paused:
  close();return
 var window:=get_window()
 if not field.game.qa_mode and (not is_instance_valid(window) or not window.has_focus()):
  _lost_focus();return
 if _held_by.is_empty():return
 _time+=clampf(delta,0.,.12)
 if _time<CONFIRM_SECONDS:
  _refresh_status("Confirm")
  return
 _cancel_hold(false)
 var approved:=_quote.duplicate(true)
 _quote={}
 _purchase(approved)

func _purchase(approved:Dictionary)->void:
 if not _active or not is_instance_valid(_farm):return
 var current:Dictionary=_farm.lapidary.stock_view(str(approved.get("lot","")))
 if not same_item(approved,_shown) or not same_item(approved,current) or not bool(current.get("can_buy",false)):
  _select()
  _note="报价或石料已更新，未扣款；请重新核对价签。"
  _refresh_status()
  return
 if not _farm.lapidary.buy_preview(str(approved.lot),str(approved.id),int(approved.seed)):
  _note=_farm.lapidary.reason
  _refresh_status()
  return
 last_purchase=approved.duplicate(true)
 close()

func hit_action(screen:Vector2)->String:
 if not is_instance_valid(eye) or not is_instance_valid(rig):return ""
 var origin:=eye.project_ray_origin(screen)
 var direction:=eye.project_ray_normal(screen)
 var controls:Dictionary=rig.get_meta("controls")
 var best:="";var dist:=INF
 for a:String in _actions():
  var station:Node3D=controls[a]
  var half:Vector3=station.get_meta("half")
  var local:=station.global_transform.affine_inverse()
  var hit:Variant=AABB(-half,half*2.).intersects_ray(local*origin,local.basis*direction)
  if hit==null:continue
  var t:=origin.distance_squared_to(station.global_transform*Vector3(hit))
  if t<dist:dist=t;best=a
 return best

func _act(id:String,source:String)->void:
 if id=="Exit":close();return
 if not _held_by.is_empty():return
 _note=""
 if id!="Confirm":_cap_feedback(id)
 if not advanced_mode:
  if id=="Confirm":
   if bool(_shown.get("can_buy",false)):_purchase(_shown.duplicate(true))
   else:_note=str(_shown.get("reason","仅供观察"));_refresh_status()
   return
  if id=="Quote":_switch_mode();return
  if id=="Inspect":_lift(not lifted);return
 match id:
  "Previous","Next":
   _quote={}
   _index=posmod(_index+(-1 if id=="Previous" else 1),LOTS.size())
   _select()
  "RotateLeft","RotateRight":_rotate(deg_to_rad(-45. if id=="RotateLeft" else 45.))
  "Inspect":_eye_close=not _eye_close;_frame()
  "Lamp":side_light.visible=not side_light.visible
  "Quote":
   var current:Dictionary=_farm.lapidary.stock_view(str(_shown.get("lot","")))
   if not same_item(_shown,current) or not bool(current.get("can_buy",false)):
    _quote={}
    _select()
    _note=str(current.get("reason",""))
    if _note.is_empty():_note="这块石料有变化，未扣款。"
   else:_quote=current.duplicate(true)
  "Confirm":
   if _quote.is_empty() or not same_item(_quote,_shown):
    _note="请先报价。未扣款。"
   else:
    _held_by=source
    _time=0.
    _cap_feedback("Confirm",true)
 _refresh_status(id)

func handle_input(event:InputEvent)->bool:
 if not _active:return false
 if event is InputEventKey:
  if not event.pressed:
   if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_E] and _held_by=="key":
    _cancel_hold(true);_refresh_status()
   return true
  if event.echo:return true
  match event.keycode:
   KEY_F2:_switch_mode()
   KEY_F:_act("Lamp","key")
   KEY_ESCAPE:close()
   KEY_TAB:
    if not _held_by.is_empty():_cancel_hold(true)
    _marked=posmod(_marked+(-1 if event.shift_pressed else 1),_actions().size()) if _marked>=0 else (_actions().size()-1 if event.shift_pressed else 0)
    _refresh_status(_actions()[_marked])
   KEY_ENTER,KEY_KP_ENTER,KEY_E:
    if _marked>=0:_act(_actions()[_marked],"key")
    elif not advanced_mode and event.keycode==KEY_E:_lift(not lifted)
  return true
 if event is InputEventMouseMotion:
  if _drag and not advanced_mode and lifted:
   _yaw=wrapf(_yaw-event.relative.x*.009,-PI,PI);_pitch=clampf(_pitch-event.relative.y*.007,-.76,.76)
   pivot.rotation=Vector3(_pitch,_yaw,0.);_recenter();return true
  var over:=hit_action(event.position)
  if _held_by=="mouse" and over!="Confirm":_cancel_hold(true)
  _refresh_status(over)
  return true
 if event is InputEventMouseButton:
  if not advanced_mode and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   _zoom=clampi(_zoom+(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1),0,4);_frame();return true
  if event.button_index==MOUSE_BUTTON_LEFT:
   if not event.pressed:_drag=false
   if event.pressed:
    _marked=-1
    var action:=hit_action(event.position)
    if action!="":_act(action,"mouse")
    elif not advanced_mode and lifted and _stone_hit(event.position):_drag=true
   elif _held_by=="mouse":
    _cancel_hold(true);_refresh_status()
  return true
 return false
