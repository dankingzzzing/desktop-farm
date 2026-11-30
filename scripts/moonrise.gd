extends ColorRect

const LANDSCAPE := preload("res://assets/story/valley_moonrise.png")
const MOON_SHADER := preload("res://shaders/story_moon.gdshader")
const FIRST_RADIUS := .084
const FINAL_RADIUS := .202

var _moon: ColorRect
var _moon_material: ShaderMaterial
var _caption: PanelContainer
var _chapter: Label
var _words: Label
var _leave: Button
var _sequence: Tween
var _restored:=false

func setup(hud: CanvasLayer) -> void:
 name = "Moonrise"
 theme = hud.root.theme
 color = Color("101b34")
 z_index = 200
 mouse_filter = Control.MOUSE_FILTER_STOP
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var art := TextureRect.new()
 art.name = "ValleyAtNight"
 art.texture = LANDSCAPE
 art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
 art.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(art)
 art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

 _moon = ColorRect.new()
 _moon.name = "GrowingMoon"
 _moon.color = Color.WHITE
 _moon.mouse_filter = Control.MOUSE_FILTER_IGNORE
 _moon_material = ShaderMaterial.new()
 _moon_material.shader = MOON_SHADER
 _moon.material = _moon_material
 add_child(_moon)

 _caption = hud.panel(self)
 var frame: StyleBoxFlat = hud.style(Color("111f36eb"),15,Color("5c6b89"))
 frame.shadow_size = 0
 frame.content_margin_left = 22.0
 frame.content_margin_right = 22.0
 frame.content_margin_top = 15.0
 frame.content_margin_bottom = 15.0
 _caption.add_theme_stylebox_override("panel",frame)
 var copy := VBoxContainer.new()
 copy.add_theme_constant_override("separation",8)
 _caption.add_child(copy)
 _chapter = hud.text(copy,"",17,Color("c4d2e8"))
 _words = hud.text(copy,"",26,Color("fff4d9"))
 _leave = hud.button(self,"跳过 · Esc",finish,"",Vector2(144,44))
 _leave.name = "CloseMoonrise"
 resized.connect(_layout)
 hide()

func play(restored: bool=false) -> void:
 if visible:return
 _restored=restored
 modulate.a = 0.0
 _chapter.text = "月心的回声" if _restored else "月亮的回信"
 _words.text = "「好久没有这么轻松了。\n溪谷的灯，你还看得见吗？」" if _restored else "「番茄有一点酸，蛋很软。\n谢谢你。」"
 _leave.text = "跳过 · Esc"
 _set_radius(FINAL_RADIUS if _restored else FIRST_RADIUS)
 show()
 _layout()
 _sequence = create_tween()
 _sequence.tween_property(self,"modulate:a",1.0,.32)
 _sequence.tween_interval(1.28)
 _sequence.tween_callback(_notice)
 _sequence.tween_method(_set_radius,FINAL_RADIUS if _restored else FIRST_RADIUS,FIRST_RADIUS if _restored else FINAL_RADIUS,2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 _sequence.tween_callback(_hold)

func _layout() -> void:
 var margin := clampf(minf(size.x,size.y)*.052,22.,70.)
 var extent := minf(size.x*.65,size.y*.72)
 _moon.size = Vector2.ONE*extent
 _moon.position = size*Vector2(.67,.32)-_moon.size*.5
 _leave.position = Vector2(size.x-margin-_leave.size.x,margin)
 _caption.size = Vector2(minf(574.,size.x-margin*2.),132.)
 _caption.position = Vector2(margin,size.y-margin-_caption.size.y)

func _set_radius(value: float) -> void:
 _moon_material.set_shader_parameter("moon_radius",value)

func _notice() -> void:
 _chapter.text = "溪谷入夜"
 _words.text = "湖面慢慢平静下来。\n月亮回到了原来的大小。" if _restored else "屋檐还是那么高。\n月亮却大了一圈。"

func _hold() -> void:
 _chapter.text = "后日谈 · 今晚吃什么" if _restored else "第一章 · 四百年没吃饭"
 _words.text = "「这次只要记得一人份。\n明天的晚饭，还能拜托你吗？」" if _restored else "月亮在信的末尾添了一句。\n「对了，明天也可以送一份吗？」"
 _leave.text = "回到农场"

func finish() -> void:
 if _sequence and _sequence.is_valid():_sequence.kill()
 hide()
