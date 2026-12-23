extends RefCounted
## Seed-to-World-Tree: three closed stylized growth meshes. No shared game dependencies.
const LEAF_PALETTE: Array[Color]=[Color("204e24"),Color("326b27"),Color("4c872c"),Color("69a037"),Color("91b84a")]
const BUD_PALETTE: Array[Color]=[Color("3c271d"),Color("5b3922"),Color("754824"),Color("8d592d"),Color("aa743a")]
const SEED_PALETTE: Array[Color]=[Color("176369"),Color("248784"),Color("40a8a0"),Color("70cbbb"),Color("95dcd1")]
const GOLD_PALETTE: Array[Color]=[Color("826329"),Color("ad8833"),Color("bb9746"),Color("d1b559"),Color("e3ca70")]
const VINE_FLOW := """
shader_type spatial;
uniform vec4 green_dark : source_color = vec4(0.19,0.35,0.12,1.);
uniform vec4 green_mid : source_color = vec4(0.39,0.58,0.20,1.);
uniform vec4 young_leaf : source_color = vec4(0.79,0.84,0.40,1.);
uniform float growth_phase = 0.0;
uniform float strand_offset = 0.0;
void fragment(){
 float t=UV.y;
 float a=UV.x*6.28318;
 float stripe=0.5+0.5*cos(a+t*5.0);
 float winding=cos(a*2.0+t*12.0);
 float bud=pow(max(cos(6.28318*(t*2.0-growth_phase*2.0+strand_offset)),0.0),7.0);
 float edge=pow(max(winding,0.0),4.0);
 ALBEDO=mix(green_dark.rgb,green_mid.rgb,0.20+0.54*stripe+0.12*edge);
 ALBEDO=mix(ALBEDO,young_leaf.rgb,bud*(0.18+edge*0.18));
 ROUGHNESS=0.72;
 SPECULAR=0.24;
 EMISSION=young_leaf.rgb*edge*bud*0.035;
}
"""

class Growth extends Node:
 var phase := 0.0
 var elapsed := 0.0
 var seed: Node3D
 var seed_home := Vector3.ZERO
 var materials: Array[ShaderMaterial]=[]
 var buds: Array[Node3D]=[]
 func _process(delta: float) -> void:
  elapsed+=delta
  phase=fposmod(elapsed*.48,1.)
  seed.position=seed_home+Vector3(0.,.034*sin(elapsed*2.7),.012*cos(elapsed*1.13))
  seed.rotation.y=elapsed*.65
  for m: ShaderMaterial in materials:
   m.set_shader_parameter("growth_phase",phase)
  for i in buds.size():
   var t := fposmod(phase+float(i)/3.,1.)
   var sign_value := 1. if i%2==0 else -1.
   var a := TAU*(1.32*t-.14)+(0. if sign_value>0. else PI)
   var envelope:=smoothstep(0.,.13,t)*(1.-smoothstep(.85,1.,t))
   var radius := (.11+.07*exp(-pow((t-.64)/.18,2.)))*envelope
   buds[i].position=Vector3(cos(a)*radius,.044+1.29*t,sin(a)*radius)
   buds[i].rotation.y=-a
   buds[i].scale=Vector3.ONE*(.15+.80*smoothstep(0.,.12,t)*(1.-smoothstep(.82,1.,t)))

static func _mat(emission: Color=Color.BLACK, intensity: float=0.) -> StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.roughness=.72
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 if intensity>0.:
  m.emission_enabled=true
  m.emission=emission
  m.emission_energy_multiplier=intensity
 return m

static func _tri(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,uv0: Vector2,uv1: Vector2,uv2: Vector2,out: Vector3,col: Color) -> void:
 var n: Vector3=(c-a).cross(b-a).normalized()
 if n.dot(out)<0.:
  s.set_normal(-n)
  s.set_color(col)
  s.set_uv(uv0)
  s.add_vertex(a)
  s.set_uv(uv2)
  s.add_vertex(c)
  s.set_uv(uv1)
  s.add_vertex(b)
 else:
  s.set_normal(n)
  s.set_color(col)
  s.set_uv(uv0)
  s.add_vertex(a)
  s.set_uv(uv1)
  s.add_vertex(b)
  s.set_uv(uv2)
  s.add_vertex(c)

