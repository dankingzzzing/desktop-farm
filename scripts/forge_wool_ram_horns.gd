extends RefCounted
## Paired keratin curls of the final wool form. The spiral throat is empty geometry.
## Coordinates are local to the vertical display (+Z is the viewer).
const SIDES := 9
# x, y, z, outer radius. From the buried brow root to the free inner hook.
const GUIDE := [
 Vector4(.275,1.252,-.101,.099), Vector4(.339,1.357,-.076,.112),
 Vector4(.447,1.422,-.048,.116), Vector4(.565,1.437,-.020,.108),
 Vector4(.674,1.397,.006,.105), Vector4(.741,1.314,.033,.094),
 Vector4(.757,1.213,.058,.080), Vector4(.714,1.121,.083,.068),
 Vector4(.630,1.073,.105,.059), Vector4(.550,1.094,.122,.050),
 Vector4(.514,1.160,.139,.043), Vector4(.536,1.228,.154,.036),
 Vector4(.591,1.256,.166,.031), Vector4(.642,1.232,.179,.025),
 Vector4(.655,1.188,.192,.019), Vector4(.629,1.159,.205,.012),
 Vector4(.608,1.165,.213,.002)
]

static func build(root:Node3D) -> void:
 var mat := StandardMaterial3D.new()
 mat.resource_name="Ram horn / burnished amber"
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=.82
 mat.metallic_specular=.17
 for sign_x:float in [-1.,1.]:
  var mesh := _horn(sign_x)
  mesh.surface_set_material(0,mat)
  var inst:=MeshInstance3D.new()
  inst.name="AmberInvoluteLeft" if sign_x<0 else "AmberInvoluteRight"
  inst.mesh=mesh
  root.add_child(inst)

static func _xyz(k:Vector4, sx:float)->Vector3:
 return Vector3(k.x*sx,k.y,k.z)

static func _horn(sx:float)->ArrayMesh:
 var centers:=PackedVector3Array()
 var widths:=PackedFloat32Array()
 var rows:Array[PackedVector3Array]=[]
 # Separate amber planes at growth zones: a shallow raised lip, not striping.
 for i in range(GUIDE.size()-1):
  var a:=_xyz(GUIDE[maxi(0,i-1)],sx)
  var b:=_xyz(GUIDE[i],sx)
  var c:=_xyz(GUIDE[i+1],sx)
  var d:=_xyz(GUIDE[mini(i+2,GUIDE.size()-1)],sx)
  for f:float in [0.,.48]:
   centers.append(b.cubic_interpolate(c,a,d,f))
   var radius:=lerpf(GUIDE[i].w,GUIDE[i+1].w,f)
   if i<11 and f==0.:radius*=1.026
   widths.append(radius)
 centers.append(_xyz(GUIDE[-1],sx))
 widths.append(GUIDE[-1].w)
 for i in centers.size():
  var tan_path:Vector3=(centers[mini(i+1,centers.size()-1)]-centers[maxi(i-1,0)]).normalized()
  var side:Vector3=tan_path.cross(Vector3.BACK).normalized()*sx
  var face:Vector3=tan_path.cross(side).normalized()*sx
  if face.z<0.: face=-face
  var row:=PackedVector3Array()
  for j in SIDES:
   var t:=TAU*j/float(SIDES)+.09
   row.append(centers[i]+widths[i]*(side*cos(t)+face*.88*sin(t)))
  rows.append(row)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(rows.size()-1):
  for j in SIDES:
   var k:=(j+1)%SIDES
   var a:Vector3=rows[i][j]
   var b:Vector3=rows[i+1][j]
   var c:Vector3=rows[i+1][k]
   var d:Vector3=rows[i][k]
   var out:Vector3=((a+b+c+d)*.25-(centers[i]+centers[i+1])*.5).normalized()
   # Natural sun-gold outside and tawny amber under the receding curl.
   var light:=clampf(.52+.29*out.y+.17*out.z+.083*sin(j*1.71+floori(i/2.)*1.79),0.,1.)
   var tint:=Color("86542d").lerp(Color("eab46b"),light)
   if i%4==1: tint=tint.darkened(.045)
   _tri(st,a,b,c,tint,out)
   _tri(st,a,c,d,tint,out)
 for j in SIDES:
  var k:=(j+1)%SIDES
  _tri(st,centers[0],rows[0][j],rows[0][k],Color("a06e42"),centers[0]-centers[1])
  _tri(st,centers[-1],rows[-1][j],rows[-1][k],Color("dba462"),centers[-1]-centers[-2])
 return st.commit()

static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color,out:Vector3)->void:
 var n:Vector3=(c-a).cross(b-a)
 if n.length_squared()<0.00000000000001:return
 if n.dot(out)<0.:
  var temp:=c
  c=b
  b=temp
  n=-n
 n=n.normalized()
 for p:Vector3 in [a,b,c]:
  st.set_color(col)
  st.set_normal(n)
  st.add_vertex(p)
