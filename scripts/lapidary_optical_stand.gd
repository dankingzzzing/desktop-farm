extends RefCounted
## Original bench-scale comparison instrument, separate from either stock or the cutting saw.
## No floor collision, pointer handling, or save/stock changes.
## The rear lamp illuminates only the optical witness display layer, not the room.
const Craft = preload("res://scripts/mesh_craft.gd")
const SAMPLE_SUPPORT := Vector3(0,.058,.064)
const APERTURE := Vector3(0,.152,-.023)
const SAMPLE_SWITCH := Vector3(-.132,.070,.172)
const LAMP_SWITCH := Vector3(.132,.070,.172)
const SPECIMEN_LIGHT_LAYER := 1 << 19
const VIEW_NORMAL := Vector3(0,.23,.973)
const WALNUT := Color("865942")
const FELT := Color("3e5954")
const ENAMEL := Color("435c59")
const IRON := Color("313d3d")
const BRASS := Color("bb975e")
const CERAMIC := Color("d7cbb7")

static func _box(c,at:Vector3,size:Vector3,label_:String,tint:Color,lean:float=0.)->void:
 var mesh := BoxMesh.new()
 mesh.size = size
 c.add(mesh,Transform3D(Basis(Vector3.RIGHT,lean),at),label_,tint)

static func _rod(c,a:Vector3,b:Vector3,radius:float,label_:String,tint:Color,top:float,segments:int)->void:
 var delta:=b-a
 if delta.length_squared()<.00000001:return
 var mesh:=CylinderMesh.new()
 mesh.bottom_radius=radius
 mesh.top_radius=radius if top<0. else top
 mesh.height=delta.length()
 mesh.radial_segments=segments
 mesh.rings=0
 c.add(mesh,Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized())),(a+b)*.5),label_,tint)

static func _material(tint:Color,rough:float,metal:float=0.)->StandardMaterial3D:
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=tint
 mat.roughness=rough
 mat.metallic=metal
 return mat

static func _marker(stand:Node3D,key:String,at:Vector3)->void:
 var mark:=Marker3D.new()
 mark.name=key
 mark.position=at
 stand.add_child(mark)