static func _mount(root: Node3D, label: String, s: SurfaceTool, mat: Material) -> MeshInstance3D:
 var node:=MeshInstance3D.new()
 node.name=label
 s.index()
 node.mesh=s.commit()
 node.material_override=mat
 root.add_child(node)
 return node

static func _rod(root: Node3D,label: String,points: Array[Vector3],radii: Array[float],pal: Array[Color],material: Material,sides: int=7,flat: float=1.) -> MeshInstance3D:
 var s:=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 var length:=points.size()-1
 var rings: Array[PackedVector3Array]=[]
 for i in points.size():
  var forward: Vector3=(points[mini(i+1,length)]-points[maxi(i-1,0)]).normalized()
  var side:=forward.cross(Vector3.BACK).normalized()
  if side.length_squared()<.12:
   side=forward.cross(Vector3.UP).normalized()
  var depth:=side.cross(forward).normalized()
  var ring:=PackedVector3Array()
  for j in sides+1:
   var theta := TAU*float(j)/sides
   var scale := 1.+.105*cos(theta*3.+i*.72)
   ring.append(points[i]+radii[i]*scale*(side*cos(theta)+depth*sin(theta)*flat))
  rings.append(ring)
 for i in length:
  var v := float(i)/length
  var w := float(i+1)/length
  for j in sides:
   var u := float(j)/sides
   var r := float(j+1)/sides
   var a:=rings[i][j]
   var b:=rings[i][j+1]
   var c:=rings[i+1][j]
   var d:=rings[i+1][j+1]
   var out: Vector3=(a+b)/2.-points[i]
   var color_index:=posmod(j*2+int(floorf(i*.77))+int(i%3),pal.size())
   var tint:=pal[color_index]
   _tri(s,a,c,b,Vector2(u,v),Vector2(u,w),Vector2(r,v),out,tint)
   _tri(s,b,c,d,Vector2(r,v),Vector2(u,w),Vector2(r,w),out,tint.lightened(.048))
 return _mount(root,label,s,material)

static func _leaf_point(a: Vector3,b: Vector3,width: float,t: float,u: float,front: float) -> Vector3:
 var side := Vector3(-(b-a).y,(b-a).x,0.).normalized()
 var shape := pow(maxf(0.,sin(PI*t)),.82)*(1.11-.34*t)
 var arched := a.lerp(b,t)+side*(sin(PI*t)*width*.12)
 var lip:=width*shape*(1.-absf(u))
 var ridge:=.30*lip if front>0. else -.14*lip
 return arched+side*width*shape*u+Vector3(0.,0.,.037*sin(PI*t)+ridge)

static func _leaf(root: Node3D,label: String,a: Vector3,b: Vector3,width: float,material: Material) -> MeshInstance3D:
 var s:=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 const N := 12
 const SECTS: Array[float]=[-1.,-.59,-.24,0.,.29,.66,1.]
 for front: float in [1.,-1.]:
  for i in N:
   var t:=maxf(.004,float(i)/N)
   var v:=minf(.999,float(i+1)/N)
   for j in SECTS.size()-1:
    var p:=_leaf_point(a,b,width,t,SECTS[j],front)
    var q:=_leaf_point(a,b,width,t,SECTS[j+1],front)
    var r:=_leaf_point(a,b,width,v,SECTS[j],front)
    var w:=_leaf_point(a,b,width,v,SECTS[j+1],front)
    var base_index:=mini(4,2+int(j in [2,3])+int(j==3))
    if front<0.:
     base_index=maxi(0,base_index-1)
    var col:=LEAF_PALETTE[base_index].darkened(.12+.10*sin(float(i*2+j)*1.81))
    var out:=Vector3(0.,0.,front)
    _tri(s,p,r,q,Vector2(SECTS[j],t),Vector2(SECTS[j],v),Vector2(SECTS[j+1],t),out,col)
    _tri(s,q,r,w,Vector2(SECTS[j+1],t),Vector2(SECTS[j],v),Vector2(SECTS[j+1],v),out,col.lightened(.05+.031*cos(float(i*2+j)*2.51)))
 return _mount(root,label,s,material)

