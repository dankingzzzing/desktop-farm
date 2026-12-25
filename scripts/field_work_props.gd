extends Node3D

## Camera-side props only. No input, inventory, save, timer or gameplay callbacks.
## Spatial grit is emitted from the tool lip once and travels to the actual bed.
const Craft=preload("res://scripts/mesh_craft.gd")
const Crops=preload("res://scripts/crop_meshes.gd")
const WEED=preload("res://assets/environment/field_weed.glb")
const BUG=preload("res://assets/environment/field_beetle.glb")
const OCHRE:=Color("b77743")
const CANVAS:=Color("edd1a1")
const GREEN:=Color("466e57")
const METAL:=Color("799d9a")
const RIM:=Color("c3c8ab")
const BARK:=Color("775642")
const BEADS:=9

var mode:=""
var _models:Dictionary={}
var _tool:Node3D
var _held:Node3D
var _soil:Node3D
var _cargo:Node3D
var _label:MeshInstance3D
var _flecks:MultiMeshInstance3D
var _starts:=PackedVector3Array()
var _land:=PackedVector3Array()
var _emitted:=0
var _tip:=Vector3.ZERO
var _goal:=Vector3.ZERO
var _start_position:=Vector3.ZERO
var _confirmed:=false
var _cargo_identity:=""

func _init()->void:
 name="FarmHandTools"
 hide()
 _starts.resize(BEADS)
 _land.resize(BEADS)

func prepare(camera:Camera3D,verb:String,point:Vector3,origin:Vector3)->void:
 if not get_parent():camera.add_child(self)
 elif get_parent()!=camera:reparent(camera,false)
 reset()
 mode=verb
 _goal=point
 _start_position=origin
 if not _models.has(verb):_build(verb)
 _tool=_models[verb]
 _tool.show()
 if verb in ["seed","compost"]:_init_flecks()

func seed_colour(color:Color)->void:
 if mode=="seed" and is_instance_valid(_label):
  (_label.material_override as StandardMaterial3D).albedo_color=color

func reset()->void:
 hide()
 if is_instance_valid(_tool):_tool.hide()
 if is_instance_valid(_held):_held.hide()
 if is_instance_valid(_cargo):_cargo.hide()
 if is_instance_valid(_flecks):_flecks.multimesh.visible_instance_count=0
 _tool=null
 mode=""
 _emitted=0
 _confirmed=false

func _surface(c,points:PackedVector3Array,faces:Array,label:String,color:Color)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for f:Array in faces:
  for tri:Array in [[f[0],f[1],f[2]],[f[0],f[2],f[3]]]:
   for ordered:Array in [tri,[tri[2],tri[1],tri[0]]]:
    var a:=points[int(ordered[0])];var b:=points[int(ordered[1])];var d:=points[int(ordered[2])]
    var n:=(d-a).cross(b-a).normalized()
    for v in [a,b,d]:st.set_normal(n);st.add_vertex(v)
 c.add(st.commit(),Transform3D.IDENTITY,label,color)

func _loop(c,centre:Vector3,radius:Vector2,label:String,colour:Color,thick:float,rise:float=0.)->void:
 for i in 16:
  var a:=TAU*i/16.;var b:=TAU*(i+1)/16.
  var p:=Vector3(cos(a)*radius.x,sin(a)*radius.y,rise*sin(a))
  var q:=Vector3(cos(b)*radius.x,sin(b)*radius.y,rise*sin(b))
  c.rod(centre+p,centre+q,thick,label,colour,thick,6)

