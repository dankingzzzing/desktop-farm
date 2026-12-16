extends Control

# Original ink-and-wash plates, drawn into the field guide only. The recorded
# light, weather and pose are not a screenshot or a live feed from the farm.
const INK:=Color("503f32")
const CREAM:=Color("fff0cf")
var _note: Dictionary={}

func paint(note: Dictionary) -> void:
 _note=note
 queue_redraw()

func _oval(at: Vector2,rx: float,ry: float,color: Color,angle: float=0.) -> void:
 var points:=PackedVector2Array()
 for i in 32:
  var a:=TAU*i/32.
  points.append(at+Vector2(cos(a)*rx,sin(a)*ry).rotated(angle))
 draw_colored_polygon(points,color)

func _line(points: PackedVector2Array,color: Color,width:=3.) -> void:
 draw_polyline(points,color,width,true)
 draw_circle(points[0],width*.5,color,true,-1.,true)
 draw_circle(points[-1],width*.5,color,true,-1.,true)

func _draw() -> void:
 var scale_factor:=minf(size.x/540.,size.y/252.)
 draw_set_transform((size-Vector2(540,252)*scale_factor)*.5,0.,Vector2.ONE*scale_factor)
 var minute: int=_note.get("minute",760)
 var rain: bool=_note.get("rain",false)
 var night:=minute<360 or minute>=1230
 var habit: String=_note.get("habit","")
 var kind: String=_note.get("species","")
 if _note.has("scene"):
  match _note.scene:
   "wings":_flower_visit(_note.blue)
   "glow":_lights()
   "boat":_rain_boat(night)
  return
 var sky:=Color("566985") if night else (Color("b4cecb") if rain else Color("fae1ad"))
 var leaf:=Color("435b67") if night else Color("86a47a")
 _oval(Vector2(270,131),244,117,sky)
 if not rain:
  draw_circle(Vector2(381,70),31.,Color("ffefc7") if night else Color("f5ae60"),true,-1.,true)
  if night:
   draw_circle(Vector2(392,62),27.,sky,true,-1.,true)
   for star in [Vector2(125,78),Vector2(331,47),Vector2(286,34),Vector2(409,91),Vector2(174,52)]:
    draw_circle(star,2.,CREAM,true,-1.,true)
 else:
  for i in 44:
   var p:=Vector2(102+i*83%338,50+i*53%80)
   draw_line(p,p+Vector2(-4,10),Color("e2efe6"),1.6,true)
 _oval(Vector2(161,148),139,54,leaf.lightened(.22),-.16)
 _oval(Vector2(378,157),139,64,leaf,.12)
 for mark in [Vector3(78,158,.84),Vector3(110,160,1.25),Vector3(141,164,.72),Vector3(428,163,.8),Vector3(464,166,1.08)]:
  var foot:=Vector2(mark.x,mark.y)
  draw_line(foot,foot-Vector2(0,70)*mark.z,INK,3.,true)
  for k in 3:
   var center: Vector2=foot-Vector2(0,16+k*18)*mark.z
   var edge: Vector2=Vector2(29-k*6,0)*mark.z
   draw_colored_polygon(PackedVector2Array([center-edge,center-Vector2(0,46)*mark.z,center+edge]),leaf.darkened(.21+k*.06))
 _oval(Vector2(269,191),253,48,leaf.lightened(.33))
 var water:=kind=="turtle" or habit=="drink" or kind==""
 if water:
  _oval(Vector2(315,207),202,36,Color("739aa3") if night else Color("80b6b0"),-.04)
  for i in 14:
   var p:=Vector2(162+i*71%321,197+i*7%34)
   draw_line(p,p+Vector2(7+i%4*6,0),Color("fbf2d3cb"),2.,true)
 if habit=="drink":
  _oval(Vector2(218,192),105,28,leaf.lightened(.33))
  _oval(Vector2(324,227),49,6,Color("5c777979"))
  _oval(Vector2(351,225),26,10,Color("b27d57ac"),-.18)
  _oval(Vector2(365,216),14,7,Color("fff0cf9b"))
  _line([Vector2(316,221),Vector2(340,221),Vector2(350,223),Vector2(384,221)],Color("fffdebba"),1.9)
  _line([Vector2(345,209),Vector2(365,211),Vector2(385,209)],CREAM,1.9)
 if kind=="turtle":_turtle(habit)
 elif kind!="":_quadruped(kind,habit)
 else:
  for mark in [Vector2(227,76),Vector2(278,64),Vector2(305,91)]:
   _line([mark+Vector2(-12,-6),mark+Vector2(-5,-4),mark,mark+Vector2(6,-5),mark+Vector2(11,-6)],INK,2.2)
 for i in 19:
  var p:=Vector2(53+i*87%412,186+i*5%30)
  if p.x>155 and p.x<420:continue
  _line([p+Vector2(-5,-8),p,p+Vector2(3,-11)],leaf.darkened(.36),2.)
  if i%3==0:draw_circle(p+Vector2(3,-11),3.,CREAM,true,-1.,true)

