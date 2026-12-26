extends Node3D

const SCENES:={
 "tetra":preload("res://assets/fishing/tetra_cc0.glb"),
 "goldfish":preload("res://assets/fishing/goldfish_cc0.glb"),
 "koi":preload("res://assets/fishing/koi_cc0.glb"),
 "catfish":preload("res://assets/fishing/catfish_cc0.glb"),
 "flowerhorn":preload("res://assets/fishing/flowerhorn_cc0.glb"),
 "betta":preload("res://assets/fishing/betta_cc0.glb"),
 "piranha":preload("res://assets/fishing/piranha_cc0.glb")
}

const Catalog=preload("res://scripts/fish_catalog.gd")
const LIVERY=preload("res://shaders/catch_livery.gdshader")

# Back, belly, fins, marking, pattern. Keys follow stable save IDs, not atlas order.
const PALETTE:={
 "minnow":["396476","e2f5df","75ac9e","fff5c6",0],
 "crucian":["a05829","ffdd84","dc863f","ffe4a0",1],
 "dace":["195761","b5e1bb","32827c","81e6c0",2],
 "moon":["483775","ead5ff","9e77d2","fff2ad",3],
 "perch":["777148","f8e0a6","ab8443","564e38",4],
 "carp":["c04f24","ffe5b4","db7a36","fff2cb",5],
 "trout":["446579","e1edf0","709da6","ff9383",6],
 "king":["292953","b4a6ef","554290","ffce70",7],
 "loach":["68402a","e4b682","95623a","4a3024",8],
 "shiner":["8e3f46","ffc381","e84238","fff48b",9],
 "chub":["904420","e8be78","a45b36","ffb057",10],
 "pike":["43563b","d0d790","787e3e","f0df8d",11],
 "catfish":["24354b","a3bdcc","4f7392","94bed2",12],
 "bass":["344f48","dde0a3","65816a","233f30",13],
 "betta":["492365","cd7dc1","c03977","ffc07f",14],
 "ember":["562c3a","fc9162","dd392c","ffb341",15],
 "jade":["074851","c5ffe6","1b967b","ffd876",16],
 "sunset":["a32e50","ffe8aa","fb624a","fff5db",17],
 "aurora":["181e66","b2defa","785aca","3affdb",18]
}

# The tetra variants share a rig. Split tail depth, lobe flare and dorsal rake
# alter the free edges only; keep the fin bases, skinned joints and length anchors.
const TETRA_FINS:={
 "jade":Vector3(.31,1.18,.033), "minnow":Vector3(.15,.90,.00), "dace":Vector3(.27,1.04,.045),
 "trout":Vector3(.08,1.15,-.04), "shiner":Vector3(.00,1.12,-.015),
 "chub":Vector3(.34,1.03,.025), "pike":Vector3(.41,1.23,.068)
}

static func _fin_point(point: Vector3,uv: Vector2,span: float,profile: Vector3) -> Vector3:
 if uv.x>.77:
  var edge:=smoothstep(.77,.94,uv.x)
  point.y-=span*(uv.x-.77)*profile.x*(1.-smoothstep(.0,.05,absf(uv.y)))
  point.z*=lerpf(1.,profile.y,edge)
 elif uv.y>.07 and absf(point.x)<span*.015:
  var free:=smoothstep(.07,.15,uv.y)
  point.y+=span*profile.z*free
  point.z+=span*free*absf(profile.z)*.52
 return point

static func _material(colors: Array,part: String) -> ShaderMaterial:
 var mat:=ShaderMaterial.new()
 mat.shader=LIVERY
 mat.resource_name=part
 mat.set_shader_parameter("back",Color(colors[0]))
 mat.set_shader_parameter("belly",Color(colors[1]))
 mat.set_shader_parameter("fin",Color(colors[2]))
 mat.set_shader_parameter("mark",Color(colors[3]))
 mat.set_shader_parameter("pattern",colors[4])
 var fin_surface:=part.contains("fin") or part=="material.016"
 mat.set_shader_parameter("is_fin",fin_surface)
 mat.set_shader_parameter("is_light",part.contains("light"))
 mat.set_shader_parameter("is_dark",part.contains("dark"))
 return mat

# Quaternius rigs use +Y towards the tail, +Z towards the dorsal fin in bind space.
# UV2 stores these coordinates BEFORE skinning, so bars stay attached during thrash.
# Split-mesh goldfish share one bind-space extent for continuous markings.
static func _dress(body: Node3D,id: String) -> void:
 if not PALETTE.has(id):return
 var pieces:=body.find_children("*","MeshInstance3D",true,false)
 var bounds:=AABB()
 for child in pieces:
  var part:=child as MeshInstance3D
  if part.mesh==null:continue
  bounds=bounds.merge(part.mesh.get_aabb()) if bounds.has_volume() else part.mesh.get_aabb()
 var span:=maxf(.00001,bounds.size.y)
 for child in pieces:
  var part:=child as MeshInstance3D
  var source:=part.mesh as ArrayMesh
  if source==null:continue
  var mesh:=ArrayMesh.new()
  for s in source.get_surface_count():
   var original:=source.surface_get_material(s)
   var key:=original.resource_name.to_lower()
   var data:=source.surface_get_arrays(s)
   var vertices: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
   var uv:=PackedVector2Array()
   uv.resize(vertices.size())
   var reshape:=key=="tetra_fins" and TETRA_FINS.has(id)
   for i in vertices.size():
    var point:=vertices[i]
    uv[i]=Vector2(point.y-bounds.position.y,point.z)/span
    if reshape:vertices[i]=_fin_point(point,uv[i],span,TETRA_FINS[id])
   data[Mesh.ARRAY_TEX_UV2]=uv
   data[Mesh.ARRAY_VERTEX]=vertices
   mesh.add_surface_from_arrays(source.surface_get_primitive_type(s),data)
   var preserve:=key.contains("eye") or key.contains("teeth")
   mesh.surface_set_material(s,original if preserve else _material(PALETTE[id],key))
  part.mesh=mesh

var animator: AnimationPlayer
var swim: StringName
var thrash: StringName

func setup(spec: Dictionary,body_length: float) -> void:
 var scene: PackedScene=SCENES[spec["model"]]
 var body:=scene.instantiate() as Node3D
 add_child(body)
 var bounds:=AABB()
 var has_bounds:=false
 for child in body.find_children("*","MeshInstance3D",true,false):
  var part:=child as MeshInstance3D
  var local_bounds: AABB=(global_transform.affine_inverse()*part.global_transform)*part.get_aabb()
  bounds=bounds.merge(local_bounds) if has_bounds else local_bounds
  has_bounds=true
  if part.mesh==null:continue
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var id: Variant=Catalog.SPECIES.find_key(spec)
 if id!=null:_dress(body,id)
 var model_scale:=body_length/maxf(.01,bounds.size.z)
 var shape: Vector2=spec["shape"]
 body.scale=Vector3(shape.x,shape.y,1.)*model_scale
 body.position=-bounds.get_center()*body.scale
 for child in body.find_children("*","AnimationPlayer",true,false):
  animator=child
  for name_key in animator.get_animation_list():
   if String(name_key).ends_with("Swimming_Normal"):swim=name_key
   if String(name_key).ends_with("Out_Of_Water"):thrash=name_key
  if not swim.is_empty():break

func move(out_of_water: bool,speed: float) -> void:
 if not animator:return
 var clip:=thrash if out_of_water and not thrash.is_empty() else swim
 if clip.is_empty():return
 if animator.assigned_animation!=clip or not animator.is_playing():
  animator.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
  animator.play(clip,.12)
 animator.speed_scale=speed
