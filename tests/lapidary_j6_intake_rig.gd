extends SceneTree
const Intake=preload("res://scripts/lapidary_market_intake.gd")
const Rig=preload("res://scripts/lapidary_market_intake_rig.gd")
const Rough=preload("res://scripts/lapidary_rough_v1.gd")
const SIZES:=[Vector2i(1280,800),Vector2i(900,600)]
var pass_count:=0
var fail_count:=0

func _initialize()->void:
 call_deferred("_run")

func check(condition:bool,what:String)->void:
 if condition:pass_count+=1
 else:fail_count+=1;printerr(what)

func _run()->void:
 var v:=SubViewport.new();v.size=SIZES[0];v.render_target_update_mode=SubViewport.UPDATE_DISABLED
 root.add_child(v)
 var room:=Node3D.new();v.add_child(room)
 room.position=Vector3(2.37,.72,18.99);room.rotation.y=PI
 var s:=Intake.new();room.add_child(s)
 s.install(room)
 check(s.entry_point().is_equal_approx(room.to_global(Intake.ENTRY_AT)),"entry is a real workshop-local plaque")
 s.rig=Rig.mount(s);s.rig.position=Intake.OAK_AT
 var side:=s.rig.get_node("IntakeSideLight") as SpotLight3D
 check(not side.visible and not side.shadow_enabled and side.light_cull_mask==Rig.LIGHT_LAYER,
  "real isolated raking lamp, default off")
 var rot:=s.rig.get_node("SamplePivot") as Node3D
 check(rot.position==Rig.SAMPLE_AT,"physical sample base aligns with turntable")
 s.eye=Camera3D.new();s.add_child(s.eye);s.eye.make_current()
 for size:Vector2i in SIZES:
  v.size=size
  for close:bool in [false,true]:
   s._eye_close=close
   s._frame()
   await process_frame
   var min_x:=INF
   var max_x:=-INF
   var max_y:=-INF
   for action:String in Rig.ACTIONS:
    var p:=s.aim_point(action)
    var xy:=s.eye.unproject_position(p)
    var control:Node3D=s.rig.get_meta("controls")[action]
    min_x=minf(min_x,xy.x);max_x=maxf(max_x,xy.x);max_y=maxf(max_y,xy.y)
    check(is_instance_valid(control.get_node_or_null("Cap")),action+" actual tangible control cap")
    check(not s.eye.is_position_behind(p) and xy.x>32 and xy.x<float(size.x)-32 and
     xy.y>36 and xy.y<float(size.y)-80,action+" in unobscured viewport "+str(size)+" close "+str(close))
    check(s.hit_action(xy)==action,action+" first physical control ray, no overlap "+str(size)+" close "+str(close))
   print("J6_INTAKE_LAYOUT size=%s close=%s button_x=%0.1f..%0.1f bottom=%0.1f" % [size,close,min_x,max_x,max_y])
 var first:={"id":"j1-7","seed":781117,"price":8,"lot":"dew"}
 var same:=first.duplicate()
 check(Intake.same_item(first,same),"quote binds exact sample and price")
 for edit:String in ["id","seed","price","lot"]:
  var bad:=first.duplicate()
  bad[edit]=2 if first[edit] is int else "different"
  check(not Intake.same_item(first,bad),"quote cannot silently bind changed "+edit)
 check(not Intake.same_item({},{}),"unowned teaching sample is not a quote")
 check(Intake.CONFIRM_SECONDS>=.40,"hold confirmation requires deliberate duration")
 var shapes:Array[Vector3]=[]
 for i in Intake.LOTS.size():
  var body:=Rough.profile(int(Intake.REFERENCE_SEEDS[i]),Intake.LOTS[i])
  var bounds:AABB=body.aabb
  for size:Vector3 in shapes:
   check(bounds.size.distance_to(size)>.025,"browsable shapes differ by more than color")
  shapes.append(bounds.size)
  var instantiated:=Rough.mesh(body)
  check(instantiated.get_aabb().is_equal_approx(bounds),"exact procedural shape unchanged for presentation")
 print("J6_INTAKE_RIG PID=%d passed=%d failed=%d" % [OS.get_process_id(),pass_count,fail_count])
 quit(0 if fail_count==0 else 1)
