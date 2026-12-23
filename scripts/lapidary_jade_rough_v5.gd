extends RefCounted
## A weathered, jointed fragment of a jadeite boulder. The pre-break rind
## envelope and the actual spalled boundary are separate, in SOURCE metres.
## Removing real shell thickness is what exposes jade, not a green UV mask.
const Base=preload("res://scripts/lapidary_jade_rough_v2.gd")
const LIMIT:=10
static var _cache:Dictionary={}
static var _recipes:Dictionary={}
static func recipe(seed:int)->Dictionary:
 if _recipes.has(seed):return _recipes[seed]
 var t:=Base._recipe(seed)
 t.axes=(t.axes as Vector3)*Vector3(1.025,1.05,.94)
 t.skew=lerpf(-.21,.25,Base._rand(seed,32))
 t.heel=lerpf(.01,.17,Base._rand(seed,35))
 t.fold=lerpf(-.41,.44,Base._rand(seed,39))
 if _recipes.size()>=48:_recipes.erase(_recipes.keys().front())
 _recipes[seed]=t
 return t

# Eroded parent polyhedron bounded by several differently oriented joints.
# Same arithmetic is used by the optical shader on intersected surfaces.
static func parent_radius(d:Vector3,t:Dictionary)->float:
 var s:float=t.skew;var h:float=t.heel;var ph:float=t.phase
 var r:=1.42
 r=minf(r,(.74+h)/maxf(.12,d.dot(Vector3(-.91,.25,.29))))
 r=minf(r,(.79+.15*s)/maxf(.12,d.dot(Vector3(.92,-.19,.33))))
 r=minf(r,(.69+.20*s)/maxf(.12,d.dot(Vector3(.50,.82,-.26))))
 r=minf(r,(.81-.11*s)/maxf(.12,d.dot(Vector3(-.40,.85,.32))))
 r=minf(r,(.70+.09*s)/maxf(.12,d.dot(Vector3(-.25,-.92,.29))))
 r=minf(r,.77/maxf(.12,d.dot(Vector3(.34,-.74,-.58))))
 r=minf(r,(.71+h)/maxf(.12,d.dot(Vector3(-.10,.14,.98))))
 r=minf(r,(.88-.22*s)/maxf(.12,d.dot(Vector3(-.19,.18,-.94))))
 r=minf(r,.89/maxf(.12,d.dot(Vector3(.76,.48,.43))))
 r=minf(r,.82/maxf(.12,d.dot(Vector3(-.67,-.12,-.72))))
 return r+.034*sin(d.x*5.6+d.z*3.2+ph)*cos(d.y*5.1-.3*ph)+.018*sin(12.7*d.x-8.9*d.z+ph)*cos(9.2*d.y+.6*ph)

static func _p(d:Vector3,t:Dictionary)->Vector3:
 var s:float=t.skew;var ph:float=t.phase
 var x:=d.x-s;var y:=d.y+.37*x-.19+.071*sin(5.2*x+ph)
 # A shallow slab shed along a diagonal joint. Broken edge, stiff thick heel
 # and a bitten short end; the weathered rind survives on scattered ridges.
 # A fresh tabular spall narrows through a horn of untouched crust; two shelly breaks overlap.
 # Their edges and ledges have measurable depth even with the material removed.
 var crest:=.032*sin(18.*x-ph)+.022*cos(31.*x+ph)
 var bound:=minf(.52-absf(x+.07),minf(.092+.065*x+crest-y,y+.12-.72*crest))
 var lip:=smoothstep(-.047,.035,bound)*smoothstep(.47,.73,d.z)
 var ribs:=.65+.35*smoothstep(-.04,.13,absf(x+.022+1.55*y)-.035*cos(12.*y+ph))
 var shelf:=lip*ribs*(.137+.106*smoothstep(-.34,.26,x)+.018*sin(8.*x+ph))
 var flake:=minf(.22-absf(x-.16),.054-absf(y-.20-.34*x+.021*sin(19.*x-ph)))
 shelf+=.115*smoothstep(-.04,.035,flake)*smoothstep(.68,.87,d.z)
 var end_joint:=absf(d.y+.57*d.z-.09+.044*sin(8.*d.z-ph))
 var notch:=(1.-smoothstep(.02,.29,end_joint))*smoothstep(.45,.78,-d.x)*(.12+.18*smoothstep(-.18,.8,d.z))
 var top_break:=(1.-smoothstep(.0,.33,absf(d.x+.15+d.z*.31)))*smoothstep(.58,.86,d.y)*smoothstep(-.29,.27,-d.z)*.14
 var tooth:=.050*(1.-smoothstep(.08,.24,absf(13.*x-2.0*sin(6.*y+ph))))*lip*smoothstep(.02,.20,y)
 return d*(t.axes as Vector3)*(parent_radius(d,t)-shelf-notch-top_break+tooth+.009*sin(27.*d.x+6.*d.y+ph)*sin(19.*d.z-11.*d.y-ph))
