extends RefCounted
## Local +X is the drink's upward axis; the cup face is toward +Z.

const TEA := Color("d28437")
const TOFFEE := Color("ad5622")
const SUGAR := Color("fff1c9")
const CREAM := Color("ffdfa0")
const PEARL := Color("432219")
const GLAZE := Color("f0a04a")
const GREEN := Color("3f9e87")
const S := 20

class HoverDrop extends Node3D:
 var rest := Vector3.ZERO
 var phase := 0.
 var t := 0.
 func _process(dt:float) -> void:
  t+=dt
  position=rest+Vector3(.014*sin(t*2.+phase),.010*cos(t*1.8+phase),.007*sin(t*1.9+phase))

static func build(root:Node3D,level:int) -> void:
 if level<9 or level>18:return
 var model:=Node3D.new()
 model.name={9:"IcedMilkTea",12:"CaramelCreamBoba",15:"BubbleTeaSplash",18:"CaramelFountain"}.get(level,"MilkTea")
 root.add_child(model)
 if level==18:
  _fountain(model)
  return
 var rim:=.779 if level==9 else (.760 if level==12 else .704)
 var z_factor:=.79
 var rad0:=.185 if level<15 else .194
 var rad1:=.319 if level<15 else .326
 _cup(model,.07,rim,rad0,rad1,z_factor,level)
 match level:
  9:
   _lathe(model,"FlatCupLid",Vector3.ZERO,[Vector3(rim-.007,rad1+.034,1),Vector3(rim+.028,rad1+.034,1),Vector3(rim+.078,rad1-.008,1),Vector3(rim+.085,rad1-.023,1)],z_factor,_plastic(.61),true)
   _band(model,"LidBead",rim+.01,rad1+.039,z_factor,.017,.017)
   _straw(model,Vector3(.72,.048,.008),Vector3(1.365,.107,.015),.049)
   for i in 4:
    var f:=float(i)
    _gem(model,"TeaIce",Vector3(.660+sin(f*2.)*.041,.135*cos(f*1.68),.022+.132*sin(f*1.68)),Vector3(.048,.059,.051),Color("ffe0a4").lerp(Color("fff3da"),float(i%2)*.26),.34)
  12:
   _lathe(model,"CreamDome",Vector3.ZERO,[Vector3(rim+.012,.329,1),Vector3(rim+.083,.316,1),Vector3(rim+.150,.277,1),Vector3(rim+.215,.208,1),Vector3(rim+.256,.118,1),Vector3(rim+.274,.046,1)],z_factor,_plastic(.22),false)
   _whip(model,rim+.01)
   _straw(model,Vector3(.955,.062,-.001),Vector3(1.366,.126,-.018),.049)
   for i in 5:
    _drip(model,rim+.04,rad1+.005,z_factor,.094+.075*(.5+.5*sin(i*2.64)),.32+float(i)*.7,TOFFEE.lerp(GLAZE,.52),.036)
  15:
   _splash(model,rim)
   for i in 3:
    _drip(model,rim+.002,rad1+.009,z_factor,.078+.074*(.5+.5*cos(i*1.94)),.56+i*.78,GLAZE,.027)

static func _colored(roughness:float) -> StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 m.albedo_color=Color("c2ac9f")
 m.metallic_specular=.22
 m.roughness=roughness
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 return m

static func _plastic(alpha:float) -> StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=Color(.70,.71,.76,alpha*.84)
 m.metallic_specular=.18
 m.roughness=.29
 m.metallic=.045
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.cull_mode=BaseMaterial3D.CULL_BACK
 return m

static func _gloss(c:Color,r:float=.38) -> StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=c
 m.metallic_specular=.26
 m.roughness=r
 return m

static func _mount(root:Node3D,n:String,m:Mesh,mat:Material) -> MeshInstance3D:
 var node:=MeshInstance3D.new()
 node.name=n
 node.mesh=m
 node.material_override=mat
 root.add_child(node)
 return node

static func _tris(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color,n:Vector3) -> void:
 var no:=(c-a).cross(b-a)
 if no.length_squared()<1e-14:return
 no=no.normalized()
 var order:=[a,b,c]
 if n.dot(no)<0.:
  no=-no
  order=[a,c,b]
 for v in order:
  st.set_normal(no)
  st.set_color(col)
  st.add_vertex(v)

