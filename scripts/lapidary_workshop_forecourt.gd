extends RefCounted
## Original upper workyard detail. These are terrain overlays thinner than
## the walking step thresholds, not platforms. They never add collision or
## expand the shared workshop reservation or clear the user's own scenery.
const IV_SWATCH:=Color("7b8984")
const V_SWATCHES:=[Color("9b9a84"),Color("adb3a3"),Color("929e95"),Color("baa98c"),Color("939e99")]
const V_STONES:=[
 [Vector2(-.84,1.55),Vector2(-.56,1.47),Vector2(-.05,1.50),Vector2(-.037,1.72),
  Vector2(-.19,1.90),Vector2(-.72,1.91),Vector2(-.86,1.78)],
 [Vector2(.014,1.53),Vector2(.32,1.45),Vector2(.76,1.49),Vector2(.87,1.62),
  Vector2(.80,1.88),Vector2(.38,1.91),Vector2(.02,1.83)],
 [Vector2(-1.18,1.02),Vector2(-1.00,.91),Vector2(-.51,.96),Vector2(-.45,1.19),
  Vector2(-.50,1.42),Vector2(-.91,1.45),Vector2(-1.16,1.32)],
 [Vector2(-.40,1.00),Vector2(-.21,.82),Vector2(.29,.79),Vector2(.49,.96),
  Vector2(.44,1.37),Vector2(.25,1.43),Vector2(-.25,1.43),Vector2(-.41,1.30)],
 [Vector2(.55,1.00),Vector2(.74,.91),Vector2(1.12,.91),Vector2(1.23,1.08),
  Vector2(1.15,1.33),Vector2(.91,1.43),Vector2(.50,1.36)]
]
const MOSS_AT:=[Vector2(-1.43,.86),Vector2(-1.37,1.32),Vector2(-1.05,1.70),
 Vector2(1.39,.82),Vector2(1.44,1.35),Vector2(1.10,1.69)]
const _FACE_LIFT:=.010
const _EDGE_LIFT:=.0055

## Only live geometry, because the site terrain is needed to seat each vertex.
static func mount(parent:Node3D,land:Node3D,tier:int)->Node3D:
 if tier!=4 and tier!=5:return null
 var yard:=Node3D.new()
 yard.name="LapidaryForecourt"
 yard.set_meta("workshop_tier",tier)
 parent.add_child(yard)
 var plane:=SurfaceTool.new()
 plane.begin(Mesh.PRIMITIVE_TRIANGLES)
 if tier==4:
  for side:float in [-1.,1.]:
   for i in 3:
    var x:=side*(.36+.025*i)
    var z:=.86+float(i)*.345+(0.03 if side<0. else 0.)
    var base:=PackedVector2Array([Vector2(x-.105,z-.136),Vector2(x+.086,z-.147),
     Vector2(x+.122,z-.093),Vector2(x+.099,z+.139),Vector2(x-.087,z+.141),Vector2(x-.126,z+.080)])
    _stone(plane,yard,land,base,IV_SWATCH.lerp(Color("9ba398"),float(i)*.106),i)
 else:
  for i in V_STONES.size():
   _stone(plane,yard,land,PackedVector2Array(V_STONES[i]),V_SWATCHES[i],i)
 _finish(yard,plane,"QuarziticThreshold",false)
 if tier==5:
  var growth:=SurfaceTool.new()
  growth.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in MOSS_AT.size():_moss(growth,yard,land,MOSS_AT[i],i)
  _finish(yard,growth,"EdgeMoss",true)
 return yard

static func _ground(parent:Node3D,land:Node3D,xz:Vector2,lift:float)->Vector3:
 var world:=parent.to_global(Vector3(xz.x,0.,xz.y))
 var ground:float=land.walk_height_at(world.x,world.z)
 world.y=ground+lift
 return parent.to_local(world)

