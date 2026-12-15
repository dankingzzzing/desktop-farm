extends Node3D

# Native, editable geometry, merged by material after construction. Open front
# and a shallow rear awning keep the worktop readable from the farm camera.
const POSITION=Vector2(7.35,-8.85)
const DECK_TOP:=.1205
const DECK_HALF_WIDTH:=1.725
const DECK_REAR:=-1.375
const DECK_FRONT:=1.30
const RAMP_END:=1.94
const RAMP_HALF_WIDTH:=.78
var world: Node3D
var steam: GPUParticles3D
var parts: Array[MeshInstance3D]=[]
var _busy=false
var lid: Node3D
var spoon: Node3D
var soup: MeshInstance3D
var simmering: Node3D
var flame: Node3D
var _job_stamp=""
var _cook_clock=0.
var chimney_smoke: GPUParticles3D
var prep: Node3D
func setup(land: Node3D):
 world=land;name="GardenKitchenModel";position=world.ground_position(POSITION)
 var wood=world.material("kitchen_oak",Color("bc9862"));var sage=world.material("kitchen_sage",Color("879c77"));var cream=world.material("kitchen_plaster",Color("ece0be"));var stone=world.material("kitchen_stone",Color("b4b29b"));var iron=world.material("kitchen_iron",Color("555d55"));var terracotta=world.material("kitchen_clay",Color("bf8664"));var milk=world.material("kitchen_ceramic",Color("f2e7cb"));var _green=world.material("kitchen_herb",Color("7b9a59"))
 _box(Vector3(0,.045,0),Vector3(3.45,.09,2.75),stone)
 for i in 12:_box(Vector3(-1.52+i*.277,.103,0),Vector3(.268,.035,2.60),wood)
 _box(Vector3(0,.77,-1.13),Vector3(3.18,1.32,.11),cream)
 for side in [-1,1]:
  _box(Vector3(side*1.55,1.12,-1.08),Vector3(.12,2.04,.12),wood)
 _box(Vector3(0,2.10,-1.08),Vector3(3.32,.16,.16),wood)
 # Four solid panels leave a real opening around the flue.
 _box(Vector3(-1.4575,2.20,-.74),Vector3(.635,.10,1.18),sage)
 _box(Vector3(.4575,2.20,-.74),Vector3(2.635,.10,1.18),sage)
 _box(Vector3(-1.,2.20,-1.06),Vector3(.28,.10,.54),sage)
 _box(Vector3(-1.,2.20,-.32),Vector3(.28,.10,.34),sage)
 for i in 13:
  var x=-1.65+i*.275
  if absf(x+1.)<.17:continue
  _box(Vector3(x,2.257,-.74),Vector3(.013,.012,1.16),wood)
 _box(Vector3(0,.57,-.61),Vector3(2.94,.91,.83),sage)
 # Four counter pieces make room for the inset basin.
 _box(Vector3(-.445,1.05,-.60),Vector3(2.19,.10,.97),milk)
 _box(Vector3(1.385,1.05,-.60),Vector3(.31,.10,.97),milk)
 _box(Vector3(.94,1.05,-.990),Vector3(.58,.10,.19),milk)
 _box(Vector3(.94,1.05,-.240),Vector3(.58,.10,.25),milk)
 for x in [-.96,0.,.96]:
  _box(Vector3(x,.57,-.179),Vector3(.88,.72,.035),wood)
  _box(Vector3(x,.68,-.145),Vector3(.19,.035,.045),iron)
 for x in [-.94,-.47]:_cylinder(Vector3(x,1.116,-.60),.201,.025,iron)
 _vessel(Vector3(-.94,1.13,-.60),.27,.33,terracotta)
 _cylinder(Vector3(-.94,1.153,-.60),.198,.018,iron)
 for side in [-1,1]:_box(Vector3(-.94+side*.30,1.31,-.60),Vector3(.15,.055,.10),iron)
 _box(Vector3(.94,1.055,-.63),Vector3(.49,.025,.43),iron)
 for side in [-1.,1.]:
  _box(Vector3(.94+side*.291,1.11,-.63),Vector3(.044,.02,.552),iron)
  _box(Vector3(.94,1.11,-.63+side*.246),Vector3(.587,.02,.053),iron)
  _box(Vector3(.94+side*.263,1.107,-.63),Vector3(.037,.10,.50),stone)
  _box(Vector3(.94,1.107,-.63+side*.232),Vector3(.55,.10,.037),stone)
 _cylinder(Vector3(1.18,1.26,-.95),.024,.28,iron)
 _box(Vector3(1.10,1.40,-.95),Vector3(.19,.045,.045),iron)
 _box(Vector3(0,1.65,-1.01),Vector3(2.46,.075,.32),wood)
 for i in 4:
  _cylinder(Vector3(-.82+i*.34,1.80,-1.01),.105,.23,milk)
  _cylinder(Vector3(-.82+i*.34,1.927,-1.01),.112,.025,wood)
 _box(Vector3(.08,1.12,-.48),Vector3(.60,.035,.40),wood)
 _details()
 _front_ramp(wood)
 _merge()
 _cookware()
 _chimney()
 steam=GPUParticles3D.new();steam.name="CookingSteam";steam.position=Vector3(-.94,1.55,-.60);steam.amount=10;steam.lifetime=1.8;steam.emitting=false;steam.visibility_aabb=AABB(Vector3(-1,-1,-1),Vector3(2,3,2))
 var particle=ParticleProcessMaterial.new();particle.direction=Vector3.UP;particle.spread=15;particle.initial_velocity_min=.20;particle.initial_velocity_max=.35;particle.gravity=Vector3(0,.04,0);particle.scale_min=.065;particle.scale_max=.11;particle.color=Color(.94,.95,.89,.28);steam.process_material=particle
 var sphere=SphereMesh.new();sphere.radius=.7;sphere.height=1.4;sphere.radial_segments=8;sphere.rings=4;var vapor=StandardMaterial3D.new();vapor.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;vapor.albedo_color=Color(1,1,1,.20);vapor.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;sphere.material=vapor;steam.draw_pass_1=sphere;add_child(steam)
 world.dressing_clearance.append(Rect2(POSITION-Vector2(1.82,1.48),Vector2(3.64,2.96)))
