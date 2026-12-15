extends VBoxContainer

# One print plate: a scene above the gutter, the paper's own sparrow below.
# Its asides are captions, never simulated dialogue from a resident or a bid.
const INK:=Color("3b372d")
const PAPER:=Color("fff9e8")
const GOLD:=Color("dda355")
const RUST:=Color("ad573b")
const ASIDES:={
 "码头·夜炉":["末班船也赶上了\n热乎的草莓挞。","那张小纸条，\n这回装进了相框。"],
 "菜园·互助":["日期写在缸底，\n这可怎么看呀？","认准花围巾，\n就知道哪天开缸。"],
 "厨房·夜课":["嘘，听！\n是锅盖在唱歌。","咚、咚、咚！\n三条巷子都开饭。"],
 "巷口·换菜":["面包掰开，\n正好蘸一口汤。","多添一只碗，\n多认识一位街坊。"],
 "花房·新蜜":["第二片花瓣\n还没画完呢！","空奶瓶也能\n拼成一朵花。"],
 "山野·午餐":["没听见铃响？\n瞧一眼树上的篮子。","翻到最后一页，\n还是想吃松露。"],
 "街坊·日常":["喵。\n句号还在爪子下。","喵。"]
}
var rainy:=false
var sequel:=false
var ferry:=false
var _tone:=Color("e9d8b4")
var _lower:HBoxContainer

func compose(story: Dictionary,wet: bool,caption: Label) -> void:
 rainy=wet
 var tag:=str(story.get("tag",""))
 sequel=tag.ends_with("·回访")
 var base:=tag.trim_suffix("·回访")
 if ASIDES.has(base):caption.text=ASIDES[base][1 if sequel else 0]
 _tone=Color("dce5d9") if rainy else (Color("f3dbc0") if sequel else Color("f3e7c9"))
 custom_minimum_size.x=278
 size_flags_vertical=Control.SIZE_SHRINK_BEGIN
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_theme_constant_override("separation",8)
 # The inked scene is the first child, inset from its uneven frame.
 var scene:=get_child(0) as TextureRect
 scene.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 ferry=base=="码头·夜炉"
 if ferry:scene.texture=null
 _lower=HBoxContainer.new()
 _lower.custom_minimum_size.y=94
 _lower.add_theme_constant_override("separation",0)
 add_child(_lower)
 var spacer:=Control.new()
 spacer.custom_minimum_size.x=89
 _lower.add_child(spacer)
 var pad:=MarginContainer.new()
 pad.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 for side in ["left","right","top","bottom"]:
  pad.add_theme_constant_override("margin_"+side,15)
 _lower.add_child(pad)
 caption.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 pad.add_child(caption)
 _lower.item_rect_changed.connect(queue_redraw)

func _plate(points: PackedVector2Array,tone: Color,weight:=2.0) -> void:
 draw_colored_polygon(points,tone)
 points.append(points[0])
 draw_polyline(points,INK,weight,true)

func _stroke(points: PackedVector2Array,weight:=2.0) -> void:
 draw_polyline(points,INK,weight,true)

func _disc(at: Vector2,r: float,tone: Color) -> void:
 draw_circle(at,r,tone,true,-1.,true)
 draw_circle(at,r,INK,false,1.8,true)

func _bird() -> void:
 # The little press runner folds a newspaper under one wing.
 _plate([Vector2(25,49),Vector2(5,43),Vector2(22,60),Vector2(10,61),Vector2(35,69)],INK)
 _stroke([Vector2(37,69),Vector2(36,78),Vector2(43,78)])
 _stroke([Vector2(54,70),Vector2(54,78),Vector2(61,78)])
 _disc(Vector2(44,51),23,GOLD)
 _disc(Vector2(48,34),20,PAPER)
 _plate([Vector2(66,32),Vector2(78,36),Vector2(65,40)],GOLD,1.6)
 _plate([Vector2(21,30),Vector2(29,15),Vector2(45,10),Vector2(59,13),Vector2(67,22),Vector2(72,22),Vector2(74,25),Vector2(49,26),Vector2(33,32)],Color("47685c"))
 _stroke([Vector2(42,13),Vector2(49,17),Vector2(52,23)],1.4)
 _disc(Vector2(38,34),3.5,INK)
 if sequel:
  _stroke([Vector2(51,35),Vector2(55,32),Vector2(59,35)])
 else:_disc(Vector2(55,34),3.4,INK)
 draw_circle(Vector2(54,33),1.2,PAPER,true,-1.,true)
 draw_circle(Vector2(37,33),1.2,PAPER,true,-1.,true)
 draw_line(Vector2(31,41),Vector2(38,41),RUST,3,true)
 _plate([Vector2(24,45),Vector2(31,50),Vector2(63,49),Vector2(63,55),Vector2(30,56),Vector2(18,65),Vector2(18,59),Vector2(10,56)],RUST,1.7)
 _plate([Vector2(44,57),Vector2(71,49),Vector2(77,71),Vector2(52,77)],PAPER,1.6)
 draw_line(Vector2(50,60),Vector2(68,55),RUST,3,true)
 for i in 3:draw_line(Vector2(57,63+i*4),Vector2(70,59+i*4),INK,1.3,true)
 _plate([Vector2(26,54),Vector2(36,54),Vector2(51,63),Vector2(46,67),Vector2(34,66),Vector2(26,61)],Color("b77a4a"),1.7)
 if sequel:
  _stroke([Vector2(72,15),Vector2(76,8)])
  _stroke([Vector2(78,20),Vector2(84,16)])

