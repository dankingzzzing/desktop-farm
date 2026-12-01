extends Node3D

# These silhouettes are drawn in the local X/Z plane before adding the spine and grip.
const PROFILES := {
 "iron":[[Vector2(-.43,-.11),Vector2(.62,-.11),Vector2(.90,0),Vector2(.58,.13),Vector2(-.43,.11)],
  [Vector2(-.43,-.11),Vector2(.16,-.18),Vector2(.50,-.20),Vector2(.88,-.34),Vector2(.80,-.03),Vector2(.62,.14),Vector2(.16,.24),Vector2(-.43,.11)],
  [Vector2(-.43,-.11),Vector2(.02,-.15),Vector2(.28,-.28),Vector2(.19,-.45),Vector2(.48,-.34),Vector2(.85,-.51),Vector2(.71,-.22),Vector2(.97,-.03),Vector2(.67,.04),Vector2(.41,.25),Vector2(-.43,.11)]],
 "wheat":[[Vector2(-.43,-.09),Vector2(.23,-.16),Vector2(.85,-.07),Vector2(.98,0),Vector2(.33,.10),Vector2(-.43,.09)],
  [Vector2(-.43,-.09),Vector2(-.05,-.20),Vector2(.40,-.28),Vector2(.89,-.24),Vector2(.63,-.09),Vector2(.98,.01),Vector2(.64,.17),Vector2(.11,.14),Vector2(-.43,.09)],
  [Vector2(-.43,-.09),Vector2(-.07,-.13),Vector2(.63,-.42),Vector2(.38,-.20),Vector2(.97,-.30),Vector2(.67,-.03),Vector2(.99,.08),Vector2(.37,.29),Vector2(-.06,.22),Vector2(-.43,.09)]],
 "honey":[[Vector2(-.43,-.10),Vector2(.15,-.11),Vector2(.47,-.21),Vector2(.77,-.17),Vector2(.92,.01),Vector2(.76,.20),Vector2(.42,.23),Vector2(-.43,.10)],
  [Vector2(-.43,-.09),Vector2(.05,-.11),Vector2(.32,-.38),Vector2(.67,-.39),Vector2(.94,-.15),Vector2(.91,.18),Vector2(.60,.34),Vector2(.32,.27),Vector2(.05,.11),Vector2(-.43,.10)],
  [Vector2(-.43,-.11),Vector2(.03,-.13),Vector2(.25,-.38),Vector2(.51,-.46),Vector2(.82,-.38),Vector2(.99,-.09),Vector2(.90,.24),Vector2(.64,.43),Vector2(.30,.39),Vector2(.07,.17),Vector2(-.43,.11)]],
 "fish":[[Vector2(-.43,-.10),Vector2(.32,-.23),Vector2(.73,-.20),Vector2(.91,-.08),Vector2(.55,.11),Vector2(.02,.15),Vector2(-.43,.11)],
  [Vector2(-.43,-.08),Vector2(.08,-.18),Vector2(.55,-.34),Vector2(.96,-.24),Vector2(.89,-.04),Vector2(.66,-.12),Vector2(.56,.13),Vector2(.03,.20),Vector2(-.43,.08)],
  [Vector2(-.43,-.09),Vector2(-.03,-.12),Vector2(.26,-.32),Vector2(.58,-.45),Vector2(.95,-.31),Vector2(.71,-.09),Vector2(.98,.22),Vector2(.58,.31),Vector2(.38,.12),Vector2(.19,.28),Vector2(-.43,.09)]],
 "moon":[[Vector2(-.43,-.11),Vector2(.29,-.18),Vector2(.88,-.17),Vector2(.70,.01),Vector2(.33,.13),Vector2(-.43,.11)],
  [Vector2(-.43,-.11),Vector2(.14,-.27),Vector2(.52,-.34),Vector2(.92,-.26),Vector2(.64,-.14),Vector2(.39,.07),Vector2(.30,.24),Vector2(-.43,.11)],
  [Vector2(-.43,-.11),Vector2(-.02,-.25),Vector2(.38,-.40),Vector2(.82,-.41),Vector2(.98,-.25),Vector2(.63,-.23),Vector2(.42,-.10),Vector2(.35,.16),Vector2(.54,.34),Vector2(.20,.34),Vector2(-.43,.11)]]
}
const BLANK := [Vector2(-.43,-.09),Vector2(.43,-.10),Vector2(.59,0),Vector2(.43,.10),Vector2(-.43,.09)]
const FRUIT_CONTOURS := {
 "pumpkin":Vector3(.24,.05,0.),
 "tomato":Vector3(.04,-.04,.04),
 "corn":Vector3(-.16,.02,-.06),
 "strawberry":Vector3(.11,-.06,.02),
 "moonpumpkin":Vector3(.06,.12,.065),
}

