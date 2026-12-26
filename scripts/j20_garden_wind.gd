extends "res://scripts/mesh_craft.gd"
## Live outdoor flowers share one mesh per cultivated bed. The original botanical
## builder still chooses every leaf/petal, phase, colour and stem. Only the
## renderer receives the socket: pots, labels, soil and trellis remain rigid.
const WIND = preload("res://shaders/j20_garden_wind.gdshader")
const Stamp = preload("res://scripts/j9_asset_copse.gd")
static var _petal_material:ShaderMaterial
static var _source_materials:Dictionary={}
var plant_root:=Vector3.ZERO
var points:=PackedVector3Array()
var normals:=PackedVector3Array()
var colors:=PackedColorArray()
var roots_xz:=PackedVector2Array()
var heights:=PackedVector2Array()
var indices:=PackedInt32Array()

func add(mesh:Mesh,t:Transform3D,_label:String,color:Color):
 var data:=mesh.surface_get_arrays(0)
 var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var ns:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
 var offset:=points.size()
 var pivot:=Vector2(plant_root.x,plant_root.z)
 var normal_basis:=t.basis.inverse().transposed()
 var pigment:=color.srgb_to_linear()
 for i in vertices.size():
  var p:=t*vertices[i]
  points.append(p)
  normals.append((normal_basis*ns[i]).normalized())
  colors.append(pigment)
  roots_xz.append(pivot)
  heights.append(Vector2(plant_root.y,0.))
 var previous=data[Mesh.ARRAY_INDEX]
 if previous==null or previous.is_empty():
  for i in vertices.size():indices.append(offset+i)
 else:
  for i:int in previous:indices.append(offset+i)

func mount_plants(parent:Node3D)->void:
 if points.is_empty():return
 var channels:=[];channels.resize(Mesh.ARRAY_MAX)
 channels[Mesh.ARRAY_VERTEX]=points;channels[Mesh.ARRAY_NORMAL]=normals
 channels[Mesh.ARRAY_COLOR]=colors;channels[Mesh.ARRAY_TEX_UV]=heights
 channels[Mesh.ARRAY_TEX_UV2]=roots_xz;channels[Mesh.ARRAY_INDEX]=indices
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,channels)
 if not _petal_material:
  _petal_material=ShaderMaterial.new();_petal_material.shader=WIND
 var n:=MeshInstance3D.new();n.name="BreezeFlowers";n.mesh=mesh
 n.material_override=_petal_material;n.extra_cull_margin=.16;parent.add_child(n)

# Pure colour botanical GLBs keep their precise native meshes, imported LODs,
# normals, maps on other assets, roughness and existing MultiMesh batch count.
# Each piece shares its parent plant's physical root, not its own petal pivot.
static func stamp(parent:Node3D,asset:String,poses:Array[Transform3D])->void:
 if poses.is_empty():return
 var packed:PackedScene=load("res://assets/environment/%s.glb"%asset)
 var sample:=packed.instantiate() as Node3D
 var parts:=sample.find_children("*","MeshInstance3D",true,false)
 for node:MeshInstance3D in parts:
  if node.mesh==null or node.mesh.get_surface_count()!=1:
   sample.free();Stamp.place(parent,asset,poses);return
  var m:=node.get_active_material(0) as StandardMaterial3D
  if m==null or m.albedo_texture!=null or m.normal_enabled or m.emission_enabled or m.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or m.metallic>0. or m.vertex_color_use_as_albedo:
   sample.free();Stamp.place(parent,asset,poses);return
 for node:MeshInstance3D in parts:
  var local:=node.transform
  var cursor:=node.get_parent() as Node3D
  while cursor!=null and cursor!=sample:
   local=cursor.transform*local;cursor=cursor.get_parent() as Node3D
  var relative:=sample.transform*local
  var foot:=relative.affine_inverse()*Vector3.ZERO
  var src:=node.get_active_material(0) as StandardMaterial3D
  if not _source_materials.has(src):
   var m:=ShaderMaterial.new();m.shader=WIND
   m.set_shader_parameter("imported_plant",true)
   m.set_shader_parameter("tint",src.albedo_color)
   m.set_shader_parameter("surface_roughness",src.roughness)
   _source_materials[src]=m
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true
  mm.mesh=node.mesh;mm.instance_count=poses.size()
  for i in poses.size():
   mm.set_instance_transform(i,poses[i]*relative)
   mm.set_instance_custom_data(i,Color(foot.x,foot.y,foot.z,1.))
  var batch:=MultiMeshInstance3D.new();batch.name=asset;batch.multimesh=mm
  batch.material_override=_source_materials[src];batch.extra_cull_margin=.16
  parent.add_child(batch)
 sample.free()
