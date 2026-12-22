extends RefCounted
## Three original game-only horizontal laps and a separate, adjustable reading rest.
## The rig only displays input. Abrasion, save receipts and grading are external.
const Craft=preload("res://scripts/mesh_craft.gd")
const PROCESS_POINT:=Vector3(-.170,.113,-.044)
const INSPECT_POINT:=Vector3(.248,.218,-.018)
const HALL_APPRAISAL_OFFSET:=.40
const INSPECT_NORMAL:=Vector3(0,.547,.837)
const INSPECT_BED_Y:=.084
const LAMP_LAYER:=1 << 18
const LAP_RADIUS:=.177
const CONTACT_TRAVEL:=.070
const CONTROL_HALF:=Vector3(.044,.033,.033)
const WALNUT:=Color("825a43")
const ENAMEL:=Color("51746a")
const INK:=Color("343e3e")
const BRASS:=Color("b68d53")
const IVORY:=Color("e8d8b6")
const FELT:=Color("4b655d")
const COARSE:=Color("596361")
const FINE:=Color("9d7955")
const POLISH:=Color("d6cbb6")
const CLAY:=Color("ae7159")
const PLACES:Dictionary={
 "FacePrev":Vector3(-.334,.073,.316),"FaceNext":Vector3(-.228,.073,.316),
 "PiecePrev":Vector3(-.115,.073,.316),"PieceNext":Vector3(-.009,.073,.316),
 "Prepare":Vector3(.113,.073,.316),"Feed":Vector3(.235,.073,.316),"Lamp":Vector3(.351,.073,.316),
 "Inspect":Vector3(.105,.060,.413),"Exit":Vector3(.263,.060,.413)}
const NAMES:Dictionary={"FacePrev":"上面","FaceNext":"下面","PiecePrev":"上件","PieceNext":"下件",
 "Prepare":"换盘","Feed":"按磨","Lamp":"掠光","Inspect":"鉴定","Exit":"离台"}
const STAGE_NAMES:Dictionary={"coarse":"粗磨盘","fine":"细磨盘","polish":"抛光盘","inspect":"掠光鉴定","complete":"加工完成"}

static func _node(parent:Node3D,name_:String,at:Vector3=Vector3.ZERO)->Node3D:
 var n:=Node3D.new()
 n.name=name_
 n.position=at
 parent.add_child(n)
 return n

static func _box(c,p:Vector3,size:Vector3,key:String,col:Color,lean:float=0.)->void:
 var mesh:=BoxMesh.new()
 mesh.size=size
 c.add(mesh,Transform3D(Basis(Vector3.RIGHT,lean),p),key,col)

static func _rod(c,a:Vector3,b:Vector3,r:float,key:String,col:Color,radial:int=8,top:float=-1.)->void:
 var delta:=b-a
 if delta.length_squared()<.00000001:return
 var mesh:=CylinderMesh.new()
 mesh.bottom_radius=r
 mesh.top_radius=r if top<0. else top
 mesh.height=delta.length()
 mesh.radial_segments=radial
 mesh.rings=0
 c.add(mesh,Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized())),(a+b)*.5),key,col)

static func _mat(col:Color,roughness:float,metal:float=0.)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=col
 m.roughness=roughness
 m.metallic=metal
 return m

static func _label(parent:Node3D,key:String,word:String,at:Vector3,scale_:float,lean:float)->Label3D:
 var label:=Label3D.new()
 label.name=key
 label.text=word
 label.font=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
 label.font_size=28
 label.outline_size=0
 label.pixel_size=scale_
 label.modulate=INK
 label.position=at
 label.rotation.x=lean
 label.double_sided=false
 parent.add_child(label)
 return label

const LIGHT_PLACES:Dictionary={"Coarse":Vector3(-.288,.073,.316),"Fine":Vector3(-.140,.073,.316),
 "Polish":Vector3(.008,.073,.316),"Lamp":Vector3(.16,.073,.316),"Mode":Vector3(.309,.073,.316),
 "Inspect":Vector3(.105,.060,.413),"Exit":Vector3(.263,.060,.413)}
const LIGHT_NAMES:Dictionary={"Coarse":"粗磨","Fine":"细磨","Polish":"抛光","Lamp":"掠光","Mode":"专业","Inspect":"鉴定","Exit":"离台"}

