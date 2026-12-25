extends Node3D
## Freight court with one source for visual footprint, physical pavement and navigation.
const Layout:=preload("res://scripts/ranch_layout.gd")
const LEFT:=18.0
const RIGHT:=23.8
const Z:=22.9+Layout.FREIGHT_SHIFT.y
const RADIUS:=3.3
const HALF:=2.1
const LIFT:=.045
const STEP:=.5
const BOUNDS:=Rect2(Vector2(5.5,11.5)+Layout.FREIGHT_SHIFT,Vector2(28.,19.))
const LINKS:=[Vector3(7.573,27.856+Layout.FREIGHT_SHIFT.y,1.5),Vector3(9.8,28.4+Layout.FREIGHT_SHIFT.y,1.5),Vector3(12.,28.3+Layout.FREIGHT_SHIFT.y,1.5),Vector3(15.3,26.7+Layout.FREIGHT_SHIFT.y,1.5),Vector3(18.,26.2+Layout.FREIGHT_SHIFT.y,1.5)]
# The two obsolete east-pasture spurs are retired; keep the real pickup loop.
const Yard=preload("res://scripts/farm_yard.gd")
var installed:=false
var withheld:=""
var yard:Node3D
var orchard:Node3D
var surface:ArrayMesh
var region:NavigationRegion3D
var body:StaticBody3D
var vertices:=PackedVector3Array()
var indices:=PackedInt32Array()
var ids:Dictionary={}
var world:Node3D
static func line_distance(p:Vector2,line:Array)->float:
 var nearest:=INF
 for i in line.size()-1:
  var A:Vector3=line[i];var B:Vector3=line[i+1]
  var a:=Vector2(A.x,A.y);var d:=Vector2(B.x-A.x,B.y-A.y)
  nearest=minf(nearest,p.distance_to(a+d*clampf((p-a).dot(d)/d.length_squared(),0.,1.))-A.z)
 return nearest
static func edge(p:Vector2)->float:
 if not BOUNDS.has_point(p):return INF
 var ring:=absf(p.distance_to(Vector2(clampf(p.x,LEFT,RIGHT),Z))-RADIUS)-HALF
 return minf(ring,line_distance(p,LINKS))
static func loop_points(n:=16)->Array[Vector2]:
 var route:Array[Vector2]=[Vector2(LEFT,Z-RADIUS),Vector2(RIGHT,Z-RADIUS)]
 for i in range(1,n+1):
  var a:float=-PI*.5+PI*i/n;route.append(Vector2(RIGHT+RADIUS*cos(a),Z+RADIUS*sin(a)))
 route.append(Vector2(LEFT,Z+RADIUS))
 for i in range(1,n+1):
  var a:float=PI*.5+PI*i/n;route.append(Vector2(LEFT+RADIUS*cos(a),Z+RADIUS*sin(a)))
 return route
# Shared travel reservations consume the same authored curve and width.
static func route_sections()->Array:
 var links:Array[Vector2]=[]
 for point:Vector3 in LINKS:links.append(Vector2(point.x,point.y))
 return [[loop_points(24),HALF*2.],[links,LINKS[0].z*2.]]

func _property_conflict()->String:
 var farm:Node=world.get_node("/root/Farm")
 if not world.pickup_uses_street:return "existing freight yard retained"
 for key:Vector2i in farm.yard.cells:
  if edge(Yard.center(key))<Yard.TILE*.72:return "existing player paving retained"
 for d:Dictionary in farm.progress_data.get("decor",[]):
  var rr:float=farm.journey.DECOR.get(d.get("key",""),{}).get("radius",.4)
  if edge(Vector2(d.x,d.z))<rr+.12:return "existing player furnishing retained"
 for id:String in world.buildings.sites:
  if world.buildings.horizontal(id).length_squared()<.001 and world.buildings.turns(id)==0:continue
  var rect:Rect2=world.buildings.footprint(id).intersection(BOUNDS)
  if not rect.has_area():continue
  for iz in range(ceili(rect.size.y/.25)+1):
   for ix in range(ceili(rect.size.x/.25)+1):
    if edge(rect.position+Vector2(minf(ix*.25,rect.size.x),minf(iz*.25,rect.size.y)))<.20:return "existing moved building retained"
 return ""
func _index(p:Vector2)->int:
 var key:=Vector2i((p*10000.).round())
 if ids.has(key):return ids[key]
 var i:=vertices.size()
 ids[key]=i;vertices.append(Vector3(p.x,world.height_at(p.x,p.y)+LIFT,p.y))
 return i
func _clip(a:Vector2,b:Vector2,c:Vector2,da:float,db:float,dc:float)->void:
 if minf(da,minf(db,dc))>0.:return
 var pts:=[a,b,c];var ds:=[da,db,dc];var polygon:=PackedInt32Array()
 for k in 3:
  var l:=(k+1)%3;var e:float=ds[k];var f:float=ds[l]
  if e<=0.:polygon.append(_index(pts[k]))
  if (e<0. and f>0.) or (e>0. and f<0.):
   var v:Vector2=pts[k];polygon.append(_index(v.lerp(pts[l],e/(e-f))))
 for k in range(1,polygon.size()-1):
  var i:=polygon[0];var j:=polygon[k];var n:=polygon[k+1]
  if i!=j and j!=n and i!=n and (vertices[j]-vertices[i]).cross(vertices[n]-vertices[i]).length_squared()>1e-10:
   indices.append_array(PackedInt32Array([i,j,n]))
