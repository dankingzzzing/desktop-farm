
extends Node3D
## Chili-set dragon dioramas: hatchling, lava-tower drake, volcanic guardian.
const Craft=preload("res://scripts/mesh_craft.gd")
const BRICK:=Color("9c201a")
const RED:=Color("df3b28")
const SCARLET:=Color("f15636")
const VERMILION:=Color("a62823")
const SHADOW:=Color("541b20")
const SKIN:=Color("c63326")
const BELLY:=Color("ef873a")
const HORN:=Color("ffc76d")
const BONE:=Color("fff0b2")
const COAL:=Color("302631")
const CORE:=Color("4c252b")

var _stage:=4
var _broken:=false
var _age:=0.
var _dragon:Node3D
var _headpiece:Node3D
var _head_base:=Vector3.ZERO
var _wings:Array[Node3D]=[]
var _flame:Node3D
var _vent:Node3D
var _stones:Array[Node3D]=[]
var _stone_origins:Array[Vector3]=[]
var _lava:ShaderMaterial
var _fire:ShaderMaterial

static func dress(parent:Node3D,stage:int,fractured:bool=false) -> void:
 if stage<4 or stage>6:return
 var drake:=new()
 drake._stage=stage
 drake._broken=fractured
 drake.name=["HatchedChiliDragon","LavaColumnSerpent","VolcanicPepperGuardian"][stage-4]
 parent.add_child(drake)
 drake._construct()

func _construct() -> void:
 _lava=_lava_material()
 _fire=_fire_material()
 var terrain:=Craft.new()
 if _stage==4:_shell(terrain)
 else:_volcano(terrain)
 terrain.mount(self)
 _dragon=Node3D.new()
 _dragon.name="PepperDragon"
 add_child(_dragon)
 var g:=Craft.new()
 var points:=_serpent()
 _flesh(_dragon,points)
 var head_at:Vector3=points[-1]
 _headpiece=Node3D.new()
 _headpiece.name="DrakeCrownedHead"
 _headpiece.position=head_at
 _head_base=head_at
 _headpiece.rotation.y=-.303
 _dragon.add_child(_headpiece)
 var size:float=[.76,.94,1.03][_stage-4]
 _head(size)
 var shoulder:Vector3=points[points.size()-6]
 for side:float in [-1.,1.]:
  _wing(shoulder+Vector3(-.035,.019,side*.05),side,size)
  _claws(g,shoulder+Vector3(-.054,-.072,side*.072),side,size)
  var haunch:Vector3=points[floori(points.size()*.65)]
  _claws(g,haunch+Vector3(-.042,-.046,side*.054),side,size*.79)
 g.mount(_dragon)
 if _stage==6:
  _eruption()
  _floating_rocks()
 _process(.21)

func _shell(g:RefCounted) -> void:
 # Chili shoulder and opened curled shell; no globe shape.
 var p:=Vector3(-.427,-.037,0.)
 var q:=Vector3(.407,-.070,.057)
 g.rod(p,Vector3(-.222,-.036,.012),.069,"PepperStem",Color("52722e"),.110,10)
 g.egg(p.lerp(q,.52),Vector3(.884,.286,.364),"ChiliBase",BRICK,Basis(Vector3.UP,-.12),13)
 g.egg(Vector3(.002,-.010,.019),Vector3(.586,.106,.313),"CutPepperMembrane",SCARLET,Basis(Vector3.UP,-.11),13)
 g.rod(Vector3(.268,-.09,.095),Vector3(.605,-.05,.051),.132,"PepperPoint",RED,.008,10)
 for i in 7:
  var a:=TAU*float(i)/7.
  var x:float=.095+.226*cos(a)
  var z:float=.174*sin(a)
  var n:=Vector3(cos(a),.35,sin(a))
  var foot:=Vector3(x,.021,z)
  var tip:=foot+Vector3(n.x*.072,.131+float(i%3)*.025,n.z*.065)
  _facet_spike(g,foot,tip,.061,"SerratedChiliShell",BRICK.lightened(.10*(i%3)))
  if i%2==0:g.egg(Vector3(.044+float(i)*.028,.044,.084-float(i%3)*.041),Vector3(.058,.025,.033),"PepperSeeds",HORN,Basis(Vector3.UP,a),8)

