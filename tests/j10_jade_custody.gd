extends "res://tests/lapidary_j7_jade_geometry.gd"
const Recipe5=preload("res://scripts/lapidary_jade_recipe.gd")
const Source5=preload("res://scripts/lapidary_jade_rough_v5.gd")
const Art=preload("res://scripts/lapidary_free_piece_art.gd")
const Th=preload("res://scripts/lapidary_jade_thickness.gd")
func guide(p:Dictionary,mode:String)->Vector4:
 var g:=Mode.choose_plane(mode,p)
 if not g.is_finite():return Vector4(0.,0.,0.,0.)
 var an:=deg_to_rad(g.x)
 var nrm:=Vector3(roundf(cos(an)*100000.),0.,roundf(sin(an)*100000.)).normalized()
 return Vector4(nrm.x,nrm.y,nrm.z,g.z)
func geometry()->void:
 var signatures:Dictionary={}
 var cores:Array[PackedFloat32Array]=[]
 for seed:int in [1,41,65522,Stock.seed_for(1,"dew"),2147483647]:
  var raw:=Cut.root(seed,"dew",5)
  if not ck(not raw.is_empty(),"version 5 root"):continue
  var shape:=Recipe5.profile(seed,"dew",5)
  ck(same(raw,Cut.root(seed,"dew",5)),"repeated purchase preview same geometry")
  ck(raw.vertices!=Cut.root(seed,"dew",4).vertices and not signatures.has(hash(raw.vertices)),"new topology and independent seeded silhouette")
  signatures[hash(raw.vertices)]=true
  var s:PackedFloat32Array=[];var unopened:=0;var windows:=0;var min_window:=1.
  for p:Vector3 in raw.vertices:
   var m:=Recipe5.sample(shape,p)
   if m.weather_mix>.96:unopened+=1
   if m.core_mix>.90:
    windows+=1;min_window=minf(min_window,Recipe5.depth(shape,p))
  for y in range(-3,4):
   for z in range(-3,4):
    s.append(Recipe5.sample(shape,Vector3(.006,y*.011,z*.014)).root)
  cores.append(s)
  ck(unopened>raw.vertices.size()*.55 and windows>9 and windows<raw.vertices.size()*.36,"predominant rind; exposure localized")
  ck(min_window>.007,"each exposed vertex is beneath missing parent rind by over 7mm")
  var maximum:=0.
  for i in range(0,raw.indices.size(),63):
   var a:Vector3=raw.vertices[raw.indices[i]];var b:Vector3=raw.vertices[raw.indices[i+1]];var c:Vector3=raw.vertices[raw.indices[i+2]]
   var norm:Vector3=(c-a).cross(b-a).normalized()
   for p:Vector3 in raw.vertices:maximum=maxf(maximum,norm.dot(p-a))
  ck(maximum>.01,"sampled nonconvex joint more than 10mm")
  for mode in ["Recommend","Along","Across"]:
   var g:=guide(raw,mode);var nrm:=Vector3(g.x,g.y,g.z)
   var cut:=Cut.split(raw,nrm,g.w)
   if not ck(not cut.is_empty(),"free solid cut "+mode):continue
   var a:Dictionary=cut.positive;var b:Dictionary=cut.negative
   ck(absf(a.volume+b.volume+cut.loss_m3-raw.volume)<1e-9,"two closed children and real kerf")
   var worst:=0.;var capcount:=0;var continuity:=0.;var foot_gap:=0.;var footprints:=true
   for child:Dictionary in [a,b]:
    var positive:bool=child==a
    var sign_:=1. if positive else -1.
    var plane:float=g.w+sign_*Cut.KERF_M*.5
    for i in child.surfaces.size():
     if child.surfaces[i]!=Cut.SAWN:continue
     for j in 3:
      var p:Vector3=child.vertices[child.indices[i*3+j]]
      worst=maxf(worst,absf(nrm.dot(p)-plane));capcount+=1
     var center:Vector3=(child.vertices[child.indices[i*3]]+child.vertices[child.indices[i*3+1]]+child.vertices[child.indices[i*3+2]])/3.
     var raw_value:float=Recipe5.sample(shape,center).root
     var across:float=Recipe5.sample(shape,center-nrm*sign_*Cut.KERF_M).root
     continuity+=absf(raw_value-across)
    var origin:=Transform3D(Basis.IDENTITY,Vector3(0,Mode.Pro.DECK_TOP-shape.aabb.position.y,0))
    var target:=Mode.display_pose(child.vertices,-sign_*nrm,sign_)
    var seats:=preload("res://scripts/lapidary_reveal_supports.gd").contacts(child,target)
    var vertices:PackedVector3Array=target*(child.vertices as PackedVector3Array)
    var max_err:=0.;var valid:=seats.size()==3
    for seat in seats:
     var low:=INF
     for ix in range(0,child.indices.size(),3):
      var p0:=vertices[child.indices[ix]];var p1:=vertices[child.indices[ix+1]];var p2:=vertices[child.indices[ix+2]]
      var start:=Vector3(seat.x,-1.,seat.z);var end:=Vector3(seat.x,1.,seat.z)
      var hit:Variant=Geometry3D.segment_intersects_triangle(start,end,p0,p1,p2)
      if hit is Vector3:low=minf(low,hit.y)
     valid=valid and is_finite(low) and seat.y>=Mode.Pro.DECK_TOP-.00001
     max_err=maxf(max_err,absf(seat.y-low))
    ck(valid and max_err<.00002,"three independently raycast deck-supported contact tips per split")
    for step in 11:
     var pose:=Mode.deck_pose(origin,target,step*.1,child.vertices)
     var foot:=Vector3(0.,INF,0.)
     for pt:Vector3 in child.vertices:
      var point:=pose*pt
      if point.y<foot.y:foot=point
     foot_gap=maxf(foot_gap,absf(foot.y-Mode.Pro.DECK_TOP))
     footprints=footprints and absf(foot.x)<.377 and absf(foot.z-.015)<.260
   ck(capcount>5 and worst<.000006,"new cap geometry planar to <6um")
   ck(continuity/maxf(1.,capcount/3.)<.06,"shared 3D lode follows original-space neighbouring kerf points")
   ck(foot_gap<.000012 and footprints,"both moving splits supported inside actual deck throughout")
   var nxt:=guide(a,"Across")
   ck(not Cut.split(a,Vector3(nxt.x,nxt.y,nxt.z),nxt.w).is_empty(),"second real cut")
   print("J10_PLANE ",seed," ",mode," max_plane_um=",worst*1e6," max_foot_um=",foot_gap*1e6)
  print("J10_RAW ",seed," verts ",raw.vertices.size()," inner ",windows," skin ",unopened," min_window_mm=",min_window*1000.," concavity_mm=",maximum*1000.)
 for i in range(1,cores.size()):
  var diff:=0.
  for j in cores[i].size():diff+=absf(cores[0][j]-cores[i][j])
  ck(diff/cores[i].size()>.055,"distinct seeds differ in spatial interior not just outline")
 ck(Cut.root(1,"dew",6).is_empty() and Cut.root(1,"violet",5).is_empty(),"only dew V5; no unsupported versions")
func timing()->void:
 var times:Array[float]=[]
 for i in 10:
  var raw:=Cut.root(Stock.seed_for(1,"dew"),"dew",5);var theta:=i*PI/16.;var t:=Time.get_ticks_usec()
  var pair:=Cut.split(raw,Vector3(cos(theta),.09,sin(theta)),.001*(i%4));times.append((Time.get_ticks_usec()-t)/1000.)
  ck(not pair.is_empty(),"tilted cut angle "+str(i))
 times.sort();print("J10_CLIP_MS median ",times[times.size()/2]," max ",times[-1])
