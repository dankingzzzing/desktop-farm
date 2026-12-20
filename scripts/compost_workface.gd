extends Node3D
## Fixed service containers. Only a committed bucket/crate inventory shows fill.
## Their contents are not separate pickups and never generate inventory.
const Clay := preload("res://scripts/mesh_craft.gd")
const PAIL := Vector3(-.232,.08,.548)
const TRUG := Vector3(.213,.067,.545)
const GALV := Color("688982")
const TIN := Color("a4aea1")
const WOOD := Color("ad7951")
const END := Color("875938")
const BRASS := Color("d6ae70")
const HUMUS := Color("5a4330")
const STRAW := Color("b49c63")

var _load:MeshInstance3D
var _scoops:Array[Node3D]=[]
var _raw_units:=-1
var _ready_units:=-1

# Bake all fixed elements into one surface; preserve each part's colours.
func _bake(kit:RefCounted,label:String,host:Node3D)->MeshInstance3D:
 var dst:=SurfaceTool.new()
 dst.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row:Dictionary in kit.surfaces():
  var source:Array=row.mesh.surface_get_arrays(0)
  var vs:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
  var ns:PackedVector3Array=source[Mesh.ARRAY_NORMAL]
  for idx:int in source[Mesh.ARRAY_INDEX]:
   dst.set_color(row.color)
   dst.set_normal(ns[idx])
   dst.add_vertex(vs[idx])
 dst.index()
 var part:=MeshInstance3D.new()
 part.name=label
 part.mesh=dst.commit()
 var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.91
 part.material_override=mat
 host.add_child(part)
 return part

func _point(center:Vector3,r:float,y:float,i:int)->Vector3:
 var angle:=TAU*i/12.
 return center+Vector3(r*cos(angle),y,r*sin(angle))

func setup()->void:
 name="CompostWorkface"
 var kit:=Clay.new()
 # An open enamel pail: sloping individual facets connect its rolled foot
 # and lip. Do not use a capped cylinder that would hide changing levels.
 var side:=SurfaceTool.new();side.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 12:
  var p:=_point(PAIL,.094,.01,i);var q:=_point(PAIL,.094,.01,i+1)
  var r:=_point(PAIL,.125,.193,i);var t:=_point(PAIL,.125,.193,i+1)
  var normal:=((p+q+r+t)*.25-PAIL);normal.y=-.017;normal=normal.normalized()
  for tri:Array in [[p,q,r],[r,q,t]]:
   # Godot uses clockwise fronts. Include the inside for the open vessel.
   for order:Array in [[0,2,1],[0,1,2]]:
    var desired:Vector3=normal if ((tri[order[2]]-tri[order[0]]).cross(tri[order[1]]-tri[order[0]])).dot(normal)>0 else -normal
    for j in order:side.set_normal(desired);side.add_vertex(tri[j])
  kit.rod(r,t,.006,"Rim",TIN,.006,6)
 kit.add(side.commit(),Transform3D.IDENTITY,"Enamel",GALV)
 kit.rod(PAIL+Vector3.UP*.006,PAIL+Vector3.UP*.014,.096,"Foot",GALV,.096,12)
 # Swing handle fastened to the bucket's back board by an iron saddle.
 for sign_:float in [-1.,1.]:
  var a:=PAIL+Vector3(sign_*.122,.163,0)
  var b:=PAIL+Vector3(sign_*.110,.284,-.047)
  var c:=PAIL+Vector3(sign_*.047,.335,-.087)
  kit.rod(a,b,.007,"Bail",TIN,.007,6);kit.rod(b,c,.007,"Bail",TIN,.007,6)
 kit.rod(PAIL+Vector3(-.05,.335,-.087),PAIL+Vector3(.05,.335,-.087),.014,"Grip",WOOD,.014,8)
 kit.box(PAIL+Vector3(0,.329,-.101),Vector3(.033,.039,.057),"Bracket",TIN)
 # A wooden garden trug with spaced battens, genuinely open at the top.
 var center:=TRUG
 kit.box(center+Vector3(0,.012,0),Vector3(.333,.024,.160),"Base",END)
 for k in 2:
  var y:=.043+k*.050
  for s:float in [-1.,1.]:
   kit.box(center+Vector3(0,y,s*(.080+k*.007)),Vector3(.346,.039,.014),"Laths",WOOD)
   kit.box(center+Vector3(s*.167,y,0),Vector3(.014,.045,.163),"End",END)
 for s:float in [-1.,1.]:
  var x:=s*.153
  kit.box(center+Vector3(x,.093,0),Vector3(.020,.168,.030),"HandlePosts",WOOD)
  kit.box(center+Vector3(x,.015,-.09),Vector3(.037,.042,.061),"Brackets",TIN)
 kit.rod(center+Vector3(-.155,.176,0),center+Vector3(.155,.176,0),.014,"TrugHandle",BRASS,.014,8)
 _bake(kit,"FittedPailAndTrug",self)
 var raw:=Clay.new()
 raw.egg(Vector3.ZERO,Vector3(.207,.067,.205),"RoughBedding",Color("806044"),Basis.IDENTITY,12)
 for i in 7:
  var k:=i*2.39996
  var p:=Vector3(cos(k)*.062,.024,sin(k)*.066)
  raw.rod(p-Vector3(.013,0,.007),p+Vector3(.013,.002,.007),.0031,"Fibres",STRAW,.002,5)
 _load=_bake(raw,"BucketBedding",self)
 var portions:=Clay.new()
 portions.egg(Vector3.ZERO,Vector3(.090,.072,.068),"Crumb",HUMUS,Basis.IDENTITY,8)
 portions.egg(Vector3(-.025,.012,0),Vector3(.028,.018,.035),"Loose",Color("70533b"),Basis.IDENTITY,6)
 var first:=_bake(portions,"CuredPortion1",self)
 for i in 6:
  var n:=first
  if i>0:
   n=MeshInstance3D.new();n.name="CuredPortion"+str(i+1);n.mesh=first.mesh;n.material_override=first.material_override;add_child(n)
  n.position=TRUG+Vector3(-.104+.104*(i%3),.079,-.035 if i<3 else .038)
  n.rotation.y=i*1.23
  _scoops.append(n)
 apply_stock(0,0)

func apply_stock(raw:int,ready:int)->void:
 raw=clampi(raw,0,8);ready=clampi(ready,0,6)
 if raw!=_raw_units:
  _raw_units=raw
  _load.visible=raw>0
  _load.position=PAIL+Vector3.UP*(.061+.0145*raw)
  var radius:=lerpf(.89,1.07,raw/8.)
  _load.scale=Vector3(radius,1.,radius)
 if ready!=_ready_units:
  _ready_units=ready
  for i in _scoops.size():_scoops[i].visible=i<ready
