
extends RefCounted
## Festive head models (+9..+18). All geometry is local; +X is the hilt-to-tip axis.

const Craft := preload("res://scripts/mesh_craft.gd")
const Ghosts := preload("res://scripts/forge_pumpkin_ghosts.gd")
const FACE: float = .59
const AMBER := Color("df6118")
const HONEY := Color("ffc46b")
const DARK_GREEN := Color("526131")
const GREEN := Color("89874d")
const MINT := Color("78cca3")
const INK := Color("223a45")
const WITCH := Color("482748")

static func build(root: Node3D,stage: int,broken: bool=false) -> void:
 if stage<0 or stage>3:return
 var head:=Node3D.new()
 head.name=["HarvestPumpkin","CarvedLantern","MintGhostLantern","TrickOrTreatStack"][stage]
 root.add_child(head)
 var seed:=Craft.new()
 match stage:
  0:
   _gourd(head,"EarlyPumpkinShell",Vector3(-.124,0.,0.),Vector3(.290,.256,.328),-1,Color("dc5814"))
   _stem(seed,Vector3(.153,0.,0.),.87)
  1:
   _gourd(head,"RecessedJackLantern",Vector3(-.091,0.,0.),Vector3(.323,.365,.438),0,Color("d9611b"),1.,true)
   _stem(seed,Vector3(.172,0.,0.),.83)
  2:
   _gourd(head,"OpenLanternPot",Vector3(-.018,0.,0.),Vector3(.402,.315,.386),-1,Color("df6419"),.592)
   if broken:
    _lid(head,Vector3(.704,.056,.058),true)
   else:
    var caster:=ghost(head,Vector3(.276,.035,.037),1.,0.,false)
    _lid(caster,Vector3(.275,.027,.003),false)
   _vine(seed,Vector3(.122,-.020,.290),.71)
  3:
   _gourd(head,"GrinningBottomLantern",Vector3(-.123,0.,0.),Vector3(.289,.289,.342),3,Color("d95316"))
   _gourd(head,"AngryMiddleLantern",Vector3(.311,.012,-.018),Vector3(.241,.236,.278),1,Color("eb7720"))
   _gourd(head,"MischiefCrownLantern",Vector3(.666,.019,.012),Vector3(.193,.175,.206),2,Color("dc631b"))
   _hat(seed,Vector3(.838,.022,.020))
   if not broken:
    ghost(head,Vector3(.227,.051,-.461),.414,1.)
    ghost(head,Vector3(.501,.038,.418),.383,2.3)
   _vine(seed,Vector3(.018,.025,.270),.82)
 seed.mount(head)

static func _p(q: Vector2,center: Vector3,r: Vector3,depth: float,face_fit: bool=false,sample: bool=false) -> Vector3:
 if sample:return _sample_p(q,center,r,depth)
 var t:=q.x
 var a:=q.y
 var radial:=pow(maxf(.013,1.-pow(t*2.-1.,2.)),.392)
 var channel:=pow(.5+.5*cos(a*9.+(t-.5)*.29),.53)
 var ridge:=.774+.286*channel+.028*sin(a*3.+.33)+.009*cos(a*17.-t*7.)
 if face_fit:
  var angle:=absf(wrapf(a-FACE,-PI,PI))
  ridge=lerpf(ridge,.994,(1.-smoothstep(.65,1.39,angle))*.67)
 var mark:=radial*ridge*depth
 return center+Vector3(r.x*(t*2.-1.),r.y*cos(a)*mark,r.z*sin(a)*mark)

