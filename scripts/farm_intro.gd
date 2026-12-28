extends CanvasLayer
signal completed
const BodyFace=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
const LogoFace=preload("res://assets/ui/fonts/ZCOOLKuaiLe-Regular.ttf")
var active:=true
var game:Node3D
var screen:=Control.new()
var stage:=Control.new()
var film=preload("res://scripts/farm_arrival_film.gd").new()
var sound=preload("res://scripts/farm_arrival_audio.gd").new()
var enter_button:Button
var sound_button:Button
var start_button:Button
var logo:=Control.new()
var titles:=preload("res://scripts/orchard_titles.gd").new()
const EDITION:="orchard-1"
const SEEN:="arrival-j9-seen"

static func seen(folder:String)->bool:
 var file:=folder.path_join(SEEN)
 return FileAccess.file_exists(file) and FileAccess.get_file_as_string(file).strip_edges()==EDITION

var duration:=22.
var menu_ready:=false
var _elapsed:=0.
var _entering:=false
var _saved_pause:=false
var _first_visit:=false
var _was_first_person:=false
var _hud_was_visible:=true
var _field_prompt_visible:=false
var _restore_yaw:=0.
var _restore_pitch:=0.
var _previous_camera:Camera3D
var _controls_awake_until:=1.1
var _bars:Array[ColorRect]=[]
var _dawn_fade:=ColorRect.new()
var _film_aa:=false
var _saved_taa:=false
var _saved_msaa:=Viewport.MSAA_DISABLED
var _film_transparency_override:=false

func setup(owner_game:Node3D,first_visit:bool=false)->void:
 game=owner_game;layer=20;name="ValleyArrival";_first_visit=first_visit
 _saved_pause=Farm.paused;_was_first_person=game.field_control.first_person.active
 _restore_yaw=game._camera_yaw;_restore_pitch=game.field_control.first_person.pitch
 _previous_camera=get_viewport().get_camera_3d()
 game.field_control.first_person.update_pointer()
 Farm.paused=true;game.hud.close_modals()
 _hud_was_visible=game.hud.root.visible;game.hud.root.hide()
 _field_prompt_visible=game.field_control.prompt.visible;game.field_control.prompt.hide()
 # Motion-only stability on the high quality opaque presentation. Do not
 # alter the player's permanent quality or desktop transparency settings.
 var viewport:=get_viewport()
 if game.desktop_mode and viewport.transparent_bg:
  _film_transparency_override=true;viewport.transparent_bg=false
 if DisplayServer.get_name()!="headless" and Farm.quality==1 and not game.desktop_mode and not viewport.transparent_bg and RenderingServer.get_current_rendering_method()=="forward_plus":
  _saved_taa=viewport.use_taa;_saved_msaa=viewport.msaa_3d;_film_aa=true
  viewport.use_taa=true;viewport.msaa_3d=Viewport.MSAA_DISABLED
 game.add_child(film);film.setup(game)
 add_child(sound);sound.setup(game.music)
 add_child(screen);screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 screen.mouse_filter=Control.MOUSE_FILTER_STOP
 # A short optical reveal over the live world, behind all accessible controls.
 _dawn_fade.color=Color("212b25");_dawn_fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 screen.add_child(_dawn_fade);_dawn_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for lower in [false,true]:
  var bar:=ColorRect.new();bar.color=Color("182221");bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
  screen.add_child(bar);_bars.append(bar)
 screen.add_child(titles)
 screen.add_child(stage);stage.size=Vector2(1920.,1080.);stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
 stage.add_child(logo);logo.position=Vector2(128,368);logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var eyebrow:=_label("A   L I T T L E   M E A D O W",Vector2(5,0),22,BodyFace);logo.add_child(eyebrow)
 var title:=_label("桌面农场",Vector2(0,54),112,LogoFace);logo.add_child(title)
 var line:=ColorRect.new();line.color=Color("e2ca92");line.position=Vector2(4,37);line.size=Vector2(100,3);logo.add_child(line)
 logo.modulate.a=0.
 enter_button=_button("跳过片头  Esc",Vector2(1630,86),Vector2(210,54),show_menu)
 sound_button=_button("声音关闭" if Farm.muted else "声音开启",Vector2(1442,86),Vector2(172,54),_toggle_sound)
 start_button=_button("进入农场    ›",Vector2(132,611),Vector2(282,78),_start_from_button);start_button.hide()
 for b in [enter_button,sound_button]:
  # The bright dawn skyline can be nearly white; retain the existing
  # dark rounded button backing while controls are awake for legibility.
  b.flat=false;b.modulate.a=.92
  b.mouse_entered.connect(_wake_controls);b.focus_entered.connect(_wake_controls)
 start_button.add_theme_font_size_override("font_size",32)
 for state in ["normal","hover","pressed","focus"]:
  var frame:=start_button.get_theme_stylebox(state) as StyleBoxFlat
  frame.bg_color=Color("ffd179") if state=="normal" else Color("ffebae")
  frame.set_corner_radius_all(39)
  frame.border_color=Color("fff0bf")
  if state=="focus":
   frame.bg_color=Color.TRANSPARENT
   frame.set_expand_margin_all(5)
  start_button.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",Color("163f38"))
 get_viewport().size_changed.connect(_fit);_fit()
 # UI is drawn in screen space; there is no 2D scenery behind the title.
 sound.seek(0.,Farm.muted)

func _label(caption:String,at:Vector2,size_px:int,font:Font)->Label:
 var l:=Label.new();l.text=caption;l.position=at;l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 l.add_theme_font_override("font",font);l.add_theme_font_size_override("font_size",size_px)
 l.add_theme_color_override("font_color",Color("fff2d6"));l.add_theme_color_override("font_shadow_color",Color("142825d9"))
 l.add_theme_constant_override("shadow_offset_x",2);l.add_theme_constant_override("shadow_offset_y",3)
 return l
