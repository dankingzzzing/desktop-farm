extends RefCounted

# Extra silhouette and glazing live on the movable, rebuildable site, NOT the
# imported shell: surveying, collision and the renderer's roof probes stay intact.
const Craft := preload("res://scripts/mesh_craft.gd")
const Layout := preload("res://scripts/ranch_layout.gd")
const OAK := Color("845337")
const TEAL := Color("406e67")
const SAGE := Color("81a68a")
const VANILLA := Color("ffe3a4")
const HONEY := Color("e6a13e")
const BRICK := Color("bc5736")
const SHADE := Color("3b4545")
const GLASS := Color("345752")

# Keep small ornaments in one vertex-painted batch; night windows are separate
# so they can share the world's daylight uniform without creating more lights.
static func _mount(parent: Node3D, c: Craft, label: String) -> void:
 var tool:=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var offset:=0
 for part in c.surfaces():
  var arrays: Array=part.mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
  tool.set_color(part.color)
  for i in vertices.size():
   tool.set_normal(normals[i])
   tool.add_vertex(vertices[i])
  for index in arrays[Mesh.ARRAY_INDEX]:tool.add_index(offset+index)
  offset+=vertices.size()
 var paint:=StandardMaterial3D.new()
 paint.vertex_color_use_as_albedo=true
 paint.vertex_color_is_srgb=true
 paint.roughness=.78
 tool.set_material(paint)
 var trim:=MeshInstance3D.new()
 trim.name=label
 trim.mesh=tool.commit()
 parent.add_child(trim)

static func _quad(c: Craft,a: Vector3,b: Vector3,d: Vector3,e: Vector3,tint: Color) -> void:
 var strip:=SurfaceTool.new()
 strip.begin(Mesh.PRIMITIVE_TRIANGLES)
 var normal: Vector3=(d-a).cross(b-a).normalized()
 for p in [a,b,d,a,d,e]:
  strip.set_normal(normal)
  strip.add_vertex(p)
 for p in [a,d,b,a,e,d]:
  strip.set_normal(-normal)
  strip.add_vertex(p)
 c.add(strip.commit(),Transform3D.IDENTITY,"Fold"+tint.to_html(),tint)

static func camp(tent: Node3D) -> void:
 var c:=Craft.new()
 # Fold each flap towards the pole, leaving the bedroll in view.
 for side in [-1.,1.]:
  var shoulder:=Vector3(side*.34,.84,.901)
  var hem:=Vector3(side*.70,.061,.958)
  var peg:=Vector3(side*1.066,.061,.90)
  _quad(c,shoulder,hem,peg,Vector3(side*1.066,.317,.90),SAGE)
  c.rod(shoulder,hem,.022,"Binding",VANILLA,-1.,6)
  c.rod(hem,peg,.016,"Binding",VANILLA,-1.,6)
 c.rod(Vector3(0,1.0,.78),Vector3(0,1.60,.78),.028,"Oak",OAK)
 _quad(c,Vector3(0,1.56,.78),Vector3(.28,1.52,.85),Vector3(.28,1.31,.85),Vector3(0,1.32,.78),BRICK)
 _quad(c,Vector3(.28,1.52,.85),Vector3(.49,1.54,.80),Vector3(.49,1.34,.80),Vector3(.28,1.31,.85),BRICK)
 c.rod(Vector3(0,1.60,.78),Vector3(0,1.67,.78),.047,"Brass",HONEY,.035)
 _mount(tent,c,"RolledFlaps")

static func cottage(anchor: Node3D,sunroom: bool,windows: ShaderMaterial) -> void:
 anchor.scale=Vector3.ONE*Layout.HOUSE_SCALE
 var c:=Craft.new()
 var glass:=Craft.new()
 # In the two bays between the cottage's existing timber uprights.
 for side in [-1.,1.]:
  for z in [-.535,.345]:
   var p:=Vector3(side*1.61,1.61,z)
   c.box(p,Vector3(.098,1.056,.68),"WindowFrame",OAK)
   glass.box(p+Vector3(side*.057,0,0),Vector3(.048,.883,.526),"DayWindows",GLASS)
   c.box(p+Vector3(side*.084,.052,0),Vector3(.038,.056,.552),"Lead",VANILLA)
   c.box(p+Vector3(side*.081,0,0),Vector3(.038,.882,.045),"Lead",VANILLA)
   c.box(p+Vector3(side*.03,-.523,0),Vector3(.201,.104,.750),"Sill",TEAL)
   c.box(p+Vector3(side*.04,.528,0),Vector3(.188,.083,.756),"Sill",TEAL)
  # Wrap the bargeboard ends; no extra pieces in the doorway.
  for z in [-1.82,1.82]:
   c.rod(Vector3(side*1.80,2.984,z),Vector3(side*1.80,2.984,z+signf(z)*.072),.085,"Peg",HONEY,.061,8)
 if sunroom:_lantern(c,glass)
 _mount(anchor,c,"CedarCasements")
 glass.mount(anchor,{"DayWindows":windows} if windows else {})

