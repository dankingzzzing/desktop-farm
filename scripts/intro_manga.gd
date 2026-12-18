extends Control
var elapsed:=0.
var reveal:=0.
var pictures: Array[Texture2D]=[]
var runner: Texture2D
var regions: Array=[]
var title_font: Font=preload("res://assets/ui/fonts/ZCOOLKuaiLe-Regular.ttf")
var card := StyleBoxFlat.new()
var body_font: Font=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
func _ready() -> void:
 card.bg_color=Color("fffaf0f4");card.set_corner_radius_all(22);card.set_border_width_all(2);card.border_color=Color("6f806a");card.shadow_color=Color(0.15,.21,.16,.14);card.shadow_size=14
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 for key in ["dawn","stream","kitchen","harvest","seed","departure","valley_panorama"]:pictures.append(load("res://assets/intro/"+key+".png"))
 runner=load("res://assets/intro/runner16.png");regions=JSON.parse_string(FileAccess.get_file_as_string("res://assets/intro/runner16_regions.json"))
func seek(time: float,amount: float) -> void:elapsed=time;reveal=amount;queue_redraw()
func _panel(index: int,points: PackedVector2Array,focus: Vector2,zoom: float) -> void:
 var bounds=Rect2(points[0],Vector2.ZERO)
 for p in points:bounds=bounds.expand(p)
 var texture=pictures[index];var full=texture.get_size();var visible_size=full/zoom
 if visible_size.x/visible_size.y>bounds.size.x/bounds.size.y:visible_size.x=visible_size.y*bounds.size.x/bounds.size.y
 else:visible_size.y=visible_size.x*bounds.size.y/bounds.size.x
 var corner=(focus*full-visible_size*.5).clamp(Vector2.ZERO,full-visible_size);var uv=PackedVector2Array()
 for p in points:uv.append((corner+(p-bounds.position)/bounds.size*visible_size)/full)
 draw_colored_polygon(points,Color.WHITE,uv,texture)
 var line=points.duplicate();line.append(points[0]);draw_polyline(line,Color("3c4940"),4.,true)
func _draw() -> void:
 if pictures.is_empty():return
 draw_rect(Rect2(0,0,1920,1080),Color("f4eedb"))
 var u=smoothstep(0.,1.,reveal);var travel=(1.-u)*90.;var breathe=sin(elapsed*.24)*.009
 _panel(5,PackedVector2Array([Vector2(44-travel,72),Vector2(985-travel,72),Vector2(737-travel,1005),Vector2(44-travel,1005)]),Vector2(.38+breathe,.53),1.07)
 _panel(6,PackedVector2Array([Vector2(1006,72-travel),Vector2(1876,72-travel),Vector2(1876,478-travel),Vector2(899,478-travel)]),Vector2(.48+breathe,.56),1.10)
 _panel(2,PackedVector2Array([Vector2(897+travel,497),Vector2(1876+travel,497),Vector2(1876+travel,1005),Vector2(762+travel,1005)]),Vector2(.50,.57+breathe),1.11)
 _panel(4,PackedVector2Array([Vector2(44,790+travel),Vector2(424,705+travel),Vector2(557,1005+travel),Vector2(44,1005+travel)]),Vector2(.60,.65),1.80)
 for i in 24:
  var t=elapsed*(.45+i%3*.09);var p=Vector2(fposmod(i*157.+t*29.,2000.)-40.,fposmod(i*73.+t*12.,1120.)-20.)
  draw_colored_polygon(PackedVector2Array([p-Vector2(4,0),p-Vector2(0,2),p+Vector2(5,0),p+Vector2(1,3)]),Color(.96,.84,.60,.52))
 for i in 3:
  var phase=fposmod(elapsed*.20+i*.33,1.);var loop=PackedVector2Array()
  for j in 40:loop.append(Vector2(1470,355)+Vector2(cos(j*TAU/39.)*(15+phase*85),sin(j*TAU/39.)*(4+phase*18)))
  draw_polyline(loop,Color(.99,.97,.85,(1.-phase)*.23),1.5,true)
 for i in 3:
  var line=PackedVector2Array()
  for j in 24:
   var v=j/23.;line.append(Vector2(1545+(i-1)*28+sin(v*8.-elapsed+i)*12*v,820-v*130))
  draw_polyline(line,Color(.99,.97,.90,.25),3.,true)
 draw_style_box(card,Rect2(640,337,640,452))
 _center("桌面农场",Vector2(960,465),82,title_font,Color("405a49"))
 _center("慢慢来，就很好",Vector2(960,519),29,body_font,Color("75866b"))
 draw_line(Vector2(821,546),Vector2(1099,546),Color("c3caa8"),1.5,true)
 _center("种菜、养动物、做买卖  ·  按自己的步调经营",Vector2(960,587),25,body_font,Color("6d8063"))
 # Held cel crosses the page border; subtle breathing replaces running in place.
 var row: Array=regions[2];var height=265.+sin(elapsed*1.8)*1.6;var extent=Vector2(row[2],row[3])*(height/row[3])
 draw_texture_rect_region(runner,Rect2(Vector2(545,936)-Vector2(extent.x*.5,extent.y),extent),Rect2(row[0],row[1],row[2],row[3]))
 _center("A LITTLE MEADOW",Vector2(960,1037),17,body_font,Color("87917c"))
func _center(value: String,p: Vector2,font_size: int,font: Font,color: Color) -> void:
 var width=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
 draw_string(font,p-Vector2(width*.5,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
