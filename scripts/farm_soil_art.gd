extends RefCounted
## Formed soil uses the original contact profile, with a low relief at the
## sloped shoulder. Shared mesh; individual moisture and seed state stay on material.
const HALF_WIDTH:=.85
const CORE_Z:=.75
const CORNER:=.15
const CUT_X:=48
const CUT_Z:=32
const SKIRT:=-.054
static var _mesh: ArrayMesh

static func surface_height(x: float,z: float) -> float:
 var q:=Vector2(absf(x)-(HALF_WIDTH-CORNER),absf(z)-CORE_Z)
 var edge:=q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.)-CORNER
 var bank:=smoothstep(0.,.13,-edge)
 var rows:=.5+.5*cos(x*TAU/.53)
 return .006+(.095+.016*rows)*bank

static func _point(x:float,z:float) -> Vector3:
 # Only the lower lip varies. The existing ridges, plant heights, wetting
 # positions and movement keep their original mathematical surface.
 var y:=surface_height(x,z)
 var shoulder:=smoothstep(.012,.023,y)*(1.-smoothstep(.045,.069,y))
 var undulation:=sin(z*19.+x*10.7)*.003+sin(z*44.-x*21.)*.0015
 return Vector3(x,y+undulation*shoulder,z)

static func _normal(x:float,z:float) -> Vector3:
 const E:=.002
 var dx:=(_point(x+E,z).y-_point(x-E,z).y)/(2.*E)
 var dz:=(_point(x,z+E).y-_point(x,z-E).y)/(2.*E)
 return Vector3(-dx,1.,-dz).normalized()

# Four exact segments describe the sloping outer shoulder; keep the same
# count of triangles but align its plateau boundary instead of interpolating
# blindly across the sharp transition. This retains millimetric crop contact.
static func _axis(index:int,cuts:int,knot:float,outer:float)->float:
 var middle:=float(cuts)*.5
 var sample:=absf(float(index)-middle)
 var inner:=middle-4.
 var distance:=lerpf(0.,knot,sample/inner) if sample<=inner else lerpf(knot,outer,(sample-inner)/4.)
 return signf(float(index)-middle)*distance


static func mesh() -> ArrayMesh:
 if is_instance_valid(_mesh):return _mesh
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const ROW:=CUT_Z+1
 var index:=0
 for ix in range(CUT_X+1):
  var x:=_axis(ix,CUT_X,HALF_WIDTH-CORNER,HALF_WIDTH)
  var beyond:=maxf(0.,absf(x)-(HALF_WIDTH-CORNER))
  var cap:=CORE_Z+sqrt(maxf(0.,CORNER*CORNER-beyond*beyond))
  for iz in ROW:
   var z:=_axis(iz,CUT_Z,cap-.13,cap)
   st.set_normal(_normal(x,z))
   st.add_vertex(_point(x,z))
   if ix<CUT_X and iz<CUT_Z:
    st.add_index(index)
    st.add_index(index+ROW)
    st.add_index(index+1)
    st.add_index(index+ROW)
    st.add_index(index+ROW+1)
    st.add_index(index+1)
   index+=1
 # Sweep the actual perimeter once for the side faces; a vertical buried
 # skirt conceals daylight in the contact shadow on angled terrain.
 var perimeter:=PackedVector3Array()
 for ix in range(CUT_X+1):perimeter.append(_edge(ix,false))
 for iz in range(1,CUT_Z):perimeter.append(_point(HALF_WIDTH,_axis(iz,CUT_Z,CORE_Z-.13,CORE_Z)))
 for ix in range(CUT_X,-1,-1):perimeter.append(_edge(ix,true))
 for iz in range(CUT_Z-1,0,-1):perimeter.append(_point(-HALF_WIDTH,_axis(iz,CUT_Z,CORE_Z-.13,CORE_Z)))
 for i in perimeter.size():
  var p:=perimeter[i]
  var next:=perimeter[(i+1)%perimeter.size()]
  var local_wall:=Vector3(next.z-p.z,0.,p.x-next.x).normalized()
  for vertex in [p,Vector3(p.x,SKIRT,p.z),next,next,Vector3(p.x,SKIRT,p.z),Vector3(next.x,SKIRT,next.z)]:
   st.set_normal(local_wall)
   st.add_vertex(vertex)
   st.add_index(index);index+=1
 _mesh=st.commit()
 return _mesh

static func _edge(ix:int,north:bool) -> Vector3:
 var x:=_axis(ix,CUT_X,HALF_WIDTH-CORNER,HALF_WIDTH)
 var beyond:=maxf(0.,absf(x)-(HALF_WIDTH-CORNER))
 var z:=CORE_Z+sqrt(maxf(0.,CORNER*CORNER-beyond*beyond))
 return _point(x,z if north else -z)