func _build(verb:String)->void:
 var model:=Node3D.new();model.name=verb.capitalize();add_child(model);_models[verb]=model
 model.hide()
 var c:=Craft.new()
 match verb:
  "seed":
   # Creased seed envelope, open dark lip and a die-cut seedling seal.
   var corners:=PackedVector3Array([Vector3(-.187,-.032,.027),Vector3(.106,-.032,.027),Vector3(.131,.356,.039),Vector3(-.217,.356,.039),Vector3(-.187,-.032,-.014),Vector3(.106,-.032,-.014),Vector3(.122,.383,-.026),Vector3(-.21,.383,-.026)])
   _surface(c,corners,[[0,1,2,3],[4,5,1,0],[3,2,6,7],[4,7,6,5]],"Kraft",CANVAS)
   _surface(c,corners,[[1,5,6,2],[4,0,3,7]],"SideSeams",Color("caa677"))
   c.egg(Vector3(-.043,.368,.013),Vector3(.303,.020,.054),"OpenLip",BARK)
   c.rod(Vector3(-.210,.351,.043),Vector3(.129,.351,.043),.0085,"Fold",OCHRE,.0085,6)
   c.rod(Vector3(-.19,-.021,.032),Vector3(-.15,.032,.038),.0045,"Fold",OCHRE,.003,5)
   c.rod(Vector3(.108,-.021,.032),Vector3(.070,.032,.038),.0045,"Fold",OCHRE,.003,5)
   c.rounded_box(Vector3(-.04,.15,.039),Vector3(.254,.20,.019),.012,"Label",Color("faf0ce"))
   c.egg(Vector3(-.053,.147,.052),Vector3(.102,.135,.018),"CropStamp",OCHRE,Basis(Vector3.BACK,-.21))
   c.egg(Vector3(-.025,.201,.055),Vector3(.074,.041,.018),"GreenInk",GREEN,Basis(Vector3.BACK,-.38))
   for y:float in [.087,.103]:c.box(Vector3(.018,y,.052),Vector3(.068,.006,.009),"GreenInk",GREEN)
   for x:float in [-.165,.083]:c.box(Vector3(x,.005,.034),Vector3(.008,.045,.012),"Fold",OCHRE)
  "compost":
   # Hollow bent scoop; the rim, heel, ferrule and replaceable grip read as one tool.
   c.rod(Vector3(.035,-.13,.006),Vector3(-.12,.13,-.02),.042,"Grip",BARK,.046,10)
   c.rod(Vector3(-.08,.07,-.014),Vector3(-.145,.155,-.022),.049,"Ferrule",RIM,.032,10)
   var heel:=Vector3(-.124,.143,-.018)
   var axis:=Vector3(-.73,.68,-.075).normalized()
   var span:=Vector3(axis.y,-axis.x,0.).normalized()
   var widths:=[.032,.108,.147,.141,.103,.028]
   var p:=PackedVector3Array();var faces:Array=[]
   for row in 6:
    for col in 5:
     var q:float=(col-2)*.5
     var at:=heel+axis*(.084*row)+span*float(widths[row])*q
     at.z+=.058*q*q*(1.-.7*absf(row-2.5)/2.5)
     p.append(at)
     if row>0 and col>0:
      var k:=row*5+col
      faces.append([k-6,k-5,k,k-1])
    if row>0:
     for edge:int in [0,4]:c.rod(p[(row-1)*5+edge],p[row*5+edge],.006,"RolledLip",RIM,.006,6)
   _surface(c,p,faces,"Tin",Color("83a7a3"))
   c.rod(p[25],p[29],.007,"RolledLip",RIM,.007,6)
   for row in range(1,4):c.rod(p[row*5+2]+Vector3.BACK*.003,p[(row+1)*5+2]+Vector3.BACK*.003,.006,"PressedRib",Color("678985"),.005,6)
   _soil=Node3D.new();_soil.name="CompostLoad";model.add_child(_soil)
   var fill:=Craft.new()
   for j in 9:
    var s:=float(j%3)*.068+.101
    var q:=float(j/3)-1.
    fill.egg(heel+axis*s+span*.048*q+Vector3.BACK*.035,Vector3(.094,.078,.061),"Humus",Color("806247"),Basis.IDENTITY,8)
   _mount(fill,_soil)
  "weed":
   _held=_sample(WEED,model,.44,Vector3(-.037,.075,0.))
   _held.name="PulledFieldWeed";_held.hide()
   for i in 4:
    var a:=Vector3(-.037+(i-1.5)*.019,.071,0.)
    var b:=a+Vector3((i-1.5)*.024,-.095-.022*(i%2),.01)
    c.rod(a,b,.008,"FineRoots",Color("a48250"),.003,6)
  "pest":
   c.rod(Vector3(.045,-.13,0.),Vector3(-.125,.17,-.015),.027,"Handle",BARK,.022,8)
   c.rod(Vector3(-.10,.122,-.008),Vector3(-.145,.181,-.015),.031,"Binding",RIM,.023,8)
   var hub:=Vector3(-.21,.294,-.012)
   _loop(c,hub,Vector2(.157,.132),"BeechHoop",OCHRE,.015,-.034)
   for j in 12:
    var a:=TAU*j/12.
    var rim:=hub+Vector3(.148*cos(a),.125*sin(a),-.031*sin(a))
    var ring:=hub+Vector3(.089*cos(a),.069*sin(a)-.049,-.13)
    c.rod(rim,ring,.0042,"Muslin",CANVAS,.004,5)
    c.rod(ring,hub+Vector3(0.,-.082,-.182),.0037,"Muslin",CANVAS,.0027,5)
    var next:=a+TAU/12.
    c.rod(ring,hub+Vector3(.089*cos(next),.069*sin(next)-.049,-.13),.0038,"Muslin",CANVAS,.0038,5)
   var bug:=_sample(BUG,model,.118,hub+Vector3(0.,-.063,-.04));bug.name="CaughtFieldBeetle";bug.hide()
  "harvest":
   # A shallow slatted orchard trug leaves the sightline above the rim clear.
   c.rounded_box(Vector3(.02,.065,0.),Vector3(.62,.049,.325),.016,"Base",BARK)
   for side:float in [-1.,1.]:
    for j in 3:
     var y:=.102+j*.043
     c.rounded_box(Vector3(.02,y,side*(.158+j*.007)),Vector3(.617+j*.014,.033,.028),.008,"Cedar",Color("b57d49"))
     c.rounded_box(Vector3(.02+side*(.303+j*.007),y,0.),Vector3(.028,.036,.325+j*.008),.008,"Cedar",Color("b57d49"))
    for x:float in [-.237,.24]:c.rod(Vector3(x,.084,side*.166),Vector3(x,.209,side*.18),.012,"Binding",Color("d4b276"),.012,7)
   for j in 12:
    var a:=PI*j/12.;var b:=PI*(j+1)/12.
    c.rod(Vector3(.022+.261*cos(a),.186+sin(a)*.155,-.124),Vector3(.022+.261*cos(b),.186+sin(b)*.155,-.124),.017,"Handle",BARK,.017,8)
   _cargo=Node3D.new();_cargo.name="ConfirmedProduce";model.add_child(_cargo);_cargo.hide()
 var built:=_mount(c,model)
 if verb=="seed":
  for item:MeshInstance3D in built:
   if item.name=="CropStamp":_label=item

