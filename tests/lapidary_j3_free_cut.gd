extends SceneTree
## No game scene / player save. Geometry results are independently checked
## against signed cap depths, mesh edge degrees, a known cube, and long chains.
const Cut=preload("res://scripts/lapidary_free_cut.gd")
var total:=0
var failures:=0
var cpu:=PackedFloat64Array()

func _initialize()->void:
 print("J3_CUT_PID ",OS.get_process_id())
 call_deferred("run")

func check(ok:bool,label:String)->void:
 total+=1
 if not ok:
  failures+=1
  if failures<31:push_error("J3_CUT_FAIL "+label)

func box()->Dictionary:
 var vertices:=PackedVector3Array([
  Vector3(-.1,-.1,-.1),Vector3(.1,-.1,-.1),Vector3(.1,.1,-.1),Vector3(-.1,.1,-.1),
  Vector3(-.1,-.1,.1),Vector3(.1,-.1,.1),Vector3(.1,.1,.1),Vector3(-.1,.1,.1)
 ])
 var indices:=PackedInt32Array([0,1,2,0,2,3, 4,7,6,4,6,5, 0,4,5,0,5,1, 3,2,6,3,6,7, 0,3,7,0,7,4, 1,5,6,1,6,2])
 var surfaces:=PackedInt32Array()
 surfaces.resize(indices.size()/3)
 return {"vertices":vertices,"indices":indices,"surfaces":surfaces,"volume":.008}

func projected(piece:Dictionary,n:Vector3)->Vector2:
 var limits:=Vector2(INF,-INF)
 for point:Vector3 in piece.vertices:
  var h:=n.dot(point)
  limits.x=minf(limits.x,h)
  limits.y=maxf(limits.y,h)
 return limits

func inspect(piece:Dictionary,n:Vector3,requested:float,side:float,label:String)->void:
 var vertices:PackedVector3Array=piece.vertices
 var indices:PackedInt32Array=piece.indices
 var tags:PackedInt32Array=piece.surfaces
 var edges:Dictionary={}
 var local_volume:=0.
 var previous_cut_faces:=0
 var current_depth_faces:=0
 var trim:=requested+side*Cut.KERF_M*.5
 var biggest_spill:=0.
 var orientation:=true
 var cap_area:=0.
 for k in range(0,indices.size(),3):
  var p:Vector3=vertices[indices[k]]
  var q:Vector3=vertices[indices[k+1]]
  var r:Vector3=vertices[indices[k+2]]
  local_volume+=p.dot(r.cross(q))/6.
  var h:=Vector3(n.dot(p)-trim,n.dot(q)-trim,n.dot(r)-trim)
  biggest_spill=maxf(biggest_spill,maxf(-side*h.x,maxf(-side*h.y,-side*h.z)))
  if h.abs().length()<.000001:
   if tags[k/3]!=Cut.SAWN:orientation=false
   current_depth_faces+=1
   var cross:=(r-p).cross(q-p)
   orientation=orientation and cross.dot(-side*n)>0.
   cap_area+=cross.length()*.5
  elif tags[k/3]==Cut.SAWN:previous_cut_faces+=1
  for j in 3:
   var u:=indices[k+j]
   var v:=indices[k+(j+1)%3]
   var edge:=Vector2i(mini(u,v),maxi(u,v))
   var seen:Vector2i=edges.get(edge,Vector2i.ZERO)
   if u<v:seen.x+=1
   else:seen.y+=1
   edges[edge]=seen
 var closed:=true
 for e:Vector2i in edges.values():
  if e!=Vector2i.ONE:closed=false
 check(closed and local_volume>=Cut.MIN_VOLUME_M3,label+" complete outward closed mesh")
 check(absf(local_volume-float(piece.volume))<.000000003,label+" independent signed volume")
 check(biggest_spill<.000001,label+" no material crosses into 1mm channel")
 check(orientation and current_depth_faces>=3 and cap_area>0.,label+" cap at correct edge/depth, tags and winding")
 check(vertices.size()<=Cut.MAX_VERTICES and indices.size()<=Cut.MAX_FACES*3 and tags.size()*3==indices.size() and previous_cut_faces>=0,label+" output capacity and tags")

func split_check(piece:Dictionary,n:Vector3,offset:float,label:String)->Dictionary:
 var t:=Time.get_ticks_usec()
 var result:=Cut.split(piece,n,offset)
 cpu.append(float(Time.get_ticks_usec()-t)/1000.)
 check(not result.is_empty(),label+" accepted")
 if result.is_empty():return {}
 inspect(result.negative,n.normalized(),offset,-1.,label+" negative")
 inspect(result.positive,n.normalized(),offset,1.,label+" positive")
 check(result.loss_m3>0. and absf(float(piece.volume)-float(result.negative.volume)-float(result.positive.volume)-float(result.loss_m3))<.000000003,label+" conservation includes positive kerf")
 return result

