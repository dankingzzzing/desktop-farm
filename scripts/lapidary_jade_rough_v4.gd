extends RefCounted
## Versioned source solid for newly traded creek jade. The fracture window
## is a physical shelf with a gouged toe and two small unbroken rind teeth.
const Base=preload("res://scripts/lapidary_jade_rough_v2.gd")
const SLICES:=42
const BANDS:=21
const CACHE_LIMIT:=10
static var _cache:Dictionary={}

static func _recipe(seed:int)->Dictionary:
 var t:=Base._recipe(seed)
 t.axes=(t.axes as Vector3)*Vector3(1.12,.90,.97)
 t.skew=lerpf(-.18,.20,Base._rand(seed,25))
 t.nose=lerpf(-.12,.10,Base._rand(seed,26))
 return t

# Signed boundary of the exposed stepped shelf. Same axes and curve are used
# by both the physical skin and the 3D cut-field evaluator and shader.
static func window(d:Vector3,phase:float,skew:float)->float:
 var x:=d.x-skew
 var y:=d.y+.32*x-.12+.065*sin(5.*x+phase)
 var span:=1.-pow(absf((x+.10)/.73),2.25)-pow(absf(y/.28),1.5)
 var spur:=.25*sin(14.*x+phase)*cos(9.*y-.37*phase)
 var tooth:=.85*exp(-pow((x-.12)/.12,2.)-pow((y+.11)/.105,2.))
 return minf(span+spur-tooth,(d.z-.53)*3.5)

static func _p(d:Vector3,t:Dictionary)->Vector3:
 var ph:float=t.phase
 var k:float=t.skew
 var base:=pow(pow(absf(d.x),4.)+pow(absf(d.y),4.)+pow(absf(d.z),4.),-.25)
 # Splinter flared on one side, low tapered tail, broad oblique top facet:
 # every plane intersects the same solid; not a family of recoloured spheres.
 var r:float=base*(.98+.09*d.x-.08*d.z+.028*sin(d.x*4.8+d.z*2.2+ph))
 r=minf(r,(.67+.015*sin(ph))/maxf(.12,d.dot(Vector3(-.41,.86,.31).normalized())))
 r=minf(r,(.80+.04*k)/maxf(.12,d.dot(Vector3(.43,.77,-.49).normalized())))
 r=minf(r,(.79+.06*k)/maxf(.12,d.dot(Vector3(-.81,-.17,.56).normalized())))
 r=minf(r,(.79+.02*sin(ph))/maxf(.12,d.dot(Vector3(.75,-.46,.50).normalized())))
 r=minf(r,(.79+.02*cos(ph))/maxf(.12,d.dot(Vector3(.17,-.96,-.18).normalized())))
 var win:=window(d,ph,k)
 var spall:=smoothstep(-.13,.23,win)
 var ledge:=spall*(.17+.13*smoothstep(-.23,.24,d.x-k)+.034*sin(d.x*9.+ph))
 # Throughgoing joint mouth and its broken upper lip carry a readable notch
 # on the silhouette, not painted scratch lines. Keep one closed mesh.
 var joint:=d.y+.58*d.x-.15+.06*sin(d.z*5.1+ph)
 var split:=.22*exp(-pow(joint/.14,2.))*smoothstep(.02,.73,-d.x+.4*d.z)
 var bite_axis:=Vector3(-.51,.74,.40).normalized()
 var bite:=.145*exp(-d.distance_squared_to(bite_axis)*22.)
 var lip:=.077*exp(-pow((win+.06)/.28,2.))*smoothstep(.45,.74,d.z)
 var fractured:=.02*sin(9.*d.z+2.5*d.y+ph)*cos(7.*d.y+4.*d.x-.4*ph)
 r+=lip+fractured*(1.-.65*spall)-ledge-split-bite
 return (t.axes as Vector3)*d*r

static func smooth_normal(t:Dictionary,p:Vector3)->Vector3:
 var n:Vector3=(p/(t.axes as Vector3)).normalized()
 var e:=n.cross(Vector3.UP if absf(n.y)<.85 else Vector3.RIGHT).normalized()
 var f:=n.cross(e).normalized()
 return (_p((n+.002*e).normalized(),t)-_p((n-.002*e).normalized(),t)).cross(_p((n+.002*f).normalized(),t)-_p((n-.002*f).normalized(),t)).normalized()
static func depth(shape:Dictionary,p:Vector3)->float:
 var t:Dictionary=shape.recipe
 var ax:Vector3=t.axes
 var n:=(p/ax).normalized()
 if n.length_squared()<.01:return minf(ax.x,minf(ax.y,ax.z))
 var rim:=_p(n,t)
 # Same signed source-radial coordinate as the fragment evaluator. A newly
 # sawn surface does not become a second outer rind.
 return maxf(0.,(rim-p).dot(rim.normalized()))