static func _controls(rig:Node3D,simple:bool)->void:
 var controls:=_node(rig,"GuidedControls" if simple else "Controls")
 var places:Dictionary=LIGHT_PLACES if simple else PLACES
 var names:Dictionary=LIGHT_NAMES if simple else NAMES
 var found:Dictionary={}
 var c=Craft.new()
 for key:String in places:
  var anchor:=_node(controls,key,places[key])
  anchor.set_meta("j4_finish_action",key)
  anchor.set_meta("j3_saw_action",key)
  var wide:=simple and key not in ["Inspect","Exit"]
  var half:=Vector3(.063,.026,.034) if wide else CONTROL_HALF
  anchor.set_meta("j4_finish_hit_half",half)
  anchor.set_meta("j3_saw_hit_half",half)
  found[key]=anchor
  var at:Vector3=places[key]
  var color:Color=CLAY if key=="Feed" else (BRASS if key in ["Prepare","Inspect"] else IVORY)
  _box(c,at-Vector3(0,.014,0),Vector3(.120 if wide else .078,.022,.059),"Trim",BRASS)
  _box(c,at-Vector3(0,.004,0),Vector3(.110 if wide else .069,.011,.052),"Trim" if color==BRASS else "Key"+color.to_html(false),color)
  var cap:=_label(anchor,"CapLegend",names[key],Vector3.UP*.0045,.00088 if wide else .00075,-PI*.5)
  if key in ["Feed","Inspect","Prepare"]:cap.modulate=Color("ffedc7")
 if simple:
  # One enamel indicator moves to the next real receipt; never an overlay or a fake progress bar.
  var tab:=MeshInstance3D.new();tab.name="CurrentPassTab"
  var form:=BoxMesh.new();form.size=Vector3(.061,.0025,.0065)
  tab.mesh=form;tab.material_override=_mat(Color("27584d"),.53,.03);controls.add_child(tab)
 c.mount(controls,{"Trim":_mat(BRASS,.42,.48)})
 controls.set_meta("anchors",found)
 rig.set_meta("controls",found)

static func set_guided(rig:Node3D,simple:bool)->void:
 var selected:="GuidedControls" if simple else "Controls"
 if not rig.has_node(selected):
  var old:=rig.get_node_or_null("Controls" if simple else "GuidedControls")
  if is_instance_valid(old):rig.remove_child(old);old.queue_free()
  _controls(rig,simple)

static func _ring(c,at:Vector3,rad:float,width:float,key:String,col:Color,count:int=28)->void:
 # Continuous gasket/groove tube, not a pile of capped miniature cylinders.
 # Five profile sides are enough on these narrow rim details.
 var ring:=SurfaceTool.new()
 ring.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in count:
  var angle_a:=TAU*float(i)/float(count)
  var angle_b:=TAU*float(i+1)/float(count)
  var da:=Vector3(cos(angle_a),0,sin(angle_a))
  var db:=Vector3(cos(angle_b),0,sin(angle_b))
  for j in 5:
   var s:=TAU*float(j)/5.
   var t:=TAU*float(j+1)/5.
   var normals:=[da*cos(s)+Vector3.UP*sin(s),db*cos(s)+Vector3.UP*sin(s),
     db*cos(t)+Vector3.UP*sin(t),da*cos(t)+Vector3.UP*sin(t)]
   var points:=[at+da*rad+normals[0]*width,at+db*rad+normals[1]*width,
     at+db*rad+normals[2]*width,at+da*rad+normals[3]*width]
   for f:Array in [[0,1,2],[0,2,3]]:
    var a_idx:int=f[0]
    var b_idx:int=f[1]
    var c_idx:int=f[2]
    var a:Vector3=points[a_idx]
    var b:Vector3=points[b_idx]
    var d:Vector3=points[c_idx]
    if (d-a).cross(b-a).dot(normals[a_idx])<0.:
     var old:=b_idx;b_idx=c_idx;c_idx=old
    for index:int in [a_idx,b_idx,c_idx]:
     ring.set_normal(normals[index]);ring.add_vertex(points[index])
 ring.index()
 c.add(ring.commit(),Transform3D.IDENTITY,key,col)

