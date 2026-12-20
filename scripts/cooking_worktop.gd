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
 # The game maps pointer coordinates to TABLE_Y. Only replace the substrate;
 # the cloth, board, pot, seasoning and food all keep their original anchors.
 var tier: int=Farm.construction.level("kitchen")
 preload("res://scripts/cooking_worktop_rail.gd").fit(world,tier,decorate_counter)
 if tier>=2:
  _masonry_counter(tier)
 else:
  for i in 10:
   var line: float=-5.35+float(i)*1.20
   var tone:=Color("87624e").lerp(Color("b08664"),.55+.39*sin(i*1.8))
   box(world,Vector3(line,.04,0),Vector3(1.193,.24,11.44),tone)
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

# A staggered fired-clay field gives way to a broad, quieter slate slab. The
# narrow brass joints echo the pass; no additional controls in the play area.
func _masonry_counter(tier: int) -> void:
 var c:=preload("res://scripts/mesh_craft.gd").new()
 var banquet:=tier>=3
 var joint:=Color("b99c66") if banquet else Color("dfbc97")
 c.box(Vector3(0,.024,0),Vector3(12.,.256,11.44),"Joint",joint)
 if banquet:
  c.box(Vector3(0,.142,0),Vector3(5.44,.036,11.44),"Inset",Color("587970"))
  for sign_x in [-1.,1.]:
   c.box(Vector3(2.794*sign_x,.142,0),Vector3(.092,.036,11.44),"Band",Color("365a55"))
   for i in 6:
    var at:=Vector3(4.431*sign_x,.142,(i-2.5)*1.904)
    var tint:=Color("456761").lightened(.035*float(i%2))
    c.box(at,Vector3(3.146,.036,1.89),tint.to_html(),tint)
 else:
  for row in 12:
   for col in 8:
    var x: float=(col-3.5)*1.58+(.395 if row%2 else -.395)
    var tint:=Color("ab6246").lerp(Color("ce9169"),.48+.39*sin(row*3.8+col*2.2))
    c.box(Vector3(x,.142,(row-5.5)*.954),Vector3(1.56,.036,.934),tint.to_html(),tint)
 preload("res://scripts/homestead_trim.gd")._mount(world,c,"BanquetSlate" if banquet else "TerracottaTiles")

# A single coloured mesh per board or wheel-thrown dish. Rings run clockwise
# from the underside to the lip and then back towards the centre.
func _band(surface: SurfaceTool,lower: PackedVector3Array,upper: PackedVector3Array,tone: Color) -> void:
 surface.set_color(tone.srgb_to_linear())
 for i in lower.size():
  var next:=(i+1)%lower.size()
  if lower[i]!=lower[next]:
   surface.add_vertex(lower[i])
   surface.add_vertex(lower[next])
   surface.add_vertex(upper[next])
  if upper[i]!=upper[next]:
   surface.add_vertex(lower[i])
   surface.add_vertex(upper[next])
   surface.add_vertex(upper[i])

func _finish_craft(parent: Node3D,surface: SurfaceTool,roughness: float) -> void:
 surface.generate_normals()
 surface.index()
 var piece:=_mesh(parent,surface.commit(),Vector3.ZERO,Color.WHITE,roughness)
 var paint:=piece.material_override.duplicate() as StandardMaterial3D
 paint.vertex_color_use_as_albedo=true
 piece.material_override=paint

