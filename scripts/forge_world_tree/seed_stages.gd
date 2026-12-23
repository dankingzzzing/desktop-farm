extends RefCounted
## World Tree prototype, autonomous seed tiers. Guard at Y=0, +Z front.

class LivingMotion extends Node3D:
 var phase := 0.0
 var mode := 0
 var source: StandardMaterial3D
 func _process(delta: float) -> void:
  phase = fposmod(phase + delta * (1.75 if mode == 0 else 1.4), TAU)
  if mode == 0:
   if source != null: source.emission_energy_multiplier = .63 + .26 * sin(phase)
   scale.z = 1.0 + .012 * sin(phase)
  else:
   rotation = Vector3(.038 * cos(phase), .062 * sin(phase*.75), .068 * sin(phase))

static func _mat(hex: String, roughness: float=.7) -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 m.albedo_color=Color(hex)
 m.roughness=roughness
 return m

static func _glow(hex: String, power: float) -> StandardMaterial3D:
 var m:=_mat(hex,.5)
 m.emission_enabled=true
 m.emission=Color(hex)
 m.emission_energy_multiplier=power
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 return m

static func _facets() -> StandardMaterial3D:
 var m:=_mat("ffffff")
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 return m

static func _start() -> SurfaceTool:
 var s:=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 return s

static func _tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tint:Color=Color.WHITE)->void:
 var n:=(c-a).cross(b-a)
 if n.length_squared()<1e-14:return
 n=n.normalized()
 for p:Vector3 in [a,b,c]:
  s.set_color(tint)
  s.set_normal(n)
  s.add_vertex(p)

static func _mesh(parent:Node3D,label:String,s:SurfaceTool,m:Material)->void:
 var n:=MeshInstance3D.new()
 n.name=label
 n.mesh=s.commit()
 n.material_override=m
 parent.add_child(n)

static func _shell_point(p:Vector2,i:int,n:int,side:float,tier:int)->Vector3:
 var u:=clampf(p.x/float([.89,.73,.54][tier]),0.0,1.0)
 var gap:=(.037+sin(PI*u)*.079) if tier==0 else (.055+u*u*.17)
 var flare:=.0 if tier==0 else pow(u,2.18)*(.103 if tier==1 else .134)
 var ang:=lerpf(gap,PI-.026,i/float(n))
 var radius:=p.y*(1.0+.043*sin(ang*5+u*8.4)+.019*sin(ang*9+u*17))
 var x:=sin(ang)*radius*side+side*flare+.041*u*u
 var y:=p.x+(sin(ang*4.5+u*8)*.011+(side*.026 if tier>0 else .0))*sin(PI*u)
 if tier>0:y-=pow(u,5)*(.079 if tier==1 else .088)*(1.0-sin(ang))
 return Vector3(x,y,cos(ang)*radius*.83+.018*sin(PI*u))

static func _seed_shell(parent:Node3D,tier:int)->void:
 var prof:Array[Vector2]=[]
 match tier:
  0:prof=[Vector2(-.001,.052),Vector2(.087,.107),Vector2(.177,.173),Vector2(.293,.225),Vector2(.427,.231),Vector2(.557,.185),Vector2(.685,.129),Vector2(.786,.075),Vector2(.885,.001)]
  1:prof=[Vector2(-.001,.05),Vector2(.073,.098),Vector2(.151,.161),Vector2(.264,.203),Vector2(.369,.212),Vector2(.479,.182),Vector2(.575,.134),Vector2(.65,.081),Vector2(.721,.008)]
  2:prof=[Vector2(-.001,.047),Vector2(.066,.094),Vector2(.148,.151),Vector2(.223,.182),Vector2(.304,.199),Vector2(.384,.186),Vector2(.459,.151),Vector2(.51,.107),Vector2(.539,.021)]
 var palette:Array[Color]=[Color("69452b"),Color("79502e"),Color("865a34"),Color("936237"),Color("a47444"),Color("bc8750"),Color("8e6036")]
 var n:=10
 for side:float in [-1.0,1.0]:
  var shell:=_start()
  var split:=_start()
  for j in range(prof.size()-1):
   for i in n:
    var a:=_shell_point(prof[j],i,n,side,tier)
    var b:=_shell_point(prof[j],i+1,n,side,tier)
    var c:=_shell_point(prof[j+1],i+1,n,side,tier)
    var d:=_shell_point(prof[j+1],i,n,side,tier)
    var color:=palette[posmod(j*5+i*3+int(side)*2,palette.size())]
    var shade:=color.darkened(.04)
    if side>0:
     _tri(shell,a,d,c,color)
     _tri(shell,a,c,b,shade)
    else:
     _tri(shell,a,c,d,color)
     _tri(shell,a,b,c,shade)
   for edge:int in [0,n]:
    var a:=_shell_point(prof[j],edge,n,side,tier)
    var b:=_shell_point(prof[j+1],edge,n,side,tier)
    var c:=Vector3(a.x-side*.01,a.y,a.z*.67)
    var d:=Vector3(b.x-side*.01,b.y,b.z*.67)
    _tri(split,a,b,d)
    _tri(split,a,d,c)
  var label:="Left" if side<0 else "Right"
  _mesh(parent,"ScoredSeedHull"+label,shell,_facets())
  var lining:=_mat("a97948",.83)
  lining.cull_mode=BaseMaterial3D.CULL_DISABLED
  _mesh(parent,"WarmHullLip"+label,split,lining)

