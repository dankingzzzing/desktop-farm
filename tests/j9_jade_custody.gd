extends "res://tests/lapidary_j7_jade_geometry.gd"
const Recipe4=preload("res://scripts/lapidary_jade_recipe.gd")
const Shape4=preload("res://scripts/lapidary_jade_rough_v4.gd")
const Thickness=preload("res://scripts/lapidary_jade_thickness.gd")
func geometry()->void:
 for seed:int in [1,41,65522,Stock.seed_for(1,"dew"),2147483647]:
  var shape:=Recipe4.profile(seed,"dew",4)
  var raw:=Cut.root(seed,"dew",4)
  var v3:=Cut.root(seed,"dew",3)
  ck(not shape.is_empty() and v3.vertices!=raw.vertices and raw.vertices.size()<Cut.MAX_VERTICES,"source is versioned, new topology")
  ck(raw.volume>0. and same(Cut.root(seed,"dew",4),raw),"solid and deterministic")
  var majority:=0;var exposed:=0;var roots:=0;var white:=0
  for i in range(0,raw.vertices.size(),2):
   var v:Vector3=raw.vertices[i]
   var surf:=Recipe4.sample(shape,v);var inside:=Recipe4.sample(shape,v*.53)
   if surf.core_mix>.8:exposed+=1
   if surf.core_mix<.10:majority+=1
   if inside.root>.6:roots+=1
   if inside.wisp>.18:white+=1
  ck(majority>200 and exposed>2 and roots>3 and white>3,"real shell dominates, localized window and internal root/cotton")
  for mode in ["Recommend","Along","Across"]:
   var g:=guide(raw,mode);var dir:=Vector3(g.x,g.y,g.z)
   var cut:=Cut.split(raw,dir,g.w)
   if not ck(not cut.is_empty(),"first actual section "+mode):continue
   var child:Dictionary=cut.positive;var sibling:Dictionary=cut.negative
   ck(absf(child.volume+sibling.volume+cut.loss_m3-raw.volume)<1e-9 and child.geometry_version==4 and sibling.geometry_version==4,"both real children conserve signed volume")
   var next:=guide(child,"Across");var pair:=Cut.split(child,Vector3(next.x,next.y,next.z),next.w)
   ck(not pair.is_empty(),"multi-plane descendant "+mode)
   var probe:=Thickness.new();probe.setup(child,-dir)
   var lo:=INF;var hi:=0.
   for j in child.surfaces.size():
    if child.surfaces[j]!=Cut.SAWN:continue
    var pt:Vector3=(child.vertices[child.indices[j*3]]+child.vertices[child.indices[j*3+1]]+child.vertices[child.indices[j*3+2]])/3.
    var thick:=probe.measure(pt);lo=minf(lo,thick);hi=maxf(hi,thick)
   ck(hi>.045 and hi-lo>.018 and lo>=0.,"actual optical path varies across remaining piece")
  print("J9_STONE seed=",seed," vertices=",raw.vertices.size()," volume=",raw.volume," shell=",majority," exposed=",exposed)
 ck(Cut.root(1,"dew",5).is_empty() and Cut.root(1,"violet",4).is_empty(),"unknown recipes are not silently reissued")
func timing()->void:
 var p:=Cut.root(Stock.seed_for(1,"dew"),"dew",4);var t:Array[float]=[]
 for k in 15:
  var a:=k*PI/19.;var started:=Time.get_ticks_usec()
  var s:=Cut.split(p,Vector3(cos(a),.09,sin(a)),(k%4)*.001)
  t.append((Time.get_ticks_usec()-started)/1000.)
  ck(not s.is_empty(),"tilted cut "+str(k))
 t.sort();print("J9_CUT_MS median=",t[7]," max=",t[-1])
