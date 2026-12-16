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

static func camp(tent: Node3D,c: Craft) -> void:
 _flysheet(c)
 _rear_canvas(c)
 for side in [-1.,1.]:
  # Fabric bunches at the tie, then opens again down to the groundsheet.
  var top:=Vector3(side*.319,.858,.922)
  var tie:=Vector3(side*.681,.402,.945)
  var knee:=Vector3(side*.929,.402,.897)
  var hem:=Vector3(side*.522,.061,.955)
  var peg:=Vector3(side*1.067,.061,.896)
  _quad(c,top,tie,knee,Vector3(side*.597,.648,.899),SAGE)
  _quad(c,tie,knee,peg,hem,SAGE)
  _quad(c,knee,peg,Vector3(side*1.07,.30,.896),Vector3(side*1.01,.36,.896),TEAL)
  c.rod(top,tie,.026,"Binding",VANILLA,-1.,6)
  c.rod(tie,hem,.026,"Binding",VANILLA,-1.,6)
  c.rod(hem,peg,.014,"Binding",VANILLA,-1.,6)
  c.rod(tie+Vector3.BACK*.015,knee+Vector3.BACK*.015,.035,"Leather",BRICK,-1.,6)
  var button:=tie+Vector3(side*.036,0,.037)
  c.rod(button,button+Vector3.BACK*.026,.034,"Brass",HONEY,.026)
 _rucksack(c,Vector3(.331,.054,.583))
 _mount(tent,c,"RolledFlaps")

# Tensioned rain fly. Its ridgeline clears the original roof cap even at
# the centre of the sag, and the overhang never exceeds the existing pegs.
static func _flysheet(c: Craft) -> void:
 for post in [-1.,1.]:
  c.rod(Vector3(0,1.122,post*.957),Vector3(0,1.225,post*.986),.033,"Oak",OAK)
  c.rod(Vector3(0,1.201,post*.974),Vector3(0,1.234,post*.979),.041,"Brass",HONEY,.031)
 for side in [-1.,1.]:
  var last_ridge:=Vector3.ZERO
  var last_seam:=Vector3.ZERO
  var last_edge:=Vector3.ZERO
  for i in 7:
   var t:=i/3.-1.
   var ridge:=Vector3(0,1.225-.014*(1.-t*t),t*.993)
   var seam:=ridge+Vector3(side*.527,-.399,0)
   var edge:=seam+Vector3(side*.077,-.069-.028*(i%2),0)
   if i>0:
    _quad(c,last_ridge,ridge,seam,last_seam,TEAL)
    _quad(c,last_seam,seam,edge,last_edge,SAGE)
    c.rod(last_seam,seam,.011,"Binding",VANILLA,-1.,5)
   if i==0 or i==6:
    c.rod(ridge,seam,.016,"Binding",VANILLA,-1.,6)
    c.rod(edge,Vector3(side*1.067,.30,t*.88),.012,"Lash",Color("eed2a3"),-1.,5)
   last_ridge=ridge
   last_seam=seam
   last_edge=edge

static func _rear_canvas(c: Craft) -> void:
 # A genuine opening either side of the centre pole, not a painted window.
 var z:=-.887
 c.box(Vector3(0,.196,z),Vector3(2.132,.293,.019),"Canvas",SAGE)
 for side in [-1.,1.]:
  var a:=Vector3(side*.39,.339,z)
  var b:=Vector3(side*.39,.658,z)
  _quad(c,a,b,Vector3(side*.594,.658,z),Vector3(side*1.041,.339,z),SAGE)
  _quad(c,Vector3(0,.655,z),Vector3(0,1.079,z),Vector3(side*.045,1.066,z),Vector3(side*.601,.655,z),SAGE)
  c.rod(a,b,.016,"Binding",VANILLA,-1.,6)
  c.rod(Vector3(side*.258,.653,z-.023),Vector3(side*.317,.653,z-.023),.073,"Leather",BRICK,-1.,8)
 c.rod(Vector3(-.401,.338,z),Vector3(.401,.338,z),.014,"Binding",VANILLA,-1.,6)
 c.rod(Vector3(-.43,.653,z-.023),Vector3(.43,.653,z-.023),.067,"Roll",TEAL,-1.,10)