func _mount(c,parent:Node3D)->Array[MeshInstance3D]:
 var parts:Array[MeshInstance3D]=c.mount(parent)
 for part:MeshInstance3D in parts:
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
  if part.name in [&"Tin",&"Ferrule",&"RolledLip"]:
   var m:=part.material_override as StandardMaterial3D
   m.roughness=.48;m.metallic=.39
 return parts

func _sample(scene:PackedScene,parent:Node3D,size:float,pin:Vector3)->Node3D:
 var group:=Node3D.new();parent.add_child(group)
 var model:=scene.instantiate() as Node3D;group.add_child(model)
 var bounds:=AABB();var started:=false
 for m:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  if not m.mesh:continue
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;m.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
  var box: AABB=(group.global_transform.affine_inverse()*m.global_transform)*m.get_aabb()
  bounds=box if not started else bounds.merge(box)
  started=true
 if started:
  var scale_by:=size/maxf(.0001,bounds.size[bounds.size.max_axis_index()])
  model.position=-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*scale_by
  model.scale*=scale_by
 group.position=pin
 return group

func confirm_harvest(crop:String,variant:String,giant:bool)->void:
 if mode!="harvest" or not is_instance_valid(_cargo) or _confirmed or not Crops.supports(crop):return
 _confirmed=true
 var identity:="%s/%s/%s"%[crop,variant,giant]
 if _cargo_identity==identity and _cargo.get_child_count()>0:
  _cargo.show()
  return
 _cargo_identity=identity
 for old in _cargo.get_children():_cargo.remove_child(old);old.queue_free()
 var all:=Crops.parts(crop,false,giant,3)
 var fruit:=all.filter(func(p):return "MAT_Produce_" in str(p.key))
 var parts:Array=all if fruit.is_empty() or crop in ["carrot","cabbage"] else fruit
 var bound:=AABB();var first:=true
 var load_node:=Node3D.new();_cargo.add_child(load_node)
 for part:Dictionary in parts:
  var item:=MeshInstance3D.new();item.mesh=part.mesh;item.transform=part.transform
  item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  item.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
  var paint:=StandardMaterial3D.new();paint.roughness=.83
  var color:Color=part.color
  if "MAT_Produce_" in str(part.key):
   var alt:Dictionary={"gold":Color("ecd788"),"ivory":Color("ede4ca"),"violet":Color("a679a9")}
   if alt.has(variant):color=color.lerp(alt[variant],.77)
  paint.albedo_color=color;item.material_override=paint
  load_node.add_child(item)
  var box:AABB=item.transform*item.get_aabb()
  bound=box if first else bound.merge(box);first=false
 if not first:
  var size:=.525/maxf(.001,bound.size[bound.size.max_axis_index()])
  load_node.position=-bound.get_center()*size;load_node.scale=Vector3.ONE*size
  _cargo.position=Vector3(-.052,.276,.048)
  _cargo.rotation=Vector3(.08,.10,1.03 if crop=="carrot" else .12)
  _cargo.show()

