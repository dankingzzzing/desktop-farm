extends Node3D

const Land=preload("res://scripts/compact_land.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const FLOWER_TRAILS:=[Vector2(-5.8,11.60),Vector2(-3.15,11.75),Vector2(2.15,10.45),Vector2(4.8,10.85)]
var world: Node3D
var background_props: Array[Node3D]=[]
var blockers: Array[Vector3]=[]
var fireflies: MultiMeshInstance3D
var glow: ShaderMaterial
var fly_homes: Array[Vector3]=[]
# Keep the submitted positions and shader seeds, not the resting homes.
var fly_points:=PackedVector3Array()
var fly_seeds:=PackedFloat32Array()
var counts: Dictionary={}
var _rng:=RandomNumberGenerator.new()
var _details: Dictionary={}
var _leaf_material:=StandardMaterial3D.new()

func _prop(asset: String,p: Vector2,scale_value: float,yaw: float=0.0) -> Node3D:
 var prop: Node3D=world.model(asset,world.ground_position(p),scale_value,yaw)
 counts[asset]=int(counts.get(asset,0))+1
 if p.x< -16.5 or p.y< -13.2:background_props.append(prop)
 return prop

func setup(land: Node3D) -> void:
 world=land;name="WoodlandAndEntranceFlowers";_rng.seed=78264
 _leaf_material.vertex_color_use_as_albedo=true
 _leaf_material.roughness=.93
 _leaf_material.cull_mode=BaseMaterial3D.CULL_DISABLED
 # Keep woodland objects in families, with open glades between them.
 for row in [[Vector2(-17.5,-17.9),.8],[Vector2(-9.7,-17.9),1.05],[Vector2(-3.7,-19.0),.9],[Vector2(5.3,-17.8),.85],[Vector2(11.5,-16.9),.75]]:
  _dress(_prop("forest_log",row[0],row[1],_rng.randf()*TAU),"Timber")
  blockers.append(Vector3(row[0].x,row[0].y,.8*row[1]))
 for p in [Vector2(-12.7,-18.9),Vector2(-5.3,-19.1),Vector2(3.4,-20.1),Vector2(14.3,-18.1),Vector2(-20.9,-12.1)]:
  _dress(_prop("forest_stump",p,_rng.randf_range(.75,1.10),_rng.randf()*TAU),"Stump")
  blockers.append(Vector3(p.x,p.y,.45))
 for centre in [Vector2(-14,-18.2),Vector2(-11.4,-14.25),Vector2(-5.9,-19.8),Vector2(-.2,-14.25),Vector2(5.8,-19.2),Vector2(8.0,-14.35),Vector2(14.4,-16.6),Vector2(-19.4,-12.0),Vector2(-16.4,-8.8)]:
  for j in 4:
   var p: Vector2=centre+Vector2.from_angle(j*2.399)*_rng.randf_range(.5,1.5)
   if not Land.contains(p) or Stream.sample(p).x<.75:continue
   # The -16.0 and -12.2 lanes remain open for animals going to water.
   if absf(p.y+16.0)<.85 or absf(p.y+12.2)<1.15:continue
   # Keep the herd's broad turning approach clear. Low ground cover connects
   # the forest edge without putting a solid shrub into the drinking queue.
   var water_approach:=p.x> -17.7 and p.x<15.2 and p.y> -16.2 and p.y< -11.8
   if not water_approach:
    var shrub: Node3D=_prop(["forest_berry_blue","forest_berry_amber","forest_berry_black","forest_berry_bush"][posmod(j+floori(centre.x),4)],p,_rng.randf_range(.65,.97),_rng.randf()*TAU)
    blockers.append(Vector3(p.x,p.y,.43*shrub.scale.x))
   _prop("woodland_fern",p+Vector2(.45,.30),_rng.randf_range(.45,.65) if water_approach else _rng.randf_range(.8,1.3),_rng.randf()*TAU)
   var flowers:=_prop("woodland_flowers",p+Vector2(-.38,.40),_rng.randf_range(.45,.65) if water_approach else _rng.randf_range(.65,1.0),_rng.randf()*TAU)
   if j%2==0:_dress(flowers,"Daisy")
   _prop("leaf_litter",p+Vector2(.18,-.25),1.4,_rng.randf()*TAU)
   if j%2==0:_prop("forest_mushrooms",p+Vector2(.15,.45),_rng.randf_range(.75,1.1),_rng.randf()*TAU)
 # A few flowers and ferns on the stream's open banks; never obstruct the water.
 var rows: Array=Stream.data()["samples"]
 for i in range(8,rows.size()-18,15):
  var row: Dictionary=rows[i];var next: Dictionary=rows[i+1]
  var tangent:=Vector2(next["x"]-row["x"],next["z"]-row["z"]).normalized()
  var p: Vector2=Vector2(row["x"],row["z"])+Vector2(tangent.y,-tangent.x)*(row["width"]+.8)*(1.0 if i%2==0 else -1.0)
  if not Land.contains(p):continue
  _dress(_prop("woodland_fern",p,_rng.randf_range(.7,1.25),_rng.randf()*TAU),"Iris")
  _dress(_prop("woodland_flowers",p+tangent*.34,.85,_rng.randf()*TAU),"Daisy")
 _forest_groundcover();_entrance_flowers();_fireflies()
 # Trunks and logs are physical navigation exclusions for background animals.
 for node in world.get_children():
  if node is Node3D and String(node.get_meta("source_asset","")).begins_with("oak_"):
   blockers.append(Vector3(node.position.x,node.position.z,.43*maxf(node.scale.x,node.scale.z)))

func _forest_groundcover() -> void:
 # Small colonies follow roots, glade margins and banks, with gaps between
 # them. Low ground cover leaves the wildlife's routes free of new obstacles.
 var colonies := [Vector2(-20.2,-21.4),Vector2(-17.4,-23.0),Vector2(-14.5,-20.6),Vector2(-10.3,-23.8),Vector2(-7.4,-21.7),Vector2(-3.6,-24.1),Vector2(1.4,-23.7),Vector2(6.6,-22.2),Vector2(11.8,-22.6),Vector2(15.9,-20.1),Vector2(-20.8,-16.3),Vector2(-13.9,-17.5),Vector2(-9.8,-18.3),Vector2(-6.4,-16.6),Vector2(-1.5,-18.2),Vector2(3.2,-17.1),Vector2(7.5,-18.0),Vector2(13.9,-15.6),Vector2(-20.0,-9.7),Vector2(-17.1,-7.0),Vector2(-15.7,-12.8),Vector2(-11.0,-13.0),Vector2(-6.4,-12.6),Vector2(4.7,-13.1),Vector2(11.8,-12.7)]
 for i in colonies.size():
  var centre: Vector2 = colonies[i]
  for j in 4+i%4:
   var p := centre+Vector2(_rng.randfn(0,.56),_rng.randfn(0,.42))
   if not Land.contains(p) or Stream.sample(p).x<.55:continue
   var asset := "woodland_flowers" if j%3!=0 else ("woodland_fern" if i%2==0 else "forest_mushrooms")
   var plant := _prop(asset,p,_rng.randf_range(.38,.78),_rng.randf()*TAU)
   plant.position.y-=.006
  if i%3==0:_prop("leaf_litter",centre,1.05,_rng.randf()*TAU)

func _entrance_flowers() -> void:
 # Branching drifts through the existing grass, without raised discs, stone
 # enclosures or grass cutouts. Keep the route and enlarged paddock clear.
 for i in FLOWER_TRAILS.size():
  var centre: Vector2 = FLOWER_TRAILS[i]
  for j in 14:
   var t: float = (j/13.0-.5)*2.1
   var p := centre+Vector2(t+_rng.randf_range(-.16,.16),sin(t*2.5+i)*.19+_rng.randfn(0,.18))
   if not Land.contains(p) or absf(p.x+.5)<1.15:continue
   if Rect2(preload("res://scripts/ranch_layout.gd").PICKUP-Vector2(1.05,1.80),Vector2(2.10,3.60)).has_point(p):continue
   if p.x< -1.6 and p.y<11.20:continue
   if not Land.contains(p+Vector2(.28,.28)) or not Land.contains(p+Vector2(-.28,.28)):continue
   var flower := _prop("woodland_flowers",p,_rng.randf_range(.48,.96),_rng.randf()*TAU)
   flower.position.y-=.008
   if j%5==0:_prop("woodland_fern",p+Vector2(.18,.16),_rng.randf_range(.28,.40),_rng.randf()*TAU)

# Nest accents in the original GLB silhouettes: terrain clearances use the
# transformed mesh AABBs. The hosts keep their yaw, visibility and batching.
func _dress(prop: Node3D,kind: String) -> void:
 if not _details.has(kind):
  var st:=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  st.set_smooth_group(-1)
  match kind:
   "Stump":
    # A staircase of bracket fungi on the shaded roots.
    _shelf(st,Vector3(.145,.31,.16),.76,.165)
    _shelf(st,Vector3(.207,.22,.085),1.22,.136)
    _shelf(st,Vector3(.094,.39,.17),.37,.114)
    _shelf(st,Vector3(-.196,.24,-.115),-2.12,.144)
    _shoot(st,Vector3(-.14,.008,.255),.16,2.1)
    _shoot(st,Vector3(.242,.007,-.138),.12,.8)
   "Timber":
    _shelf(st,Vector3(-.51,.38,-.11),PI,.16)
    _shelf(st,Vector3(-.37,.335,-.15),PI-.35,.12)
    _shelf(st,Vector3(.53,.375,.098),.12,.13)
    _shoot(st,Vector3(.25,.466,-.026),.102,.3)
    _honey_cap(st,Vector3(-.57,.428,.002),.104,-.27)
    _honey_cap(st,Vector3(-.428,.411,.092),.077,.28)
   "Iris":
    _iris(st,Vector3(.138,0.,.091),.364,.7)
    _iris(st,Vector3(-.108,0.,.163),.305,2.7)
   "Daisy":
    # Pollen domes on the five existing heads of woodland_flowers.glb.
    for head: Vector3 in [Vector3(.210,.24,0.),Vector3(-.167,.305,.031),Vector3(.036,.37,.18),Vector3(-.12,.305,-.122),Vector3(.136,.24,-.143)]:
     for i in 6:
      var a:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6.)*.037
      var b:=Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/6.)*.037
      _face(st,head+Vector3.UP*.032,head+b+Vector3.UP*.015,head+a+Vector3.UP*.015,Color("e7a642"))
    _shoot(st,Vector3(.028,0.,.012),.18,1.83)
  st.generate_normals()
  st.index()
  var mesh:=st.commit()
  mesh.resource_name="WoodlandDetail"+kind
  _details[kind]=mesh
 var part:=MeshInstance3D.new()
 part.name="WoodlandDetail"+kind
 part.mesh=_details[kind]
 part.material_override=_leaf_material
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 prop.add_child(part)

