extends SubViewportContainer

const BOARD_Y := .31
const TABLE_Y := .16
const CREAM := Color("f2e6ca")
const JADE := Color("618b77")
const TOMATO := Color("d95240")
const AMBER := Color("f5ab50")
const BAKED := Color("c98648")
const LEAF := Color("68903e")
const SLICE_WIDTH := .347
const KNIFE := preload("res://assets/workbench/knife.glb")
const CUT_ART := {
 "tomato":[Color("cf493d"),Color("f6845c"),Color("ffd98c")],
 "carrot":[Color("e77735"),Color("f9a84d"),Color("f3c778")],
 "pumpkin":[Color("d4863e"),Color("f3b65d"),Color("ffe2a7")],
 "moonpumpkin":[Color("8272b3"),Color("d8bce7"),Color("fff0c6")],
 "cabbage":[Color("72964e"),Color("b9cf86"),Color("d8e7af")],
 "strawberry":[Color("c94762"),Color("f48691"),Color("ffe295")],
 "starberry":[Color("8b67b7"),Color("c093d7"),Color("fff0ba")],
 "fish":[Color("568783"),Color("eaa179"),Color("ffdbb5")],
 "beef":[Color("a24f42"),Color("bd7260"),Color("f0b6a2")],
 "pork":[Color("b76563"),Color("d78d81"),Color("f2c09f")],
 "chicken_meat":[Color("bc8062"),Color("edbc8c"),Color("ffddbb")],
 "duck_meat":[Color("9b5d4f"),Color("d89179"),Color("f0b599")],
 "rabbit_meat":[Color("b87764"),Color("dc9e83"),Color("f2bf9a")],
 "truffle":[Color("575144"),Color("8f7466"),Color("c3a98a")],
}

var viewport: SubViewport
var world: Node3D
var camera: Camera3D
var draw_counter := true
var decorate_counter := true
var _materials: Dictionary={}
var _sphere:=SphereMesh.new()

func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 show_behind_parent=true
 stretch=true
 viewport=SubViewport.new()
 viewport.name="Cooking3D"
 viewport.size=Vector2i(760,384)
 viewport.own_world_3d=true
 viewport.gui_disable_input=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
 add_child(viewport)
 world=Node3D.new()
 viewport.add_child(world)
 camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=4.75
 world.add_child(camera)
 camera.look_at_from_position(Vector3(0,4.67,6.07),Vector3(0,.24,.12))
 camera.make_current()
 var environment:=Environment.new()
 environment.background_mode=Environment.BG_COLOR
 environment.background_color=Color("544a3e")
 environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color=Color("d7e1cd")
 environment.ambient_light_energy=.57
 var lightbox:=WorldEnvironment.new()
 lightbox.environment=environment
 world.add_child(lightbox)
 var sunlight:=DirectionalLight3D.new()
 sunlight.rotation_degrees=Vector3(-54,-34,-18)
 sunlight.light_color=Color("fff0d9")
 sunlight.light_energy=.98
 sunlight.shadow_enabled=true
 sunlight.directional_shadow_max_distance=19.
 world.add_child(sunlight)
 _sphere.radius=1.
 _sphere.height=2.
 _sphere.radial_segments=16
 _sphere.rings=8
 if draw_counter:_counter()

func screen(at: Vector3) -> Vector2:
 return camera.unproject_position(at)*size/Vector2(viewport.size)

func surface(at: Vector2,height: float) -> Vector3:
 var point:=at*Vector2(viewport.size)/size.max(Vector2.ONE)
 var origin:=camera.project_ray_origin(point)
 var ray:=camera.project_ray_normal(point)
 return origin+ray*((height-origin.y)/ray.y)

func holder(at: Vector3,parent: Node3D=null) -> Node3D:
 var node:=Node3D.new()
 (world if parent==null else parent).add_child(node)
 node.position=at
 return node

