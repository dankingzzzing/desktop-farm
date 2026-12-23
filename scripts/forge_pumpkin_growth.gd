extends RefCounted
## Built along X, gripped at the negative end like the other forge models.
const Craft := preload("res://scripts/mesh_craft.gd")
const EARLY := preload("res://scripts/forge_pumpkin_early.gd")
const TOWN := preload("res://scripts/forge_pumpkin_town.gd")
const CASTLE := preload("res://scripts/forge_pumpkin_castle.gd")

static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3, color: Color) -> void:
 var n: Vector3=(c-a).cross(b-a).normalized()
 if n.length_squared()<.1:return
 var pts:=PackedVector3Array([a,b,c] if n.dot(out)>=0. else [a,c,b])
 if n.dot(out)<0.:n=-n
 for p in pts:
  tool.set_normal(n)
  tool.set_color(color)
  tool.add_vertex(p)

static func _rind_point(rows: Array, i: int, j: int, sectors: int) -> Vector3:
 var row: Array=rows[i]
 var a: float=TAU*float(j)/float(sectors)
 var r: float=float(row[1])*(.91+.09*cos(a*8.))
 return Vector3(float(row[0]),r*cos(a),r*sin(a))

static func _rind(parent: Node3D, title: String, rows: Array) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const COUNT := 32
 for i in rows.size()-1:
  for j in COUNT:
   var a:=_rind_point(rows,i,j,COUNT)
   var b:=_rind_point(rows,i+1,j,COUNT)
   var c:=_rind_point(rows,i+1,j+1,COUNT)
   var d:=_rind_point(rows,i,j+1,COUNT)
   var n:=Vector3(0.,cos(TAU*(float(j)+.5)/COUNT),sin(TAU*(float(j)+.5)/COUNT))
   var color:=Color("e57822").lerp(Color("ffaa3a"),.3+.22*cos(i*.8+j*1.5))
   _triangle(st,a,b,c,n,color)
   _triangle(st,a,c,d,n,color.darkened(.09))
 var mesh:=MeshInstance3D.new()
 mesh.name=title
 mesh.mesh=st.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=.78
 mesh.material_override=mat
 parent.add_child(mesh)

static func fittings(parent: Node3D, stage: int) -> void:
 var craft:=Craft.new()
 craft.rod(Vector3(-.785,0,0),Vector3(-.45,0,0),.054,"PumpkinChestnutGrip",Color("512e23"),.062,12)
 for i in 54:
  var t:=float(i)/54.
  var u:=float(i+1)/54.
  var a:=t*TAU*5.
  var b:=u*TAU*5.
  craft.rod(Vector3(lerpf(-.778,-.468,t),.057*cos(a),.057*sin(a)),Vector3(lerpf(-.778,-.468,u),.057*cos(b),.057*sin(b)),.009,"PumpkinLeatherWrap",Color("9c6240").darkened(.22+.12*sin(t*11.)),.008,5)
 for side in 8:
  var phi:=TAU*float(side)/8.
  var direction:=Vector3(0,cos(phi),sin(phi))
  var span:=(.208 if stage==0 else .176)+.032*absf(sin(phi))
  craft.leaf(Vector3(-.426,0,0)+direction*.027,Vector3(-.413,0,0)+direction*span*.54,Vector3(-.495,0,0)+direction*span,.039,"PumpkinLeafGuard",Color("628b25").lerp(Color("96ae3c"),.28+.18*sin(phi)))
  craft.leaf(Vector3(-.787,0,0),Vector3(-.794,0,0)+direction*.038,Vector3(-.821,0,0)+direction*.069,.012,"PumpkinPommelSepals",Color("687c2b").lightened(.18*cos(phi)))
 craft.rod(Vector3(-.458,0,0),Vector3(-.371 if stage>=4 else -.355,0,0),.063,"PumpkinStemJoint",Color("557526"),.063,10)
 craft.mount(parent)
 _rind(parent,"PocketPumpkinPommel",[[-.909,.001],[-.897,.045],[-.866,.066],[-.828,.062],[-.808,.034],[-.803,.001]])

static func fragment(parent: Node3D) -> void:
 _rind(parent,"BrokenPumpkinRind",[[-.02,.003],[.012,.084],[.13,.103],[.24,.074],[.29,.003]])

static func dress(parent: Node3D, stage: int, broken: bool) -> void:
 if not broken:
  if stage<4:EARLY.build(parent,stage)
  elif stage<7:TOWN.build(parent,stage)
  else:CASTLE.build(parent,stage)
  return
 _rind(parent,"PumpkinRindBody",[[-.4,.002],[-.33,.146],[-.20,.218],[-.04,.174],[.01,.12],[.02,.002]])