## Refine only the fracture window. Both neighbours share each inserted
## point, so a cut cannot leave an open T-junction at the rind lip.
static func _refine(t:Dictionary,v:PackedVector3Array,ids:PackedInt32Array)->PackedInt32Array:
 var axes:Vector3=t.axes
 var edge:Dictionary={};var out:=PackedInt32Array()
 for i in range(0,ids.size(),3):
  var tri:=[ids[i],ids[i+1],ids[i+2]];var mid:=[-1,-1,-1]
  for j in 3:
   var a:int=tri[j];var b:int=tri[(j+1)%3];var k:=Vector2i(mini(a,b),maxi(a,b))
   if not edge.has(k):
    var dir:=((v[a]/axes).normalized()+(v[b]/axes).normalized()).normalized()
    var w:=window(dir,t.phase,t.skew)
    if dir.z>.35 and w>-.83 and absf(dir.y+.32*(dir.x-t.skew)-.12)<.49:
     edge[k]=v.size();v.append(_p(dir,t))
    else:edge[k]=-1
   mid[j]=edge[k]
  var count:=3-mid.count(-1)
  if count==0:out.append_array(PackedInt32Array(tri));continue
  if count==3:
   for j in 3:Base._tri(out,v,tri[j],mid[j],mid[(j+2)%3])
   Base._tri(out,v,mid[0],mid[1],mid[2]);continue
  if count==1:
   for j in 3:
    if mid[j]!=-1:
     Base._tri(out,v,tri[j],mid[j],tri[(j+2)%3]);Base._tri(out,v,mid[j],tri[(j+1)%3],tri[(j+2)%3])
   continue
  var j:int=mid.find(-1)
  var a:int=tri[j];var b:int=tri[(j+1)%3];var c:int=tri[(j+2)%3]
  var bc:int=mid[(j+1)%3];var ca:int=mid[(j+2)%3]
  Base._tri(out,v,c,ca,bc);Base._tri(out,v,a,b,bc);Base._tri(out,v,a,bc,ca)
 return out
static func profile(seed:int,lot:String)->Dictionary:
 if seed<1 or seed>2147483647 or lot!="dew":return {}
 if _cache.has(seed):return (_cache[seed] as Dictionary).duplicate(true)
 var t:=_recipe(seed)
 var v:=PackedVector3Array([_p(Vector3.UP,t)])
 var ix:=PackedInt32Array()
 for ring in range(1,BANDS):
  for j in SLICES:
   var a:float=TAU*(float(j)+.37*(ring%2)+.13*sin(2.7*ring+1.96*j+t.phase))/SLICES+t.twist
   var phi:float=PI*(float(ring)+.13*sin(1.78*ring+2.4*j+t.phase))/BANDS
   var d:=Vector3(sin(phi)*cos(a),cos(phi),sin(phi)*sin(a))
   v.append(_p(d,t))
 var bottom:=v.size();v.append(_p(Vector3.DOWN,t))
 for j in SLICES:
  var k:=(j+1)%SLICES
  Base._tri(ix,v,0,1+j,1+k)
  for ring in range(1,BANDS-1):
   var lo:=1+(ring-1)*SLICES;var hi:=lo+SLICES
   if ring%2==0:
    Base._tri(ix,v,lo+j,hi+j,lo+k);Base._tri(ix,v,lo+k,hi+j,hi+k)
   else:
    Base._tri(ix,v,lo+j,hi+k,lo+k);Base._tri(ix,v,lo+j,hi+j,hi+k)
  Base._tri(ix,v,bottom,bottom-SLICES+j,bottom-SLICES+k)
 ix=_refine(t,v,ix)
 var lo:=v[0];var hi:=v[0];var volume:=0.
 for p in v:lo=lo.min(p);hi=hi.max(p)
 for i in range(0,ix.size(),3):volume+=v[ix[i]].dot(v[ix[i+2]].cross(v[ix[i+1]]))/6.
 # Area-weighted vertex normals come from the shaped rock itself, including
 # the abraded shoulder. Cache by original position for clipped descendants.
 var weights:=PackedVector3Array();weights.resize(v.size())
 for i in range(0,ix.size(),3):
  var a:=ix[i];var b:=ix[i+1];var c:=ix[i+2]
  var normal:=(v[c]-v[a]).cross(v[b]-v[a])
  weights[a]+=normal;weights[b]+=normal;weights[c]+=normal
 var source_normals:Dictionary={}
 for i in v.size():source_normals[v[i]]=weights[i].normalized()
 var out:={"normal_by_vertex":source_normals,"version":4,"seed":seed,"lot":lot,"vertices":v,"indices":ix,"volume":volume,
  "extent":lo.abs().max(hi.abs()),"aabb":AABB(lo,hi-lo),"recipe":t}
 if _cache.size()>=CACHE_LIMIT:_cache.erase(_cache.keys().front())
 _cache[seed]=out
 return out.duplicate(true)