static func _leaf_vein(root: Node3D,label: String,a: Vector3,b: Vector3,width: float,t0: float,t1: float,u_end: float,vein_width: float,front: float) -> void:
 var p: Array[Vector3]=[]
 var r: Array[float]=[]
 for i in 12:
  var f:=float(i)/11.
  var u:=u_end*(f+.26*sin(PI*f))
  p.append(_leaf_point(a,b,width,lerpf(t0,t1,f),u,front)+Vector3(0.,0.,front*(.0038+vein_width*.11)))
  r.append(.0008+vein_width*pow(1.-f,.69))
 _rod(root,label,p,r,GOLD_PALETTE,_mat(),6,.56)

static func _basal(root: Node3D,scale_factor: float) -> void:
 var m:=_mat()
 for i in 4:
  var direction:=TAU*(.12+i*.25)
  var side:=1. if i%2==0 else -1.
  var reach:=scale_factor*(.238+.028*sin(i*1.9))
  var a:=Vector3(side*.024,.02,.022*cos(direction))
  var b:=Vector3(side*reach,.17+.047*sin(direction),.09*cos(direction))
  var blade:=_leaf(root,"CollarLeaf%d" % (i+1),a,b,.072*scale_factor,m)
  blade.rotation.y=.37*cos(direction)

static func _seed(root: Node3D,label: String,base: Vector3,height: float,radius: float,lit: bool) -> MeshInstance3D:
 var p: Array[Vector3]=[]
 var r: Array[float]=[]
 for i in 11:
  var t:=float(i)/10.
  p.append(base+Vector3(.024*sin(t*PI)*height,.0+height*t,0.))
  r.append(.001+radius*pow(maxf(sin(PI*t),0.),.62)*(1.21-.45*t))
 return _rod(root,label,p,r,SEED_PALETTE,_mat(Color("2ab1a3"),.115 if lit else .014),9,.76)

static func _stage_9(root: Node3D) -> void:
 var a:=Vector3(0.,.026,0.)
 var b:=Vector3(.089,1.36,-.013)
 var width:=.289
 _leaf(root,"VerdantLeafBlade",a,b,width,_mat())
 for f: float in [1.,-1.]:
  _leaf_vein(root,"GoldenMidrib",a,b,width,.022,.94,0.,.012,f)
  for i in 6:
   var t:=.16+float(i)*.107
   for q: float in [-1.,1.]:
    _leaf_vein(root,"GoldSapillary%d" % (i+1),a,b,width,t,t+.121-i*.007,(.87-i*.035)*q,.0068-i*.00052,f)
 _basal(root,.94)

