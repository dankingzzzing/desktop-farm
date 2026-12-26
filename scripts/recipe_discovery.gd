extends Control

const Book=preload("res://scripts/kitchen_ui.gd")
const FontFace=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")

var card: PanelContainer
var picture: TextureRect
var dish_name: Label
var stars: Label
var motion: Tween
var age:=0.0
var shown_count:=0

func _ready() -> void:
 name="RecipeDiscovery"
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 z_index=130
 card=PanelContainer.new()
 card.name="GoldenRecipeCard"
 card.mouse_filter=Control.MOUSE_FILTER_STOP
 card.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 card.gui_input.connect(_on_card_input)
 var frame:=StyleBoxFlat.new()
 frame.bg_color=Color("fff7e6")
 frame.border_color=Color("deb16a")
 frame.set_border_width_all(2)
 frame.set_corner_radius_all(21)
 frame.shadow_color=Color("8b59165a")
 frame.shadow_size=19
 frame.content_margin_top=14
 frame.content_margin_bottom=19
 frame.content_margin_left=26
 frame.content_margin_right=26
 card.add_theme_stylebox_override("panel",frame)
 add_child(card)
 card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 card.offset_left=-209
 card.offset_right=209
 card.offset_top=-225
 card.offset_bottom=114
 var column:=VBoxContainer.new()
 column.add_theme_constant_override("separation",6)
 column.mouse_filter=Control.MOUSE_FILTER_IGNORE
 card.add_child(column)
 _label(column,"食谱手账 · 点击收起",18,Color("916531"))
 _label(column,"发现新菜品",38,Color("704819"))
 picture=TextureRect.new()
 picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 picture.custom_minimum_size=Vector2(170,158)
 picture.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
 column.add_child(picture)
 dish_name=_label(column,"",28,Color("4d5b3a"))
 stars=_label(column,"",19,Color("9a6327"))
 hide()
 set_process(false)

func _label(parent: Node,value: String,font_size: int,tint: Color) -> Label:
 var label:=Label.new()
 label.text=value
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 label.mouse_filter=Control.MOUSE_FILTER_IGNORE
 label.add_theme_font_override("font",FontFace)
 label.add_theme_font_size_override("font_size",font_size)
 label.add_theme_color_override("font_color",tint)
 parent.add_child(label)
 return label

func on_harvest(item: Dictionary) -> void:
 if item.get("source")!="kitchen" or not item.get("discovered",false):return
 var product: String=item["product"]
 if motion:motion.kill()
 picture.texture=Book._book_icon(product)
 dish_name.text=Farm.PRODUCTS[product]["name"]
 stars.text="★".repeat(clampi(int(item.get("stars",1)),1,5))+"  ·  已写进食谱手账"
 shown_count+=1
 age=0.0
 card.pivot_offset=card.size*.5
 card.scale=Vector2.ONE*.78
 modulate.a=0.
 show()
 set_process(true)
 motion=create_tween().set_parallel()
 motion.tween_property(self,"modulate:a",1.,.22)
 motion.tween_property(card,"scale",Vector2.ONE,.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
 motion.chain().tween_interval(2.6)
 motion.chain().tween_property(self,"modulate:a",0.,.4)
 motion.chain().tween_callback(_finish)

func _on_card_input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
  card.accept_event()
  if motion:motion.kill()
  _finish()

func _finish() -> void:
 hide()
 set_process(false)

func _process(delta: float) -> void:
 age+=delta
 queue_redraw()

func _draw() -> void:
 if not is_instance_valid(card):return
 var centre:=card.get_rect().get_center()
 for ring in range(7,0,-1):
  draw_circle(centre,154.+ring*21.,Color(1.,.77,.27,.026))
 for i in 18:
  var phase:=fposmod(age*(.38+(i%3)*.11)+i*.167,1.)
  var angle:=i*2.399+phase*.24
  var point:=centre+Vector2(cos(angle),sin(angle))*(196.+phase*103.)
  var sparkle: float=(4.+float(i%5))*sin(phase*PI)
  if sparkle<.10:continue
  var tint:=Color(1.,.87,.46,.88*sin(phase*PI))
  draw_line(point-Vector2(0,sparkle*1.42),point+Vector2(0,sparkle*1.42),tint,1.4,true)
  draw_line(point-Vector2(sparkle,0),point+Vector2(sparkle,0),tint,1.1,true)
  draw_circle(point,sparkle*.21,tint,true,-1.,true)