func walk_height(point: Vector2, terrain: float) -> float:
 var local:=point-POSITION
 if absf(local.x)>DECK_HALF_WIDTH or local.y<DECK_REAR or local.y>RAMP_END:
  return terrain
 if local.y<=DECK_FRONT:
  return position.y+DECK_TOP
 if absf(local.x)>RAMP_HALF_WIDTH:
  return terrain
 var slope:=clampf(inverse_lerp(DECK_FRONT,RAMP_END,local.y),0.,1.)
 return lerpf(position.y+DECK_TOP,terrain+.012,slope)

func worktop_footprint() -> Rect2:
 return Rect2(POSITION+Vector2(-1.66,DECK_REAR),Vector2(3.32,1.30))

func can_use_from(point: Vector3) -> bool:
 var local:=point-position
 return absf(local.x)<1.62 and local.z>=.20 and local.z<=1.77 and absf(local.y-DECK_TOP)<.33

func _front_ramp(wood: Material) -> void:
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row in 6:
  var vertices: Array[Vector3]=[]
  for corner in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,1)]:
   var local:=Vector2(corner.x*RAMP_HALF_WIDTH,lerpf(DECK_FRONT,RAMP_END,(row+corner.y)/6.))
   var p:=POSITION+local
   var top:=walk_height(p,world.height_at(p.x,p.y))
   vertices.append(Vector3(local.x,top-position.y,local.y))
  for index in [0,1,2,0,2,3]:surface.add_vertex(vertices[index])
 surface.generate_normals()
 _part(surface.commit(),Vector3.ZERO,wood)

