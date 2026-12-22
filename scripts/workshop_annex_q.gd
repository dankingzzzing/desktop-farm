extends RefCounted
## Woodworking amenity on the house, not the separate forge or a new unlock.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Paint:=preload("res://scripts/homestead_trim.gd")
const BENCH:=preload("res://assets/farm_workbench/service_bench.tscn")
static var _bench_display_mesh:ArrayMesh
const CEDAR:=Color("966847")
const GOLDEN:=Color("daaa72")
const EDGE:=Color("68503a")
const MOSS:=Color("537c70")
const COPPER:=Color("b17549")
const PALE:=Color("f3d8a7")
const SASH:=Color("a4c7b6")

# On the existing canopy supports only. The little clipped-on trays stay
# within the existing post blocker, so there are no new floor obstacles.
static func porch(anchor:Node3D,size:Vector2,height:float) -> void:
 var c:=Craft.new()
 var x:float=-size.x*.5+.12
 var z:float=size.y*.40
 c.box(Vector3(x,.963,z+.076),Vector3(.222,.255,.039),"PostBack",EDGE)
 c.box(Vector3(x,.869,z+.104),Vector3(.222,.083,.101),"LittleToolTray",CEDAR)
 c.box(Vector3(x,.901,z+.144),Vector3(.220,.034,.023),"TrayLip",GOLDEN)
 for i in 3:
  var p:=Vector3(x+float(i-1)*.054,1.016,z+.105)
  c.rod(p,p+Vector3.BACK*.019,.010,"CupHooks",COPPER,-1.,6)
  c.box(p-Vector3.UP*(.047+.009*i),Vector3(.027,.082+.018*i,.027),"Shims",GOLDEN if i!=1 else MOSS)
 var frame_y:=height-.134
 c.rod(Vector3(x+.28,frame_y,z-.015),Vector3(x+.60,frame_y+.083,z-.015),.025,"Hanger",EDGE,-1.,6)
 c.rod(Vector3(x+.78,frame_y+.083,z-.015),Vector3(x+1.10,frame_y,z-.015),.025,"Hanger",EDGE,-1.,6)
 Paint._mount(anchor,c,"QCoveredWorkPorch")

static func wall(anchor:Node3D,eave:float,windows:ShaderMaterial) -> void:
 var c:=Craft.new()
 for x in [-.526,.526]:
  for z in [-.887,.887]:
   c.box(Vector3(x,(eave+.121)*.5,z),Vector3(.114,eave-.121,.114),"RoundedPosts",EDGE)
   c.box(Vector3(x,.237,z),Vector3(.137,.184,.137),"HeavyFeet",CEDAR)
 # Turn the broad, inset daylight face away from the cottage, with real
 # mullions and one glazed opening left raised over the internal bench.
 for z in [-.535,.005,.545]:
  for j in 4:
   var y:=.251+j*.135
   c.box(Vector3(-.543,y,z),Vector3(.072,.130,.528),"LapBoards",CEDAR if j%2==0 else GOLDEN.darkened(.23))
  c.box(Vector3(-.572,.746,z),Vector3(.126,.084,.518),"WindowSill",MOSS)
 for z in [-.814,-.267,.273,.814]:
  c.box(Vector3(-.555,1.121,z),Vector3(.103,.731,.056),"Mullions",PALE)
 c.box(Vector3(-.535,1.531,0),Vector3(.137,.153,1.821),"Header",EDGE)
 c.box(Vector3(-.532,(eave+1.604)*.5,0),Vector3(.087,eave-1.604,1.752),"Apron",MOSS)
 c.box(Vector3(.523,1.055,0),Vector3(.089,1.861,1.813),"EastBacking",MOSS.darkened(.10))
 c.box(Vector3(0,1.055,.872),Vector3(1.025,1.850,.076),"JointEnd",MOSS.darkened(.12))
 c.box(Vector3(0,.156,0),Vector3(1.086,.072,1.730),"WoodFloor",EDGE)
 # Rear structural panels flank a pair of permanently shut store leaves.
 for x in [-.441,.441]:
  c.box(Vector3(x,.934,-.876),Vector3(.201,1.596,.112),"StoreSides",MOSS)
 for side in [-1.,1.]:
  var x:float=side*.187
  c.box(Vector3(x,.808,-.890),Vector3(.357,1.259,.100),"StoreLeaves",CEDAR)
  c.box(Vector3(x,1.373,-.949),Vector3(.331,.082,.022),"EndGrain",GOLDEN)
  c.box(Vector3(x,.395,-.949),Vector3(.331,.066,.027),"EndGrain",GOLDEN)
  c.rod(Vector3(side*.058,.919,-.943),Vector3(side*.058,.919,-.976),.028,"Peg",COPPER,.019,7)
 c.box(Vector3(0,1.659,-.882),Vector3(1.117,.349,.092),"StoreHeader",MOSS)
 c.box(Vector3(0,1.468,-.918),Vector3(.818,.139,.098),"StoreLintel",PALE)
 Paint._mount(anchor,c,"QWorkshopSashFrame")
 # Reuse the cottage's authored day/night window shader, not a new light
 # source. The centre window is an actually open display cutout.
 c=Craft.new()
 for z in [-.535,.545]:
  c.box(Vector3(-.521,1.121,z),Vector3(.035,.651,.467),"AnnexGlass",SASH)
 c.mount(anchor,{"AnnexGlass":windows} if windows else {})