static func _vine(parent:Node3D,label:String,points:Array[Vector3],radii:Array[float],m:Material,sides:int=7)->void:
 var rings:Array[PackedVector3Array]=[]
 for i in points.size():
  var t:=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
  var r:=Vector3.BACK.cross(t).normalized()
  if r.length_squared()<.01:r=Vector3.RIGHT
  var n:=t.cross(r).normalized()
  var row:=PackedVector3Array()
  for j in sides:
   var ang:=TAU*j/sides
   row.append(points[i]+(r*cos(ang)+n*sin(ang))*radii[i])
  rings.append(row)
 var s:=_start()
 for i in range(rings.size()-1):
  for j in sides:
   var k:=(j+1)%sides
   _tri(s,rings[i][j],rings[i+1][j],rings[i+1][k])
   _tri(s,rings[i][j],rings[i+1][k],rings[i][k])
 _mesh(parent,label,s,m)

static func _leaf(parent:Node3D,label:String,points:Array[Vector3],widths:Array[float],warm:bool)->void:
 var s:=_start()
 var rows:Array[PackedVector3Array]=[]
 var spine:Array[Vector3]=[]
 var ribs:Array[float]=[]
 for i in points.size():
  var v:=points[i]
  var t:=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
  var r:=Vector3.BACK.cross(t).normalized()
  var b:=t.cross(r).normalized()
  var w:=widths[i]
  rows.append(PackedVector3Array([v-r*w,v-r*w*.52+b*w*.18,v+b*w*.36,v+r*w*.49+b*w*.10,v+r*w]))
  spine.append(v+b*(w*.36+.001))
  ribs.append(.001+w*.052)
 var shades:Array[Color]=[Color("7ca23b"),Color("9ab844"),Color("628638"),Color("4c7030")]
 if warm:shades=[Color("86b548"),Color("a4c950"),Color("72983c"),Color("50762e")]
 for i in range(rows.size()-1):
  for j in 4:
   var a:=rows[i][j]
   var b:=rows[i][j+1]
   var c:=rows[i+1][j+1]
   var d:=rows[i+1][j]
   _tri(s,a,d,c,shades[j])
   _tri(s,a,c,b,shades[j].darkened(.065))
 var mat:=_facets()
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 _mesh(parent,label,s,mat)
 _vine(parent,label+"Midrib",spine,ribs,_mat("b6bb57"),5)

static func _heart(parent:Node3D,tier:int)->void:
 var pulse:=LivingMotion.new()
 pulse.name="SeedBreathingHeart"
 pulse.set_meta("motion_kind",&"seed_glow_breath")
 pulse.source=_glow("eea93c",.63)
 parent.add_child(pulse)
 var h:=.879 if tier==0 else (.721 if tier==1 else .54)
 var s:=_start()
 var cavity:=_start()
 var p:=Vector3.ZERO
 var w:=.0
 for i in 13:
  var t:=i/12.0
  var z:=.040+pow(sin(PI*t),.8)*(.174 if tier==0 else (.159 if tier==1 else .149))
  var x:=.041*t*t+.009*sin(t*16)
  var point:=Vector3(x,lerpf(.026,h*.88,t),z)
  var width:=.001+pow(sin(PI*t),.84)*(.010 if tier==0 else (.025 if tier==1 else .039))
  if i>0:
   var r:=Vector3.RIGHT*width
   var prev:=Vector3.RIGHT*w
   _tri(s,p-prev,point-r,point+r)
   _tri(s,p-prev,point+r,p+prev)
   if tier>0:
    r*=1.9
    prev*=1.9
    var d:=Vector3.BACK*.018
    _tri(cavity,p-prev-d,point-r-d,point+r-d)
    _tri(cavity,p-prev-d,point+r-d,p+prev-d)
  p=point
  w=width
 if tier>0:
  var mat:=_mat("39271a",.85)
  mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  _mesh(parent,"SeedHollowInterior",cavity,mat)
 _mesh(pulse,"SeedGoldSlit",s,pulse.source)

