extends "res://tests/lapidary_j7_jade_geometry.gd"
const Shape3=preload("res://scripts/lapidary_jade_rough_v3.gd")
const Matter3=preload("res://scripts/lapidary_jade_field_v3.gd")
func geometry()->void:
 for seed:int in [1,65522,Stock.seed_for(1,"dew"),Stock.seed_for(7,"dew"),2147483647]:
  var shape:=Shape3.profile(seed,"dew")
  var p:=Cut.root(seed,"dew",3)
  var old:=Cut.root(seed,"dew",2)
  ck(not p.is_empty() and p.geometry_version==3 and old.geometry_version==2,"separate recipes")
  ck(p.vertices!=old.vertices and p.indices==old.indices and old.vertices==Jade.profile(seed,"dew").vertices,"shared topology but independent surface; older vertices untouched")
  ck(same(p,Cut.root(seed,"dew",3)) and concavity(p)>.004,"deterministic, truly recessed")
  var exposed:=0;var skinned:=0;var cloudy:=0;var roots:=0;var grains:=0
  var low:=1.;var high:=0.;var deepest:=0.
  for i in p.vertices.size():
   var pos:Vector3=p.vertices[i]
   var external:=Matter3.evaluate(seed,"dew",pos,shape.extent,0.)
   var interior:=Matter3.evaluate(seed,"dew",pos*.62,shape.extent,Shape3.depth(shape,pos*.62))
   if external.core_mix>.70:exposed+=1
   if external.core_mix<.1:skinned+=1
   if interior.wisp>.18:cloudy+=1
   if interior.root>.60:roots+=1
   if interior.trace>.05:grains+=1
   low=minf(low,interior.clarity);high=maxf(high,interior.clarity)
   deepest=maxf(deepest,pos.distance_to(old.vertices[i]))
  ck(exposed>=3 and skinned>200,"locally broken cortex is mineral, majority weathered")
  ck(cloudy>0 and roots>0 and high-low>.10 and grains>0,"actual seeded root, fibres, fissure, nonuniform clarity")
  ck(deepest>.013 and deepest<.095,"shoulder is physical, not a painted ring")
  for m in ["Recommend","Along","Across"]:
   var g:=guide(p,m)
   var cut:=Cut.split(p,Vector3(g.x,g.y,g.z),g.w)
   if not ck(not cut.is_empty(),str(seed)+" "+m+" first cut"):continue
   var a:Dictionary=cut.positive;var b:Dictionary=cut.negative
   ck(a.geometry_version==3 and b.geometry_version==3 and absf(a.volume+b.volume+cut.loss_m3-p.volume)<1e-9,"mass and routing")
   var g2:=guide(a,"Across")
   var c:=Cut.split(a,Vector3(g2.x,g2.y,g2.z),g2.w)
   ck(not c.is_empty(),"real differently placed next cut")
  print("J87_SHAPE ",seed," rind=",skinned," open=",exposed," inward=",deepest," clarity=",low,"..",high," volume=",p.volume)
 ck(Cut.root(1,"apricot",3).is_empty() and Cut.root(1,"dew",5).is_empty(),"reject unsupported lot and version")
 ck(Cut.root(1,"dew",3).vertices!=Cut.root(65522,"dew",3).vertices,"high bit seeds never conflated")
func timing()->void:
 var p:=Cut.root(Stock.seed_for(1,"dew"),"dew",3)
 var times:Array[float]=[]
 for i in 15:
  var a:=i*PI/19.;var start:=Time.get_ticks_usec()
  var split:=Cut.split(p,Vector3(cos(a),.09,sin(a)),(i%4)*.001)
  times.append((Time.get_ticks_usec()-start)/1000.)
  ck(not split.is_empty(),"tilted solid cutting")
 times.sort()
 print("J87_CLIP_MS p50=",times[7]," max=",times[-1])
