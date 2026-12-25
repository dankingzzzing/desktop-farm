extends RefCounted

const Layout=preload("res://scripts/ranch_layout.gd")
const FIELD_STEP:=.32
static var _source: Dictionary={}
static var _outline:=PackedVector2Array()
static var _field_cache:Dictionary={}
const EARTH_DEPTH:=.86

static func data() -> Dictionary:
 if _source.is_empty():
  _source=JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/compact_land.json"))
  for p in _source["outline"]:_outline.append(Vector2(p[0],p[1]))
 return _source

static func contains(p: Vector2) -> bool:
 data()
 return Layout.FIELD_LAND.has_point(p) or Geometry2D.is_point_in_polygon(p,_outline)

static func _grid(vertices:Array,triangles:Array,rows:Array)->void:
 # Both extensions share exact seam samples, including the irregular old
 # southern shoreline and every vertex of the original eastern edge.
 var base:=vertices.size()
 var columns:int=rows[0].size()
 for row:Array in rows:vertices.append_array(row)
 for z in rows.size()-1:
  for x in columns-1:
   var a:=base+z*columns+x
   var b:=a+1
   var c:=a+columns
   triangles.append([a,b,c]);triangles.append([b,c+1,c])

static func _field_extension(outline: Array) -> Dictionary:
 if not _field_cache.is_empty():return _field_cache
 # The old island has a curved southern edge and an exactly vertical east
 # edge. Extend both: enlarging the old rectangle alone leaves the third
 # field row floating outside the desktop island. No old terrain vertices
 # are removed, moved, or changed into a giant triangle.
 var land:=Layout.FIELD_LAND
 var first:=-1
 var corner:=-1
 var last:=-1
 for i in outline.size():
  var p:Array=outline[i]
  if is_equal_approx(float(p[0]),land.position.x) and float(p[1])>0.:first=i
  if is_equal_approx(float(p[0]),16.5) and corner<0 and float(p[1])>9.:corner=i
  if is_equal_approx(float(p[0]),16.5) and is_equal_approx(float(p[1]),land.position.y):last=i
 assert(first>=0 and corner>first and last>corner)
 var shore:=outline.slice(first,corner+1)
 var south_rows:Array=[]
 var south_steps:=ceili((land.end.y-float(shore[0][1]))/FIELD_STEP)
 for i in south_steps+1:
  var row:Array=[]
  var t:=float(i)/south_steps
  for point:Array in shore:
   row.append([float(point[0]),lerpf(float(point[1]),land.end.y,t)])
  south_rows.append(row)
 # The east grid begins on the original seam and its continuation across
 # the new south grid. This is watertight at the L-shaped inner join.
 var east_z:Array[float]=[]
 for i in range(last,corner-1,-1):east_z.append(float(outline[i][1]))
 for i in range(1,south_rows.size()):east_z.append(float(south_rows[i][-1][1]))
 var east_rows:Array=[]
 var east_steps:=ceili((land.end.x-16.5)/FIELD_STEP)
 for z:float in east_z:
  var row:Array=[]
  for i in east_steps+1:row.append([lerpf(16.5,land.end.x,float(i)/east_steps),z])
  east_rows.append(row)
 var vertices:Array=[]
 var triangles:Array=[]
 _grid(vertices,triangles,south_rows)
 _grid(vertices,triangles,east_rows)
 # Replace only the connected original outline arc. All north/west edge
 # vertices stay in their original order, including the north-bank seam.
 var border:=outline.slice(0,first)
 for i in range(south_rows.size()-1):border.append(south_rows[i][0])
 border.append_array(south_rows[-1])
 border.append_array(east_rows[-1].slice(1))
 for i in range(east_rows.size()-2,-1,-1):border.append(east_rows[i][-1])
 for i in range(east_steps-1,-1,-1):border.append(east_rows[0][i])
 border.append_array(outline.slice(last+1))
 _field_cache={"outline":border,"vertices":vertices,"triangles":triangles}
 return _field_cache

# The woodland hides in desktop mode, but the north rabbit gate remains playable.
# Extrude its terrain, not the movable pen. Use the original seam, in outline
# order (east to west), so the grass, cut wall and underside meet vertex for vertex.
static func _north_bank(outline: Array) -> Dictionary:
 var pen:=Rect2(9.,-17.2,7.,4.6) # original north turf seam, not the relocated rabbit habitat
 var first:=-1
 var last:=-1
 for i in outline.size():
  var p: Array=outline[i]
  if is_equal_approx(p[1],-13.2) and p[0]>=pen.position.x-1.35 and p[0]<=pen.end.x+.51:
   if first<0:first=i
   last=i
 assert(first>=0 and last>first)
 var columns:=last-first+1
 var seam_z: float=outline[first][1]
 var depth:=seam_z-pen.position.y+.86
 var rows:=ceili(depth/.29)
 var vertices: Array=[]
 var triangles: Array=[]
 for row in rows+1:
  var t:=float(row)/rows
  # Ease the two shoulders into a shallow, uneven turf crown behind the hutch.
  var rim:=smoothstep(.77,1.,t)
  for col in columns:
   var u:=float(col)/(columns-1)
   var x: float=outline[first+col][0]
   var shoulder:=absf(u*2.-1.)
   x+=lerpf(-.33,.49,u)*rim+(.21*u+.065)*sin(PI*t)
   var z:=seam_z-depth*t+rim*(.43*pow(shoulder,9.)+.11*sin(u*TAU+.4))
   vertices.append([x,z])
   if row==0 or col==0:continue
   var d:=row*columns+col
   triangles.append([d-columns-1,d-columns,d-1])
   triangles.append([d-columns,d,d-1])
 var border:=outline.slice(0,first)
 for row in rows:border.append(vertices[row*columns])
 border.append_array(vertices.slice(rows*columns))
 for row in range(rows-1,-1,-1):border.append(vertices[(row+1)*columns-1])
 border.append_array(outline.slice(last+1))
 return {"outline":border,"vertices":vertices,"triangles":triangles}