static func smooth_normal(t:Dictionary,p:Vector3)->Vector3:
 var d:Vector3=(p/(t.axes as Vector3)).normalized()
 var e:=d.cross(Vector3.UP if absf(d.y)<.85 else Vector3.RIGHT).normalized();var f:=d.cross(e).normalized()
 return (_p((d+.002*e).normalized(),t)-_p((d-.002*e).normalized(),t)).cross(_p((d+.002*f).normalized(),t)-_p((d-.002*f).normalized(),t)).normalized()
static func depth(shape:Dictionary,p:Vector3)->float:
 var t:Dictionary=shape.recipe;var ax:Vector3=t.axes;var u:=p/ax;var d:=u.normalized()
 if u.length_squared()<.000001:return minf(ax.x,minf(ax.y,ax.z))
 return maxf(0.,(parent_radius(d,t)-u.length())*(ax*d).length())

static func _mid(a:int,b:int,v:PackedVector3Array,edges:Dictionary)->int:
 var key:=Vector2i(mini(a,b),maxi(a,b))
 if edges.has(key):return edges[key]
 var id:=v.size();v.append((v[a]+v[b]).normalized());edges[key]=id;return id

static func profile(seed:int,lot:String)->Dictionary:
 if seed<1 or seed>2147483647 or lot!="dew":return {}
 if _cache.has(seed):return (_cache[seed] as Dictionary).duplicate(true)
 var t:=recipe(seed)
 # Four geodesic subdivisions of a closed octahedron; no latitude seam and
 # no T-junctions. All children share index/edge topology, within cutter caps.
 var v:=PackedVector3Array([Vector3.UP,Vector3.DOWN,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD])
 var ix:=PackedInt32Array()
 for j in 4:
  Base._tri(ix,v,0,2+j,2+(j+1)%4);Base._tri(ix,v,1,2+j,2+(j+1)%4)
 for _level in 4:
  var out:=PackedInt32Array();var edges:Dictionary={}
  for i in range(0,ix.size(),3):
   var a:=ix[i];var b:=ix[i+1];var c:=ix[i+2]
   var ab:=_mid(a,b,v,edges);var bc:=_mid(b,c,v,edges);var ca:=_mid(c,a,v,edges)
   out.append_array(PackedInt32Array([a,ab,ca,b,bc,ab,c,ca,bc,ab,bc,ca]))
  ix=out
 var twist:=Basis(Vector3(.27,.91,.31).normalized(),float(t.twist)*.61+.057)
 var lo:=Vector3(INF,INF,INF);var hi:=-lo
 for i in v.size():
  v[i]=_p(twist*v[i],t);lo=lo.min(v[i]);hi=hi.max(v[i])
 var weights:=PackedVector3Array();weights.resize(v.size())
 var volume:=0.
 for i in range(0,ix.size(),3):
  var a:=ix[i];var b:=ix[i+1];var c:=ix[i+2]
  var n:=(v[c]-v[a]).cross(v[b]-v[a]);volume+=v[a].dot(v[c].cross(v[b]))/6.
  weights[a]+=n;weights[b]+=n;weights[c]+=n
 var normals:Dictionary={}
 for i in v.size():normals[v[i]]=weights[i].normalized()
 var p:={"normal_by_vertex":normals,"version":5,"seed":seed,"lot":lot,"vertices":v,"indices":ix,"volume":volume,
  "extent":lo.abs().max(hi.abs()),"aabb":AABB(lo,hi-lo),"recipe":t}
 if _cache.size()>=LIMIT:_cache.erase(_cache.keys().front())
 _cache[seed]=p
 return p.duplicate(true)