func _volcano(g:RefCounted) -> void:
 var late:=_stage==6
 var colors:Array=[COAL,Color("372833"),Color("482632"),Color("58252e")]
 g.rod(Vector3(-.428,-.016,0.),Vector3(-.207,-.016,0.),.067,"SearedStem",COAL,.141,9)
 var rings:Array[Vector3]=[
  Vector3(-.295,-.022,.006),Vector3(-.047,-.034,.012),
  Vector3(.119,-.059,-.005),Vector3(.345,-.049,-.042),
  Vector3(.616,-.035,-.019),Vector3(.827,-.052,-.006),
  Vector3(1.009,-.013,-.041),Vector3(1.104,-.024,-.044)]
 var radii:Array=[.140,.251,.290,.288,.242,.234,.205,.138] if late else [.105,.149,.158,.145,.133,.110,.119,.080]
 var surf:=SurfaceTool.new()
 surf.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ground:Array=[]
 for i in rings.size():
  var row:Array[Vector3]=[]
  for j in 13:
   var a:=TAU*float(j)/13.
   var noise:=1.+sin(a*5.1+float(i)*.75)*(.16 if late else .09)+cos(a*2.+float(i)*.91)*.10
   var r:float=radii[i]*noise
   var x:=sin(a*3.+float(i)*2.31)*(.059 if late else .026)
   row.append(rings[i]+Vector3(x,r*cos(a)*.84,r*sin(a)))
  ground.append(row)
 for i in range(ground.size()-1):
  for j in 13:
   var k: int=(j+1)%13
   var a:float=TAU*(float(j)+.50)/13.
   var s:Color=colors[(i+2*j)%colors.size()]
   var n:=Vector3(0.,cos(a),sin(a))
   _triangle(surf,ground[i][j],ground[i+1][j],ground[i+1][k],n,s)
   _triangle(surf,ground[i][j],ground[i+1][k],ground[i][k],n,s.darkened(.10))
 for i in [0,ground.size()-1]:
  for j in 13:
   _triangle(surf,rings[i],ground[i][j],ground[i][(j+1)%13],Vector3.RIGHT if i>0 else Vector3.LEFT,COAL)
 surf.index()
 _painted(self,surf, "ObsidianCraterWall",.74)
 var molten:=Craft.new()
 var rim:Vector3=rings[-1]+Vector3(.013,0.,0.)
 molten.rod(rim-Vector3.RIGHT*.025,rim+Vector3.RIGHT*.023,radii[-1]*.81,"CraterMagma",RED,radii[-1]*.72,14)
 for j in (13 if late else 10):
  var a:=TAU*float(j)/(13. if late else 10.)
  var side:=Vector3(0.,cos(a)*.84,sin(a))
  var rails:Array[Vector3]=[]
  for i in range(1,rings.size()):
   var shift:=.27*sin(float(i)*1.07+j*.92)
   var r:float=radii[i]*(1.001+.11*sin(float(i)*1.82+j*.37))
   rails.append(rings[i]+Vector3(.009,side.y*cos(shift)*r+side.z*sin(shift)*r,-side.y*sin(shift)*r+side.z*cos(shift)*r))
  for i in range(rails.size()-1):
   if i==0 and j%3==0:continue
   var width:float=.011+float(j%3)*.003 if late else .006+float(j%3)*.002
   molten.rod(rails[i],rails[i+1],width,"ActiveLavaVeins",RED,width*.74,5)
  if late and j%2==0:
   var origin:Vector3=rails[2+(j%3)]
   var tip:=origin+Vector3(-.076+.031*(j%4),side.y*.130,side.z*.110)
   _facet_spike(g,origin,tip,.064,"VolcanicRockSpurs",colors[j%colors.size()])
 if late:
  # Deliberately asymmetrical broken volcano skyline behind the main coil.
  var fins:Array=[
   [Vector3(.357,.098,-.155),Vector3(.582,.429,-.308),.105],
   [Vector3(.705,.091,-.123),Vector3(.943,.378,-.186),.113],
   [Vector3(.964,.037,-.082),Vector3(1.103,.230,-.153),.092],
   [Vector3(.470,-.079,.169),Vector3(.608,-.192,.312),.084]]
  for i in fins.size():
   var slab:Array=fins[i]
   _facet_spike(g,slab[0],slab[1],slab[2],"JaggedObsidianSpire%d"%(i%2),COAL.lightened(.09*float(i%2)))
   var foot:Vector3=slab[0]+Vector3(.02,.019,.041)
   var ledge:Vector3=foot.lerp(slab[1],.53)+Vector3(.010,.001,.046)
   var tip:Vector3=foot.lerp(slab[1],.84)+Vector3(.009,0.,.029)
   molten.rod(foot,ledge,.009,"ActiveLavaVeins",RED,.008,5)
   molten.rod(ledge,tip,.008,"ActiveLavaVeins",RED,.004,5)
 else:
  # Connected lava rain from the summit down the upper face.
  var channel:Array[Vector3]=[Vector3(1.034,.079,-.047),Vector3(.817,.072,-.087),Vector3(.590,.104,-.058),Vector3(.352,.092,-.011),Vector3(.114,.099,.048),Vector3(-.036,.078,.064)]
  for i in range(channel.size()-1):
   molten.rod(channel[i],channel[i+1],.013,"ActiveLavaVeins",RED,.010,7)
 for item in molten.mount(self,{"ActiveLavaVeins":_lava,"CraterMagma":_lava}):
  item.name="CraterMagma" if str(item.name).begins_with("Crater") else "ActiveLavaVeins"

