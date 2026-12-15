extends RefCounted

# A route has one opaque, vertex-painted surface. Only the existing interactive
# lights, rings and links remain separate: they can switch off independently.
const BASALT := Color("344457")
const JADE := Color("377476")
const MINT := Color("a3ccac")
const HONEY := Color("e6ad55")
const IVORY := Color("ffe19b")
const CEDAR := Color("75422c")
const OAK := Color("ad6840")
const MOSS := Color("7c995c")

var _tool:=SurfaceTool.new()

func _init() -> void:
 _tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func mount(parent: Node3D) -> void:
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=.79
 _tool.set_material(mat)
 _tool.index()
 var trim:=MeshInstance3D.new()
 trim.name="MoonRelief"
 trim.mesh=_tool.commit()
 parent.add_child(trim)

# The two convex rings run clockwise when looking at the second cap.
# Keeping one normal per face makes the stone cuts read in orthographic view.
func _face(a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
 _tool.set_normal((c-a).cross(b-a).normalized())
 _tool.set_color(color)
 _tool.add_vertex(a)
 _tool.add_vertex(b)
 _tool.add_vertex(c)

func _hull(base: PackedVector3Array,cap: PackedVector3Array,color: Color) -> void:
 for i in base.size():
  var j:=(i+1)%base.size()
  _face(base[i],base[j],cap[j],color)
  _face(base[i],cap[j],cap[i],color)
 for i in range(1,base.size()-1):
  _face(base[0],base[i+1],base[i],color)
  _face(cap[0],cap[i],cap[i+1],color)

# Width/depth are measured at the foot. A reduced top makes a small hip roof.
func _stone(p: Vector3,w: float,h: float,d: float,color: Color,top:=1.,cut:=.17,yaw:=0.) -> void:
 var x:=w*.5
 var z:=d*.5
 var r:=minf(w,d)*cut
 var base:=PackedVector3Array()
 var cap:=PackedVector3Array()
 for v: Vector2 in [Vector2(-x+r,-z),Vector2(x-r,-z),Vector2(x,-z+r),Vector2(x,z-r),
  Vector2(x-r,z),Vector2(-x+r,z),Vector2(-x,z-r),Vector2(-x,-z+r)]:
  var delta:=Vector3(v.x,0,v.y).rotated(Vector3.UP,yaw)
  base.append(p+delta)
  cap.append(p+delta*top+Vector3.UP*h)
 _hull(base,cap,color)

func _relief(p: Vector3,outline: PackedVector2Array,depth: float,color: Color) -> void:
 var back:=PackedVector3Array()
 var front:=PackedVector3Array()
 for uv in outline:
  var point:=p+Vector3(uv.x,uv.y,0)
  back.append(point)
  front.append(point+Vector3.BACK*depth)
 _hull(back,front,color)

func _lozenge(p: Vector3,w: float,h: float,color: Color) -> void:
 _relief(p,[Vector2(-w,0),Vector2(0,h),Vector2(w,0),Vector2(0,-h)],.024,color)

func bridge() -> void:
 # The inner edges stay outside the 2.40 walkable half-width.
 for side: float in [-1.,1.]:
  var rail:=Vector3(side*2.56,0,0)
  _stone(rail+Vector3.UP*.09,.135,.115,3.35,CEDAR)
  _stone(rail+Vector3.UP*.51,.15,.12,3.36,OAK)
  for i in 5:
   var foot:=rail+Vector3.BACK*((i-2)*.79)
   var end:=i==0 or i==4
   var height:=.78 if end else .65
   var width:=.225 if end else .17
   _stone(foot-Vector3.UP*.16,width,height+.16,width,CEDAR)
   _stone(foot+Vector3.UP*.04,width+.055,.14,width+.055,BASALT,.87)
   _stone(foot+Vector3.UP*(height-.095),width+.022,.063,width+.022,HONEY)
   _stone(foot+Vector3.UP*height,width+.065,.075,width+.065,JADE,.74)
   if end:
    _stone(foot+Vector3.UP*.855,.164,.20,.164,IVORY,1.14)
    _stone(foot+Vector3.UP*1.055,.31,.126,.31,BASALT,.26)
    _stone(foot+Vector3.UP*1.18,.092,.056,.092,HONEY,.60)
   if i<4:
    var joint:=foot+Vector3.BACK*.395
    _stone(joint+Vector3.UP*.202,.055,.318,.07,JADE)
    _stone(joint+Vector3.UP*.314,.105,.088,.105,HONEY,.8,.28)
  for j in range(1,30,3):
   _stone(Vector3(side*2.32,.001,-1.59+j*.11),.067,.019,.067,BASALT,.82,.30)

func column(foot: Vector3,height: float,index: int) -> void:
 var tint:=Color("647e7b").lerp(Color("899887"),index%3*.23)
 _stone(foot,.81,.22,.81,BASALT,.92)
 _stone(foot+Vector3.UP*.22,.74,.11,.74,tint,.84)
 _stone(foot+Vector3.UP*.33,.60,height-.54,.60,tint,.87,.23)
 _stone(foot+Vector3.UP*(height-.21),.555,.125,.555,JADE,1.12)
 _stone(foot+Vector3.UP*(height-.085),.75,.15,.75,Color("a5b499"),1.06)
 # Broken moss cover on alternate corners, rather than identical painted tops.
 var corner:=Vector3(.156 if index%2 else -.155,height+.065,.085 if foot.x<0 else -.088)
 _stone(foot+corner,.421,.062,.495,MOSS,.72,.26)
 _stone(foot+Vector3(-corner.x*.64,height+.065,corner.z+.055),.185,.038,.171,MOSS,.7,.29)
 _lozenge(foot+Vector3(0,height-.43,.264),.103,.149,BASALT)
 _lozenge(foot+Vector3(0,height-.43,.288),.056,.087,MINT)

func tablet(foot: Vector3,index: int) -> void:
 # A notched shrine, with one, two or three gilt marks above the live beacon.
 var back:=foot+Vector3(0,0,-.46)
 _relief(back,[Vector2(-.38,.14),Vector2(-.38,1.23),Vector2(-.21,1.44),
  Vector2(.21,1.44),Vector2(.38,1.23),Vector2(.38,.14)],.264,Color("778d80"))
 _relief(back+Vector3.BACK*.263,[Vector2(-.28,.34),Vector2(-.28,1.16),
  Vector2(0,1.365),Vector2(.28,1.16),Vector2(.28,.34)],.037,BASALT)
 for i in index+1:
  _lozenge(back+Vector3((i-index*.5)*.154,1.136,.299),.055,.094,IVORY)
 _stone(back+Vector3(0,1.418,.134),.51,.077,.336,MINT,.75)
 _stone(back+Vector3(0,.275,.14),.873,.145,.36,JADE,.89)

func gate(center: Vector3) -> void:
 for side: float in [-1.,1.]:
  var foot:=center+Vector3.RIGHT*(side*1.19)
  _stone(foot,.485,.268,.70,BASALT,.91)
  _stone(foot+Vector3.UP*.268,.462,.146,.606,MINT,.82)
  _stone(foot+Vector3.UP*.414,.372,1.69,.505,JADE,.87)
  _stone(foot+Vector3.UP*2.104,.359,.077,.481,HONEY,1.10)
  _stone(foot+Vector3.UP*2.181,.43,.129,.553,BASALT,1.12)
  _lozenge(foot+Vector3(0,1.71,.243),.155,.33,BASALT)
  _lozenge(foot+Vector3(0,1.71,.266),.087,.207,MINT)
  _lozenge(foot+Vector3(0,1.71,.29),.043,.113,HONEY)
 # Nine individually cut voussoirs. The high keystone carries a sun emblem.
 var spring:=center+Vector3(0,2.476,-.298)
 for i in 9:
  var a:=PI*(1.-i/9.)
  var b:=a-PI/9.
  var inner:=Vector2(.971,.69)
  var outer:=Vector2(1.38,1.126 if i==4 else 1.003)
  var u:=Vector2.from_angle(a)
  var v:=Vector2.from_angle(b)
  var tint:=Color("618b87") if i%2 else Color("80a398")
  _relief(spring,[u*inner,u*outer,v*outer,v*inner],.60,tint if i!=4 else BASALT)
  _relief(spring+Vector3.BACK*.60,[u*inner,u*(inner+.051*Vector2.ONE),
   v*(inner+.051*Vector2.ONE),v*inner],.029,HONEY)
 _lozenge(spring+Vector3(0,.927,.60),.183,.223,HONEY)
 _lozenge(spring+Vector3(0,.927,.624),.103,.148,IVORY)

func pedestal(foot: Vector3,tint: Color) -> void:
 # The upper stone ends below the original movable crystal (y=.79).
 _stone(foot,1.024,.157,1.024,BASALT,.91,.293)
 _stone(foot+Vector3.UP*.157,.934,.073,.934,tint.darkened(.31),.92,.293)
 _stone(foot+Vector3.UP*.23,.846,.175,.846,JADE,.71,.293)
 _stone(foot+Vector3.UP*.405,.646,.089,.646,BASALT,1.09,.293)
 _stone(foot+Vector3.UP*.494,.702,.048,.702,tint.darkened(.15),.83,.293)

func rim_socket(foot: Vector3,angle: float) -> void:
 # Match the orbit tangent without changing the crystal's transform or state.
 var yaw:=-angle
 _stone(foot,.798,.33,.635,Color("4c456e"),.84,.24,yaw)
 _stone(foot+Vector3.UP*.33,.69,.064,.552,Color("8876a9"),1.04,.24,yaw)
 _stone(foot+Vector3.UP*.394,.72,.071,.575,Color("453b62"),.71,.24,yaw)
