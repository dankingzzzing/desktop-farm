extends SceneTree
const Optics = preload("res://scripts/lapidary_optics_v2.gd")
var failures := 0
var passed := 0

func _initialize() -> void:
 call_deferred("_run")

func check(yes:bool,why:String) -> void:
 if yes:
  passed+=1
 else:
  failures+=1
  printerr(why)

func _run() -> void:
 var transmission:Array[float] = []
 var colors:Array[Color] = []
 var stable_seed := 170509
 for k in 6:
  var m := Optics.material(stable_seed,k,.012,true)
  var d := Optics.material(stable_seed,k,.060,true)
  var a := Optics.base_transmission(k,.012,true)
  var b := Optics.base_transmission(k,.060,true)
  var key:String = Optics.MINERAL_NAMES[k]
  check(a[a.min_axis_index()]>=0. and a[a.max_axis_index()]<1.,key+" bounded light response")
  check(a==Vector3.ZERO and b==Vector3.ZERO if k==5 else a.x>b.x and a.y>b.y and a.z>b.z,
   key+" opaque matrix or true thickness attenuation")
  check(d.get_shader_parameter("thickness_m")>.059 and d!=m,key+" true thickness passed to shader")
  check(m.get_shader_parameter("mineral_kind")==k and m.get_shader_parameter("backlit"),key+" selected explicit material")
  check(Optics.base_transmission(k,.012,false)==Vector3.ZERO,key+" lamp is off")
  check(Optics.base_transmission(k,.012,true,true)==Vector3.ZERO,key+" rind obstructs transmission")
  check(m==Optics.material(stable_seed,k,.012,true),key+" material reuse")
  var f := Optics.material(stable_seed+65521,k,.012,true)
  check(f.get_shader_parameter("phase")!=m.get_shader_parameter("phase"),key+" full multi-residue seed")
  var middle:Color = m.get_shader_parameter("stone_mid")
  check(not colors.has(middle),key+" independent color reference")
  colors.append(middle)
  transmission.append(a.length())
  print("J2_RESPONSE %s thin=%0.5f thick=%0.5f" % [key,a.length(),b.length()])
 check(transmission[3]>transmission[0] and transmission[5]<transmission[0]*.07,"quartz casts less effective light loss than jade; turquoise stays opaque")
 var material := Optics.material(stable_seed,3,.012,true)
 var clear := Optics.quartz_window(stable_seed,.012,true)
 var fallback := Optics.quartz_window(stable_seed,.012,true,true)
 check(material.shader==fallback.shader and material==fallback,"opaque fallback only swaps material")
 check(clear.shader!=fallback.shader,"localized quartz uses explicit alpha shader")
 check(clear==Optics.quartz_window(stable_seed,.012,true),"clear prism material cached")
 check(clear.shader.code.contains("ALPHA =") and not material.shader.code.contains("ALPHA ="),"only the true clear quartz path blends")
 for m:ShaderMaterial in [clear,material]:
  check(not m.shader.code.contains("EMISSION =") and not m.shader.code.contains("hint_screen_texture"),
   "never emits or uses screen-copy refraction")
 print("J2_OPTICS pid=%d passed=%d failed=%d" % [OS.get_process_id(),passed,failures])
 quit(0 if failures==0 else 1)