func _serpent() -> Array[Vector3]:
 var p:Array[Vector3]=[]
 if _stage==4:
  for i in 34:
   var u:=float(i)/33.
   p.append(Vector3(-.25+u*.98,.02+.26*sin(u*2.37)+u*.017,.05*sin(u*9.0)+.055*u))
 else:
  var late:=_stage==6
  for i in 62:
   var t:=float(i)/61.
   var u:float=clampf(t/.91,0.,1.)
   var finish:=smoothstep(.86,1.,t)
   var angle:=TAU*((2.09 if late else 1.84)*u-.10)-.46*sin(u*PI)
   var r:float=(.225 if late else .165)+sin(u*PI)*(.129 if late else .097)
   r*=lerpf(.73,1.,smoothstep(.02,.24,t))
   var x:=lerpf(-.319,.918,u)+.039*sin(angle+.12)
   var y:=cos(angle)*r*.83
   var z:=sin(angle)*r
   p.append(Vector3(lerpf(x,.901 if late else .945,finish),lerpf(y,.248 if late else .220,finish),lerpf(z,.185 if late else .118,finish)))
 return p

func _flesh(parent:Node3D,points:Array[Vector3]) -> void:
 var count:=points.size()
 var rings:Array=[]
 var outward:Array[Vector3]=[]
 var radius:Array[float]=[]
 for i in count:
  var t:=float(i)/(count-1)
  var tangent:Vector3=(points[mini(count-1,i+1)]-points[maxi(i-1,0)]).normalized()
  var away:=Vector3(0.,points[i].y+.018,points[i].z).normalized()
  if _stage==4:away=Vector3.UP
  away=(away-away.dot(tangent)*tangent).normalized()
  if away.length_squared()<.05:away=tangent.cross(Vector3.BACK).normalized()
  var cross:=away.cross(tangent).normalized()
  var r:float=[.089,.102,.118][_stage-4]*(.17+.83*smoothstep(.012,.72,t))
  r*=1.-.19*smoothstep(.89,.998,t)
  outward.append(away)
  radius.append(r)
  var ring:Array[Vector3]=[]
  for j in 12:
   var a:=TAU*float(j)/12.
   ring.append(points[i]+r*(away*cos(a)+cross*sin(a)*1.045))
  rings.append(ring)
 var mesh:=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var g:=Craft.new()
 for i in range(count-1):
  var cols:Array=[BRICK,RED,SCARLET,RED,VERMILION,Color("d75529"),BELLY,Color("f78b4e"),VERMILION,RED,SCARLET,BRICK]
  for j in 12:
   var k: int=(j+1)%12
   var col:Color=cols[j].lerp(cols[k],.38).lightened(.075*sin(float(i)*1.45+float(j)*2.7))
   var n:Vector3=(rings[i][j]+rings[i][k])*.50-points[i]
   _triangle(mesh,rings[i][j],rings[i+1][j],rings[i+1][k],n,col)
   _triangle(mesh,rings[i][j],rings[i+1][k],rings[i][k],n,col.darkened(.075))
  if i%3==1 and i>4:
   var p:=points[i]+outward[i]*radius[i]
   var tip:=p+outward[i]*radius[i]*(.41+.12*sin(float(i)*.37))+Vector3.LEFT*radius[i]*.33
   _facet_spike(g,p,tip,radius[i]*.28,"DorsalHorn%d"%(i%2),HORN.lerp(RED,.29 if i%2==0 else .62))
  if i%3==0 and i>4:
   for j in [2,4,8,10]:
    var p:Vector3=rings[i][j]
    var n:Vector3=(p-points[i]).normalized()
    var tangent:Vector3=(points[i+1]-points[i]).normalized()
    var tip:Vector3=p-tangent*.013+n*radius[i]*.22
    _facet_spike(g,p-n*.006,tip,radius[i]*.23,"OverlappingScales%d"%(j%3),SCARLET.darkened(.13*(j%3)))
 mesh.index()
 _painted(parent,mesh,"ContinuousScaledDragon",.50)
 g.mount(parent)