func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
 st.set_color(color.srgb_to_linear())
 st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)

# A creased blade, broadest just below its tip. The two sides have a
# slightly different value even when viewed under the forest canopy.
func _blade(st: SurfaceTool,root: Vector3,reach: Vector3,width: float,fold: float,tint: Color) -> void:
 var side:=reach.cross(Vector3.UP).normalized()*width
 var mid:=root+reach*.61
 var ridge:=mid+Vector3.UP*fold
 var tip:=root+reach
 _face(st,root,ridge,mid+side,tint)
 _face(st,ridge,tip,mid+side,tint)
 _face(st,root,mid-side,ridge,tint.darkened(.085))
 _face(st,ridge,mid-side,tip,tint.darkened(.085))

func _shoot(st: SurfaceTool,foot: Vector3,length: float,angle: float) -> void:
 for i in 6:
  var spread:=Vector3.RIGHT.rotated(Vector3.UP,angle+i*2.4)
  var reach: Vector3=spread*(.88 if i<3 else .54)+Vector3.UP*(.48 if i<3 else .89)
  _blade(st,foot,reach*length,length*.24,length*.14,Color("6a8f4a") if i<3 else Color("91ac5b"))

# Lobed double-curved cap, amber flesh and a thin, pale growing margin.
func _shelf(st: SurfaceTool,foot: Vector3,yaw: float,radius: float) -> void:
 var last:=Vector3.ZERO
 for i in 8:
  var arc:=float(i)/7.*2.96-1.48
  var rim:=Vector3(sin(arc)*.86,.07*cos(arc)-.13,cos(arc)).rotated(Vector3.UP,yaw)*radius*(1.-.06*cos(arc*7.))
  if i>0:
   var a:=foot+last*.78+Vector3.UP*radius*.087
   var b:=foot+rim*.78+Vector3.UP*radius*.087
   _face(st,foot,b,a,Color("ae663d"))
   _face(st,a,b,foot+rim,Color("dda968"))
   _face(st,a,foot+rim,foot+last,Color("dda968"))
   _face(st,foot+last,foot+rim,foot-Vector3.UP*radius*.28,Color("bd8c5e"))
  last=rim

