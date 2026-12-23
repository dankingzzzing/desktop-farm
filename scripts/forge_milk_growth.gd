extends RefCounted
## Milk-to-galaxy gallery. Every blade is authored upright, then mounted by the normal forge.
const Craft := preload("res://scripts/mesh_craft.gd")
const Bottles := preload("res://scripts/forge_milk_galaxy_bottles.gd")
const Pour := preload("res://scripts/forge_milk_galaxy_pour.gd")
const Ribbon := preload("res://scripts/forge_milk_galaxy_ribbon.gd")
const Cosmos := preload("res://scripts/forge_milk_galaxy_cosmos.gd")
const Orbits := preload("res://scripts/forge_milk_galaxy_orbits.gd")
const GOLD := Color("c48a2e")
const GOLD_LIGHT := Color("e8b653")
const GOLD_EDGE := Color("9b6223")
const CREAM := Color("f8e3bd")

static func _mount_root(parent: Node3D, label: String) -> Node3D:
 var root := Node3D.new()
 root.name = label
 root.position.x = -.39
 root.basis = Basis(Vector3.RIGHT, -.82) * Basis(Vector3.FORWARD, PI * .5)
 parent.add_child(root)
 return root

static func dress(parent: Node3D, stage: int, broken: bool) -> void:
 var body := _mount_root(parent, "MilkBody")
 if broken:
  var c := Craft.new()
  c.egg(Vector3(0,.11,0),Vector3(.42,.36,.31),"CurdCore",CREAM,Basis(Vector3.FORWARD,.29),10)
  c.egg(Vector3(.12,.14,.062),Vector3(.19,.24,.145),"ResidualCream",Color("f6d7ae"),Basis.IDENTITY,8)
  c.mount(body)
  return
 var level := 9 + clampi(stage, 0, 7) * 3
 if level <= 12:
  Bottles.build(body,level)
  return
 if level <= 24:
  Ribbon.build(body,level)
 else:
  Cosmos.build(body,level)
 var pour_fx := Node3D.new()
 pour_fx.name = "MilkPourDecoration"
 body.add_child(pour_fx)
 Pour.build(pour_fx,level)
 _mark_decoration(pour_fx)
 if level in [21,24,30]:
  var space_fx := Node3D.new()
  space_fx.name = "MilkOrbitDecoration"
  body.add_child(space_fx)
  Orbits.build(space_fx,level)
  _mark_decoration(space_fx)

static func _mark_decoration(root: Node3D) -> void:
 for item in root.find_children("*","MeshInstance3D",true,false):
  item.set_meta("forge_decoration",true)

static func fragment(parent: Node3D) -> void:
 var c := Craft.new()
 c.egg(Vector3(.14,.035,.06),Vector3(.24,.13,.145),"MilkShard",CREAM,Basis(Vector3.FORWARD,.49),8)
 c.mount(parent)

static func _gold(col: Color) -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 m.albedo_color=col
 m.metallic=.51
 m.roughness=.42
 return m

static func _strap_point(t: float, across: float, turns: float, phase: float) -> Vector3:
 var ang := TAU * turns * t + phase
 var radius := .049 + .008 * pow(sin(across * PI),.42)
 var lift := lerpf(-.360,-.073,t)
 return Vector3(cos(ang)*radius, clampf(lift+lerpf(-.025,.025,across),-.382,-.062), sin(ang)*radius)

static func _wrap(root: Node3D) -> void:
 var surf := SurfaceTool.new()
 surf.begin(Mesh.PRIMITIVE_TRIANGLES)
 var shades: Array[Color] = [Color("582f21"),Color("825139"),Color("965e3c"),Color("633823")]
 for i in 82:
  var t0 := float(i)/82.
  var t1 := float(i+1)/82.
  for j in 4:
   var a := _strap_point(t0,float(j)/4.,4.6,.19)
   var b := _strap_point(t1,float(j)/4.,4.6,.19)
   var c := _strap_point(t1,float(j+1)/4.,4.6,.19)
   var d := _strap_point(t0,float(j+1)/4.,4.6,.19)
   for v: Vector3 in [a,b,c,a,c,d]:
    surf.set_normal(Vector3(v.x,0.,v.z).normalized())
    surf.set_color(shades[j].darkened(.06*sin(i*.49)))
    surf.add_vertex(v)
 var strap := MeshInstance3D.new()
 strap.name = "MilkLeatherSpiralGrip"
 strap.mesh = surf.commit()
 var mat := StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.roughness=.79
 strap.material_override=mat
 root.add_child(strap)

