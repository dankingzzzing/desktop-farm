extends RefCounted

# Geometry is shared per pattern. Only four heights and a transform vary by tile.
const Yard=preload("res://scripts/farm_yard.gd")
const Land=preload("res://scripts/compact_land.gd")
const PavingShader=preload("res://shaders/yard_paving.gdshader")
const H:=Yard.TILE*.5
const CORNERS:=[Vector2(-H,-H),Vector2(H,-H),Vector2(-H,H),Vector2(H,H)]
const ORDER:=[[0,1,2,3],[2,0,3,1],[3,2,1,0],[1,3,0,2]]
var _tool: SurfaceTool
var _meshes: Dictionary={}
var _samples: Dictionary={}

static func _ground(world: Node3D,p: Vector2,samples: Dictionary) -> float:
 if not samples.has(p):samples[p]=world.walk_height_at(p.x,p.y)
 return samples[p]

func preview(world: Node3D,tiles: Dictionary,invalid: bool,samples: Dictionary) -> Node3D:
 var surface:=MeshInstance3D.new()
 surface.name="PavingPreview"
 _tool=SurfaceTool.new()
 _tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 for at in tiles:
  var origin:=Yard.center(at)
  var points:=PackedVector3Array()
  for offset in CORNERS:
   var p: Vector2=origin+offset
   var inside: Vector2=origin+offset*.964
   points.append(Vector3(inside.x,_ground(world,p,samples)+.082,inside.y))
  var tint:=Color("ff6863") if invalid else (Color("ffcb79") if tiles[at]=="" else Color("74d6e4"))
  _quad(points[0],points[1],points[3],points[2],tint)
 surface.mesh=_tool.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_color.a=.65
 surface.material_override=mat
 surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return surface

func _template(kind: String,pattern: int) -> ArrayMesh:
 var key:=kind+str(pattern)
 if not _meshes.has(key):
  _tool=SurfaceTool.new()
  _tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  _tile(Vector2i(0,pattern),kind)
  var material:=ShaderMaterial.new()
  material.shader=PavingShader
  material.set_shader_parameter("tile_size",Yard.TILE)
  material.set_shader_parameter("paving_kind",1 if kind=="timber" else 0)
  _tool.set_material(material)
  _meshes[key]=_tool.commit()
 return _meshes[key]

func build(world: Node3D,tiles: Dictionary,terrain_changed: bool=false) -> Node3D:
 if terrain_changed or tiles.is_empty() or _samples.size()>4096:_samples.clear()
 var root:=Node3D.new()
 root.name="GardenWalks"
 var layers: Dictionary={}
 for at in tiles:
  var layer:="Island" if Land.contains(Yard.center(at)) else "Outskirts"
  var kind: String=tiles[at]
  var pattern:=absi(at.y)%2 if kind=="brick" else 0
  var mesh:=_template(kind,pattern)
  if not layers.has(layer):layers[layer]={}
  if not layers[layer].has(mesh):layers[layer][mesh]=[]
  layers[layer][mesh].append(at)
 for key in layers:
  var layer:=Node3D.new()
  layer.name=key
  root.add_child(layer)
  for mesh in layers[key]:
   var batch:=MultiMesh.new()
   batch.transform_format=MultiMesh.TRANSFORM_3D
   batch.use_custom_data=true
   batch.mesh=mesh
   var entries: Array=layers[key][mesh]
   batch.instance_count=entries.size()
   for i in entries.size():
    var at: Vector2i=entries[i]
    var pos:=Yard.center(at)
    var turn:=absi(hash(at))%4 if tiles[at]=="stone" else 0
    if tiles[at]=="timber" and not (tiles.has(at+Vector2i.UP) or tiles.has(at+Vector2i.DOWN)):turn=1
    var heights:=Color(0,0,0,0)
    var mid:=0.
    for j in 4:
     heights[j]=_ground(world,pos+CORNERS[ORDER[turn][j]],_samples)
     mid+=heights[j]*.25
    var basis:=Basis(Vector3.UP,PI*.5*turn)
    batch.set_instance_transform(i,Transform3D(basis,Vector3(pos.x,mid,pos.y)))
    batch.set_instance_custom_data(i,heights-Color(mid,mid,mid,mid))
   var node:=MultiMeshInstance3D.new()
   node.multimesh=batch
   node.extra_cull_margin=.30
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   layer.add_child(node)
 return root

func _tile(at: Vector2i,kind: String) -> void:
 var color: Color=Yard.PAVING[kind].color
 var seed:=absi(hash(at))
 if kind=="timber":
  for i in 4:
   var offset:=(i-1.5)*.186
   var p:=Vector2(0,offset)
   var size:=Vector2(.736,.178)
   _slab(p,size,color.darkened(((seed+i*3)%7)*.031),.043)
   for side in [-.29,.29]:
    _slab(p+Vector2(side,0),Vector2.ONE*.026,Color("674630"),.048)
 elif kind=="brick":
  for i in 3:
   var widths: Array=[.375,.375] if (at.y+i)%2==0 else [.1875,.375,.1875]
   var x:=-H
   for width in widths:
    _slab(Vector2(x+width*.5,(i-1)*.25),Vector2(width-.009,.24),color.darkened((seed%5)*.046),.038)
    seed+=3
    x+=width
 else:
  for i in 2:
   var split:=.28+float((seed+i*4)%7)*.03
   for j in 2:
    var width:=split if j==0 else Yard.TILE-split
    var x:=(-H+width*.5) if j==0 else (H-width*.5)
    var tone:=color.lerp(Color("929892"),((seed+3*i+2*j)%7)*.09)
    _slab(Vector2(x,(i-.5)*H),Vector2(width-.014,H-.014),tone,.034)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color) -> void:
 var n:=(c-a).cross(b-a).normalized()
 _tool.set_normal(n)
 _tool.set_color(color)
 for p in [a,b,c,a,c,d]:_tool.add_vertex(p)

func _slab(p: Vector2,size: Vector2,color: Color,height: float) -> void:
 var top:=PackedVector3Array()
 var edge:=PackedVector3Array()
 for dir in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
  var corner: Vector2=p+dir*size*.5
  var inner: Vector2=corner-dir*.008
  top.append(Vector3(inner.x,height,inner.y))
  edge.append(Vector3(corner.x,height-.029,corner.y))
 _quad(top[0],top[1],top[2],top[3],color)
 for i in 4:
  var j:=(i+1)%4
  _quad(edge[i],edge[j],top[j],top[i],color.darkened(.15))
