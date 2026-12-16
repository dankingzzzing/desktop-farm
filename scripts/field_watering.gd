extends MeshInstance3D

# A hand-prop, never a tool in the inventory. The field controller has already
# watered this bed. This layer only illustrates that one successful action.
const ENAMEL:=Color("31847d")
const EDGE:=Color("23585b")
const GOLD:=Color("edb658")
const LINING:=Color("9b6539")
const GRIP:=Vector3(.165,.027,-.065)
const ROSE:=Vector3(0,.104,.338)
const DROPS:=33
const SEGMENTS:=6
const SOIL_HEIGHT:=.12

var shower:=MultiMeshInstance3D.new()
var _from:=PackedVector3Array()
var _to:=PackedVector3Array()
var _arcs:=PackedVector3Array()
var _next:=0
var _bed:=Vector3.ZERO
var _origin:=Vector3.ZERO

func _init() -> void:
 name="SproutCan"
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mesh=_can()
 var coat:=StandardMaterial3D.new()
 coat.vertex_color_use_as_albedo=true
 coat.vertex_color_is_srgb=true
 coat.roughness=.55
 material_override=coat
 var bead:=SphereMesh.new()
 bead.radial_segments=7
 bead.rings=3
 bead.radius=.5
 bead.height=1.
 var drops:=MultiMesh.new()
 drops.transform_format=MultiMesh.TRANSFORM_3D
 drops.use_colors=true
 drops.mesh=bead
 drops.instance_count=DROPS+3*SEGMENTS
 drops.visible_instance_count=0
 var shine:=StandardMaterial3D.new()
 shine.vertex_color_use_as_albedo=true
 shine.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 shower.multimesh=drops
 shower.material_override=shine
 shower.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shower.name="LittleShower"
 add_child(shower)
 _from.resize(DROPS)
 _to.resize(DROPS)
 _arcs.resize(DROPS)
 hide()

func prepare(host: Node3D,origin: Vector3,bed: Vector3) -> void:
 if not get_parent():host.add_child(self)
 elif get_parent()!=host:reparent(host,false)
 _bed=bed+Vector3.UP*SOIL_HEIGHT
 _origin=origin
 _next=0
 shower.multimesh.visible_instance_count=0
 hide()

func pose(avatar: Node3D,camera: Camera3D,gloves: Array[Node3D],t: float,reach: float) -> void:
 var raised:=smoothstep(.05,.30,t)*(1.-smoothstep(.73,.99,t))
 # Don't tow a jet of water behind a sprinting farmer.
 if raised<.005 or avatar.global_position.distance_to(_origin)>.84:
  hide()
  return
 var tipping:=smoothstep(.23,.38,t)*(1.-smoothstep(.64,.77,t))
 var swing:=sin((t-.46)*6.)*.145*tipping
 show()
 if is_instance_valid(camera):
  var depth:=maxf(.155,camera.near*2.3)
  var half_height:=depth*tan(deg_to_rad(camera.fov*.5))
  # A side-on pour in the lower right, clear of the aiming dot and caption.
  var pivot:=Vector3(1.02-.17*raised,-1.94+1.45*raised,-2.08)*half_height
  var tilt:=Basis(Vector3.UP,PI+.71+swing)*Basis(Vector3.RIGHT,.04+.34*tipping)
  transform=Transform3D(tilt.scaled(Vector3.ONE*half_height*2.75),pivot)
  for i in 2:
   var hand:=gloves[i]
   var contact:=transform*_grip(1-i)
   hand.position=hand.position.lerp(contact,raised)
 else:
  var pivot:=Vector3(.02*raised,.285+.131*raised,.251+.172*raised)
  var tilt:=Basis(Vector3.UP,swing)*Basis(Vector3.RIGHT,-.09+.62*tipping)
  transform=Transform3D(tilt.scaled(Vector3.ONE*raised),pivot)
  for i in 2:
   var hand: Node3D=avatar.hands[i]
   avatar._grip(i,hand.global_position.lerp(to_global(_grip(i)),minf(1.,raised*reach*1.35)))
 _spray(t,camera)

func _grip(i: int) -> Vector3:
 return Vector3(GRIP.x*float(i*2-1),GRIP.y,GRIP.z)

# Tapered arcs give the rose a short coherent stream before it breaks
# into independent beads. Streaks and splashes share one bounded batch.
func _mark(local: Transform3D,index: int,pos: Vector3,tangent: Vector3,width: float,length: float,colour: Color) -> void:
 var orient:=Basis(Quaternion(Vector3.UP,tangent.normalized())) if not tangent.is_zero_approx() else Basis.IDENTITY
 shower.multimesh.set_instance_transform(index,local*Transform3D(orient.scaled_local(Vector3(width,length,width)),pos))
 shower.multimesh.set_instance_color(index,colour.srgb_to_linear())

