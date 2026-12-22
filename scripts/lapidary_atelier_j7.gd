extends RefCounted
## Fitted furniture, built once per upgrade. No autonomous lamps, processing,
## geometry layers on specimens, active input, RNG, economy or serialization.
const Craft = preload("res://scripts/mesh_craft.gd")
const DECOR_LIGHT := 1 << 15
const OAK := Color("88644c")
const PATINA := Color("52736a")
const BRASS := Color("ac885e")
const CREAM := Color("e1cfa8")
const CLOTH := Color("79918a")
const APRON := Color("b77859")
const WINDOW := Color(.69,.86,.83,.19)
const TOP := .8525

static func _tint(shade:Color,roughness:float,metal:=0.)->StandardMaterial3D:
 var material:=StandardMaterial3D.new()
 material.albedo_color=shade
 material.roughness=roughness
 material.metallic=metal
 return material

# MeshCraft's stock cylinder has redundant intermediate rings on straight fittings.
static func _rod(c,a:Vector3,b:Vector3,r:float,label:String,col:Color,top:float=-1.,sides:int=8)->void:
 var d:=b-a
 if d.length_squared()<.000000001:return
 var tube:=CylinderMesh.new()
 tube.bottom_radius=r
 tube.top_radius=r if top<0. else top
 tube.height=d.length();tube.rings=0;tube.radial_segments=sides
 c.add(tube,Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())),(a+b)*.5),label,col)

static func _cloth(c,origin:Vector3,width:float,height:float,key:String,tone:Color)->void:
 # Actual curved, hemmed cloth. Unlike a plane hovering over the counter,
 # it wraps over the rail and casts a scalloped silhouette viewed from either side.
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var points:Array[Vector3]=[]
 var offsets:=[Vector2(.014,0.),Vector2(.005,.019),Vector2(-.030,.030),Vector2(-height,.021)]
 for r in offsets.size():
  var row:Vector2=offsets[r]
  for i in 9:
   var t:=float(i)/8.
   var wave:=sin(t*TAU*2.+.35)
   var sag:=.018*(.4+sin(t*PI)*.6)*float(r==3)
   points.append(origin+Vector3((t-.5)*width,row.x-sag+.009*wave*float(r==3),row.y+.012*wave*float(r>=2)))
 for r in range(3):
  for i in 8:
   var a:=r*9+i
   for idx in [a,a+1,a+10,a,a+10,a+9]:
    st.add_vertex(points[idx])
 st.generate_normals()
 c.add(st.commit(),Transform3D.IDENTITY,key,tone)
 for i in 8:
  _rod(c,points[27+i]+Vector3(0,.016,.001),points[28+i]+Vector3(0,.016,.001),.0035,"Thread",CREAM,-1.,4)

static func _apron_rail(c,tier:int)->void:
 var p:=Vector3(.655,.716,.41)
 for s:float in [-1.,1.]:
  var mount:=p+Vector3(s*.351,0,-.037)
  c.box(mount,Vector3(.044,.071,.020),"Joinery",OAK)
  _rod(c,mount,mount+Vector3(0,0,.050),.011,"Hardware",BRASS,-1.,6)
 _rod(c,p+Vector3(-.359,0,.012),p+Vector3(.359,0,.012),.013,"Hardware",BRASS,-1.,8)
 _cloth(c,p+Vector3(-.070,.005,.003),.388 if tier>=3 else .286,.287,"Apron",APRON)
 if tier>=2:_cloth(c,p+Vector3(.220,.006,.003),.144,.162,"Cotton",CLOTH)

