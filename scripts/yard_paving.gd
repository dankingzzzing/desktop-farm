extends RefCounted

# Geometry is shared per pattern. Only four heights and a transform vary by tile.
const Yard=preload("res://scripts/farm_yard.gd")
const Land=preload("res://scripts/compact_land.gd")
const PavingShader=preload("res://shaders/yard_paving.gdshader")
const RoadbedShader=preload("res://shaders/j13_roadbed.gdshader")
const RoadbedCoreShader=preload("res://shaders/j14_roadbed_core.gdshader")
const PavingArt=preload("res://scripts/yard_paving_art.gd")
const H:=Yard.TILE*.5
const CORNERS:=[Vector2(-H,-H),Vector2(H,-H),Vector2(-H,H),Vector2(H,H)]
const ORDER:=[[0,1,2,3],[2,0,3,1],[3,2,1,0],[1,3,0,2]]
var _stone_art:=PavingArt.new()
var _tool: SurfaceTool
var _meshes: Dictionary={}
var _samples: Dictionary={}

static func _ground(world: Node3D,p: Vector2,samples: Dictionary) -> float:
 if not samples.has(p):samples[p]=world.walk_height_at(p.x,p.y)
 return samples[p]

func preview(world: Node3D,tiles: Dictionary,invalid: bool,samples: Dictionary,blocked:Dictionary={}) -> Node3D:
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
  var conflict:bool=invalid or blocked.has(at)
  var tint:=Color("e34e46") if conflict else (Color("ffcb79") if tiles[at]=="" else Color("74d6e4"))
  _quad(points[0],points[1],points[3],points[2],tint)
  if conflict:_hatch(points)
 surface.set_meta("blocked_count",tiles.size() if invalid else blocked.size())
 surface.set_meta("tile_count",tiles.size())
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

func _hatch(points:PackedVector3Array)->void:
 # Three diagonal bands are distinguishable even without relying on red.
 for shift in [-.34,0.,.34]:
  var start:=Vector2(maxf(0.,shift),maxf(0.,-shift))
  var end:=Vector2(minf(1.,1.+shift),minf(1.,1.-shift))
  var offset:=Vector2(.027,-.027)
  var stripe:=PackedVector3Array()
  for uv in [start-offset,end-offset,end+offset,start+offset]:
   var t:Vector2=uv.clamp(Vector2.ZERO,Vector2.ONE)
   stripe.append(points[0].lerp(points[1],t.x).lerp(points[2].lerp(points[3],t.x),t.y)+Vector3.UP*.007)
  _quad(stripe[0],stripe[3],stripe[2],stripe[1],Color("fff0ce"))

func _template(kind: String,pattern: int) -> ArrayMesh:
 var key:=kind+str(pattern)
 if not _meshes.has(key):
  _tool=SurfaceTool.new()
  _tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  _tile(Vector2i(0,pattern),kind)
  var material:=ShaderMaterial.new()
  material.shader=PavingShader
  material.set_shader_parameter("tile_size",Yard.TILE)
  material.set_shader_parameter("paving_kind",1 if kind=="timber" else (2 if kind=="bluestone" else (3 if kind in ["stone","cobble"] else 0)))
  if kind in ["stone","bluestone","cobble"]:_tool.index()
  _tool.set_material(material)
  _meshes[key]=_tool.commit()
 return _meshes[key]

func build(world: Node3D,tiles: Dictionary,terrain_changed: bool=false) -> Node3D:
 if terrain_changed or tiles.is_empty() or _samples.size()>4096:_samples.clear()
 var root:=Node3D.new()
 root.name="GardenWalks"
 var layers: Dictionary={}
 var bed_tiles:Dictionary={}
 for at in tiles:
  var layer:="Island" if Land.contains(Yard.center(at)) else "Outskirts"
  var kind: String=tiles[at]
  var pattern:=_pattern(kind,at)
  if kind=="bluestone" and _junction(tiles,at):pattern+=3
  var mesh:=_template(kind,pattern)
  if not bed_tiles.has(layer):bed_tiles[layer]={}
  bed_tiles[layer][at]=kind
  if not layers.has(layer):layers[layer]={}
  if not layers[layer].has(mesh):layers[layer][mesh]=[]
  layers[layer][mesh].append(at)
 for key in layers:
  var layer:=Node3D.new()
  layer.name=key
  root.add_child(layer)
  var bed:=MeshInstance3D.new()
  bed.name="ConnectedRoadbed"
  bed.mesh=_bed_patch(world,bed_tiles[key],tiles)
  bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  layer.add_child(bed)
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
    var turn:=_turn(tiles,at)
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

# Connected, walk-height substrate. Only exposed outline segments taper into
# the terrain. Every shared edge/corner is sampled at identical world positions.
const SHOULDER:=.105
const BED_TONES:={"stone":Color("a69372"),"bluestone":Color("918b7a"),"cobble":Color("a89475"),"timber":Color("9b856a"),"brick":Color("aa8c70")}
const SIDES:=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]

static func _bed_segments(tiles:Dictionary,at:Vector2i)->Array:
 var center:=Yard.center(at)
 var outside:Array=[]
 for dir:Vector2i in SIDES:
  if tiles.has(at+dir):continue
  var d:=Vector2(dir)
  var across:=Vector2(-d.y,d.x)*H
  var front:=center+d*H
  outside.append([front-across,front+across])
 return outside

