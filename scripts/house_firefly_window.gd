extends RefCounted
## Reversible, non-colliding dress for the occupied east window and front gable.
## The raised side hood leaves the working door, construction veranda and its old paints alone.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Trim:=preload("res://scripts/homestead_trim.gd")
const Layout:=preload("res://scripts/ranch_layout.gd")
const WOOD:=Color("764936")
const COPPER:=Color("bd8055")
const MOSS:=Color("58866d")
const GLAZE:=Color("afd3ae")
const LINEN:=Color("ffdfac")
const TEA:=Color("f0a965")

static func fit(parent: Node3D,at: Vector3) -> void:
 var root:=Node3D.new()
 root.name="FireflyWindowSkin"
 parent.add_child(root)
 root.position=at
 root.scale=Vector3.ONE*Layout.HOUSE_SCALE
 var c:=Craft.new()
 # Cantilevered, segmented shell. Two lateral braces actually meet the eave.
 for z in [-.82,.64]:
  var a:=Vector3(1.632,1.97,z)
  var b:=Vector3(2.214,2.26,z)
  c.rod(a,b,.042,"Cedar",WOOD,-1.,6)
  c.rod(Vector3(1.632,2.27,z),b,.041,"Cedar",WOOD,-1.,6)
 for i in 6:
  var z: float=-.99+.335*i
  var a:=Vector3(1.62,2.48,z)
  var b:=Vector3(1.98,2.435,z)
  var d:=Vector3(2.265,2.28,z)
  var w:=Vector3.BACK*.335
  var tint:=MOSS if i%2==0 else GLAZE
  Trim._quad(c,a,a+w,b+w,b,tint)
  Trim._quad(c,b,b+w,d+w,d,tint)
  c.rod(a,b,.016,"Copper",COPPER,-1.,6)
  c.rod(b,d,.016,"Copper",COPPER,-1.,6)
  c.egg(d+w*.50+Vector3.DOWN*.044,Vector3(.055,.151,.335),"Enamel",tint,Basis.IDENTITY,8)
 c.rod(Vector3(2.246,2.257,-1.00),Vector3(2.246,2.257,1.02),.027,"Copper",COPPER,-1.,8)
 # A divided, planted window box sits directly on the sill brackets, not at ground level.
 c.box(Vector3(1.791,1.086,-.04),Vector3(.39,.205,1.48),"Cedar",WOOD)
 c.box(Vector3(1.969,1.134,-.04),Vector3(.062,.090,1.54),"Copper",COPPER)
 for i in 7:
  var z: float=-.636+i*.203
  var p:=Vector3(1.850,1.176,z)
  var turn: float=.7 if i%2 else -.65
  c.leaf(p,p+Vector3(.13,.22,.018),p+Vector3(.17,.19,.047),.068,"Foliage",MOSS,turn)
  c.leaf(p,p+Vector3(.01,.218,-.07),p+Vector3(-.072,.238,-.082),.057,"SoftLeaf",GLAZE,-turn)
  if i in [1,3,6]:
   var tip:=p+Vector3(.063,.272,.015)
   c.rod(p,tip,.012,"Foliage",MOSS,-1.,5)
   c.egg(tip+Vector3.UP*.029,Vector3(.10,.10,.092),"Blossom",LINEN,Basis.IDENTITY,8)
 _lamp(c,Vector3(2.154,2.26,-.79),.77)
 _lamp(c,Vector3(2.154,2.26,.83),1.)
 # Front gable: a shell-shaped, open wooden fan, brass rivet and thin outer frame.
 # Recesses remain open to the sky behind the ribs instead of painting a flat badge.
 var p:=Vector3(0,3.04,1.889)
 var last:=p
 for i in 9:
  var angle:=deg_to_rad(22.+17.*i)
  var tip:=p+Vector3(cos(angle)*.64,sin(angle)*.54,.035)
  c.rod(p,tip,.028,"Cedar",WOOD,.019,7)
  if i>0:c.rod(last,tip,.033,"Copper",COPPER,-1.,7)
  if i in [2,4,6]:c.egg(tip+Vector3.UP*.042,Vector3(.096,.123,.081),"Enamel",GLAZE,Basis.IDENTITY,8)
  last=tip
 c.egg(p+Vector3.BACK*.035,Vector3(.215,.183,.13),"Brass",TEA,Basis.IDENTITY,10)
 Trim._mount(root,c,"EastCanopyLanternsAndFan")

static func _lamp(c: Craft,hook: Vector3,s: float) -> void:
 var p:=hook-Vector3.UP*.276*s
 c.rod(hook,p+Vector3.UP*.155*s,.012,"Copper",COPPER,-1.,6)
 c.egg(p,Vector3(.252,.34,.238)*s,"Paper",LINEN,Basis.IDENTITY,10)
 for y in [-.13,0.,.13]:
  var r: float=(.086 if y!=0. else .128)*s
  c.rod(p+Vector3.UP*(y*s-.008),p+Vector3.UP*(y*s+.008),r,"Rib",TEA,-1.,10)
 c.rod(p-Vector3.UP*.17*s,p-Vector3.UP*.235*s,.014*s,"Copper",COPPER,-1.,6)