# Smaller honey mushrooms grow upright through the damp bark. Stem and cap
# share their lower ring; a shallow shoulder keeps the cap round in profile.
func _honey_cap(st: SurfaceTool,base: Vector3,r: float,lean: float) -> void:
 var hub:=base+Vector3(lean,1.28,0.)*r
 var peak:=hub+Vector3.UP*r*.69
 for i in 8:
  var a:=Vector3.RIGHT.rotated(Vector3.UP,-i*TAU/8.)*r
  var b:=Vector3.RIGHT.rotated(Vector3.UP,-(i+1)*TAU/8.)*r
  var left:=hub+a*.17
  var right:=hub+b*.17
  _face(st,base+a*.26,left,right,Color("e0c796"))
  _face(st,base+a*.26,right,base+b*.26,Color("e0c796"))
  _face(st,left,hub+b,hub+a,Color("c49c69"))
  _face(st,left,right,hub+b,Color("c49c69"))
  var high_a:=hub+a*.69+Vector3.UP*r*.46
  var high_b:=hub+b*.69+Vector3.UP*r*.46
  _face(st,high_a,hub+a,hub+b,Color("d89647"))
  _face(st,high_a,hub+b,high_b,Color("d89647"))
  _face(st,peak,high_a,high_b,Color("bf713d"))