func route(seed:int,lot:String,label:String)->void:
 var root_piece:=Cut.root(seed,lot)
 var first:=split_check(root_piece,Vector3.RIGHT,0.,label+" 1 axial length")
 if first.is_empty():return
 var second:=split_check(first.negative,Vector3.BACK,.009,label+" 2 off-centre on extracted piece")
 if second.is_empty():return
 var n:=Vector3(.3,1.,.5).normalized()
 var range_m:=projected(second.negative,n)
 var offset:=(range_m.x+range_m.y)*.5
 var third:=split_check(second.negative,n,offset,label+" 3 oblique on new descendant")
 if third.is_empty():return
 var total_volume:=float(first.positive.volume)+float(second.positive.volume)+float(third.negative.volume)+float(third.positive.volume)
 var loss:=float(first.loss_m3)+float(second.loss_m3)+float(third.loss_m3)
 check(absf(float(root_piece.volume)-total_volume-loss)<.00000001,label+" mass across all leaves and 3 kerfs")
 check(third.negative.surfaces.count(Cut.SAWN)>0 and third.positive.surfaces.count(Cut.SAWN)>0,label+" retains cut face tags")
 check(Cut.split(second.negative,n,offset)==third,label+" deterministic replay")
 if label=="player":print("J3_PLAYER_PLAN seed=",seed," lot=",lot," oblique_offset=",offset," source_m3=",root_piece.volume," loss_m3=",loss)

func run()->void:
 var block:=box()
 var split:=split_check(block,Vector3(10.,0.,0.),.0125,"analytical cube")
 if not split.is_empty():
  check(absf(split.negative.volume-.00448)<.000000006 and absf(split.positive.volume-.00348)<.000000006 and absf(split.loss_m3-.00004)<.000000006,"known planar 1mm kerf, volumes in m3")
  var switched:=Cut.split(block,Vector3.LEFT,-.0125)
  check(not switched.is_empty() and absf(switched.negative.volume-split.positive.volume)<.000000006,"flipped normal exchanges sides")
  check(Cut.split(split.negative,Vector3.RIGHT,.0125).is_empty(),"same removed plane cannot saw again")
  check(Cut.split(split.positive,Vector3.RIGHT,.013).is_empty(),"cut coincident with existing inner wall rejected")
 for plane:Vector2 in [Vector2(.10,1.),Vector2(.499,1.),Vector2(.0999,1.),Vector2(.095,1.),Vector2(-.1,1.),Vector2(NAN,1.),Vector2(0.,0.),Vector2(0.,INF)]:
  check(Cut.split(block,Vector3(plane.y,0,0),plane.x).is_empty(),"miss/graze/too thin/nonfinite %s"%[plane])
 var corrupt:=block.duplicate(true)
 corrupt.volume=.010
 check(Cut.split(corrupt,Vector3.RIGHT,0.).is_empty(),"receipt cannot override actual volume")
 corrupt=block.duplicate(true)
 var illegal:PackedInt32Array=corrupt.indices
 illegal[0]=8
 corrupt.indices=illegal
 check(Cut.split(corrupt,Vector3.RIGHT,0.).is_empty(),"bad index rejected before reading")
 check(Cut.root(0,"dew").is_empty() and Cut.root(1,"unknown").is_empty(),"source lookup fails closed")
 route(760291922,"dew","player")
 for lot:String in ["dew","apricot","violet"]:
  for seed in [1,23,15137,439137,1113749074,2147483647]:
   route(seed,lot,"%s/%s"%[lot,seed])
 var seed_chain:=Cut.root(379311,"dew")
 var leaves:Array[Dictionary]=[seed_chain]
 var total_loss:=0.
 for i in 12:
  var largest:=0
  for j in leaves.size():
   if leaves[j].volume>leaves[largest].volume:largest=j
  var piece:=leaves[largest]
  var n:Vector3=[Vector3.RIGHT,Vector3.BACK,Vector3(.3,.8,.5).normalized(),Vector3.UP][i%4]
  var bounds:=projected(piece,n)
  var result:=split_check(piece,n,(bounds.x+bounds.y)*.5,"bounded 12-saw chain "+str(i))
  if result.is_empty():break
  leaves.remove_at(largest)
  leaves.append(result.negative)
  leaves.append(result.positive)
  total_loss+=float(result.loss_m3)
 var summed:=0.
 for leaf in leaves:summed+=float(leaf.volume)
 check(leaves.size()==13 and absf(summed+total_loss-float(seed_chain.volume))<.00000003,"12 operations retain exactly 13 closed pieces and conserve mass")
 var incident:=Cut.root(15137,"violet")
 var known:PackedVector3Array=incident.vertices
 var selected:=-1
 for i in known.size():
  if absf(known[i].x)<.025:
   selected=i
   break
 check(selected>=0,"seed has a vertex near centre")
 if selected>=0:split_check(incident,Vector3.RIGHT,known[selected].x+Cut.KERF_M*.5,"kerf wall passes through an explicit source vertex")
 cpu.sort()
 print("J3_CUT_RESULT ",total-failures,"/",total," cap_cases=",cpu.size()," split_cpu_p50_ms=",cpu[cpu.size()/2]," p95_ms=",cpu[int((cpu.size()-1)*.95)]," max_ms=",cpu[-1])
 quit(0 if failures==0 else 1)