func _turtle(habit: String) -> void:
 var bask:=habit=="bask"
 var c:=Vector2(260,151 if bask else 179)
 if bask:
  _oval(c+Vector2(0,39),108,33,Color("8c8870"))
  _oval(c+Vector2(-7,33),96,24,Color("bda888"))
 elif habit in ["shoreward","return"]:
  var bank:=Vector2(425 if habit=="shoreward" else 147,187)
  _oval(bank,63,24,Color("8c8870"))
  _oval(bank+Vector2(0,-5),58,18,Color("bda888"))
  if habit=="return":
   for i in 3:
    _oval(Vector2(188-i*17,219+i*4),16-i*4,1.4,CREAM)
 for dx in [-42,36]:
  _oval(c+Vector2(dx,18),24,10,Color("6f7c48"),-.6 if dx<0 else (.76 if habit=="shoreward" else .38))
 _oval(c+Vector2(68,-6),32,20,INK,-.24)
 _oval(c+Vector2(68,-6),29,17,Color("bec871"),-.24)
 draw_circle(c+Vector2(77,-11),3.4,INK,true,-1.,true)
 _line([c+Vector2(83,-2),c+Vector2(88,-1),c+Vector2(96,-5)],INK,1.7)
 _oval(c+Vector2(-6,-9),65,40,INK)
 _oval(c+Vector2(-6,-9),62,37,Color("537252"))
 for s in [Vector2(-43,-17),Vector2(-8,-29),Vector2(26,-17),Vector2(-17,0)]:
  _oval(c+s,15,11,Color("819956"),s.x*.009)
 _oval(c+Vector2(-6,14),70,11,INK)
 _oval(c+Vector2(-6,14),68,8,Color("d6b262"))
 if not bask:
  for i in 3:
   var p:=c+Vector2(-88+i*26,21+i*7)
   draw_line(p,p+Vector2(128-i*18,0),CREAM,2.3,true)