func _init_flecks()->void:
 if is_instance_valid(_flecks):return
 _flecks=MultiMeshInstance3D.new();_flecks.name="HandToBed";add_child(_flecks)
 var bead:=SphereMesh.new();bead.radius=.5;bead.height=1.;bead.radial_segments=7;bead.rings=3
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=bead
 mm.instance_count=BEADS;mm.visible_instance_count=0;_flecks.multimesh=mm
 _flecks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _flecks.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.roughness=.91
 _flecks.material_override=material

func pose(avatar:Node3D,camera:Camera3D,gloves:Array[Node3D],t:float,reach:float,lift:float)->void:
 if not _tool or not is_instance_valid(camera) or avatar.global_position.distance_to(_start_position)>.92:
  hide();return
 var side:=0 if mode=="harvest" else 1
 var wrist:Node3D=gloves[side]
 var unit:=maxf(.155,camera.near*2.3)*tan(deg_to_rad(camera.fov*.5))
 var angle:=0.;var turn:=0.;var x:=0.;var y:=0.
 var tilt:=smoothstep(.25,.52,t)*(1.-smoothstep(.62,.89,t))
 match mode:
  "seed":
   angle=.10+1.05*tilt;turn=-.16;_tip=Vector3(-.04,.37,0.)
   x=-.046;y=.091
  "compost":
   angle=-.11+.57*tilt;turn=.19;_tip=Vector3(-.43,.429,-.049)
   _soil.scale=Vector3.ONE*maxf(.01,1.-smoothstep(.34,.63,t))
   _soil.visible=t<.62
  "pest":
   angle=-.4+.84*smoothstep(.22,.62,t)-.37*lift;turn=.27-.42*tilt
   _tool.get_node("CaughtFieldBeetle").visible=t>.46
  "weed":
   angle=-.35+.67*lift;turn=.25
   _held.visible=t>.38
   for item in _tool.get_children():
    if item!=_held:item.visible=t>.38
  "harvest":
   angle=-.09+.10*lift;turn=.13;x=-.36;y=-.016
 show()
 _tool.visible=reach>.003
 var orient:=Basis(Vector3.BACK,angle)*Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,.58 if mode=="harvest" else -.08)
 var near_shift:=Vector3(x,y,-.18)*unit
 _tool.transform=Transform3D(orient.scaled(Vector3.ONE*unit),wrist.position+near_shift)
 if mode in ["seed","compost"]:
  if camera.to_local(_goal).z<-.19:_grains(t)
  else:_flecks.multimesh.visible_instance_count=0

func _grains(t:float)->void:
 var count:=0
 var mm:=_flecks.multimesh
 var now:=_tool.to_global(_tip)
 # Positions are latched in world space. Turning cannot drag a falling seed.
 for i in BEADS:
  var start:=.34+.23*i/(BEADS-1)
  if t<start:break
  if i>=_emitted:
   _starts[i]=now
   _land[i]=_goal+Vector3(sin(i*5.13)*(.07+.014*i),.085,cos(i*3.42)*(.06+.012*i))
   _emitted=i+1
  var u:float=(t-start)/.365
  if u>1.:continue
  var pos:=_starts[i].lerp(_land[i],u)+Vector3.UP*(.26*u*(1.-u))
  var radius:=lerpf(.0037,.019,u) if mode=="seed" else lerpf(.0045,.026,u)
  var scale_by:=Vector3(1.28,1.,.74)*radius*(1.-.64*smoothstep(.89,1.,u))
  mm.set_instance_transform(count,Transform3D(Basis.from_scale(scale_by),to_local(pos)))
  var tint:=Color("e6bf78").lerp(OCHRE,(i%3)*.22) if mode=="seed" else Color("936e48").lerp(BARK,(i%4)*.19)
  mm.set_instance_color(count,tint.srgb_to_linear())
  count+=1
 mm.visible_instance_count=count
