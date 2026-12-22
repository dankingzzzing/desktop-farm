extends SceneTree
## Independent J7 geometry/custody gate. Only accepts an explicitly empty test save.
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const Rough=preload("res://scripts/lapidary_rough_v1.gd")
const Jade=preload("res://scripts/lapidary_jade_rough_v2.gd")
const Saw=preload("res://scripts/lapidary_saw_receipt.gd")
const Stock=preload("res://scripts/lapidary_portfolio.gd")
const Mode=preload("res://scripts/lapidary_light_saw.gd")
var n:=0
var fail:=0
var farm:Node
var d:RefCounted
func _initialize()->void:
 print("J7_JADE_PID ",OS.get_process_id())
 call_deferred("_run")
func ck(ok:bool,label:String)->bool:
 n+=1
 if not ok:fail+=1;push_error("J7_JADE_FAIL "+label)
 return ok
func same(a:Dictionary,b:Dictionary)->bool:
 return not a.is_empty() and not b.is_empty() and a.vertices==b.vertices and a.indices==b.indices and a.surfaces==b.surfaces and a.volume==b.volume
func guide(p:Dictionary,mode:String)->Vector4:
 var g:=Mode.configure(mode,p.vertices);var t:=deg_to_rad(g.x)
 return Vector4(cos(t),0.,sin(t),g.z)
func concavity(p:Dictionary)->float:
 var ret:=0.
 for k in range(0,p.indices.size(),3):
  var a:Vector3=p.vertices[p.indices[k]];var b:Vector3=p.vertices[p.indices[k+1]];var c:Vector3=p.vertices[p.indices[k+2]]
  var norm:Vector3=(c-a).cross(b-a).normalized()
  for pt:Vector3 in p.vertices:ret=maxf(ret,norm.dot(pt-a))
 return ret
func geometry()->void:
 var tic:=Time.get_ticks_usec()
 for seed:int in [1,65522,Stock.seed_for(1,"dew"),2147483647,41]:
  var old:=Cut.root(seed,"dew");var modern:=Cut.root(seed,"dew",2)
  if not ck(old.vertices==Rough.profile(seed,"dew").vertices and not old.has("geometry_version") and not modern.is_empty(),"legacy unchanged and new stock exists"):continue
  ck(is_equal_approx(Cut._solid_volume(modern.vertices,modern.indices),modern.volume),"closed, oriented source")
  ck(concavity(modern)>.001,"source has actual concavity >1 mm, not a convex hull")
  ck(same(modern,Cut.root(seed,"dew",2)),"deterministic source")
  for mode in ["Recommend","Along","Across"]:
   var plane:=guide(modern,mode)
   var result:=Cut.split(modern,Vector3(plane.x,plane.y,plane.z),plane.w)
   if not ck(not result.is_empty(),"%s %s first cut" % [seed,mode]):continue
   var kept:Dictionary=result.positive
   var other:Dictionary=result.negative
   ck(Cut._solid_volume(kept.vertices,kept.indices)>0. and Cut._solid_volume(other.vertices,other.indices)>0.,"both winding-manifold")
   ck(result.loss_m3>0 and absf(modern.volume-result.loss_m3-kept.volume-other.volume)<1e-9,"volume conservation plus physical kerf")
   var next:=guide(kept,"Across");var replay:=Cut.split(kept,Vector3(next.x,next.y,next.z),next.w)
   ck(not replay.is_empty(),"%s %s consecutive actual cut"%[seed,mode])
 ck(Cut.root(1,"dew",2).vertices!=Cut.root(65522,"dew",2).vertices,"high-bit seed distinction")
 print("J7_JADE_GEOM_US ",Time.get_ticks_usec()-tic," profile ",Jade.profile(Stock.seed_for(1,"dew"),"dew").aabb)
func section_topology()->void:
 # Extrude a U-shaped prism: a longitudinal saw has one non-star-shaped rim
 # requiring ear clipping, while a raised horizontal pass has two loose rims.
 var outline:=PackedVector2Array([Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(.45,1),Vector2(.45,-.3),Vector2(-.45,-.3),Vector2(-.45,1),Vector2(-1,1)])
 var points:=PackedVector3Array();var ids:=PackedInt32Array();var count:=outline.size()
 for z in [-.061,.061]:
  for p in outline:points.append(Vector3(p.x*.09,p.y*.08,z))
 var flat:=Geometry2D.triangulate_polygon(outline)
 for i in range(0,flat.size(),3):
  var a:=flat[i];var b:=flat[i+1];var c:=flat[i+2]
  ids.append_array(PackedInt32Array([a,b,c,a+count,c+count,b+count]))
 for j in count:
  var k:=(j+1)%count
  ids.append_array(PackedInt32Array([j,j+count,k+count,j,k+count,k]))
 var tags:=PackedInt32Array();tags.resize(ids.size()/3)
 var piece:={"vertices":points,"indices":ids,"surfaces":tags,"volume":Cut._solid_volume(points,ids),"geometry_version":2}
 if not ck(piece.volume>0,"U-shape test fixture is closed"):return
 var horizontal:=Cut.split(piece,Vector3.BACK,0.)
 ck(not horizontal.is_empty(),"non-star U rim triangulates without fan across its notch")
 if not horizontal.is_empty():
  var expected:=float(piece.volume)*Cut.KERF_M/.122
  ck(absf(horizontal.loss_m3-expected)<1e-8,"analytic U cross-sectional kerf (not convexified)")
  for side in ["negative","positive"]:
   var child:Dictionary=horizontal[side]
   for i in child.surfaces.size():
    if child.surfaces[i]!=Cut.SAWN:continue
    var q:=Vector3.ZERO
    for j in 3:q+=child.vertices[child.indices[i*3+j]]
    q/=3.
    if absf(q.x)<.45*.09 and q.y>-.3*.08:
     ck(false,"no cap over empty notch");return
  ck(true,"all generated cap triangles preserve recessed outline")
 ck(Cut.split(piece,Vector3.UP,0.).is_empty(),"two disjoint rims rejected rather than bridged")