func asset(scene: PackedScene,parent: Node3D,at: Vector3,dimensions: Vector3,yaw: float=0.) -> Node3D:
 var model:=scene.instantiate() as Node3D
 parent.add_child(model)
 model.position=at
 model.scale=dimensions
 model.rotation.y=yaw
 return model

func _material(tint: Color,roughness: float,metal: float) -> StandardMaterial3D:
 var key: Array=[tint,roughness,metal]
 if _materials.has(key):return _materials[key]
 var paint:=StandardMaterial3D.new()
 paint.albedo_color=tint
 paint.roughness=roughness
 paint.metallic=metal
 paint.cull_mode=BaseMaterial3D.CULL_DISABLED
 _materials[key]=paint
 return paint

func _mesh(parent: Node3D,shape: Mesh,at: Vector3,tint: Color,rough: float=.63,metal: float=0.) -> MeshInstance3D:
 var mesh:=MeshInstance3D.new()
 mesh.mesh=shape
 mesh.position=at
 mesh.material_override=_material(tint,rough,metal)
 parent.add_child(mesh)
 return mesh

func box(parent: Node3D,at: Vector3,extent: Vector3,tint: Color,rough: float=.68,metal: float=0.) -> MeshInstance3D:
 var shape:=BoxMesh.new()
 shape.size=extent
 return _mesh(parent,shape,at,tint,rough,metal)

func orb(parent: Node3D,at: Vector3,scale_value: Vector3,tint: Color,rough: float=.48) -> MeshInstance3D:
 var shape:=_mesh(parent,_sphere,at,tint,rough)
 shape.scale=scale_value
 return shape

func cylinder(parent: Node3D,at: Vector3,top: float,base: float,height: float,tint: Color,rough: float=.48) -> MeshInstance3D:
 var shape:=CylinderMesh.new()
 shape.top_radius=top
 shape.bottom_radius=base
 shape.height=height
 shape.radial_segments=20
 shape.rings=0
 return _mesh(parent,shape,at,tint,rough)

func _counter() -> void:
 for i in 10:
  var line: float=-5.35+float(i)*1.20
  var tone:=Color("87624e").lerp(Color("b08664"),.55+.39*sin(i*1.8))
  box(world,Vector3(line,.04,0),Vector3(1.193,.24,7.6),tone)
  for j in 2:
   var at:=Vector3(line-.31+float(j)*.52,.161,-2.8+sin(i*.9+j*2.)*1.17)
   box(world,at,Vector3(.017,.002,1.38+cos(i*.9)*.92),tone.darkened(.10))
 for side in [-1,1]:
  var cloth:=Vector3(side*3.80,.164,-1.72)
  box(world,cloth,Vector3(1.91,.015,1.21),Color("98a685"))
  for stripe in 7:
   box(world,cloth+Vector3(-.8+stripe*.27,.009,0),Vector3(.078,.003,1.19),Color("c8d1a6"))
  for stripe in 4:
   box(world,cloth+Vector3(0,.010,-.48+stripe*.32),Vector3(1.88,.004,.049),Color("d2d1a9"))
 if decorate_counter:
  var little:=vessel(Vector3(-3.60,.175,-1.65),.47,JADE)
  for i in 4:
   herb(little,Vector3(cos(i*1.75)*.10,.07,sin(i*1.75)*.12),i*.9,.65)

func board(at: Vector3,dimensions: Vector2) -> Node3D:
 var block:=holder(at)
 box(block,Vector3(0,-.030,0),Vector3(dimensions.x,.13,dimensions.y),Color("785240"))
 box(block,Vector3(0,.032,0),Vector3(dimensions.x*.984,.08,dimensions.y*.98),Color("ce9a62"))
 var edge:=Color("ae754d")
 for i in 12:
  var grain_x: float=cos(i*2.2)*dimensions.x*.25
  var wave:=box(block,Vector3(grain_x,.074,-dimensions.y*.42+i*dimensions.y*.075),Vector3(dimensions.x*(.31+.25*absf(sin(i*2.64))),.004,.014),edge)
  wave.rotation.y=.021*sin(i*.8)
 for side in [-1,1]:
  box(block,Vector3(0,.078,side*dimensions.y*.430),Vector3(dimensions.x*.88,.009,.025),edge)
  box(block,Vector3(side*dimensions.x*.442,.078,0),Vector3(.025,.009,dimensions.y*.86),edge)
 return block