func _quadruped(kind: String,habit: String) -> void:
 var horse:=kind=="horse"
 var deer:=kind=="deer_forest"
 var rests:=habit=="rest"
 var low:=habit in ["graze","drink"]
 var fur:=Color("ac653a") if horse else (Color("d58b4f") if deer else Color("b0a386"))
 var c:=Vector2(244,167 if rests else 122)
 _oval(Vector2(236,204),86,10,Color("3d542b40"))
 if not rests:
  for i in 4:
   var foot:=c+Vector2([-63,-40,29,52][i],81 if i%2 else 78)
   var knee:=foot+Vector2(7 if i<2 else -4,-33)
   _line([c+Vector2(foot.x-c.x,4),knee,foot],INK,11. if horse else 8.)
   _line([c+Vector2(foot.x-c.x,4),knee,foot-Vector2(0,6)],fur.darkened(.18 if i%2==0 else 0.),7. if horse else 5.)
 else:
  _oval(c+Vector2(-47,29),34,9,INK)
  _oval(c+Vector2(48,29),36,9,INK)
 if horse:
  _line([c+Vector2(-62,-18),c+Vector2(-81,-6),c+Vector2(-94,29),c+Vector2(-112,38)],INK,15.)
 else:_oval(c+Vector2(-74,-17),15,8,CREAM,.42)
 _oval(c,80,39,INK)
 _oval(c,77,36,fur)
 _oval(c+Vector2(0,22),53,11,CREAM)
 if deer:
  for i in 9:
   draw_circle(c+Vector2(-54+i*7,-18+i*i%19),2.7,CREAM,true,-1.,true)
 var head:=c+(Vector2(108,49 if habit=="drink" else 41) if low else Vector2(78,-48))
 var tilt: float=.93 if low else .40
 _line([c+Vector2(42,0),head],INK,45. if horse else 36.)
 _line([c+Vector2(42,0),head],fur,39. if horse else 31.)
 _oval(c+Vector2(40,0),32,27,fur)
 if deer:
  var base:=head+Vector2(-9,-14)
  _line([base,base+Vector2(-17,-13),base+Vector2(-22,-29)],INK,4.)
  _line([base+Vector2(-16,-13),base+Vector2(-30,-14),base+Vector2(-40,-21)],INK,3.)
  _line([base+Vector2(-7,-6),base+Vector2(-5,-21)],INK,3.)
 if horse:_line([c+Vector2(38,-20),head+Vector2(-9,-18),head+Vector2(3,-20)],INK,13.)
 elif not deer:
  for n in 2:
   var horn:=head+Vector2(-6+n*15,-14)
   _line([horn,horn+Vector2(-13,-20),horn+Vector2(-31,-27)],INK,6.)
 for s in [-1,1]:
  _oval(head+Vector2(s*13,-19),8,16,INK,s*.53)
  _oval(head+Vector2(s*13,-19),6,14,fur,s*.53)
  _oval(head+Vector2(s*13,-19),3,10,Color("efb494"),s*.53)
 var nose:=head+Vector2.from_angle(tilt)*(30 if horse else 22)
 _oval(head,34 if horse else 28,22,INK,tilt)
 _oval(head,32 if horse else 26,20,fur,tilt)
 _oval(nose,17,12,CREAM,tilt)
 draw_circle(nose+Vector2.from_angle(tilt)*10,3.,INK,true,-1.,true)
 if rests:_line([head+Vector2(-5,-5),head+Vector2(0,-3),head+Vector2(5,-5)],INK,2.5)
 else:
  draw_circle(head+Vector2(5,-5),4.,INK,true,-1.,true)
  draw_circle(head+Vector2(6,-6),1.3,CREAM,true,-1.,true)
 _oval(head+Vector2(-3,3),5,3,Color("efac85"))

