extends CanvasLayer
## First-person cottage visitor. The farm stays loaded and continues its
## ordinary clock. No room floor, light or player state is added to saves.
const Door=preload("res://scripts/farmhouse_door.gd")
const Rooms=preload("res://scripts/farmhouse_rooms.gd")
const FONT=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
const OPEN_TIME:=.44
const SPEED:=2.18
const MAX_LOOK:=76.

var game:Node3D
var door:Node3D
var room:Rooms
var camera:Camera3D
var stage:=""
var elapsed:=0.
var active:=false
var overlay:Control
var image:TextureRect
var marker:Label
var hint:Label
var title:Label
var note:Label
var veil:ColorRect
var viewport:SubViewport
var pos:=Vector2.ZERO
var yaw:=0.
var pitch:=.14
var _tier:=0
var _farm_hud:=true
var _farm_world:=true
var _farm_residents:=true
var _was_first:=false
var _prior_mouse:Input.MouseMode
var _captured:=false
var _note_left:=0.

func setup(host:Node3D) -> void:
 game=host;name="FarmhouseVisit";layer=24
 var cottage:=game.world.get_node_or_null("Farmhouse") as Node3D
 if cottage:
  door=Door.new();game.world.add_child(door);door.setup(cottage)
  game.world.homestead.farmhouse_door=door
 overlay=Control.new();overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(overlay)
 overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 image=TextureRect.new();image.name="WalkableCottageFrame";image.mouse_filter=Control.MOUSE_FILTER_IGNORE
 image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_SCALE
 overlay.add_child(image);image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 marker=_label("·",28);marker.name="CottageAim"
 hint=_label("",18);hint.name="CottageInteraction"
 title=_label("",21);title.name="CottageRoomTitle"
 note=_label("",18);note.name="CottageNote"
 veil=ColorRect.new();veil.color=Color("252720");veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
 overlay.add_child(veil);veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 get_viewport().size_changed.connect(_fit)
 _fit();hide()
 set_process(true)

func _label(value:String,size:int) -> Label:
 var n:=Label.new();n.mouse_filter=Control.MOUSE_FILTER_IGNORE
 n.text=value;n.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 n.add_theme_font_override("font",FONT);n.add_theme_font_size_override("font_size",size)
 n.add_theme_color_override("font_color",Color("fff3d9"))
 n.add_theme_color_override("font_outline_color",Color("2d2b25"))
 n.add_theme_constant_override("outline_size",7)
 overlay.add_child(n)
 return n

func _fit() -> void:
 var size:=get_viewport().get_visible_rect().size
 if size.x<1. or size.y<1.:return
 if viewport!=null:
  var scale_factor:=minf(1.,minf(1600./size.x,960./size.y))
  viewport.size=Vector2i(size*scale_factor).max(Vector2i(320,180))
 marker.size=Vector2(36,36);marker.position=(size-marker.size)*.5
 hint.size=Vector2(minf(610.,size.x),43);hint.position=Vector2((size.x-hint.size.x)*.5,size.y-62.)
 title.size=Vector2(minf(720.,size.x),43);title.position=Vector2((size.x-title.size.x)*.5,13.)
 note.size=Vector2(minf(750.,size.x),42);note.position=Vector2((size.x-note.size.x)*.5,size.y-108.)

func can_enter() -> bool:
 if active or not is_instance_valid(door) or not door.installed or not Farm.construction.built("house"):return false
 var field:Node3D=game.field_control
 if not field.active or not field.first_person.can_walk() or field.airborne or field.shore.wet() or field._pending.is_valid():return false
 if game.world.lake_harbor.field==field or game.pipe_editor.active or game.order_field_locator.active:return false
 if game.hud.management_scroll.visible:return false
 return door.approach(field.global_position)

func enter() -> bool:
 if not can_enter():return false
 var field:Node3D=game.field_control
 active=true;stage="opening";elapsed=0.;_tier=Farm.construction.level("house")
 _farm_hud=game.hud.visible;_was_first=field.first_person.active;_prior_mouse=Input.mouse_mode
 _farm_world=game.world.visible;_farm_residents=game.residents.visible
 field.velocity=Vector2.ZERO
 marker.hide();hint.hide();title.hide();note.hide();image.hide()
 veil.color.a=0.;show()
 door.swing(0.)
 return true

func _create_room() -> void:
 viewport=SubViewport.new();viewport.name="PrivateCottageWorld"
 viewport.own_world_3d=true;viewport.transparent_bg=false
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(viewport)
 var world:=Node3D.new();world.name="CottageInterior";viewport.add_child(world)
 var environment:=WorldEnvironment.new();world.add_child(environment)
 var look:=Environment.new()
 look.background_mode=Environment.BG_COLOR;look.background_color=Color("69776c")
 look.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 look.ambient_light_color=Color("efded0");look.ambient_light_energy=.54
 look.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 environment.environment=look
 var diffuse:=DirectionalLight3D.new();world.add_child(diffuse)
 diffuse.rotation_degrees=Vector3(-48.,-38.,0.);diffuse.light_color=Color("f7deb3")
 diffuse.light_energy=.54;diffuse.shadow_enabled=true
 room=Rooms.new();room.build(world,_tier,game.world.buildings.house_wing_enabled)
 camera=Camera3D.new();camera.name="CottageEye";world.add_child(camera);camera.near=.045;camera.fov=69.
 camera.make_current()
 pos=room.start();yaw=0.;pitch=.125
 _update_eye();_fit()
 image.texture=viewport.get_texture();image.show()
 game.hud.hide()
 # The exterior continues its simulation without drawing an expensive second world.
 game.world.hide();game.residents.hide()
 marker.show();hint.show();title.text=Farm.construction.stage_name("house",_tier);title.show()
 _update_hint()