func timing()->void:
 var perf:Array[float]=[];var art:Array[float]=[]
 var p:=Cut.root(Stock.seed_for(1,"dew"),"dew",2)
 var field=preload("res://scripts/lapidary_free_piece_art.gd")
 for i in 15:
  var angle:=i*PI/19.;var dir:=Vector3(cos(angle),.09,sin(angle))
  var start:=Time.get_ticks_usec()
  var pair:=Cut.split(p,dir,(i%4)*.001)
  perf.append((Time.get_ticks_usec()-start)/1000.)
  if not ck(not pair.is_empty(),"tilted perf fixture cut "+str(i)):continue
  start=Time.get_ticks_usec();var render:=field.mesh(pair.positive,Stock.seed_for(1,"dew"),"dew")
  art.append((Time.get_ticks_usec()-start)/1000.)
  ck(render.get_surface_count()==2,"real separate rind and section mesh, with material")
 perf.sort();art.sort()
 if art.size()==15:print("J7_JADE_CPU_MS clip p50=",perf[7]," p95=",perf[14]," cut_render_build p50=",art[7]," p95=",art[14])
func custody()->void:
 farm.set_process(false)
 var initial:Dictionary=farm._save_data()
 initial.coins=1000
 if not ck(farm._write_save(initial,farm.SaveSlot.MAIN,true) and farm.load_game(false,false),"fresh fixture"):return
 var view:Dictionary=d.stock_view("dew")
 if not ck(view.version==4 and view.can_buy and d.buy_preview("dew",view.id,view.seed),"true version-locked purchase"):return
 var price:int=view.price
 var initial_piece:Dictionary=d.saw_view().active
 ck(same(initial_piece,Cut.root(view.seed,"dew",view.version)) and farm.coins==1000-price,"paid actual variant, ledger once")
 var fake:Dictionary=d.snapshot();fake.phase="cut";fake.face="along"
 ck(not preload("res://scripts/lapidary_domain.gd").valid(fake),"cannot load a V2 fixed-cut receipt produced by no legitimate transaction")
 ck(not d.cut("along"),"legacy pseudo-cut blocked for v2")
 for label in ["Recommend","Across"]:
  var before:Dictionary=d.saw_view()
  var g:=guide(before.active,label)
  if not ck(d.saw_prepare(Vector3(g.x,g.y,g.z),g.w),"persistent prepare "+label):return
  var tok:int=d.saw_view().draft.token
  if not ck(d.saw_advance(tok,375) and farm.load_game(false,false),"paid path pause and reload"):return
  ck(d.saw_view().draft.progress_q==375 and same(before.active,d.saw_view().active),"exact held progress, source unchanged")
  if not ck(d.saw_advance(tok,1000),"real completion "+label):return
  var state:Dictionary=d.saw_view()
  if not ck(d.saw_select(state.history[-1].positive),"select explicit nondefault sibling"):return
 if not ck(d.saw_view().pieces.size()==3,"two cuts retain all three branches"):return
 var worked:Dictionary=d.finish_view().active
 for stage in 3:
  var before:Dictionary=d.finish_view()
  if not ck(d.finish_prepare(0 if stage==0 else int(before.face)),"clamp finishing stage "+str(stage)):return
  var token:int=d.finish_view().draft.token
  if not ck(d.finish_advance(token,1000),"actual finish "+str(stage)):return
  var after:Dictionary=d.finish_view().active
  ck(after.volume<before.active.volume if stage<2 else same(before.active,after),"physical grind, optical polish")
 if not ck(d.finish_certify(),"certify"):return
 var item:Dictionary=d.finish_view().active
 var offer:Dictionary=d.exchange_view()
 if not ck(offer.ready and d.settle_collect(offer.id),"collect authentic paid cut"):return
 if not ck(farm.load_game(false,false),"reload collected piece from JSON"):return
 var held:Dictionary=d.collection_item(offer.id)
 ck(not held.is_empty() and held.specimen.version==view.version and same(held.active,item) and held.pieces.size()==3 and farm.coins==1000-price,"museum retains exact geometry, identity, siblings, money")
func _run()->void:
 farm=root.get_node("Farm");d=farm.lapidary
 var path:String=farm.save_dir
 if not farm.test_mode or path==OS.get_user_data_dir() or not path.is_absolute_path() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+path) or not DirAccess.get_files_at(path).is_empty() or not DirAccess.get_directories_at(path).is_empty():quit(2);return
 geometry();section_topology();timing();custody()
 print("J7_JADE_RESULT ",n-fail,"/",n)
 quit(1 if fail else 0)