# Full-bleed vignettes for the three non-animal leaves. The first visit
# determines the wing colours and whether the rainy harbour was lit at night.
func _flower_visit(blue: bool) -> void:
 _oval(Vector2(277,126),220,112,Color("f6dfac"),-.05)
 _oval(Vector2(394,150),123,58,Color("cfce88"),.21)
 _oval(Vector2(163,173),145,64,Color("afc581"),-.15)
 _oval(Vector2(343,198),151,45,Color("8eac71"),.04)
 for stem in [Vector3(120,173,.66),Vector3(203,193,.75),Vector3(415,163,.9),Vector3(347,189,.56),Vector3(289,151,1.15)]:
  var head:=Vector2(stem.x,stem.y)
  var foot:=Vector2(stem.x+13.,225.-absf(280.-stem.x)*.09)
  _line([head,head.lerp(foot,.43)+Vector2(7,0),foot],Color("47694f"),4.)
  _oval(foot-Vector2(12,8),21.*stem.z,6.,Color("507653"),.46)
  _oval(foot+Vector2(10,-16),16.*stem.z,5.,Color("648654"),-.84)
  for i in 9:
   var d:=Vector2.from_angle(TAU*i/9.)
   _oval(head+Vector2(d.x,d.y*.65)*16.*stem.z,13.*stem.z,6.*stem.z,Color("fffbee"),d.angle())
  _oval(head,10.*stem.z,7.*stem.z,Color("e59439"),-.10)
  _oval(head-Vector2(2,2),6.*stem.z,3.*stem.z,Color("ffd25f"))
 var silk:=Color("6dd2e4") if blue else Color("ffedbb")
 var edge:=Color("375b93") if blue else Color("eb6d31")
 var centre:=Vector2(258,104)
 for side in [-1.,1.]:
  var top:=centre+Vector2(side*42,-28 if side<0. else -18)
  var low:=centre+Vector2(side*31,12)
  _oval(low,32,23,INK,-side*.25)
  _oval(low,29,20,edge,-side*.25)
  _oval(low-Vector2(side*7,3),23,15,silk,-side*.25)
  _oval(top,57,28,INK,-side*.54)
  _oval(top,54,25,edge,-side*.54)
  _oval(top+Vector2(-side*14,8),39,23,silk,-side*.54)
  for i in 4:
   var spot:=top+Vector2(side*(19+i*6),-31+i*i*2.)
   draw_circle(spot,3.6-i*.35,CREAM,true,-1.,true)
  _line([centre,top+Vector2(side*8,-11)],INK,1.65)
  _line([centre,top+Vector2(side*19,6)],INK,1.65)
  _line([centre+Vector2(0,-14),centre+Vector2(side*5,-31),centre+Vector2(side*13,-35)],INK,1.8)
 _oval(centre,5.5,22.,INK,-.12)
 draw_circle(centre-Vector2(2,17),7.,INK,true,-1.,true)
 for i in 17:
  var tip:=Vector2(69.+i*7.,118.-sin(i*.38)*15.-i*1.8)
  draw_circle(tip,1.4+sin(i*1.2)*.4,Color("a66f47"),true,-1.,true)

func _lights() -> void:
 _oval(Vector2(270,127),225,115,Color("4e6382"))
 _oval(Vector2(280,138),220,101,Color("677f94"))
 for point in [Vector2(219,45),Vector2(263,68),Vector2(342,61),Vector2(303,46)]:
  draw_circle(point,1.5,CREAM,true,-1.,true)
 _oval(Vector2(254,172),236,62,Color("38586a"),.03)
 _oval(Vector2(304,189),209,49,Color("244457"),-.06)
 for tree in [Vector3(119,190,1.),Vector3(181,151,.74),Vector3(369,146,.70),Vector3(403,187,1.18),Vector3(459,192,.84)]:
  var at:=Vector2(tree.x,tree.y)
  var bark:=Color("223b47")
  var glow_side:=1. if tree.x<260. else -1.
  _line([at,at+Vector2(0,-125)*tree.z],bark,13.*tree.z)
  _line([at+Vector2(glow_side*4,-6),at+Vector2(glow_side*4,-77)*tree.z],Color("678472"),2.)
  for j in 3:
   var rise: float=(76+j*24)*tree.z
   _oval(at-Vector2(0,rise),51*tree.z-j*7,(21+j*2)*tree.z,bark if j==0 else Color("2a4954"),.13*glow_side)
 _oval(Vector2(212,210),157,30,Color("223b47"),.06)
 for i in 14:
  var root:=Vector2(80.+i*29+5.*sin(i*2.),211.+10.*sin(.7*i))
  for j in 3:
   _oval(root+Vector2(10.*(j-1),-12.),4.,15.+6.*cos(i*1.6+j),Color("496e65") if j%2 else Color("254b49"),.72*(j-1)+.32*sin(i*2.+j))
 # The dots weave through the clearing in two broken arcs. Keep the
 # brighter ink near the paper's centre, not in a regular particle grid.
 for glint in [Vector3(83,162,.55),Vector3(116,186,.95),Vector3(132,149,.42),Vector3(167,129,.87),
    Vector3(155,100,.35),Vector3(202,107,.61),Vector3(210,75,.31),Vector3(210,185,.47),
    Vector3(277,196,.55),Vector3(319,87,.50),Vector3(327,163,.72),Vector3(353,120,.92),
    Vector3(372,89,.32),Vector3(408,158,.41),Vector3(419,178,.91),Vector3(468,133,.47)]:
  var fly:=Vector2(glint.x,glint.y)
  for radius in [17.,10.,6.]:
   _oval(fly,radius*glint.z,radius*glint.z,Color("e1ef7330"))
  draw_circle(fly,3.5*glint.z,Color("feff97"),true,-1.,true)
 var insect:=Vector2(269,137)
 _oval(insect,41.,41.,Color("fff8801f"))
 _oval(insect,29.,29.,Color("fffa9429"))
 _oval(insect+Vector2(-9,-13),15.,6.,Color("cfede5"),.82)
 _oval(insect+Vector2(9,-15),12.,6.,Color("a8d7d7"),-1.)
 _oval(insect+Vector2(4,0),17.,7.,Color("253940"),-.47)
 _oval(insect-Vector2(7,-5),10.,7.,Color("fffc77"),-.46)
 _line([Vector2(215,169),Vector2(235,164),Vector2(248,153)],Color("faf5a4"),1.5)