static func _sprout(parent:Node3D,tier:int)->void:
 var shoot:=LivingMotion.new()
 shoot.name="YoungShootSway"
 shoot.mode=1
 shoot.set_meta("motion_kind",&"sprout_sway")
 shoot.position=Vector3(.013,.508 if tier==1 else .362,.032)
 parent.add_child(shoot)
 var stem:=_mat("7b9b43",.68)
 if tier==1:
  _vine(shoot,"CurledGerminatingStem",[Vector3(0,-.020,0),Vector3(-.01,.082,.008),Vector3(.017,.166,.016),Vector3(.071,.245,.016),Vector3(.081,.315,.024),Vector3(.048,.348,.041),Vector3(.014,.338,.055),Vector3(0,.31,.065)],[.033,.034,.031,.027,.023,.019,.014,.002],stem)
  _leaf(shoot,"WrappedGreenCotyledon",[Vector3(-.007,.166,.014),Vector3(-.059,.198,.025),Vector3(-.114,.242,.033),Vector3(-.151,.302,.053),Vector3(-.136,.332,.082)],[.002,.032,.047,.026,.001],true)
 else:
  _vine(shoot,"TwinLeafTrunk",[Vector3(0,-.022,0),Vector3(.009,.126,.013),Vector3(-.015,.259,.022),Vector3(-.037,.366,.028),Vector3(-.007,.487,.025),Vector3(.055,.558,.021),Vector3(.119,.622,.018)],[.045,.041,.037,.029,.022,.014,.002],stem)
  _leaf(shoot,"BroadLeftLeaf",[Vector3(-.016,.273,.021),Vector3(-.079,.309,.041),Vector3(-.168,.354,.069),Vector3(-.247,.432,.079),Vector3(-.282,.479,.077)],[.002,.040,.075,.042,.001],false)
  _leaf(shoot,"BroadRightLeaf",[Vector3(-.027,.389,.032),Vector3(.070,.421,.054),Vector3(.152,.481,.083),Vector3(.224,.548,.083),Vector3(.257,.606,.073)],[.002,.041,.069,.035,.001],true)
  _leaf(shoot,"TenderRearBud",[Vector3(-.042,.336,-.006),Vector3(-.082,.414,-.055),Vector3(-.105,.486,-.063),Vector3(-.092,.548,-.048)],[.002,.021,.030,.001],false)

static func _roots(parent:Node3D)->void:
 var gold:=_glow("d9a748",.16)
 var straw:=_mat("d8b25e")
 for side:float in [-1.0,1.0]:
  var title:="Left" if side<0 else "Right"
  var a:=Vector3(side*.087,.473,.109)
  var b:=Vector3(side*.160,.366,.166)
  var c:=Vector3(side*.136,.255,.191)
  _vine(parent,"EmergingGoldRoot"+title,[a,b,c,Vector3(side*.174,.174,.152),Vector3(side*.208,.107,.095)],[.017,.015,.011,.007,.001],gold)
  _vine(parent,"GoldRootTendril"+title,[c,Vector3(side*.103,.192,.162),Vector3(side*.057,.139,.124),Vector3(side*.028,.081,.089)],[.008,.006,.004,.001],straw)

static func build(root:Node3D,level:int)->void:
 if level not in [0,3,6]:return
 var tier:=floori(level/3.0)
 var body:=Node3D.new()
 body.name=["WorldTreeSleepingSeed","WorldTreeSplitSprout","WorldTreeTwinLeaf"][tier]
 root.add_child(body)
 _seed_shell(body,tier)
 _heart(body,tier)
 if tier>0:_sprout(body,tier)
 if tier==2:_roots(body)
