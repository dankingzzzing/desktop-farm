extends RefCounted

const Worktop := preload("res://scripts/cooking_worktop.gd")
const EGG := preload("res://assets/workbench/egg_kenney.glb")
const WHOLE_BOUNDS := AABB(Vector3(-.285,0.,-.28),Vector3(.57,.60,.56))
const RAW_WHITE := Color(.90,.85,.69,.56)
const COOKED_WHITE := Color("fff1d6")
const YOLK := Color("f8a638")

static var _white_mesh: ArrayMesh
static var _fold_mesh: ArrayMesh
static var _shell_meshes: Array[ArrayMesh]=[]

var root: Node3D
var contents: Node3D
var whole: Node3D
var halves: Array[MeshInstance3D]=[]
var white: MeshInstance3D
var edge: MeshInstance3D
var yolk: MeshInstance3D
var clumps: Array[MeshInstance3D]=[]
var cracked := false
var mixed_at := 0
var readiness := 0.
var charred := 0.
var separated := true

func _init(table: Worktop,item: String,build_shell: bool=true) -> void:
 root=table.holder(Vector3.ZERO)
 root.name="DuckEgg" if item=="duck_egg" else "Egg"
 contents=table.holder(Vector3.ZERO,root)
 contents.name="CrackedContents"
 if not _white_mesh:_white_mesh=_white_shape()
 if not _fold_mesh:_fold_mesh=_fold_shape(table)
 edge=table._mesh(contents,_white_mesh,Vector3(0,.008,0),Color("be823f"),.77)
 edge.name="FriedEdge"
 edge.hide()
 white=table._mesh(contents,_white_mesh,Vector3(0,.021,0),RAW_WHITE,.19)
 white.name="EggWhite"
 white.material_override=white.material_override.duplicate()
 yolk=table.orb(contents,Vector3(.041,.079,-.031),Vector3(.178,.105,.168),YOLK,.22)
 yolk.name="Yolk"
 yolk.material_override=yolk.material_override.duplicate()
 for i in 6:
  var angle:=i*TAU/6.+.24
  var tint:=YOLK.lerp(COOKED_WHITE,.15+.17*(i%4))
  var center:=Vector3(.189*cos(angle),.014+.019*(i%3),.137*sin(angle))
  if i==4:center=Vector3(.014,.089,.025)
  var clump:=table._mesh(contents,_fold_mesh,center,tint,.54)
  clump.name="Curd%d"%i
  clump.scale=Vector3(.221+.031*sin(angle*3.5),.086,.136+.025*cos(angle*2.3))
  clump.rotation=Vector3(.11*sin(angle*1.3),angle+.71,.14*cos(angle*1.8))
  clump.material_override=clump.material_override.duplicate()
  clump.material_override.vertex_color_use_as_albedo=true
  clump.hide()
  clumps.append(clump)
 if not build_shell:return
 cook(0.,0.,false,false)
 contents.hide()
 whole=table.asset(EGG,root,Vector3.ZERO,Vector3(4.253,3.632,4.18))
 whole.name="WholeShell"
 var tint:=Color("a8c7a6") if item=="duck_egg" else Color("edbb88")
 for shell in whole.find_children("*","MeshInstance3D",true,false):
  shell.material_override=table._material(tint,.59,0.)
 if _shell_meshes.is_empty():
  _shell_meshes.append(_shell_shape(1.))
  _shell_meshes.append(_shell_shape(-1.))
 for i in 2:
  var half:=table._mesh(root,_shell_meshes[i],Vector3.UP*.30,tint.lightened(.07),.65)
  var paint:=half.material_override.duplicate() as StandardMaterial3D
  paint.cull_mode=BaseMaterial3D.CULL_DISABLED
  half.material_override=paint
  half.hide()
  halves.append(half)

func crack() -> void:
 if cracked:return
 cracked=true
 whole.hide()
 for i in halves.size():
  var part:=halves[i]
  var side:=1. if i==0 else -1.
  part.show()
  var motion:=root.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD)
  motion.tween_property(part,"position",Vector3(side*.48,.46,.20),.25)
  motion.tween_property(part,"rotation:z",-side*.72,.25)
  motion.chain().tween_property(part,"scale",Vector3.ONE*.06,.13)
  motion.tween_callback(part.hide)
 contents.show()
 contents.position.y=-.18
 contents.scale=Vector3(.51,1.34,.52)

func seat(moves: int) -> void:
 if not cracked:
  crack()
  for half in halves:half.hide()
 mixed_at=moves
 var settling:=root.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 settling.tween_property(contents,"position:y",0.,.18)
 settling.tween_property(contents,"scale",Vector3.ONE,.42)

