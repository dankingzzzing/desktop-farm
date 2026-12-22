extends RefCounted
## Cut-face optics only. Palette is authored in sRGB; Godot's source_color
## uniforms convert correctly for the active 3D renderer.
const OPTIC:=preload("res://shaders/lapidary_mineral.gdshader")
const PALETTE:=[
 ["5a5548","b8aa7f","0f4437","488d72","9cbba0"],
 ["66543f","b9a07d","643824","ad7540","c8aa77"],
 ["615a60","ab9b93","442f54","80658e","b5a0be"],
]
static func apply(parts:Array,seed:int,long:bool,u:Vector3,v:Vector3,span:Vector2,side:int)->void:
 # One material per optical behaviour, not per triangle or feature. _pieces()
 # caches both the mesh and this set once per six legal profiles.
 var materials:Dictionary={}
 for part:Dictionary in parts:
  var key:String=part.key
  var mode:=0
  var sign_:=0.0
  if key=="StoneRind":mode=1
  elif key.begins_with("Outer"):mode=3
  elif key not in ["NaturalLip","MineralBand","LithicCore"]:
   mode=2
   var light:=key in ["Chalcedony","TidalBand2","SandBed1","SandBed3","HoneyFacet","TwinZone1"]
   sign_=.38 if light else -.48
  var id:=Vector2i(mode,roundi(sign_*100.))
  if not materials.has(id):
   var m:=ShaderMaterial.new()
   m.shader=OPTIC
   m.resource_name="Cut optics "+str(seed)+"/"+str(id)
   m.set_shader_parameter("surface_kind",mode)
   m.set_shader_parameter("lithology",seed)
   m.set_shader_parameter("lengthwise",long)
   m.set_shader_parameter("plane_u",u)
   m.set_shader_parameter("plane_v",v)
   m.set_shader_parameter("half_span",span)
   m.set_shader_parameter("offcut",float(side))
   m.set_shader_parameter("inclusion_bias",sign_)
   for i in 5:m.set_shader_parameter(["country","weathered","depths","body","veil"][i],Color(PALETTE[seed][i]))
   materials[id]=m
  part.material=materials[id]

# Uncut previews and purchased lots share the exact same rough skin program;
# never include a cut-face material before a completed transaction.
static var raw_cache:Dictionary={}
static func raw(seed:int)->Dictionary:
 if not raw_cache.has(seed):
  var parts:Array=[{"key":"StoneRind"},{"key":"OuterVein"}]
  apply(parts,seed,true,Vector3.RIGHT,Vector3.FORWARD,Vector2(.20,.145),0)
  raw_cache[seed]={"Rind":parts[0].material,"OuterVein":parts[1].material}
 return raw_cache[seed]
