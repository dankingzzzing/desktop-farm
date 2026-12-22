extends SceneTree
## Dedicated Godot optical instrument. NOT an in-game marketing screenshot:
## background-only alternation behind two real V4 cuts of the same source.
const Cut=preload("res://scripts/lapidary_free_cut.gd")
const Art=preload("res://scripts/lapidary_free_piece_art.gd")
const Stock=preload("res://scripts/lapidary_portfolio.gd")
var scene:=Node3D.new()
var cam:=Camera3D.new()
var card:=StandardMaterial3D.new()
var dir:=""
func _initialize()->void:call_deferred("run")
func mesh_node(name_:String,mesh:Mesh,p:Vector3)->MeshInstance3D:
 var m:=MeshInstance3D.new();m.name=name_;m.mesh=mesh;m.position=p;scene.add_child(m);return m
func settle()->void:
 for i in 12:await process_frame
 await RenderingServer.frame_post_draw
func grab(marker:String)->Image:
 await settle()
 var im:=root.get_texture().get_image()
 im.save_webp(dir.path_join(marker+".webp"),true)
 return im
func slice(raw:Dictionary,mm:float)->Dictionary:
 var first:=Cut.split(raw,Vector3.BACK,0.)
 if first.is_empty():return {}
 var second:=Cut.split(first.positive,Vector3.BACK,(mm+1.)/1000.);return second.negative if not second.is_empty() else {}
func delta(a:Image,b:Image,pos:Vector3)->float:
 var xy:=Vector2i(cam.unproject_position(pos)*Vector2(a.get_size())/root.get_visible_rect().size);var total:=0.;var n:=0
 for x in range(-14,15):
  for y in range(-10,11):
   var u:=a.get_pixel(xy.x+x,xy.y+y);var v:=b.get_pixel(xy.x+x,xy.y+y)
   total+=(absf(u.r-v.r)+absf(u.g-v.g)+absf(u.b-v.b))/3.;n+=1
 return total/n*255.
func run()->void:
 dir=OS.get_environment("FARM_QA_IMAGE_DIR")
 if DisplayServer.get_name()=="headless" or not dir.is_absolute_path() or not Array(OS.get_cmdline_user_args()).has("--test"):quit(2);return
 root.mode=Window.MODE_WINDOWED;root.size=Vector2i(900,520)
 root.add_child(scene);scene.add_child(cam);cam.position=Vector3(0,0,-.85);cam.look_at(Vector3.ZERO);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=.53;cam.make_current()
 var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color(.2,.2,.2);env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color.WHITE;env.ambient_light_energy=.6
 var world:=WorldEnvironment.new();world.environment=env;scene.add_child(world)
 var sun:=DirectionalLight3D.new();sun.light_energy=.9;scene.add_child(sun);sun.look_at(Vector3(.4,-.3,1));sun.shadow_enabled=false
 var bg:=BoxMesh.new();bg.size=Vector3(2,1.2,.012);var panel:=mesh_node("MeasuredBackdrop",bg,Vector3(0,0,.16));card.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;card.albedo_color=Color(.04,.04,.04);panel.material_override=card
 var seed_:int=Stock.seed_for(1,"dew");var raw:=Cut.root(seed_,"dew",4)
 var thin:=slice(raw,8.);var thick:=slice(raw,47.)
 if thin.is_empty() or thick.is_empty():quit(3);return
 var two:Array[MeshInstance3D]=[]
 for k in 2:
  var piece:=thin if k==0 else thick
  var mesh:=Art.mesh(piece,seed_,"dew",{"normal":Vector3.FORWARD,"offset_m":-.0005,"stage":3})
  if mesh.get_surface_count()!=3:quit(4);return
  two.append(mesh_node("Thin8mm" if k==0 else "Thick47mm",mesh,Vector3(-.21 if k==0 else .21,0,0)))
 var dark:=await grab("j9-optics-dark")
 card.albedo_color=Color(.94,.94,.94)
 var white:=await grab("j9-optics-white")
 var thin_delta:=delta(dark,white,two[0].position);var thick_delta:=delta(dark,white,two[1].position)
 print("J9_TRANSMISSION 8mm=",thin_delta," 47mm=",thick_delta," central mean absolute display RGB difference /255; actual slices share the same first sawn plane")
 var passed:=thin_delta>2. and thin_delta>thick_delta+1.5
 quit(0 if passed else 5)
