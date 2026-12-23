extends RefCounted
## Outdoor-only back country. The first row welds against the sampled terrain rim.
## This is scenery, not a new playable area or a replacement heightfield.
const DIST := [0.,1.8,4.5,8.5,14.,22.,33.,46.,62.,83.,110.,140.,177.]
static func _shape(start:float, d:float, a:float)->float:
 var valley:=sin(a*3.+.9)*.83+sin(a*7.-.39)*.44+cos(a*11.+.8)*.22
 var folds:=cos(a*4.+d*.048)*.6+cos(a*7.-d*.069+.6)*.4
 var foothill:=4.2+6.2*valley+3.8*folds
 var hills:=10.+7.9*sin(a*3.+.91)+6.3*cos(a*5.-d*.026)+4.6*folds
 var ridge:=22.+14.*sin(a*4.-1.)+8.*sin(a*9.+1.1)+3.3*cos(a*17.)
 var y:=lerpf(start-.06,start-.19-.11*d+valley*.24,smoothstep(0.,5.,d))
 y=lerpf(y,foothill,smoothstep(5.,35.,d))
 y=lerpf(y,hills,smoothstep(35.,82.,d));y=lerpf(y,ridge,smoothstep(82.,140.,d))
 return start if d==0. else y-34.*smoothstep(144.,178.,d)
static func _vertex(st:SurfaceTool, p:Vector3, tint:Color)->void:
 st.set_color(tint);st.set_uv(Vector2(p.x,p.z)*.035);st.add_vertex(p)
static func _tri(st:SurfaceTool,x:Vector3,y:Vector3,z:Vector3,c:Color)->void:
 _vertex(st,x,c);_vertex(st,y,c);_vertex(st,z,c)
static func _pin(st:SurfaceTool,base:Vector3,h:float,w:float,phase:float,col:Color)->void:
 var n:=7
 for tier in 3:
  var foot:=.05+.24*tier;var tip:=.60+.20*tier;var r:=w*(1.-tier*.215)
  var apex:=base+Vector3(.065*w,h*tip,.05*w)
  for k in n:
   var a:=phase+TAU*k/n;var b:=phase+TAU*(k+1)/n
   var pa:=base+Vector3(r*cos(a)*(1.+.09*sin(3.*a)),h*(foot+.025*cos(a*2.)),r*sin(a))
   var pb:=base+Vector3(r*cos(b)*(1.+.09*sin(3.*b)),h*(foot+.025*cos(b*2.)),r*sin(b))
   _tri(st,apex,pb,pa,col.lightened(.014*tier+.012*cos(a-.8)))
# Distant broadleaf crowns branch visibly; they preserve the farm's crown silhouette
# with ~200 triangles instead of repeating a 7k–13k triangle close-up oak at the skyline.
static func _stem(st:SurfaceTool,p:Vector3,q:Vector3,r:float,end:float,colour:Color)->void:
 var axis:=p.direction_to(q);var forward:=axis.cross(Vector3.RIGHT).normalized();var side:=axis.cross(forward).normalized()
 for i in 5:
  var a:=TAU*i/5.;var b:=TAU*(i+1)/5.
  var s:=forward*cos(a)+side*sin(a);var t:=forward*cos(b)+side*sin(b)
  _tri(st,p+s*r,q+t*end,q+s*end,colour);_tri(st,p+s*r,p+t*r,q+t*end,colour)
static func _crown(st:SurfaceTool,p:Vector3,h:float,wide:float,phase:float,col:Color)->void:
 var layers:=[Vector2(-.39,.32),Vector2(-.17,.83),Vector2(.09,1.),Vector2(.38,.69),Vector2(.53,.15)]
 for k in layers.size()-1:
  for j in 7:
   var v:Array[Vector3]=[]
   for xy:Array in [[k,j],[k+1,j],[k+1,(j+1)%7],[k,(j+1)%7]]:
    var l:Vector2=layers[xy[0]];var a:float=TAU*int(xy[1])/7.+phase+int(xy[0])*.135
    var r:=wide*l.y*(1.+.093*sin(3.*a+phase))
    v.append(p+Vector3(cos(a)*r,l.x*h+.048*h*sin(a*2.7+phase),sin(a)*r*.88))
   var c:=col.lightened(.018*k+.019*maxf(0.,cos(TAU*j/7.-phase)))
   _tri(st,v[0],v[2],v[1],c);_tri(st,v[0],v[3],v[2],c)
static func _broad(st:SurfaceTool,p:Vector3,s:float,phase:float,col:Color)->void:
 var fork:=p+Vector3(.11,2.14,.04)*s
 var bark:=Color("6c6147").lerp(Color("85816a"),clampf((s-.60)*.43,0.,.22))
 _stem(st,p,fork,.21*s,.12*s,bark)
 var branches:=[Vector3(-.79,.91,.35),Vector3(.73,1.12,-.47),Vector3(.02,1.95,.1)]
 for i in branches.size():
  var dir:Vector3=branches[i].rotated(Vector3.UP,phase)*s
  _stem(st,fork-Vector3.UP*.26*s,fork+dir,.12*s,.044*s,bark)
  _crown(st,fork+dir,2.36*s if i<2 else 2.59*s,1.37*s if i<2 else 1.49*s,phase+i*1.23,col.lightened(.021*i))