static func _mask(q: Vector2,id: int,sample: bool=false) -> float:
 var a:=wrapf(q.y-FACE,-PI,PI)
 var t:=q.x
 var v:=absf(a)
 if v>1.28:return .4
 if id==0:
  # Scale each aperture around its own center; all shell and bevel vertices
  # remain on the same 10-lobe rind surface.
  var ev:=.49+(v-.49)/.84 if sample else v
  var et:=.668+(t-.668)/.85 if sample else t
  var nt:=.503+(t-.503)/.83 if sample else t
  var nv:=v/.83 if sample else v
  var gv:=v/.87 if sample else v
  var gt:=.296+(t-.296)/.84 if sample else t
  var eyes:=maxf(maxf(.584-et,et-(.820-.57*absf(ev-.49))),ev-1.08)
  var nose:=maxf(.460-nt,nt-(.580-.69*nv))
  var smile_floor:=.199+gv*gv*.168
  var smile_ceil:=.368+gv*gv*.094
  var teeth_top:=.059 if absf(gv-.236)<.080 or absf(gv-.675)<.065 else 0.
  var teeth_bottom:=.037 if gv<.095 or absf(gv-.478)<.071 else 0.
  var grin:=maxf(gv-.994,maxf(smile_floor+teeth_bottom-gt,gt-(smile_ceil-teeth_top)))
  return minf(eyes,minf(nose,grin))
 if id==1:
  var eyebrow:=.631+.285*(v-.34)
  var eyes:=maxf(absf(v-.453)-.307,maxf(.526+.26*(v-.33)-t,t-eyebrow))
  var teeth:=1.-absf(fposmod((a+.81)*3.78,1.)*2.-1.)
  var lower:=.234+.107*v*v+.041*teeth+.013*sin(a*8.)
  var upper:=.431-.052*v*v-.051*teeth+.023*sin(a*6.)
  return minf(eyes,maxf(absf(a+.034)-.832,maxf(lower-t,t-upper)))
 if id==2:
  var eye_arc:=.665-.092*pow(absf(v-.452)/.234,1.63)
  var eye_thickness:=.040*(1.-pow(clampf(absf(v-.452)/.242,0.,1.),1.67))
  var eyes:=maxf(absf(v-.452)-.240,absf(t-eye_arc)-eye_thickness)
  var side:=absf(a+.051)
  var lower:=.236+.176*side*side+.024*a
  var upper:=.429+.073*side*side+.037*a
  var tooth:=.077 if a>.138 and a<.284 else 0.
  return minf(eyes,maxf(side-.871,maxf(lower-t,t-(upper-tooth))))
 var eye_crown:=.709-.115*pow(absf(v-.468)/.300,1.72)
 var thickness:=.056*(1.-pow(clampf(absf(v-.468)/.319,0.,1.),1.72))
 var lids:=maxf(absf(v-.468)-.318,absf(t-eye_crown)-thickness)
 var lower:=.177+.245*v*v
 var hanging_tooth:=.077 if absf(a+.260)<.088 else (.061 if absf(a-.240)<.076 else 0.)
 var upper:=.397+.089*v*v-hanging_tooth
 return minf(lids,maxf(v-1.017,maxf(lower-t,t-upper)))

static func _sloped(t: float,a: float,top: float) -> Vector2:
 var lay:=smoothstep(top-.30,top,t)*cos(a-FACE)*.116 if top<.999 else 0.
 return Vector2(t-lay,a)