func tick(delta: float=0.):
 var busy=not Farm.kitchen_data.is_empty()
 if busy!=_busy:_busy=busy;steam.emitting=busy;chimney_smoke.emitting=busy
 steam.speed_scale=0. if Farm.paused else 1.;chimney_smoke.speed_scale=steam.speed_scale
 if not Farm.paused:_cook_clock+=delta
 lid.rotation.z=lerp_angle(lid.rotation.z,-.22 if busy else -PI*.5,.12)
 spoon.rotation.y=_cook_clock*1.5 if busy else .35
 spoon.rotation.z=.18+sin(_cook_clock*2.)*.09 if busy else .15
 flame.visible=busy;soup.visible=busy;spoon.visible=busy;simmering.visible=busy;prep.visible=busy
 if simmering:simmer(busy)
 var stamp=JSON.stringify(Farm.kitchen_data.get("ingredients",{}))
 if stamp!=_job_stamp:_job_stamp=stamp;_ingredients()

func simmer(busy: bool):
 simmering.rotation.y=_cook_clock*.38 if busy else 0.
 for child in simmering.get_children():
  child.position.y=float(child.get_meta("rest_y",0.))+sin(_cook_clock*3.+child.get_index())*.006 if busy else float(child.get_meta("rest_y",0.))

func _details():
 var c=preload("res://scripts/mesh_craft.gd").new()
 for x in [-1.40,1.40]:
  c.box(Vector3(x,.21,-.61),Vector3(.07,.36,.74),"KitchenOakDetails",Color("a88a5e"))
 for x in [-.96,0.,.96]:
  c.box(Vector3(x,.88,-.14),Vector3(.84,.012,.035),"KitchenIronDetails",Color("4f574f"))
 # Hanging utensils have recognisable handles, bowls and fork tines.
 for i in 4:
  var x=-.62+i*.38;var a=Vector3(x,1.65,-.92);var b=a-Vector3.UP*.29
  c.rod(a,b,.012,"KitchenIronDetails",Color("4f574f"),.012)
  if i%2==0:c.egg(b,Vector3(.09,.115,.034),"KitchenIronDetails",Color("4f574f"))
  else:
   for k in 3:c.rod(b+Vector3((k-1)*.025,0,0),b+Vector3((k-1)*.025,-.075,0),.006,"KitchenIronDetails",Color("4f574f"))
 # Folded linen, a parked knife and empty preparation board remain when idle.
 c.box(Vector3(.46,1.112,-.26),Vector3(.28,.018,.28),"KitchenLinen",Color("ddd3b4"))
 c.box(Vector3(.46,1.01,-.112),Vector3(.28,.22,.022),"KitchenLinen",Color("ddd3b4"))
 for x in [.37,.41,.51,.55]:c.box(Vector3(x,1.013,-.097),Vector3(.009,.20,.005),"KitchenTowelStripe",Color("8b9d82"))
 c.box(Vector3(.12,1.156,-.48),Vector3(.025,.026,.28),"KitchenKnife",Color("a8aaa0"))
 c.box(Vector3(.12,1.159,-.295),Vector3(.038,.034,.12),"KitchenOakDetails",Color("a88a5e"))
 c.mount(self)

func _cookware():
 lid=Node3D.new();lid.name="HingedPotLid";add_child(lid);lid.position=Vector3(-1.209,1.45,-.60);lid.rotation.z=-PI*.5
 _cylinder(Vector3(-1.211,1.439,-.60),.035,.052,world.material("kitchen_lid_hinge",Color("726650")))
 var c=preload("res://scripts/mesh_craft.gd").new();c.egg(Vector3(0,.25,0),Vector3(.045,.55,.55),"PotLid",Color("e4d9bb"));c.egg(Vector3(-.04,.25,0),Vector3(.07,.09,.09),"LidHandle",Color("97794f"));c.mount(lid)
 soup=_cylinder(Vector3(-.94,1.405,-.60),.225,.016,world.material("warm_soup",Color("cfaa67")))
 simmering=Node3D.new();simmering.name="IngredientsInActualPot";simmering.position=Vector3(-.94,1.42,-.60);add_child(simmering)
 spoon=Node3D.new();spoon.name="StirringWoodenSpoon";spoon.position=Vector3(-.94,1.47,-.60);add_child(spoon)
 var ladle=preload("res://scripts/mesh_craft.gd").new();ladle.rod(Vector3(.10,-.04,0),Vector3(.10,.40,0),.013,"SpoonWood",Color("a78955"),.011);ladle.egg(Vector3(.10,-.07,0),Vector3(.07,.10,.025),"SpoonWood",Color("a78955"));ladle.mount(spoon)
 flame=Node3D.new();flame.name="StoveFlame";flame.position=Vector3(-.94,1.13,-.60);add_child(flame)
 var fire=preload("res://scripts/mesh_craft.gd").new()
 for i in 8:fire.egg(Vector3(cos(i*TAU/8.)*.18,-.013,sin(i*TAU/8.)*.18),Vector3(.034,.075,.034),"GentleCookFire",Color("e9b66a"),Basis.IDENTITY,8)
 fire.mount(flame);flame.hide()
 prep=Node3D.new();prep.name="ActualPrepIngredients";add_child(prep);_ingredients();soup.hide();spoon.hide();simmering.hide();prep.hide()