func _button(caption:String,at:Vector2,extent:Vector2,action:Callable)->Button:
 var b:=Button.new();stage.add_child(b);b.text=caption;b.position=at;b.size=extent
 b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.add_theme_font_override("font",BodyFace);b.add_theme_font_size_override("font_size",23)
 for state in ["normal","hover","pressed","focus"]:
  var style:=StyleBoxFlat.new();style.bg_color=Color("213b32cf") if state=="normal" else Color("385447")
  style.set_corner_radius_all(9);style.set_border_width_all(2 if state=="focus" else 1);style.border_color=Color("d6cbaa85")
  b.add_theme_stylebox_override(state,style)
 b.pressed.connect(action);return b
func _fit()->void:
 if not active:return
 var extent:=get_viewport().get_visible_rect().size
 var factor:=minf(extent.x/1920.,extent.y/1080.)
 stage.scale=Vector2.ONE*factor;stage.position=(extent-Vector2(1920,1080)*factor)*.5
 for i in _bars.size():
  var h:=maxf(0.,(extent.y-extent.x/1.91)*.5)
  _bars[i].size=Vector2(extent.x,h);_bars[i].position=Vector2(0.,extent.y-h if i==1 else 0.)
func _process(delta:float)->void:
 if not active or _entering:return
 if menu_ready:
  titles.present(duration,delta)
  return
 _elapsed=minf(duration,_elapsed+delta);film.seek(_elapsed,delta);sound.seek(_elapsed,Farm.muted)
 titles.present(_elapsed,delta)
 _dawn_fade.modulate.a=1.-smoothstep(0.,.72,_elapsed)
 var alpha:=1.-smoothstep(_controls_awake_until,_controls_awake_until+.55,_elapsed)
 enter_button.modulate.a=alpha*.92;sound_button.modulate.a=alpha*.92
 logo.modulate.a=smoothstep(20.25,20.87,_elapsed)
 logo.position.y=368.+(1.-logo.modulate.a)*26.
 if _elapsed>=20.72:
  start_button.show();start_button.modulate.a=smoothstep(20.72,21.06,_elapsed)
 if _elapsed>=duration:show_menu()
func _restore_viewport()->void:
 if _film_aa or _film_transparency_override:
  var viewport:=get_viewport()
  if is_instance_valid(viewport):
   if _film_aa:viewport.use_taa=_saved_taa;viewport.msaa_3d=_saved_msaa
   if _film_transparency_override:viewport.transparent_bg=true
  _film_aa=false;_film_transparency_override=false

func _exit_tree()->void:
 # A scene reload or application exit can interrupt an active prologue;
 # the viewport is shared by the next scene, so do not leak the override.
 _restore_viewport()
 if active and is_instance_valid(game):Farm.paused=_saved_pause

func _wake_controls()->void:
 _controls_awake_until=_elapsed+2.4
 if is_instance_valid(enter_button):enter_button.modulate.a=.92
 if is_instance_valid(sound_button):sound_button.modulate.a=.92
func _input(event:InputEvent)->void:
 if not active or _entering:return
 if event is InputEventMouseMotion and event.relative.length_squared()>3.:_wake_controls()
 if event is InputEventKey and event.keycode==KEY_TAB:_wake_controls()
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:
   if not menu_ready:show_menu()
   elif event.keycode!=KEY_ESCAPE:enter()
   get_viewport().set_input_as_handled()
func _toggle_sound()->void:
 Farm.muted=not Farm.muted;sound_button.text="声音关闭" if Farm.muted else "声音开启"
 sound.seek(_elapsed,Farm.muted)
 # Explicit settings edits are distinct from the cinematic; no new save
 # schema. A playback or skip alone never writes farm.json.
 Farm.save_game()
func show_menu()->void:
 if not active or _entering or menu_ready:return
 menu_ready=true;_elapsed=duration;film.seek(duration,0.);sound.silence();_dawn_fade.modulate.a=0.
 titles.present(duration,0.)
 logo.position.y=368.
 logo.modulate.a=1.;start_button.modulate.a=1.;start_button.show();enter_button.hide();sound_button.modulate.a=.92
 start_button.grab_focus()
func _start_from_button()->void:
 if not menu_ready:show_menu()
 enter()
func enter()->void:
 if not menu_ready:show_menu();return
 if not active or _entering:return
 _entering=true;start_button.disabled=true
 var fade:=create_tween();fade.tween_property(screen,"modulate:a",0.,.28).set_trans(Tween.TRANS_SINE)
 fade.tween_callback(finish)
func finish()->void:
 if not active:return
 active=false
 var aim:float=film.end_yaw;var tilt:float=film.end_pitch
 sound.silence();film.teardown();Farm.paused=_saved_pause
 _restore_viewport()
 if is_instance_valid(_previous_camera):_previous_camera.current=true
 game.hud.root.visible=_hud_was_visible;game.field_control.prompt.visible=_field_prompt_visible
 if _first_visit:
  var marker:=FileAccess.open(Farm.primary_save_dir.path_join(SEEN),FileAccess.WRITE)
  if marker:marker.store_line(EDITION);marker.close()
  else:push_warning("Opening preference could not be saved; the next visit can still skip.")
 if game.field_control.first_person.active:
  game._camera_yaw=aim if _first_visit else _restore_yaw
  game.field_control.first_person.pitch=tilt if _first_visit else _restore_pitch
  game.field_control.first_person.update_pointer()
 game._update_camera();game._audio();game.hud.refresh();screen.queue_free();sound.queue_free();set_process(false);set_process_input(false);completed.emit()
