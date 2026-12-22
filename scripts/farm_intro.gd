extends CanvasLayer
signal completed

var active=true
var game: Node3D
var screen: Control
var stage: Control
var film: Control
var enter_button: Button
var sound_button: Button
var score: AudioStreamPlayer
var _saved_pause=false
var _saved_world=true
var _saved_animals=true
var _elapsed=0.
var _entering=false
var _tween: Tween
var duration=6.05
var menu_ready:=false
var start_button: Button
var guide: Label

func setup(owner_game: Node3D):
 game=owner_game;layer=20;name="HandDrawnPrologue"
 _saved_pause=Farm.paused;_saved_world=game.world.visible;_saved_animals=game.residents.visible
 Farm.paused=true;game.hud.close_modals();game.hud.root.modulate.a=0.;game.world.hide();game.residents.hide()
 screen=Control.new();screen.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(screen)
 var backdrop=ColorRect.new();backdrop.color=Color("1e2b28");backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);screen.add_child(backdrop)
 stage=Control.new();stage.custom_minimum_size=Vector2(1920,1080);stage.size=Vector2(1920,1080);screen.add_child(stage)
 stage.clip_contents=true
 film=preload("res://scripts/intro_canvas.gd").new();film.size=Vector2(1920,1080);stage.add_child(film)
 enter_button=_button("跳到开始界面",Vector2(1650,22),Vector2(220,46),show_menu);enter_button.name="SkipPrologue"
 sound_button=_button("静音" if Farm.muted else "声音开",Vector2(1495,22),Vector2(145,46),_toggle_sound);sound_button.name="PrologueSound"
 start_button=_button("进入农场　›",Vector2(114,686),Vector2(270,74),enter);start_button.name="StartGame";start_button.hide();start_button.add_theme_font_size_override("font_size",32)
 for state in ["normal","hover","pressed","focus"]:
  var face:=StyleBoxFlat.new()
  face.bg_color=Color("efd5a1") if state=="normal" else (Color("fff1d1") if state=="hover" else Color("dcb97f"))
  face.set_corner_radius_all(12);face.set_border_width_all(2 if state=="focus" else 0);face.border_color=Color("ffffff")
  start_button.add_theme_stylebox_override(state,face)
 for ink in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
  start_button.add_theme_color_override(ink,Color("213b31"))
 guide=Label.new();guide.text="Esc / Enter  跳过片头";guide.position=Vector2(112,1018);guide.size=Vector2(1000,28);guide.add_theme_font_override("font",load("res://assets/ui/fonts/LXGWWenKaiScreen.ttf"));guide.add_theme_font_size_override("font_size",20);guide.add_theme_color_override("font_color",Color("fff3d5"));guide.add_theme_color_override("font_outline_color",Color("1e382fea"));guide.add_theme_constant_override("outline_size",4);stage.add_child(guide)
 score=AudioStreamPlayer.new();score.stream=load("res://assets/intro/prologue_score.wav");score.volume_db=-8.;add_child(score);score.play();score.finished.connect(func():
  if active and not _entering:score.play())
 get_viewport().size_changed.connect(_fit);_fit();film.seek(0.)

func _button(label: String,p: Vector2,s: Vector2,callback: Callable) -> Button:
 var b=Button.new();b.text=label;b.position=p;b.size=s;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 b.add_theme_font_override("font",load("res://assets/ui/fonts/LXGWWenKaiScreen.ttf"));b.add_theme_font_size_override("font_size",23)
 for state in ["normal","hover","pressed","focus"]:
  var style=StyleBoxFlat.new();style.bg_color=Color("40534a") if state=="hover" else Color("293c34");style.corner_radius_top_left=10;style.corner_radius_top_right=10;style.corner_radius_bottom_left=10;style.corner_radius_bottom_right=10
  b.add_theme_stylebox_override(state,style)
 stage.add_child(b);b.pressed.connect(callback);return b
func _fit():
 if not active or not is_instance_valid(stage):return
 var viewport_size=get_viewport().get_visible_rect().size;screen.size=viewport_size
 var factor=minf(viewport_size.x/1920.,viewport_size.y/1080.);stage.scale=Vector2.ONE*factor;stage.position=(viewport_size-Vector2(1920,1080)*factor)*.5
func _process(delta: float):
 if not active:return
 if game.music:game.music.volume_db=-80.
 if _entering:return
 score.volume_db=-80. if Farm.muted else -8.
 _elapsed+=delta;film.seek(_elapsed)
 if _elapsed>=duration and not menu_ready:show_menu()
func _toggle_sound():
 Farm.muted=not Farm.muted;sound_button.text="静音" if Farm.muted else "声音开";Farm.save_game()
func _input(event: InputEvent):
 if active and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_ESCAPE]:
  if menu_ready and event.keycode==KEY_ENTER:enter()
  elif not menu_ready:show_menu()
  get_viewport().set_input_as_handled()
func show_menu():
 if not active or _entering or menu_ready:return
 menu_ready=true;_elapsed=maxf(_elapsed,duration);film.seek(_elapsed);start_button.show();enter_button.hide()
 guide.position=Vector2(114,784)
 guide.text="第 %d 天　·　%d 位伙伴　｜　Enter 进入"%[Farm.day,Farm.animals.size()]
 preload("res://scripts/ui_motion.gd").reveal(start_button)

func enter():
 if not active or _entering:return
 if not menu_ready:show_menu();return
 _entering=true;enter_button.disabled=true;start_button.disabled=true
 game.world.visible=_saved_world;game.residents.visible=_saved_animals
 var camera: Camera3D=game.world.camera;var destination=camera.global_transform;var from=destination;from.origin+=camera.global_basis.z*1.4+Vector3.UP*.45;camera.global_transform=from
 _tween=create_tween().set_parallel(true)
 _tween.tween_property(screen,"modulate:a",0.,.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 _tween.tween_property(score,"volume_db",-80.,.75)
 _tween.tween_property(camera,"global_transform",destination,1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 _tween.tween_property(game.hud.root,"modulate:a",1.,.75).set_delay(.20)
 _tween.chain().tween_callback(finish)
func finish():
 if not active:return
 active=false
 if _tween:_tween.kill()
 score.stop();game.world.visible=_saved_world;game.residents.visible=_saved_animals;game.hud.root.modulate.a=1.;Farm.paused=_saved_pause
 game._update_camera();game._audio();game.hud.refresh();screen.queue_free();set_process(false)
 completed.emit()