static func build(w:Node3D,rim:PackedVector2Array,heights:PackedFloat32Array,centre:Vector2)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var grove:=SurfaceTool.new();grove.begin(Mesh.PRIMITIVE_TRIANGLES)
 var count:=rim.size();var span:=DIST.size()
 var xyz:=PackedVector3Array();var dyes:=PackedColorArray()
 var ground_col:=Color("80985f");var mid_col:=Color("849e82");var far_col:=Color("899eaa")
 for k in span:
  var d:float=DIST[k]
  for i in count:
   var radial:=centre.direction_to(rim[i]);var a:=radial.angle()
   var offset:=d*(1.+.09*sin(3.*a+1.4)*smoothstep(1.,20.,d))
   var pos:=rim[i]+radial*offset
   var h:=_shape(heights[i],d,a)
   var tint:=ground_col.lerp(mid_col,smoothstep(8.,42.,d)).lerp(far_col,smoothstep(50.,140.,d))
   var patch:=.5+.5*sin(a*6.+d*.10)*cos(a*9.-d*.041)
   tint=tint.lerp(Color("adb585"),.17*patch*(1.-smoothstep(38.,80.,d)))
   tint=tint.lightened(.022*maxf(0.,sin(a*13.+d*.13)))
   xyz.append(Vector3(pos.x,h,pos.y));dyes.append(tint)
 for k in span-1:
  for i in count:
   var a:=k*count+i;var b:=k*count+(i+1)%count;var c:=b+count;var e:=a+count
   for j:int in [a,e,c,a,c,b]:
    st.set_uv2(Vector2(smoothstep(22.,107.,float(DIST[j/count])),17.));_vertex(st,xyz[j],dyes[j])
 var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.roughness=.98
 st.index();st.generate_normals()
 var apron:=MeshInstance3D.new();apron.name="ValleyFoothills";apron.mesh=st.commit();apron.material_override=w.ground_material;apron.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 w.ground_root.add_child(apron)
 # Three irregular woods, not a necklace of evenly spaced props. Sampling the
 # rendered triangles pins their trunks to the new slopes rather than old terrain.
 var oak_a:Array[Transform3D]=[];var oak_b:Array[Transform3D]=[];var oak_c:Array[Transform3D]=[]
 var stamp=preload("res://scripts/j9_asset_copse.gd")
 var rng:=RandomNumberGenerator.new();rng.seed=94331
 for j in 620:
  var k:=rng.randi_range(0,8);var i:=rng.randi_range(0,count-1)
  var u:=rng.randf();var v:=rng.randf()
  if u+v>1.:u=1.-u;v=1.-v
  var ai:=k*count+i;var bi:=k*count+(i+1)%count;var ci:=bi+count;var ei:=ai+count
  var second:=ei if j%2==0 else bi
  var point:=xyz[ai]+(xyz[second]-xyz[ai])*u+(xyz[ci]-xyz[ai])*v
  var an:=atan2(point.z-centre.y,point.x-centre.x)
  if sin(an*7.+k*.39)+.68*cos(an*13.-k*.14)<.16:continue
  if k<=6:
   if k==0 and i%3==0:
    var q:=Vector2(point.x,point.z).lerp(centre,.034);point=Vector3(q.x,w.height_at(q.x,q.y),q.y)
   # Give each slope a coherent crown profile rather than scaling every
   # silhouette from the same hat. Exposed crests stay low; the hollows keep
   # taller clustered canopies. Reuse the existing placements and triangle count.
   var exposure:=smoothstep(.08,.90,sin(an*4.+k*.44)*.62+cos(an*7.-k*.18)*.38)
   var s:=rng.randf_range(.74,1.25)*(1.-.030*k)*lerpf(1.17,.76,exposure)
   var trans:Transform3D=stamp.at(point-Vector3.UP*.035,Vector3(s,s*rng.randf_range(.90,1.18),s),rng.randf()*TAU)
   if k<2 and j%3==0:
    if i%3==0:oak_a.append(trans)
    elif i%3==1:oak_b.append(trans)
    else:oak_c.append(trans)
   else:
    var clr:=Color("59774c").lerp(Color("80936b"),rng.randf()*.50+smoothstep(2.,7.,k)*.27)
    _broad(grove,point-Vector3.UP*.04,s,rng.randf()*TAU,clr)
   continue
  var tint:=Color("566f59").lerp(Color("708777"),rng.randf()*.34+.40*smoothstep(3.,7.,k))
  var h:=rng.randf_range(2.5,5.8)*lerpf(.81,1.14,.5+.5*sin(an*5.+k*.7))
  _pin(grove,point-Vector3.UP*.12,h,h*rng.randf_range(.21,.36),rng.randf()*TAU,tint)
 var low:=Node3D.new();low.name="BoundaryGroves";w.ground_root.add_child(low)
 stamp.place(low,"oak_0",oak_a);stamp.place(low,"oak_1",oak_b);stamp.place(low,"oak_2",oak_c)
 grove.generate_normals();var trees:=MeshInstance3D.new();trees.name="ValleyFirStands";trees.mesh=grove.commit();trees.material_override=mat;trees.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;w.ground_root.add_child(trees)