static func _start() -> SurfaceTool:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 return st

static func _ring(p:Vector3,x:float,r:float,phi:float,depth:float) -> Vector3:
 return p+Vector3(x,cos(phi)*r,sin(phi)*r*depth)

static func _lathe(root:Node3D,n:String,p:Vector3,profile:Array,depth:float,mat:Material,close_top:bool=false) -> MeshInstance3D:
 var st:=_start()
 for i in range(profile.size()-1):
  var v:Vector3=profile[i]
  var w:Vector3=profile[i+1]
  for k in S:
   var a:=TAU*float(k)/S
   var b:=TAU*float(k+1)/S
   var v0:=_ring(p,v.x,v.y,a,depth)
   var v1:=_ring(p,v.x,v.y,b,depth)
   var w0:=_ring(p,w.x,w.y,a,depth)
   var w1:=_ring(p,w.x,w.y,b,depth)
   var normal:=Vector3(0.,cos((a+b)*.5),sin((a+b)*.5)/depth)
   var c:=Color.WHITE.darkened(.12*(.5+.5*sin(i*9.+k*7.)))
   _tris(st,v0,w0,w1,c,normal)
   _tris(st,v0,w1,v1,c.darkened(.036),normal)
 if close_top:
  var last:Vector3=profile[profile.size()-1]
  for k in S:
   _tris(st,p+Vector3(last.x,0,0),_ring(p,last.x,last.y,TAU*float(k)/S,depth),_ring(p,last.x,last.y,TAU*float(k+1)/S,depth),Color.WHITE,Vector3.RIGHT)
 return _mount(root,n,st.commit(),mat)

static func _band(root:Node3D,n:String,x:float,rad:float,zf:float,w:float,r:float) -> void:
 _lathe(root,n,Vector3.ZERO,[Vector3(x-w,rad-r,1),Vector3(x-w*.55,rad+r*.36,1),Vector3(x+w*.35,rad+r*.38,1),Vector3(x+w,rad-r*.56,1)],zf,_plastic(.76))

static func _cup(root:Node3D,base:float,rim:float,r0:float,r1:float,zf:float,level:int) -> void:
 var full:=rim-.072 if level==9 else rim-.019
 _liquid(root,base+.018,full,r0-.017,r1-.029,zf,level==9)
 _lathe(root,"TranslucentFacetedCup",Vector3.ZERO,[Vector3(base-.010,r0*.86,1),Vector3(base+.026,r0,1),Vector3(rim-.033,r1,1),Vector3(rim+.006,r1+.004,1)],zf,_plastic(.195))
 _band(root,"CupRolledLip",rim,r1,zf,.020,.019)
 _band(root,"CupRaisedFoot",base+.017,r0*.98,zf,.011,.009)
 if level>9:
  for i in 11:
   var f:=float(i)
   var a:=f*2.397+.32
   var x:=base+.072+.233*pow(f/10.,1.4)
   var rad:=lerpf(r0,r1,(x-base)/(rim-base))-.030
   var rr:=.042+.013*(.5+.5*cos(f*3.4))
   _pearl(root,_ring(Vector3.ZERO,x,rad,a,zf),rr,a)
 for i in 3:
  var phi:=.62+float(i)*1.54
  var a:=_ring(Vector3.ZERO,base+.048,r0+.002,phi,zf)
  var b:=_ring(Vector3.ZERO,rim-.035,r1+.003,phi,zf)
  _tube(root,"CupCatchlight",[a,a.lerp(b,.45),b],[.001,.003,.005],_plastic(.56),5)