static func _gourd(root: Node3D,id: String,p: Vector3,r: Vector3,face: int,color: Color,top: float=1.,sample: bool=false) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 var edge:=SurfaceTool.new()
 edge.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ember:=SurfaceTool.new()
 ember.begin(Mesh.PRIMITIVE_TRIANGLES)
 var axial:=27 if face==-1 else 44
 var around:=54 if face==-1 else 87
 for i in range(axial):
  var t:=lerpf(.0008,top,float(i)/axial)
  var u:=lerpf(.0008,top,float(i+1)/axial)
  for j in range(around):
   var a:=float(j)*TAU/around
   var b:=float(j+1)*TAU/around
   var q:=_sloped(t,a,top)
   var v:=_sloped(u,a,top)
   var w:=_sloped(u,b,top)
   var z:=_sloped(t,b,top)
   _skin_tri(st,edge,ember,[q,v,w],p,r,face,color,sample)
   _skin_tri(st,edge,ember,[q,w,z],p,r,face,color,sample)
 var bottom:=p-Vector3(r.x*.821 if sample else r.x,0.,0.)
 for j in range(around):
  var a:=float(j)*TAU/around
  var b:=float(j+1)*TAU/around
  _tri(st,bottom,_p(Vector2(.0008,a),p,r,1.,false,sample),_p(Vector2(.0008,b),p,r,1.,false,sample),Vector3.LEFT,color.darkened(.19))
  if top>=.999:
   var pole:=p+Vector3(r.x*.821 if sample else r.x,0.,0.)
   _tri(st,pole,_p(Vector2(1.,a),p,r,1.,false,sample),_p(Vector2(1.,b),p,r,1.,false,sample),Vector3.RIGHT,color.darkened(.12))
  else:
   var oa:=_p(_sloped(top,a,top),p,r,1.)
   var ob:=_p(_sloped(top,b,top),p,r,1.)
   var ia:=_p(_sloped(top,a,top),p,r,.79)
   var ib:=_p(_sloped(top,b,top),p,r,.79)
   var da:=_p(_sloped(top-.13,a,top),p,r,.76)
   var db:=_p(_sloped(top-.13,b,top),p,r,.76)
   var ba:=_p(Vector2(top-.27,a),p,r,.61)
   var bb:=_p(Vector2(top-.27,b),p,r,.61)
   _tri(edge,oa,ob,ia,Vector3.RIGHT,Color("ffb85b"))
   _tri(edge,ia,ob,ib,Vector3.RIGHT,Color("ffc879"))
   _tri(edge,ia,ib,da,Vector3.RIGHT,Color("b75822"))
   _tri(edge,da,ib,db,Vector3.RIGHT,Color("b75822"))
   _tri(edge,da,db,ba,Vector3.RIGHT,Color("8e3e20"))
   _tri(edge,ba,db,bb,Vector3.RIGHT,Color("8e3e20"))
   _tri(edge,ba,bb,p+Vector3(r.x*(2.*(top-.30)-1.),0.,0.),Vector3.RIGHT,Color("64291c"))
 st.generate_normals()
 st.index()
 var skin:=_mat(Color.WHITE,.82)
 skin.vertex_color_use_as_albedo=true
 skin.vertex_color_is_srgb=true
 _mount(root,id,st.commit(),skin)
 if face<0 and top>=.999:return
 edge.generate_normals()
 edge.index()
 var wall:=_mat(Color.WHITE,.72)
 wall.vertex_color_use_as_albedo=true
 wall.vertex_color_is_srgb=true
 wall.cull_mode=BaseMaterial3D.CULL_DISABLED
 wall.emission_enabled=true
 wall.emission=Color("914018")
 wall.emission_energy_multiplier=.18
 _mount(root,id+"CutWall",edge.commit(),wall)
 if face>=0:
  # Inner patches follow the exact UV outlines of each face opening with
  # a connected dark bevel. No sphere or z-fighting face planes.
  ember.generate_normals()
  ember.index()
  var flame:=_mount(root,id+"CandleCore",ember.commit(),_flame(p.x+r.x*(-.073 if face==1 else .054) if face>=1 else 100.))
  flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _skin_tri(st: SurfaceTool,edge: SurfaceTool,ember: SurfaceTool,q: Array[Vector2],p: Vector3,r: Vector3,face: int,c: Color,sample: bool=false) -> void:
 var a_avg:=(q[0].y+q[1].y+q[2].y)/3.
 var t_avg:=(q[0].x+q[1].x+q[2].x)/3.
 var hue:=.097*cos(a_avg*(10. if sample else 9.))+.023*sin(a_avg*4.+t_avg*28.)+.019*cos(t_avg*28.-a_avg*10.)
 var shadow:=smoothstep(-.101,-.013,hue)
 var tint:=c.lerp(Color("96370f"),.49*(1.-shadow)).lightened(maxf(0.,hue+.044*sin(t_avg*PI)))
 var outward:=Vector3(0.,cos(a_avg),sin(a_avg))
 if sample:
  var profile_tangent:=_sample_profile(clampf(t_avg+.001,0.,1.))-_sample_profile(clampf(t_avg-.001,0.,1.))
  outward=Vector3(-profile_tangent.y,cos(a_avg)*profile_tangent.x,sin(a_avg)*profile_tangent.x)
 if face<0:
  _tri(st,_p(q[0],p,r,1.),_p(q[1],p,r,1.),_p(q[2],p,r,1.),outward,tint)
  return
 var kept:Array[Vector2]=[]
 var opened:Array[Vector2]=[]
 var cuts:Array[Vector2]=[]
 var values:Array[float]=[_mask(q[0],face,sample),_mask(q[1],face,sample),_mask(q[2],face,sample)]
 for j in 3:
  var k:=(j+1)%3
  if values[j]>=0.:kept.append(q[j])
  else:opened.append(q[j])
  if (values[j]>=0.)!=(values[k]>=0.):
   var cross_uv:=q[j].lerp(q[k],values[j]/(values[j]-values[k]))
   kept.append(cross_uv)
   opened.append(cross_uv)
   cuts.append(cross_uv)
 if kept.size()>=3:
  for j in range(1,kept.size()-1):
   _tri(st,_p(kept[0],p,r,1.,true,sample),_p(kept[j],p,r,1.,true,sample),_p(kept[j+1],p,r,1.,true,sample),outward,tint)
 if opened.size()>=3:
  for j in range(1,opened.size()-1):
   _tri(ember,_p(opened[0],p,r,.954,true,sample),_p(opened[j],p,r,.954,true,sample),_p(opened[j+1],p,r,.954,true,sample),outward,Color("ffb827"))
 if cuts.size()==2:
  var a:=_p(cuts[0],p,r,1.,true,sample)
  var b:=_p(cuts[1],p,r,1.,true,sample)
  var d:=_p(cuts[0],p,r,.954,true,sample)
  var e:=_p(cuts[1],p,r,.954,true,sample)
  var n:=(b-a).cross(d-a).normalized()
  _tri(edge,a,b,d,n,Color("a44e1d"))
  _tri(edge,b,e,d,n,Color("a44e1d"))

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,hint: Vector3,color: Color) -> void:
 var normal:=(c-a).cross(b-a)
 if normal.length_squared()<.00000000001:return
 var pts:Array=[a,b,c] if normal.dot(hint)>0. else [a,c,b]
 for x in pts:
  st.set_color(color)
  st.add_vertex(x)