var _key := ""
var _grade := -1
var _level := -1
var _infusion := ""
var _cracked := false
var _blade: MeshInstance3D
var _fragment: MeshInstance3D
var _etching: MultiMesh
var _steel: StandardMaterial3D
var _tint := Color.WHITE

func display(family: String,shape: int,heat: int,tint: Color,cracked: bool=false,level: int=0,infusion: String="") -> void:
 if _key!=family or _grade!=shape or _cracked!=cracked or _infusion!=infusion:
  _key=family
  _grade=shape
  _cracked=cracked
  _infusion=infusion
  _tint=tint
  _level=-1
  _rebuild()
 if _level!=level:
  _level=level
  _reshape()
 var warmth := smoothstep(30.,96.,float(heat))
 _steel.albedo_color = Color("93a9b2").lerp(_tint,.24+shape*.12).lerp(Color("f59556"),warmth*.64)
 _steel.emission = _tint.lerp(Color("ff683f"),warmth*.72)
 _steel.emission_energy_multiplier=.035+warmth*.36+shape*.052

func _rebuild() -> void:
 for child in get_children():
  remove_child(child)
  child.queue_free()
 _steel=StandardMaterial3D.new()
 _steel.vertex_color_use_as_albedo=true
 _steel.cull_mode=BaseMaterial3D.CULL_DISABLED
 _steel.metallic=.47
 _steel.roughness=.33
 _steel.emission_enabled=true
 _blade=MeshInstance3D.new()
 _blade.material_override=_steel
 add_child(_blade)
 if _cracked:
  _fragment=MeshInstance3D.new()
  _fragment.material_override=_steel
  _fragment.position=Vector3(.083,-.01,.086)
  _fragment.rotation.y=-.18
  add_child(_fragment)
 _make_etching()
 var leather:=CylinderMesh.new()
 leather.top_radius=.057
 leather.bottom_radius=.064
 leather.height=.40
 leather.radial_segments=12
 _mesh(leather,Vector3(-.64,0,0),Color("514035"),.84).rotation.z=PI*.5
 var brass:=BoxMesh.new()
 brass.size=Vector3(.108,.093,.36+_grade*.047)
 _mesh(brass,Vector3(-.43,.006,0),Color("b89458"),.39)
 var counterweight:=SphereMesh.new()
 counterweight.radius=.078
 counterweight.height=.15
 counterweight.radial_segments=12
 _mesh(counterweight,Vector3(-.84,0,0),_tint,.43)
 if _grade>=2:
  var jewel:=PrismMesh.new()
  jewel.size=Vector3(.17,.075,.135)
  var detail:=_mesh(jewel,Vector3(-.18,.065,0),_tint.lightened(.22),.25)
  detail.rotation.y=PI*.5
  if _key=="honey":
   for pair in [Vector2(.37,-.10),Vector2(.54,0),Vector2(.72,-.10),Vector2(.43,.12),Vector2(.69,.12)]:
    var hex:=CylinderMesh.new()
    hex.radial_segments=6
    hex.top_radius=.066
    hex.bottom_radius=.077
    hex.height=.023
    var inlay:=_mesh(hex,Vector3(pair.x,.068,pair.y),Color("b1784a"),.34)
    inlay.rotation.y=.52

 if _infusion!="":
  _mount_fruit_inlay()

func _mount_fruit_inlay() -> void:
 for i in 3:
  var seed:=SphereMesh.new()
  seed.radius=.071-i*.011
  seed.height=.098
  seed.radial_segments=10
  seed.rings=4
  var angle:=TAU*i/3.
  var detail:=_mesh(seed,Vector3(-.24+.066*cos(angle),.065,.085*sin(angle)),_tint.lightened(.16),.34)
  detail.scale=Vector3(1.36,.64,.90)
  detail.rotation.y=angle
  var finish: StandardMaterial3D=detail.material_override
  finish.emission_enabled=true
  finish.emission=_tint
  finish.emission_energy_multiplier=.24