static func _rucksack(c: Craft,p: Vector3) -> void:
 # Packed beside the existing bedroll, inside the original blocked floor.
 c.box(p+Vector3.UP*.17,Vector3(.30,.34,.20),"Twill",Color("a4472f"))
 c.rod(p+Vector3(-.15,.339,0),p+Vector3(.15,.339,0),.103,"Leather",BRICK,-1.,10)
 c.box(p+Vector3(0,.298,.108),Vector3(.307,.132,.03),"Leather",BRICK)
 c.box(p+Vector3(0,.112,.119),Vector3(.242,.141,.065),"Pocket",Color("cb693e"))
 for side in [-1.,1.]:
  var x: float=side*.091
  c.box(p+Vector3(x,.26,.131),Vector3(.034,.151,.023),"Oak",OAK)
  c.box(p+Vector3(x,.221,.147),Vector3(.049,.035,.018),"Brass",HONEY)
  c.rod(p+Vector3(side*.073,.419,0),p+Vector3(side*.064,.476,0),.014,"Oak",OAK,-1.,6)
 c.rod(p+Vector3(-.071,.473,0),p+Vector3(.071,.473,0),.015,"Oak",OAK,-1.,6)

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

# Straight rollers, rivets and dials have no internal profile changes.
# Keep the circular silhouettes, but omit the default four axial rings.
class FreightCraft extends Craft:
 func add(mesh: Mesh,t: Transform3D,label: String,color: Color):
  if mesh is CylinderMesh:mesh.rings=0
  super.add(mesh,t,label,color)

# Goods awaiting collection, not a second stash of harvestable resources.
# The two loads share a handling edge without sharing the same silhouette.
static func stockyard(yard: Node3D,c: Craft) -> void:
 var pine:=Color("d09859")
 for i in 7:
  var board: Vector3=Vector3((i-3)*.261,.083,0)
  c.box(board,Vector3(.253,.052,1.16),"Apron%d"%(i%2),pine.darkened(.07+.08*(i%2)))
  for z in [-.508,.508]:
   var pin:=board+Vector3(0,.025,z)
   c.rod(pin,pin+Vector3.UP*.003,.012,"Pin",SHADE,-1.,6)
 for i in 2:
  var high:=i==0
  var base:=Vector3(-.295 if high else .295,.109,-.13)
  var rows:=4 if high else 3
  for row in rows:
   c.box(base+Vector3.UP*(.048+row*.095),Vector3(.508,.090,.562),"Elm%d"%(row%2),OAK.lightened(.07*(row%2)))
  var lid:=base+Vector3.UP*(rows*.095+.019)
  c.box(lid,Vector3(.55,.04,.621),"Pine",pine)
  for sign_x in [-1.,1.]:
   var post:=base+Vector3(sign_x*.23,0,0)
   for z in [-.283,.283]:
    var foot:=post+Vector3(0,0,z)
    c.box(foot+Vector3.UP*rows*.0475,Vector3(.078,rows*.095,.059),"Pine",pine)
    c.box(foot+Vector3.UP*.038,Vector3(.086,.049,.065),"Shoe",SHADE)
  if high:
   # Rolled waxed canvas bound to a tall slatted box; inset the cords
   # slightly into the roll and show the cut ends of the core.
   for j in 2:
    var mid:=lid+Vector3(0,.158,.14 if j==0 else -.14)
    var arm:=Vector3.RIGHT*.256
    c.rod(mid-arm,mid+arm,.141,"Roll%d"%j,TEAL if j==0 else SAGE,-1.,16)
    for side in [-1.,1.]:
     var cap: Vector3=mid+arm*side
     c.rod(cap,cap+Vector3.RIGHT*side*.009,.085,"Linen",VANILLA,-1.,10)
     c.rod(cap+Vector3.RIGHT*side*.009,cap+Vector3.RIGHT*side*.014,.052,"Core",OAK,-1.,10)
     var band: Vector3=mid+arm*side*.60
     c.rod(band-Vector3.RIGHT*.017,band+Vector3.RIGHT*.017,.148,"Cord",VANILLA,-1.,16)
   c.box(lid+Vector3(0,-.178,.292),Vector3(.16,.06,.03),"Pull",SHADE)
   c.box(lid+Vector3(0,-.177,.313),Vector3(.096,.035,.026),"Hasp",HONEY)
  else:
   var parcel:=lid+Vector3(.008,.114,.023)
   c.rounded_box(parcel,Vector3(.467,.192,.481),.02,"Paper",Color("d99053"))
   c.box(parcel,Vector3(.038,.203,.492),"Binding",TEAL)
   c.box(parcel,Vector3(.478,.199,.038),"Binding",TEAL)
   c.rod(parcel+Vector3.UP*.102,parcel+Vector3.UP*.114,.051,"Seal",BRICK,-1.,10)
   c.rod(parcel+Vector3.UP*.114,parcel+Vector3.UP*.118,.027,"Hasp",HONEY,-1.,8)
   c.box(parcel+Vector3(.128,.098,.091),Vector3(.109,.008,.073),"Linen",VANILLA)
 _mount(yard,c,"ShippingSlab")

