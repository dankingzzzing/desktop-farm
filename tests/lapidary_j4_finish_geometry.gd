extends SceneTree
## Geometry-only J4 tests. No player, save, shader, menu or price uses this fixture.
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const Finish=preload("res://scripts/lapidary_finish_geometry.gd")
var passed:=0
var failed:=0
var times:=PackedFloat64Array()

func _initialize()->void:
 print("J4_FINISH_GEOM_PID ",OS.get_process_id())
 call_deferred("run")

func ck(ok:bool,label:String)->void:
 if ok:passed+=1
 else:
  failed+=1
  if failed<=24:push_error("J4_FINISH_GEOM_FAIL "+label)

func close(a:float,b:float,eps:float=.000000008)->bool:
 return absf(a-b)<=eps

func inspect(before:Dictionary,finished:Dictionary,original:Dictionary,other:Array[Dictionary],depth:float,label:String)->void:
 var mesh:Dictionary=finished.piece
 var target:Dictionary=finished.face
 var n:Vector3=target.normal
 var expected:=float(original.offset_m)-depth
 ck(n.dot(original.normal)>.999999 and close(target.offset_m,expected,.0000002),label+" real target plane retreated exactly")
 ck(float(finished.loss_m3)>0. and close(float(mesh.volume)+float(finished.loss_m3),before.volume),label+" dust volume independently reconciles")
 ck(Cut._shape_ok(mesh),label+" closed outward indexed survivor")
 var best:=-INF
 for p:Vector3 in mesh.vertices:best=maxf(best,n.dot(p)-target.offset_m)
 ck(absf(best)<.0000005 and float(target.area_m2)>0. and close(n.dot(target.centroid),target.offset_m,.0000002),label+" skin actually removed and contact remains on facet")
 var tags:PackedInt32Array=mesh.surfaces
 var ids:PackedInt32Array=mesh.indices
 var pts:PackedVector3Array=mesh.vertices
 var previous_count:=0
 var current_count:=0
 var verified_current_area:=0.
 for i in tags.size():
  var k:=i*3
  var a:=pts[ids[k]]
  var b:=pts[ids[k+1]]
  var c:=pts[ids[k+2]]
  var residual:=Vector3(n.dot(a)-target.offset_m,n.dot(b)-target.offset_m,n.dot(c)-target.offset_m).abs()
  if residual.length()<.000001:
   if tags[i]==Cut.SAWN and (c-a).cross(b-a).dot(n)>0.:
    current_count+=1
    verified_current_area+=(c-a).cross(b-a).length()*.5
  elif tags[i]==Cut.SAWN:previous_count+=1
 ck(current_count>=3 and close(target.area_m2,verified_current_area,.0000002),label+" true planar triangles and descriptor area")
 if not other.is_empty():
  var surviving:=Finish.faces(mesh)
  for old:Dictionary in other:
   if old.key==original.key:continue
   var found:=false
   for new:Dictionary in surviving:
    if old.key==new.key and close(old.offset_m,new.offset_m,.0000005) and new.normal.dot(old.normal)>.999999:found=true
   ck(found,label+" retains previous oblique/axial facet "+str(old.key))
  if other.size()>1:ck(previous_count>0,label+" non-target SAWN faces stay separate")

func operation(piece:Dictionary,target:Dictionary,depth:float,label:String)->Dictionary:
 var start:=Time.get_ticks_usec()
 var done:=Finish.trim(piece,target.normal,target.offset_m,depth)
 times.append(float(Time.get_ticks_usec()-start)/1000.)
 ck(not done.is_empty(),label+" succeeds")
 return done

