extends RefCounted
const Layout=preload("res://scripts/ranch_layout.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const StartupCache=preload("res://scripts/startup_cache.gd")
var world: Node3D
func setup(land: Node3D,paced: bool=false) -> void:
 world=land
 for zone in Layout.SHELTERS:
  _bedding(zone)
  if paced:await world.get_tree().process_frame
 if paced:await world.get_tree().process_frame
 _pickup()
 if paced:await world.get_tree().process_frame
 _flowers()
func _bedding(zone: String) -> void:
 var barn: Node3D=world.shelter_nodes[zone]
 var key="bedding/"+zone
 # The original authored litter is hidden on both cached and generated paths.
 for node in barn.find_children("*","MeshInstance3D",true,false):
  var label=String(node.name).to_lower()
  if "continuous_deep_litter" in label or "continuous deep litter" in label or "scattered_straw_fibres" in label or "scattered straw fibres" in label or zone=="pigs" and "wet_mud" in label:node.hide()
 if StartupCache.restore(barn,key):return
 var before=barn.get_children()
 _build_bedding(zone)
 StartupCache.store(barn,before,key)
func _build_bedding(zone: String) -> void:
 var barn: Node3D=world.shelter_nodes[zone];var data: Dictionary=Layout.SHELTERS[zone]
 for node in barn.find_children("*","MeshInstance3D",true,false):
  var label=String(node.name).to_lower()
  if "continuous_deep_litter" in label or "continuous deep litter" in label or "scattered_straw_fibres" in label or "scattered straw fibres" in label or zone=="pigs" and "wet_mud" in label:node.hide()
 var width: float=data["width"]-.42;var depth: float=data["depth"]-.26
 var top: float={"cattle":.059,"sheep":.060,"pigs":.055,"poultry":.40,"rabbits":.078,"meadow":.12}[zone]
 var c=Craft.new();var rng=RandomNumberGenerator.new();rng.seed=zone.hash()+7191
 var colors=[Color("bba36d"),Color("cdb67b"),Color("a89968")]
 if zone=="pigs":colors=[Color("b7a580"),Color("cbb990"),Color("ab9c7b")]
 if zone=="rabbits":colors=[Color("acac75"),Color("c1bc86"),Color("9caa75")]
 # Irregular shallow base, compressed at the entrance; bedding is not a pad.
 var base=SurfaceTool.new();base.begin(Mesh.PRIMITIVE_TRIANGLES)
 var cols=22;var rows=18
 for z in rows:
  for x in cols:
   for uv in [Vector2(x,z),Vector2(x+1,z),Vector2(x+1,z+1),Vector2(x,z),Vector2(x+1,z+1),Vector2(x,z+1)]:
    var u=uv.x/cols;var v=uv.y/rows;var p=Vector3((u-.5)*width,0.,.14+v*depth)
    p.y=_bedding_top(zone,p.x,p.z,width,depth,top)
    p.x+=sin(v*34.)*.016;p.z+=sin(u*39.)*.019
    base.set_color(colors[0].lerp(colors[2],clampf(.20+sin(u*16.+v*9.)*.11,0.,1.)));base.add_vertex(p)
 base.generate_normals();c.add(base.commit(),Transform3D.IDENTITY,"BeddingBase_"+zone,colors[0])
 # Rear banks, a clear centre aisle in the cow barn, fine hay in the rabbit hutch.
 var count=1050 if zone=="cattle" else 620
 for i in count:
  var x=rng.randf_range(-width*.49,width*.49);var z=rng.randf_range(.15,depth+.10)
  if zone=="cattle" and absf(x)<.48 and z>.90 and rng.randf()<.78:continue
  if zone=="poultry" and z<.83:continue # Keep the actual egg nests readable.
  if z>depth*.82 and rng.randf()<.35:continue # A worn, thinner entrance.
  var y=_bedding_top(zone,x,z,width,depth,top)+.003;var length=rng.randf_range(.075,.24)*(.58 if zone=="pigs" else .75 if zone=="rabbits" else 1.)
  var a=rng.randf()*TAU;var d=Vector3(cos(a),0,sin(a))*length
  var start=Vector3(x,y,z);var end=start+d
  end.x=clampf(end.x,-width*.5,width*.5);end.z=clampf(end.z,.13,depth+.12)
  var shade=i%3
  # Bent fibres, small warm wood chips for pigs; no uniform white cross texture.
  if zone=="pigs":
   var chip=BoxMesh.new();chip.size=Vector3(length*.5,.008,length*.18)
   c.add(chip,Transform3D(Basis(Vector3.UP,a),start),"BeddingFibre_"+zone+str(shade),colors[shade])
  else:
   var bend=(start+end)*.5+Vector3(0,rng.randf_range(.002,.007),0)
   c.rod(start,bend,.0036,"BeddingFibre_"+zone+str(shade),colors[shade],.0028,5)
   c.rod(bend,end,.0028,"BeddingFibre_"+zone+str(shade),colors[shade],.0012,5)
 # Loose, overlapping sweeps sit against walls, away from assigned bed contacts.
 if zone!="pigs":
  for bundle in (6 if zone=="poultry" else 10):
   var side=-1. if bundle%2 else 1.
   var centre=Vector3(side*(width*.5-.18),0.,.30+float(int(bundle/2.0))/5.*depth*.73)
   if zone=="poultry":centre.z=maxf(.9,centre.z)
   var angle=side*1.2+rng.randf_range(-.4,.4)
   for strand in 18:
    var q=centre+Vector3(rng.randf_range(-.07,.07),0,rng.randf_range(-.12,.12));q.y=_bedding_top(zone,q.x,q.z,width,depth,top)+.006
    var d=Vector3(cos(angle+strand*.025),0,sin(angle+strand*.025))*rng.randf_range(.12,.29)
    var finish=q+d;finish.x=clampf(finish.x,-width*.5+.02,width*.5-.02)
    finish.y=_bedding_top(zone,finish.x,finish.z,width,depth,top)+.005
    var bend=(q+finish)*.5+Vector3.UP*rng.randf_range(.014,.035)
    c.rod(q,bend,.0042,"BeddingFibre_"+zone+str(strand%3),colors[strand%3],.0031,5)
    c.rod(bend,finish,.0031,"BeddingFibre_"+zone+str(strand%3),colors[strand%3],.0014,5)
 if zone!="poultry":
  var ramp=SurfaceTool.new();ramp.begin(Mesh.PRIMITIVE_TRIANGLES)
  for j in 12:
   for i in 12:
    for sample in [Vector2(i,j),Vector2(i+1,j),Vector2(i+1,j+1),Vector2(i,j),Vector2(i+1,j+1),Vector2(i,j+1)]:
     var t=sample.y/12.;var x=(sample.x/12.-.5)*width;var z=data["depth"]+t*.55
     var anchor: Vector2=data["position"]
     var ground=world.walk_height_at(anchor.x+x,anchor.y+z)-world.height_at(anchor.x,anchor.y)
     ramp.add_vertex(Vector3(x,lerpf(top,ground,smoothstep(0.,1.,t))+.008,z))
  ramp.generate_normals();c.add(ramp.commit(),Transform3D.IDENTITY,"BeddingDoorApron_"+zone,colors[0])
 var mat=ShaderMaterial.new();mat.shader=load("res://shaders/bedding.gdshader");mat.set_shader_parameter("straw_color",colors[0]);mat.set_shader_parameter("shavings",zone=="pigs");mat.set_shader_parameter("depth",depth)
 c.mount(barn,{"BeddingBase_"+zone:mat,"BeddingDoorApron_"+zone:mat});barn.set_meta("species_bedding",zone);barn.set_meta("bedding_fibres",count)

func _bedding_top(zone: String,x: float,z: float,width: float,depth: float,top: float) -> float:
 var side=exp(-pow((absf(x)-(width*.5-.13))/.21,2.))
 var rear=exp(-pow((z-.22)/.24,2.))
 var height=.030 if zone=="rabbits" else .033 if zone=="pigs" else .065
 var bank=maxf(side,rear)*height*(.83+.17*sin(x*8.+z*6.))
 var worn=1.-smoothstep(depth*.76,depth+.10,z)
 return top+.014+bank*worn+.003*sin(x*9.+z*12.)*worn

func _pickup() -> void:
 var truck: Node3D=world.get_node("DeliveryPickup")
 var old=truck.get_children()
 if StartupCache.restore(truck,"pickup"):
  for child in old:
   if child.name!="Cargo":truck.remove_child(child);child.queue_free()
  world.dressing_clearance.append(Rect2(Layout.PICKUP-Vector2(1.25,1.95),Vector2(2.5,3.9)))
  return
 _build_pickup()
 var cargo: Array=[]
 for child in truck.get_children():
  if child.name=="Cargo":cargo.append(child)
 StartupCache.store(truck,cargo,"pickup")
func _build_pickup() -> void:
 var truck: Node3D=world.get_node("DeliveryPickup")
 for child in truck.get_children():
  if child.name=="Cargo":continue
  truck.remove_child(child);child.queue_free()
 var c=Craft.new();var teal=Color("5f9693");var cream=Color("e4e1ce");var chrome=Color("b4beb1");var rubber=Color("34403b");var glass=Color("476a72")
 c.rounded_box(Vector3(0,.40,0),Vector3(1.48,.22,2.99),.07,"PickupChassis",Color("435852"))
 c.rounded_box(Vector3(0,.77,.50),Vector3(1.48,.73,1.18),.10,"PickupPaint",teal)
 c.rounded_box(Vector3(0,.63,1.14),Vector3(1.47,.30,.81),.095,"PickupCream",cream)
 c.rounded_box(Vector3(0,1.09,.47),Vector3(1.38,.57,1.04),.085,"PickupCab",teal)
 c.rounded_box(Vector3(0,1.40,.46),Vector3(1.49,.095,1.19),.035,"PickupCream",cream)
 c.rounded_box(Vector3(0,1.13,1.002),Vector3(1.19,.40,.022),.012,"PickupGlass",glass)
 c.box(Vector3(0,1.14,1.020),Vector3(.022,.38,.014),"PickupCream",cream)
 c.rounded_box(Vector3(0,1.13,-.063),Vector3(.93,.30,.020),.009,"PickupGlass",glass)
 for side in [-1.,1.]:
  c.rounded_box(Vector3(side*.703,1.14,.48),Vector3(.023,.38,.75),.008,"PickupGlass",glass)
  c.box(Vector3(side*.722,.88,.36),Vector3(.018,.018,.77),"PickupDoorTrim",Color("83aaa3"))
  c.rounded_box(Vector3(side*.733,.94,.14),Vector3(.026,.028,.13),.008,"PickupChrome",chrome)
  c.rod(Vector3(side*.72,1.06,.84),Vector3(side*.87,1.04,.84),.014,"PickupChrome",chrome,.014)
  c.rounded_box(Vector3(side*.88,1.09,.84),Vector3(.07,.12,.14),.021,"PickupCream",cream)
  c.rounded_box(Vector3(side*.689,.73,-.86),Vector3(.103,.37,1.38),.032,"PickupPaint",teal)
  c.box(Vector3(side*.70,.931,-.86),Vector3(.13,.025,1.38),"PickupChrome",chrome)
  for z in [.99,-1.03]:
   c.rod(Vector3(side*.63,.32,z),Vector3(side*.84,.32,z),.282,"PickupTyres",rubber,.282,24)
   c.rod(Vector3(side*.835,.32,z),Vector3(side*.851,.32,z),.172,"PickupRims",cream,.172,20)
   c.rod(Vector3(side*.852,.32,z),Vector3(side*.865,.32,z),.070,"PickupChrome",chrome,.070,16)
   for lug in 5:
    var a=lug*TAU/5.;c.egg(Vector3(side*.87,.32+cos(a)*.10,z+sin(a)*.10),Vector3(.014,.022,.022),"PickupTyres",rubber,Basis.IDENTITY,6)
   for tread in 26:
    var a=tread*TAU/26.;var p=Vector3(side*.744,.32+cos(a)*.280,z+sin(a)*.280)
    var m=BoxMesh.new();m.size=Vector3(.18,.009,.025);c.add(m,Transform3D(Basis(Vector3.RIGHT,-a),p),"PickupTread",Color("414c43"))
  c.rounded_box(Vector3(side*.54,.64,1.559),Vector3(.21,.17,.035),.045,"PickupLights",Color("f1e4b4"))
  c.rounded_box(Vector3(side*.58,.69,-1.568),Vector3(.12,.14,.025),.015,"PickupTailLights",Color("ba6751"))
 c.box(Vector3(0,.58,-.86),Vector3(1.27,.075,1.35),"PickupBedFloor",Color("72938a"))
 for i in 7:c.box(Vector3(-.52+i*.173,.625,-.86),Vector3(.021,.018,1.27),"PickupBedRibs",Color("8caaa0"))
 c.rounded_box(Vector3(0,.75,-1.52),Vector3(1.42,.40,.10),.033,"PickupPaint",teal)
 c.rounded_box(Vector3(0,.85,-1.58),Vector3(.20,.033,.023),.008,"PickupChrome",chrome)
 c.rounded_box(Vector3(0,.40,1.59),Vector3(1.54,.12,.12),.038,"PickupChrome",chrome)
 c.rounded_box(Vector3(0,.40,-1.61),Vector3(1.50,.12,.11),.028,"PickupChrome",chrome)
 c.rounded_box(Vector3(0,.60,1.565),Vector3(.66,.19,.025),.018,"PickupTyres",rubber)
 for i in 8:c.box(Vector3(-.28+i*.08,.60,1.586),Vector3(.022,.137,.018),"PickupChrome",chrome)
 c.box(Vector3(0,.415,1.66),Vector3(.29,.075,.015),"PickupPlate",Color("e8e4c6"))
 for mesh in c.mount(truck):
  if mesh.material_override is StandardMaterial3D:
   mesh.material_override.roughness=.70;mesh.material_override.metallic_specular=.25
 truck.set_meta("rounded_pickup",true)
 world.dressing_clearance.append(Rect2(Layout.PICKUP-Vector2(1.25,1.95),Vector2(2.5,3.9)))

func _flowers() -> void:
 var rocks: Array[Rect2]=[]
 for prop in world.get_children():
  if prop is Node3D and String(prop.get_meta("source_asset","")).begins_with("rock_"):
   var a: AABB=world._geometry_bounds(prop);rocks.append(Rect2(Vector2(a.position.x,a.position.z),Vector2(a.size.x,a.size.z)).grow(.23))
 for prop in world.get_children():
  if not prop is Node3D or prop.get_meta("source_asset","") not in ["flowers","woodland_flowers"] or prop.position.z<7.:continue
  var p=Vector2(prop.position.x,prop.position.z)
  if Rect2(Layout.PICKUP-Vector2(1.5,2.05),Vector2(3.,4.1)).has_point(p):
   p.x=Layout.PICKUP.x+1.72;prop.position=world.ground_position(p)
  for rock in rocks:
   if not rock.has_point(p):continue
   var candidates=[Vector2(rock.position.x-.15,p.y),Vector2(rock.end.x+.15,p.y),Vector2(p.x,rock.position.y-.15),Vector2(p.x,rock.end.y+.15)]
   candidates.sort_custom(func(a,b):return a.distance_squared_to(p)<b.distance_squared_to(p))
   for point in candidates:
    if rocks.any(func(r):return r.has_point(point)) or not preload("res://scripts/compact_land.gd").contains(point):continue
    if Rect2(Layout.PICKUP-Vector2(1.5,2.05),Vector2(3.,4.1)).has_point(point):continue
    p=point;prop.position=world.ground_position(point);break
  for child in prop.get_children():prop.remove_child(child);child.queue_free()
  var cache_key="flowers/"+str(p)
  if StartupCache.restore(prop,cache_key):continue
  var before=prop.get_children()
  var c=Craft.new();var rng=RandomNumberGenerator.new();rng.seed=int(p.x*413+p.y*77)
  for i in 7:
   var at=Vector3(cos(i*2.399)*.18,0,sin(i*2.399)*.17);var top=at+Vector3(rng.randf_range(-.03,.03),rng.randf_range(.15,.29),.015)
   c.rod(at,(at+top)*.5+Vector3(.009,0,0),.0032,"WildflowerStem",Color("7b935e"),.0025,5);c.rod((at+top)*.5+Vector3(.009,0,0),top,.0025,"WildflowerStem",Color("7b935e"),.0017,5)
   c.leaf(at+Vector3.UP*.05,at+Vector3(.05,.13,0),at+Vector3(.09,.105,0),.018,"WildflowerLeaf",Color("72915c"))
   for k in 8:
    var angle=k*TAU/8.;var d=Vector3(cos(angle),.12,sin(angle))
    c.egg(top+d*.027,Vector3(.029,.009,.016),"WildflowerPetal_"+str(i%3),[Color("eee8d4"),Color("dda4a4"),Color("e8cf81")][i%3],Basis(Vector3.UP,-angle),10)
   c.egg(top+Vector3.UP*.009,Vector3(.024,.012,.024),"WildflowerPollen",Color("c9a65c"),Basis.IDENTITY,10)
  c.mount(prop);prop.set_meta("delicate_flowers",true)
  StartupCache.store(prop,before,cache_key)