static func install(station:Node3D,floor_at:Vector3)->Node3D:
 var stand:=Node3D.new()
 stand.name="OpticalWitnessStand"
 station.add_child(stand)
 stand.position=floor_at
 var c=Craft.new()
 # Low wood plinth, dark feet, and a slanted enamel apron instead of another UI panel.
 for x in [-.158,.158]:
  for z in [-.117,.107]:
   _box(c,Vector3(x,.009,z),Vector3(.054,.018,.050),"Gasket",IRON)
 _box(c,Vector3(0,.029,-.014),Vector3(.436,.025,.293),"WalnutPlinth",WALNUT)
 _box(c,Vector3(0,.044,-.014),Vector3(.421,.010,.275),"WalnutPlinth",WALNUT)
 _box(c,Vector3(0,.049,.126),Vector3(.406,.037,.062),"EnamelHousing",ENAMEL,-.21)

 # Felt sled is mechanically separate from the illumination hood, leaving an open
 # channel around the specimen (inspectable even when the lamp is off).
 _box(c,Vector3(0,.050,.064),Vector3(.248,.008,.130),"Gasket",IRON)
 _box(c,Vector3(0,.056,.064),Vector3(.238,.004,.120),"FeltCradle",FELT)
 for x in [-.137,.137]:
  _box(c,Vector3(x,.054,.059),Vector3(.015,.012,.142),"WalnutPlinth",WALNUT)
  _rod(c,Vector3(x,.060,-.011),Vector3(x,.060,.121),.004,"BrassEdge",BRASS,-1.,5)

 # Ceramic disc recessed in a short, dark hood; the lip is truly open, not an
 # unbroken cylinder pretending to expose a lamp. Brass pivot floats on twin arms.
 var n:=VIEW_NORMAL.normalized()
 var r:=Vector3.RIGHT
 var u:=n.cross(r)
 var back:=APERTURE-n*.045
 _rod(c,back-n*.034,back,.082,"EnamelHousing",ENAMEL,.090,16)
 for s in [-1.,1.]:
  var x:float=.116*s
  _box(c,Vector3(x,.058,-.102),Vector3(.060,.019,.119),"EnamelHousing",ENAMEL)
  _rod(c,Vector3(x,.065,-.116),Vector3(x,.150,-.087),.013,"EnamelHousing",ENAMEL,-1.,8)
  var axle:=Vector3(x,.15,-.087)
  _rod(c,axle-r*.018,axle+r*.018,.019,"BrassEdge",BRASS,-1.,10)
 for i in 14:
  var a:=TAU*float(i)/14.
  var b:=TAU*float(i+1)/14.
  var p:=r*cos(a)+u*sin(a)
  var q:=r*cos(b)+u*sin(b)
  var t:=(p+q).normalized()
  _rod(c,back+p*.089,back+q*.089,.012,"EnamelHousing",ENAMEL,-1.,6)
  _rod(c,back+t*.091,APERTURE+t*.091,.011,"EnamelHousing",ENAMEL,-1.,5)
  _rod(c,APERTURE+p*.089,APERTURE+q*.089,.006,"BrassEdge",BRASS,-1.,6)
 _rod(c,APERTURE-n*.011,APERTURE-n*.006,.077,"Diffuser",CERAMIC,-1.,16)

 # Both knobs sit on the front lip and have distinct height profiles/icons.
 # Markers are located on the physical caps and use the same space as input.
 var knob_facing:=Vector3(0,.43,.90).normalized()
 for center:Vector3 in [SAMPLE_SWITCH,LAMP_SWITCH]:
  _rod(c,center-knob_facing*.018,center-knob_facing*.004,.035,"BrassEdge",BRASS,-1.,12)
  _rod(c,center-knob_facing*.008,center,.028,"SwitchPorcelain",CERAMIC,-1.,12)
 var emblem_at:=SAMPLE_SWITCH+knob_facing*.001
 var v:=knob_facing.cross(r)
 var rhombus:=[emblem_at+r*.012,emblem_at+v*.014,emblem_at-r*.012,emblem_at-v*.014]
 for i in 4:
  _rod(c,rhombus[i],rhombus[(i+1)%4],.002,"Gasket",IRON,-1.,5)
 _rod(c,LAMP_SWITCH,LAMP_SWITCH+knob_facing*.001,.012,"StatusLens",Color("8f9177"),-1.,12)

 var bulb:=_material(CERAMIC,.48)
 var pilot:=_material(Color("959783"),.37)
 c.mount(stand,{"BrassEdge":_material(BRASS,.40,.50),"EnamelHousing":_material(ENAMEL,.38,.16),
    "Diffuser":bulb,"StatusLens":pilot})
 stand.set_meta("diffuser_material",bulb)
 stand.set_meta("pilot_material",pilot)
 _marker(stand,"SampleSupport",SAMPLE_SUPPORT)
 _marker(stand,"Aperture",APERTURE)
 _marker(stand,"SampleSwitch",SAMPLE_SWITCH)
 _marker(stand,"LampSwitch",LAMP_SWITCH)
 var lamp:=SpotLight3D.new()
 lamp.name="SpecimenBacklight"
 lamp.light_color=Color("fff3dc")
 lamp.light_energy=.80
 lamp.light_specular=0.
 lamp.light_indirect_energy=0.
 lamp.light_volumetric_fog_energy=0.
 lamp.light_bake_mode=Light3D.BAKE_DISABLED
 lamp.light_cull_mask=SPECIMEN_LIGHT_LAYER
 lamp.shadow_enabled=false
 lamp.spot_range=.30
 lamp.spot_attenuation=.97
 lamp.spot_angle=30.
 lamp.spot_angle_attenuation=1.25
 lamp.visible=false
 lamp.position=APERTURE+n*.004
 lamp.basis=Basis.looking_at(n,Vector3.UP)
 stand.add_child(lamp)
 set_lit(stand,false)
 return stand

static func sample_anchor(stand:Node3D)->Vector3:
 return stand.to_global(SAMPLE_SUPPORT)

static func aperture(stand:Node3D)->Vector3:
 return stand.to_global(APERTURE)

static func sample_point(stand:Node3D)->Vector3:
 return stand.to_global(SAMPLE_SWITCH)

static func switch_point(stand:Node3D)->Vector3:
 return stand.to_global(LAMP_SWITCH)

static func set_lit(stand:Node3D,lit:bool)->void:
 if not is_instance_valid(stand):return
 var lamp:=stand.get_node_or_null("SpecimenBacklight") as SpotLight3D
 if lamp:lamp.visible=lit
 var diffuser:=stand.get_meta("diffuser_material") as StandardMaterial3D
 var pilot:=stand.get_meta("pilot_material") as StandardMaterial3D
 if diffuser:
  diffuser.emission=Color("fff1d8")
  diffuser.emission_energy_multiplier=.52
  diffuser.emission_enabled=lit
 if pilot:
  pilot.emission=Color("f1bd70")
  pilot.emission_energy_multiplier=.65
  pilot.emission_enabled=lit