func build(w:Node3D)->void:
 world=w;name="SouthernServiceRoads"
 withheld=_property_conflict()
 if not withheld.is_empty():return
 var nx:=roundi(BOUNDS.size.x/STEP);var nz:=roundi(BOUNDS.size.y/STEP)
 var ds:=PackedFloat32Array();ds.resize((nx+1)*(nz+1))
 for z in nz+1:
  for x in nx+1:
   var p:=BOUNDS.position+Vector2(x,z)*STEP
   ds[z*(nx+1)+x]=edge(p) if BOUNDS.has_point(p) else 2.
 var nav_cells:Array[PackedInt32Array]=[]
 for z in nz:
  var first:=-1
  for x in nx:
   var k:=z*(nx+1)+x;var a:=BOUNDS.position+Vector2(x,z)*STEP
   var b:=a+Vector2(STEP,0);var c:=b+Vector2(0,STEP);var d:=a+Vector2(0,STEP)
   _clip(a,b,c,ds[k],ds[k+1],ds[k+nx+2]);_clip(a,c,d,ds[k],ds[k+nx+2],ds[k+nx+1])
   if maxf(ds[k],maxf(ds[k+1],maxf(ds[k+nx+2],ds[k+nx+1])))<=0.:nav_cells.append(PackedInt32Array([_index(a),_index(b),_index(c),_index(d)]))
   var covered:=minf(ds[k],minf(ds[k+1],minf(ds[k+nx+2],ds[k+nx+1])))<=0.
   if covered and first<0:first=x
   if first>=0 and (not covered or x==nx-1):
    # Placement-only: never make a road an impassable player obstacle.
    world.buildings._obstacles.append(Rect2(BOUNDS.position+Vector2(first,z)*STEP,Vector2((x-first+(1 if covered else 0))*STEP,STEP)));first=-1
 var arr:=[];arr.resize(Mesh.ARRAY_MAX);arr[Mesh.ARRAY_VERTEX]=vertices;arr[Mesh.ARRAY_INDEX]=indices
 var normals:=PackedVector3Array();normals.resize(vertices.size());normals.fill(Vector3.UP);arr[Mesh.ARRAY_NORMAL]=normals
 surface=ArrayMesh.new();surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 var road:=MeshInstance3D.new();road.name="CompactedLane";road.mesh=surface;road.material_override=world.ground_material;road.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(road)
 body=StaticBody3D.new();body.name="Pavement";add_child(body)
 var coll:=CollisionShape3D.new();coll.shape=surface.create_trimesh_shape();body.add_child(coll)
 region=NavigationRegion3D.new();region.name="ServiceLaneNavigation"
 var nav:=NavigationMesh.new();nav.vertices=vertices
 # One conservative half-metre traversable cell instead of thin shoreline triangles.
 for cell:PackedInt32Array in nav_cells:nav.add_polygon(cell)
 region.navigation_mesh=nav;region.use_edge_connections=false;add_child(region)
 _bind_meadow()
 installed=true;ids.clear()
 yard=preload("res://scripts/freight_rain_garden.gd").new();add_child(yard);yard.build(world)
 orchard=preload("res://scripts/j9_orchard_court.gd").new();add_child(orchard);orchard.build(world)
func _bind_meadow()->void:
 var width:=168;var height:=114
 var data:=PackedByteArray();data.resize(width*height)
 for iy in height:
  for ix in width:
   var p:=BOUNDS.position+Vector2((ix+.5)/width,(iy+.5)/height)*BOUNDS.size
   data[iy*width+ix]=roundi(clampf(.5+edge(p),0.,1.)*255.)
 var mask:=ImageTexture.create_from_image(Image.create_from_data(width,height,false,Image.FORMAT_L8,data))
 for mat:ShaderMaterial in [world.ground_material,world.grass_material,world.forest_grass_material]:
  if mat:
   mat.set_shader_parameter("service_loop_axis",Vector4(LEFT,RIGHT,Z,RADIUS))
   mat.set_shader_parameter("service_road_field",mask)
   mat.set_shader_parameter("service_road_bounds",Vector4(BOUNDS.position.x,BOUNDS.position.y,BOUNDS.size.x,BOUNDS.size.y))

func set_full_view(enabled:bool)->void:
 visible=enabled
 if not installed:return
 if yard:yard.set_full_view(enabled)
 region.enabled=enabled
 body.collision_layer=1 if enabled else 0
 # The compact floating island deliberately omits this part of the landscape.
 # Disable the stamped grass/terrain mask too, not just the visible road mesh.
 var limits:=Vector4(BOUNDS.position.x,BOUNDS.position.y,BOUNDS.size.x,BOUNDS.size.y) if enabled else Vector4.ZERO
 for mat:ShaderMaterial in [world.ground_material,world.grass_material,world.forest_grass_material]:
  if mat:mat.set_shader_parameter("service_road_bounds",limits)
