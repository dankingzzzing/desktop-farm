extends RefCounted

# Original little pixel bowl for a failed experiment, deliberately obscured.
static func failed_dish() -> Texture2D:
 var image=Image.create(28,28,false,Image.FORMAT_RGBA8);image.fill(Color.TRANSPARENT)
 var palette=[Color("81716b"),Color("8b8b69"),Color("b29a70"),Color("766c70"),Color("9b8064"),Color("647463")]
 for y in range(8,23):
  for x in range(3,25):
   var dx=(x-13.5)/11.;var dy=(y-13.)/7.
   if dx*dx+dy*dy>1. and y<15:continue
   if y>=15 and absf(dx)>.95-(y-15)*.075:continue
   var color=palette[posmod((x/3)*7+(y/3)*13,6)] if y<17 else Color("c5b89a")
   image.set_pixel(x,y,color)
 for x in range(6,22):image.set_pixel(x,22,Color("8e856f"))
 return ImageTexture.create_from_image(image)
