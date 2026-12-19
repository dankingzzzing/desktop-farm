extends RefCounted
## Original, shared gingerbread-round rocks for the existing road pockets.
## Real low bevels with buried collars, not scattered balls or flat decals.
const SIDES:=12
const OUTLINES:=[[1.0,.82,.91,1.04,.89,.94,.98,.85,.94,1.11,.93,.91],
 [1.02,.92,.81,.72,.85,.98,.99,.93,.81,.84,.96,1.03],
 [1.03,.91,.77,1.02,.87,.84,1.05,.89,.75,.96,.82,.86]]
const DIMENSIONS:=[Vector3(.170,.083,.123),Vector3(.153,.103,.121),Vector3(.154,.084,.141)]
# Each ring has radius, relative height, and vertical normal; lower ring sinks
# into the soil even at the steepest existing shoulder pitch.
const RINGS:=[Vector3(.65,-.45,-.30),Vector3(1.0,-.01,.03),
 Vector3(.93,.55,.39),Vector3(.67,.88,.75),Vector3(.34,.97,.94)]
const ROAD:=[Color("a18b68"),Color("b3a481"),Color("8e8771")]
const GARDEN:=[Color("a9a181"),Color("b3ad91"),Color("929179")]

static func shape(index:int) -> ArrayMesh:
 var dim: Vector3=DIMENSIONS[index]
 var outline:Array=OUTLINES[index]
 var verts:=PackedVector3Array()
 var normals:=PackedVector3Array()
 var tris:=PackedInt32Array()
 for j in RINGS.size():
  var ring:Vector3=RINGS[j]
  for i in SIDES:
   var angle:=TAU*float(i)/SIDES
   var r:=ring.x*float(outline[i])
   var n:=Vector2(cos(angle),sin(angle))
   var offset:float=ring.y*.020
   var y:=ring.y*dim.y+sin(angle*2.+float(index))*.009*ring.x
   verts.append(Vector3(n.x*dim.x*r+offset,y,n.y*dim.z*r-offset*.24))
   normals.append(Vector3(n.x*(1.-absf(ring.z))*1.13,ring.z,n.y*(1.-absf(ring.z))*1.24).normalized())
 for j in RINGS.size()-1:
  for i in SIDES:
   var k:=j*SIDES+i
   var k_next:=j*SIDES+(i+1)%SIDES
   tris.append_array(PackedInt32Array([k,k_next,k+SIDES,k_next,k_next+SIDES,k+SIDES]))
 var top:=verts.size()
 verts.append(Vector3(.019,dim.y,-.006))
 normals.append(Vector3.UP)
 for i in SIDES:
  var a:=(RINGS.size()-1)*SIDES+i
  var b:=(RINGS.size()-1)*SIDES+(i+1)%SIDES
  tris.append_array(PackedInt32Array([a,b,top]))
 var array:Array=[]
 array.resize(Mesh.ARRAY_MAX)
 array[Mesh.ARRAY_VERTEX]=verts
 array[Mesh.ARRAY_NORMAL]=normals
 array[Mesh.ARRAY_INDEX]=tris
 var mesh:=ArrayMesh.new()
 mesh.resource_name=["Baked clay pebble","Rounded creek stone","Flat triangular chip"][index]
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,array)
 return mesh

static func material(index:int,garden:bool) -> StandardMaterial3D:
 var mat:=StandardMaterial3D.new()
 mat.roughness=.98
 mat.albedo_color=GARDEN[index] if garden else ROAD[index]
 return mat