static func _inspection_lamp(c,tier:int)->Vector3:
 # Work-lamp bolted to the rear-left bench, leaving the incoming rock, microscope
 # and moving tools clear. The higher tiers gain a real two-joint drafting arm.
 var base:=Vector3(-1.691,TOP,-.545)
 _rod(c,base,base+Vector3(0,.050,0),.113,"Hardware",BRASS,.092,12)
 var foot:=base+Vector3(0,.044,0)
 var top:=base+Vector3(0,.702 if tier<=2 else .842,0)
 _rod(c,foot,top,.027,"MachineEnamel",PATINA,.022,10)
 var end:=top+Vector3(.219,.085,.060)
 if tier>=3:
  var elbow:=top+Vector3(.282,.200,.016)
  end=elbow+Vector3(.225,-.093,.033)
  for dx:float in [-.018,.018]:
   _rod(c,top+Vector3(0,0,dx),elbow+Vector3(0,0,dx),.009,"Hardware",BRASS,-1.,7)
   _rod(c,elbow+Vector3(0,0,dx),end+Vector3(0,0,dx),.009,"Hardware",BRASS,-1.,7)
  _rod(c,elbow-Vector3(0,0,.038),elbow+Vector3(0,0,.038),.034,"MachineEnamel",PATINA,-1.,10)
 else:_rod(c,top,end,.017,"Hardware",BRASS,-1.,8)
 _rod(c,top-Vector3(0,0,.034),top+Vector3(0,0,.034),.032,"MachineEnamel",PATINA,-1.,10)
 _rod(c,end,end+Vector3(0,-.048,0),.030,"Hardware",BRASS,-1.,10)
 var neck:=end+Vector3(0,-.042,0)
 var lip:=neck+Vector3(0,-.082,.010)
 var radius:=.133 if tier<3 else .192
 _rod(c,neck,lip,.049,"MachineEnamel",PATINA,radius,16)
 _rod(c,lip,lip+Vector3(0,-.010,0),radius+.005,"Hardware",BRASS,radius+.005,16)
 var lens:=lip+Vector3(0,-.011,0)
 _rod(c,lens,lens+Vector3(0,-.007,0),radius*.91,"TaskDiffuser",CREAM,-1.,16)
 return lens

static func _docket(c,tier:int)->void:
 # Appraiser's shallow pigeonhole & folded paper sleeves are distinct from
 # finished gems. It is behind the existing loupe, away from all aiming handles.
 var p:=Vector3(1.733,TOP,-.505)
 c.box(p+Vector3(0,.029,0),Vector3(.241,.058,.309),"Joinery",OAK)
 for s:float in [-1.,1.]:
  c.box(p+Vector3(s*.115,.114,-.004),Vector3(.018,.182,.296),"Joinery",OAK)
 for i in range(2 if tier<4 else 3):
  var z:=.052-.074*i
  c.box(p+Vector3(0,.117,z),Vector3(.211,.169,.013),"MachineEnamel",PATINA)
  var paper:=BoxMesh.new()
  paper.size=Vector3(.146,.147+.012*i,.009)
  c.add(paper,Transform3D(Basis(Vector3.RIGHT,-.095-.05*i)*Basis(Vector3.BACK,.025*i),p+Vector3(-.006+.016*i,.161+.018*i,z-.011)),"Thread",CREAM)

# A cutting of trailing peperomia on the actual right-hand shelf, with
# independent low-poly leaves (not a foliage card). Stems meet the pot soil.
# Small, dusty leaves support the workpiece instead of acting as false ore.
static func _petal(c,a:Vector3,b:Vector3,size_:float)->void:
 var delta:=b-a
 if delta.length_squared()<.00001:return
 var side:=delta.normalized().cross(Vector3.UP)
 if side.length_squared()<.02:side=Vector3.RIGHT
 side=side.normalized()*size_
 var mid:=a.lerp(b,.55)
 var center:=mid+Vector3.UP*.012
 var poly:=[a,mid-side,b,mid+side]
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 4:
  var first:Vector3=poly[i];var next:Vector3=poly[(i+1)%4]
  var n:Vector3=(next-first).cross(center-first).normalized()
  for q:Vector3 in [first,center,next]:
   st.set_normal(n);st.add_vertex(q)
 c.add(st.commit(),Transform3D.IDENTITY,"Foliage",Color("758775"))

static func _shelf_cutting(c,tier:int)->void:
 var base:=Vector3(1.536,1.5075,-.615)
 _rod(c,base,base+Vector3(0,.139,0),.076,"Apron",APRON,.101,12)
 _rod(c,base+Vector3(0,.124,0),base+Vector3(0,.151,0),.109,"Apron",APRON,.108,12)
 _rod(c,base+Vector3(0,.152,0),base+Vector3(0,.153,0),.094,"Joinery",OAK,-1.,12)
 for stalk in range(3 if tier==4 else 5):
  var phi:=float(stalk)*2.39+.23
  var axis:=Vector3(cos(phi),0,sin(phi))
  var stem:=base+Vector3(0,.151,0)+axis*.014
  var num:=4 if stalk==0 or stalk==3 else 3
  for j in num:
   var next:=stem+axis*(.043 if j<2 else .028)+Vector3.UP*(.055-.037*j)
   _rod(c,stem,next,.0055,"Foliage",Color("758775"),.004,5)
   var elbow:=axis.rotated(Vector3.UP,.79 if j%2==0 else -.78)
   _petal(c,stem.lerp(next,.42),next+elbow*.055+Vector3.UP*.026,.029 if j<2 else .024)
   stem=next

