extends Control

const GLASS:=Color("b8d9ce")
const BASE:=Color("9bad62")
var occupied:=false
var liquid:=0.
var bias:=0.
var remaining:=0.
var tint:=BASE
var caption:=""

func _ready() -> void:
 mouse_filter=MOUSE_FILTER_IGNORE
 set_process(false)

func show_sample(present: bool,volume: float,offset: float) -> void:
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

func _draw() -> void:
 if not occupied and remaining<=0.:return
 var at:=Vector2(size.x-36.,size.y-46.)
 var pulse:=remaining/1.16
 var liquid_color:=BASE.lerp(Color("e0a873") if bias<0. else Color("989fdd"),clampf(absf(bias)/4.,0.,1.))
 var body:=Rect2(at+Vector2(-12.,-17.),Vector2(24.,37.))
 draw_rect(body,Color("202c28"))
 var fill:=35.*liquid
 draw_rect(Rect2(body.end-Vector2(22.,2.+fill),Vector2(20.,fill)),liquid_color)
 draw_rect(body,GLASS,false,2.)
 draw_rect(Rect2(at+Vector2(-7.,-24.),Vector2(14.,8.)),Color("b38958"))
 for i in 5:
  if pulse<=0.:break
  var t:=fposmod((1.-pulse)*1.55+i*.18,1.)
  var drift:=Vector2(sin(float(i)*2.4)*15.,-30.)*t
  draw_circle(at+Vector2(0,-6.)+drift,2.4+(i%2),Color(tint,.34+pulse*.62),true,-1.,true)
 if caption!="" and pulse>0.:
  draw_string(ThemeDB.fallback_font,at+Vector2(-62.,-26.-(1.-pulse)*13.),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color(tint,pulse))