static func _bed_tone(tiles:Dictionary,at:Vector2i,offset:Vector2)->Color:
 var base:Color=BED_TONES[tiles[at]]
 # Same blend on both sides of a mixed-material joint, without a new saved key.
 var ax:=clampf((absf(offset.x)-(H-SHOULDER))/SHOULDER,0.,1.)*.5
 var az:=clampf((absf(offset.y)-(H-SHOULDER))/SHOULDER,0.,1.)*.5
 var sx:=Vector2i(int(signf(offset.x)),0)
 var sz:=Vector2i(0,int(signf(offset.y)))
 var weighted:=Color(0,0,0,0)
 var total:=0.
 for item in [[at,(1.-ax)*(1.-az)],[at+sx,ax*(1.-az)],[at+sz,(1.-ax)*az],[at+sx+sz,ax*az]]:
  var w:float=item[1]
  if w<=0. or not tiles.has(item[0]):continue
  weighted+=Color(BED_TONES[tiles[item[0]]])*w
  total+=w
 return weighted/total if total>0. else base

func _bed_patch(world:Node3D,layer_tiles:Dictionary,tiles:Dictionary)->ArrayMesh:
 var edges:Dictionary={}
 for at:Vector2i in tiles:edges[at]=_bed_segments(tiles,at)
 var solid:=SurfaceTool.new()
 var feather:=SurfaceTool.new()
 solid.begin(Mesh.PRIMITIVE_TRIANGLES)
 feather.begin(Mesh.PRIMITIVE_TRIANGLES)
 var solid_count:=0
 var feather_count:=0
 # Two close samples at each edge create a shallow bevel, not a wall.
 var stops:=[-H,-H+SHOULDER,-H*.36,0.,H*.36,H-SHOULDER,H]
 for at:Vector2i in layer_tiles:
  var local_edges:Array=[]
  for z in range(-1,2):
   for x in range(-1,2):
    local_edges.append_array(edges.get(at+Vector2i(x,z),[]))
  var points:=PackedVector3Array()
  var colors:=PackedColorArray()
  var center:=Yard.center(at)
  for z:float in stops:
   for x:float in stops:
    var offset:=Vector2(x,z)
    var p:=center+offset
    var distance:=INF
    for segment:Array in local_edges:
     distance=minf(distance,p.distance_to(Geometry2D.get_closest_point_to_segment(p,segment[0],segment[1])))
    var softness:=SHOULDER*(.84+.17*sin(p.x*17.6+p.y*11.3)+.12*cos(p.y*27.1))
    var fade:=smoothstep(0.,softness,distance)
    # Actual terrain samples follow grades rather than raising any player surface.
    points.append(Vector3(p.x,_ground(world,p,_samples)+lerpf(.007,.016,fade),p.y))
    var tone:=Color("ac9c7b").lerp(_bed_tone(tiles,at,offset),fade)
    tone.a=fade
    colors.append(tone)
  var n:=stops.size()
  for z in range(n-1):
   for x in range(n-1):
    var i:=z*n+x
    for ix in [[i,i+1,i+n+1],[i,i+n+1,i+n]]:
     var normal:=(points[ix[2]]-points[ix[0]]).cross(points[ix[1]]-points[ix[0]]).normalized()
     # Classify the same triangles, without modifying triangulation or shared
     # positions. Purely opaque interiors now use normal depth, not blending.
     var opaque:bool=colors[ix[0]].a>=.99999 and colors[ix[1]].a>=.99999 and colors[ix[2]].a>=.99999
     var dest:SurfaceTool=solid if opaque else feather
     if opaque:solid_count+=1
     else:feather_count+=1
     dest.set_normal(normal)
     for j:int in ix:
      dest.set_color(colors[j]);dest.add_vertex(points[j])
 var mesh:=ArrayMesh.new()
 if solid_count>0:
  var core_material:=ShaderMaterial.new()
  core_material.shader=RoadbedCoreShader
  solid.set_material(core_material)
  solid.commit(mesh)
 if feather_count>0:
  var edge_material:=ShaderMaterial.new()
  edge_material.shader=RoadbedShader
  feather.set_material(edge_material)
  feather.commit(mesh)
 return mesh

static func _junction(tiles:Dictionary,at:Vector2i)->bool:
 # Only elbows / branch joints of narrow routes. Don't tile a broad plaza
 # with the corner pattern just because occupied cells flank both axes.
 var h:=int(tiles.has(at+Vector2i.LEFT))+int(tiles.has(at+Vector2i.RIGHT))
 var v:=int(tiles.has(at+Vector2i.UP))+int(tiles.has(at+Vector2i.DOWN))
 if h==0 or v==0:return false
 var diagonals:=0
 for x in [-1,1]:
  for y in [-1,1]:diagonals+=int(tiles.has(at+Vector2i(x,y)))
 return diagonals==0 or h+v>=3 and diagonals==1

static func _pattern(kind:String,at:Vector2i) -> int:
 if kind=="brick":return absi(at.y)%2
 if kind in ["stone","bluestone","cobble"]:return posmod(hash(at),3)
 return 0

static func _turn(tiles:Dictionary,at:Vector2i) -> int:
 var kind:String=tiles[at]
 if kind in ["stone","cobble"]:return posmod(hash(at),4)
 if kind=="timber":
  return 0 if tiles.has(at+Vector2i.UP) or tiles.has(at+Vector2i.DOWN) else 1
 if kind!="bluestone":return 0
 # Prefer the same material's axis, otherwise carry the mixed route's
 # running direction across a junction. Never encode orientation in saves.
 var horizontal:=0
 var vertical:=0
 for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
  var neighbour:String=tiles.get(at+dir,"")
  if neighbour.is_empty():continue
  var count:=2 if neighbour==kind else 1
  if dir.x!=0:horizontal+=count
  else:vertical+=count
 return 1 if vertical>horizontal else 0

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
  _stone_art.build(_tool,kind,at.y,Yard.TILE)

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