func _spray(t: float,camera: Camera3D) -> void:
 var drops:=shower.multimesh
 var count:=0
 if t<.335 or t>.973 or (camera and camera.to_local(_bed).z>-.19):
  drops.visible_instance_count=0
  return
 var local:=global_transform.affine_inverse()
 var nozzle:=to_global(ROSE)
 var arc:=Vector3.UP*.52
 if camera:arc=Vector3.UP*.33-camera.global_basis.x*.53
 var front:=clampf((t-.335)/.21,0.,.48)
 var flow:=1.-smoothstep(.61,.684,t)
 if front>0. and flow>.05:
  for side in [-1.,0.,1.]:
   var start:=nozzle+global_basis*Vector3(.033*side,0,0)
   var end:=_bed+Vector3(.285*side,0,.15*sin(side*4.))
   var a:=start
   for j in range(1,SEGMENTS+1):
    var u:=front*j/SEGMENTS
    var b:=start.lerp(end,u)+arc*u*(1.-u)
    var width: float=(.0044 if camera else .012)*flow*(1.-u*.68)
    _mark(local,count,(a+b)*.5,b-a,width,a.distance_to(b)*1.42,Color("7dd4ec") if side else Color("dafaff"))
    count+=1
    a=b
 for i in DROPS:
  var start:=.335+.303*i/(DROPS-1)
  if start>t:break
  var flight:=.184+.047*(.5+.5*sin(i*4.3))
  var u:=(t-start)/flight
  if i>=_next:
   # Lock launch and landing in world space; moving the camera or lowering
   # the pot must not pull a falling bead out of the soil.
   var side:=float(i%3-1)
   var drift:=Vector3(side*.036,cos(i*3.04)*.018,0)
   _from[i]=nozzle+global_basis*drift
   _arcs[i]=arc
   var fan:=Vector3(side*.285+.092*sin(i*3.71),0,.245*cos(i*2.21))
   _to[i]=_bed+fan
   _next=i+1
  var length:=.071
  var width:=.012 if camera else .025
  var tangent:=_to[i]-_from[i]
  var pos: Vector3
  var colour:=Color("a8e8f7") if i%3 else Color("56bcd9")
  if u<1.:
   pos=_from[i].lerp(_to[i],u)+_arcs[i]*u*(1.-u)
   tangent+=_arcs[i]*(1.-2.*u)
   width*=.24+.81*smoothstep(.06,.61,u)
   length*=.42+.59*u
  else:
   var rebound:=(t-start-flight)/.105
   if rebound>=1.:continue
   var outward:=(_to[i]-_bed)*.28
   pos=_to[i]+outward*rebound+Vector3.UP*(.36*rebound*(1.-rebound))
   tangent=outward+Vector3.UP*.36*(1.-2.*rebound)
   width*=1.-smoothstep(.34,1.,rebound)
   length=width*1.18
   colour=Color("e2f8ef")
  if width<.001:continue
  _mark(local,count,pos,tangent,width,length,colour)
  count+=1
 drops.visible_instance_count=count

# One vertex-coloured surface, with the same mitten spacing and twin sprout
# emblem as the wardrobe. Local +Z points along the spout.
func _can() -> ArrayMesh:
 var craft=preload("res://scripts/mesh_craft.gd").new()
 craft.rod(Vector3(0,-.098,0),Vector3(0,.076,0),.135,"Enamel",ENAMEL,.122,24)
 craft.rod(Vector3(0,-.108,0),Vector3(0,-.093,0),.128,"Foot",EDGE,.138,24)
 craft.rod(Vector3(0,-.087,0),Vector3(0,-.079,0),.136,"Trim",GOLD,.136,24)
 craft.rod(Vector3(0,.074,0),Vector3(0,.086,0),.126,"Trim",GOLD,.126,24)
 craft.rod(Vector3(0,.085,0),Vector3(0,.087,0),.112,"Interior",EDGE,.112,24)
 craft.rod(Vector3(0,.087,0),Vector3(0,.0876,0),.101,"Water",Color("64b5bc"),.101,24)
 craft.rod(Vector3(0,-.037,.091),Vector3(0,.087,.305),.048,"Enamel",ENAMEL,.021,12)
 craft.rod(Vector3(0,.076,.287),Vector3(0,.082,.298),.027,"Trim",GOLD,.027,12)
 craft.rod(Vector3(0,.085,.301),ROSE,.023,"Collar",LINING,.059,16)
 craft.rod(ROSE-Vector3(0,.006,.011),ROSE,.060,"Trim",GOLD,.060,16)
 craft.rod(Vector3(0,.044,.099),Vector3(0,.069,.274),.009,"Trim",GOLD)
 for i in 2:
  var d:=float(i*2-1)
  var grip:=_grip(i)
  var heel:=grip-Vector3.UP*.055
  craft.rod(Vector3(d*.1,-.044,-.047),heel,.014,"Edge",EDGE)
  craft.rod(heel,grip+Vector3.UP*.054,.015,"Grip",LINING)
  craft.rod(grip+Vector3.UP*.054,Vector3(d*.09,.065,-.051),.014,"Edge",EDGE)
  craft.rod(Vector3(d*.021,.016,-.129),Vector3(d*.038,.039,-.123),.014,"Trim",GOLD,.009)
 var previous:=Vector3(-.119,.06,.022)
 for j in range(1,15):
  var arc:=PI*float(j)/14.
  var point:=Vector3(-.119*cos(arc),.06+.135*sin(arc),.022)
  var wrapped:=j>=6 and j<=9
  var radius:=.013 if wrapped else .010
  var overlap:=(point-previous).normalized()*.0016
  craft.rod(previous-overlap,point+overlap,radius,"Grip" if wrapped else "Edge",LINING if wrapped else EDGE)
  previous=point
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for part in craft.surfaces():
  var a: Array=part.mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  var normals: PackedVector3Array=a[Mesh.ARRAY_NORMAL]
  var indices: PackedInt32Array=a[Mesh.ARRAY_INDEX]
  for k in indices:
   st.set_color(part.color)
   st.set_normal(normals[k])
   st.add_vertex(vertices[k])
 st.index()
 return st.commit()
