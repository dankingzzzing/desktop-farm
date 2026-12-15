extends RefCounted

# Small editable shape builder. Parts are merged by material before display.
var groups: Dictionary={}
func add(mesh: Mesh,t: Transform3D,label: String,color: Color):
 # append_from does not synthesize indices for an unindexed source. Mixing a
 # hand-built surface with BoxMesh/CylinderMesh would silently drop its faces.
 var arrays=mesh.surface_get_arrays(0)
 if arrays[Mesh.ARRAY_INDEX]==null or arrays[Mesh.ARRAY_INDEX].is_empty():
  var indexed=SurfaceTool.new();indexed.create_from(mesh,0);indexed.index();mesh=indexed.commit()
 if not groups.has(label):
  var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES);groups[label]={"tool":tool,"color":color}
 groups[label]["tool"].append_from(mesh,0,t)
func box(p: Vector3,s: Vector3,label: String,color: Color):
 var m=BoxMesh.new();m.size=s;add(m,Transform3D(Basis.IDENTITY,p),label,color)
func rounded_box(p: Vector3,s: Vector3,bevel: float,label: String,color: Color):
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var half=s*.5;var inner=(half-Vector3.ONE*bevel).max(Vector3.ZERO)
 for axis in 3:
  for side in [-1.,1.]:
   for y in 6:
    for x in 6:
     var corners=[]
     for uv in [Vector2(x,y),Vector2(x+1,y),Vector2(x+1,y+1),Vector2(x,y+1)]:
      var point=Vector3.ZERO;point[axis]=half[axis]*side;point[(axis+1)%3]=lerpf(-half[(axis+1)%3],half[(axis+1)%3],uv.x/6.);point[(axis+2)%3]=lerpf(-half[(axis+2)%3],half[(axis+2)%3],uv.y/6.)
      var nearest=point.clamp(-inner,inner);var normal=(point-nearest).normalized();corners.append([nearest+normal*bevel,normal])
     for i in ([0,2,1,0,3,2] if side>0 else [0,1,2,0,2,3]):st.set_normal(corners[i][1]);st.add_vertex(p+corners[i][0])
 add(st.commit(),Transform3D.IDENTITY,label,color)
func egg(p: Vector3,s: Vector3,label: String,color: Color,rotation: Basis=Basis.IDENTITY,detail: int=12):
 var m=SphereMesh.new();m.radius=.5;m.height=1.;m.radial_segments=detail;m.rings=maxi(4,int(detail/2.0))
 add(m,Transform3D(rotation.scaled_local(s),p),label,color)
func rod(a: Vector3,b: Vector3,r: float,label: String,color: Color,top: float=-1.,detail: int=8):
 var d=b-a
 if d.length()<.0001:return
 var m=CylinderMesh.new();m.bottom_radius=r;m.top_radius=r if top<0. else top;m.height=d.length();m.radial_segments=detail
 add(m,Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())),(a+b)*.5),label,color)
func leaf(a: Vector3,b: Vector3,c: Vector3,width: float,label: String,color: Color,twist: float=0.):
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var along=(c-a).normalized();var wing=along.cross(Vector3.UP)
 if wing.length()<.01:wing=Vector3.RIGHT
 wing=wing.normalized().rotated(along,twist)
 for segment in 7:
  for side in [-1.,1.]:
   var v=[];var uv=[]
   for sample in [[segment,0.],[segment,side],[segment+1,side],[segment+1,0.]]:
    var t=float(sample[0])/7.;var point=(1.-t)*(1.-t)*a+2.*(1.-t)*t*b+t*t*c
    var shape=pow(maxf(0.,sin(PI*t)),.75);point+=wing*float(sample[1])*width*shape
    point.y-=absf(float(sample[1]))*width*shape*.22
    v.append(point);uv.append(Vector2(.5+float(sample[1])*.5,t))
   for order in [[0,2,1],[0,3,2],[0,1,2],[0,2,3]]:
    # Godot treats clockwise faces as front-facing. Keep both sides, but
    # omit the collapsed triangles at the two pointed ends of a blade.
    var normal=(v[order[2]]-v[order[0]]).cross(v[order[1]]-v[order[0]])
    if normal.length_squared()<1e-16:continue
    normal=normal.normalized()
    for i in order:st.set_normal(normal);st.set_uv(uv[i]);st.add_vertex(v[i])
 add(st.commit(),Transform3D.IDENTITY,label,color)
func surfaces() -> Array:
 var result=[]
 for key in groups:
  var mesh: ArrayMesh=groups[key]["tool"].commit();mesh.resource_name=key
  result.append({"mesh":mesh,"transform":Transform3D.IDENTITY,"key":key,"color":groups[key]["color"]})
 return result
func mount(parent: Node3D,materials: Dictionary={}) -> Array[MeshInstance3D]:
 var result: Array[MeshInstance3D]=[]
 for part in surfaces():
  var n=MeshInstance3D.new();n.name=part["key"];n.mesh=part["mesh"]
  if materials.has(part["key"]):n.material_override=materials[part["key"]]
  else:
   var m=StandardMaterial3D.new();m.albedo_color=part["color"];m.roughness=.88;m.resource_name=part["key"];n.material_override=m
  parent.add_child(n);result.append(n)
 return result
