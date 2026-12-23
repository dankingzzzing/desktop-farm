extends RefCounted
## Shallow counter case around the actual offered specimen. No independent
## random generator, new inventory or grades: only the public stock offer.
const Craft=preload("res://scripts/mesh_craft.gd")
const Jade=preload("res://scripts/lapidary_jade_recipe.gd")
const Domain=preload("res://scripts/lapidary_domain.gd")
const Stage=preload("res://scripts/lapidary_market_intake_rig.gd")
const OAK=Color("89684e")
const LIP=Color("bda078")
const LINEN=Color("b9ae96")
const MOSS=Color("4e675c")
const INK=Color("33483d")
const SPOT_MASK:=1<<17
const PIVOT:=Vector3(-.054,.074,-.038)
static func material(col:Color,r:float,metal:float=0.)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=col;m.roughness=r;m.metallic=metal;return m
static func mount(host:Node3D,at:Vector3)->Node3D:
 var root:=Node3D.new();root.name="RawDisplayCase";host.add_child(root);root.position=at
 var c=Craft.new()
 # The hood opens towards the customer. No pane or lamp blocks the action side.
 c.box(Vector3(0,.016,-.046),Vector3(.85,.032,.51),"Oak",OAK)
 c.box(Vector3(0,.037,-.046),Vector3(.806,.010,.475),"Linen",LINEN)
 c.rod(PIVOT-Vector3.UP*.034,PIVOT-Vector3.UP*.008,.160,"Brass",LIP,.151,24)
 c.rod(PIVOT-Vector3.UP*.008,PIVOT,.146,"Pad",MOSS,.147,24)
 var g=Craft.new()
 g.box(Vector3(0,.219,-.266),Vector3(.81,.37,.004),"Glass",Color.WHITE)
 for x:float in [-.408,.408]:
  g.box(Vector3(x,.159,-.041),Vector3(.004,.244,.447),"Glass",Color.WHITE)
  c.rod(Vector3(x,.038,-.267),Vector3(x,.41,-.267),.009,"Brass",LIP,-1.,8)
  c.rod(Vector3(x,.04,.183),Vector3(x,.281,.183),.006,"Brass",LIP,-1.,7)
  c.rod(Vector3(x,.280,.185),Vector3(x,.280,-.263),.005,"Brass",LIP,-1.,7)
 c.rod(Vector3(-.414,.406,-.267),Vector3(.414,.406,-.267),.011,"Brass",LIP,-1.,8)
 # An articulated downlight aimed at this stone only.
 var stem:=Vector3(-.351,.394,-.252);var hood:=Vector3(-.301,.380,-.096)
 c.rod(stem,hood,.009,"Brass",LIP,-1.,8)
 var aim:=PIVOT+Vector3.UP*.055;var axis:=hood.direction_to(aim)
 c.rod(hood,hood+axis*.035,.020,"Shade",MOSS,.052,14)
 c.rod(hood+axis*.034,hood+axis*.038,.047,"Diffuser",Color("ffcfa0"),-1.,14)
 var dmat:=material(Color("f3d8b5"),.66);dmat.emission_enabled=true;dmat.emission=Color("efc697");dmat.emission_energy_multiplier=.27
 c.mount(root,{"Brass":material(LIP,.40,.52),"Diffuser":dmat})
 var gl:=material(Color(.82,.93,.91,.076),.18,.06);gl.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;gl.cull_mode=BaseMaterial3D.CULL_BACK
 g.mount(root,{"Glass":gl})
 var spot:=SpotLight3D.new();spot.name="CabinetLamp";root.add_child(spot);spot.position=hood+axis*.041
 spot.basis=Basis.looking_at(axis,Vector3.UP);spot.spot_range=.64;spot.spot_angle=39.;spot.light_energy=.95;spot.light_specular=.40
 spot.light_color=Color("fff0d7");spot.light_cull_mask=SPOT_MASK;spot.shadow_enabled=false
 var tag:=Node3D.new();tag.name="TicketStand";root.add_child(tag);tag.position=Vector3(.255,.066,.128);tag.rotation.x=-.60
 var t=Craft.new();t.box(Vector3(0,0,0),Vector3(.239,.109,.008),"Ticket",Color("eedfc3"));t.mount(tag)
 Stage.label(tag,"Quote","",Vector3(0,0,.005),28,.00089,INK)
 var mesh:=MeshInstance3D.new();mesh.name="OfferedSpecimen";mesh.layers|=SPOT_MASK;root.add_child(mesh)
 return root

static func sync(root:Node3D,offer:Dictionary)->void:
 var id:=str(offer.get("id",""));var seed:=int(offer.get("seed",-1));var v:=int(offer.get("version",1));var lot:=str(offer.get("lot","dew"))
 var sample:=root.get_node("OfferedSpecimen") as MeshInstance3D
 var cap:=root.get_node("TicketStand/Quote") as Label3D
 if id.is_empty() or seed<1 or v<2:
  cap.text="当前在加工\n本席无新料";sample.visible=false
  sample.mesh=null;sample.material_override=null;sample.set_meta("specimen_id","")
  return
 cap.text="%s · %d 金币\n未鉴定"%[Domain.LOTS[lot].name,int(offer.price)]
 if sample.get_meta("specimen_id","")==id and int(sample.get_meta("specimen_seed",-1))==seed and int(sample.get_meta("generator",-1))==v:return
 var shape:=Jade.profile(seed,lot,v)
 sample.mesh=Jade.mesh(shape);sample.material_override=Jade.material(shape,0)
 sample.position=PIVOT-Vector3.UP*sample.mesh.get_aabb().position.y
 sample.set_meta("specimen_id",id);sample.set_meta("specimen_seed",seed);sample.set_meta("generator",v);sample.visible=true

