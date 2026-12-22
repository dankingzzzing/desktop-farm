extends SceneTree

# Unit-level edge cases; the integrated fishing test covers real gameplay.
# In the full game always pass -- --test --save-dir=<empty, temporary folder>.
var ok:=0
var total:=0

func _initialize() -> void:
 call_deferred("run")

func check(value: bool,label: String) -> void:
 total+=1
 if value:ok+=1
 else:push_error("CONTACT UNIT: "+label)

func make_surface() -> ShaderMaterial:
 var shader:=Shader.new()
 shader.code='shader_type spatial;\n#include "res://shaders/fishing_contact.gdshaderinc"\nvoid fragment(){vec2 s=fishing_contact_slope(vec2(0.),0.01);NORMAL=normalize(vec3(-s.x,1.,-s.y));}'
 var surface:=ShaderMaterial.new()
 surface.shader=shader
 return surface

func run() -> void:
 var args:=OS.get_cmdline_user_args()
 if "--test" not in args or not Array(args).any(func(a):return a.begins_with("--save-dir=")):
  push_error("Pass --test --save-dir=<temporary folder>.")
  quit(2);return
 var farm:=root.get_node_or_null("Farm")
 if farm!=null and (not farm.test_mode or not DirAccess.get_files_at(farm.save_dir).is_empty()):
  push_error("Use an isolated empty save directory.")
  quit(2);return
 var first:=make_surface()
 var second:=make_surface()
 var wake:=preload("res://scripts/fishing_cast_wake.gd").new()
 root.add_child(wake);wake.setup()
 var at:=Vector3(1.,.1,-2.)
 check(not wake.visible and not (wake as Node is GeometryInstance3D),"no decal or overlay")
 wake.touch(at,1.,Vector2.ZERO)
 check(not wake.visible,"unbound event discarded")
 wake.bind_surface(first)
 wake.touch(at,.01,Vector2.ZERO)
 check(not wake.visible,"dry/narrow reach discarded")
 wake.touch(at,1.,Vector2.ZERO,Vector2(2.,0.),.4)
 var actual: Vector4=first.get_shader_parameter(&"fishing_contact")
 check(wake.visible and wake.global_position==at,"landed exactly at source")
 check(actual.is_equal_approx(Vector4(at.x,at.z,0.,wake.MAX_RADIUS)),"world centre and wet radius")
 check(is_equal_approx(first.get_shader_parameter(&"fishing_strength"),.4),"independent action strength")
 check(Vector2(first.get_shader_parameter(&"fishing_drift")).is_equal_approx(Vector2(.15,0.)),"bounded channel drift")
 wake.step(0.);wake.step(-1.);wake.step(INF)
 check(wake.age==0.,"reject invalid or absent step")
 wake.step(.25)
 wake.bind_surface(first)
 actual=first.get_shader_parameter(&"fishing_contact")
 check(is_equal_approx(actual.z,.25/wake.LIFETIME),"same body does not reset the clock")
 wake.bind_surface(second)
 check(not wake.visible and first.get_shader_parameter(&"fishing_contact")==Vector4.ZERO and first.get_shader_parameter(&"fishing_drift")==Vector2.ZERO and first.get_shader_parameter(&"fishing_strength")==0.,"switching clears every slot on previous body")
 wake.touch(at,.28,Vector2.ZERO,Vector2.ZERO)
 check(wake.surface_radius>0. and wake.surface_radius<.28 and is_equal_approx(second.get_shader_parameter(&"fishing_strength"),1.),"new body receives full cast with its own safe radius")
 wake.step(wake.LIFETIME)
 check(not wake.visible and second.get_shader_parameter(&"fishing_contact")==Vector4.ZERO,"settled exactly back to base")
 wake.touch(at,.28,Vector2.ZERO)
 wake.touch(at,.28,Vector2.ZERO,Vector2.ZERO,0.)
 check(not wake.visible and second.get_shader_parameter(&"fishing_contact")==Vector4.ZERO,"cancelled weak event leaves no residual slot")
 wake.touch(at,1.,Vector2.ZERO,Vector2(NAN,0.),2.)
 check(second.get_shader_parameter(&"fishing_drift")==Vector2.ZERO and is_equal_approx(second.get_shader_parameter(&"fishing_strength"),1.),"finite bounded inputs")
 wake.free()
 check(second.get_shader_parameter(&"fishing_contact")==Vector4.ZERO,"scene removal clears material")
 print("K24_CONTACT_UNIT ",ok,"/",total," PID ",OS.get_process_id())
 quit(int(ok!=total))