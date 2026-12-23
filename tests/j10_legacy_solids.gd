extends SceneTree
## Independent cross-checkout probe; run this exact script in the frozen J9 and J10
## trees with separate --test --save-dir=... directories, and compare J10_LEGACY rows.
## Never embeds a new recipe's expectations into its own oracle.
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const Mode=preload("res://scripts/lapidary_light_saw.gd")
const Jade=preload("res://scripts/lapidary_jade_recipe.gd")
func _initialize()->void:
 call_deferred("verify")
func specimen(h:HashingContext,p:Dictionary)->void:
 h.update(var_to_bytes(float(p.volume)))
 h.update(p.vertices.to_byte_array());h.update(p.indices.to_byte_array());h.update(p.surfaces.to_byte_array())
func real_cut(p:Dictionary,preset:String)->Dictionary:
 var g:=Mode.configure(preset,p.vertices);var t:=deg_to_rad(g.x)
 return Cut.split(p,Vector3(cos(t),0,sin(t)),g.z)
func verify()->void:
 var farm:=root.get_node("Farm")
 if not farm.test_mode or not farm.save_dir.is_absolute_path() or not Array(OS.get_cmdline_user_args()).has("--save-dir="+farm.save_dir) or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Pass an absolute empty isolated --save-dir and --test");quit(2);return
 var n:=0
 for ver:int in [1,2,3,4]:
  for seed:int in [41,65522,2147483647]:
   var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256)
   var raw:=Cut.root(seed,"dew",ver)
   if raw.is_empty():quit(3);return
   specimen(h,raw)
   var pair:=real_cut(raw,"Recommend")
   if pair.is_empty():quit(4);return
   specimen(h,pair.positive);specimen(h,pair.negative)
   h.update(var_to_bytes(float(pair.loss_m3)))
   var another:=real_cut(pair.positive,"Across")
   if another.is_empty():quit(5);return
   specimen(h,another.positive);specimen(h,another.negative)
   h.update(var_to_bytes(float(another.loss_m3)))
   if ver>1:
    var shape:=Jade.profile(seed,"dew",ver)
    for y in range(-2,3):
     for z in range(-2,3):
      var sample:=Jade.sample(shape,Vector3(.007,y*.012,z*.012))
      for k in sample:
       h.update(var_to_bytes(k));h.update(var_to_bytes(sample[k]))
   print("J10_LEGACY ",ver," ",seed," ",h.finish().hex_encode());n+=1
 print("RESULT J10_LEGACY ",n,"/12 PID=",OS.get_process_id());quit(0)