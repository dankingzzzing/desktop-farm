extends RefCounted
## A quiet, daylight workshop. All dimensions in local metres; no colliders,
## lights, reward logic or inventory are introduced by fitted architectural work.
const CREAM := Color("dcceb3")
const WASH := Color("b9a987")
const CLAY := Color("aa765b")
const OAK := Color("ab835e")
const WALNUT := Color("705342")
const MOSS := Color("556b61")
const BRASS := Color("b99b68")
const PANE := Color(.76,.84,.82,.11)
const BACK := -3.54

static func box(c,p:Vector3,s:Vector3,key:String,col:Color)->void:
 c.box(p,s,key,col)

static func bar(c,a:Vector3,b:Vector3,w:float,d:float,key:String,col:Color)->void:
 var v:=b-a
 if v.length()<.0001:return
 var m:=BoxMesh.new();m.size=Vector3(w,v.length(),d)
 c.add(m,Transform3D(Basis(Quaternion(Vector3.UP,v.normalized())),(a+b)*.5),key,col)

static func face(c,p:Array[Vector3],key:String,col:Color,front:bool)->void:
 # Twin skins have opposite outward normals. There is no reason to draw either
 # skin twice: the reverse faces are entirely inside this sealed thickness.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for k in range(1,p.size()-1):
  var a:=p[0];var b:=p[k];var d:=p[k+1]
  var n:Vector3=(d-a).cross(b-a)
  if n.length_squared()<1e-9:continue
  n=n.normalized()
  if (n.z>0.)!=front:
   var tmp:=b;b=d;d=tmp;n=-n
  for v:Vector3 in [a,b,d]:
   st.set_normal(n);st.add_vertex(v)
 c.add(st.commit(),Transform3D.IDENTITY,key,col)

static func rear_window(c,x:float,half:float,tier:int)->void:
 # Genuine aperture cut through a 14cm wall, with a deeper two-sided reveal.
 var sill:=1.38
 var top:=2.26 if tier>=3 else 2.10
 var z:=BACK+.031
 for dx:float in [-half,half]:
  box(c,Vector3(x+dx,(top+sill)*.5,z),Vector3(.085,top-sill+.12,.188),"HoneyOak",OAK)
 for y:float in [sill,top]:
  box(c,Vector3(x,y,z),Vector3(2.*half+.10,.077,.212 if y==sill else .188),"HoneyOak",OAK)
 box(c,Vector3(x,(top+sill)*.5,z),Vector3(.041,top-sill,.055),"Timber",WALNUT)
 box(c,Vector3(x,top-.243,z),Vector3(half*2.,.036,.052),"Timber",WALNUT)
 if tier>=2:box(c,Vector3(x,(top+sill)*.5,BACK-.050),Vector3(2.*half,top-sill,.009),"Glass",PANE)
 if tier>=3:
  for side:float in [-1.,1.]:
   bar(c,Vector3(x+side*half,top-.243,z),Vector3(x+side*(half-.21),top,z),.027,.045,"Timber",WALNUT)

static func rear_wall(c,tier:int)->void:
 var h:=2.45
 var sill:=1.38
 var top:=2.26 if tier>=3 else 2.10
 var z:=BACK
 # Broad plaster piers replace the continuous greenhouse strip; storage/apprisal
 # retain their own framed luminous opening. No material behind either aperture.
 for span:Vector2 in [Vector2(-3.29,-2.46),Vector2(-.87,.85),Vector2(2.50,3.29)]:
  box(c,Vector3((span.x+span.y)*.5,(h+.37)*.5,z),Vector3(span.y-span.x,h-.37,.14),"Plaster",CREAM)
 for span:Vector2 in [Vector2(-2.46,-.87),Vector2(.85,2.50)]:
  var x:float=(span.x+span.y)*.5;var w:=span.y-span.x
  box(c,Vector3(x,(.37+sill)*.5,z),Vector3(w,sill-.37,.14),"Plaster",CREAM)
  box(c,Vector3(x,(h+top)*.5,z),Vector3(w,h-top,.14),"Plaster",CREAM)
  rear_window(c,x,w*.5,tier)
 box(c,Vector3(0,.184,z),Vector3(6.58,.368,.17),"Limestone",Color("9b9888"))
 box(c,Vector3(0,.96,z+.067),Vector3(6.42,.041,.037),"Timber",WALNUT)
 for x:float in [-3.16,-.69,.69,3.16]:
  box(c,Vector3(x,1.415,z+.012),Vector3(.115,2.074,.199),"Timber",WALNUT)
 # Natural bracing beside the plaster pier, not a painted plank.
 for s:float in [-1.,1.]:
  bar(c,Vector3(s*.681,1.60,z+.082),Vector3(s*.165,2.397,z+.082),.092,.068,"HoneyOak",OAK)