func _make_etching() -> void:
 var mark:=BoxMesh.new()
 mark.size=Vector3(.027,.008,.083)
 var frame:=StandardMaterial3D.new()
 frame.albedo_color=_tint.lightened(.12)
 frame.emission_enabled=true
 frame.emission=_tint
 frame.emission_energy_multiplier=.43
 frame.roughness=.38
 mark.material=frame
 _etching=MultiMesh.new()
 _etching.transform_format=MultiMesh.TRANSFORM_3D
 _etching.mesh=mark
 _etching.instance_count=12
 for i in 12:
  var angle:=.47 if i%2==0 else -.47
  var point:=Vector3(-.32+.059*i,.065,cos(i*1.39)*.010)
  _etching.set_instance_transform(i,Transform3D(Basis(Vector3.UP,angle),point))
 var pattern:=MultiMeshInstance3D.new()
 pattern.multimesh=_etching
 pattern.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(pattern)

func _reshape() -> void:
 var vertices:=Array(BLANK if _grade==0 else PROFILES[_key][_grade-1])
 var points:=PackedVector2Array()
 var fruit: Vector3=FRUIT_CONTOURS.get(_infusion,Vector3.ZERO)
 for i in vertices.size():
  var vertex: Vector2=vertices[i]
  var weight := smoothstep(-.40,.72,vertex.x)
  var shoulder := sin(clampf((vertex.x+.40)/1.39,0.,1.)*PI)
  vertex.x+=weight*(.009*_level+fruit.y)
  vertex.y*=1.+weight*.014*_level+shoulder*fruit.x
  vertex.y+=weight*fruit.z
  if i>0 and i<vertices.size()-1:vertex.y+=weight*.008*sin(i*2.+_level*.73)
  points.append(vertex)
 _etching.visible_instance_count=0 if _cracked else clampi(_level,0,_etching.instance_count)
 if _cracked:
  var cut:=PackedVector2Array([Vector2(.14,-1),Vector2(.178,-1),Vector2(.23,1),Vector2(.19,1)])
  var shards:=Geometry2D.clip_polygons(points,cut)
  if shards.size()==2:
   if shards[0][0].x>shards[1][0].x:shards.reverse()
   _blade.mesh=_beveled(shards[0])
   _fragment.mesh=_beveled(shards[1])
   return
 _blade.mesh=_beveled(points)

func _mesh(shape: Mesh,at: Vector3,tint: Color,roughness: float) -> MeshInstance3D:
 var item:=MeshInstance3D.new()
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=tint
 mat.roughness=roughness
 item.mesh=shape
 item.material_override=mat
 item.position=at
 add_child(item)
 return item

func _beveled(points: PackedVector2Array) -> ArrayMesh:
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var inset := PackedVector2Array()
 for point in points:
  inset.append(Vector2(point.x*.95-.022,point.y*.69))
 var indices := Geometry2D.triangulate_polygon(inset)
 for i in indices:
  var top := inset[i]
  _vertex(surface,Vector3(top.x,.064,top.y),Color("d4e0de"),Vector3.UP)
 for i in points.size():
  var after := (i+1)%points.size()
  var a:=points[i]
  var b:=points[after]
  var aa:=inset[i]
  var bb:=inset[after]
  var outer_a:=Vector3(a.x,.009,a.y)
  var outer_b:=Vector3(b.x,.009,b.y)
  var ridge_a:=Vector3(aa.x,.064,aa.y)
  var ridge_b:=Vector3(bb.x,.064,bb.y)
  var normal:=(ridge_a-outer_a).cross(outer_b-outer_a).normalized()
  if normal.y<0.:normal=-normal
  var edge:=Color("f2eee1") if i%2==0 else Color("acc4cd")
  for pos in [outer_a,outer_b,ridge_a,outer_b,ridge_b,ridge_a]:
   _vertex(surface,pos,edge,normal)
 return surface.commit()

func _vertex(surface: SurfaceTool,point: Vector3,tint: Color,normal: Vector3) -> void:
 surface.set_color(tint)
 surface.set_normal(normal)
 surface.add_vertex(point)