static func shelter(anchor:Node3D) -> void:
 var c:=Craft.new()
 _roof(c)
 # Infill the high shoulder with a framed ventilation band above the siding.
 for z in [-.795,-.411,0.,.411,.795]:
  c.box(Vector3(.532,2.079,float(z)),Vector3(.075,.231,.049),"ClerestoryJoinery",GOLDEN)
 for y in [2.016,2.081,2.145]:
  c.box(Vector3(.534,float(y),0),Vector3(.083,.034,1.642),"ClerestoryLouvers",EDGE)
 c.box(Vector3(.536,2.194,0),Vector3(.094,.071,1.686),"ClerestoryCap",MOSS)
 Paint._mount(anchor,c,"QWorkshopBuiltRoof")
 c=Craft.new()
 # On the west wall, a real propped sash and two wooden shutters.
 for z in [-.535,.545]:
  var x:float=-.563
  for y in [.896,1.146,1.395]:
   c.box(Vector3(x,y,z),Vector3(.053,.032,.471),"GlazingBar",PALE)
  c.box(Vector3(x,1.12,z),Vector3(.051,.634,.035),"GlazingBar",PALE)
 var elbow:=Vector3(-.584,1.446,.004)
 var tip:=Vector3(-.642,1.250,.004)
 for dz in [-.217,.217]:
  c.rod(elbow+Vector3.BACK*dz,tip+Vector3.BACK*dz,.017,"Sash",PALE,-1.,6)
  c.rod(tip+Vector3.BACK*dz,Vector3(-.550,1.177,dz),.009,"Stay",COPPER,-1.,5)
 c.box(elbow,Vector3(.041,.040,.496),"Sash",PALE)
 c.box(tip,Vector3(.036,.038,.496),"Sash",PALE)
 # A rain sheet and its hook above the locked rear cupboard.
 c.box(Vector3(0,1.833,-.984),Vector3(1.005,.083,.132),"WeatherLedge",MOSS)
 c.rod(Vector3(-.32,1.722,-.912),Vector3(-.32,1.820,-1.023),.026,"Brace",EDGE,-1.,6)
 c.rod(Vector3(.32,1.722,-.912),Vector3(.32,1.820,-1.023),.026,"Brace",EDGE,-1.,6)
 c.rod(Vector3(-.391,1.595,-.925),Vector3(.395,1.595,-.925),.011,"Bead",COPPER,-1.,6)
 Paint._mount(anchor,c,"QWorkshopWoodcraftFace")
 var bench:=BENCH.instantiate() as MeshInstance3D
 bench.mesh=_bench_display(bench.mesh)
 bench.name="QAnnexWorkbench"
 bench.rotation.y=PI*.5
 bench.scale=Vector3(.766,.82,.58)
 bench.position=Vector3(.188,.194,-.104)
 anchor.add_child(bench)