static func surface(world: Node3D,source: Dictionary,underside: bool=false,under_field: bool=false) -> ArrayMesh:
 var vertices:=PackedVector3Array();var normals:=PackedVector3Array();var uvs:=PackedVector2Array();var indices:=PackedInt32Array()
 for row in source["vertices"]:
  var p:=Vector2(row[0],row[1]);var y: float=world.height_at(p.x,p.y)-(EARTH_DEPTH if underside else 0.0)
  if under_field and Layout.FIELD_LAND.has_point(p):y-=.025
  vertices.append(Vector3(p.x,y,p.y));normals.append(Vector3.DOWN if underside else world.meadow_normal(p.x,p.y));uvs.append(p*.15)
 for face in source["triangles"]:
  if not underside:indices.append_array(PackedInt32Array(face))
  else:indices.append_array(PackedInt32Array([face[2],face[1],face[0]]))
 var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_TEX_UV]=uvs;arrays[Mesh.ARRAY_INDEX]=indices
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);return mesh

static func edge(world: Node3D,points: Array,material: Material,only_outer: bool=false) -> MeshInstance3D:
 var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var arc:=0.0
 for i in points.size():
  var a:=Vector2(points[i][0],points[i][1]);var b:=Vector2(points[(i+1)%points.size()][0],points[(i+1)%points.size()][1])
  if only_outer and ((is_equal_approx(a.x,b.x) and (is_equal_approx(a.x,-16.5) or is_equal_approx(a.x,16.5))) or (is_equal_approx(a.y,b.y) and (is_equal_approx(a.y,-13.2) or is_equal_approx(a.y,13.2)))):continue
  var length:=a.distance_to(b)
  for band in 3:
   var da: float=[0.,.10,.32,EARTH_DEPTH][band];var db: float=[0.,.10,.32,EARTH_DEPTH][band+1]
   var ta:=Vector3(a.x,world.height_at(a.x,a.y)+.001-da,a.y);var tb:=Vector3(b.x,world.height_at(b.x,b.y)+.001-da,b.y)
   var ba:=Vector3(a.x,world.height_at(a.x,a.y)+.001-db,a.y);var bb:=Vector3(b.x,world.height_at(b.x,b.y)+.001-db,b.y)
   var triangle: Array=[ta,tb,bb,ta,bb,ba]
   var coords: Array=[Vector2(arc,da),Vector2(arc+length,da),Vector2(arc+length,db),Vector2(arc,da),Vector2(arc+length,db),Vector2(arc,db)]
   for j in 6:tool.set_uv(coords[j]);tool.add_vertex(triangle[j])
  arc+=length
 tool.generate_normals();var node:=MeshInstance3D.new();node.mesh=tool.commit();node.material_override=material;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;return node

static func build(world: Node3D) -> void:
 var source:=data();var ground:=MeshInstance3D.new();ground.name="CompactFarmGround"
 ground.mesh=surface(world,source["main"]);ground.material_override=world.ground_material;ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 world.ground_root.add_child(ground)
 var field:=_field_extension(source["main"]["outline"])
 var field_ground:=MeshInstance3D.new()
 field_ground.name="FieldExtensionGround";field_ground.mesh=surface(world,field)
 field_ground.material_override=world.ground_material;field_ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 world.ground_root.add_child(field_ground)
 world.background_land=MeshInstance3D.new();world.background_land.name="CompactWoodlandGround"
 world.background_land.mesh=surface(world,source["background"],false,true);world.background_land.material_override=world.ground_material
 world.background_land.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;world.add_child(world.background_land)
 var earth:=ShaderMaterial.new();earth.shader=load("res://shaders/earth_cut.gdshader");world.set_meta("cut_earth_material",earth)
 for key in ["main","background"]:
  var outer:=edge(world,source[key]["outline"],earth,true);outer.name="LandscapeCutEarthEdge_"+key;world.background_land.add_child(outer)
  var base:=MeshInstance3D.new();base.name="LandscapeUnderside_"+key;base.mesh=surface(world,source[key],true);base.material_override=earth;base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;world.background_land.add_child(base)
 var bank:=_north_bank(field["outline"])
 for underside in [false,true]:
  var piece:=MeshInstance3D.new()
  piece.name="DesktopBankBase" if underside else "DesktopBank"
  piece.mesh=surface(world,bank,underside)
  piece.material_override=earth if underside else world.ground_material
  piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  world.ground_root.add_child(piece)
  world.island_edges.append(piece)
 var desktop:=edge(world,bank["outline"],earth);desktop.name="DesktopCutEarthEdge";world.ground_root.add_child(desktop);world.island_edges.append(desktop)
 var desktop_base:=MeshInstance3D.new();desktop_base.name="DesktopUnderside";desktop_base.mesh=surface(world,source["main"],true);desktop_base.material_override=earth;desktop_base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 world.ground_root.add_child(desktop_base);world.island_edges.append(desktop_base)
 var field_base:=MeshInstance3D.new()
 field_base.name="FieldExtensionUnderside";field_base.mesh=surface(world,field,true)
 field_base.material_override=earth;field_base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 world.ground_root.add_child(field_base);world.island_edges.append(field_base)
 for node in world.island_edges:node.hide()