static func _liquid(root:Node3D,base:float,top:float,r0:float,r1:float,zf:float,plain:bool) -> void:
 var st:=_start()
 var bounds:=[0.,.17,.33,.46,.56,.65,.77,1.]
 var colors:=[TEA.lightened(.02),TEA,TOFFEE.lerp(TEA,.65),CREAM,CREAM.lerp(GLAZE,.55),TEA,GLAZE]
 for i in range(bounds.size()-1):
  for k in S:
   var a:=TAU*float(k)/S
   var b:=TAU*float(k+1)/S
   var ta:=_wave(bounds[i],a)
   var tb:=_wave(bounds[i],b)
   var ua:=_wave(bounds[i+1],a)
   var ub:=_wave(bounds[i+1],b)
   var v0:=_ring(Vector3.ZERO,lerpf(base,top,ta),lerpf(r0,r1,ta),a,zf)
   var v1:=_ring(Vector3.ZERO,lerpf(base,top,tb),lerpf(r0,r1,tb),b,zf)
   var w0:=_ring(Vector3.ZERO,lerpf(base,top,ua),lerpf(r0,r1,ua),a,zf)
   var w1:=_ring(Vector3.ZERO,lerpf(base,top,ub),lerpf(r0,r1,ub),b,zf)
   var n:=Vector3(0.,cos((a+b)*.5),sin((a+b)*.5)/zf)
   var col:Color=colors[i]
   if plain:col=col.lerp(TEA,.32)
   col=col.lightened(.07*(.5+.5*sin(k*4.23+i*1.77)))
   _tris(st,v0,w0,w1,col,n)
   _tris(st,v0,w1,v1,col.darkened(.039),n)
 for k in S:
  _tris(st,Vector3(top,0,0),_ring(Vector3.ZERO,top,r1,TAU*float(k)/S,zf),_ring(Vector3.ZERO,top,r1,TAU*float(k+1)/S,zf),GLAZE.lightened(.12*(.5+.5*cos(k*2.1))),Vector3.RIGHT)
 _mount(root,"SwirledCaramelAndMilk",st.commit(),_colored(.68))

static func _wave(t:float,a:float) -> float:
 return t+.28*sin(t*PI)*(sin(a+.4)*.57+sin(2.*a-t*3.3)*.38+cos(a*4.6)*.09)

static func _straw(root:Node3D,base:Vector3,tip:Vector3,r:float) -> void:
 var st:=_start()
 var axis:=(tip-base).normalized()
 var u:=axis.cross(Vector3.FORWARD).normalized()
 var v:=axis.cross(u).normalized()
 var angular:=12
 var stripes:=6
 for i in stripes:
  for k in angular:
   var a:=TAU*float(k)/angular
   var b:=TAU*float(k+1)/angular
   var p:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
   for j in 4:
    var k_phi:=a if j<2 else b
    var t:=(float(i)+float(j in [1,2]))/float(stripes)
    var phi:=k_phi+t*TAU*.45
    p[j]=base.lerp(tip,t)+r*(u*cos(phi)+v*sin(phi))
   var n:Vector3=(p[0]-base).slide(axis).normalized()
   var c:=GREEN if (k+(i>>1))%4<2 else Color("ecf1ce")
   _tris(st,p[0],p[1],p[2],c,n)
   _tris(st,p[0],p[2],p[3],c.darkened(.045),n)
 for k in angular:
  var a:=TAU*float(k)/angular+TAU*.45
  var b:=TAU*float(k+1)/angular+TAU*.45
  var va:=u*cos(a)+v*sin(a)
  var vb:=u*cos(b)+v*sin(b)
  _tris(st,tip+va*r,tip+vb*r,tip+vb*r*.65,Color("89b896"),axis)
  _tris(st,tip+va*r,tip+vb*r*.65,tip+va*r*.65,Color("89b896"),axis)
  _tris(st,tip-axis*.018,tip+va*r*.653,tip+vb*r*.653,Color("397764"),axis)
 _mount(root,"JadeStripedStraw",st.commit(),_colored(.51))

static func _gem(root:Node3D,n:String,p:Vector3,sz:Vector3,col:Color,roughness:float=.28) -> MeshInstance3D:
 var b:=SphereMesh.new()
 b.radial_segments=9
 b.rings=4
 b.radius=1.
 b.height=2.
 var obj:=_mount(root,n,b,_gloss(col,roughness))
 obj.position=p
 obj.scale=sz
 obj.rotation=Vector3(.24,.17,.23)
 return obj

static func _pearl(root:Node3D,p:Vector3,r:float,palette:float) -> void:
 var rr:=.5+.5*sin(palette*3.1)
 _gem(root,"TapiocaPearl",p,Vector3(r*1.01,r*.96,r),PEARL.lerp(Color("592c1c"),rr*.55))
 var mark:=p+Vector3(r*.49,-r*.36,r*.73)
 _gem(root,"PearlSpecular",mark,Vector3(r*.23,r*.24,r*.13),Color("fff2d6"),.56)