static func gable_and_soffit(c,xs:Array[float],ys:Array[float],tier:int)->void:
 var z:=1.71
 var sill:=2.53
 var fan_top:=3.14 if tier==2 else 3.37
 var half:=.66
 for j in range(xs.size()-1):
  var x0:=xs[j];var x1:=xs[j+1];var y0:=ys[j];var y1:=ys[j+1]
  if absf(x1-x0)<.001:continue
  var slope:=Vector2(x1-x0,y1-y0)
  var n:=Vector3(-slope.y,slope.x,0).normalized()
  # A lined underside follows the real roof slopes, not an extra flat ceiling.
  var m:=BoxMesh.new();m.size=Vector3(slope.length(),.027,5.79)
  var rot:=Basis(Vector3.BACK,atan2(slope.y,slope.x))
  var mid:=Vector3((x0+x1)*.5,(y0+y1)*.5,-.95)
  c.add(m,Transform3D(rot,mid-n*.065),"LinedSoffit",WASH)
  for rz:float in [-3.60,-1.83,-.06,1.73]:
   bar(c,Vector3(x0,y0,rz)-n*.099,Vector3(x1,y1,rz)-n*.099,.093,.092,"Timber",WALNUT)
  # Close the loft against weather. The two real rear windows below 2.26m,
  # the clear side bays and the stage-IV clerestory still admit daylight.
  var eave:=2.435
  var xa:=maxf(x0,-3.29);var xb:=minf(x1,3.29)
  if xb>xa:
   var ya:=lerpf(y0,y1,inverse_lerp(x0,x1,xa))-.093
   var yb:=lerpf(y0,y1,inverse_lerp(x0,x1,xb))-.093
   for plane:float in [BACK-.073,BACK+.073]:
    if minf(ya,yb)>eave:
     face(c,[Vector3(xa,eave,plane),Vector3(xb,eave,plane),Vector3(xb,yb,plane),Vector3(xa,ya,plane)],"Plaster",CREAM,plane>BACK)
  if slope.length()>1.0:
   bar(c,mid+Vector3.FORWARD*2.65-n*.102,mid+Vector3.BACK*2.65-n*.102,.080,.067,"HoneyOak",OAK)
  var stops:Array[float]=[x0,x1]
  for cut:float in [-half,half]:
   if cut>x0 and cut<x1:stops.append(cut)
  stops.sort()
  for k in range(stops.size()-1):
   var a:=stops[k];var b:=stops[k+1]
   var aa:=lerpf(y0,y1,inverse_lerp(x0,x1,a))-.11
   var bb:=lerpf(y0,y1,inverse_lerp(x0,x1,b))-.11
   var low:=fan_top if tier>=2 and absf((a+b)*.5)<half else 2.493
   if minf(aa,bb)<=low+.002:continue
   for plane:float in [z-.043,z+.043]:
    face(c,[Vector3(a,low,plane),Vector3(b,low,plane),Vector3(b,bb,plane),Vector3(a,aa,plane)],"Plaster",CREAM,plane>z)
 box(c,Vector3(0.,2.445,BACK+.061),Vector3(6.50,.095,.128),"HoneyOak",OAK)
 if tier>=2:
  var fz:=z+.045;var mid_y:=(sill+fan_top)*.5
  box(c,Vector3(0,mid_y,z),Vector3(half*2.,fan_top-sill,.013),"Glass",PANE)
  for side:float in [-1.,1.]:
   box(c,Vector3(side*half,mid_y,z),Vector3(.075,fan_top-sill+.06,.166),"HoneyOak",OAK)
   # A shallow cusped upper sash. All four segments are real leading, never a decal.
   bar(c,Vector3(0,sill+.037,fz),Vector3(side*half*.68,mid_y+.055,fz),.042,.063,"Timber",WALNUT)
   bar(c,Vector3(side*half*.68,mid_y+.055,fz),Vector3(0,fan_top-.035,fz),.042,.063,"Timber",WALNUT)
  for y:float in [sill,fan_top]:box(c,Vector3(0,y,z),Vector3(1.41,.081,.178),"HoneyOak",OAK)
 for side:float in [-1.,1.]:
  # Brackets begin above head clearance. The 2.48m traversable doorway is unchanged.
  bar(c,Vector3(side*1.30,2.03,1.710),Vector3(side*.855,2.396,1.710),.122,.136,"Timber",WALNUT)
  bar(c,Vector3(side*1.30,2.03,1.710),Vector3(side*1.735,2.396,1.710),.104,.120,"HoneyOak",OAK)

static func straight_pull(c,a:Vector3,b:Vector3,r:float,sides:int)->void:
 # Cylinders have a constant radius; rings along their length do not change
 # silhouette, normals or specular response. The end caps stay intact.
 var d:=b-a;var mesh:=CylinderMesh.new()
 mesh.bottom_radius=r;mesh.top_radius=r;mesh.height=d.length();mesh.radial_segments=sides;mesh.rings=0
 c.add(mesh,Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())),(a+b)*.5),"Hardware",BRASS)

