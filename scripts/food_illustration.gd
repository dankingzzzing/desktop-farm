extends RefCounted

const COOKWARE_DISHES := ["pepper_steak","roast_beef","steamed_fish","crispy_fish","garden_stir_fry","griddle_corn_cake","claypot_beef","mortar_jam"]

static func flour_sack() -> Texture2D:
 var art:=Image.create(96,96,false,Image.FORMAT_RGBA8)
 art.fill(Color.TRANSPARENT)
 _stamp(art,Vector2(48,82),Vector2(31,7),0.,Color(0.27,.23,.16,.32))
 _stamp(art,Vector2(48,60),Vector2(26,24),.07,Color("9d754b"))
 _stamp(art,Vector2(48,57),Vector2(24,24),.07,Color("dfc698"))
 _stamp(art,Vector2(48,40),Vector2(18,17),0.,Color("d2b380"))
 _stamp(art,Vector2(48,27),Vector2(18,8),0.,Color("9f784d"))
 _stamp(art,Vector2(48,26),Vector2(15,6.5),0.,Color("fff4d8"))
 _stamp(art,Vector2(48,60),Vector2(16,9),-.10,Color("748b70"))
 for i in 4:_stamp(art,Vector2(42+i*4,62-i*1.7),Vector2(2.7,4),.62,Color("f6dc9c"))
 return ImageTexture.create_from_image(art)

static func cookware_dish(key: String) -> Texture2D:
 var art:=Image.create(112,112,false,Image.FORMAT_RGBA8)
 art.fill(Color.TRANSPARENT)
 var rim:=Color("647f74")
 if key=="steamed_fish":rim=Color("b38b50")
 elif key=="crispy_fish":rim=Color("97623f")
 elif key=="roast_beef":rim=Color("697f86")
 elif key=="griddle_corn_cake":rim=Color("535c57")
 elif key=="claypot_beef":rim=Color("a96952")
 elif key=="mortar_jam":rim=Color("8e9880")
 _stamp(art,Vector2(56,67),Vector2(47,29),.02,Color("54483b"))
 _stamp(art,Vector2(56,64),Vector2(45,27),.02,rim)
 _stamp(art,Vector2(56,62),Vector2(38,21),.02,rim.lightened(.74))
 if key in ["pepper_steak","roast_beef"]:
  var count:=1 if key=="pepper_steak" else 3
  for i in count:
   var at:=Vector2(48+i*11,58+i*3)
   var extent:=Vector2(26,18) if count==1 else Vector2(20,12)
   _stamp(art,at,extent,-.32,Color("79442c"))
   _stamp(art,at-Vector2(0,3),extent*.91,-.32,Color("b77757"))
  for i in 5:_stamp(art,Vector2(33+i*8,56+i*.9),Vector2(2.1,8.),.29,Color("633829"))
 elif key in ["steamed_fish","crispy_fish"]:
  var fish_tone:=Color("dfebe0") if key=="steamed_fish" else Color("d9903e")
  for i in 2:
   var at:=Vector2(50+i*9,54+i*14)
   _stamp(art,at,Vector2(29,10),-.40,fish_tone.darkened(.21))
   _stamp(art,at-Vector2(0,2),Vector2(28,8.5),-.40,fish_tone)
   _stamp(art,at-Vector2(20,-7),Vector2(8,5),-.65,fish_tone.darkened(.07))
   for line in 5:_stamp(art,at+Vector2((line-2)*6,-(line-2)*1.7),Vector2(1.3,4),-.52,fish_tone.darkened(.30))
 elif key=="griddle_corn_cake":
  for i in 3:
   var center:=Vector2(37+i*14,65-i*6)
   _stamp(art,center,Vector2(15,10),-.18,Color("a96134"))
   _stamp(art,center+Vector2.UP*2.,Vector2(14,9),-.18,Color("eeb65d"))
   for kernel in 3:_stamp(art,center+Vector2((kernel-1)*6,-4.+kernel%2*2),Vector2(2.2,1.5),0.,Color("f6d683"))
 elif key=="mortar_jam":
  for i in 7:
   var angle:=i*2.3
   var center:=Vector2(55+cos(angle)*i*3.,60+sin(angle)*i*1.61)
   _stamp(art,center,Vector2(13,8),angle,Color("8d3e59"))
   _stamp(art,center+Vector2.UP*2.,Vector2(12,7),angle,Color("bf5a75"))
   _stamp(art,center+Vector2(-3,-5),Vector2(2.5,1.1),angle,Color("e7a4a0"))
 else:
  if key=="claypot_beef":_stamp(art,Vector2(56,62),Vector2(35,19),0.,Color("af6845"))
  for i in 12:
   var angle:=i*2.34
   var at:=Vector2(54+cos(angle)*(9+i*1.9),58+sin(angle)*(6+i*1.04))
   var palette: Array[Color]=[Color("81a05c"),Color("d98344"),Color("bc5640"),Color("9ab56c")]
   if key=="claypot_beef":palette[1]=Color("8d5641")
   _stamp(art,at,Vector2(10,5),angle,palette[i%4].darkened(.24))
   _stamp(art,at-Vector2(0,2),Vector2(9,4),angle,palette[i%4])
 for i in 4:
  _stamp(art,Vector2(75+i*3,67-i*5),Vector2(5,2.2),i*.84,Color("75974d"))
 return ImageTexture.create_from_image(art)

static func _stamp(art: Image,center: Vector2,radii: Vector2,angle: float,tint: Color) -> void:
 var span:=ceili(maxf(radii.x,radii.y))+2
 for y in range(maxi(0,int(center.y)-span),mini(art.get_height(),int(center.y)+span+1)):
  for x in range(maxi(0,int(center.x)-span),mini(art.get_width(),int(center.x)+span+1)):
   var d:=((Vector2(x,y)-center).rotated(-angle)/radii).length()
   if d>1.035:continue
   var edge:=1.-smoothstep(.95,1.035,d)
   var color:=tint.lightened(maxf(0.,.07-(float(y)-center.y)*.005))
   color.a=edge
   art.set_pixel(x,y,art.get_pixel(x,y).blend(color))

# Original little pixel bowl for a failed experiment, deliberately obscured.
static func failed_dish() -> Texture2D:
 var image=Image.create(28,28,false,Image.FORMAT_RGBA8);image.fill(Color.TRANSPARENT)
 var palette=[Color("81716b"),Color("8b8b69"),Color("b29a70"),Color("766c70"),Color("9b8064"),Color("647463")]
 for y in range(8,23):
  for x in range(3,25):
   var dx=(x-13.5)/11.;var dy=(y-13.)/7.
   if dx*dx+dy*dy>1. and y<15:continue
   if y>=15 and absf(dx)>.95-(y-15)*.075:continue
   var color=palette[posmod(int(x/3.0)*7+int(y/3.0)*13,6)] if y<17 else Color("c5b89a")
   image.set_pixel(x,y,color)
 for x in range(6,22):image.set_pixel(x,22,Color("8e856f"))
 return ImageTexture.create_from_image(image)