static func _triangle(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
 var normal:=(c-a).cross(b-a)
 if normal.length_squared()<1e-14:return
 if normal.y<0.:
  var tmp:=b
  b=c
  c=tmp
  normal=-normal
 s.set_normal(normal.normalized())
 s.set_color(color)
 for p:Vector3 in [a,b,c]:s.add_vertex(p)

static func _tess(s:SurfaceTool,parent:Node3D,land:Node3D,a:Vector2,b:Vector2,c:Vector2,h:float,color:Color)->void:
 # Midpoints also conform to terrain. This avoids flat cards cutting
 # through slopes and keeps every shown top vertex only 10 mm above land.
 var p:=_ground(parent,land,a,h)
 var q:=_ground(parent,land,b,h)
 var r:=_ground(parent,land,c,h)
 var pq:=_ground(parent,land,(a+b)*.5,h)
 var qr:=_ground(parent,land,(b+c)*.5,h)
 var rp:=_ground(parent,land,(c+a)*.5,h)
 _triangle(s,p,pq,rp,color.lightened(.022))
 _triangle(s,pq,q,qr,color)
 _triangle(s,rp,qr,r,color.darkened(.024))
 _triangle(s,pq,qr,rp,color.lightened(.010))

static func _stone(s:SurfaceTool,parent:Node3D,land:Node3D,outline:PackedVector2Array,base:Color,index:int)->void:
 var center:=Vector2.ZERO
 for p in outline:center+=p
 center/=float(outline.size())
 var inner:=PackedVector2Array()
 for p in outline:inner.append(center.lerp(p,.962))
 for i in outline.size():
  var j:=(i+1)%outline.size()
  var hi:=_ground(parent,land,inner[i],_FACE_LIFT)
  var hj:=_ground(parent,land,inner[j],_FACE_LIFT)
  var oi:=_ground(parent,land,outline[i],_EDGE_LIFT)
  var oj:=_ground(parent,land,outline[j],_EDGE_LIFT)
  var rim:=base.darkened(.14+float(i%3)*.026)
  _triangle(s,hi,oi,oj,rim)
  _triangle(s,hi,oj,hj,rim)
  _tess(s,parent,land,inner[i],inner[j],center, _FACE_LIFT,base.lightened(float((i+2*index)%4)*.022))
 # Subtle, sparse mica seams in the stone family; all same tessellated floor.
 if outline.size()<7 or index%2!=1:return
 var a:=center.lerp(inner[1],.70)
 var bend:=center.lerp(inner[2],.22)
 var b:=center.lerp(inner[4],.68)
 _vein(s,parent,land,a,bend,base.lightened(.115))
 _vein(s,parent,land,bend,b,base.lightened(.115))

static func _vein(s:SurfaceTool,parent:Node3D,land:Node3D,a:Vector2,b:Vector2,color:Color)->void:
 var width:=(b-a).orthogonal().normalized()*.004
 var p:=_ground(parent,land,a,_FACE_LIFT+.003)
 var q:=_ground(parent,land,b,_FACE_LIFT+.003)
 var r:=_ground(parent,land,b+width,_FACE_LIFT+.003)
 var t:=_ground(parent,land,a+width,_FACE_LIFT+.003)
 _triangle(s,p,q,r,color)
 _triangle(s,p,r,t,color)

static func _moss(s:SurfaceTool,parent:Node3D,land:Node3D,center:Vector2,index:int)->void:
 for i in 7:
  var angle:=float(index)*1.419+float(i)*2.398
  var d:=Vector2.from_angle(angle)
  var stem:=center+d*(.014+float(i)*.007)
  var width:=d.orthogonal()*(.011+float((index+i)%3)*.002)
  var base:=_ground(parent,land,stem-width,.004)
  var side:=_ground(parent,land,stem+width,.004)
  var tip:=_ground(parent,land,stem+d*.045,.018+float((i+index)%3)*.004)
  var color:=Color("566b40").lerp(Color("79935b"),float((i+2*index)%6)*.130)
  _triangle(s,base,tip,side,color)

static func _finish(parent:Node3D,s:SurfaceTool,label_:String,double_sided:bool)->void:
 var mesh:=s.commit()
 if not mesh:return
 var item:=MeshInstance3D.new()
 item.name=label_
 item.mesh=mesh
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.roughness=.94
 if double_sided:mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 item.material_override=mat
 parent.add_child(item)