static func _tube(root:Node3D,n:String,path:Array,radii:Array,mat:Material,sides:int=8,flat:float=1.) -> void:
 var st:=_start()
 var vertices:Array=[]
 for i in path.size():
  var p:Vector3=path[i]
  var f:Vector3=path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]
  f=f.normalized()
  var u:=f.cross(Vector3.FORWARD).normalized()
  if u.length_squared()<.1:u=f.cross(Vector3.UP).normalized()
  var v:=f.cross(u).normalized()
  var rad:float=radii[i]
  var ring:Array=[]
  for k in sides:
   var a:=TAU*float(k)/float(sides)
   ring.append(p+rad*(u*cos(a)+v*sin(a)*flat))
  vertices.append(ring)
 for i in range(path.size()-1):
  var p:Vector3=path[i]
  for k in sides:
   var j:=(k+1)%sides
   var a:Vector3=vertices[i][k]
   var b:Vector3=vertices[i+1][k]
   var c:Vector3=vertices[i+1][j]
   var d:Vector3=vertices[i][j]
   var nrm:Vector3=((a+d)*.5-p)
   _tris(st,a,b,c,Color.WHITE,nrm)
   _tris(st,a,c,d,Color.WHITE.darkened(.09),nrm)
 _mount(root,n,st.commit(),mat)

static func _drip(root:Node3D,top:float,rad:float,zf:float,len:float,phi:float,col:Color,width:float) -> void:
 var p:=[_ring(Vector3.ZERO,top+.012,rad-width*.61,phi,zf),_ring(Vector3.ZERO,top+.003,rad+width*.49,phi,zf),
 _ring(Vector3.ZERO,top-len*.30,rad+width*.65,phi+.028,zf),_ring(Vector3.ZERO,top-len*.76,rad+width*.37,phi+.065,zf),_ring(Vector3.ZERO,top-len*.93,rad+width*.31,phi+.071,zf),_ring(Vector3.ZERO,top-len,rad+width*.29,phi+.085,zf)]
 _tube(root,"CaramelFlow",p,[width*.39,width,width*.76,width*.54,width*.43,.001],_gloss(col,.34),8,.68)

static func _whip(root:Node3D,rim:float) -> void:
 _lathe(root,"WhippedCreamBase",Vector3.ZERO,[Vector3(rim-.013,.296,1),Vector3(rim+.014,.302,1),Vector3(rim+.060,.246,1),Vector3(rim+.111,.205,1),Vector3(rim+.158,.144,1),Vector3(rim+.198,.080,1),Vector3(rim+.230,.026,1)],.74,_gloss(CREAM,.47),true)
 for l in 2:
  var p:Array=[]
  var r:Array=[]
  for i in 39:
   var t:=float(i)/38.
   p.append(_ring(Vector3.ZERO,rim+.028+.204*t+float(l)*.014,.260*(1.-t)+.017,14.6*t+float(l)*.61,.74))
   var thick:=lerpf(.054,.022,t) if l==0 else lerpf(.026,.011,t)
   r.append(thick*minf(1.,maxf(.13,(1.-t)*11.)))
  _tube(root,"SpiraledCream" if l==0 else "CaramelRibbon",p,r,_gloss(SUGAR if l==0 else GLAZE,.36),9,.77)

static func _float(root:Node3D,p:Vector3,phase:float) -> Node3D:
 var n:=HoverDrop.new()
 n.rest=p
 n.position=p
 n.phase=phase
 root.add_child(n)
 return n

