extends RefCounted

const LEVELS := [0,3,6,9,12,15,18,21,24,27,30]
const TITLES := ["银溪小鱼","跃浪虹鳟","赤鳍噬鱼","幽灯鮟鱇","多瞳异鱼","紫须渊口","渊瞳之握","深湾章灵","闭翼渊像","巡渊翼尊","金环深渊主"]
const MODULES := ["river_fish.gd","abyss_fish.gd","abyss_relics.gd","abyss_sovereign.gd"]
const BASE := "res://scripts/forge_streamfish"

static func _body(root:Node3D,level:int)->void:
 var stage:=clampi(floori(float(level)/3.)*3,0,30)
 var slot:=0 if stage<=6 else (1 if stage<=15 else (2 if stage<=24 else 3))
 var script_path:=BASE.path_join(MODULES[slot])
 if not ResourceLoader.exists(script_path):return
 var scene:Variant=load(script_path)
 if scene==null:return
 scene.build(root,stage)
 if stage==30:
  var rune_path:=BASE.path_join("abyss_runes.gd")
  if ResourceLoader.exists(rune_path):
   var runes:Variant=load(rune_path)
   if runes!=null:runes.build(root,stage)
 for fx in root.find_children("*","MeshInstance3D",true,false):
  if fx.has_meta("forge_decoration") and fx.has_meta("forge_visual_only"):
   fx.set_meta("forge_fit_ignore",true)

static func build(root:Node3D,level:int)->void:
 var body:=Node3D.new()
 body.name="StreamfishBody"
 root.add_child(body)
 _body(body,level)
 fittings(root)

static func _mount(root:Node3D,label:String)->Node3D:
 var sub:=Node3D.new()
 sub.name=label
 sub.position.x=-.39
 sub.basis=Basis(Vector3.RIGHT,-.82)*Basis(Vector3.FORWARD,PI*.5)
 root.add_child(sub)
 return sub

static func dress(parent:Node3D,level:int,broken:bool)->void:
 var body:=_mount(parent,"StreamfishBody")
 if broken:
  _shard(body)
 else:
  _body(body,level)

static func workbench_fittings(parent:Node3D)->void:
 fittings(_mount(parent,"StreamfishFittings"))

static func fragment(parent:Node3D)->void:
 var sub:=_mount(parent,"StreamfishFragment")
 sub.position.x=.19
 _shard(sub)

static func _paint(hex:String,metal:float,rough:float)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=Color(hex)
 m.metallic=metal
 m.roughness=rough
 return m

static func _place(parent:Node3D,n:String,g:Mesh,v:Vector3,m:Material)->MeshInstance3D:
 var o:=MeshInstance3D.new()
 o.name=n
 o.mesh=g
 o.position=v
 o.material_override=m
 parent.add_child(o)
 return o

static func _ring(root:Node3D,n:String,y:float,r:float,t:float,h:float,m:Material)->void:
 var c:=CylinderMesh.new()
 c.height=h
 c.top_radius=t
 c.bottom_radius=r
 c.radial_segments=14
 c.rings=0
 _place(root,n,c,Vector3(0,y,0),m)

static func _strap_point(t:float,k:float)->Vector3:
 var angle:=TAU*4.65*t
 var rad:=.048+.009*sin(k*PI)
 return Vector3(rad*cos(angle),clampf(lerpf(-.387,-.068,t)+lerpf(-.025,.025,k),-.400,-.053),rad*sin(angle))

static func _strap(root:Node3D)->void:
 var s:=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 var colors:=[Color("311c19"),Color("734530"),Color("946343"),Color("523020")]
 for i in 82:
  for k in 4:
   var a:=_strap_point(float(i)/82.,float(k)/4.)
   var b:=_strap_point(float(i+1)/82.,float(k)/4.)
   var c:=_strap_point(float(i+1)/82.,float(k+1)/4.)
   var d:=_strap_point(float(i)/82.,float(k+1)/4.)
   for v:Vector3 in [a,b,c,a,c,d]:
    s.set_color(colors[k])
    s.set_normal(Vector3(v.x,0,v.z).normalized())
    s.add_vertex(v)
 var mat:=_paint("ffffff",.02,.71)
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 _place(root,"StreamLeatherWrap",s.commit(),Vector3.ZERO,mat)

static func _jewel(root:Node3D,name:String,at:Vector3,size:Vector3,mat:Material,verts:int)->void:
 var o:=SphereMesh.new()
 o.radius=.5
 o.height=1.
 o.radial_segments=verts
 o.rings=5
 _place(root,name,o,at,mat).scale=size

static func fittings(root:Node3D)->void:
 var handle:=Node3D.new()
 handle.name="StreamfishBrassLeather"
 root.add_child(handle)
 var old:=_paint("9e5e25",.64,.40)
 var gold:=_paint("dcaa4d",.63,.31)
 var glint:=_paint("edc36b",.54,.32)
 var wood:=_paint("4a2920",.04,.72)
 _ring(handle,"StreamOakCore",-.218,.047,.050,.339,wood)
 _ring(handle,"StreamBrassSocket",-.036,.069,.099,.047,old)
 _ring(handle,"StreamGuardGold",-.012,.093,.094,.025,gold)
 _ring(handle,"StreamGuardRim",-.004,.094,.088,.012,glint)
 _ring(handle,"StreamPommelCollar",-.402,.062,.051,.030,old)
 _strap(handle)
 _jewel(handle,"StreamPommelFrame",Vector3(0,-.454,0),Vector3(.143,.135,.081),gold,16)
 var cobalt:=_paint("377fc9",.32,.25)
 cobalt.emission_enabled=true
 cobalt.emission=Color("215797")
 cobalt.emission_energy_multiplier=.12
 for face:float in [-1.,1.]:
  _jewel(handle,"StreamBluePearl",Vector3(0,-.454,face*.027),Vector3(.108,.108,.053),cobalt,16)

static func _shard(root:Node3D)->void:
 var mesh:=SphereMesh.new()
 mesh.radius=.14
 mesh.height=.41
 mesh.radial_segments=7
 mesh.rings=3
 var shard:=_place(root,"StreamBrokenBlueScale",mesh,Vector3(0,.142,0),_paint("355c77",.25,.41))
 shard.rotation.z=-.22