static func _flared_guard(c, late: bool) -> void:
 var width: float=.246 if late else .179
 for side: float in [-1.,1.]:
  var path: Array[Vector2]=[Vector2(.028,-.072),Vector2(.088,-.045),Vector2(.139,-.017),Vector2(.183,-.007),Vector2(.226,-.015),Vector2(.246,-.039),Vector2(.233,-.060)]
  if not late:
   path=[Vector2(.025,-.067),Vector2(.072,-.034),Vector2(.122,-.013),Vector2(.162,-.008),Vector2(.179,-.020)]
  for i in range(path.size()-1):
   var a:=path[i]
   var b:=path[i+1]
   var r:=lerpf(.034,.013,float(i)/float(path.size()-1))
   var r2:=lerpf(.034,.013,float(i+1)/float(path.size()-1))
   c.rod(Vector3(side*a.x,a.y,0),Vector3(side*b.x,b.y,0),r,"GoldFlaredGuard",GOLD,r2,8)
   if i>0:
    c.egg(Vector3(side*a.x,a.y,0),Vector3.ONE*r*2.05,"GoldFlaredGuard",GOLD,Basis.IDENTITY,7)
   for zside: float in [-1.,1.]:
    c.rod(Vector3(side*a.x,a.y+.009,zside*r*.77),Vector3(side*b.x,b.y+.009,zside*r2*.77),.0059,"GildedRim",GOLD_LIGHT,.004,6)
  if late:
   c.egg(Vector3(side*(width-.013),-.060,0),Vector3(.024,.025,.026),"GoldFlaredGuard",GOLD,Basis.IDENTITY,8)

static func fittings(parent: Node3D, stage: int=0) -> void:
 var root := _mount_root(parent,"MilkFittings")
 var c := Craft.new()
 c.rod(Vector3(0,-.38,0),Vector3(0,-.065,0),.051,"LeatherCore",Color("643824"),.050,12)
 _wrap(root)
 if stage <= 2:
  var width:=.167 if stage<2 else .14
  c.rod(Vector3(0,-.060,0),Vector3(0,-.030,0),width*.91,"GoldShadow",GOLD_EDGE,width,12)
  c.rod(Vector3(0,-.034,0),Vector3(0,-.003,0),width,"GildedBase",GOLD,width,12)
  c.rod(Vector3(0,-.011,0),Vector3(0,.004,0),width*1.02,"GildedRim",GOLD_LIGHT,width*.94,12)
 else:
  _flared_guard(c,stage>=5)
  c.egg(Vector3(0,-.045,0),Vector3(.161,.132,.153),"GoldFlaredGuard",GOLD,Basis.IDENTITY,8)
  for zside: float in [-1.,1.]:
   c.egg(Vector3(0,-.032,zside*.066),Vector3(.076,.115,.029),"GildedRim",GOLD_LIGHT,Basis(Vector3(0.,0.,1.),PI*.25),6)
 c.rod(Vector3(0,-.090,0),Vector3(0,-.055,0),.064,"GoldShadow",GOLD_EDGE,.074,10)
 c.rod(Vector3(0,-.400,0),Vector3(0,-.368,0),.058,"GildedRim",GOLD_LIGHT,.053,12)
 c.egg(Vector3(0,-.443,0),Vector3(.128,.132,.120),"GildedBase",GOLD,Basis.IDENTITY,11)
 c.egg(Vector3(0,-.444,.030),Vector3(.105,.107,.105),"CreamPearlPommel",Color("f2dfc2"),Basis.IDENTITY,12)
 c.egg(Vector3(0,-.444,-.030),Vector3(.105,.107,.105),"CreamPearlPommel",Color("f2dfc2"),Basis.IDENTITY,12)
 var pm:=StandardMaterial3D.new()
 pm.albedo_color=Color("f4ddbb")
 pm.metallic=.14
 pm.roughness=.29
 c.mount(root,{"GildedBase":_gold(GOLD),"GildedRim":_gold(GOLD_LIGHT),"GoldShadow":_gold(GOLD_EDGE),"GoldFlaredGuard":_gold(GOLD),"CreamPearlPommel":pm})