static func _machine(rig:Node3D,guided:bool,offset:float)->void:
 var p=Craft.new()
 for x in [-.343,.343]:
  for z in [-.206,.223]:
   _box(p,Vector3(x,.008,z),Vector3(.052,.016,.045),"Graphite",INK)
 _box(p,Vector3(0,.024,.010),Vector3(.790,.027,.547),"Walnut",WALNUT)
 _box(p,Vector3(0,.042,.026),Vector3(.758,.014,.514),"Walnut",WALNUT)
 _box(p,Vector3(0,.042,.312),Vector3(.802,.048,.122),"Enamel",ENAMEL,-.09)
 _box(p,Vector3(.189,.027,.409),Vector3(.284,.030,.087),"Walnut",WALNUT)
 var axis:=Vector3(PROCESS_POINT.x,0,PROCESS_POINT.z)
 _rod(p,axis+Vector3.UP*.047,axis+Vector3.UP*.077,.192,"Enamel",ENAMEL,32,.198)
 _rod(p,axis+Vector3.UP*.076,axis+Vector3.UP*.082,.195,"CatchBasin",INK,32)
 _ring(p,axis+Vector3.UP*.097,.198,.008,"Enamel",ENAMEL,28)
 _ring(p,axis+Vector3.UP*.104,.200,.0035,"Trim",BRASS,28)
 # Small engraved position ticks stay on the catch basin, not the working disc.
 for i in 11:
  var a:=.10+2.94*float(i)/10.
  var d:=Vector3(cos(a),0,sin(a))
  var inner:float=.193 if i%5==0 else .199
  _rod(p,axis+Vector3.UP*.111+d*inner,axis+Vector3.UP*.111+d*.207,.0016,"Trim",BRASS,5)
 _box(p,Vector3(.244+offset,.060,-.025),Vector3(.279,.023,.252),"Enamel",ENAMEL)
 _rod(p,Vector3(.244+offset,.070,-.025),Vector3(.244+offset,.085,-.025),.111,"Graphite",INK,24)
 _box(p,Vector3(.237+offset,.068,.168),Vector3(.207,.014,.060),"Trim",BRASS,-.09)
 _label(rig,"ToolReceipt","粗磨盘",Vector3(.237+offset,.077,.165),.00095,-PI*.47)
 _controls(rig,guided)
 p.mount(rig,{"Trim":_mat(BRASS,.42,.48),"Enamel":_mat(ENAMEL,.42,.18),"CatchBasin":_mat(INK,.66,.24)})

static func _disc(hub:Node3D,key:String)->Node3D:
 var disk:=_node(hub,key)
 var p=Craft.new()
 var color:Color=COARSE if key=="coarse" else (FINE if key=="fine" else POLISH)
 var metal:float=.30 if key=="fine" else (.1 if key=="coarse" else 0.)
 var thickness:float=.025 if key=="coarse" else (.014 if key=="fine" else .020)
 _rod(p,Vector3.DOWN*thickness,Vector3.DOWN*.003,LAP_RADIUS,"LapCarrier",color.darkened(.30),32)
 _rod(p,Vector3.DOWN*.006,Vector3.ZERO,LAP_RADIUS-.004,"WorkingFace",color,36,LAP_RADIUS-.008)
 if key=="coarse":
  # Dark slate grinding segments with a grit pattern distributed over the flat plane.
  for i in 22:
   var a:=TAU*float(i)/22.
   var axis:=Vector3(cos(a),0,sin(a))
   _rod(p,axis*.044+Vector3.UP*.0004,axis*.161+Vector3.UP*.0004,.00070,"CoarseFlutes",color.lightened(.21),5)
  for i in 42:
   var a:=float(i)*2.399963
   var x:=.027+.11*sqrt(float(i)/41.)
   var at:=Vector3(cos(a)*x,.00035,sin(a)*x)
   _box(p,at,Vector3(.0026+float(i%3)*.0007,.0006,.0024),"Aggregate",color.darkened(.32))
 elif key=="fine":
  # Fine copper-colored lap with detailed concentric machining marks.
  for i in 4:
   _ring(p,Vector3.UP*.0003,.102+float(i)*.018,.00079,"FineGrooves",color.lightened(.26),18)
 else:
  # Compressible felt bevel with a radial fibre stipple, not metal painted white.
  _ring(p,Vector3.DOWN*.006,.171,.003,"SoftRim",color.darkened(.20),24)
  for i in 60:
   var a:=float(i)*2.399963
   var rad:=.012+.147*sqrt(float(i)/59.)
   var at:=Vector3(cos(a)*rad,.00022,sin(a)*rad)
   _box(p,at,Vector3(.002,.00045,.0035),"Fibre",color.lightened(.18))
 p.mount(disk,{"WorkingFace":_mat(color,.90 if key=="coarse" else (.57 if key=="fine" else 1.),metal)})
 return disk