static func bench_cabinets(c,tier:int)->void:
 if tier<2:return
 # Store light-sensitive material away from the glazing; drawers stop behind the
 # physical front edge. Leave knee bays and the wheel spares accessible.
 for side:float in [-1.,1.]:
  var x:=side*2.20;var z:=-3.06
  box(c,Vector3(x,.465,z),Vector3(.76,.48,.48),"Timber",WALNUT)
  for i in 2:
   var y:=.359+i*.208
   box(c,Vector3(x,y,z+.248),Vector3(.713,.189,.032),"CabinetPaint",MOSS)
   box(c,Vector3(x,y,z+.269),Vector3(.610,.105,.012),"CabinetPaint",Color("64796b"))
   # Recessed half-loop pull, real air between fingers and drawer face.
   for d:float in [-.074,.074]:straight_pull(c,Vector3(x+d,y+.020,z+.274),Vector3(x+d,y+.014,z+.311),.009,6)
   straight_pull(c,Vector3(x-.074,y+.014,z+.311),Vector3(x+.074,y+.014,z+.311),.010,8)

static func board_material()->ShaderMaterial:
 var art:=preload("res://scripts/art_direction.gd")
 var mat:=ShaderMaterial.new()
 mat.shader=preload("res://shaders/lapidary_workbench_oak.gdshader")
 mat.set_shader_parameter("heart",art.family_color("oak",1))
 mat.set_shader_parameter("sap",art.family_color("oak",2))
 return mat

# Idle machine only. Active free cutting still owns its real contact-tested
# blade, jaws and progress; archived specimens use their original receipts.
static func motor_base(c)->void:
 var iron:=Color("56615e");var enamel:=Color("58716a")
 box(c,Vector3(-1.093,.870,-.086),Vector3(.710,.035,.51),"Iron",iron)
 box(c,Vector3(-.939,.954,-.152),Vector3(.161,.149,.202),"MachineEnamel",enamel)
 c.rod(Vector3(-1.130,1.029,-.119),Vector3(-.917,1.029,-.119),.023,"Iron",iron,-1.,12)
 for x:float in [-1.340,-1.183]:
  c.rod(Vector3(x,.903,-.259),Vector3(x,.903,.136),.008,"Brass",BRASS,-1.,8)
 box(c,Vector3(-1.257,.935,.022),Vector3(.231,.041,.080),"MachineEnamel",enamel)
 for zz:float in [-.072,.089]:box(c,Vector3(-1.258,.973,zz),Vector3(.145,.059,.039),"Iron",iron)
 c.rod(Vector3(-1.260,.95,.090),Vector3(-1.260,.95,.202),.009,"Brass",BRASS,-1.,8)
 c.rod(Vector3(-1.298,.95,.201),Vector3(-1.221,.95,.201),.009,"Brass",BRASS,-1.,8)
 var centre:=Vector3(-1.131,1.029,-.119)
 # Stamped continuous arc (no repeated box ‘teeth’). Only the lower arc
 # of the metal disk is exposed, with a visible clear space between base/hood.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 21:
  var a:=lerpf(.075,PI-.075,float(i)/21.);var b:=lerpf(.075,PI-.075,float(i+1)/21.)
  var aa:=Vector3(0,sin(a),cos(a));var bb:=Vector3(0,sin(b),cos(b))
  var l:=centre-Vector3.RIGHT*.032;var r:=centre+Vector3.RIGHT*.032
  guard_face(st,l+aa*.165,r+aa*.165,r+bb*.165,l+bb*.165,(aa+bb).normalized())
  for side:float in [-1.,1.]:
   var q:=centre+Vector3.RIGHT*side*.032
   guard_face(st,q+aa*.165,q+bb*.165,q+bb*.113,q+aa*.113,Vector3.RIGHT*side)
 c.add(st.commit(),Transform3D.IDENTITY,"MachineEnamel",enamel)

static func guard_face(st:SurfaceTool,a:Vector3,b:Vector3,d:Vector3,e:Vector3,n:Vector3)->void:
 var ps:=[a,b,d,a,d,e] if (d-a).cross(b-a).dot(n)>0 else [a,d,b,a,e,d]
 for v:Vector3 in ps:
  st.set_normal(n);st.add_vertex(v)

static func idle_disk(c)->void:
 c.rod(Vector3(-.0025,0,0),Vector3(.0025,0,0),.148,"AbrasiveStone",Color("9baba8"),-1.,32)
 c.rod(Vector3(-.010,0,0),Vector3(.010,0,0),.027,"Brass",BRASS,-1.,12)
 for i in 6:
  var theta:=TAU*i/6.;var a:=Vector3(-.0033,.116*sin(theta),.116*cos(theta))
  c.rod(a,a+Vector3(0.,.015*sin(theta+.27),.015*cos(theta+.27)),.0017,"WheelMarks",Color("727d77"),-1.,5)
