extends Control
## Cover, ink transitions and drifting pollen share the film clock. Decorative only.
const COVER:=preload("res://assets/intro/orchard.png")
const HONEY:=Color("ffd67d")
const PAPER:=Color("fff4d8")
const INK:=Color("143d38")
const CUTS:=[0.,4.,6.,8.,10.75,13.,18.,19.5]
const NAMES:=["晨光越过山谷","屋檐下的家","炉火初燃","第一滴水","牧场的早饭","沿着小路","到家了"]
const FACE:=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
var clock:=0.
var drift:=0.

func _ready()->void:
 mouse_filter=MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func present(t:float,delta:float)->void:
 clock=t
 drift=fposmod(drift+delta,480.)
 queue_redraw()

func _draw()->void:
 if size.x<1. or size.y<1.:return
 var scale_px:=minf(size.x/1920.,size.y/1080.)
 var offset:=(size-Vector2(1920.,1080.)*scale_px)*.5
 if clock<19.5:
  _chapters(scale_px,offset)
  return
 # A triptych opens on the actual last shot. The three panels join seamlessly.
 var ratio:=COVER.get_size()
 var extent:=ratio*maxf(size.x/ratio.x,size.y/ratio.y)
 var origin:=(size-extent)*.5
 if clock>=20.64:
  draw_texture_rect(COVER,Rect2(origin,extent),false)
 else:
  for i in 3:
   var u:=smoothstep(19.5+i*.16,20.32+i*.16,clock)
   if u<=0.:continue
   var x0:=size.x*(i/3.-.06)
   var x1:=size.x*((i+1)/3.-.06)+1.
   if i==0:x0=-size.x*.13
   if i==2:x1=size.x+1.
   var y:=size.y*u
   var skew:=size.x*.12*u
   var quad:=PackedVector2Array([Vector2(x0,0),Vector2(x1,0),Vector2(x1+skew,y),Vector2(x0+skew,y)])
   var uv:=PackedVector2Array()
   for p in quad:uv.append((p-origin)/extent)
   draw_polygon(quad,PackedColorArray([Color.WHITE]),uv,COVER)
   if u<1.:draw_line(quad[2],quad[3],PAPER,6.*scale_px,true)
 var glow:=smoothstep(20.15,20.72,clock)
 if glow<=0.:return
 draw_set_transform(offset,0.,Vector2.ONE*scale_px)
 for i in 28:
  var x:=fposmod(i*521.+drift*(11.+i%5),2010.)-45.
  var y:=fposmod(i*137.+drift*(8.+i%6)+23.*sin(i+drift*.74),1150.)-35.
  var alpha:=glow*(.35+.32*sin(i*3.+drift*1.84))
  draw_circle(Vector2(x,y),float(2+i%3),Color(HONEY,alpha),true,-1.,true)
 for i in 7:
  var t:=drift*.71+i*1.4
  var p:=Vector2(fposmod(377.*i+drift*56.,2110.)-95.,fposmod(201.*i+drift*34.+45.*sin(t),1190.)-55.)
  var axis:=Vector2.from_angle(t*.7+sin(t))*float(10+i)
  var v:=axis.orthogonal()*(.23+.17*sin(2.*t))
  draw_colored_polygon(PackedVector2Array([p-axis,p+v,p+axis,p-v*.7]),Color(PAPER if i%2 else HONEY,.76*glow))

func _chapters(unit:float,offset:Vector2)->void:
 var i:=0
 while i+1<NAMES.size() and clock>=CUTS[i+1]:i+=1
 var local:=clock-float(CUTS[i])
 var left:=float(CUTS[i+1])-clock
 var a:=smoothstep(.10,.48,local)*(1.-smoothstep(-.38,0.,-left))
 draw_set_transform(offset,0.,Vector2.ONE*unit)
 if a>0.:
  var pos:=Vector2(104.,920.+14.*(1.-a))
  draw_line(pos,pos+Vector2(235.,0.),Color(PAPER,.38*a),2.)
  draw_line(pos,pos+Vector2(235.*clock/19.5,0.),Color(HONEY,a),4.)
  var caption:="%02d   /   %s"%[i+1,NAMES[i]]
  for shadow in [true,false]:
   draw_string(FACE,pos+Vector2(1.,-17.)+(Vector2(2,3) if shadow else Vector2.ZERO),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,32,Color(INK if shadow else PAPER,a))
 # Ink shutters cover the cut, including at very wide viewport ratios.
 if i>0 and local<.28 or i<6 and left<.24:
  draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
  var at:=local if local<.28 else -left
  var front:=smoothstep(-.24,0.,at)*1.17-.16
  var back:=smoothstep(0.,.28,at)*1.17-.16
  var l:=size.x*back
  var r:=size.x*front
  var d:=Vector2(size.x*.15,size.y)
  draw_colored_polygon(PackedVector2Array([Vector2(l,0),Vector2(r,0),Vector2(r,0)+d,Vector2(l,0)+d]),INK)
  draw_line(Vector2(l,0),Vector2(l,0)+d,HONEY,6.*unit,true)