func route(seed:int,lot:String,label:String)->void:
 var original:=Cut.root(seed,lot)
 ck(Finish.faces(original).is_empty(),label+" rind not machinable")
 var first:=Cut.split(original,Vector3.RIGHT,0.)
 ck(not first.is_empty(),label+" source saw accepted")
 if first.is_empty():return
 var piece:Dictionary=first.negative
 if label!="PLAYABLE":
  var second:=Cut.split(piece,Vector3(.3,.5,.8).normalized(),-.014)
  ck(not second.is_empty(),label+" second physical saw")
  if second.is_empty():return
  piece=second.negative
 var initial:=piece.duplicate(true)
 var facets:=Finish.faces(piece)
 ck(facets.size()==(1 if label=="PLAYABLE" else 2),label+" only distinct selected piece caps listed")
 var face:Dictionary={}
 for f:Dictionary in facets:
  if f.normal.dot(Vector3.RIGHT)>.999999:face=f
 ck(not face.is_empty(),label+" stable outward old cut key")
 if face.is_empty():return
 ck(Finish.faces(piece)==facets,label+" deterministic enumeration")
 var coarse:=operation(piece,face,.002,label+" coarse")
 if coarse.is_empty():return
 inspect(piece,coarse,face,facets,.002,label+" coarse")
 ck(Finish.trim(coarse.piece,face.normal,face.offset_m,.0005).is_empty(),label+" stale face no longer operable")
 var fine:=operation(coarse.piece,coarse.face,.0005,label+" fine")
 if fine.is_empty():return
 inspect(coarse.piece,fine,coarse.face,Finish.faces(coarse.piece),.0005,label+" fine")
 ck(Finish.trim(coarse.piece,coarse.face.normal,coarse.face.offset_m,.0005)==fine,label+" deterministic finish replay")
 ck(initial==piece,label+" does not mutate caller piece")
 var expected_total:=float(coarse.loss_m3)+float(fine.loss_m3)+float(fine.piece.volume)
 ck(close(expected_total,piece.volume,.000000002),label+" both cuts conserve material")
 ck(Finish.trim(piece,-face.normal,-face.offset_m,.002).is_empty(),label+" wrong outward face rejected")
 if label=="PLAYABLE":
  print("J4_PLAYABLE seed=",seed," lot=",lot," original_d=",face.offset_m," coarse_d=",coarse.face.offset_m," fine_d=",fine.face.offset_m,
   " approximate_gross_volume_ml=",float(piece.volume)*1000000.," coarse_loss_ml=",float(coarse.loss_m3)*1000000.," fine_loss_ml=",float(fine.loss_m3)*1000000.)

func box()->Dictionary:
 var vertices:=PackedVector3Array([
  Vector3(-.1,-.1,-.1),Vector3(.1,-.1,-.1),Vector3(.1,.1,-.1),Vector3(-.1,.1,-.1),
  Vector3(-.1,-.1,.1),Vector3(.1,-.1,.1),Vector3(.1,.1,.1),Vector3(-.1,.1,.1)])
 var indices:=PackedInt32Array([0,1,2,0,2,3, 4,7,6,4,6,5, 0,4,5,0,5,1, 3,2,6,3,6,7, 0,3,7,0,7,4, 1,5,6,1,6,2])
 var surfaces:=PackedInt32Array()
 surfaces.resize(indices.size()/3)
 return {"vertices":vertices,"indices":indices,"surfaces":surfaces,"volume":.008}

func run()->void:
 route(760291922,"dew","PLAYABLE")
 for lot:String in ["dew","apricot","violet"]:
  for seed:int in [1,23,15137,439137,1113749074,2147483647]:
   route(seed,lot,lot+"/"+str(seed))
 var volume:=box()
 var base:=Cut.split(volume,Vector3.RIGHT,.0125)
 ck(not base.is_empty(),"analytic test cube initial cut")
 if not base.is_empty():
  var plane:Dictionary=Finish.faces(base.negative).front()
  var coarse:=operation(base.negative,plane,.002,"analytic cube")
  if not coarse.is_empty():
   ck(close(coarse.loss_m3,.00008),"2mm x 200mm x 200mm is 80mL dust")
   var fine:=operation(coarse.piece,coarse.face,.0005,"analytic fine")
   if not fine.is_empty():
    ck(close(fine.loss_m3,.00002),"0.5mm x 200mm x 200mm is 20mL dust")
  for depth:float in [-.001,0.,.000001,.00301,INF,NAN]:
   ck(Finish.trim(base.negative,plane.normal,plane.offset_m,depth).is_empty(),"nonphysical amount rejected before save")
  ck(Finish.trim(base.negative,Vector3.ONE,plane.offset_m,.002).is_empty(),"rind and off-angle action rejected")
  var thin:=Cut.split(volume,Vector3.RIGHT,-.092)
  ck(not thin.is_empty(),"thin physical axial section exists")
  if not thin.is_empty():
   var surface:Dictionary=Finish.faces(thin.negative).front()
   ck(Finish.trim(thin.negative,surface.normal,surface.offset_m,.002).is_empty(),"insufficient retained thickness rejects with no loss")
 times.sort()
 print("J4_FINISH_GEOM_RESULT ",passed,"/",passed+failed," operations=",times.size()," p50_ms=",times[times.size()/2]," p95_ms=",times[int((times.size()-1)*.95)]," max_ms=",times[-1])
 quit(1 if failed>0 else 0)