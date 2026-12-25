extends RefCounted

const Layout=preload("res://scripts/ranch_layout.gd")
const FIELD_COLUMNS:=56
static var _source: Dictionary={}
static var _outline:=PackedVector2Array()
const EARTH_DEPTH:=.86

static func data() -> Dictionary:
 if _source.is_empty():
  _source=JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/compact_land.json"))
  for p in _source["outline"]:_outline.append(Vector2(p[0],p[1]))
 return _source

static func contains(p: Vector2) -> bool:
 data()
 return Layout.FIELD_LAND.has_point(p) or Geometry2D.is_point_in_polygon(p,_outline)

static func _field_edge_point(point: Array) -> bool:
 return is_equal_approx(float(point[0]),Layout.FIELD_LAND.position.x) and float(point[1])>=Layout.FIELD_LAND.position.y-.00001 and float(point[1])<=Layout.FIELD_LAND.end.y+.00001

static func _field_extension(outline: Array) -> Dictionary:
 # Match every vertex on the eastern seam of the desktop island.
 var rows: Array[float]=[]
 var border: Array=[]
 var land:=Layout.FIELD_LAND
 for point in outline:
  if not _field_edge_point(point):
   border.append(point)
   continue
  var z:=float(point[1])
  rows.append(z)
  if is_equal_approx(z,land.end.y):
   for column in FIELD_COLUMNS+1:border.append([lerpf(land.position.x,land.end.x,float(column)/FIELD_COLUMNS),z])
  elif is_equal_approx(z,land.position.y):
   for column in range(FIELD_COLUMNS,-1,-1):border.append([lerpf(land.position.x,land.end.x,float(column)/FIELD_COLUMNS),z])
  else:border.append([land.end.x,z])
 rows.sort()
 var vertices: Array=[]
 var triangles: Array=[]
 for z in rows:
  for column in FIELD_COLUMNS+1:vertices.append([lerpf(land.position.x,land.end.x,float(column)/FIELD_COLUMNS),z])
 for row in rows.size()-1:
  for column in FIELD_COLUMNS:
   var a:=row*(FIELD_COLUMNS+1)+column
   var b:=a+1
   var c:=a+FIELD_COLUMNS+1
   triangles.append([a,b,c]);triangles.append([b,c+1,c])
 return {"outline":border,"vertices":vertices,"triangles":triangles}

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
