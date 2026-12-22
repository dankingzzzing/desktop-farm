
extends SceneTree
## Round J1 verifies the two existing cuts on actual generated convex stock.
## No farm save access; does not test extra planes, tool input or free cutting.
const Cleave=preload("res://scripts/lapidary_cleave.gd")
const Rough=preload("res://scripts/lapidary_rough_v1.gd")
const Field=preload("res://scripts/lapidary_mineral_field_v1.gd")
var checks:=0
var bad:=0

func _initialize()->void:
 call_deferred("run")

func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:
  bad+=1
  if bad<=24:push_error("J1_CLEAVE_FAIL "+label)

func key(p:Vector3)->String:
 return "%.10f,%.10f,%.10f"%[p.x,p.y,p.z]

func native_triangles(mesh:Mesh)->PackedVector3Array:
 var raw:Array=mesh.surface_get_arrays(0)
 var native:PackedVector3Array=raw[Mesh.ARRAY_VERTEX]
 var order:PackedInt32Array=raw[Mesh.ARRAY_INDEX]
 var triangles:=PackedVector3Array()
 for idx in order:triangles.append(native[idx])
 return triangles

func closed_volume(meshes:Array)->Dictionary:
 var balance:Dictionary={}
 var count:Dictionary={}
 var volume:=0.
 for part in meshes:
  var packed:PackedVector3Array=native_triangles(part.mesh)
  for i in range(0,packed.size(),3):
   var a:=packed[i]
   var b:=packed[i+1]
   var c:=packed[i+2]
   volume+=a.dot(c.cross(b))/6.
   for pair:Array in [[a,b],[b,c],[c,a]]:
    var ka:=key(pair[0])
    var kb:=key(pair[1])
    var forward:=ka<kb
    var edge:=ka+"/"+kb if forward else kb+"/"+ka
    balance[edge]=int(balance.get(edge,0))+(1 if forward else -1)
    count[edge]=int(count.get(edge,0))+1
 var defects:=0
 for e in count:
  if count[e]!=2 or balance[e]!=0:defects+=1
 return {"m3":volume,"defects":defects}

func cross_section(seed:int,lot:String,face:String)->void:
 var profile:=Rough.profile(seed,lot)
 var pieces:=Cleave._specimen_pieces(seed,lot,face)
 var label:="%d/%s/%s"%[seed,lot,face]
 ck(not pieces.is_empty(),label+" intersects")
 if pieces.is_empty():return
 var negative:=closed_volume(pieces.slice)
 var positive:=closed_volume(pieces.cap)
 ck(negative.defects==0 and positive.defects==0,label+" watertight halves %s %s"%[negative,positive])
 ck(negative.m3>0. and positive.m3>0.,label+" positive oriented volumes")
 ck(absf(negative.m3+positive.m3-float(profile.volume))<maxf(.00000003,float(profile.volume)*.0005),label+" volume conserved")
 var n:=Cleave.axis(face=="along")
 for side in 2:
  var data:Array=pieces.slice if side==0 else pieces.cap
  var plane:=Cleave.PLANE
  var cp:Array=data[1].mesh.surface_get_arrays(0)
  var points:PackedVector3Array=cp[Mesh.ARRAY_VERTEX]
  var uv:PackedVector2Array=cp[Mesh.ARRAY_TEX_UV2]
  var norms:PackedVector3Array=cp[Mesh.ARRAY_NORMAL]
  var exact:=uv.size()==points.size() and points.size()==norms.size()
  var deep:=0
  var weather:=0
  if exact:
   for i in points.size():
    var local:=points[i]
    exact=exact and absf(n.dot(local)-plane)<.000001 and absf(uv[i].x-Rough.depth(profile,local))<.000001 and norms[i].dot(n if side==0 else -n)>.99
    if uv[i].x>.032:deep+=1
    if uv[i].x<.001:weather+=1
  ck(exact and deep>0 and weather>0,label+" cap UV2 depth and normals side "+str(side))
  var worst:=0.
  for pt in native_triangles(data[0].mesh):
   var d:=n.dot(pt)-plane
   worst=maxf(worst,d if side==0 else -d)
  ck(worst<.000001,label+" exterior plane spill m "+str(worst))
 var host:=Node3D.new()
 root.add_child(host)
 Cleave.mount_cut(host,lot,face,true,seed)
 Cleave.pose(host,face,0.)
 var slice:=host.get_node("Slice") as Node3D
 var cap:=host.get_node("RindCap") as Node3D
 ck(slice.position.is_equal_approx(Cleave.specimen_rough_origin(profile)) and slice.position.is_equal_approx(cap.position) and not slice.get_node("LithicCore").visible,label+" split starts from same paid body")
 Cleave.pose(host,face,1.)
 ck(slice.get_node("LithicCore").visible and cap.get_node("LithicCore").visible,label+" inspection pieces reveal same cut")
 var lowest:=INF
 var seated:PackedVector3Array=slice.get_meta("specimen_bounds")
 for vertex in seated:lowest=minf(lowest,(slice.transform*vertex).y)
 ck(absf(lowest-Cleave.FELT_TOP)<.00001,label+" felt support contact")
 host.free()

func run()->void:
 var clock:=Time.get_ticks_usec()
 var lots:=["dew","apricot","violet"]
 for lot:String in lots:
  for seed:int in [1,23,15137,439137,1113749074,2147483647]:
   for face:String in ["along","across"]:
    cross_section(seed,lot,face)
 var v1_count:=Cleave.specimen_cache.size()
 ck(v1_count<=Cleave.V1_CACHE_MAX,"bounded cache")
 var parent:=Node3D.new()
 root.add_child(parent)
 Cleave.mount_cut(parent,"dew","along",true)
 Cleave.pose(parent,"along",1.)
 var old:=parent.get_node("Slice") as Node3D
 ck(old.position.is_equal_approx(Cleave.PAD) and old.has_node("LithicCore") and not old.has_meta("lapidary_specimen_seed"),"legacy fixed cut position and identity")
 parent.free()
 print("J1_CLEAVE_RESULT ",checks-bad,"/",checks," sample_cases=36 elapsed_ms=",float(Time.get_ticks_usec()-clock)/1000.," cache=",v1_count)
 quit(1 if bad else 0)