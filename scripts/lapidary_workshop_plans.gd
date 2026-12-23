extends Node3D
## A physical plan board with a sample-size version of the actual tier art.
## Model browsing never changes the installed shell, blockers, or save data.
const ENTRY_AT := Vector3(-.64,1.039,.43)
const DESK := Vector3(.22,.8525,.02)
const HOLD_SECONDS := .74
const ACTIONS := ["Prev","Next","Build","Exit"]
const POS := {
 "Prev":Vector3(-.350,.090,.390),"Next":Vector3(-.163,.090,.390),
 "Build":Vector3(.152,.090,.390),"Exit":Vector3(.411,.090,.390)
}
const CAPTIONS := {"Prev":"上一级","Next":"下一级","Build":"升级","Exit":"离台"}
const NAMES := ["","木棚","石基作坊","采光工房","珠宝工房","珠宝展廊"]
const ROMAN := ["","I","II","III","IV","V"]
var workshop:Node3D
var entry:Node3D
var eye:Camera3D
var board:Node3D
var preview:Node3D
var field:Node3D
var preview_tier:=3
var quoted_tier:=-1
var _quoted_by:=""
var _quote_released:=false
var _made:=-1
var _active:=false
var _old_camera:Camera3D
var _old_mouse:=Input.MOUSE_MODE_VISIBLE
var _visible_before:Dictionary={}
var _control:Dictionary={}
var _board_title:Label3D
var _board_note:Label3D
var _hold_by:=""
var _hold_elapsed:=0.
var _cursor:=-1
var _note:=""
var _hud:CanvasLayer
var _caption:Label

func install(owner:Node3D)->void:
 workshop=owner
 name="WorkshopPlans"
 entry=Node3D.new();entry.name="WorkshopPlanPhysicalEntry";entry.position=ENTRY_AT;add_child(entry)
 if owner.large_hall:
  # A small tilted enamel strip stands on the counter itself. Its aim point is
  # the centre of the actual sign; the walk-up input/capability remains live.
  entry.position=Vector3(ENTRY_AT.x,.900,ENTRY_AT.z)
  entry.rotation.y=-.16
  _box(entry,Vector3(.174,.012,.055),Vector3(0,-.041,-.003),Color("70634d"))
  _box(entry,Vector3(.197,.070,.018),Vector3.ZERO,Color("71816d"))
  var text_plate:=_label(entry,"工坊蓝图",Vector3(0,.001,.0105),24,.00132,Color("c6c0a3"))
  text_plate.shaded=true
 else:
  _box(entry,Vector3(.265,.111,.038),Vector3.ZERO,Color("46554a"))
  _label(entry,"工坊蓝图",Vector3(0,.002,.021),26,.0018,Color("ffeab4"))
 set_process(false)

func is_open()->bool:
 return _active

func entry_point()->Vector3:
 return entry.global_position if is_instance_valid(entry) else Vector3.INF

func aim_point(action:String)->Vector3:
 var anchor:Node3D=_control.get(action)
 return anchor.global_position if is_instance_valid(anchor) else Vector3.INF

func points()->Dictionary:
 var out:Dictionary={}
 for action:String in ACTIONS:out[action]=aim_point(action)
 return out

func open(player:Node3D)->bool:
 if _active or not workshop.placed or not player.first_person.active or (not workshop.is_near(player.position) or (workshop.large_hall and not player.can_reach(entry_point(),player.REACH))):
  return false
 if is_instance_valid(workshop.active_lapidary_station()) or is_instance_valid(workshop.desk_lens):
  return false
 field=player;field.velocity=Vector2.ZERO;field.prompt.hide()
 _active=true;quoted_tier=-1;_quoted_by="";_quote_released=false;_cursor=-1;_made=-1;_note=""
 preview_tier=Farm.lapidary.workshop_tier()
 _stop_hold()
 _old_camera=get_viewport().get_camera_3d();_old_mouse=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 for node in [workshop.get_node_or_null("IdleSawHousing"),(workshop.wheel if workshop.large_hall else null),entry,workshop.live_piece,workshop.cabinet_piece,workshop.mineral_study,workshop.free_saw.entry,
  workshop.finishing.entry,workshop.get_node_or_null("Velvet"),workshop.get_node_or_null("AppraisalBase"),
  workshop.get_node_or_null("UncutStock"),field.game.hud.control_hint,field.first_person._reticle]:
  if is_instance_valid(node):_visible_before[node]=node.visible;node.hide()
 _make_board()
 eye=Camera3D.new();eye.name="WorkshopPlanFirstPerson";eye.near=.045
 if is_instance_valid(_old_camera):
  eye.cull_mask=_old_camera.cull_mask;eye.size=_old_camera.size
 add_child(eye);_frame();eye.make_current()
 get_viewport().size_changed.connect(_frame)
 get_window().focus_exited.connect(_lost_focus)
 _make_hud()
 _reload_model()
 _describe()
 set_process(true)
 return true

