extends SceneTree
## Pure, non-mutating J19 geometry/raster regression. Run with disposable APPDATA;
## it does not replace real gate collision / crop picking / visual acceptance.
const Layout=preload("res://scripts/ranch_layout.gd")
const Routes=preload("res://scripts/farm_field_routes.gd")
const Roads=preload("res://scripts/road_clearance.gd")
const Raster=preload("res://scripts/farm_road_field.gd")
var failures:Array[String]=[]
var checks:=0

func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures.append(label)

func pixel(field:Dictionary,p:Vector2)->float:
 var bounds:Vector4=field.bounds
 var image:Image=field.image
 var uv:=(p-Vector2(bounds.x,bounds.y))/Vector2(bounds.z,bounds.w)
 var x:=clampi(floori(uv.x*image.get_width()),0,image.get_width()-1)
 var y:=clampi(floori(uv.y*image.get_height()),0,image.get_height()-1)
 return (image.get_pixel(x,y).r-.5)*2.*Raster.RANGE

func _initialize()->void:
 var all:=[0,1,2,3,4,5]
 var ids:=["farm","field_link","field_extension","field_breeding","field_dew","field_sun"]
 var original_columns:=[0,0,1,1,0,1]
 var lows:=[-2.,4.6,-2.,4.6,12.,12.]
 var highs:=[1.,8.4,1.,8.4,15.,15.]
 var gates:Dictionary={}
 var unchanged:Dictionary={}
 var home_offset:={"farm":Vector2(.50,0.)}
 var whole_offset:Dictionary={}
 for sec:int in all:whole_offset[Layout.field_building(sec)]=Vector2(.50,0.)
 check(is_equal_approx(Routes.WIDTH,.80) and is_equal_approx(Routes.LINK_WIDTH,1.),"compact working/exterior widths")
 check(is_equal_approx(Routes.PIPE_CROSSING_WIDTH,1.24),"bury shoulders independent of road paint")
 check(Routes.sections(Layout,{},[0]).size()==1 and Routes.sections(Layout,{},[0,1]).size()==2,"stage-specific lanes")
 for offsets:Dictionary in [{},home_offset,whole_offset]:
  var lanes:=Routes.sections(Layout,offsets,all)
  var road_set:=Roads.field_sections(offsets,all)
  var raster:=Raster.raster(lanes)
  check(lanes.size()==6 and raster.has("image"),"six visible aisles")
  for sec:int in all:
   var id:=Layout.field_gate(sec)
   var owner:=Layout.field_building(sec)
   check(id==ids[sec],"preserve gate key %d"%sec)
   check(owner==("farm" if sec<2 else str(ids[sec])),"preserve F9 owner %d"%sec)
   var delta:Vector2=offsets.get(owner,Vector2.ZERO)
   var rect:=Layout.field_rect(sec)
   var point:=Layout.field_gate_point(sec)+delta
   var lane:Array=lanes[sec]
   var shaft:Rect2=Routes.aisle_rect(lane[0],lane[1])
   var midpoint:=shaft.get_center()
   check(lane.size()==3 and lane[2] and Vector2(lane[0][0]).is_equal_approx(point),"single square lane begins at real entrance %d"%sec)
   check(is_equal_approx(point.x,rect.position.x+delta.x),"west opening %d"%sec)
   check(Roads.edge_for(point-Vector2(.24,0.),road_set)<-.10,"each gate joins shared road %d"%sec)
   check(absf(Roads.edge_for(midpoint,[lane])+.40)<.001 and absf(pixel(raster,midpoint)+.40)<.07,"CPU/GPU agree at centre %d"%sec)
   var tip:Vector2=lane[0][1]+Vector2(.20,0.)
   check(absf(Roads.edge_for(tip,[lane])-.20)<.001 and absf(pixel(raster,tip)-.20)<.07,"square end, no round road stub %d"%sec)
   for i in Layout.PLOTS_PER_FIELD:
    var crop_id:=6*sec+i
    var original:=Vector2(11.+11.*float(original_columns[sec])+3.*float(i%3),float(lows[sec]) if i<3 else float(highs[sec]))
    check(Layout.plot_center(crop_id).is_equal_approx(original) and rect.has_point(original),"old crop identity and footprint %d"%crop_id)
    var plot:=original+delta
    var stand:=Vector2(plot.x,point.y+signf(plot.y-point.y)*.30)
    check(shaft.has_point(stand) and stand.distance_to(plot)<=1.70,"standing on the aisle reaches crop %d"%crop_id)
    if offsets.is_empty():unchanged[crop_id]=true
   if offsets.is_empty():gates[id]=true
  # The first two starter rectangles remain separate even though F9 moves them together.
  var rz0:=Layout.field_rect(0);var rz1:=Layout.field_rect(1)
  var link_z:float=(rz0.end.y+rz1.position.y)*.5+Vector2(offsets.get("farm",Vector2.ZERO)).y
  check(absf(rz1.position.y-rz0.end.y-1.40)<.001,"real open service corridor between starter plots")
  for i in 30:
   var x:float=lerpf(8.25,19.15,float(i)/29.)
   check(Roads.edge_for(Vector2(x,link_z),road_set)<-.12,"no break in cross-passage at %.2f"%x)
 check(unchanged.size()==36 and gates.size()==6,"36 unchanged beds and six stable gates")
 for i in 6:
  for j in range(i+1,6):check(not Layout.field_rect(i).intersects(Layout.field_rect(j)),"no overlap %d/%d"%[i,j])
 for failure:String in failures:push_error(failure)
 print("J19 field layout geometry: %d/%d"%[checks-failures.size(),checks])
 quit(0 if failures.is_empty() else 1)