func vessel(at: Vector3,radius: float,rim_color: Color=JADE,deep: bool=false,liner: Color=CREAM) -> Node3D:
 var dish:=holder(at)
 var height:=.30 if deep else .15
 var profile:=[Vector2(0,.022),Vector2(.46,.023),Vector2(.62,.065),Vector2(.86,height*.64),Vector2(1.,height*.96),
  Vector2(1.,height+ .024),Vector2(.91,height+.028),Vector2(.83,height*.92),Vector2(.64,.062),Vector2(0,.061)]
 var clay:=SurfaceTool.new()
 clay.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 48:
  var from:=float(i)*TAU/48.
  var to:=float(i+1)*TAU/48.
  for ring in range(profile.size()-1):
   var a: Vector2=profile[ring]
   var b: Vector2=profile[ring+1]
   var tone:=rim_color if ring in [4,5,6] else (liner if ring>6 else rim_color.lightened(.20))
   for vertex in [Vector3(cos(from)*a.x,a.y,sin(from)*a.x),Vector3(cos(to)*b.x,b.y,sin(to)*b.x),Vector3(cos(to)*a.x,a.y,sin(to)*a.x),
    Vector3(cos(from)*a.x,a.y,sin(from)*a.x),Vector3(cos(from)*b.x,b.y,sin(from)*b.x),Vector3(cos(to)*b.x,b.y,sin(to)*b.x)]:
    clay.set_color(tone)
    clay.add_vertex(Vector3(vertex.x*radius,vertex.y,vertex.z*radius))
 clay.generate_normals()
 var pottery:=MeshInstance3D.new()
 pottery.mesh=clay.commit()
 var glaze:=StandardMaterial3D.new()
 glaze.vertex_color_use_as_albedo=true
 glaze.cull_mode=BaseMaterial3D.CULL_DISABLED
 glaze.roughness=.29
 pottery.material_override=glaze
 dish.add_child(pottery)
 return dish

func herb(parent: Node3D,at: Vector3,angle: float,scale_value: float=1.) -> void:
 var leaf:=orb(parent,at,Vector3(.26,.046,.097)*scale_value,LEAF,.56)
 leaf.rotation.y=angle
 var vein:=box(parent,at+Vector3.UP*.036*scale_value,Vector3(.24,.006,.014)*scale_value,Color("a5b568"))
 vein.rotation.y=angle

func blade_tool() -> Node3D:
 var knife:=holder(Vector3.ZERO)
 var blade:=asset(KNIFE,knife,Vector3(0,.245,.30),Vector3.ONE)
 blade.basis=Basis(Vector3.BACK,PI*.5)*Basis(Vector3.RIGHT,-PI*.5)*Basis.from_scale(Vector3(1.22,1.29,1.02))
 return knife

func cut_segment(ingredient: String,index: int,count: int) -> Node3D:
 return cut_section(ingredient,index,index+1,count)