static func _mount(p: Node3D,id: String,mesh: Mesh,mat: Material) -> MeshInstance3D:
 var m:=MeshInstance3D.new()
 m.name=id
 m.mesh=mesh
 m.material_override=mat
 p.add_child(m)
 return m

static func _mat(c: Color,roughness: float) -> StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=c
 m.roughness=roughness
 return m

static func _flame(eye_floor: float=100.) -> ShaderMaterial:
 var out:=ShaderMaterial.new()
 var s:=Shader.new()


 s.code="""shader_type spatial;
 render_mode unshaded, cull_disabled;
 uniform float eye_floor=100.;
 varying vec3 local_position;
 void vertex(){local_position=VERTEX;}
 void fragment(){
  float slow=sin(TIME*5.1+local_position.x*12.2+local_position.z*4.8);
  float lift=sin(TIME*8.2+local_position.z*6.9);
  float ripple=sin(TIME*13.8+local_position.x*4.3-local_position.z*15.7);
  float heat=clamp(.56+.125*slow+.079*lift+.056*ripple,.24,.85);
  ALBEDO=mix(vec3(.40,.076,.007),vec3(1.,.55,.102),heat);
  EMISSION=vec3(1.,.29,.025)*heat*.34;
  float brown_socket=step(eye_floor,local_position.x);
  ALBEDO=mix(ALBEDO,vec3(.168,.052,.018)*(0.76+heat*.17),brown_socket);
  EMISSION*=1.-brown_socket;
 }"""
 out.shader=s
 out.set_shader_parameter("eye_floor",eye_floor)
 return out