func _rain_boat(night: bool) -> void:
 var sky:=Color("4d6077") if night else Color("b6d6d4")
 var ridge:=Color("334961") if night else Color("799fa0")
 var lake:=Color("456c80") if night else Color("75aead")
 _oval(Vector2(267,131),232,115,sky)
 for i in 4:
  _oval(Vector2(139.+87*i,122.),105.,38.+17.*sin(i*2.),ridge,-.12 if i%2 else .04)
 _oval(Vector2(270,174),245,68,lake,.018)
 for i in 22:
  var drop:=Vector2(270,174)+Vector2(216,57)*Vector2.from_angle(2.39996*i)*sqrt((i+.5)/22.)
  _oval(drop,7.+i%7,2.8,Color("edf6ea"))
  _oval(drop,5.+i%7,1.8,lake)
 _oval(Vector2(300,192),127.,19.,Color("244b5b80"),-.02)
 var hull:=PackedVector2Array([Vector2(163,132),Vector2(209,136),Vector2(349,127),Vector2(421,117),Vector2(395,160),Vector2(365,182),Vector2(203,192),Vector2(176,174)])
 draw_colored_polygon(hull,Color("326261"))
 _line([hull[4],hull[5],hull[6],hull[7],hull[0]],INK,3.)
 _line([Vector2(177,157),Vector2(199,164),Vector2(370,153),Vector2(405,138)],Color("9cc4a5"),3.1)
 var rim:=PackedVector2Array([Vector2(163,132),Vector2(195,108),Vector2(314,101),Vector2(381,105),Vector2(421,117),Vector2(361,136),Vector2(185,147),Vector2(163,132)])
 draw_colored_polygon(rim.slice(0,7),Color("805f4c"))
 _line(rim,INK,8.)
 _line(rim,Color("e6b580"),4.)
 for x in [217,272,330]:
  _line([Vector2(x,122.-(x-217)*.06),Vector2(x+16,137.-(x-217)*.06)],Color("e4b57d"),9.)
 for i in 2:
  var a:=Vector2(261.+i*40,123.-i*4)
  var b:=a+Vector2(49,75)
  _line([a,b],INK,7.)
  _line([a,b],Color("deaf79"),4.)
  _oval(b,18,6,Color("efc27b"),.94)
 _line([Vector2(109,125),Vector2(132,148),Vector2(166,152),Vector2(187,146)],Color("fff1b5"),3.)
 _line([Vector2(106,178),Vector2(106,114)],INK,21.)
 _line([Vector2(106,178),Vector2(106,115)],Color("a77555"),16.)
 _oval(Vector2(106,114),11,4,Color("ffda9c"))
 for y in [124,129,134]:_line([Vector2(96,y),Vector2(116,y+2)],CREAM,3.)
 for i in 54:
  var p:=Vector2(263,120)+Vector2(224,94)*Vector2.from_angle(i*2.39996)*sqrt((i+.5)/54.)
  draw_line(p,p+Vector2(-4,11)*(.75+.31*sin(i*.9)),Color("f5fbf2ba"),1.5,true)