func _head(s:float) -> void:
 var g:=Craft.new()
 var core:=Vector3(.037,.003,0.)*s
 g.egg(core,Vector3(.243,.199,.224)*s,"DragonSkull",RED,Basis.IDENTITY,10)
 g.egg(Vector3(.154,-.028,.004)*s,Vector3(.198,.108,.142)*s,"AngularMuzzle",SCARLET,Basis(Vector3.BACK,-.11),9)
 g.egg(Vector3(.156,-.104,.005)*s,Vector3(.177,.055,.137)*s,"DrakeJaw",BRICK,Basis(Vector3.BACK,.14),9)
 g.egg(Vector3(.185,-.067,.004)*s,Vector3(.135,.039,.148)*s,"OpenMouth",SHADOW,Basis.IDENTITY,10)
 for side:float in [-1.,1.]:
  var eye:=Vector3(.087,.040,side*.096)*s
  g.egg(eye,Vector3(.085,.061,.045)*s,"EyeSockets",SHADOW,Basis(Vector3.BACK,-.18),10)
  g.egg(eye+Vector3(.004,.002,side*.018)*s,Vector3(.057,.034,.025)*s,"AmberIris",Color("ffc846"),Basis(Vector3.BACK,-.18),10)
  g.egg(eye+Vector3(.009,.000,side*.030)*s,Vector3(.010,.030,.009)*s,"SlitPupil",SHADOW,Basis(Vector3.BACK,.18),8)
  g.egg(eye+Vector3(.016,.013,side*.033)*s,Vector3(.010,.011,.008)*s,"EyeGleam",BONE,Basis.IDENTITY,8)
  g.rod(eye-Vector3(.032,-.031,0.)*s,eye+Vector3(.044,.016,side*.011)*s,.020*s,"HeavyEyebrow",VERMILION,.014*s,6)
  g.egg(Vector3(.216,-.016,side*.050)*s,Vector3(.038,.018,.018)*s,"Nostrils",SHADOW,Basis.IDENTITY,8)
  _facet_spike(g,Vector3(-.043,.061,side*.079)*s,Vector3(-.152,.161,side*.141)*s,.031*s,"SweptIvoryHorns",HORN)
  _facet_spike(g,Vector3(-.041,.031,side*.087)*s,Vector3(-.124,.034,side*.155)*s,.024*s,"CheekSpikes",SCARLET)
  for i in 3:
   var x:float=.135+float(i)*.035
   _facet_spike(g,Vector3(x,-.048,side*.063)*s,Vector3(x+.009,-.085+float(i%2)*.009,side*.061)*s,.009*s,"Fangs",BONE)
 for i in 3:
  _facet_spike(g,Vector3(-.061+float(i)*.034,.082,0.)*s,Vector3(-.09+float(i)*.034,.127,0.)*s,.024*s,"CrestHorns",SCARLET)
 g.mount(_headpiece)
 _flame=Node3D.new()
 _flame.position=Vector3(.239,-.070,.005)*s
 _flame.name="IntermittentFlameBreath"
 _headpiece.add_child(_flame)
 _flame_shape(_flame,Vector3.RIGHT, .68 if _stage==4 else (.52 if _stage==5 else .57),.138 if _stage==4 else .095)

