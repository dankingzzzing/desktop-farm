extends SceneTree

# Run headless with --script res://tests/fish_geometry.gd -- --test --save-dir=<empty-dir>.
const Catalog=preload("res://scripts/fish_catalog.gd")
const Model=preload("res://scripts/fishing_fish_model.gd")
var errors:=0
var patterns:={}
var tails:={}

func check(ok: bool,label: String) -> void:
 if not ok:
  errors+=1
  push_error(label)

func check_fins(id: String,source: Array,painted: Array) -> void:
 var original: PackedVector3Array=source[Mesh.ARRAY_VERTEX]
 var shaped: PackedVector3Array=painted[Mesh.ARRAY_VERTEX]
 var indices: PackedInt32Array=painted[Mesh.ARRAY_INDEX]
 tails[hash(shaped)]=true
 for i in range(0,indices.size(),3):
  var a:=indices[i];var b:=indices[i+1];var c:=indices[i+2]
  var n0:=(original[b]-original[a]).cross(original[c]-original[a])
  var n1:=(shaped[b]-shaped[a]).cross(shaped[c]-shaped[a])
  check(n0.dot(n1)>0.,id+": fin collapsed or inverted")

func check_fish(id: String,spec: Dictionary) -> void:
 var actor=Model.new()
 root.add_child(actor)
 var original: Node=Model.SCENES[spec.model].instantiate()
 var reference:=original.find_children("*","MeshInstance3D",true,false)
 actor.setup(spec,1.)
 var dressed:=actor.find_children("*","MeshInstance3D",true,false)
 check(dressed.size()==reference.size(),id+": changed mesh count")
 var pattern:=-1
 for k in dressed.size():
  var src: Mesh=reference[k].mesh
  var dst: Mesh=dressed[k].mesh
  check(src!=dst and src.get_surface_count()==dst.get_surface_count(),id+": shared mesh or lost surface")
  check(reference[k].skin==dressed[k].skin,id+": skin changed")
  for s in src.get_surface_count():
   var a:=src.surface_get_arrays(s)
   var b:=dst.surface_get_arrays(s)
   var key:=src.surface_get_material(s).resource_name.to_lower()
   check(a[Mesh.ARRAY_INDEX]==b[Mesh.ARRAY_INDEX],id+": topology changed")
   check(a[Mesh.ARRAY_BONES]==b[Mesh.ARRAY_BONES] and a[Mesh.ARRAY_WEIGHTS]==b[Mesh.ARRAY_WEIGHTS],id+": weights changed")
   var uv: PackedVector2Array=b[Mesh.ARRAY_TEX_UV2]
   check(uv.size()==b[Mesh.ARRAY_VERTEX].size(),id+": missing rest coordinates")
   for p in uv:
    check(p.is_finite() and p.x>=-.001 and p.x<=1.001,id+": invalid rest coordinate")
   if key=="tetra_fins":check_fins(id,a,b)
   else:check(a[Mesh.ARRAY_VERTEX]==b[Mesh.ARRAY_VERTEX],id+": body or anchor shifted")
   var mat:=dst.surface_get_material(s)
   if key.contains("eye") or key.contains("teeth"):
    check(mat==src.surface_get_material(s),id+": lost facial material")
   else:
    check(mat is ShaderMaterial and mat.shader==Model.LIVERY,id+": missing livery")
    pattern=mat.get_shader_parameter("pattern")
 check(pattern>=0 and not patterns.has(pattern),id+": indistinct pattern")
 patterns[pattern]=true
 for dry in [false,true]:
  actor.move(dry,1.)
  actor.animator.advance(.23)
  var clip: StringName=actor.thrash if dry else actor.swim
  check(not clip.is_empty() and actor.animator.assigned_animation==clip,id+": animation missing")
 actor.free()
 original.free()

func _initialize() -> void:
 call_deferred("run")

func run() -> void:
 for id in Catalog.SPECIES:check_fish(id,Catalog.SPECIES[id])
 check(tails.size()==Model.TETRA_FINS.size(),"duplicate tetra fin profile")
 # Check the working PNG directly, even if the local editor's import cache is stale.
 var atlas:=Image.new()
 var png:=FileAccess.get_file_as_bytes("res://assets/fishing/fish_portraits.png")
 if atlas.load_png_from_buffer(png)!=OK:
  push_error("could not decode fish portrait atlas")
  quit(1)
  return
 check(atlas.get_size()==Vector2i(1024,576),"fish portrait atlas dimensions changed")
 var rare:=Image.new()
 check(rare.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/fishing/rare_portraits.png"))==OK,"rare portraits")
 var seen: Dictionary={}
 for id in Catalog.SPECIES:
  var tile:=Catalog.art(id) as AtlasTexture
  var sheet:=rare if Catalog.SPECIES[id].has("hunt") else atlas
  var region:=sheet.get_region(Rect2i(tile.region)).get_used_rect()
  check(region.has_area() and Rect2i(4,4,248,136).encloses(region),"empty or clipped portrait: "+id)
  var path:=tile.atlas.resource_path+str(tile.region)
  check(not seen.has(path),"duplicate portrait "+id)
  seen[path]=true
 print("FISH_GEOMETRY species=",patterns.size()," fin profiles=",tails.size()," errors=",errors)
 quit(1 if errors else 0)