func _board_ring(half: Vector2,inset: float,height: float) -> PackedVector3Array:
 var outline:=PackedVector3Array()
 var radius:=.19-inset
 for sign_pair: Vector2 in [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
  var pivot:=(half-Vector2.ONE*.19)*sign_pair
  var angle:=sign_pair.angle()-PI*.25
  for i in 4:
   var corner:=pivot+Vector2.from_angle(angle+i*PI/6.)*radius
   outline.append(Vector3(corner.x,height,corner.y))
 return outline

func board(at: Vector3,dimensions: Vector2) -> Node3D:
 var block:=holder(at)
 var wood:=SurfaceTool.new()
 wood.begin(Mesh.PRIMITIVE_TRIANGLES)
 var profile:=[Vector2(.048,-.095),Vector2(0,-.054),Vector2(0,.029),
  Vector2(.042,.0825),Vector2(.125,.0825),Vector2(.147,.072)]
 var tones:=[Color("704332"),Color("996041"),Color("c17e4d"),
  Color("e6ad70"),Color("d89958"),Color("a46d43"),Color("d99e63")]
 var ring:=PackedVector3Array()
 ring.resize(16)
 ring.fill(Vector3.DOWN*.095)
 for i in profile.size():
  var next:=_board_ring(dimensions*.5,profile[i].x,profile[i].y)
  _band(wood,ring,next,tones[i])
  ring=next
 var center:=PackedVector3Array()
 center.resize(ring.size())
 center.fill(Vector3.UP*.072)
 wood.set_smooth_group(1) # Keep the flat work surface separate from its rolled edge.
 _band(wood,ring,center,tones.back())
 # Keep the grain within the routed lip, even on the narrow seasoning shelf.
 for i in 12:
  var width:=dimensions.x*(.074+.14*absf(sin(i*2.64)))
  var x:=cos(i*2.2)*(dimensions.x*.5-width-.21)
  var z:=(i/11.-.5)*(dimensions.y-.48)
  var a:=Vector3(x-width,.074,z-.009)
  var b:=Vector3(x+width,.074,z+.009)
  var middle:=Vector3(x+.09,.074,z)
  wood.set_color(Color("c58a51" if i%3 else "e7af73").srgb_to_linear())
  for vertex in [a,middle+Vector3.FORWARD*.009,b,a,b,middle+Vector3.BACK*.009]:
   wood.add_vertex(vertex)
 _finish_craft(block,wood,.68)
 return block

func vessel(at: Vector3,radius: float,rim_color: Color=JADE,deep: bool=false,liner: Color=CREAM) -> Node3D:
 var dish:=holder(at)
 var height:=.30 if deep else .15
 var profile:=[Vector2(0,.022),Vector2(.46,.023),Vector2(.62,.065),Vector2(.86,height*.64),
  Vector2(1.,height),Vector2(.991,height+.021),Vector2(.967,height+.028),Vector2(.94,height+.027),
  Vector2(.83,height*.92),Vector2(.64,.062),Vector2(0,.061)]
 var tones:=[rim_color.darkened(.18),rim_color.darkened(.09),rim_color.lightened(.11),rim_color,
  rim_color.darkened(.11),rim_color.lightened(.16),rim_color.lerp(liner,.76),
  rim_color,liner.lerp(rim_color,.10),liner]
 var clay:=SurfaceTool.new()
 clay.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ring:=PackedVector3Array()
 for i in profile.size():
  var next:=PackedVector3Array()
  var r: float=radius*profile[i].x
  for j in 48:
   var angle:=TAU*j/48.
   next.append(Vector3(r*cos(angle),profile[i].y,r*sin(angle)))
  if i>0:_band(clay,ring,next,tones[i-1])
  ring=next
 _finish_craft(dish,clay,.32)
 return dish

# A folded sprig with a pale midrib. Each leaf is a single coloured mesh.
func herb(parent: Node3D,at: Vector3,angle: float,scale_value: float=1.) -> void:
 var leaf:=holder(at,parent)
 leaf.rotation.y=angle
 leaf.scale=Vector3.ONE*scale_value
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var last:=PackedVector3Array()
 for step in 9:
  var t:=step/8.
  var arch:=maxf(0.,sin(t*PI))
  var width:=.104*pow(arch,.77)*(1.12-.28*t)
  var spine:=Vector3(.52*t-.26,.054*arch+.023*t-.032,-.02*arch)
  var row:=PackedVector3Array()
  for v: float in [-1.,-.076,.076,1.]:
   row.append(spine+Vector3(0.,-.32*absf(v)*width,v*width))
  if step>0:
   for k in 3:
    var color: Color=[LEAF,Color("c8d37b"),Color("78a33f")][k]
    surface.set_color(color.lerp(Color("a1b958"),t*.24).srgb_to_linear())
    if step>1:
     for point in [last[k],row[k+1],last[k+1]]:surface.add_vertex(point)
    if step<8:
     for point in [last[k],row[k],row[k+1]]:surface.add_vertex(point)
  last=row
 _finish_craft(leaf,surface,.53)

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
 # The stove updates albedo and roughness on this material as it heats.
 # Keep that colour independent of the skin's permanent vein pattern.
 var skin:=_mesh(piece,_cut_skin(ingredient,first,last,count,flat),Vector3.ZERO,tint[0],.39)
 skin.name="ContinuousSkin"
 var pigment:=skin.material_override.duplicate() as StandardMaterial3D
 pigment.vertex_color_use_as_albedo=true
 skin.material_override=pigment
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
   for seed_index in 6:
    var angle:=float(seed_index)*TAU/6.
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
    var fold:=cos(uv.y*7.)
    var radius: float=_slice_radius(ingredient,phase)*(1.-grooves*fold)
    var shade:=.93-.065*fold
    if ingredient in ["pumpkin","moonpumpkin"]:shade=.83-.17*fold
    elif ingredient=="carrot":shade=.89+.11*sin(phase*46.+cos(uv.y*3.))
    elif ingredient in ["strawberry","starberry"]:shade=.86+.14*cos(uv.y*10.+phase*46.)
    skin.set_color(Color(shade,shade,shade))
    skin.add_vertex(Vector3((uv.x-.5)*length,radius*cos(uv.y)*flat,radius*sin(uv.y)))
 skin.generate_normals()
 skin.index()
 return skin.commit()

# Single-surface pastry and preserves. Ring coordinates are shared with
# serving pieces so the contact sampler sees the same silhouette as the player.
func food_ring(at: Vector3,radii: Vector2,count: int=24,wave: float=0.,lobes: int=5,yaw: float=0.) -> PackedVector3Array:
 var ring:=PackedVector3Array()
 for i in count:
  var a:=TAU*i/count
  var p:=(Vector2.from_angle(a)*radii*(1.+wave*cos(lobes*a))).rotated(yaw)
  ring.append(at+Vector3(p.x,0.,p.y))
 return ring

func food_dot(surface: SurfaceTool,at: Vector3,radii: Vector2,tint: Color,yaw: float=0.,height: float=.005) -> void:
 var rim:=food_ring(at,radii,8,0.,0,yaw)
 var top:=food_ring(at+Vector3.UP*height,radii*.72,8,0.,0,yaw)
 _band(surface,rim,top,tint.darkened(.10))
 _band(surface,top,food_ring(at+Vector3.UP*height,Vector2.ZERO,8),tint)

func _finish_food(parent: Node3D,food: String,index: int) -> void:
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var wet:=food in ["berry_puree","honey","milk","milk_tea_tree"]
 var jam:=food=="berry_puree"
 var cake:=food in ["corn_cake","pancake"]
 var corn:=food=="corn"
 var size:=Vector2(.29,.20)
 var profile: Array[Vector2]=[Vector2(0,.018),Vector2(.86,.018),Vector2(1.,.052),Vector2(.99,.134),Vector2(.84,.183),Vector2(.66,.202),Vector2(0,.202)]
 var tones: Array[Color]=[Color("a75e35"),Color("bf7136"),Color("efa858"),Color("bd6c34"),Color("da8746"),Color("e5a255")]
 var ripple:=.018
 if wet:
  var syrup:=Color("b52b4c") if jam else (Color("ea9824") if food=="honey" else Color("fff0ce"))
  size=Vector2(.248,.213)
  profile=[Vector2(0,0),Vector2(.87,0),Vector2(1.,.03),Vector2(.87,.073),Vector2(.53,.104),Vector2(0,.104)]
  tones=[syrup.darkened(.23),syrup.darkened(.13),syrup,syrup.lightened(.09),syrup.lightened(.17)]
  ripple=.054
 elif cake or corn:
  size=Vector2(.30,.26) if cake else Vector2(.22,.176)
  profile=[Vector2(0,0),Vector2(.86,0),Vector2(.98,.024),Vector2(1.,.062),Vector2(.96,.098),Vector2(.90,.119),Vector2(.76,.128),Vector2(0,.128)]
  tones=[Color("a55727"),Color("be6b2e"),Color("efae49"),Color("ffcf73"),Color("c57435"),Color("e59b41"),Color("ffcb68")]
  ripple=.033 if cake else .065
 var ring:=PackedVector3Array()
 for k in profile.size():
  var pos:=profile[k]
  var next:=food_ring(Vector3.UP*pos.y,size*pos.x,24,ripple,5 if wet else (8 if corn else 5),index*.58)
  if k>0:_band(surface,ring,next,tones[k-1])
  ring=next
 surface.set_smooth_group(1)
 if wet:
  if jam:
   for i in 7:
    var at:=Vector3(.115*cos(i*2.4),.093,.084*sin(i*2.4))
    food_dot(surface,at,Vector2(.046,.041),Color("9f2147") if i%2 else Color("dd4563"),i,.026)
    food_dot(surface,at+Vector3(.006,.026,.004),Vector2(.009,.014),Color("ffcb87"),i,.003)
  food_dot(surface,Vector3(-.034,.104,-.032),Vector2(.059,.018),Color("ffbdac") if jam else Color("fffad1"),-.43)
 elif corn or cake:
  for i in 9:
   var a:=i*2.4+index
   var p:=Vector2.from_angle(a)*size*.23*sqrt(float(i))
   var tint:=Color("ffd95f") if i%2 else Color("ee9c2e")
   if food=="pancake":tint=Color("c27636")
   food_dot(surface,Vector3(p.x,.128,p.y),Vector2(.038,.027),tint,a,.021 if food!="pancake" else .003)
 else:
  for i in 3:
   # Three slanted baked-in scoring marks, inset pale crumb.
   var at:=Vector3(.11*(i-1),.202,0).rotated(Vector3.UP,-index*.58)
   var yaw:=index*.58-1.16
   food_dot(surface,at,Vector2(.092,.025),Color("ad612c"),yaw)
   food_dot(surface,at+Vector3.UP*.005,Vector2(.077,.014),Color("ffe198"),yaw)
 _finish_craft(parent,surface,.27 if wet else .60)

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
  for i in 3:
   var angle:=i*TAU/3.+index*.47
   herb(node,Vector3(cos(angle)*.138,.075+i*.008,-sin(angle)*.138),angle,.84+i*.061)
 elif item in ["honey","milk","milk_tea_tree","berry_puree","corn_cake","pancake","wheat","bread_tree","corn","flour"]:
  _finish_food(node,item,index)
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
