extends SceneTree
const Art=preload("res://scripts/lapidary_free_piece_art.gd")
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const Finish=preload("res://scripts/lapidary_finish_geometry.gd")
const LOTS:=["dew","apricot","violet"]
const CUTS:=[Vector3(.24,.31,1.),Vector3(1.,.12,-.27)]
const PALETTE_TEST:=["country","weathered","depths","body","veil","seed_phase","extent_m"]
var ok:=0
var bad:=0
var worst_area_error:=0.
var worst_facet_error:=0.

func _initialize()->void:
 call_deferred("_run")

func check(condition:bool,label:String)->void:
 if condition:
  ok+=1
 else:
  bad+=1
  printerr(label)

func _surface(named:ArrayMesh,kind:String)->int:
 for index in named.get_surface_count():
  if named.surface_get_name(index)==kind:return index
 return -1

func _total_area(body:ArrayMesh,which:int=-1)->float:
 var sum:=0.
 for id in body.get_surface_count():
  if which>=0 and id!=which:continue
  var a:=body.surface_get_arrays(id)
  var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  for i in range(0,ix.size(),3):
   var origin:=p[ix[i]]
   sum+=(p[ix[i+1]]-origin).cross(p[ix[i+2]]-origin).length()*.5
 return sum

func _cut_twice(lot:String,seed:int)->Dictionary:
 var piece:=Cut.root(seed,lot)
 for n:Vector3 in CUTS:
  n=n.normalized()
  var lo:=INF
  var hi:=-INF
  for p:Vector3 in piece.vertices:
   lo=minf(lo,p.dot(n));hi=maxf(hi,p.dot(n))
  var result:=Cut.split(piece,n,lerpf(lo,hi,.54))
  if result.is_empty():return {}
  piece=result.negative
 return piece

func _run()->void:
 for lot:String in LOTS:
  _validate(lot)
 print("J4_FINISH_ART PID=%d passed=%d failed=%d max_area_error_m2=%.10f max_plane_error_m=%.10f" %
  [OS.get_process_id(),ok,bad,worst_area_error,worst_facet_error])
 quit(0 if bad==0 else 1)

func _validate(lot:String)->void:
 var seed:=611582+LOTS.find(lot)*1651
 var prepared:=_cut_twice(lot,seed)
 check(not prepared.is_empty(),lot+" two real cut planes")
 if prepared.is_empty():return
 var faces:=Finish.faces(prepared)
 check(faces.size()>=2,lot+" carries old face and active face independently")
 if faces.size()<2:return
 var chosen:Dictionary=faces[0]
 var step:=Finish.trim(prepared,chosen.normal,chosen.offset_m,.00044)
 check(not step.is_empty(),lot+" physical outcome provides face")
 if step.is_empty():return
 var spec:Dictionary=step.face.duplicate()
 var baseline:=Art.mesh(step.piece,seed,lot)
 var all_area:=_total_area(baseline)
 var cut_surface:=_surface(baseline,"SawnSection")
 check(cut_surface>=0,lot+" fresh physical cap available")
 if cut_surface<0:return
 var original:=baseline.surface_get_material(cut_surface) as ShaderMaterial
 for stage in [1,2,3]:
  spec.stage=stage
  var m:=Art.mesh(step.piece,seed,lot,spec)
  var f:=_surface(m,"FinishedFacet")
  var previous:=_surface(m,"SawnSection")
  var rind:=_surface(m,"OriginalRind")
  check(f>=0 and previous>=0 and rind>=0,lot+" only one facet shaded/old cuts preserved "+str(stage))
  if f<0 or previous<0 or rind<0:continue
  var mat:=m.surface_get_material(f) as ShaderMaterial
  var other:=m.surface_get_material(previous) as ShaderMaterial
  var shell:=m.surface_get_material(rind) as ShaderMaterial
  check(mat!=null and mat.get_shader_parameter("finish_stage")==stage,lot+" correct durable stage uniform "+str(stage))
  # Godot returns null for an unset material override; the uniform's
  # declared shader default is 0 in that case.
  var cut_value:Variant=other.get_shader_parameter("finish_stage")
  var rind_value:Variant=shell.get_shader_parameter("finish_stage")
  check(other==original and (cut_value==null or cut_value==0) and (rind_value==null or rind_value==0),
   lot+" production cache unmodified "+str(stage))
  check(mat.shader==original.shader and mat.get_shader_parameter("use_mesh_depth"),
   lot+" preserved same true 3D mineral field "+str(stage))
  for name:String in PALETTE_TEST:
   check(mat.get_shader_parameter(name)==original.get_shader_parameter(name),lot+" no recolor "+name)
  var n:Vector3=spec.normal
  var d:float=spec.offset_m
  var across:Vector3=mat.get_shader_parameter("finish_cross")
  var along:Vector3=mat.get_shader_parameter("finish_along")
  check(absf(across.dot(n))<.00001 and absf(along.dot(n))<.00001 and absf(across.dot(along))<.00001,
   lot+" grooves defined in actual cap plane "+str(stage))
  var arr:=m.surface_get_arrays(f)
  var points:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
  var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
  var plane_err:=0.
  var outward:=true
  for j in points.size():
   plane_err=maxf(plane_err,absf(n.dot(points[j])-d))
   outward=outward and n.dot(normals[j])>.9999
  worst_facet_error=maxf(worst_facet_error,plane_err)
  var area_err:=maxf(absf(_total_area(m)-all_area),absf(_total_area(m,f)-float(spec.area_m2)))
  worst_area_error=maxf(worst_area_error,area_err)
  check(plane_err<.000020 and outward,lot+" no opposite/cross-plane shading "+str(stage))
  check(area_err<.000003 and baseline.get_aabb().is_equal_approx(m.get_aabb()),
   lot+" no display geometry tricks "+str(stage))
 var wrong:=spec.duplicate()
 wrong.normal=-spec.normal
 wrong.offset_m=-spec.offset_m
 check(_surface(Art.mesh(step.piece,seed,lot,wrong),"FinishedFacet")<0,lot+" matching distance alone does not shade reverse face")
 wrong.normal=spec.normal
 wrong.offset_m=spec.offset_m+.004
 check(_surface(Art.mesh(step.piece,seed,lot,wrong),"FinishedFacet")<0,lot+" stale plane does not shade adjacent face")