static func _rest(rig:Node3D)->void:
 var rest:=_node(rig,"InspectionTurntable",Vector3(INSPECT_POINT.x,INSPECT_BED_Y,INSPECT_POINT.z))
 var c=Craft.new()
 _rod(c,Vector3.DOWN*.019,Vector3.DOWN*.003,.105,"TurntableBrass",BRASS,24,.108)
 _rod(c,Vector3.DOWN*.004,Vector3.ZERO,.102,"Pad",FELT,24)
 for j in 12:
  var a:=TAU*float(j)/12.
  var off:=Vector3(cos(a),0,sin(a))
  _rod(c,off*.099+Vector3.DOWN*.006,off*.107+Vector3.DOWN*.006,.0014,"Tick",IVORY,5)
 c.mount(rest,{"TurntableBrass":_mat(BRASS,.40,.48)})
 var riser:=_node(rig,"RestRiser",Vector3(INSPECT_POINT.x,.069,INSPECT_POINT.z))
 var support=Craft.new()
 _rod(support,Vector3.ZERO,Vector3.UP,.031,"TurntableBrass",BRASS,12)
 support.mount(riser,{"TurntableBrass":_mat(BRASS,.41,.44)})
 riser.scale.y=INSPECT_BED_Y-.069

static func _lamp(rig:Node3D)->void:
 # Place the raking source in the front hemisphere of the original facet,
 # opposite the standard camera across its outward-normal bisector.
 var light_origin:=Vector3(.349,.449,.237)
 var stand:=_node(rig,"RakingFixture")
 var c=Craft.new()
 # Rear-mounted goose-neck: leave the whole front of the sample clear,
 # even when examining a wide face. Preserve emitter location and incidence.
 var foot:=Vector3(.357,.054,-.177)
 var elbow:=Vector3(.369,.466,-.168)
 _box(c,foot,Vector3(.067,.020,.076),"Enamel",ENAMEL)
 _rod(c,foot+Vector3.UP*.009,elbow,.012,"Link",BRASS,9)
 _rod(c,elbow,light_origin,.010,"Link",BRASS,9)
 c.mount(stand,{"Link":_mat(BRASS,.39,.42)})
 var head:=_node(stand,"ShadePivot",light_origin)
 var dome=Craft.new()
 _rod(dome,Vector3(0,0,.058),Vector3(0,0,.007),.022,"Enamel",ENAMEL,14,.052)
 _rod(dome,Vector3(0,0,.004),Vector3(0,0,.007),.044,"Diffuser",IVORY,16)
 var diffuser:=_mat(IVORY,.49)
 dome.mount(head,{"Diffuser":diffuser,"Enamel":_mat(ENAMEL,.38,.15)})
 var beam:=SpotLight3D.new()
 beam.name="RakingLamp"
 beam.position=Vector3(0,0,-.002)
 beam.light_color=Color("fff4de")
 beam.light_energy=.88
 beam.light_specular=.85
 beam.light_indirect_energy=0.
 beam.light_volumetric_fog_energy=0.
 beam.light_bake_mode=Light3D.BAKE_DISABLED
 beam.light_cull_mask=LAMP_LAYER
 beam.shadow_enabled=false
 beam.spot_range=.52
 beam.spot_angle=27.
 beam.spot_angle_attenuation=.85
 beam.visible=false
 head.add_child(beam)
 rig.set_meta("lamp_diffuser",diffuser)
 _aim_lamp(rig,INSPECT_POINT)

static func _aim_lamp(rig:Node3D,face_in_rig:Vector3)->void:
 var head:=rig.get_node("RakingFixture/ShadePivot") as Node3D
 var n:=face_in_rig-head.position-(head.get_parent() as Node3D).position
 if n.length_squared()>.00001 and absf(n.normalized().dot(Vector3.UP))<.9999:
  head.basis=Basis.looking_at(n,Vector3.UP)

static func _carriage(rig:Node3D)->void:
 # This mechanical feed accompanies the active specimen's location. Set up
 # behind the disc rather than floating over or cutting through the gemstone.
 var v:=_node(rig,"FeedRail",Vector3(PROCESS_POINT.x,.079,-.238))
 var rail=Craft.new()
 for dz in [-.013,.013]:
  _rod(rail,Vector3(-.149,0,dz),Vector3(.149,0,dz),.005,"Rails",BRASS,8)
 for x in [-.14,.14]:
  _box(rail,Vector3(x,-.009,0),Vector3(.028,.024,.047),"Enamel",ENAMEL)
 rail.mount(v,{"Rails":_mat(BRASS,.42,.44)})
 var carriage:=_node(v,"FeedCarriage")
 var slide=Craft.new()
 _box(slide,Vector3(0,.004,0),Vector3(.063,.020,.052),"Enamel",ENAMEL)
 _rod(slide,Vector3(0,.011,0),Vector3(0,.055,.012),.011,"Rails",BRASS,8)
 _box(slide,Vector3(0,.057,.014),Vector3(.055,.019,.027),"Porcelain",IVORY)
 slide.mount(carriage,{"Rails":_mat(BRASS,.43,.39)})

