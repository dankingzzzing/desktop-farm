extends "res://tests/j8_pump_route.gd"
## Uses the ordinary farm, editor, physical E contact and transaction from J8.
## Fixed player viewpoints in addition to its projective bench close-ups.
## --j9-baseline consumes the same script on the frozen J8 checkout.
var provenance:Dictionary={}
var spray_footprint:=0.
func j9_camera(mark:String)->bool:
 if not walk.active:game.toggle_field_mode()
 if not walk.first_person.active:key(KEY_C)
 if not walk.first_person.active:return false
 var source:=Grid.point(game.world,0,Grid.SOURCE)
 var plant:=Grid.nozzle(game.world,0,HEAD)
 var focus:=source+Vector3(.25,.22,-.025) if mark=="headworks" else plant+Vector3(-.48,.13,.31)
 var steps:Array=[Vector2(.74,1.61),Vector2(.90,1.43),Vector2(1.43,.93)] if mark=="headworks" else [Vector2(1.00,2.10),Vector2(1.33,1.93),Vector2(1.20,1.65)]
 if mark=="detail":
  # Stand on the service side and look across (not along) the flight path.
  focus=plant+Vector3(0.,.036,.37)
  steps=[Vector2(1.02,-.39),Vector2(1.05,.20),Vector2(1.34,.28),Vector2(-1.15,.08),Vector2(.55,1.30),Vector2(1.,2.10)]
 for offset:Vector2 in steps:
  var foot:=Vector2(focus.x,focus.z)+offset
  if not walk._clear(foot,foot+Vector2(.02,.02),walk.floor_height(foot)):continue
  stand(foot)
  var ray:=live.global_position.direction_to(focus)
  game._camera_yaw=rad_to_deg(atan2(-ray.x,-ray.z));walk.first_person.pitch=-rad_to_deg(asin(ray.y))
  walk.first_person.sync_camera();live.make_current()
  # No crop in post. Use the normal first-person camera, hide only interface
  # for the paired frames; the parent test also records the actual E prompt.
  game.hud.hide();walk.prompt.hide();walk.first_person._reticle.hide()
  provenance[mark]={"camera":str(live.global_transform),"fov":live.fov,"target":str(focus),"size":str(root.size),"minute":farm.minute,"weather":farm.weather}
  return true
 return false

func pair_frame(mark:String,filename:String)->void:
 if not verify(j9_camera(mark),"walkable first-person picture mark "+mark):return
 provenance[filename]=provenance[mark].duplicate(true)
 await super.snap(filename)
 var file:=FileAccess.open(save_path.path_join("water-poses.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(provenance,"  "));file.close()
 game.hud.show();walk.first_person._reticle.show();walk._update_prompt()

func snap(label:String)->void:
 await super.snap(label)
 var baseline_run:=Array(OS.get_cmdline_user_args()).has("--j9-baseline")
 if label=="j84-03-branch" and not baseline_run:
  var cutaway:Node3D=editor.get_node_or_null("BuriedMainSurvey")
  verify(is_instance_valid(cutaway) and cutaway.is_visible_in_tree() and cutaway.get_meta("built_runs",0)==2,"two paid buried edges surveyed, no orphan or ghost run")
  var actor:Node3D=devices.irrigation_pipe(0)
  var underground:PackedVector3Array=actor._edges["6:2>6:1"]
  var low:=false
  for v:Vector3 in underground:
   var wp:=actor.to_global(v)
   if wp.y<game.world.height_at(wp.x,wp.z)-.10:low=true
  verify(low,"rendered/played main physically buried beyond 0.10 m")
 if label=="j84-09-first-person":
  if not baseline_run:
   var pump:Node3D=devices.irrigation_pipe(0).station
   var volute:=pump.get_node_or_null("Volute") as MeshInstance3D
   verify(is_instance_valid(volute) and volute.material_override and volute.material_override.metallic==0.,"dielectric enameled housing")
   verify(not is_instance_valid(editor.get_node_or_null("BuriedMainSurvey")),"no survey overlay in play")
  if photos:
   var handle:Vector3=devices.irrigation_valve_position(0)
   if verify(aim_valve(handle),"reach service tap to take closed view"):
    key(KEY_E)
   verify(not network().open,"record genuinely closed valve rather than a stopped screenshot")
   await pair_frame("headworks","j9-pump-closed")
   if verify(aim_valve(handle),"reach same physical service tap to reopen"):
    key(KEY_E)
   verify(network().open,"open service tap, still no work without a receipt")
   await pair_frame("headworks","j9-pump-idle")
   await pair_frame("crop","j9-bed-idle")
   await pair_frame("detail","j9-close-idle")
 if label in ["j84-04-spray","j84-06-drip"] and photos:
  await pair_frame("crop","j9-bed-spray" if label=="j84-04-spray" else "j9-bed-drip")
  var flow:Node3D=devices.irrigation_target_flow(0,2)
  if not verify(is_instance_valid(flow) and flow.is_playing(),"capture only already authorized work receipt"):return
  var mark:="spray" if label=="j84-04-spray" else "drip"
  for frame:Vector2 in [Vector2(.22,1),Vector2(.43,2),Vector2(.60,3)]:
   flow._process(maxf(0.,flow._arrive+frame.x-flow._elapsed))
   await pair_frame("detail","j9-%s-flight-%d"%[mark,int(frame.y)])
  verify(flow._damp.multimesh.visible_instance_count>0,"the later native frame lands at the paid bed")
  if not baseline_run:
   var wet_width:float=flow._damp.multimesh.get_instance_transform(0).basis.x.length()
   verify(flow._damp.material_override is ShaderMaterial and wet_width>0.,"soil uses an actual soft absorbent footprint")
   if mark=="spray":spray_footprint=wet_width
   else:verify(wet_width<spray_footprint*.60,"drip contact is smaller than sprinkler at equal elapsed time")


# Freeze the ordinary production replay after a real Farm transaction and
# sample forward in simulation time; never turn particles on independently.
func replay_now(fx:Node3D)->void:
 if not photos or not is_instance_valid(fx):
  super.replay_now(fx)
  return
 fx.set_process(false)
 fx._process(maxf(0.,fx._arrive+.22-fx._elapsed))