static func _stage_12(root: Node3D) -> void:
 var sh:=Shader.new()
 sh.code=VINE_FLOW
 var growth:=Growth.new()
 growth.name="VineGrowthDriver"
 var seed_mount:=Node3D.new()
 seed_mount.name="LivingVineSeed"
 seed_mount.position=Vector3(0.,.85,.042)
 growth.seed_home=seed_mount.position
 root.add_child(seed_mount)
 growth.seed=seed_mount
 _seed(seed_mount,"WovenTurquoiseSeed",Vector3(0.,-.15,0.),.30,.112,true)
 for i in 2:
  var phase:=float(i)*PI
  var material:=ShaderMaterial.new()
  material.shader=sh
  material.set_shader_parameter("strand_offset",float(i)*.28)
  growth.materials.append(material)
  var p: Array[Vector3]=[]
  var r: Array[float]=[]
  for k in 40:
   var t:=float(k)/39.
   var angle:=TAU*(1.32*t-.14)+phase
   var radius:=(.11+.07*exp(-pow((t-.64)/.18,2.)))*smoothstep(0.,.13,t)*(1.-smoothstep(.85,1.,t))
   p.append(Vector3(cos(angle)*radius,.044+1.29*t,sin(angle)*radius))
   r.append(.0007+(.052+.016*sin(t*PI))*pow(1.-t,.57))
  _rod(root,"TwiningVine%d" % (i+1),p,r,LEAF_PALETTE,material,9)
  for j in 4:
   var k:=10+j*6
   var a:=p[k]
   var side:=1. if a.x>0. else -1.
   var branch:=Vector3(a.x+side*(.115+.032*sin(j*2.12)),a.y+.145-j*.015,a.z-.025)
   _leaf(root,"VineGuardLeaf%d%d" % [i+1,j+1],a,branch,.051-j*.004,_mat())
 for i in 3:
  var node:=Node3D.new()
  node.name="SpiralGrowthBud%d" % (i+1)
  root.add_child(node)
  growth.buds.append(node)
  _leaf(node,"YoungCurl",Vector3(.015,0.,0.),Vector3(.080,.11,.002),.042,_mat(Color("527927"),.055))
 _basal(root,.86)
 root.add_child(growth)

const WOOD_RINGS := 24
const WOOD_FACETS := 22
const WOOD_A := Color("54331f")
const WOOD_B := Color("805032")
const WOOD_C := Color("a96c46")

# Unlike the old two-horn mesh, all rings enclose one stout wooden seed.
# The lower quarter is fitted into the ferrule; the asymmetry is sculpted into the hull.
static func _seed_hull(t: float,a: float) -> Vector3:
 var curve:=pow(maxf(0.,sin(PI*t)),.69)
 var right:=cos(a)
 var front:=sin(a)
 var width:=curve*(.286+.044*sin(PI*(t-.14))-.060*pow(t,2.))
 var depth:=curve*(.137+.050*sin(PI*(t-.16)))
 var off:=-.024*sin(TAU*t)+.011*pow(t,3.)
 var shoulder:=1.+.055*cos(3.*a+4.*t)+.024*sin(7.*a-2.*t)
 var split:=.014*exp(-pow((t-.85)/.13,2.))*sin(a*3.+t*8.)
 var lobe_t:=clampf((t-.095)/.435,0.,1.)
 var lobe:=.130*pow(maxf(0.,sin(PI*pow(lobe_t,.83))),.72)*pow(maxf(0.,cos(a-.45)),6.)
 var hollow:=.014*exp(-pow((t-.49)/.064,2.))*pow(maxf(0.,cos(a-.43)),8.)
 return Vector3(off+right*width*shoulder+lobe-hollow,-.009+1.333*t+split*curve,front*depth*shoulder+.023*sin(PI*t)*cos(a+.77)+.19*lobe)

static func _hull_contact(t: float,angle: float,lift: float=.003) -> Vector3:
 # The same triangles as the wooden hull, so all seams touch even at edge-on view.
 var ft:=clampf(t,0.,1.)*WOOD_RINGS
 var fa:=fposmod(angle,TAU)/TAU*WOOD_FACETS
 var ti:=mini(int(ft),WOOD_RINGS-1)
 var ai:=int(fa)
 var y:=ft-ti
 var x:=fa-ai
 var h0:=float(ti)/WOOD_RINGS
 var h1:=float(ti+1)/WOOD_RINGS
 var a0:=TAU*ai/WOOD_FACETS
 var a1:=TAU*(ai+1)/WOOD_FACETS
 var p:=_seed_hull(h0,a0)
 var q:=_seed_hull(h0,a1)
 var r:=_seed_hull(h1,a0)
 var s:=_seed_hull(h1,a1)
 var contact:=p+(q-p)*x+(r-p)*y if x+y<=1. else s+(q-s)*(1.-y)+(r-s)*(1.-x)
 return contact+Vector3(cos(angle),0.,sin(angle))*lift