static func mount(parent:Node3D,guided:bool=false,offset:float=0.)->Node3D:
 var rig:=_node(parent,"FinishingRig")
 rig.set_meta("loupe_offset",offset)
 _machine(rig,guided,offset)
 var hub:=_node(rig,"LapRotor",PROCESS_POINT)
 for key in ["coarse","fine","polish"]:_disc(hub,key)
 _rest(rig)
 _lamp(rig)
 for key in ["InspectionTurntable","RestRiser","RakingFixture"]:
  (rig.get_node(key) as Node3D).position.x+=offset
 _aim_lamp(rig,inspect_local(rig))
 _carriage(rig)
 set_stage(rig,"coarse")
 set_progress(rig,0.,false)
 set_inspect(rig,false)
 return rig

static func marker(rig:Node3D,key:String)->Vector3:
 var found:Dictionary=rig.get_meta("controls",{})
 var control:=found.get(key) as Node3D
 return control.global_position if is_instance_valid(control) else rig.global_position

static func mount_point(rig:Node3D)->Vector3:
 return rig.to_global(PROCESS_POINT)

static func inspect_local(rig:Node3D)->Vector3:
 return INSPECT_POINT+Vector3.RIGHT*float(rig.get_meta("loupe_offset",0.))

static func inspect_point(rig:Node3D)->Vector3:
 return rig.to_global(inspect_local(rig))

static func inspect_normal(rig:Node3D)->Vector3:
 return (rig.global_basis*INSPECT_NORMAL).normalized()

static func set_stage(rig:Node3D,stage:String)->void:
 var hub:=rig.get_node("LapRotor") as Node3D
 var mode:String=stage if stage in ["coarse","fine","polish"] else "polish"
 for disk:Node3D in hub.get_children():disk.visible=str(disk.name)==mode
 (rig.get_node("ToolReceipt") as Label3D).text=STAGE_NAMES.get(stage,"粗磨盘")
 rig.set_meta("finish_stage",stage)
 var guide:=rig.get_node_or_null("GuidedControls") as Node3D
 if is_instance_valid(guide):
  var tab:=guide.get_node("CurrentPassTab") as MeshInstance3D
  var action:=stage.capitalize() if stage in ["coarse","fine","polish"] else "Inspect"
  tab.visible=stage!="complete"
  tab.position=Vector3(LIGHT_PLACES[action])+Vector3(0,.004,.020)

static func set_progress(rig:Node3D,progress:float,pressed:bool,world_point:Vector3=Vector3.INF)->void:
 var t:=clampf(progress,0.,1.)
 var hub:=rig.get_node("LapRotor") as Node3D
 hub.rotation.y=t*TAU*2.30 if DisplayServer.accessibility_should_reduce_animation()!=1 else 0.
 var hand:=rig.get_node("FeedRail/FeedCarriage") as Node3D
 var local:=rig.to_local(world_point) if world_point.is_finite() else PROCESS_POINT
 var slide:=clampf(local.x-PROCESS_POINT.x,-CONTACT_TRAVEL,CONTACT_TRAVEL)
 hand.position=Vector3(slide,.0,-.006 if pressed else 0.)
 rig.set_meta("finish_contact_active",pressed)

static func set_inspect(rig:Node3D,enabled:bool)->void:
 var light:=rig.get_node("RakingFixture/ShadePivot/RakingLamp") as SpotLight3D
 light.visible=enabled
 var diffuser:=rig.get_meta("lamp_diffuser") as StandardMaterial3D
 if diffuser:
  diffuser.emission=Color("ffedd4")
  diffuser.emission_energy_multiplier=.45
  diffuser.emission_enabled=enabled

static func set_sample_rest(rig:Node3D,bottom_y:float,face_center:Vector3,turn:float=0.)->void:
 # Arguments are rig-local: lift the real pad to the piece's lowest point,
 # moving the visible telescoping riser and aiming at the actual facet center.
 var rest:=rig.get_node("InspectionTurntable") as Node3D
 rest.position.y=clampf(bottom_y,INSPECT_BED_Y,.175)
 rest.rotation.y=turn
 var riser:=rig.get_node("RestRiser") as Node3D
 riser.scale.y=rest.position.y-.069
 _aim_lamp(rig,face_center)

static func set_pose(rig:Node3D,stage:String,progress:float,locked:bool,lamp:bool,
  contact:Vector3=PROCESS_POINT,_normal:Vector3=Vector3.UP)->void:
 set_stage(rig,stage)
 set_progress(rig,progress,locked,rig.to_global(contact))
 set_inspect(rig,lamp)
