extends RefCounted
## Original fitted joinery over the appraisal side. All openings are real gaps in the
## mesh; there is no extra lamp, collision, glass shader, lettering or interaction.
const X0 := .195
const X1 := 1.368
const MID := (X0 + X1) * .5
const FRONT := .76
const BACK := -.28
const OAK := Color("7e543f")
const PINE := Color("b7885b")
const LIME := Color("e7d9ba")
const TILE := Color("46736e")
const TEAL := Color("62958b")
const BRASS := Color("dca766")
const INK := Color("324951")

static func pitched(c, center: Vector3, size_: Vector3, pitch: float) -> void:
 var m := BoxMesh.new()
 m.size = size_
 c.add(m, Transform3D(Basis(Vector3.RIGHT, pitch), center), "CedarFrame", OAK)

# Preserve the rear roof and the front flanks; do not build a sealed original
# roof behind the dormer. The small lower flashing is outside the open throat.
static func front_deck(c, z: float, pitch: float) -> void:
 for span in [Vector2(-2.155,X0), Vector2(X1,2.155)]:
  pitched(c,Vector3((span.x+span.y)*.5,2.19,z),Vector3(span.y-span.x,.125,1.16),pitch)

# Back eave is rebated only over the reading window. The old full projection
# intercepted every ray off the pad even though the rectangle looked open.
static func rear_deck(c,z:float,pitch:float)->void:
 front_deck(c,z,pitch)
 var zz := -.546
 pitched(c,Vector3(MID,2.19+tan(-pitch)*(zz-z),zz),Vector3(X1-X0,.125,.702),pitch)
 box(c,MID,2.135,-.868,X1-X0,.048,.060,"Brass",BRASS)

static func box(c,x:float,y:float,z:float,w:float,h:float,d:float,label:String,colour:Color)->void:
 c.box(Vector3(x,y,z),Vector3(w,h,d),label,colour)

static func rear_wall(c) -> void:
 # Surround an actual exterior opening, rather than painting dark panes on plaster.
 var wx0 := .56; var wx1 := 1.73; var wy0 := 1.27; var wy1 := 1.85
 for s in [Rect2(-1.92,.515,wx0+1.92,1.43),Rect2(wx1,.515,1.92-wx1,1.43),
    Rect2(wx0,.515,wx1-wx0,wy0-.515),Rect2(wx0,wy1,wx1-wx0,1.945-wy1)]:
  var ctr:Vector2=s.get_center()
  box(c,ctr.x,ctr.y,-.77,s.size.x,s.size.y,.12,"WarmLimestone",LIME)
 for x in [wx0,wx1]:box(c,x,1.56,-.77,.067,.67,.154,"HoneyOak",PINE)
 for y in [wy0,wy1]:box(c,1.145,y,-.77,1.24,.064,.156,"HoneyOak",PINE)
 box(c,1.11,1.56,-.77,.029,.55,.041,"CedarFrame",OAK)
 box(c,1.145,1.67,-.77,1.13,.024,.043,"CedarFrame",OAK)
 box(c,1.145,1.246,-.72,1.31,.062,.27,"HoneyOak",PINE)
 # Handles and tool heads hang behind the wheel, not in the player's work area.
 box(c,-1.25,1.64,-.674,.76,.083,.072,"CedarFrame",OAK)
 for k in 3:
  var x := -1.49+.225*k; var tip:=Vector3(x+.036*(k-1),1.35+.037*k,-.643)
  c.rod(tip,Vector3(x,1.68,-.643),.019,"HoneyOak",PINE,-1.,6)
  if k==0:
   c.rod(tip+Vector3(-.075,.01,0),tip+Vector3(.072,0,0),.033,"Iron",INK,-1.,6)
  elif k==1:
   c.rod(tip-Vector3.UP*.078,tip+Vector3.UP*.02,.010,"Iron",INK,.029,6)
  else:
   box(c,tip.x,tip.y,tip.z,.078,.102,.018,"Iron",INK)

static func dormer(c) -> void:
 # Perpendicular ridge, raised off the working roof. From the approach this
 # separates the tall daylight bay on the right from the low cutting bay.
 var edge := .711; var peak := 3.18
 var roof_angle := atan(.48/edge)
 var low_z := BACK-.18; var high_z := FRONT+.07; var depth:=high_z-low_z; var z_mid:=(low_z+high_z)*.5
 for sign_ in [-1.,1.]:
  var side:float=sign_
  var pitch:=side*roof_angle
  var basis:=Basis(Vector3.BACK,-pitch)
  var panel:=BoxMesh.new();panel.size=Vector3(edge/cos(roof_angle),.072,depth)
  c.add(panel,Transform3D(basis,Vector3(MID+side*edge*.5,peak-.24,z_mid)),"HoneyOak",PINE)
  for row in 3:
   var dist:=edge*(row+.5)/3.
   for col in 4:
    var m:=BoxMesh.new();m.size=Vector3(edge/(3.*cos(roof_angle))+.012,.040,depth*.25+.001)
    c.add(m,Transform3D(basis,Vector3(MID+side*dist,peak-dist*.48/edge+.045,low_z+depth*(col+.5)*.25)),
     "DormerWeatherTile"+str((row+col)%2),TILE if (row+col)%2==0 else TEAL)
  var end_x:float=X0 if side<0 else X1
  # Varying-height cheeks follow the existing pitch. The inside remains hollow.
  for j in 7:
   var z:float=lerpf(BACK,FRONT,(j+.5)/7.)
   var bottom:=2.48-maxf(0.,z+.25)*.425
   var top:=2.74
   box(c,end_x,(bottom+top)*.5,z,.063,top-bottom,(FRONT-BACK)/7.,
    "HoneyOak" if j%3 else "CedarFrame",PINE if j%3 else OAK)
  c.rod(Vector3(MID+side*edge,peak-.48,high_z),Vector3(MID,peak,high_z),.050,"HoneyOak",PINE,-1.,6)
  c.rod(Vector3(MID+side*edge,peak-.48,low_z),Vector3(MID+side*edge,peak-.48,high_z),.035,"Brass",BRASS,-1.,6)
 c.rod(Vector3(MID,peak+.063,low_z),Vector3(MID,peak+.063,high_z),.045,"Brass",BRASS,-1.,8)
 # Front glazing is an open timber sash: a square lower light and diamond fan
 # in the pediment, surrounded by a low sill, never a solid back plate.
 for x in [X0,X1]:box(c,x,2.398,FRONT,.080,.675,.10,"CedarFrame",OAK)
 for y in [2.081,2.695]:box(c,MID,y,FRONT,X1-X0+.092,.065,.065,"HoneyOak",PINE)
 box(c,MID,2.392,FRONT,.035,.588,.049,"CedarFrame",OAK)
 box(c,MID,2.400,FRONT,X1-X0,.026,.025,"CedarFrame",OAK)
 for side_ in [-1.,1.]:
  var side:float=side_
  c.rod(Vector3(MID,2.735,FRONT),Vector3(MID+side*.165,2.88,FRONT),.023,"Brass",BRASS,-1.,6)
  c.rod(Vector3(MID+side*.165,2.88,FRONT),Vector3(MID,3.046,FRONT),.023,"Brass",BRASS,-1.,6)
 # The lower glazed room is open to the bench. Cap only the narrow edge to
 # cast/receive a shadow at the junction instead of leaving a floating wall.
 box(c,MID,2.054,FRONT+.025,X1-X0+.08,.048,.095,"HoneyOak",PINE)