func close()->void:
 if not _active:return
 _stop_hold()
 _active=false;set_process(false);quoted_tier=-1;_quoted_by="";_quote_released=false
 for item in _visible_before:
  if is_instance_valid(item):item.visible=bool(_visible_before[item])
 _visible_before.clear()
 if is_instance_valid(workshop):workshop._sync()
 if get_viewport().size_changed.is_connected(_frame):get_viewport().size_changed.disconnect(_frame)
 var window:=get_window()
 if is_instance_valid(window) and window.focus_exited.is_connected(_lost_focus):window.focus_exited.disconnect(_lost_focus)
 if is_instance_valid(_old_camera):_old_camera.make_current()
 for object in [board,eye,_hud]:
  if is_instance_valid(object):remove_child(object);object.queue_free()
 board=null;eye=null;preview=null;_hud=null;_caption=null;_control.clear()
 _board_note=null;_board_title=null
 if DisplayServer.get_name()!="headless" and is_instance_valid(window) and window.has_focus():
  Input.mouse_mode=_old_mouse
 if is_instance_valid(field):
  var walk=field.first_person
  if walk.active:
   if walk.can_walk(true):walk.sync_camera()
   else:walk.leave()
  field._update_prompt()
 field=null;_old_camera=null

func _make_board()->void:
 board=Node3D.new();board.name="WorkshopPlanBoard";board.position=DESK;add_child(board)
 _box(board,Vector3(1.06,.048,.69),Vector3(0,.029,.030),Color("735640"))
 _box(board,Vector3(1.00,.015,.60),Vector3(0,.058,.006),Color("45685a"))
 _box(board,Vector3(1.01,.075,.15),Vector3(0,.0375,.388),Color("5a4839"))
 _box(board,Vector3(.89,.027,.62),Vector3(-.003,.079,-.064),Color("a2946e"))
 for i in 9:
  _box(board,Vector3(.005,.0005,.594),Vector3((float(i)-4.)*.091,.093,-.064),Color("bead82"))
 for i in 6:
  _box(board,Vector3(.876,.0005,.004),Vector3(-.003,.093,(float(i)-2.5)*.091-.064),Color("bead82"))
 var sign_:=(Vector3(.441,.283,-.095))
 _box(board,Vector3(.278,.225,.023),sign_,Color("766146"))
 _box(board,Vector3(.254,.203,.005),sign_+Vector3(0,0,.013),Color("eee0b6"))
 _box(board,Vector3(.023,.166,.026),sign_+Vector3(0,-.178,-.009),Color("766146"))
 _board_title=_label(board,"",sign_+Vector3(0,.065,.020),25,.0013,Color("243c30"))
 _board_note=_label(board,"",sign_+Vector3(0,-.035,.020),19,.00128,Color("533c25"))
 _control.clear()
 for action:String in ACTIONS:
  var anchor:=Node3D.new();anchor.name=action;anchor.position=POS[action];board.add_child(anchor)
  var size:=Vector3(.208 if action=="Build" else .143,.029,.075)
  anchor.set_meta("hit_half",Vector3(size.x*.50,.037,.043))
  _box(anchor,size,Vector3.ZERO,Color("c69854") if action=="Build" else Color("e4cf95"))
  var label:=_label(anchor,str(CAPTIONS[action]),Vector3(0,.016,.004),23,.00165,Color("463422"))
  label.rotation.x=-PI*.5
  _control[action]=anchor

