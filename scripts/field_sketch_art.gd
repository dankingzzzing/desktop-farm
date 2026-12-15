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
