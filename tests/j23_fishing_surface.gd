extends SceneTree

# Bounded, independent clocks on the production fishing material. These checks
# complement first-person playthroughs; they do not certify visual quality.
const Wake=preload("res://scripts/fishing_cast_wake.gd")
var passed:=0
var total:=0

func _initialize() -> void:
 call_deferred("run")

func check(value: bool,label: String) -> void:
 total+=1
 if value:passed+=1
 else:push_error("J23_SURFACE: "+label)

func lake() -> ShaderMaterial:
 var mat:=ShaderMaterial.new()
 mat.shader=preload("res://shaders/lake_water.gdshader")
 return mat

func vec4_or_zero(mat: ShaderMaterial, name_: StringName) -> Vector4:
 var value: Variant=mat.get_shader_parameter(name_)
 return value if value is Vector4 else Vector4.ZERO

func empty(mat: ShaderMaterial) -> bool:
 for slot: StringName in [&"fishing_contact",&"fishing_tail",&"fish_trail",&"fish_wash",&"float_skim"]:
  if vec4_or_zero(mat,slot)!=Vector4.ZERO:return false
 return true

func run() -> void:
 var args:=OS.get_cmdline_user_args()
 var farm:=root.get_node_or_null("Farm")
 if "--test" not in args or not Array(args).any(func(a):return a.begins_with("--save-dir=")) or farm==null or not farm.test_mode or not DirAccess.get_files_at(farm.save_dir).is_empty():
  push_error("Use --test and a separate empty --save-dir for J23.")
  quit(2);return
 var mat:=lake()
 var other:=lake()
 var wake:=Wake.new()
 root.add_child(wake);wake.setup();wake.bind_surface(mat)
 var a:=Vector3(1.,.10,-2.)
 var b:=Vector3(1.17,.10,-2.10)
 wake.touch(a,1.,Vector2(3.,4.),Vector2(.8,0.),.73)
 check(wake.visible and wake.get_child_count()==0,"actual water-only reception with no overlay")
 check(Vector2(mat.get_shader_parameter(&"fishing_axis")).is_equal_approx(Vector2(.60,.80)),"oblique entry carries true incident direction")
 check(Vector2(mat.get_shader_parameter(&"fishing_drift")).is_equal_approx(Vector2(.15,0.)),"current remains limited by wet extent")
 wake.step(.25);wake.touch(b,.28,Vector2.LEFT,Vector2.ZERO,.50)
 var tail:=vec4_or_zero(mat,&"fishing_tail")
 var primary:=vec4_or_zero(mat,&"fishing_contact")
 check(tail.is_equal_approx(Vector4(a.x,a.z,.25/wake.LIFETIME,wake.MAX_RADIUS)),"previous contact stays at first strike, keeps age and radius")
 check(Vector4(mat.get_shader_parameter(&"fishing_tail_frame")).is_equal_approx(Vector4(.60,.80,.15,0.)) and is_equal_approx(mat.get_shader_parameter(&"fishing_tail_strength"),.73),"previous directional response remains independent")
 check(primary.is_equal_approx(Vector4(b.x,b.z,0.,.28*.68)),"second strike starts at its own wet position without teleporting the first")
 wake.touch(b,.28,Vector2.UP,Vector2.ZERO,.28)
 check(vec4_or_zero(mat,&"fishing_tail").is_equal_approx(tail),"same-instant contact updates cannot replace the older packet")
 wake.step(.83)
 check(vec4_or_zero(mat,&"fishing_tail")==Vector4.ZERO and vec4_or_zero(mat,&"fishing_contact").w>0.,"older packet settles independently of newer packet")
 wake.step(.24)
 check(empty(mat) and not wake.visible,"still water restored after decay")
 var p:=Vector2(2.4,-1.5)
 wake.trail(p,Vector2.RIGHT,.50,.81)
 check(vec4_or_zero(mat,&"fish_trail").is_equal_approx(Vector4(p.x,p.y,.50,.81)),"surface fish writes one bounded wake")
 wake.release_trail()
 check(vec4_or_zero(mat,&"fish_trail")==Vector4.ZERO and vec4_or_zero(mat,&"fish_wash").w>.80,"dive detaches the wake at actual last surface position")
 wake.step(.19)
 var residue:=vec4_or_zero(mat,&"fish_wash")
 check(Vector2(residue.x,residue.y)==p and residue.w>0. and residue.w<.81,"wake decays in place rather than following the submerged fish")
 wake.release_trail();wake.step(.20)
 check(empty(mat),"dive residue settles even when primary contact is inactive")
 wake.skim(p,Vector2.RIGHT*.50,.40,true)
 var bow:=vec4_or_zero(mat,&"float_skim")
 check(bow.is_equal_approx(Vector4(p.x,p.y,.09,1.)) and Vector2(mat.get_shader_parameter(&"skim_axis"))==Vector2.RIGHT,"moving stem has only a nine-centimetre local bow")
 wake.skim(p,Vector2.ZERO,.09,true)
 check(empty(mat),"motionless float never emits a metronomic circle")
 wake.skim(p,Vector2.RIGHT*.50,.09,false)
 check(empty(mat),"airborne/submerged tackle displaces no surface water")
 wake.skim(p,Vector2.RIGHT,.02,true)
 check(empty(mat),"dry or too-narrow shoreline rejects skimming")
 wake.touch(a,1.,Vector2.RIGHT);wake.step(.12);wake.touch(b,1.,Vector2.LEFT)
 wake.trail(p,Vector2.RIGHT,.50,.81);wake.release_trail();wake.trail(p,Vector2.RIGHT,.25,.51)
 wake.skim(p,Vector2.RIGHT,.08,true)
 wake.bind_surface(other)
 check(empty(mat) and empty(other),"switching water bodies clears primary, secondary, tracking, coasting and stem on old material")
 wake.touch(a,.50,Vector2(NAN,0.),Vector2(NAN,0.),.60)
 check(wake.visible and Vector2(other.get_shader_parameter(&"fishing_axis"))==Vector2.ZERO and Vector2(other.get_shader_parameter(&"fishing_drift"))==Vector2.ZERO,"invalid motion falls back to a vertical hit, never NaN shading")
 wake.free()
 check(empty(other),"all transient slots released on exit")
 print("J23_FISHING_SURFACE ",passed,"/",total," PID ",OS.get_process_id())
 quit(int(passed!=total))
