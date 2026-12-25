extends RefCounted

const Layout=preload("res://scripts/ranch_layout.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const Trim=preload("res://scripts/homestead_trim.gd")
const Kitchen=preload("res://scripts/garden_kitchen.gd")
const Rules=preload("res://scripts/homestead_buildings.gd")
const Roof=preload("res://shaders/roof_cutaway.gdshader")
const OAK:=Color("85512f")
const CREAM:=Color("ffe5af")
const BRASS:=Color("db9635")
const LEAF:=Color("517948")
const TEA:=Color("94af51")

var c:=Craft.new()
var glass:=Craft.new()
var cloth: Color
var petal: Color

func apply(world: Node3D,parent: Node3D,id: String,finish: Dictionary) -> void:
 var style: Dictionary=Farm.yard.PALETTES[finish.color]
 cloth=style.cloth
 petal=style.flower
 var tier: int=finish.tier
 var targets: Array=[]
 match id:
  "house":targets.append(world.get_node("Farmhouse"))
  "warehouse":targets.append(world.get_node("FarmWarehouse"))
  "mill":targets.append(world.get_node("Windmill"))
  "coop":targets.append(world.shelter_nodes.poultry)
  "barns":
   for zone in Rules.BARN_ZONES:targets.append(world.shelter_nodes[zone])
 for target in targets:
  _roof_color(target,tier>0)
 if tier==0:return
 var fancy:=tier==2
 match id:
  "house":
   var anchor:=_anchor(world,parent,Layout.HOUSE+Vector2(0,2.51))
   _awning(3.13,2.56,.98,1.81)
   for side in [-1.,1.]:
    _planter(Vector3(side*1.32,1.14,.84),.68)
    _planter(Vector3(side*1.80,1.03,-2.52),.76,PI*.5)
   if fancy:
    _garland(Vector3(0,2.45,1.01),2.81)
    _star(Vector3(0,3.33,-.55),.32)
   _mount(anchor,world)
  "fields":
   var anchor:=_anchor(world,parent,Vector2(Layout.FARM_RECT.position.x+.05,Layout.FARM_GATE_Z))
   anchor.rotation.y=-PI*.5
   _pergola(fancy)
   _mount(anchor,world)
   if fancy:
    var r:=Layout.FARM_RECT
    for p:Vector2 in [r.position,Vector2(r.position.x,r.end.y),r.end,Vector2(r.end.x,r.position.y)]:
     var post:=_anchor(world,parent,p)
     post.position.y+=Layout.FARM_FENCE_HEIGHT
     _beacon(.67)
     _mount(post,world)
  "kitchen","warehouse":
   var kitchen:=id=="kitchen"
   var at: Vector2=Kitchen.POSITION if kitchen else Layout.WAREHOUSE+Vector2(0,3.98)
   var anchor:=_anchor(world,parent,at)
   if kitchen:anchor.rotation.y=Kitchen.YAW
   var grade:=clampi(Farm.construction.level("kitchen"),1,3)
   var front:float=[.92,1.03,1.22][grade-1]+.50 if kitchen else .73
   var y:float=[2.025,2.03,2.12][grade-1]-.22 if kitchen else 2.23
   if kitchen:_awning(3.27,y,front,.56)
   else:_dispatch_roof(front,y)
   for side in [-1.,1.]:
    _planter(Vector3(side*(2.21 if kitchen else 1.40),1.38 if kitchen else .94,-.34 if kitchen else front-.12),.40 if kitchen else .52)
    if kitchen:c.rod(Vector3(side*2.21,1.3,-.58),Vector3(side*2.21,2.08,-.05),.033,"Oak",OAK)
   if fancy:
    _garland(Vector3(0,y-.05,front+.06),3.16)
    if not kitchen:
     for i in [-1.,1.]:_flag(Vector3(i*1.43,2.35,.08))
   _mount(anchor,world)
  "coop","barns":
   for zone in (Rules.BARN_ZONES if id=="barns" else ["poultry"]):
    var wing: Node3D=parent.get_node(NodePath(zone)) if id=="barns" else parent
    var spec: Dictionary=Layout.SHELTERS[zone]
    var anchor:=_anchor(world,wing,Vector2(spec.position)+Vector2(0,spec.depth))
    var span: float=spec.width-.20
    var y: float=spec.clearance+.40
    for side in [-1.,1.]:
     var foot:=Vector3(side*(span*.5-.04),0,.06)
     c.rod(foot-Vector3.UP*.05,foot+Vector3.UP*(y+.07),.055,"Oak",OAK)
     # A single planter marks the service side on the small animal sheds.
     if zone in ["poultry","cattle"] or side==(-1. if zone=="rabbits" else 1.):
      _planter(foot+Vector3(0,.67,.12),.50)
    if zone=="poultry":_scallops(span,y)
    else:_timber_gable(span,y,zone)
    if fancy:_garland(Vector3(0,y-.025,.37),span,zone=="poultry")
    _mount(anchor,world)
  "mill":
   var at:=Layout.MILL+Vector2(1.13,-.25)
   var anchor:=_anchor(world,parent,at)
   _planter(Vector3(0,.67,.77),1.38)
   _scallops(1.65,1.24,.79)
   if fancy:
    _beacon(2.57)
    _flag(Vector3(0,2.95,0))
   _mount(anchor,world)

func _roof_color(building: Node3D,painted: bool) -> void:
 for part in building.find_children("*","MeshInstance3D",true,false):
  for i in part.mesh.get_surface_count():
   var mat: Material=part.get_active_material(i)
   if mat is ShaderMaterial and mat.shader==Roof:
    var tint:=cloth.srgb_to_linear()
    part.set_instance_shader_parameter("yard_paint",Vector4(tint.r,tint.g,tint.b,.72 if painted else 0.))
    break

func _anchor(world: Node3D,parent: Node3D,p: Vector2) -> Node3D:
 var root:=Node3D.new()
 root.name="GardenTrim"
 parent.add_child(root,true)
 root.position=world.ground_position(p)
 return root

func _mount(root: Node3D,world: Node3D) -> void:
 Trim._mount(root,c,"HandPaintedTrim")
 if not glass.groups.is_empty():
  var lamp: Material=world._detail_materials.get("MAT_Lantern_glass")
  glass.mount(root,{"FestivalGlass":lamp} if lamp else {})
 c=Craft.new()
 glass=Craft.new()

func _awning(width: float,y: float,front: float,depth: float) -> void:
 var pitch:=.18
 var strips:=11
 var step:=width/strips
 for i in strips:
  var p:=Vector3((i-5)*step,y+.13+depth*.09,front-depth*.5)
  var shade:=CREAM if i%2==1 else cloth
  var label:="Canvas" if i%2==0 else "Linen"
  var panel:=BoxMesh.new()
  panel.size=Vector3(step+.001,.045,depth*1.018)
  c.add(panel,Transform3D(Basis(Vector3.RIGHT,pitch),p),label,shade)
  c.box(Vector3(p.x,y+.055,front),Vector3(step,.16,.046),label,shade)
  c.egg(Vector3(p.x,y-.022,front),Vector3(step,.13,.049),label,shade,Basis.IDENTITY,8)
 c.box(Vector3(0,y+.11,front-.05),Vector3(width+.07,.057,.06),"Brass",BRASS)

func _dispatch_roof(front: float,y: float) -> void:
 # Standing seams with brass end caps over the loading bay.
 var axis:=Basis(Vector3.RIGHT,.18)
 for i in 13:
  var x: float=(i-6)*.255
  var panel:=BoxMesh.new()
  panel.size=Vector3(.252,.046,1.37)
  c.add(panel,Transform3D(axis,Vector3(x,y+.26,front-.632)),"Canvas",cloth)
  var lip:=Vector3(x-.123,y+.155,front+.04)
  c.rod(lip,lip+Vector3(0,.24,-1.34),.015,"Seam",cloth.lightened(.24),.015,5)
  c.rod(lip+Vector3.DOWN*.02,lip+Vector3.BACK*.036,.025,"Brass",BRASS)
 c.box(Vector3(0,y+.08,front+.046),Vector3(3.38,.105,.11),"Oak",OAK)
 for s in [-1.,1.]:
  var peg:=Vector3(s*1.29,y-.025,front+.085)
  c.box(peg-Vector3.UP*.186,Vector3(.275,.46,.04),"Canvas",cloth)
  c.box(peg-Vector3.UP*.303,Vector3(.28,.036,.051),"Linen",CREAM)
  c.rod(peg-Vector3.RIGHT*.18,peg+Vector3.RIGHT*.18,.029,"Brass",BRASS)

func _scallops(span: float,y: float,front: float=.33) -> void:
 var width:=span/11.
 for layer in 2:
  for i in 11:
   var p:=Vector3((i-5)*width,y+.074+layer*.098,front-.29*layer)
   var shingle:=BoxMesh.new()
   shingle.size=Vector3(width-.005,.053,.398)
   var alt: bool=(i+layer)%3==0
   var label:="Enamel" if alt else "Canvas"
   var tint:=cloth.lightened(.13) if alt else cloth
   c.add(shingle,Transform3D(Basis(Vector3.RIGHT,.249),p+Vector3(0,.048,-.18)),label,tint)
   c.egg(p,Vector3(width,.061,.22),label,tint,Basis.IDENTITY,8)
 c.box(Vector3(0,y+.028,front-.06),Vector3(span,.074,.125),"Linen",CREAM)

func _timber_gable(span: float,y: float,zone: String) -> void:
 # Keep the purchased palette and follow the real opening instead
 # of placing the same horizontal fascia in front of every animal shed.
 var half:=span*.5-.04
 match zone:
  "pigs":
   var previous:=Vector3(-half,y,.226)
   for i in range(1,17):
    var u:=i/8.-1.
    var point:=Vector3(u*half,y+.371*(1.-u*u),.226)
    c.rod(previous,point,.074,"Canvas",cloth,-1.,6)
    previous=point
  "rabbits":
   # Short rain hood opposite the rolled reed shade.
   c.box(Vector3(0,y,.174),Vector3(span,.087,.137),"Oak",OAK)
   for i in 8:
    var board:=BoxMesh.new()
    board.size=Vector3(.301,.044,.496)
    var at:=Vector3(.299+.309*i,y+.036,.289)
    c.add(board,Transform3D(Basis(Vector3.RIGHT,.22),at),"Canvas" if i%3 else "Linen",cloth if i%3 else CREAM)
  "sheep":
   # A folded cloth under the thatch.
   c.box(Vector3(0,y,.181),Vector3(span,.071,.117),"Oak",OAK)
   for i in 9:
    var x: float=(i-4)*span/9.
    c.egg(Vector3(x,y-.076,.205),Vector3(span/9.+.017,.24,.059),"Canvas" if i%4 else "Linen",cloth if i%4 else CREAM,Basis.IDENTITY,8)
  "meadow":
   for s in [-1.,1.]:
    c.rod(Vector3(s*half,y,.19),Vector3(0,y+.486,.19),.075,"Canvas",cloth,-1.,4)
  "cattle":
   c.box(Vector3(0,y,.19),Vector3(span+.21,.14,.205),"Oak",OAK)
   c.box(Vector3(0,y+.035,.304),Vector3(span+.17,.049,.027),"Linen",CREAM)
 for s in [-1.,1.]:
  var edge:=Vector3(s*half,y,.10)
  if zone in ["cattle","meadow"]:
   c.rod(edge-Vector3.UP*.43,edge-Vector3.RIGHT*s*.48,.049,"Oak",OAK,-1.,4)
  c.box(edge+Vector3(0,-.03,.166),Vector3(.21,.28,.173),"Canvas",cloth)
  c.rod(edge+Vector3.BACK*.24,edge+Vector3.BACK*.29,.044,"Brass",BRASS)
 # Only the large barn carries the original enamel crest. The other shelters
 # read from their own construction, not a row of interchangeable emblems.
 if zone!="cattle":return
 var p:=Vector3(0,y+.18,.33)
 c.box(p-Vector3(0,.074,.078),Vector3(.102,.217,.178),"Oak",OAK)
 c.rod(p,p+Vector3.BACK*.068,.288,"Brass",BRASS,.266,10)
 c.rod(p+Vector3.BACK*.065,p+Vector3.BACK*.09,.242,"Canvas",cloth,.238,10)
 p.z+=.10
 c.egg(p,Vector3(.234,.247,.062),"Linen",CREAM,Basis.IDENTITY,8)
 for s in [-1.,1.]:
  var ear:=p+Vector3(s*.108,.073,0)
  c.rod(ear,ear+Vector3(s*.093,.094,0),.060,"Linen",CREAM,.006)
  c.egg(p+Vector3(s*.055,.03,.035),Vector3.ONE*.028,"Oak",OAK,Basis.IDENTITY,6)
 c.egg(p+Vector3(0,-.045,.04),Vector3(.133,.079,.056),"Petals",petal,Basis.IDENTITY,8)

func _planter(p: Vector3,width: float,angle: float=0.) -> void:
 var rot:=Basis(Vector3.UP,angle)
 var size:=Vector3(width,.177,.226)
 for i in 2:
  var mesh:=BoxMesh.new()
  mesh.size=size if i==0 else Vector3(width+.04,.052,.256)
  c.add(mesh,Transform3D(rot,p+Vector3.UP*i*.082),"Oak" if i==0 else "Canvas",OAK if i==0 else cloth)
 var count:=maxi(3,roundi(width/.15))
 for i in count:
  var t:=float(i)/(count-1)
  _sprig(p+rot*Vector3((t-.5)*(width-.12),.12,.024*sin(i*4.)),i)

func _sprig(p: Vector3,i: int) -> void:
 var tilt:=Basis(Vector3.FORWARD,sin(i*2.2)*.65)
 c.egg(p,Vector3(.24,.17,.21),"Leaves",LEAF,tilt,6)
 c.egg(p+Vector3(.045,.04,.045),Vector3(.17,.14,.16),"Tips",TEA,tilt,6)
 var bud:=p+Vector3(-.012,.11+.032*cos(i*3.),.083)
 for j in 5:
  var dir:=Vector3.UP.rotated(Vector3.FORWARD,j*TAU*.2+i)
  c.egg(bud+dir*.044,Vector3(.066,.069,.057),"Petals" if i%2==0 else "Linen",petal if i%2==0 else CREAM,Basis.IDENTITY,6)
 c.egg(bud+Vector3.BACK*.025,Vector3.ONE*.060,"Brass",BRASS,Basis.IDENTITY,6)

func _garland(p: Vector3,span: float,eggs: bool=false) -> void:
 var previous:=p-Vector3.RIGHT*span*.5
 for i in range(1,13):
  var t:=i/12.
  var point:=p+Vector3((t-.5)*span,-.21*sin(PI*t),0)
  c.rod(previous,point,.011,"Oak",OAK,-1.,5)
  previous=point
  if i%2==0:continue
  c.rod(point,point-Vector3.UP*.084,.014,"Brass",BRASS,.038,6)
  glass.egg(point-Vector3.UP*.139,Vector3(.125,.17 if eggs else .125,.125),"FestivalGlass",Color("ffe3a1"),Basis.IDENTITY,8)
  if eggs:c.rod(point-Vector3.UP*.223,point-Vector3.UP*.281,.03,"Brass",BRASS,.012,6)

func _pergola(fancy: bool) -> void:
 for side in [-1.,1.]:
  for z in [-.32,.25]:
   var p:=Vector3(side*.965,0,z)
   c.box(p+Vector3.UP*.9,Vector3(.108,1.97,.108),"Oak",OAK)
   c.box(p+Vector3.UP*.13,Vector3(.175,.35,.17),"Canvas",cloth)
   c.rod(p+Vector3.UP*1.59,p+Vector3(-side*.28,1.85,0),.05,"Oak",OAK,-1.,4)
  for j in 6:_sprig(Vector3(side*(.99+.065*sin(j*2.)),.44+j*.25,.303),j)
 for z in [-.33,.25]:
  c.box(Vector3(0,1.88,z),Vector3(2.38,.136,.142),"Canvas",cloth)
 for i in 9:
  c.box(Vector3((i-4)*.254,1.98,-.03),Vector3(.095,.084,.97),"Linen",CREAM)
  _sprig(Vector3((i-4)*.254,2.01,.34),i)
 if fancy:
  _garland(Vector3(0,1.88,.35),1.96)
  _star(Vector3(0,2.18,.42),.26)

func _star(p: Vector3,r: float) -> void:
 for i in 8:
  var axis:=Vector3.UP.rotated(Vector3.FORWARD,i*PI*.25)
  c.rod(p+axis*r*.30,p+axis*r*(1. if i%2==0 else .78),r*.14,"Brass",BRASS,.012,5)
 glass.egg(p,Vector3.ONE*r*.82,"FestivalGlass",CREAM,Basis.IDENTITY,10)

func _beacon(y: float) -> void:
 c.rod(Vector3.DOWN*.04,Vector3.UP*y,.061,"Oak",OAK,.049)
 c.rod(Vector3.UP*(y-.08),Vector3.UP*y,.117,"Brass",BRASS,.161)
 glass.rod(Vector3.UP*y,Vector3.UP*(y+.24),.124,"FestivalGlass",CREAM,.124,6)
 c.rod(Vector3.UP*(y+.24),Vector3.UP*(y+.39),.194,"Canvas",cloth,.03,6)
 c.egg(Vector3.UP*(y+.4),Vector3.ONE*.077,"Brass",BRASS)

func _flag(p: Vector3) -> void:
 c.rod(p,p+Vector3.UP*.84,.026,"Brass",BRASS)
 c.egg(p+Vector3.UP*.849,Vector3.ONE*.093,"Brass",BRASS)
 for i in 6:
  c.box(p+Vector3(.045+i*.078,.58+.038*sin(i*.9),.02*sin(i*1.2)),Vector3(.085,.29-i*.02,.042),"Canvas",cloth)