static func _wood_hull(root: Node3D) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in WOOD_RINGS:
  var t0:=float(i)/WOOD_RINGS
  var t1:=float(i+1)/WOOD_RINGS
  for j in WOOD_FACETS:
   var a0:=TAU*j/WOOD_FACETS
   var a1:=TAU*(j+1)/WOOD_FACETS
   var a:=(a0+a1)*.5
   var p:=_seed_hull(t0,a0)
   var q:=_seed_hull(t0,a1)
   var r:=_seed_hull(t1,a0)
   var w:=_seed_hull(t1,a1)
   var bend:=.18*sin((t0+.10)*TAU)+.046*sin(t0*TAU*2.)
   var grain:=.5+.5*cos(a*4.+bend)
   var rim:=.5+.5*sin(a-.52)
   var pigment:=WOOD_A.lerp(WOOD_B,.46+.28*rim+.18*grain).lerp(WOOD_C,.036+.070*grain)
   var out:=Vector3(cos(a),0.,sin(a))
   if i>0:_tri(st,p,r,q,Vector2(a0,t0),Vector2(a0,t1),Vector2(a1,t0),out,pigment)
   if i<WOOD_RINGS-1:_tri(st,q,r,w,Vector2(a1,t0),Vector2(a0,t1),Vector2(a1,t1),out,pigment.lightened(.023))
 var mat:=_mat()
 mat.roughness=.77
 _mount(root,"SolidHeartwoodSeedBud",st,mat)

static func _vein_center(t: float) -> float:
 return PI*.50+.17*sin(t*TAU*1.33)+.07*cos(t*8.)

static func _flush_inlay(root: Node3D,label: String,controls: Array[Vector2],width: float,col: Color,material: Material,fade_tip: bool=true,lift:float=.003) -> void:
 # Parameter pair is (height fraction, angle). Ribbon is embedded into both front and back.
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 38:
  var points := PackedVector3Array()
  var angles := PackedFloat32Array()
  for end in 2:
   var u:=float(i+end)/38.
   var p0:=controls[0].lerp(controls[1],u)
   var p1:=controls[1].lerp(controls[2],u)
   var mid:=p0.lerp(p1,u)
   var taper:=.22+.78*pow(maxf(0.,1.-u),.59) if fade_tip else .25+.75*sin(PI*u)
   var s:=width*taper
   points.append(_hull_contact(mid.x,mid.y-s,lift))
   points.append(_hull_contact(mid.x,mid.y+s,lift))
   angles.append(mid.y)
  var out:=Vector3(cos(angles[0]),0.,sin(angles[0]))
  _tri(st,points[0],points[2],points[1],Vector2.ZERO,Vector2.UP,Vector2.RIGHT,out,col)
  _tri(st,points[1],points[2],points[3],Vector2.RIGHT,Vector2.UP,Vector2.ONE,out,col)
 _mount(root,label,st,material)