func leave() -> void:
 if not active or stage=="closing":return
 if stage=="opening":_restore();return
 stage="closing";elapsed=0.

func _restore() -> void:
 var field:Node3D=game.field_control
 var doorstep:Vector3=door.landing()
 if doorstep.is_finite():
  field.global_position=Vector3(doorstep.x,field.floor_height(Vector2(doorstep.x,doorstep.z)),doorstep.z)
  var direction:Vector3=door.house.global_basis.z.normalized()
  field.heading=atan2(direction.x,direction.z);field.rotation.y=field.heading
  field.avatar.reset_feet();field.velocity=Vector2.ZERO
  field._follow_y=field.position.y
  game._camera_target=field.position+Vector3.UP*.52
  # Exiting through a real door relocates the body and turns it naturally
  # toward the courtyard. This is a heading change, never a view-mode choice.
  if field.first_person.active:
   game._camera_yaw=rad_to_deg(atan2(-direction.x,-direction.z))
   field.first_person.pitch=7.
  game._update_camera()
 if _captured or Input.mouse_mode!=_prior_mouse:
  Input.mouse_mode=_prior_mouse if game.get_window().has_focus() else Input.MOUSE_MODE_VISIBLE
 _captured=false
 game.hud.visible=_farm_hud
 game.world.visible=_farm_world;game.residents.visible=_farm_residents;door.sync()
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  image.texture=null
  viewport.queue_free();viewport=null
 room=null;camera=null
 hide()
 active=false;stage="";elapsed=0.
 door.swing(0.)
 field.first_person.update_pointer()
 field._update_prompt()

func focus_lost() -> void:
 if active and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 _captured=false

func _exit_tree() -> void:
 if _captured and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _process(delta:float) -> void:
 if is_instance_valid(door):door.sync()
 if not active:return
 elapsed+=delta
 match stage:
  "opening":
   door.swing(smoothstep(0.,OPEN_TIME*.84,elapsed))
   veil.color.a=smoothstep(OPEN_TIME*.63,OPEN_TIME,elapsed)
   if elapsed>=OPEN_TIME:
    _create_room();stage="unveil";elapsed=0.
  "unveil":
   veil.color.a=1.-smoothstep(0.,.22,elapsed)
   if elapsed>=.22:stage="walk";elapsed=0.
  "walk":
   if game.get_window().has_focus():
    if DisplayServer.get_name()!="headless" and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
     Input.mouse_mode=Input.MOUSE_MODE_CAPTURED;_captured=true
    step(game._wasd(),delta)
   _note_left=maxf(0.,_note_left-delta)
   note.visible=_note_left>0.
   _update_hint()
  "closing":
   veil.color.a=smoothstep(0.,.19,elapsed)
   if elapsed>=.19:_restore()

func step(axis:Vector2,delta:float) -> void:
 if stage!="walk" or not axis.is_finite() or not is_finite(delta) or delta<=0.:return
 var normalized:=axis.limit_length()
 var move:Vector2=Vector2(normalized.x,-normalized.y).rotated(-yaw)*SPEED*minf(.12,delta)
 var parts:=maxi(1,ceili(move.length()/.047))
 move/=float(parts)
 for i in parts:
  var trial:=Vector2(pos.x+move.x,pos.y)
  if room.can_stand(trial):pos.x=trial.x
  trial=Vector2(pos.x,pos.y+move.y)
  if room.can_stand(trial):pos.y=trial.y
 _update_eye()

func _update_eye() -> void:
 camera.position=Vector3(pos.x,Rooms.EYE,pos.y)
 camera.rotation=Vector3(-pitch,yaw,0.)

func _target() -> String:
 if not is_instance_valid(camera) or room==null:return ""
 var best:="";var score:=.911
 var eye:=camera.global_position
 var ray:=-camera.global_basis.z
 for key:String in room.markers:
  var point:Vector3=room.markers[key]
  var distance:=eye.distance_to(point)
  var facing:=ray.dot(eye.direction_to(point))
  if distance<1.42 and facing>score:
   best=key;score=facing
 return best

func _update_hint() -> void:
 var key:=_target()
 var value:="WASD 移动   ·   鼠标环顾   ·   Esc 出门"
 match key:
  "lamp":value="E  "+("关掉桌灯" if room.lamp_enabled else "打开桌灯")
  "exit":value="E  推门回农场"
  "plans":value="E  查看今天的施工簿"
 hint.text=value

func _use() -> void:
 match _target():
  "exit":leave()
  "lamp":
   room.set_lamp(not room.lamp_enabled)
   _update_hint()
  "plans":
   var job:Dictionary=Farm.construction.active_job()
   var line:="今天暂无施工"
   if not job.is_empty():line=Farm.construction.site_name(job.id)+" · "+str(ceili(float(job.remaining)))+" 秒"
   note.text="%s　　木料 %d　石料 %d"%[line,Farm.construction.stock("wood"),Farm.construction.stock("stone")]
   _note_left=4.2;note.show()

func handle_input(event:InputEvent) -> bool:
 if not active:return false
 if event is InputEventKey and event.pressed and not event.echo:
  match event.keycode:
   KEY_ESCAPE:leave()
   KEY_F11:game.toggle_fullscreen()
   KEY_E:
    if stage=="walk":_use()
 elif stage=="walk" and event is InputEventMouseMotion:
  yaw=wrapf(yaw-deg_to_rad(event.screen_relative.x*.105),-PI,PI)
  pitch=clampf(pitch+deg_to_rad(event.screen_relative.y*.105),-deg_to_rad(MAX_LOOK),deg_to_rad(MAX_LOOK))
  _update_eye();_update_hint()
 elif stage=="walk" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  _use()
 return true