# The morning edition and the return visit share the same bend in the
# river; only the latter gets the strawberry lantern described in chapter two.
func _night_ferry() -> void:
 var sky:=Color("45656a")
 var water:=Color("81a299")
 var lit:=Color("ffdb8c")
 draw_rect(Rect2(3,3,272,151),sky)
 draw_circle(Vector2(226,31),19,lit,true,-1.,true)
 draw_circle(Vector2(218,25),17,sky,true,-1.,true)
 for n in 12:
  var at:=Vector2(18+posmod(43*n,244),10+posmod(19*n,28))
  if at.distance_to(Vector2(226,31))>25.:
   draw_circle(at,1.4 if n%4==0 else .8,PAPER,true,-1.,true)
 _plate([Vector2(5,51),Vector2(54,35),Vector2(108,55),Vector2(146,49),Vector2(192,65),Vector2(253,46),Vector2(273,51),Vector2(273,91),Vector2(5,91)],Color("66867c"),1.3)
 for n in 11:
  var tx:=108+n*16
  var peak:=47+posmod(n*13,21)
  draw_colored_polygon([Vector2(tx,peak),Vector2(tx+11,86),Vector2(tx-11,86)],INK)
 draw_rect(Rect2(3,83,272,71),water)
 # Long streaks of light under the windows, short strokes of rippling ink.
 for n in 6:
  draw_line(Vector2(25+3*n,94+n*10),Vector2(94-6*n,94+n*10),lit,5.-n*.55,true)
 for n in 23:
  var p:=Vector2(7+posmod(57*n,241),89+posmod(31*n,63))
  draw_line(p,p+Vector2(7+n%7*3,0),sky,1.6,true)
 # Quayside bakehouse, warm oven and a plume that curls into the sky.
 _plate([Vector2(18,89),Vector2(18,54),Vector2(55,26),Vector2(91,54),Vector2(91,89)],PAPER)
 draw_rect(Rect2(72,30,10,20),INK)
 _plate([Vector2(10,57),Vector2(55,19),Vector2(99,57),Vector2(91,60),Vector2(55,30),Vector2(18,60)],RUST,2.5)
 _disc(Vector2(55,44),6,lit)
 for i in 3:
  draw_rect(Rect2(24+22*i,61,17,28),INK)
  draw_rect(Rect2(26+22*i,63,13,19),lit)
  draw_line(Vector2(32+22*i,64),Vector2(32+22*i,83),INK,1.5,true)
  draw_line(Vector2(26+22*i,70),Vector2(40+22*i,70),INK,1.5,true)
 draw_rect(Rect2(4,88,104,6),INK)
 for x in [12,78,100]:draw_rect(Rect2(x,84,5,23),INK)
 draw_polyline([Vector2(77,25),Vector2(81,20),Vector2(94,19),Vector2(103,14),Vector2(123,14)],PAPER,2.,true)
 # The boat drifts in from the right; its bow breaks the moonlit water.
 _plate([Vector2(145,113),Vector2(145,87),Vector2(225,87),Vector2(225,113)],PAPER)
 for x in [150,169,188,207]:
  draw_rect(Rect2(x,92,14,15),INK)
  draw_rect(Rect2(x+2,94,10,11),lit)
 _plate([Vector2(136,88),Vector2(144,81),Vector2(227,81),Vector2(234,88)],RUST)
 _plate([Vector2(112,111),Vector2(250,111),Vector2(236,130),Vector2(134,130)],INK)
 draw_line(Vector2(124,115),Vector2(242,115),PAPER,2.,true)
 for x in [145,186,222]:draw_circle(Vector2(x,122),3.,GOLD,true,-1.,true)
 draw_polyline([Vector2(102,127),Vector2(121,124),Vector2(139,132),Vector2(214,132)],PAPER,2.,true)
 _stroke([Vector2(164,81),Vector2(164,62),Vector2(140,62),Vector2(140,66)])
 if sequel:
  draw_circle(Vector2(140,73),18,Color("ffd07c59"),true,-1.,true)
  _disc(Vector2(140,73),8,Color("d75541"))
  draw_circle(Vector2(137,71),2.5,PAPER,true,-1.,true)
  for i in 3:draw_line(Vector2(149+i*3,136+i*6),Vector2(179-i*6,136+i*6),RUST,2.,true)

func _draw() -> void:
 if not _lower or _lower.size.y<=0:return
 var w:=size.x
 var edge:=_lower.position.y-8
 _plate([Vector2(1,2),Vector2(w-2,1),Vector2(w-1,edge-2),Vector2(2,edge+1)],_tone)
 for side in [0,1]:
  for x in 5:
   for y in 13:
    var u:=10+x*8+4*(y%2)
    draw_circle(Vector2(u if side==0 else w-u,12+y*11),1.5-.22*x,Color("b9ac8b"),true,-1.,true)
 if ferry:_night_ferry()
 var h:=_lower.size.y
 draw_set_transform(_lower.position)
 _plate([Vector2(1,1),Vector2(w-2,-2),Vector2(w-1,h-1),Vector2(2,h-2)],Color("cadace") if not rainy else Color("cedbe0"))
 _plate([Vector2(92,10),Vector2(w-11,8),Vector2(w-8,h-11),Vector2(91,h-9),Vector2(92,h*.55),Vector2(77,h*.42),Vector2(93,h*.42)],PAPER,1.7)
 draw_set_transform(_lower.position+Vector2(2,(h-87)*.5))
 _bird()