static func _stem(c: RefCounted,p: Vector3,s: float) -> void:
 var stops:Array[Vector3]=[Vector3(-.022,-.003,-.008),Vector3(.010,.003,.001),
  Vector3(.047,.007,.018),Vector3(.082,.010,.055),Vector3(.116,.013,.080),
  Vector3(.151,.022,.084),Vector3(.177,.028,.058),Vector3(.182,.031,.027),
  Vector3(.164,.032,.008),Vector3(.139,.031,.013),Vector3(.128,.028,.034),
  Vector3(.138,.023,.053),Vector3(.151,.021,.053)]
 var sweep:Array[PackedVector3Array]=[]
 var centers:=PackedVector3Array()
 var turns:=12
 for i in range(stops.size()-1):
  var a:=stops[maxi(0,i-1)]
  var b:=stops[i]
  var d:=stops[i+1]
  var e:=stops[mini(i+2,stops.size()-1)]
  for j in range(3):
   var t:=float(j)/3.
   var u:=t*t
   var v:=u*t
   var loc:=.5*((2.*b)+(-a+d)*t+(2.*a-5.*b+4.*d-e)*u+(-a+3.*b-3.*d+e)*v)
   centers.append(p+loc*s)
 centers.append(p+stops[-1]*s)
 for i in range(centers.size()):
  var tangent:=(centers[mini(centers.size()-1,i+1)]-centers[maxi(0,i-1)]).normalized()
  var wing:=tangent.cross(Vector3.UP).normalized()
  var normal:=wing.cross(tangent)
  var u:=float(i)/(centers.size()-1)
  var rad:=lerpf(.042,.0025,pow(u,.56))*s
  var ring:=PackedVector3Array()
  for j in turns:
   var theta:=float(j)*TAU/turns
   var ribs:=1.+.087*cos(theta*5.+u*.42)
   ring.append(centers[i]+(normal*cos(theta)+wing*sin(theta))*rad*ribs)
  sweep.append(ring)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(0)
 for i in range(sweep.size()-1):
  for j in turns:
   var k:=(j+1)%turns
   var a:=sweep[i][j]
   var b:=sweep[i+1][j]
   var d:=sweep[i][k]
   var e:=sweep[i+1][k]
   var f:=((a+d)*.5-centers[i]).normalized()
   _tri(st,a,b,e,f,DARK_GREEN)
   _tri(st,a,e,d,f,DARK_GREEN)
 for i in [0,sweep.size()-1]:
  var d:=centers[i]-centers[1 if i==0 else i-1]
  for j in turns:
   _tri(st,centers[i],sweep[i][j],sweep[i][(j+1)%turns],d,DARK_GREEN)
 st.index()
 st.generate_normals()
 c.add(st.commit(),Transform3D.IDENTITY,"NaturallyCurledStem",Color("68723c"))
 for j in 3:
  var h:=float(j)*TAU/3.
  c.rod(p+Vector3(-.014,cos(h)*.035,sin(h)*.035)*s,p+Vector3(.025,cos(h)*.022+.004,sin(h)*.022+.009)*s,.0033*s,"StemCollarFibers",GREEN,.0017*s,5)

static func _vine(c: RefCounted,p: Vector3,s: float) -> void:
 var points:Array[Vector3]=[p,p+Vector3(-.065,.005,.020)*s,p+Vector3(-.139,.011,.006)*s,p+Vector3(-.185,.022,-.009)*s,p+Vector3(-.206,.029,.024)*s,p+Vector3(-.182,.027,.042)*s]
 for i in range(points.size()-1):
  c.rod(points[i],points[i+1],(.013-float(i)*.0017)*s,"GreenTrailingVine",DARK_GREEN,.006*s,8)
 c.leaf(points[2],points[2]+Vector3(.004,.037,.017)*s,points[2]+Vector3(.007,.055,.077)*s,.031*s,"PumpkinLeaf",GREEN)
 c.leaf(points[0],points[0]+Vector3(.038,.018,.009)*s,points[0]+Vector3(.088,.034,-.017)*s,.026*s,"PumpkinLeaf",GREEN)

static func _lid(root: Node3D,p: Vector3,broken: bool) -> void:
 var lid:=Node3D.new()
 lid.name="RaisedCarvedLid"
 root.add_child(lid)
 lid.position=p
 lid.rotation.y=-.26 if not broken else -.49
 lid.rotation.z=.44
 _gourd(lid,"LobedPumpkinCrown",Vector3.ZERO,Vector3(.066,.236,.275),-1,AMBER)
 var c:=Craft.new()
 _stem(c,Vector3(.054,.014,0.),.58)
 c.mount(lid)


static func ghost(root: Node3D,p: Vector3,s: float,phase: float,sleeves: bool=true) -> Node3D:
 return Ghosts.build(root,p,s,phase,not sleeves)