func cook(progress: float,scorch: float,stirred: bool,dry_heat: bool) -> void:
 readiness=clampf(progress,0.,1.)
 charred=clampf(scorch,0.,1.)
 separated=not stirred
 var set:=smoothstep(.09,.66,readiness)
 var browned:=smoothstep(.64,1.,readiness+charred*.42) if dry_heat else charred*.24
 var white_paint:=white.material_override as StandardMaterial3D
 white_paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA if set<.96 else BaseMaterial3D.TRANSPARENCY_DISABLED
 white_paint.albedo_color=RAW_WHITE.lerp(COOKED_WHITE,set).lerp(Color("b77d46"),browned*.39)
 white_paint.roughness=lerpf(.16,.76,set)
 white.scale.y=lerpf(.60,1.07,set)
 white.visible=separated
 edge.visible=separated and browned>.15
 edge.scale=Vector3(1.01+(.07*browned),.56,1.01+(.07*browned))
 yolk.visible=separated
 yolk.scale.y=lerpf(.111,.081,set)
 var yolk_paint:=yolk.material_override as StandardMaterial3D
 yolk_paint.albedo_color=YOLK.lerp(Color("f4c15e"),set*.45).lerp(Color("9c5528"),browned*.41)
 yolk_paint.roughness=lerpf(.18,.53,set)
 for i in clumps.size():
  var curd:=clumps[i]
  curd.visible=stirred
  if not stirred:continue
  curd.scale.y=.086*lerpf(.42,1.18,set)
  var paint:=curd.material_override as StandardMaterial3D
  paint.albedo_color=YOLK.lerp(COOKED_WHITE,.12+.15*(i%4)+.16*set).lerp(Color("bd723c"),browned*.26)
  paint.roughness=lerpf(.24,.58,set)

func caption() -> String:
 if not separated:return "蛋液拌匀" if readiness<.27 else "蛋液凝成小块"
 if readiness<.21:return "蛋白透亮 · 蛋黄流心"
 if readiness<.66:return "蛋白逐渐转白 · 蛋黄仍有光泽"
 return "蛋白凝固 · 蛋黄定型"

static func serve(table: Worktop,item: String,finish: Dictionary,dry_heat: bool) -> Node3D:
 var egg:=new(table,item,false)
 egg.cook(float(finish.get("readiness",.73)),float(finish.get("charred",0.)),bool(finish.get("mixed",false)),dry_heat)
 for mesh in egg.contents.get_children():
  if not mesh.visible:
   egg.contents.remove_child(mesh)
   mesh.queue_free()
 return egg.root

# A shared rolled, scalloped egg curd. Thin edges catch light while the
# center rises as the egg sets; the same fold is used again when served.
static func _fold_shape(table: Worktop) -> ArrayMesh:
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ring:=table.food_ring(Vector3.ZERO,Vector2.ZERO,24)
 var palette:=[Color("da9853"),Color("f5c67c"),Color("fff2c8"),Color("fffdf4"),Color("fce6c1"),Color.WHITE]
 var profile:=[Vector2(.75,.03),Vector2(1.,.24),Vector2(.96,.61),Vector2(.83,.93),Vector2(.62,.57),Vector2(0.,.82)]
 for k in profile.size():
  var next:=PackedVector3Array()
  for i in 24:
   var a:=TAU*i/24.
   var r: float=profile[k].x*(1.+.12*sin(5.*a)+.18*cos(3.*a+.75))
   var p:=Vector3(r*cos(a),profile[k].y,r*sin(a))
   p.z+=p.x*p.x*.29
   if k>0:p.y+=.34*r*sin(a*3.+.68)+.23*sin(6.*p.x)
   next.append(p)
  table._band(surface,ring,next,palette[k])
  ring=next
 surface.generate_normals()
 surface.index()
 return surface.commit()

static func _outline(angle: float) -> Vector3:
 var curve:=1.+.10*sin(3.*angle+.7)+.056*cos(5.*angle)+.025*sin(11.*angle+.4)
 return Vector3(.495*cos(angle)*curve,0.,.375*sin(angle)*curve)

static func _white_shape() -> ArrayMesh:
 var mesh:=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 30:
  var a:=_outline(i*TAU/30.)
  var b:=_outline((i+1)*TAU/30.)
  var inner_a:=a*.83+Vector3.UP*.026
  var inner_b:=b*.83+Vector3.UP*.026
  for point in [Vector3.UP*.026,inner_a,inner_b,inner_a,a,inner_b,inner_b,a,b]:
   mesh.add_vertex(point)
 mesh.generate_normals()
 return mesh.commit()

static func _shell_shape(side: float) -> ArrayMesh:
 var mesh:=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row in 6:
  for i in 18:
   var first:=i*TAU/18.
   var second:=(i+1)*TAU/18.
   var a:=_shell_point(side,first,row/6.)
   var b:=_shell_point(side,second,row/6.)
   var c:=_shell_point(side,first,(row+1)/6.)
   var d:=_shell_point(side,second,(row+1)/6.)
   var face: Array=[a,b,c,b,d,c] if side>0. else [a,c,b,b,c,d]
   for vertex in face:
    mesh.set_normal(vertex.normalized())
    mesh.add_vertex(vertex)
 return mesh.commit()

static func _shell_point(side: float,angle: float,rim: float) -> Vector3:
 var latitude:=rim*(PI*.5+.046*sin(9.*angle)+.071*sin(5.*angle+.38))
 var radius:=sin(latitude)*(1.-.07*side*cos(latitude))
 return Vector3(.283*cos(angle)*radius,side*.30*cos(latitude),.279*sin(angle)*radius)
