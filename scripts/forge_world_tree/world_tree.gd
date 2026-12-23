extends RefCounted
const Seed := preload("res://scripts/forge_world_tree/seed_stages.gd")
const Vine := preload("res://scripts/forge_world_tree/vine_stages.gd")
const Young := preload("res://scripts/forge_world_tree/young_tree.gd")
const Crown := preload("res://scripts/forge_world_tree/world_canopies.gd")
const Life := preload("res://scripts/forge_world_tree/world_life_fx.gd")

# A single upright model is shared by the preview and the workbench.
static func dress(upright_parent:Node3D,level:int,broken:bool)->void:
 var mount:=_mount(upright_parent,"WorldTreeBody")
 if broken:
  _shard(mount)
  return
 if level<=6:Seed.build(mount,level)
 elif level<=15:Vine.build(mount,level)
 elif level<=21:Young.build(mount,level)
 else:Crown.build(mount,level)
 if level>=15:Life.build(mount,level)
 for fx in mount.find_children("*","MeshInstance3D",true,false):
  if fx.has_meta("forge_visual_only") or fx.has_meta("forge_decoration"):
   fx.set_meta("forge_fit_ignore",true)

static func _mount(root:Node3D,label:String)->Node3D:
 var sub:=Node3D.new()
 sub.name=label
 sub.position.x=-.39
 sub.basis=Basis(Vector3.RIGHT,-.82)*Basis(Vector3.FORWARD,PI*.5)
 root.add_child(sub)
 return sub

static func workbench_fittings(parent:Node3D,level:int)->void:
 fittings(_mount(parent,"WorldTreeFittings"),level)

static func fragment(parent:Node3D)->void:
 var sub:=_mount(parent,"WorldTreeFragment")
 sub.position.x=.11
 _shard(sub)

static func _shard(parent:Node3D)->void:
 var shard:=SphereMesh.new()
 shard.radius=.14
 shard.height=.35
 shard.radial_segments=7
 shard.rings=3
 var piece:=_ornament(parent,"BrokenSeedHeart",shard,Vector3(0,.17,0),_mat("925420",.14,.68))
 piece.rotation.z=.19

static func _mat(h:String,metal:float,rough:float)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=Color(h)
 m.metallic=metal
 m.roughness=rough
 return m
static func _ornament(root:Node3D,name:String,mesh:Mesh,where:Vector3,mat:Material)->MeshInstance3D:
 var piece:=MeshInstance3D.new()
 piece.name=name
 piece.mesh=mesh
 piece.position=where
 piece.material_override=mat
 root.add_child(piece)
 return piece
static func _disc(root:Node3D,name:String,y:float,r0:float,r1:float,height:float,mat:Material)->void:
 var c:=CylinderMesh.new()
 c.height=height
 c.bottom_radius=r0
 c.top_radius=r1
 c.radial_segments=14
 c.rings=0
 _ornament(root,name,c,Vector3(0,y,0),mat)
static func _wrap_point(u:float,v:float)->Vector3:
 var theta:=TAU*5.4*u
 var r:=.052+.009*sin(v*PI)
 return Vector3(r*cos(theta),clampf(lerpf(-.445,-.07,u)+lerpf(-.029,.029,v),-.462,-.065),r*sin(theta))
static func fittings(root:Node3D,_level:int=0)->void:
 var guard:=Node3D.new()
 guard.name="WorldTreeSharedBrassHilt"
 root.add_child(guard)
 var gold:=_mat("c78a28",.65,.32)
 var rim:=_mat("efbd58",.55,.30)
 var amber:=_mat("db952b",.26,.34)
 var wood:=_mat("623218",.03,.72)
 _disc(guard,"LeatherWoodCore",-.260,.050,.051,.389,wood)
 _disc(guard,"LowerGuardRing",-.060,.069,.088,.030,gold)
 _disc(guard,"BrassBladeSeat",-.038,.088,.096,.034,gold)
 _disc(guard,"BrassEdgeRim",-.015,.104,.102,.018,rim)
 _disc(guard,"PommelBand",-.463,.057,.059,.030,rim)
 var grip:=SurfaceTool.new()
 grip.begin(Mesh.PRIMITIVE_TRIANGLES)
 var colors:=[Color("4e291d"),Color("744323"),Color("915a32"),Color("663922")]
 for i in 96:
  for j in 4:
   var a:=_wrap_point(float(i)/96.,float(j)/4.)
   var b:=_wrap_point(float(i+1)/96.,float(j)/4.)
   var c:=_wrap_point(float(i+1)/96.,float(j+1)/4.)
   var d:=_wrap_point(float(i)/96.,float(j+1)/4.)
   for v:Vector3 in [a,b,c,a,c,d]:
    grip.set_color(colors[j])
    grip.set_normal(Vector3(v.x,0,v.z).normalized())
    grip.add_vertex(v)
 var cloth:=_mat("ffffff",.02,.67)
 cloth.vertex_color_use_as_albedo=true
 cloth.vertex_color_is_srgb=true
 cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
 _ornament(guard,"SpiralLeather",grip.commit(),Vector3.ZERO,cloth)
 var tip:=CylinderMesh.new()
 tip.height=.112
 tip.radial_segments=9
 tip.rings=1
 tip.top_radius=.056
 tip.bottom_radius=.007
 _ornament(guard,"GoldSeedPommel",tip,Vector3(0,-.529,0),amber)
