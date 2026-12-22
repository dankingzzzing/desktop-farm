extends SceneTree
## Bench-scale production prop (no main scene). Raw render triangles prove
## button caps are visible, no prop parts block sight/cutting, and the aperture
## has a real unobstructed path. The sole active-capable light is specimen-scoped.
const Stand = preload("res://scripts/lapidary_optical_stand.gd")
const ORIGIN := Vector3(.21,.8525,0)
var checks:=0
var failures:=0

func _initialize()->void:
 print("J2_STAND_PID ",OS.get_process_id())
 create_timer(24.).timeout.connect(func():quit(90))
 call_deferred("run")

func check(ok:bool,label_:String)->void:
 checks+=1
 if not ok:
  failures+=1
  push_error(label_)

func first_hit(stand:Node3D,from:Vector3,to:Vector3)->Dictionary:
 var best:={}
 var min_dist:=INF
 for m:MeshInstance3D in stand.find_children("*","MeshInstance3D",true,false):
  if m.mesh==null:continue
  var tr:=m.global_transform
  if not (tr*m.get_aabb()).grow(.00003).intersects_segment(from,to):continue
  var triangles:=m.mesh.get_faces()
  for i in range(0,triangles.size(),3):
   var hit:Variant=Geometry3D.segment_intersects_triangle(from,to,tr*triangles[i],tr*triangles[i+1],tr*triangles[i+2])
   if not hit is Vector3:continue
   var dist:=from.distance_squared_to(hit)
   if dist<min_dist:
    min_dist=dist;best={"label":str(m.name),"at":hit}
 return best

func run()->void:
 var farm:=root.get_node("Farm")
 var slot:String=farm.save_dir
 var flags:=Array(OS.get_cmdline_user_args())
 if not farm.test_mode or not slot.is_absolute_path() or slot==OS.get_user_data_dir() or not flags.has("--save-dir="+slot) or not DirAccess.get_files_at(slot).is_empty() or not DirAccess.get_directories_at(slot).is_empty():quit(2);return
 var station:=Node3D.new()
 root.add_child(station)
 var stand:=Stand.install(station,ORIGIN)
 check(Stand.sample_anchor(stand).is_equal_approx(stand.get_node("SampleSupport").global_position),"support marker equals data")
 check(Stand.aperture(stand).is_equal_approx(stand.get_node("Aperture").global_position),"aperture marker equals data")
 check(Stand.sample_point(stand).is_equal_approx(stand.get_node("SampleSwitch").global_position),"left actual switch marker equals data")
 check(Stand.switch_point(stand).is_equal_approx(stand.get_node("LampSwitch").global_position),"right actual switch marker equals data")
 check(absf(Stand.sample_point(stand).distance_to(Stand.switch_point(stand))-.264)<.00001,"switches separated by 26.4cm physically")
 check(stand.find_children("*","CollisionObject3D",true,false).is_empty(),"adds no collision to old route")
 var beam:=stand.get_node_or_null("SpecimenBacklight") as SpotLight3D
 check(is_instance_valid(beam) and stand.find_children("*","Light3D",true,false).size()==1,"only one scoped rear scene light")
 check(beam.light_cull_mask==Stand.SPECIMEN_LIGHT_LAYER and (beam.light_cull_mask&1)==0,"lamp cannot light any original mesh on base layer")
 check(not beam.shadow_enabled and beam.spot_range<=.31 and beam.spot_angle<=31.,"short non-shadowing cone, no scene spill")
 check(beam.light_bake_mode==Light3D.BAKE_DISABLED and beam.light_indirect_energy==0. and beam.light_volumetric_fog_energy==0.,"no baked, indirect or fog spill")
 var lower:=Vector3(INF,INF,INF)
 var upper:=Vector3(-INF,-INF,-INF)
 var count:=0
 var triangles:=0
 for m:MeshInstance3D in stand.find_children("*","MeshInstance3D",true,false):
  count+=1
  var box:=m.transform*m.get_aabb()
  lower=lower.min(box.position)
  upper=upper.max(box.end)
  triangles+=m.mesh.get_faces().size()/3
 print("J2_STAND_MESHES ",count," tris=",triangles," min=",lower," max=",upper)
 check(count<=8 and triangles<1850,"batched bench prop, fewer than 1850 triangles")
 check(lower.x>=-.229 and upper.x<=.229 and lower.z>=-.178 and upper.z<=.201 and lower.y>=-.001 and upper.y<.32,"prop wholly inside original worktop envelope")
 var mount:=Stand.sample_anchor(stand)
 var foot:=first_hit(stand,mount+Vector3.UP*.02,mount-Vector3.UP*.018)
 check(foot.get("label","")=="FeltCradle" and absf(float(foot.at.y)-mount.y)<.0001,"witness sits on physical felt floor")
 var light_at:=Stand.aperture(stand)
 var toward_face:Vector3=(mount+Vector3.UP*.11-beam.global_position).normalized()
 check(beam.global_position.distance_to(light_at)<.005 and (-beam.global_basis.z).dot(toward_face)>.95,"real source behind sample, aimed through centre rather than directly at viewer")
 # A narrow cone near the face (not a promise of physical full-spectrum refraction).
 for x in [-.021,0.,.021]:
  for y in [-.017,0.,.017]:
   var launch:=light_at+Vector3(x,y,.001)
   check(first_hit(stand,launch,mount+Vector3(x,.113+y,0)).is_empty(),"backlight path is not a solid fake door")
 for eye:Vector3 in [Vector3(.39,1.57,1.25),Vector3(-.12,1.41,.98),Vector3(.48,1.51,.95)]:
  for point:Vector3 in [Stand.sample_point(stand),Stand.switch_point(stand)]:
   var hit:=first_hit(stand,eye,point+(point-eye).normalized()*.020)
   check(hit.get("label","") in ["Gasket","SwitchPorcelain","StatusLens","BrassEdge"],"plinth and hood do not obscure physical knob "+str(point))
 # Right appraisal/left saw sight areas remain separate from the stand even
 # if an integration wants to show it in a wide view with no stock active.
 for x in [-1.29,-1.03,-.79,-.56]:
  check(first_hit(stand,Vector3(-.42,1.65,2.23),Vector3(x,1.04,.31)).is_empty(),"existing cut bed remains clear")
 for x in [.81,.98,1.15]:
  check(first_hit(stand,Vector3(1.26,1.62,.99),Vector3(x,1.09,.26)).is_empty(),"existing appraisal centre remains clear")
 var emitter:=stand.get_meta("diffuser_material") as StandardMaterial3D
 var pilot:=stand.get_meta("pilot_material") as StandardMaterial3D
 check(not beam.visible and not emitter.emission_enabled and not pilot.emission_enabled,"starts with real lamp fixtures off")
 Stand.set_lit(stand,true)
 check(beam.visible and emitter.emission_enabled and pilot.emission_enabled,"rear beam, aperture and status surfaces turn on together")
 Stand.set_lit(stand,false)
 check(not beam.visible and not emitter.emission_enabled and not pilot.emission_enabled,"rear beam, aperture and status surfaces turn off together")
 check(DirAccess.get_files_at(slot).is_empty(),"no save transaction")
 station.queue_free()
 await process_frame
 print("RESULT J2_OPTICAL_STAND ",checks-failures,"/",checks)
 quit(int(failures>0))