# Three upright standards and three drooping falls between the rushes.
func _iris(st: SurfaceTool,foot: Vector3,height: float,yaw: float) -> void:
 var head:=foot+Vector3.UP*height
 for i in 5:
  var aim:=Vector3.RIGHT.rotated(Vector3.UP,yaw+i*2.4)
  _blade(st,foot,aim*(.105-i*.013)+Vector3.UP*(height*(.64+.07*i)),.019,.046,Color("578356"))
 for i in 3:
  var aim:=Vector3.RIGHT.rotated(Vector3.UP,yaw+i*TAU/3.)
  var side:=aim.cross(Vector3.UP)*.009
  _face(st,foot-side,head-side,foot+side,Color("65814a"))
  _face(st,head-side,head+side,foot+side,Color("65814a"))
  _blade(st,head,aim*.090-Vector3.UP*.023,.033,.029,Color("8584c9"))
  _blade(st,head,aim.rotated(Vector3.UP,PI/3.)*.041+Vector3.UP*.051,.025,.010,Color("c7b6e5"))
  _face(st,head-side+Vector3.UP*.004,head+aim*.045+Vector3.UP*.018,head+side+Vector3.UP*.004,Color("f4bb53"))

func _fireflies() -> void:
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true
 var quad:=QuadMesh.new();quad.size=Vector2(.14,.14);mm.mesh=quad;mm.instance_count=112
 fireflies=MultiMeshInstance3D.new();fireflies.name="EveningFireflySwarm";fireflies.multimesh=mm;fireflies.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 glow=ShaderMaterial.new();glow.shader=load("res://shaders/firefly.gdshader");fireflies.material_override=glow;add_child(fireflies)
 fly_points.resize(mm.instance_count)
 for i in mm.instance_count:
  var centre: Vector2=[Vector2(-18,-9.5),Vector2(-12,-15.2),Vector2(-4,-16.5),Vector2(5,-16.5),Vector2(12,-14.0)][i%5]
  var p: Vector2=centre+Vector2.from_angle(_rng.randf()*TAU)*_rng.randf_range(.2,2.0)
  fly_homes.append(world.ground_position(p)+Vector3(0,_rng.randf_range(.45,1.65),0))
  fly_seeds.append(_rng.randf())
  mm.set_instance_custom_data(i,Color(fly_seeds[i],0,0,1))
 _update_flies(0)

func _update_flies(time: float) -> void:
 for i in fly_homes.size():
  var phase:=i*2.399;var p: Vector3=fly_homes[i]+Vector3(sin(time*.37+phase)*.35,sin(time*.69+phase*1.7)*.17,cos(time*.43+phase)*.32)
  fly_points[i]=p
  fireflies.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))

func tick(daylight: float,time: float) -> void:
 var night:=smoothstep(.30,.92,1.0-daylight)
 fireflies.visible=world.background_land.visible and night>.005 and Farm.weather!="rain"
 glow.set_shader_parameter("forest_time",time);glow.set_shader_parameter("night_amount",night)
 if fireflies.visible and not Farm.paused:_update_flies(time)
