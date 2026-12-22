extends RefCounted
## Version 2: a water-worn, cleft jade cobble. Its skin is the actual boundary.
## This immutable seed/lot recipe is intentionally separate from the v1 hull.
const SLICES:=30
const BANDS:=15
const CACHE_LIMIT:=10
static var _cache:Dictionary={}

static func _rand(s:int,lane:int)->float:
 var n:=posmod(s,65521)
 var high:=s/65521
 n=posmod(n+high*(lane*937+131),65521)
 return float(posmod((n+lane*1801)*(lane*697+3221)+lane*7681,65521))/65521.

static func _recipe(seed:int)->Dictionary:
 var scale:=lerpf(.92,1.06,_rand(seed,1))
 return {"axes":Vector3(lerpf(.157,.184,_rand(seed,2)),lerpf(.093,.116,_rand(seed,3)),lerpf(.109,.142,_rand(seed,4)))*scale,
 "twist":lerpf(-.40,.42,_rand(seed,5)),"phase":_rand(seed,6)*TAU,
 "cut":Vector3(lerpf(-.76,-.35,_rand(seed,7)),lerpf(.16,.48,_rand(seed,8)),.88).normalized(),
 "nick":Vector3(.81,lerpf(-.25,.45,_rand(seed,9)),lerpf(-.32,.39,_rand(seed,10))).normalized(),
 "dent":lerpf(.16,.26,_rand(seed,11))}

static func _radius(d:Vector3,t:Dictionary)->float:
 var u:float=t.phase
 # Tall asymmetric shoulder, low broken nose, a broad shallow pressure scar
 # and a second narrow scallop. All displacement is signed in radius: the
 # source remains a closed star-shaped solid; its cross sections need not be convex.
 var shoulder:=1.+.070*d.x-.12*d.x*d.y+.059*sin(2.7*d.z+u)*d.y+.033*cos(5.1*d.x-2.4*d.z+u)
 var slab:=pow(pow(absf(d.x),2.65)+pow(absf(d.y),2.65)+pow(absf(d.z),2.65),-1./2.65)
 var trough:=exp(-d.distance_squared_to(t.cut)*10.)*float(t.dent)
 var notch:=exp(-d.distance_squared_to(t.nick)*30.)*.145
 var weather:=.026*sin(d.dot(Vector3(7.4,3.4,-2.2))+u)*sin(d.dot(Vector3(1.2,-5.5,3.1))+u*.7)
 var rough:=slab*(shoulder-trough-notch+weather)
 # Abraded oblique bedding planes leave an asymmetric flat shoulder and a
 # broken end; two broad chips/open cleft are geometry, never painted dots.
 var shoulder_plane:=d.dot(Vector3(.21,.88,.426).normalized())
 var broken_end:=d.dot(Vector3(-.90,-.19,.39).normalized())
 for limit:float in [(.91+.023*sin(u))/maxf(.12,shoulder_plane),(.94+.024*cos(u))/maxf(.12,broken_end)]:
  var h:=clampf(.5+.5*(limit-rough)/.095,0.,1.)
  rough=lerpf(limit,rough,h)-.095*h*(1.-h)
 var front:=smoothstep(.33,.83,d.z)*smoothstep(-.56,.03,d.x)
 var shear:=d.y+.38*d.x-.18*d.z-.09*sin(3.7*d.x+u)-.09
 var cleft:=front*exp(-shear*shear/.013)*(.053+.032*smoothstep(-.1,.53,d.x))
 return rough-cleft

static func _p(d:Vector3,t:Dictionary)->Vector3:
 return d*(t.axes as Vector3)*_radius(d,t)

static func smooth_normal(t:Dictionary,p:Vector3)->Vector3:
 var n:Vector3=(p/(t.axes as Vector3)).normalized()
 var e:Vector3=n.cross(Vector3.UP if absf(n.y)<.85 else Vector3.RIGHT).normalized()
 var f:=n.cross(e).normalized()
 var a:=_p((n+e*.002).normalized(),t)-_p((n-e*.002).normalized(),t)
 var b:=_p((n+f*.002).normalized(),t)-_p((n-f*.002).normalized(),t)
 return a.cross(b).normalized()

static func depth(shape:Dictionary,p:Vector3)->float:
 # Radial shell distance corrected for local incidence; exactly zero rind is
 # supplied at root and clipped original faces. This is an optical coordinate,
 # never used to cut, price or weigh the stone.
 var t:Dictionary=shape.recipe
 var e:Vector3=t.axes
 var d:Vector3=(p/e).normalized()
 if d.length_squared()<.01:return minf(e.x,minf(e.y,e.z))
 var rim:=_p(d,t)
 var radial:=(rim-p).length()
 if radial>.039:return radial
 return maxf(0.,(rim-p).dot(smooth_normal(t,rim)))

static func _tri(out:PackedInt32Array,v:PackedVector3Array,a:int,b:int,c:int)->void:
 out.append(a)
 if (v[c]-v[a]).cross(v[b]-v[a]).dot(v[a])>0.:
  out.append(b);out.append(c)
 else:
  out.append(c);out.append(b)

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
  _tri(ix,v,0,1+j,1+k)
  for ring in range(1,BANDS-1):
   var lo:=1+(ring-1)*SLICES;var hi:=lo+SLICES
   if ring%2==0:
    _tri(ix,v,lo+j,hi+j,lo+k);_tri(ix,v,lo+k,hi+j,hi+k)
   else:
    _tri(ix,v,lo+j,hi+k,lo+k);_tri(ix,v,lo+j,hi+j,hi+k)
  _tri(ix,v,bottom,bottom-SLICES+j,bottom-SLICES+k)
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
 var out:={"normal_by_vertex":source_normals,"version":2,"seed":seed,"lot":lot,"vertices":v,"indices":ix,"volume":volume,
  "extent":lo.abs().max(hi.abs()),"aabb":AABB(lo,hi-lo),"recipe":t}
 if _cache.size()>=CACHE_LIMIT:_cache.erase(_cache.keys().front())
 _cache[seed]=out
 return out.duplicate(true)

static func mesh(shape:Dictionary)->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var v:PackedVector3Array=shape.vertices
 var normals:=PackedVector3Array()
 for p in v:normals.append(shape.normal_by_vertex[p])
 for i:int in shape.indices:
  st.set_normal(normals[i]);st.set_uv2(Vector2.ZERO);st.add_vertex(v[i])
 st.index()
 return st.commit()