# Build one continuous section. Only a plane inside the original ingredient
# exposes flesh, so intact skins and the uncut remainder share the same surface.
func cut_section(ingredient: String,first: int,last: int,count: int) -> Node3D:
 var tint: Array=CUT_ART.get(ingredient,[BAKED,AMBER,CREAM])
 var piece:=holder(Vector3.ZERO)
 var flat:=.77 if ingredient in ["meat","fish","pork","beef","rabbit_meat"] else .88
 var length:=float(last-first)*SLICE_WIDTH
 _mesh(piece,_cut_skin(ingredient,first,last,count,flat),Vector3.ZERO,tint[0],.39).name="ContinuousSkin"
 for side in [-1,1]:
  var edge:=first if side<0 else last
  var phase:=float(edge)/count
  var radius:=_slice_radius(ingredient,phase)
  var exposed:=edge>0 and edge<count
  var face_position:=float(side)*(length*.5-.003)
  var cut:=cylinder(piece,Vector3(face_position,0,0),radius*.97,radius*.97,.009,tint[1] if exposed else tint[0],.53)
  cut.name="FreshCut" if exposed else "SkinEnd"
  cut.rotation.z=PI*.5
  cut.scale.x=flat
  if exposed and radius>.20 and ingredient in ["tomato","pumpkin","moonpumpkin","strawberry","truffle"]:
   for seed in 6:
    var angle:=float(seed)*TAU/6.
    var center:=Vector3(face_position+side*.007,cos(angle)*radius*.50*flat,sin(angle)*radius*.50)
    orb(piece,center,Vector3(.006,.022,.034),tint[2],.60).rotation.x=angle
 if first==0 and ingredient in ["tomato","pumpkin","moonpumpkin","cabbage","carrot","strawberry","starberry"]:
  var stem_x:=-length*.5+.08
  var shoulder:=_slice_radius(ingredient,.09)*flat
  for i in 3:herb(piece,Vector3(stem_x+i*.066,shoulder,.069*(i-1)),i*2.1,.54)
 return piece

static func _slice_radius(ingredient: String,t: float) -> float:
 if ingredient=="carrot":return maxf(.035,.47*pow(1.-t,.69)*smoothstep(-.07,.11,t))
 var sphere:=pow(maxf(.001,1.-pow(t*2.-1.,2.)),.48)
 if ingredient in ["strawberry","starberry"]:sphere*=lerpf(1.11,.65,t)
 return maxf(.037,.48*sphere)

func _cut_skin(ingredient: String,first_index: int,end_index: int,count: int,flat: float) -> ArrayMesh:
 var skin:=SurfaceTool.new()
 skin.begin(Mesh.PRIMITIVE_TRIANGLES)
 var grooves:=.062 if ingredient in ["pumpkin","moonpumpkin"] else .018
 var length:=float(end_index-first_index)*SLICE_WIDTH
 var bands: int=(end_index-first_index)*6
 for band in bands:
  var lo:=float(band)/bands
  var high:=float(band+1)/bands
  for sector in 20:
   var first:=TAU*float(sector)/20.
   var last:=TAU*float(sector+1)/20.
   for uv in [Vector2(lo,first),Vector2(high,last),Vector2(high,first),Vector2(lo,first),Vector2(lo,last),Vector2(high,last)]:
    var phase:=lerpf(first_index,end_index,uv.x)/count
    var radius: float=_slice_radius(ingredient,phase)*(1.-grooves*cos(uv.y*7.))
    skin.add_vertex(Vector3((uv.x-.5)*length,radius*cos(uv.y)*flat,radius*sin(uv.y)))
 skin.generate_normals()
 skin.index()
 return skin.commit()

