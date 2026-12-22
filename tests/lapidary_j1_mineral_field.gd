extends SceneTree
## Headless deterministic field contract. Run with --path <isolated project>.
const Field = preload("res://scripts/lapidary_mineral_field_v1.gd")
const EXTENT := Vector3(.213,.147,.182)
const LOTS := ["dew","apricot","violet"]
var passed := 0
var failed := 0
var biggest_coherence_error := 0.
var min_seed_effect := 1.
var min_depth_change := 1.
var min_axis_change := 1.

func _initialize() -> void:
 call_deferred("_run")

func check(ok:bool,label:String) -> void:
 if ok:
  passed+=1
 else:
  failed+=1
  printerr(label)

func _run() -> void:
 for lot:String in LOTS:
  _validate_field(lot)
 print("J1_FIELD passed:%d failed:%d join_max:%0.8f seed_mean_min:%0.6f depth_color_min:%0.6f axis_y_mean_min:%0.6f" %
  [passed,failed,biggest_coherence_error,min_seed_effect,min_depth_change,min_axis_change])
 quit(0 if failed==0 else 1)

func _validate_field(lot:String) -> void:
 # Two independent cuts which share an oblique line, not the same offset
 # or the same local basis system. Rotate their presentations separately.
 var u := Vector3(1.,.23,.51).normalized()
 var normal_a := u.cross(Vector3(.22,1.,.71)).normalized()
 var normal_b := u.cross(Vector3(.39,-.62,1.)).normalized()
 var basis_a := Basis(u,normal_a.cross(u),normal_a)
 var basis_b := Basis(-u,normal_b.cross(-u),normal_b)
 var stage_a := Transform3D(basis_a.rotated(Vector3.UP,.81),Vector3(-.26,.23,.4))
 var stage_b := Transform3D(basis_b.rotated(Vector3.RIGHT,.49),Vector3(.33,.54,.16))
 var center := Vector3(-.010,.006,-.012)
 var seed := -48994
 var axis_delta := 0.
 var seed_delta := 0.
 var depth_delta := 0.
 var joined := 0.
 for i in 29:
  var x := lerpf(-.089,.089,float(i)/28.)
  var point_a := center + basis_a * (stage_a.affine_inverse()*(stage_a*Vector3(x,0.,0.)))
  var point_b := center + basis_b * (stage_b.affine_inverse()*(stage_b*Vector3(-x,0.,0.)))
  var a := Field.evaluate(seed,lot,point_a,EXTENT,.055)
  var b := Field.evaluate(seed,lot,point_b,EXTENT,.055)
  for feature:String in ["root","wisp","trace","concentration","roughness"]:
   joined = maxf(joined,absf(float(a[feature])-float(b[feature])))
  var changed_seed := Field.evaluate(seed+71,lot,point_a,EXTENT,.055)
  seed_delta += absf(a.concentration-changed_seed.concentration)/29.
  var y_shifted := Field.evaluate(seed,lot,point_a+Vector3(0.,.031,0.),EXTENT,.055)
  axis_delta += absf(a.concentration-y_shifted.concentration)/29.
  var rind := Field.evaluate(seed,lot,point_a,EXTENT,0.)
  var transition := Field.evaluate(seed,lot,point_a,EXTENT,.015)
  check(rind.zone==0 and transition.zone==1 and a.zone==2,lot+" shape-depth weathering zones")
  var ca:Color = a.color
  var cr:Color = rind.color
  depth_delta += Vector3(ca.r-cr.r,ca.g-cr.g,ca.b-cr.b).length()/29.
  var repeat := Field.evaluate(seed,lot,point_a,EXTENT,.055)
  check(a==repeat,lot+" stable sample across identical queries")
 biggest_coherence_error = maxf(biggest_coherence_error,joined)
 min_seed_effect = minf(min_seed_effect,seed_delta)
 min_depth_change = minf(min_depth_change,depth_delta)
 min_axis_change = minf(min_axis_change,axis_delta)
 check(joined<.0002,lot+" same matter across independently oriented planes")
 check(seed_delta>.025,lot+" independent seed appearance")
 check(depth_delta>.030,lot+" measurable rind/core color")
 check(axis_delta>.025,lot+" field depends on full 3D coordinate")
 var key := Field.material(seed,lot,EXTENT,1,true)
 check(key==Field.material(seed,lot,EXTENT,1,true),lot+" stable material and uniform reuse")
 check(key.get_shader_parameter("surface_mode")==1 and key.get_shader_parameter("use_mesh_depth"),lot+" cap uses depth")
 var rind_material := Field.material(seed,lot,EXTENT)
 check(rind_material.get_shader_parameter("surface_mode")==0 and
  rind_material.get_shader_parameter("seed_phase")==key.get_shader_parameter("seed_phase"),lot+" exterior shares stone identity")