func _claws(g:RefCounted,p:Vector3,side:float,s:float) -> void:
 var wrist:=p+Vector3(.057,-.079,side*.062)*s
 g.rod(p,wrist,.039*s,"DrakeForelegs",VERMILION,.024*s,8)
 for i in 3:
  var toe:=wrist+Vector3(.067,-.019,side*(.025-float(i)*.027))*s
  g.rod(wrist,toe,.013*s,"ArticulatedToes",BRICK,.008*s,6)
  _facet_spike(g,toe,toe+Vector3(.037,-.016,side*.007)*s,.012*s,"OnyxClaws",HORN)

func _wing(p:Vector3,side:float,s:float) -> void:
 var wing:=Node3D.new()
 wing.name="HingedBatWing"
 wing.position=p
 _dragon.add_child(wing)
 _wings.append(wing)
 var g:=Craft.new()
 var root:=Vector3.ZERO
 var elbow:=Vector3(-.103,.109,side*.121)*s
 var joints:Array[Vector3]=[
  Vector3(-.254,.162,side*.383)*s,Vector3(-.325,.036,side*.326)*s,
  Vector3(-.350,-.071,side*.259)*s,Vector3(-.300,-.122,side*.132)*s]
 if _stage==4:
  for i in joints.size():joints[i]=Vector3(joints[i].x*.88,joints[i].y*1.32+.064,joints[i].z*1.21)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(joints.size()-1):
  var p0:=joints[i]
  var p1:=joints[i+1]
  var scallop:=p0.lerp(p1,.49).lerp(elbow,.22)-Vector3.UP*.021*s
  var paint:Color=BRICK.lerp(SCARLET,float(i)*.19)
  var normal:Vector3=Vector3.UP
  _triangle(st,elbow,p0,scallop,normal,paint)
  _triangle(st,elbow,scallop,p1,normal,paint.darkened(.19))
  _triangle(st,elbow,p0,scallop,-normal,paint.darkened(.24))
  _triangle(st,elbow,scallop,p1,-normal,paint.darkened(.31))
 _triangle(st,root,elbow,joints[-1],Vector3.UP,VERMILION)
 _triangle(st,root,elbow,joints[-1],Vector3.DOWN,SHADOW)
 st.index()
 _painted(wing,st,"TaperedWingMembrane",.81)
 g.rod(root,elbow,.025*s,"WingArm",RED,.018*s,7)
 for i in 4:
  g.rod(elbow,joints[i],.013*s,"WingDigits",VERMILION,.004*s,7)
  _facet_spike(g,joints[i],joints[i]+Vector3(-.026,.009,side*.036)*s,.009*s,"WingTalons",HORN)
 g.mount(wing)