func _ingredients():
 if not simmering:return
 for child in simmering.get_children():simmering.remove_child(child);child.queue_free()
 for child in prep.get_children():prep.remove_child(child);child.queue_free()
 var keys=Farm.kitchen_data.get("ingredients",{}).keys()
 var colors={"carrot":"dca05d","cabbage":"9ca66b","pumpkin":"d7ad65","tomato":"c76a51","corn":"e6c879","milk":"eee2be","fish":"abb8ab"}
 var failed=Farm.kitchen_data.get("recipe","")=="hodgepodge"
 soup.material_override.albedo_color=Color("867665") if failed else Color("cfaa67")
 if failed:
  var mosaic=preload("res://scripts/mesh_craft.gd").new();var palette=["81716b","8b8b69","b29a70","766c70","9b8064","647463"]
  for y in 6:
   for x in 6:
    var p=Vector3((x-2.5)*.055,.003,(y-2.5)*.055)
    if Vector2(p.x,p.z).length()<.21:mosaic.box(p,Vector3(.055,.013,.055),"FailedPixel_%d"%posmod(x*7+y*13,6),Color(palette[posmod(x*7+y*13,6)]))
  mosaic.mount(simmering)
 for i in (10 if not keys.is_empty() and not failed else 0):
  var key=keys[i%keys.size()] if not keys.is_empty() else "carrot"
  var food=_sphere(Vector3.ZERO,Vector3(.055,.025,.047),world.material("soup_"+key,Color(colors.get(key,"bfa47d"))))
  remove_child(food);simmering.add_child(food);food.position=Vector3(cos(i*2.399)*(.06+i*.011),.006,sin(i*2.399)*(.06+i*.011));food.set_meta("rest_y",.006)
 var c=preload("res://scripts/mesh_craft.gd").new()
 for i in keys.size():
  var key=keys[i];var p=Vector3(-.20+(i%3)*.14,1.157,-.56+(i/3)*.09)
  c.egg(p,Vector3(.10,.045,.09),"ActualPrep_"+key,Color(colors.get(key,"bfa47d")))
 c.mount(prep);parts.clear()