static func _splash(root:Node3D,rim:float) -> void:
 var lips:=_start()
 for k in 36:
  var a:=TAU*float(k)/36.
  var b:=TAU*float(k+1)/36.
  var r0:=.279
  var r1:=.343+.053*sin(a*5.+.35)
  var r2:=.343+.053*sin(b*5.+.35)
  var h1:=.087+.035*sin(a*7.)+.020*cos(a*4.+.42)
  var h2:=.087+.035*sin(b*7.)+.020*cos(b*4.+.42)
  var v0:=_ring(Vector3.ZERO,rim-.004,r0,a,.78)
  var v1:=_ring(Vector3.ZERO,rim-.004,r0,b,.78)
  var w0:=_ring(Vector3.ZERO,rim+h1,r1,a,.81)
  var w1:=_ring(Vector3.ZERO,rim+h2,r2,b,.81)
  var col:=CREAM.lerp(GLAZE,.47+.42*sin((a+b)*2.71))
  _tris(lips,v0,w0,w1,col,Vector3.RIGHT)
  _tris(lips,v0,w1,v1,col.darkened(.085),Vector3.RIGHT)
 _mount(root,"LiquidSplashCrown",lips.commit(),_colored(.39))
 for i in 8:
  var f:=float(i)
  var a:=f*TAU/8.+.12
  var h:=.18+.17*(.5+.5*sin(f*3.13+.69))
  var ext:=.44+.052*sin(f*2.17+.12)
  var p:=[_ring(Vector3.ZERO,rim-.006,.233,a,.80),_ring(Vector3.ZERO,rim+.060,.298,a,.80),_ring(Vector3.ZERO,rim+h*.58,ext*.82,a+.11,.79),
   _ring(Vector3.ZERO,rim+h*.93,ext*.97,a+.13,.78),_ring(Vector3.ZERO,rim+h,ext,a+.09,.77)]
  _tube(root,"RisingTeaSplash",p,[.043,.071,.050,.030,.002],_gloss(SUGAR if i%3==0 else GLAZE.lerp(CREAM,.25*float(i%3)),.38),7,.63)
  var pos:=_ring(Vector3.ZERO,rim+h+.062,ext*.973,a+.09,.79)
  var floating:=_float(root,pos,f)
  _gem(floating,"FloatingTeaDrop",Vector3.ZERO,Vector3(.023+.012*(.5+.5*sin(f)),.026,.023),GLAZE.lerp(CREAM,.19*(i%3)),.30)
 for i in 4:
  var f:=float(i)
  var a:=.18+f*1.63
  var pos:=_ring(Vector3.ZERO,rim+.378+.136*(.5+.5*sin(f*2.86)),.346+.045*cos(f*3.),a,.77)
  _pearl(_float(root,pos,1.+f),Vector3.ZERO,.052+.009*sin(f*2.1),a)

static func _fountain(root:Node3D) -> void:
 var depth:=.71
 _lathe(root,"CaramelPedestal",Vector3.ZERO,[Vector3(.033,.057,1),Vector3(.069,.131,1),Vector3(.154,.287,1),Vector3(.205,.341,1)],depth,_gloss(TOFFEE.lerp(GLAZE,.56),.52))
 for i in 3:
  var f:=float(i)
  var base:=.109+f*.326
  var top:=base+.303-f*.015
  var r0:=.176-f*.042
  var r1:=.401-f*.084
  _liquid(root,base+.008,top-.006,r0,r1-.023,depth,false)
  _lathe(root,"FountainBasinGlass",Vector3.ZERO,[Vector3(base,r0,1),Vector3(base+.063,r0+(r1-r0)*.30,1),Vector3(top-.043,r1,1),Vector3(top+.010,r1+.004,1)],depth,_plastic(.38))
  _band(root,"BasinRaisedRim",top,r1,depth,.024,.021)
  if i>0:
   _lathe(root,"CaramelStem",Vector3.ZERO,[Vector3(base-.15,r0*.77,1),Vector3(base+.04,r0*.60,1)],depth,_gloss(TEA))
  for j in 7-i:
   var a:=TAU*float(j)/float(7-i)+f*.38
   _pearl(root,_ring(Vector3.ZERO,top+.033,r1*.68,a,depth),.043+.014*(.5+.5*cos(j*2.4+i)),a)
  for j in 5:
   var a:=f*.48+TAU*float(j)/5.
   var len:=.11+.15*(.5+.5*sin(j*3.2+i*1.83))
   _drip(root,top+.014,r1+.005,depth,len,a,CREAM if j%3!=0 else SUGAR,.051 if i<2 else .044)
 _straw(root,Vector3(1.014,.018,.003),Vector3(1.336,.083,.012),.044)