static func build(parent:Node3D,tier:int,lighting:=true)->Node3D:
 var held:=parent.get_node_or_null("J7Atelier") as Node3D
 if held!=null:return held
 var art:=Node3D.new()
 art.name="J7Atelier"
 parent.add_child(art)
 var c=Craft.new()
 # Seat the three original inert quarry samples on a low dry mat rather
 # than leave them floating roughly four centimetres above the counter.
 c.box(Vector3(-.286,.872,-.49),Vector3(.917,.039,.273),"Joinery",OAK)
 c.box(Vector3(-.286,.897,-.49),Vector3(.894,.011,.258),"Cotton",CLOTH)
 _apron_rail(c,tier)
 var light_at:=_inspection_lamp(c,tier)
 if tier>=2:_docket(c,tier)
 if tier>=4:_shelf_cutting(c,tier)
 var diffuse:=_tint(CREAM,.47)
 diffuse.emission_enabled=true
 diffuse.emission=Color("dfba8c")
 diffuse.emission_energy_multiplier=.16
 var cotton:=_tint(CLOTH,.98)
 cotton.cull_mode=BaseMaterial3D.CULL_DISABLED
 var apron:=_tint(APRON,.98)
 apron.cull_mode=BaseMaterial3D.CULL_DISABLED
 var foliage:=_tint(Color("758775"),.90)
 foliage.cull_mode=BaseMaterial3D.CULL_DISABLED
 var mats:={"Foliage":foliage,"Hardware":_tint(BRASS,.40,.48),"TaskDiffuser":diffuse,"MachineEnamel":_tint(PATINA,.54,.16),"Cotton":cotton,"Apron":apron}
 for part:MeshInstance3D in c.mount(art,mats):
  part.layers=1|DECOR_LIGHT
 if lighting:
  var light:=OmniLight3D.new()
  light.name="BenchTaskLight"
  light.position=light_at+Vector3.DOWN*.045
  light.light_color=Color("ffdfa8")
  light.light_energy=.52
  light.omni_range=1.52
  light.omni_attenuation=1.3
  light.light_cull_mask=DECOR_LIGHT # leave all existing mineral optics/backlight untouched
  light.shadow_enabled=false
  art.add_child(light)
 return art

## Receiver allowlist deliberately excludes every live specimen and optical prop.
static func bind_receivers(room:Node3D,fit:Node3D)->void:
 for part:Node in room.get_children():
  if part is MeshInstance3D and str(part.name) in ["HoneyOak","CedarFrame","MachineEnamel","Iron","AppraisalBase","Velvet"]:
   part.layers|=DECOR_LIGHT
 if is_instance_valid(fit):
  for part:MeshInstance3D in fit.find_children("*","MeshInstance3D",true,false):
   if str(part.name) in ["Timber","DarkWood","HoneyWood","Felt","Enamel","Linen"]:
    part.layers|=DECOR_LIGHT

## Cabinet builder, in cabinet-local coordinates: glazed sidewalls only.
## The open front stays physically free for the two saved display pieces.
static func cabinet_wing(c,x:float,wood:Color)->void:
 for z:float in [-.157,.176]:
  c.box(Vector3(x,.327,z),Vector3(.052,.669,.039),"Timber",wood)
 for y:float in [.039,.385,.646]:
  c.box(Vector3(x,y,.009),Vector3(.052,.039,.326),"Timber",wood)
 for y:float in [.208,.518]:
  c.box(Vector3(x,y,.009),Vector3(.006,.290 if y<.3 else .211,.292),"SideGlass",WINDOW)

static func cabinet_glass()->StandardMaterial3D:
 var m:=_tint(WINDOW,.19,.04)
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.cull_mode=BaseMaterial3D.CULL_BACK
 return m