# The rear workshop is hidden behind the main house from the normal farm view.
# Its daylight lantern therefore breaks the ridge, clear of the flue to the right.
static func _lantern(c: Craft,glass: Craft) -> void:
 var p:=Vector3(0,4.726,-.52)
 c.box(p-Vector3.UP*.267,Vector3(.972,.603,1.022),"WindowFrame",OAK)
 c.box(p+Vector3.UP*.039,Vector3(1.037,.097,1.087),"Sill",TEAL)
 glass.box(p+Vector3.UP*.30,Vector3(.873,.450,.923),"DayWindows",GLASS)
 for side in [-1.,1.]:
  for edge in [-1.,1.]:
   c.box(p+Vector3(side*.446,.29,edge*.471),Vector3(.082,.448,.082),"Lead",VANILLA)
  for slot in [-.147,.147]:
   c.box(p+Vector3(side*.448,.29,slot),Vector3(.039,.431,.041),"Lead",VANILLA)
   c.box(p+Vector3(slot,.29,side*.470),Vector3(.041,.431,.039),"Lead",VANILLA)
 c.box(p+Vector3.UP*.536,Vector3(1.205,.079,1.205),"WindowFrame",OAK)
 for k in 4:
  var angle:=PI*.5*k
  var rot:=Basis(Vector3.UP,angle)
  var edge:=Vector3(.60,.574,.60)
  var top:=Vector3(.132,.901,.132)
  var a:=p+rot*edge
  var b:=p+rot*Vector3(-edge.x,edge.y,edge.z)
  var d:=p+rot*Vector3(-top.x,top.y,top.z)
  var e:=p+rot*top
  _quad(c,a,b,d,e,TEAL)
  c.rod(a,e,.025,"Seam",SAGE,-1.,6)
 c.box(p+Vector3.UP*.898,Vector3(.340,.077,.340),"Peg",HONEY)
 c.rod(p+Vector3.UP*.917,p+Vector3.UP*1.09,.054,"Peg",HONEY,.037)
 c.egg(p+Vector3.UP*1.097,Vector3(.182,.236,.182),"Peg",HONEY,Basis.IDENTITY,8)

static func warehouse(anchor: Node3D,station: bool) -> void:
 var c:=Craft.new()
 # Vertical freight banners flank the existing sheaf, out of the cargo lane.
 for side in [-1.,1.]:
  var p:=Vector3(side*1.846,1.579,3.407)
  c.rod(p+Vector3(-.276,.425,0),p+Vector3(.276,.425,0),.042,"Oak",OAK)
  c.box(p,Vector3(.389,.843,.046),"Banner",TEAL)
  for y in [-.345,.345]:
   c.box(p+Vector3(0,y,.022),Vector3(.391,.049,.017),"Braid",HONEY)
  c.rod(p+Vector3(0,-.19,.029),p+Vector3(0,.11,.029),.017,"Emblem",VANILLA,-1.,5)
  for sign_x in [-1.,1.]:
   for y in [-.093,.02]:
    var a:=p+Vector3(0,y,.029)
    c.rod(a,a+Vector3(.102*sign_x,.116,0),.037,"Emblem",VANILLA,.025,6)
 if station:
  # A low ridge monitor identifies the distribution station from both sides.
  var p:=Vector3(0,3.351,1.675)
  c.box(p+Vector3.UP*.014,Vector3(1.004,.546,1.837),"Oak",OAK)
  for side in [-1.,1.]:
   for i in 3:
    c.box(p+Vector3(.52*side,.019+.113*i,0),Vector3(.086,.063,1.765),"Vents",VANILLA)
   for z in [-.86,0.,.86]:
    c.box(p+Vector3(.553*side,.111,z),Vector3(.065,.424,.075),"Oak",OAK)
   for i in 3:
    c.box(p+Vector3(0,.019+.113*i,.926*side),Vector3(.815,.058,.053),"Vents",VANILLA)
   var panel:=BoxMesh.new()
   panel.size=Vector3(.795,.083,2.169)
   c.add(panel,Transform3D(Basis(Vector3.BACK,-.34*side),p+Vector3(.358*side,.399,0)),"BakedClay",BRICK)
  var gable:=PrismMesh.new()
  gable.size=Vector3(1.004,.212,1.834)
  c.add(gable,Transform3D(Basis.IDENTITY,p+Vector3.UP*.363),"Oak",OAK)
  c.rod(p+Vector3(0,.541,-1.118),p+Vector3(0,.541,1.118),.065,"Braid",HONEY)
 _mount(anchor,c,"FreightPennants")

# A simple hen relief reads above the opening without changing the entrance.
static func hen_sign(anchor: Node3D) -> void:
 var c:=Craft.new()
 var p:=Vector3(0,1.817,2.858)
 c.rod(p-Vector3.BACK*.199,p,.256,"Seal",OAK,.256,14)
 c.rod(p,p+Vector3.BACK*.026,.222,"EggSeal",TEAL,.222,14)
 c.egg(p+Vector3(-.035,-.043,.044),Vector3(.261,.197,.069),"Feather",VANILLA,Basis.IDENTITY,8)
 c.egg(p+Vector3(.069,.047,.045),Vector3(.150,.169,.071),"Feather",VANILLA,Basis.IDENTITY,8)
 c.rod(p+Vector3(-.104,-.045,.048),p+Vector3(-.166,.044,.050),.047,"Feather",VANILLA,.022,5)
 c.rod(p+Vector3(.10,.043,.060),p+Vector3(.189,.023,.06),.046,"Beak",HONEY,.006,5)
 c.rod(p+Vector3(.075,.058,.071),p+Vector3(.075,.058,.094),.019,"Eye",SHADE,-1.,6)
 c.egg(p+Vector3(.047,.125,.047),Vector3(.12,.074,.073),"Comb",BRICK,Basis.IDENTITY,6)
 _mount(anchor,c,"HenMedallion")