func garnish(item: String,index: int) -> Node3D:
 var node:=holder(Vector3.ZERO)
 if item in ["egg","duck_egg"]:
  for i in 7:
   var radius:=.13+.023*i
   var fold:=orb(node,Vector3(cos(i*1.9)*radius,.094+.021*cos(i*1.3),sin(i*1.9)*radius),Vector3(.174,.093,.137),Color("ffdf84").lerp(Color("e29a48"),.076*i))
   fold.rotation=Vector3(.15*cos(i),.52*i,.17*sin(i*1.4))
 elif item=="tomato":
  for i in 3:
   var wedge:=cut_segment(item,i+1,5)
   wedge.reparent(node,false)
   wedge.position=Vector3(.20*cos(i*2.1),.116,.18*sin(i*2.1))
   wedge.rotation=Vector3(.10*sin(i*2.3),.54*i,1.31+i*.20)
   wedge.scale=Vector3(.71,.61,.58)
 elif item=="leaf" or item=="cabbage":
  for i in 3:herb(node,Vector3(cos(i*1.9)*.105,.083,sin(i*1.9)*.11),i*1.68,.94)
 elif item in ["honey","milk","milk_tea_tree"]:
  orb(node,Vector3(0,.052,0),Vector3(.248,.064,.213),Color("e9aa49") if item=="honey" else Color("fff2d7"),.24)
  orb(node,Vector3(-.074,.103,-.03),Vector3(.058,.016,.034),Color("fff7ce"),.33)
 elif item=="berry_puree":
  for i in 3:
   var angle:=i*TAU/3.
   orb(node,Vector3(cos(angle)*.084,.085,sin(angle)*.078),Vector3(.166,.075,.161),Color("af4864").lightened(i*.05),.33)
  orb(node,Vector3(-.067,.148,.011),Vector3(.077,.016,.042),Color("e59b99"),.28)
 elif item=="corn_cake":
  var cake:=cylinder(node,Vector3(0,.061,0),.285,.30,.112,Color("bb7837"),.63)
  cake.scale.z=.86
  cylinder(node,Vector3(0,.122,0),.263,.27,.015,Color("edb85e"),.56).scale.z=.86
  for i in 4:orb(node,Vector3(-.15+.098*i,.131,.06*cos(i*1.8)),Vector3(.039,.019,.029),Color("f1d17b"))
 elif item in ["wheat","bread_tree","corn","flour"]:
  var slice:=cylinder(node,Vector3(0,.106,0),.27,.29,.17,BAKED,.61)
  slice.scale.z=.69
  cylinder(node,Vector3(0,.198,0),.22,.23,.019,AMBER,.60).scale.z=.69
  for i in 4:orb(node,Vector3(-.13+.082*i,.213,cos(i*1.8)*.047),Vector3(.036,.016,.027),CREAM)
 else:
  var piece:=cut_segment(item,index%4,4)
  piece.reparent(node,false)
  piece.rotation=Vector3(.02,index*.59,PI*.50)
  piece.position.y=.107
  piece.scale=Vector3.ONE*.69
 return node

func season_jar(at: Vector3,tint: Color) -> Node3D:
 var jar:=holder(at)
 cylinder(jar,Vector3(0,.236,0),.225,.253,.469,tint,.32)
 cylinder(jar,Vector3(0,.494,0),.14,.19,.12,tint.lightened(.20),.36)
 cylinder(jar,Vector3(0,.581,0),.157,.163,.053,Color("6c644d"),.48)
 cylinder(jar,Vector3(0,.57,0),.174,.172,.052,Color("8d754a"),.44)
 box(jar,Vector3(0,.233,.229),Vector3(.292,.149,.04),CREAM,.60)
 orb(jar,Vector3(0,.232,.255),Vector3(.06,.039,.008),tint.darkened(.20))
 for i in 3:
  orb(jar,Vector3(-.063+.063*i,.61,.005),Vector3(.017,.006,.017),Color("403e31"))
 return jar

func oil_bottle(at: Vector3) -> Node3D:
 var bottle:=holder(at)
 cylinder(bottle,Vector3.UP*.175,.197,.222,.35,Color("c78935"),.28)
 cylinder(bottle,Vector3.UP*.408,.070,.195,.12,Color("db9c46"),.29)
 cylinder(bottle,Vector3.UP*.516,.068,.070,.117,Color("8d9857"),.43)
 cylinder(bottle,Vector3.UP*.592,.074,.074,.052,Color("85704a"),.56)
 var label:=box(bottle,Vector3(0,.206,.197),Vector3(.235,.142,.016),Color("eee0ac"),.71)
 label.rotation.x=-.08
 return bottle
