extends RefCounted
const FieldRoutes=preload("res://scripts/farm_field_routes.gd")
const Profile=preload("res://scripts/farm_road_profile.gd")
const Junctions=preload("res://scripts/farm_road_junctions.gd")
const RANGE:=.50
const STEP:=.095
const PAD:=.65

static func raster(routes:Array,rectangles:Array=[],partners:Array=[])->Dictionary:
 var bounds:=Rect2()
 var first:=true
 for route in routes:
  for p:Vector2 in route[0]:
   var area:=Rect2(p-Vector2.ONE*(float(route[1])*.5+PAD),Vector2.ONE*(float(route[1])+2.*PAD))
   bounds=area if first else bounds.merge(area);first=false
 for raw:Rect2 in rectangles:
  var area:=raw.grow(PAD)
  bounds=area if first else bounds.merge(area);first=false
 if first:return {"texture":null,"bounds":Vector4.ZERO}
 # Bound allocation even after arbitrary legal F9 placements. At ordinary
 # farm spans, this yields ~.095m pixels and avoids ambiguous old UV clamps.
 var width:=clampi(ceili(bounds.size.x/STEP),8,1536)
 var height:=clampi(ceili(bounds.size.y/STEP),8,1536)
 var step:=bounds.size/Vector2(width,height)
 var bytes:=PackedByteArray();bytes.resize(width*height);bytes.fill(255)
 var surfaces:Array=rectangles.duplicate()
 for road in routes:
  if road.size()>2 and road[2]==true:
   surfaces.append(FieldRoutes.aisle_rect(road[0],float(road[1])))
   continue
  var half:float=float(road[1])*.5
  var line:Array=road[0]
  for i in line.size()-1:
   var a:Vector2=line[i];var b:Vector2=line[i+1]
   var area:=Rect2(a,Vector2.ZERO).expand(b).grow(half+PAD)
   var lo:Vector2i=Vector2i(((area.position-bounds.position)/step).floor()).max(Vector2i.ZERO)
   var hi:Vector2i=Vector2i(((area.end-bounds.position)/step).ceil()).min(Vector2i(width-1,height-1))
   var span:=b-a;var length:=maxf(.00001,span.length_squared())
   var gate:bool=road.size()>3 and road[3]=="field_gate"
   var square:=Profile.square(span,half)
   var middle:=(a+b)*.5
   var extent:=span.abs()*.5+Vector2.ONE*half
   for y in range(lo.y,hi.y+1):
    var row:=y*width
    for x in range(lo.x,hi.x+1):
     var p:=bounds.position+(Vector2(x,y)+Vector2.ONE*.5)*step
     var d:float=Profile.stone_edge(p-middle,extent) if square else (p-a-span*clampf((p-a).dot(span)/length,0.,1.)).length()-half
     if gate:d=Profile.gate_edge(p,a,b,half,FieldRoutes.WIDTH*.5,float(road[4]))
     var shade:=clampi(roundi((.5+d/(RANGE*2.))*255.),0,255)
     if shade<bytes[row+x]:bytes[row+x]=shade
 for rect:Rect2 in surfaces:
  var area:=rect.grow(PAD)
  var lo:Vector2i=Vector2i(((area.position-bounds.position)/step).floor()).max(Vector2i.ZERO)
  var hi:Vector2i=Vector2i(((area.end-bounds.position)/step).ceil()).min(Vector2i(width-1,height-1))
  for y in range(lo.y,hi.y+1):
   for x in range(lo.x,hi.x+1):
    var p:=bounds.position+(Vector2(x,y)+Vector2.ONE*.5)*step
    var q:Vector2=(p-rect.get_center()).abs()-rect.size*.5
    var d:=Vector2(maxf(q.x,0.),maxf(q.y,0.)).length()+minf(maxf(q.x,q.y),0.)
    var shade:=clampi(roundi((.5+d/(RANGE*2.))*255.),0,255)
    if shade<bytes[y*width+x]:bytes[y*width+x]=shade
 # Compile only real intersections. Stamp bounded patches into the SAME distance
 # texture; shaders don't re-solve the graph per pixel and no road decals overlap.
 for j:Vector4 in Junctions.compile(routes,partners):
  var area:=Junctions.area(j).grow(PAD)
  var lo:=Vector2i(((area.position-bounds.position)/step).floor()).max(Vector2i.ZERO)
  var hi:=Vector2i(((area.end-bounds.position)/step).ceil()).min(Vector2i(width-1,height-1))
  for y in range(lo.y,hi.y+1):
   var row:=y*width
   for x in range(lo.x,hi.x+1):
    var p:=bounds.position+(Vector2(x,y)+Vector2.ONE*.5)*step
    var patch_d:=Junctions.edge(p,j)
    if patch_d>=RANGE:continue
    var shade:=clampi(roundi((.5+patch_d/(RANGE*2.))*255.),0,255)
    if shade<bytes[row+x]:bytes[row+x]=shade
 var image:=Image.create_from_data(width,height,false,Image.FORMAT_L8,bytes)
 return {"texture":ImageTexture.create_from_image(image),"image":image,"bounds":Vector4(bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y)}