static func _seed_veins(root: Node3D) -> void:
 var sap:=_mat(Color("218574"),.14)
 sap.roughness=.60
 var inc:=_mat()
 inc.roughness=.82
 var tint:=Color("5da88c")
 var dark:=Color("3f5937")
 for side in 2:
  var rotate_angle:=PI*side
  var st:=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var mark:=Node3D.new()
  if side==0:
   mark.name="WTLifePathCleftSap"
   root.add_child(mark)
  for i in 48:
   var t0:=.065+.863*float(i)/48.
   var t1:=.065+.863*float(i+1)/48.
   var a0:=_vein_center(t0)+rotate_angle
   var a1:=_vein_center(t1)+rotate_angle
   var w0:=lerpf(.054,.010,smoothstep(.17,.93,t0))
   var w1:=lerpf(.054,.010,smoothstep(.17,.93,t1))
   var p:=_hull_contact(t0,a0-w0,.004)
   var q:=_hull_contact(t0,a0+w0,.004)
   var r:=_hull_contact(t1,a1-w1,.004)
   var s:=_hull_contact(t1,a1+w1,.004)
   var out:=Vector3(cos(a0),0.,sin(a0))
   var color:=tint.lerp(Color("86c6ab"),.42+.33*sin(t0*TAU*.82))
   _tri(st,p,r,q,Vector2.ZERO,Vector2.UP,Vector2.RIGHT,out,color)
   _tri(st,q,r,s,Vector2.RIGHT,Vector2.UP,Vector2.ONE,out,color.lightened(.025))
   if side==0 and i%3==0:
    var pin:=Node3D.new()
    pin.name="WTLifeP_%02d" % int(i/3.)
    pin.position=_hull_contact(t0,a0,.008)
    mark.add_child(pin)
  if side>0:mark.free()
  _mount(root,"InsetLifeTaproot"+("Front" if side==0 else "Back"),st,sap)
  for limb in 7:
   var wing:=1. if limb%2==0 else -1.
   var start:=.20+limb*.082
   var finish:=start+.115+.041*cos(limb*1.32)
   var angle:=_vein_center(start)+rotate_angle
   var turn:=.48+.25*absf(sin(limb*1.62))
   var path: Array[Vector2]=[Vector2(start,angle),Vector2(start+.019,angle+wing*turn*.76),Vector2(finish,angle+wing*turn)]
   var secondary: Array[Vector2]=[path[0].lerp(path[1],.56).lerp(path[1].lerp(path[2],.56),.56),Vector2(start+.057,angle+wing*turn*1.04),Vector2(finish+.027,angle+wing*turn*1.22)]
   _flush_inlay(root,"IncisedTaprootFork%d%d"%[side,limb],path,.086,dark,inc,true,.002)
   _flush_inlay(root,"LiveTaprootFork%d%d"%[side,limb],path,.048,tint,sap,true,.005)
   if limb<5:_flush_inlay(root,"FineSapTwig%d%d"%[side,limb],secondary,.024,Color("73b997"),sap,true,.005)
 var lobe_grain: Array[Vector2]=[Vector2(.112,.55),Vector2(.319,.91),Vector2(.523,.36)]
 _flush_inlay(root,"SideBudJoiningGrain",lobe_grain,.067,WOOD_A.lerp(WOOD_B,.20),inc,false,.003)
 for j in 4:
  var x:=.40+float(j)*1.44
  var start:=.081+.024*sin(j*2.3)
  var finish:=.86+.041*cos(j*2.4)
  var grain: Array[Vector2]=[Vector2(start,x+.051),Vector2(.43,x+.277),Vector2(finish,x-.119)]
  _flush_inlay(root,"SubtleLongGrain%d"%j,grain,.041,WOOD_A.lerp(WOOD_B,.45),inc,false,.0015)

static func _seed_collar(root: Node3D) -> void:
 var leaf:=_mat()
 var petals: Array[PackedVector3Array]=[
  PackedVector3Array([Vector3(-.024,.024,.039),Vector3(-.292,.174,.042)]),
  PackedVector3Array([Vector3(-.044,.035,.027),Vector3(-.327,.287,-.045)]),
  PackedVector3Array([Vector3(-.073,.06,-.052),Vector3(-.234,.332,-.082)]),
  PackedVector3Array([Vector3(.093,.16,-.019),Vector3(.352,.418,-.031)]),
  PackedVector3Array([Vector3(.065,.051,.047),Vector3(.365,.223,.028)]),
  PackedVector3Array([Vector3(.021,.021,.067),Vector3(.264,.147,.102)]),
  PackedVector3Array([Vector3(.018,.037,-.008),Vector3(.186,.294,-.088)])]
 for i in petals.size():
  var width:=.078 if i==3 or i==4 else .061
  _leaf(root,"SeedBudClusterLeaf%d"%i,petals[i][0],petals[i][1],width,leaf)

static func _stage_15(root: Node3D) -> void:
 _wood_hull(root)
 _seed_veins(root)
 _seed_collar(root)

static func build(root: Node3D,level: int) -> void:
 match level:
  9: _stage_9(root)
  12: _stage_12(root)
  15: _stage_15(root)
