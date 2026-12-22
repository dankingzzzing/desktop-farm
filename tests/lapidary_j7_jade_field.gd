extends SceneTree
## Stable source-space matter, no user saves or model economy.
const Jade=preload("res://scripts/lapidary_jade_field_v2.gd")
const Rough=preload("res://scripts/lapidary_jade_rough_v2.gd")
const Old=preload("res://scripts/lapidary_mineral_field_v1.gd")
var n:=0
var errors:=0

func _initialize()->void:
 call_deferred("_run")

func test(ok:bool,msg:String)->void:
 n+=1
 if not ok:
  errors+=1
  push_error(msg)

func _run()->void:
 var total_positions:=0
 var started:=Time.get_ticks_usec()
 for s in [1,220141,205405,90899,32443,44788]:
  var seed_value:=int(s)
  var shape:Dictionary=Rough.profile(seed_value,"dew")
  var dims:Vector3=shape.extent
  var raw:=Jade.material(seed_value,"dew",dims)
  var cap:=Jade.material(seed_value,"dew",dims,1,true)
  test(raw==Jade.material(seed_value,"dew",dims) and raw!=cap and raw.shader!=Old.SHADER,"v1/v2 and surface modes do not alias")
  var min_root:=1.;var max_root:=0.;var min_wisp:=1.;var max_wisp:=0.;var min_c:=1.;var max_c:=0.;var max_trace:=0.
  var windows:=0;var opaque_rind:=0;var range_valid:=true;var depth_reconstructs:=true;var stable:=true
  for surface:Vector3 in shape.vertices:
   var rind:=Jade.evaluate(seed_value,"dew",surface,dims,0.)
   var inside:Vector3=surface*.6
   var dep:float=Rough.depth(shape,inside)
   var cut:=Jade.evaluate(seed_value,"dew",inside,dims,dep)
   var twin:=Jade.evaluate(seed_value,"dew",inside,dims,dep)
   total_positions+=1
   var rgb:Color=cut.color
   stable=stable and cut==twin
   windows+=int(rind.core_mix>.45)
   opaque_rind+=int(rind.weather_mix>.95)
   min_root=minf(min_root,cut.root);max_root=maxf(max_root,cut.root)
   min_wisp=minf(min_wisp,cut.wisp);max_wisp=maxf(max_wisp,cut.wisp)
   # A sparsely sampled single concentric ring can miss a narrow vein.
   # Check independently spaced real interior positions without relaxing
   # the strength threshold; scarce defects are not surface decals.
   max_trace=maxf(max_trace,cut.trace)
   for radius:float in [.26,.43,.78]:
    var probe:=surface*radius
    max_trace=maxf(max_trace,Jade.evaluate(seed_value,"dew",probe,dims,Rough.depth(shape,probe)).trace)
   min_c=minf(min_c,cut.clarity);max_c=maxf(max_c,cut.clarity)
   range_valid=range_valid and rgb.r>=0. and rgb.g<=1. and rgb.g>=0. and rgb.b<=1. and cut.clarity>=0. and cut.clarity<=1.
   depth_reconstructs=depth_reconstructs and cut.core_mix>.97
  test(stable and range_valid,"determinism and optical bounds seed "+str(seed_value))
  test(windows>=1 and opaque_rind>shape.vertices.size()*.60,"rind dominates but real windows exist seed "+str(seed_value))
  test(depth_reconstructs,"interior crest must actually emerge with depth")
  test(max_root-min_root>.5 and max_wisp-min_wisp>.3 and max_trace>.1 and max_c-min_c>.25,"fold/cotton/impurity/transmission ranges")
  var input:Vector3=(shape.vertices as PackedVector3Array)[19]*.55
  test(Jade.evaluate(seed_value,"dew",input,dims,.04)!=Jade.evaluate(seed_value+53,"dew",input,dims,.04),"different identity has different matter")
  print("J7_JADE seed ",seed_value," shell vertices ",shape.vertices.size()," jade windows ",windows," soil ",opaque_rind," range(root/wisp/clarity) ",max_root-min_root,"/",max_wisp-min_wisp,"/",max_c-min_c)
 for key in 60:Jade.material(key,"dew",Vector3(.16,.1,.12))
 test(Jade._cache.size()<=Jade.CACHE_LIMIT,"bounded immutable shared base materials")
 print("RESULT J7_JADE_FIELD ",n-errors,"/",n," actual shell sites ",total_positions," wall_ms ",(Time.get_ticks_usec()-started)/1000.)
 quit(1 if errors else 0)