func _chimney():
 var c=preload("res://scripts/mesh_craft.gd").new()
 # Hollow chimney and open hood: no cap plane over the smoke outlet.
 for side in [-1.,1.]:
  c.box(Vector3(-1.+side*.125,2.37,-.65),Vector3(.045,1.03,.29),"KitchenFlue",Color("777d70"))
  c.box(Vector3(-1.,2.37,-.65+side*.125),Vector3(.205,1.03,.045),"KitchenFlue",Color("777d70"))
  c.box(Vector3(-1.+side*.15,2.90,-.65),Vector3(.06,.09,.36),"FlueRim",Color("a9a58f"))
  c.box(Vector3(-1.,2.90,-.65+side*.15),Vector3(.24,.09,.06),"FlueRim",Color("a9a58f"))
  c.box(Vector3(-1.+side*.23,1.92,-.65),Vector3(.05,.15,.51),"CookerHood",Color("b2ac95"))
  c.box(Vector3(-1.,1.92,-.65+side*.23),Vector3(.41,.15,.05),"CookerHood",Color("b2ac95"))
 c.box(Vector3(-1.,2.02,-.65),Vector3(.48,.055,.48),"CookerHood",Color("b2ac95"))
 c.box(Vector3(-1.,2.19,-.65),Vector3(.16,.025,.16),"FlueInterior",Color("303b35"))
 # Front edge and brass kickplate give the counter a deliberate finished profile.
 c.box(Vector3(0,1.064,-.10),Vector3(3.10,.034,.033),"CounterEdge",Color("d3c9ae"))
 c.box(Vector3(0,.16,-.17),Vector3(2.89,.085,.038),"CabinetToe",Color("6f7f69"))
 c.mount(self)
 chimney_smoke=GPUParticles3D.new();chimney_smoke.name="OpenChimneySmoke";chimney_smoke.position=Vector3(-1.,2.96,-.65);chimney_smoke.amount=14;chimney_smoke.lifetime=2.8;chimney_smoke.emitting=false
 var process=ParticleProcessMaterial.new();process.direction=Vector3(.2,1.,.07);process.spread=12.;process.initial_velocity_min=.18;process.initial_velocity_max=.32;process.gravity=Vector3(.018,.025,0);process.scale_min=.08;process.scale_max=.17
 var gradient=Gradient.new();gradient.set_color(0,Color(.85,.84,.77,.22));gradient.set_color(1,Color(.90,.89,.82,0.));var ramp=GradientTexture1D.new();ramp.gradient=gradient;process.color_ramp=ramp;chimney_smoke.process_material=process
 var puff=SphereMesh.new();puff.radius=.5;puff.height=1.;puff.radial_segments=8;puff.rings=4;var material=StandardMaterial3D.new();material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;material.vertex_color_use_as_albedo=true;material.albedo_color=Color(1,1,1,.5);material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;puff.material=material;chimney_smoke.draw_pass_1=puff;chimney_smoke.visibility_aabb=AABB(Vector3(-1,-1,-1),Vector3(2,4,2));add_child(chimney_smoke)

func _vessel(p: Vector3,r: float,h: float,m: Material):
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings=[Vector2(r*.73,0),Vector2(r*.92,.035),Vector2(r,h*.82),Vector2(r*1.03,h),Vector2(r*.91,h-.008),Vector2(r*.65,.04)]
 for j in rings.size()-1:
  for i in 24:
   var v=[]
   for cell in [[j,i],[j+1,i],[j+1,i+1],[j,i+1]]:
    var profile: Vector2=rings[cell[0]];var angle=cell[1]*TAU/24.;v.append(p+Vector3(cos(angle)*profile.x,profile.y,sin(angle)*profile.x))
   for k in [0,2,1,0,3,2]:st.add_vertex(v[k])
 st.generate_normals();return _part(st.commit(),Vector3.ZERO,m)
func _box(p: Vector3,s: Vector3,m: Material) -> MeshInstance3D:
 var mesh=BoxMesh.new();mesh.size=s;return _part(mesh,p,m)
func _cylinder(p: Vector3,r: float,h: float,m: Material) -> MeshInstance3D:
 var mesh=CylinderMesh.new();mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=h;mesh.radial_segments=16;return _part(mesh,p,m)
func _sphere(p: Vector3,s: Vector3,m: Material) -> MeshInstance3D:
 var mesh=SphereMesh.new();mesh.radius=.5;mesh.height=1.;mesh.radial_segments=12;mesh.rings=6;var n=_part(mesh,p,m);n.scale=s;return n
func _part(mesh: Mesh,p: Vector3,m: Material) -> MeshInstance3D:
 var n=MeshInstance3D.new();n.mesh=mesh;n.position=p;n.material_override=m;add_child(n);parts.append(n);return n
func _merge():
 var groups={}
 for n in parts:
  var key=n.material_override.get_instance_id()
  if not groups.has(key):groups[key]={"tool":SurfaceTool.new(),"material":n.material_override};groups[key]["tool"].begin(Mesh.PRIMITIVE_TRIANGLES)
  groups[key]["tool"].append_from(n.mesh,0,n.transform)
 for key in groups:
  var n=MeshInstance3D.new();n.mesh=groups[key]["tool"].commit();n.material_override=groups[key]["material"];add_child(n)
 for n in parts:remove_child(n);n.queue_free()
 parts.clear()
