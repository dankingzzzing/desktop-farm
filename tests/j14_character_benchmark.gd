extends SceneTree
# CPU-only pose cost for one real character. Not a GPU frame-rate claim.
const Avatar=preload("res://scripts/field_avatar.gd")
const Ground=preload("res://tests/farmer_motion.gd").Ground
func _initialize()->void:call_deferred("run")
func run()->void:
 var actor_script:GDScript=Avatar
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--prior="):
   var filename:=String(arg).trim_prefix("--prior=")
   if not filename.is_absolute_path() or not FileAccess.file_exists(filename):
    quit(2);return
   actor_script=GDScript.new();actor_script.source_code=FileAccess.get_file_as_string(filename)
   if actor_script.reload()!=OK:quit(3);return
 var a:Node3D=actor_script.new();var f:=Ground.new();root.add_child(f);f.add_child(a);a.build()
 var samples:Array[int]=[]
 var finite:=true
 for i in 1800:
  var direction:=Vector3(sin(i*.023),0.,cos(i*.023));var motion:=direction*.04
  f.position+=motion
  var start:=Time.get_ticks_usec()
  a.animate(1./60.,motion,false,"",0.,f)
  if i>=300:samples.append(Time.get_ticks_usec()-start)
  finite=finite and a.trunk.transform.is_finite() and a.head.transform.is_finite()
 samples.sort()
 print("J14_CHAR_CPU samples=",samples.size()," p50_us=",samples[samples.size()/2]," p95_us=",samples[floori(samples.size()*.95)]," p99_us=",samples[floori(samples.size()*.99)]," finite=",finite)
 f.free();quit(int(not finite))