# Reuse the fitted CC0 geometry without changing the original shared asset.
# Remove only degenerate triangles from our instance for stable shadowing.
static func _bench_display(source:Mesh) -> ArrayMesh:
 if is_instance_valid(_bench_display_mesh):return _bench_display_mesh
 var mesh:=ArrayMesh.new()
 for surface in source.get_surface_count():
  var data:=source.surface_get_arrays(surface)
  var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
  var original:PackedInt32Array=data[Mesh.ARRAY_INDEX]
  var valid:=PackedInt32Array()
  for i in range(0,original.size(),3):
   var a:=vertices[original[i]]
   var b:=vertices[original[i+1]]
   var d:=vertices[original[i+2]]
   if (b-a).cross(d-a).length_squared()<1.e-19:continue
   valid.append(original[i]);valid.append(original[i+1]);valid.append(original[i+2])
  if valid.is_empty():continue
  data[Mesh.ARRAY_INDEX]=valid
  var index:=mesh.get_surface_count()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
  mesh.surface_set_material(index,source.surface_get_material(surface))
 _bench_display_mesh=mesh
 return mesh

static func _roof(c:Craft) -> void:
 # Folded soft arch, with true flashing at both shoulders and a gradual
 # vertical rise. Entire roof remains inside the old reserved annex space.
 const PROFILE:=[Vector2(-.632,1.981),Vector2(-.540,2.048),Vector2(-.347,2.157),Vector2(-.164,2.240),Vector2(.067,2.296),Vector2(.274,2.306),Vector2(.469,2.278),Vector2(.636,2.219)]
 const DEPTH:=2.090
 for i in range(1,PROFILE.size()):
  var a:=Vector3(PROFILE[i-1].x,PROFILE[i-1].y,0)
  var b:=Vector3(PROFILE[i].x,PROFILE[i].y,0)
  var bridge:Vector3=(b-a).normalized()
  var paint:Color=MOSS.lerp(Color("709682"),.13*float(i%4))
  for rib in range(5):
   var center:Vector3=(a+b)*.5+Vector3.BACK*((float(rib)-2.)*.417)
   var block:=BoxMesh.new()
   block.size=Vector3(a.distance_to(b)+.009,.044,.421)
   c.add(block,Transform3D(Basis(bridge,Vector3.BACK.cross(bridge),Vector3.BACK),center),"Roof%d"%(i%4),paint)
  for z in [-.997,1.001]:
   var shift:=Vector3.BACK*float(z)
   c.rod(a+shift,b+shift,.024,"WeatherEdge",COPPER,-1.,6)
   var drop_a:=Vector3(a.x,1.956,float(z)*.875)
   var drop_b:=Vector3(b.x,1.956,float(z)*.875)
   Paint._quad(c,a+Vector3.BACK*drop_a.z,b+Vector3.BACK*drop_b.z,drop_b,drop_a,CEDAR.darkened(.16))
  for z in [-.623,-.207,.207,.623]:
   var shift:=Vector3(0,.023,float(z))
   c.rod(a+shift,b+shift,.011,"StandingSeam",MOSS.lightened(.20),-1.,5)
 for i in [-1.,1.]:
  var p:Vector3=Vector3(float(i)*.618,2.007 if i<0 else 2.217,0)
  c.rod(p-Vector3.BACK*(DEPTH*.492),p+Vector3.BACK*(DEPTH*.494),.032,"FoldedDripEdge",COPPER,.024,8)