func _reload_model()->void:
 if _made==preview_tier:return
 if is_instance_valid(preview):
  board.remove_child(preview);preview.queue_free()
 preview=Node3D.new();preview.name="PreviewOnlyWorkshop"
 preview.position=Vector3(-.119,.161,-.103)
 preview.scale=Vector3.ONE*(.106 if workshop.large_hall else .168)
 preview.rotation.y=-.29
 board.add_child(preview)
 workshop.mount_maquette(preview,preview_tier)
 _made=preview_tier

func _frame()->void:
 if not is_instance_valid(eye):return
 var size:=get_viewport().get_visible_rect().size
 var compact:=size.y>0. and size.x/size.y<1.55
 eye.fov=55. if compact else 51.
 eye.look_at_from_position(to_global(DESK+Vector3(.16,.66 if workshop.large_hall else .88,1.17)),to_global(DESK+Vector3(.035,.255,.041)))

func _make_hud()->void:
 _hud=CanvasLayer.new();_hud.layer=98;add_child(_hud)
 var full:=Control.new();full.mouse_filter=Control.MOUSE_FILTER_IGNORE;_hud.add_child(full)
 full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var line:=PanelContainer.new();line.mouse_filter=Control.MOUSE_FILTER_IGNORE;full.add_child(line)
 line.anchor_left=.09;line.anchor_right=.91;line.anchor_top=1.;line.anchor_bottom=1.
 line.offset_top=-88.;line.offset_bottom=-20.
 var frame:=StyleBoxFlat.new();frame.bg_color=Color("27382e");frame.border_color=Color("c9bc97")
 frame.set_border_width_all(1);frame.set_corner_radius_all(11)
 line.add_theme_stylebox_override("panel",frame)
 _caption=Label.new();_caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;_caption.clip_text=true
 _caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 _caption.add_theme_font_size_override("font_size",21)
 _caption.add_theme_color_override("font_color",Color("ffefd2"))
 line.add_child(_caption)

func _describe(hover:String="")->void:
 if not is_instance_valid(_caption):return
 var quote:Dictionary=Farm.lapidary.workshop_upgrades()
 var current:int=quote.tier
 _board_title.text="工坊蓝图 · "+ROMAN[preview_tier]
 var price:=("升%s · %d 金币"%[ROMAN[int(quote.next_tier)],int(quote.price)]) if current<5 else "已具备展廊"
 _board_note.text="%s\n已建 %s\n%s"%[NAMES[preview_tier],ROMAN[current],price]
 var heading:="预览 %s · %s    /    实装 %s · %s"%[
  ROMAN[preview_tier],NAMES[preview_tier],ROMAN[current],NAMES[current]]
 var hint:="免费翻看模型 · 第一次点升级只看报价 · Esc 离台"
 if quoted_tier>=1:
  hint="报价 %d 金币 · 松开后重新按住「升级」确认"%int(quote.price)
 if not _hold_by.is_empty():
  hint="长按确认 %d%% · 松手不扣费"%roundi(clampf(_hold_elapsed/HOLD_SECONDS,0.,1.)*100.)
 elif not _note.is_empty():
  hint=_note
 elif _cursor>=0:
  hint=str(CAPTIONS[ACTIONS[_cursor]])+" · E / Enter"
 elif not hover.is_empty() and hover!="Build":
  hint=str(CAPTIONS[hover])+" · 查看免费样模"
 _caption.text=heading+"\n"+hint

func _stop_hold()->void:
 _hold_by="";_hold_elapsed=0.

func _lost_focus()->void:
 _stop_hold()
 quoted_tier=-1;_quoted_by="";_quote_released=false
 _note="窗口失去焦点，已取消确认"
 _describe()

func _process(dt:float)->void:
 if not _active:return
 if not is_instance_valid(field) or not field.active or not field.first_person.active or field.game.hud.modal_open() or Farm.paused:
  close();return
 if _hold_by.is_empty():return
 if not field.game.qa_mode and not get_window().has_focus():_lost_focus();return
 _hold_elapsed+=minf(dt,.10)
 if _hold_elapsed<HOLD_SECONDS:_describe();return
 _stop_hold()
 var current:=quoted_tier
 quoted_tier=-1;_quoted_by="";_quote_released=false
 var quote:Dictionary=Farm.lapidary.workshop_upgrades()
 if current<1 or int(quote.tier)!=current or int(quote.next_tier)!=current+1:
  _note="等级已变更，请重新看报价"
 elif not workshop.can_stand_for_tier(current+1,field.position,field.RADIUS):
  _note="你站在新立柱处；先离台，换到走廊中央再建"
 elif Farm.lapidary.workshop_upgrade(current):
  preview_tier=Farm.lapidary.workshop_tier();_reload_model()
  _note="工坊已升级并存盘 · 核对实装和新工具节奏"
 else:
  _note=Farm.lapidary.reason
 _describe()