static func _hat(c: RefCounted,p: Vector3) -> void:
 c.rod(p-Vector3.RIGHT*.024,p+Vector3.RIGHT*.008,.326,"FloppyHatBrim",WITCH,.297,20)
 var points:Array[Vector3]=[
  Vector3(.001,0.,0.),Vector3(.024,.005,.005),Vector3(.053,.010,.014),
  Vector3(.072,.014,.023),Vector3(.126,.024,.045),Vector3(.185,.035,.086),
  Vector3(.225,.041,.144),Vector3(.219,.030,.197),Vector3(.186,.016,.237),Vector3(.144,.001,.257)]
 var radii:Array[float]=[.193,.180,.159,.149,.113,.081,.056,.038,.019,.003]
 var sides:=18
 var rings:Array[PackedVector3Array]=[]
 for i in points.size():
  var ring:=PackedVector3Array()
  var tangent:=Vector3.RIGHT if i<4 else (points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
  var u:=tangent.cross(Vector3.UP).normalized()
  var v:=u.cross(tangent).normalized()
  for j in sides:
   var a:=float(j)*TAU/sides
   var irregular:=1.+.044*cos(a*5.+float(i)*.29)+.024*sin(a*3.-float(i)*.43)
   ring.append(p+points[i]+(u*sin(a)+v*cos(a))*radii[i]*irregular)
  rings.append(ring)
 for mark in [0,1]:
  var top:=SurfaceTool.new()
  top.begin(Mesh.PRIMITIVE_TRIANGLES)
  top.set_smooth_group(0)
  for i in range(rings.size()-1):
   if (i in [1,2])!=(mark==1):continue
   for j in sides:
    var k:=(j+1)%sides
    var a:=rings[i][j]
    var b:=rings[i+1][j]
    var d:=rings[i][k]
    var e:=rings[i+1][k]
    var f:=(a+d)*.5-(p+points[i])
    _tri(top,a,b,e,f,Color.WHITE)
    _tri(top,a,e,d,f,Color.WHITE)
  if mark==0:
   for i in [0,rings.size()-1]:
    var axis:=points[i]-points[1 if i==0 else i-1]
    for j in sides:_tri(top,p+points[i],rings[i][j],rings[i][(j+1)%sides],axis,Color.WHITE)
  top.index()
  top.generate_normals()
  c.add(top.commit(),Transform3D.IDENTITY,"TiltedWitchCrown" if mark==0 else "OrangeVelvetHatBand",WITCH if mark==0 else Color("d16621"))
 c.box(p+Vector3(.047,.128,.134),Vector3(.074,.067,.061),"HatBuckle",HONEY)
 c.box(p+Vector3(.046,.156,.153),Vector3(.039,.029,.032),"HatBuckleInset",WITCH)

# +12 approval sample only. Each ring is defined as axial height and inflated
# radial shape. The two end sections turn back inward toward the stem pit.
const SAMPLE_RIND: Array[Vector3]=[
 Vector3(0.,-.821,.003),Vector3(.017,-.841,.132),Vector3(.036,-.908,.244),
 Vector3(.058,-.972,.361),Vector3(.091,-1.,.499),Vector3(.135,-.941,.650),
 Vector3(.186,-.834,.772),Vector3(.242,-.684,.871),Vector3(.312,-.492,.943),
 Vector3(.396,-.270,.986),Vector3(.5,.0,1.),Vector3(.604,.270,.986),
 Vector3(.688,.492,.943),Vector3(.758,.684,.871),Vector3(.814,.834,.772),
 Vector3(.865,.941,.650),Vector3(.909,1.,.499),Vector3(.942,.972,.361),
 Vector3(.964,.908,.244),Vector3(.983,.841,.132),Vector3(1.,.821,.003)
]
static func _sample_profile(t: float) -> Vector2:
 for i in range(1,SAMPLE_RIND.size()):
  var from:=SAMPLE_RIND[i-1]
  var to:=SAMPLE_RIND[i]
  if t<=to.x:
   var u:=inverse_lerp(from.x,to.x,t)
   return Vector2(lerpf(from.y,to.y,u),lerpf(from.z,to.z,u))
 return Vector2(SAMPLE_RIND[-1].y,SAMPLE_RIND[-1].z)

static func _sample_p(q: Vector2,center: Vector3,r: Vector3,depth: float) -> Vector3:
 var t:=q.x
 var a:=q.y
 var profile:=_sample_profile(t)
 var angular:=a*10.+.20*sin((t-.5)*PI)
 var puff:=pow(.5+.5*cos(angular),.65)
 var radial:=profile.y*(.878+.174*puff+.012*cos(a*2.+.66)+.008*cos(a*3.-.51))
 var shoulder:=pow(absf(profile.x),4.)*puff*.009*signf(profile.x)
 return center+Vector3(r.x*profile.x+shoulder,cos(a)*r.y*radial*depth,sin(a)*r.z*radial*depth)