static func warehouse(anchor: Node3D,station: bool) -> void:
 var c:=FreightCraft.new()
 # The lab hatch already occupies the left jamb. Hang a single weighted
 # cloth on the free side; its bands carry the bale colours up to the eaves.
 var banner:=Vector3(1.846,1.525,3.407)
 c.rod(banner+Vector3(-.276,.425,0),banner+Vector3(.276,.425,0),.042,"Oak",OAK)
 c.box(banner,Vector3(.389,.843,.046),"Banner",TEAL)
 for y in [-.345,.345]:
  c.box(banner+Vector3(0,y,.022),Vector3(.391,.049,.017),"Braid",HONEY)
 c.rod(banner+Vector3(0,-.19,.029),banner+Vector3(0,.11,.029),.017,"Emblem",VANILLA,-1.,5)
 for side in [-1.,1.]:
  for y in [-.093,.02]:
   var a:=banner+Vector3(0,y,.029)
   c.rod(a,a+Vector3(.102*side,.116,0),.037,"Emblem",VANILLA,.025,6)
  c.box(banner+Vector3(side*.133,.405,0),Vector3(.055,.098,.094),"Emblem",VANILLA)
 c.rod(banner+Vector3(-.217,-.421,0),banner+Vector3(.217,-.421,0),.032,"Oak",OAK)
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

# The poultry shell already contains five vertical studs. Seat the blades
# on them, above the optional scalloped awning and clear of the upgrade vent.
static func coop_joinery(anchor: Node3D) -> void:
 var c:=Craft.new()
 for i in 4:
  var blade:=BoxMesh.new()
  blade.size=Vector3(2.10-.582*i,.054,.117)
  c.add(blade,Transform3D(Basis(Vector3.RIGHT,.42),Vector3(0,1.718+.088*i,2.704)),"Louvers",TEAL)
 c.box(Vector3(0,1.863,2.774),Vector3(.088,.493,.085),"Batten",VANILLA)
 c.box(Vector3(0,1.664,2.714),Vector3(2.68,.065,.194),"Sill",SAGE)
 for side in [-1.,1.]:
  var strut:=BoxMesh.new()
  strut.size=Vector3(.728,.054,.055)
  c.add(strut,Transform3D(Basis(Vector3.BACK,side*.427),Vector3(side*.364,1.810,2.784)),"Batten",VANILLA)
  _folded_shutter(c,side)
 c.rod(Vector3(0,1.708,2.792),Vector3(0,1.708,2.855),.057,"Brass",HONEY,.042)
 _mount(anchor,c,"CoopShutters")

# Folded outwards against the wall: neither the ramp nor the inner doorway
# loses any of its original width, including with the optional planter boxes.
static func _folded_shutter(c: Craft,side: float) -> void:
 var p:=Vector3(side*1.312,.89,2.64)
 for plank in [-1,0,1]:
  var middle: bool=plank==0
  c.box(p+Vector3(plank*.161,0,0),Vector3(.154,.924,.062),"Heartwood" if middle else "Slats",TEAL.lightened(.078) if middle else TEAL)
 var brace:=BoxMesh.new()
 brace.size=Vector3(.070,.727,.031)
 c.add(brace,Transform3D(Basis(Vector3.BACK,-side*.487),p+Vector3.BACK*.043),"Sill",SAGE)
 for edge in [-1.,1.]:
  var rail:=p+Vector3(0,edge*.33,.053)
  c.box(rail,Vector3(.491,.075,.046),"Sill",SAGE)
  c.box(rail+Vector3(-side*.23,0,.023),Vector3(.14,.053,.034),"Hinge",SHADE)
  c.rod(rail+Vector3(-side*.286,-.056,.025),rail+Vector3(-side*.286,.056,.025),.025,"Hinge",SHADE,-1.,6)
  for peg in [-.186,.183]:
   var start:=rail+Vector3(side*peg,0,.018)
   c.rod(start,start+Vector3.BACK*.032,.021,"Brass",HONEY,.017,6)