func _facet_spike(g:RefCounted,a:Vector3,b:Vector3,r:float,name:String,tint:Color) -> void:
 g.rod(a,a.lerp(b,.54),r,name,tint,r*.64,6)
 g.rod(a.lerp(b,.54),b,r*.64,name,tint,.0009,5)

func _triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,out:Vector3,color:Color) -> void:
 var n:Vector3=(c-a).cross(b-a).normalized()
 if n.length_squared()<.5:return
 var loop:Array[Vector3]=[a,b,c]
 if n.dot(out)<0.:
  n=-n
  loop=[a,c,b]
 for p in loop:
  st.set_normal(n)
  st.set_color(color)
  st.add_vertex(p)

func _painted(parent:Node3D,st:SurfaceTool,label:String,rough:float) -> void:
 var m:=MeshInstance3D.new()
 m.name=label
 m.mesh=st.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=rough
 m.material_override=mat
 parent.add_child(m)

func _lava_material() -> ShaderMaterial:
 var sh:=Shader.new()
 sh.code="""shader_type spatial;
render_mode cull_back;
varying vec3 lp;
void vertex(){lp=VERTEX;}
void fragment(){
 float a=sin(lp.x*29.0+lp.y*6.5+lp.z*13.0-TIME*4.1);
 float b=sin(lp.x*66.0+lp.y*31.0+TIME*2.7);
 float t=smoothstep(-.85,.8,a*.76+b*.24);
 vec3 m=mix(vec3(.67,.013,.002),vec3(1.0,.57,.045),t);
 ALBEDO=m;
 EMISSION=m*(.25+t*.98);
 ROUGHNESS=.42;
}"""
 var m:=ShaderMaterial.new()
 m.shader=sh
 return m

func _fire_material() -> ShaderMaterial:
 var s:=Shader.new()
 s.code="""shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never;
void fragment(){
 float crest=0.5+0.5*sin(TIME*28.0-UV.y*17.0+sin(UV.x*16.0+TIME*6.0));
 float shape=sin(UV.x*3.14159);
 ALBEDO=mix(vec3(1.0,.053,.003),vec3(1.0,.69,.11),shape*.85);
 ALPHA=smoothstep(.01,.23,shape)*(1.0-smoothstep(.63,1.0,UV.y))*(.42+.38*crest);
}"""
 var m:=ShaderMaterial.new()
 m.shader=s
 return m

func _flame_shape(parent:Node3D,dir:Vector3,length:float,radius:float) -> void:
 # Crossing flame sheets are tapering ejection cones with forked tongues.
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var seed:=Vector3.UP if absf(dir.dot(Vector3.UP))<.82 else Vector3.FORWARD
 var forward:=dir.cross(seed).normalized()
 for i in 3:
  var side:=forward.rotated(dir,float(i)*PI/3.)
  for j in 14:
   var u:=float(j)/14.
   var v:=float(j+1)/14.
   var a:=_flame_row(u,dir,side,length,radius,float(i)*2.21)
   var b:=_flame_row(v,dir,side,length,radius,float(i)*2.21)
   for row in [[a[0],Vector2(0.,u)],[b[0],Vector2(0.,v)],[b[1],Vector2(1.,v)],[a[0],Vector2(0.,u)],[b[1],Vector2(1.,v)],[a[1],Vector2(1.,u)]]:
    st.set_uv(row[1])
    st.add_vertex(row[0])
 st.generate_normals()
 var m:=MeshInstance3D.new()
 m.name="FlickeringFlameCones"
 m.set_meta("forge_visual_fx",true)
 m.set_meta("forge_decoration",true)
 m.set_meta("forge_fit_ignore",true)
 m.mesh=st.commit()
 m.material_override=_fire
 m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(m)

