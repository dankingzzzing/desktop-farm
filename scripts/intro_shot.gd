extends Control

# Painted camera layers and a sixteen-cel run, composed by the prologue director.
var elapsed=0.
var shot=0
var progress=0.
var pictures: Array[Texture2D]=[]
var runner: Texture2D
var regions: Array=[]
var _film=Rect2(0,68,1920,944)
func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 for key in ["dawn","stream","kitchen","harvest","seed","departure","valley_panorama"]:pictures.append(load("res://assets/intro/"+key+".png"))
 runner=load("res://assets/intro/runner16.png");regions=JSON.parse_string(FileAccess.get_file_as_string("res://assets/intro/runner16_regions.json"))
func seek_scene(index: int,u: float,time: float):
 shot=index;progress=clampf(u,0.,1.);elapsed=time;queue_redraw()
func _draw():
 if pictures.is_empty():return
 draw_rect(Rect2(0,0,1920,1080),Color("1e2b28"))
 if elapsed<.05:
  for picture in pictures:draw_texture_rect(picture,Rect2(0,0,1,1),false)
  draw_texture_rect(runner,Rect2(0,0,1,1),false)
 var u=smoothstep(0.,1.,progress)
 match shot:
  0:
   _image(0,_film,Vector2(.48+.025*u,.47),1.02+.075*u);_birds(elapsed);_petals(.22)
  1:
   _image(6,_film,Vector2(.57-.08*u,.48+.045*u),1.22-.10*u)
   _lake_glints(elapsed)
   _petals(.32)
  4:
   _image(3,_film,Vector2(.28+.07*u,.65),1.72-.16*u)
   _runner(Vector2(lerpf(160.,1390.,progress),946),300,elapsed*20.);_foreground_grass(elapsed);_petals(.6)
  5:
   _image(2,_film,Vector2(.49-.04*u,.52),1.08+.10*u);_steam(Vector2(930,575),elapsed)
  7:_montage(u)

func _lake_glints(time: float) -> void:
 for i in 9:
  var phase:=fposmod(time*.65+i*.127,1.)
  var start:=Vector2(666.+i*45.,482.+i%4*31.)
  var tint:=Color(.99,.96,.75,sin(phase*PI)*.33)
  draw_line(start+Vector2(phase*21.,0.),start+Vector2(phase*21.+36.+i%3*13.,1.3),tint,1.5,true)

func _foreground_grass(time: float):
 for i in 19:
  var x=fposmod(i*157.-time*95.,2140)-100;var h=55.+i%4*19.;var p=Vector2(x,1018)
  var points=PackedVector2Array([p+Vector2(-8,0),p+Vector2(12+sin(time+i)*9.,-h),p+Vector2(7,0)])
  draw_colored_polygon(points,Color(.25,.36,.20,.30))

func _source(index: int,bounds: Rect2,focus: Vector2,zoom: float) -> Rect2:
 var s=pictures[index].get_size();var visible_size=s/zoom
 if visible_size.x/visible_size.y>bounds.size.x/bounds.size.y:visible_size.x=visible_size.y*bounds.size.x/bounds.size.y
 else:visible_size.y=visible_size.x*bounds.size.y/bounds.size.x
 var p=focus*s-visible_size*.5;p.x=clampf(p.x,0,s.x-visible_size.x);p.y=clampf(p.y,0,s.y-visible_size.y)
 return Rect2(p,visible_size)
func _image(index: int,rect: Rect2,focus: Vector2,zoom: float):draw_texture_rect_region(pictures[index],rect,_source(index,rect,focus,zoom))
func _polygon(index: int,points: PackedVector2Array,focus: Vector2,zoom: float):
 var bounds=Rect2(points[0],Vector2.ZERO)
 for p in points:bounds=bounds.expand(p)
 var source=_source(index,bounds,focus,zoom);var uv=PackedVector2Array()
 for p in points:uv.append((source.position+(p-bounds.position)/bounds.size*source.size)/pictures[index].get_size())
 draw_colored_polygon(points,Color.WHITE,uv,pictures[index]);var line=points.duplicate();line.append(points[0]);draw_polyline(line,Color("f0e4c9"),7.,true)
func _runner(foot: Vector2,height: float,frame_time: float):
 var index=int(frame_time)%regions.size();var row: Array=regions[index]
 # Equal source cells preserve the animation baseline and eliminate crop jitter.
 var factor=height/float(row[3]);var extent=Vector2(row[2],row[3])*factor
 draw_texture_rect_region(runner,Rect2(foot-Vector2(extent.x*.5,extent.y),extent),Rect2(row[0],row[1],row[2],row[3]))

func _birds(time: float):
 for i in 7:
  var p=Vector2(660+i*37+time*19.,230+sin(i*1.5+time*.35)*35)
  var wing=sin(time*4.+i)*5.;draw_polyline(PackedVector2Array([p+Vector2(-8,-wing),p,p+Vector2(8,-wing)]),Color(.27,.36,.31,.52),1.5,true)
func _petals(strength: float):
 for i in 34:
  var t=elapsed*(.7+i%3*.15);var p=Vector2(fposmod(170*i+t*(28+i%5*12),2200)-100,105+fposmod(i*73.+t*(19+i%4*8),950))
  var a=maxf(.24,absf(sin(t*2.+i)));var b=maxf(.30,absf(cos(t*1.3+i)));var draw_size=3.+i%4*2.
  var shape=PackedVector2Array([p+Vector2(-draw_size*a,0),p+Vector2(0,-draw_size*b*.6),p+Vector2(draw_size*a,0),p+Vector2(0,draw_size*b*.6)])
  draw_colored_polygon(shape,Color(.86,.85,.52,.27*strength+.13))
func _steam(base: Vector2,time: float):
 for i in 3:
  var line=PackedVector2Array()
  for j in 24:
   var u=j/23.;line.append(base+Vector2((i-1)*50+sin(u*7.-time*1.3+i)*17*u,-u*220))
  draw_polyline(line,Color(.99,.96,.82,.20),5.,true)
func _montage(u: float):
 draw_rect(_film,Color("f0e4c9"))
 var shift=70.*(1.-smoothstep(0.,.12,u));var gap=12.
 _polygon(0,PackedVector2Array([Vector2(-100-shift,68),Vector2(560-shift,68),Vector2(720-shift,1012),Vector2(-100-shift,1012)]),Vector2(.79,.63),1.7+.08*u)
 _polygon(1,PackedVector2Array([Vector2(560+gap,68),Vector2(1230,68),Vector2(1130,1012),Vector2(720+gap,1012)]),Vector2(.32,.48),1.4+.1*u)
 _polygon(2,PackedVector2Array([Vector2(1230+gap+shift,68),Vector2(2030+shift,68),Vector2(2030+shift,1012),Vector2(1130+gap+shift,1012)]),Vector2(.48,.57),1.5+.1*u)
 _runner(Vector2(lerpf(-200.,2100.,u),920),225,elapsed*20.);_speed_lines(u);_petals(1.)
func _speed_lines(u: float):
 var pulse=sin(u*TAU*6.)*.5+.5
 for i in 12:
  var y=130+i*69.;var x=40+fposmod(i*197.+elapsed*220.,1800)
  draw_line(Vector2(x,y),Vector2(x+90+pulse*80,y-9),Color(.98,.93,.74,.06+pulse*.05),1.5,true)