func handle_input(event:InputEvent)->bool:
 if not _active:return false
 if event is InputEventKey:
  var by:="key/%d"%event.keycode
  if not event.pressed:
   if _quoted_by==by:_quote_released=true
   if _hold_by==by:_stop_hold();_describe()
   return true
  if event.echo:return true
  match event.keycode:
   KEY_ESCAPE:close()
   KEY_TAB:
    if _cursor<0:_cursor=ACTIONS.size()-1 if event.shift_pressed else 0
    else:_cursor=posmod(_cursor+(-1 if event.shift_pressed else 1),ACTIONS.size())
    _describe()
   KEY_ENTER,KEY_KP_ENTER,KEY_E:
    if _cursor>=0:_press(ACTIONS[_cursor],by)
  return true
 if event is InputEventMouseMotion:
  var hover:=_target(event.position)
  if _hold_by=="mouse" and hover!="Build":_stop_hold()
  _describe(hover);return true
 if event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed:
    _cursor=-1
    var action:=_target(event.position)
    if not action.is_empty():_press(action,"mouse")
   else:
    if _quoted_by=="mouse":_quote_released=true
    if _hold_by=="mouse":_stop_hold();_describe()
  return true
 return false

func _press(action:String,by:String)->void:
 if action=="Exit":close();return
 _stop_hold();_note=""
 if action in ["Prev","Next"]:
  quoted_tier=-1;_quoted_by="";_quote_released=false
  preview_tier=posmod(preview_tier-1+(-1 if action=="Prev" else 1),5)+1
  _reload_model()
 elif action=="Build":
  var quote:Dictionary=Farm.lapidary.workshop_upgrades()
  if quoted_tier==int(quote.tier) and quote.get("can_upgrade",false):
   if _quote_released:_hold_by=by
  else:
   quoted_tier=-1;_quoted_by="";_quote_released=false
   if int(quote.tier)<5:
    preview_tier=int(quote.next_tier);_reload_model()
   if quote.get("can_upgrade",false):
    quoted_tier=int(quote.tier);_quoted_by=by
   else:_note=str(quote.reason)
 _describe(action)

func _target(screen:Vector2)->String:
 if not is_instance_valid(eye):return ""
 var point:=eye.project_ray_origin(screen)
 var ray:=eye.project_ray_normal(screen)
 var best:=INF
 var which:=""
 for action:String in ACTIONS:
  var anchor:Node3D=_control.get(action)
  if not is_instance_valid(anchor):continue
  var half:Vector3=anchor.get_meta("hit_half")
  var inv:=anchor.global_transform.affine_inverse()
  var contact:Variant=AABB(-half,half*2.).intersects_ray(inv*point,inv.basis*ray)
  if contact is Vector3:
   var distance:=point.distance_squared_to(anchor.global_transform*Vector3(contact))
   if distance<best:which=action;best=distance
 return which

func _box(parent:Node3D,dim:Vector3,offset:Vector3,tint:Color)->void:
 var instance:=MeshInstance3D.new()
 var mesh:=BoxMesh.new();mesh.size=dim
 var material:=StandardMaterial3D.new();material.albedo_color=tint;material.roughness=.78
 instance.mesh=mesh;instance.material_override=material;instance.position=offset
 parent.add_child(instance)

func _label(parent:Node3D,copy:String,offset:Vector3,pixels:int,unit:float,tint:Color)->Label3D:
 var sign_:Label3D=Label3D.new();sign_.text=copy;sign_.position=offset
 sign_.font_size=pixels;sign_.pixel_size=unit;sign_.outline_size=0;sign_.modulate=tint
 parent.add_child(sign_);return sign_