func _flame_row(t:float,dir:Vector3,side:Vector3,length:float,radius:float,phase:float) -> Array[Vector3]:
 var p:=dir*t*length+Vector3.UP*.115*t*t+side*.028*t*sin(t*13.+phase)
 var w:=radius*(.11+.89*sin(t*PI))*pow(1.-t,.63)
 return [p-side*w,p+side*w]

func _eruption() -> void:
 _vent=Node3D.new()
 _vent.name="VolcanicVentingPlume"
 _vent.position=Vector3(.961,.284,-.163)
 add_child(_vent)
 _flame_shape(_vent,Vector3(.55,.78,.30).normalized(),.329,.092)

func _floating_rocks() -> void:
 for i in 8:
  var t:=float(i)*2.399963
  var p:=Vector3(.243+cos(t)*.459,.025+sin(t)*.309,.331*cos(t*1.41+.52))
  var n:=Node3D.new()
  n.name="FloatingObsidian"
  add_child(n)
  n.position=p
  var g:=Craft.new()
  var s:=.029+.013*float(i%4)
  var top:=Vector3(s*.43,s*.96,s*.26)
  var base:=Vector3(-s*.41,-s*1.00,-s*.18)
  _facet_spike(g,Vector3.ZERO,top,s,"ObsidianFragments",COAL.lightened(.21))
  _facet_spike(g,Vector3.ZERO,base,s,"ObsidianFragments",COAL)
  g.rod(base.lerp(top,.37)+Vector3(0.,.015,s*.52),top.lerp(base,.39)+Vector3(.017,0.,s*.37),.0028,"EmberFissure",RED,.0018,5)
  g.mount(n,{"EmberFissure":_lava})
  _stones.append(n)
  _stone_origins.append(p)

func _process(dt:float) -> void:
 if not is_instance_valid(_dragon):return
 _age+=dt
 _dragon.rotation.x=sin(_age*1.17)*(.036 if _stage==4 else .069)
 _dragon.rotation.y=sin(_age*.88+.53)*.023
 _headpiece.position=_head_base+Vector3(sin(_age*1.46)*.009,sin(_age*1.77+.28)*.015,0.)
 _headpiece.rotation.z=.073*sin(_age*1.92)
 _headpiece.rotation.y=-.303+.078*sin(_age*1.28)
 for i in _wings.size():
  var sign_z:float=-1. if i==0 else 1.
  _wings[i].rotation.x=sign_z*(.15+(.28 if _stage==4 else .19)*sin(_age*(3.15 if _stage==4 else 1.63)+.16*i))
  _wings[i].rotation.z=.057*sin(_age*1.85+i*.12)
 var cycle:=fposmod(_age+.62,3.8 if _stage==4 else 5.2)
 var blast:=smoothstep(.43,.69,cycle)*(1.-smoothstep(1.38,1.82,cycle))
 _flame.visible=blast>.023 and not _broken
 _flame.scale=Vector3(lerpf(.15,1.,blast),maxf(.04,blast),maxf(.04,blast))
 if is_instance_valid(_vent):
  var v:=fposmod(_age+1.6,5.8)
  var erupt:=smoothstep(.37,.82,v)*(1.-smoothstep(2.12,3.17,v))
  _vent.visible=erupt>.024 and not _broken
  _vent.scale=Vector3.ONE*lerpf(.13,1.,erupt)
 for i in _stones.size():
  var t:float=_age*(.79+.07*i)+i*1.43
  _stones[i].position=_stone_origins[i]+Vector3(cos(t)*.038,sin(t)*.047,sin(t*.68)*.038)
  _stones[i].rotation=Vector3(t*.38,t*.66,t*.19)
