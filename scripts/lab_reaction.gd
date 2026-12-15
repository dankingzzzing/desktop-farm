extends Control

const GLASS:=Color("b8d9ce")
const BASE:=Color("9bad62")
var occupied:=false
var liquid:=0.
var ground:=false
var extracted:=true
var bias:=0.
var remaining:=0.
var tint:=BASE
var caption:=""

func _ready() -> void:
 mouse_filter=MOUSE_FILTER_IGNORE
 set_process(false)

func show_sample(present: bool,volume: float,offset: float,is_ground: bool=false,is_extracted: bool=true) -> void:
 ground=is_ground
 extracted=is_extracted
 if not present:
  remaining=0.
  set_process(false)
 occupied=present
 liquid=clampf(volume/135.,.15,.94)
 bias=offset
 queue_redraw()

func react(kind: String,volume: float=0.) -> void:
 tint={"acid":Color("efa77e"),"base":Color("a7a7f2"),"alcohol":Color("f2d293"),"solvent":Color("91ddd0")}.get(kind,BASE)
 caption="+%.1f mL"%volume if volume>0. else ""
 remaining=1.16
 set_process(true)
 queue_redraw()

func _process(delta: float) -> void:
 remaining=maxf(0.,remaining-delta)
 if remaining<=0.:set_process(false)
 queue_redraw()

func _oval(center: Vector2,radius: Vector2,color: Color) -> void:
 var points:=PackedVector2Array()
 for i in 24:points.append(center+Vector2.from_angle(TAU*i/24.)*radius)
 draw_colored_polygon(points,color)

func _draw() -> void:
 if not occupied or minf(size.x,size.y)<1.:return
 var pulse:=remaining/1.16
 var compact:=size.x<110.
 var dock_width:=minf(44.,size.x*.24)
 var at:=size*.5 if compact else Vector2(size.x-6.-dock_width*.5,size.y*.68)
 var scale_factor:=minf(1.,minf(size.y/66.,(size.x if compact else dock_width)/40.))
 if compact and caption!="" and pulse>0.:
  var font:=get_theme_default_font()
  var label_size:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,11)
  draw_string(font,Vector2(maxf(0.,(size.x-label_size.x)*.5),11.),caption,HORIZONTAL_ALIGNMENT_LEFT,size.x,11,Color(tint,pulse))
  at.y+=6.
  scale_factor=minf(scale_factor,maxf(.01,(size.y-13.)/66.))
 draw_set_transform(at,0.,Vector2.ONE*scale_factor)
 var liquid_color:=BASE.lerp(Color("e0a873") if bias<0. else Color("989fdd"),clampf(absf(bias)/4.,0.,1.))
 # Machined foot, glass shoulder and a meniscus tied to the displayed volume.
 _oval(Vector2(0.,26.),Vector2(19.,5.),Color("111c19"))
 _oval(Vector2(0.,24.),Vector2(18.,4.5),Color("b18b56"))
 _oval(Vector2(0.,23.),Vector2(15.5,3.5),Color("494739"))
 var outline:=PackedVector2Array([Vector2(-7,-22),Vector2(7,-22),Vector2(7,-16),Vector2(13,-11),Vector2(13,19),Vector2(10,22),Vector2(0,23),Vector2(-10,22),Vector2(-13,19),Vector2(-13,-11),Vector2(-7,-16)])
 draw_colored_polygon(outline,Color("2b403b"))
 outline.append(outline[0])
 draw_polyline(outline,GLASS,1.7,true)
 var surface:=18.-28.*liquid if extracted else (4. if ground else 0.)
 if not extracted:liquid_color=Color("d39c51") if ground else Color("ad803f")
 draw_rect(Rect2(-11.,surface,22.,18.-surface),liquid_color)
 _oval(Vector2(0.,18.),Vector2(11.,2.5),liquid_color)
 draw_rect(Rect2(6.,surface,5.,18.-surface),Color("172d2b45"))
 _oval(Vector2(0.,surface),Vector2(11.,2.2),liquid_color.lightened(.36))
 if not extracted:
  # Visually distinguish whole ingredients from the dry ground sample.
  for i in (26 if ground else 11):
   var x:=float((i*7)%17-8)
   var y:=surface+float((i*11)%int(18.-surface))
   var p:=Vector2(x,y)
   var grain:=Color("f4d683") if i%3!=0 else Color("86502e")
   if ground:draw_circle(p,.85,grain,true,-1.,true)
   else:draw_line(p-Vector2(1.,1.5),p+Vector2(1.,1.5),grain,2.4,true)
 for mark in 4:
  var y:=float(mark*6-6)
  draw_line(Vector2(5. if mark%2==0 else 7.,y),Vector2(11.,y),Color("f2eddac5"),1.25,true)
 draw_line(Vector2(-9,-9),Vector2(-9,14),Color("ffffff9f"),1.8,true)
 draw_line(Vector2(-8,-12),Vector2(-5,-15),Color.WHITE,1.7,true)
 draw_rect(Rect2(-7.,-29.,14.,8.),Color("a26e43"))
 _oval(Vector2(0.,-29.),Vector2(7.,2.),Color("e5bd80"))
 draw_rect(Rect2(-9.,-23.,18.,3.),Color("e4b879"))
 draw_line(Vector2(-9.,-23.),Vector2(6.,-23.),GLASS,1.5,true)
 if pulse>0. and extracted:
  for i in 6:
   var t:=fposmod((1.-pulse)*1.65+i*.16,1.)
   var p:=Vector2(6.5*sin(i*1.7+t*4.),lerpf(17.,surface-2.,t))
   draw_circle(p,1.5+(i%2)*.6,Color(tint,.28+pulse*.70),true,-1.,true)
 draw_set_transform(Vector2.ZERO)
