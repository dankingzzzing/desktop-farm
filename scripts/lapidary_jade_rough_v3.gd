extends RefCounted
## A newly opened creek-rough parcel; the seed determines bedding, lobe and the
## eroded mineral window. Closed radial solids, not Boolean shells or impostors.
const V2=preload("res://scripts/lapidary_jade_rough_v2.gd")
const CACHE_LIMIT:=10
static var _cache:Dictionary={}
static func window_axis(seed:int)->Vector3:
 return Vector3(lerpf(-.46,.38,V2._rand(seed,18)),lerpf(.19,.58,V2._rand(seed,20)),.92).normalized()
static func _recipe(seed:int)->Dictionary:
 var t:=V2._recipe(seed)
 t.window=window_axis(seed)
 t.ledge=Vector3(.66,.65,.38).rotated(Vector3.UP,(V2._rand(seed,22)-.5)*.65).normalized()
 t.step=lerpf(.68,.82,V2._rand(seed,23)); t.warp=lerpf(-.24,.21,V2._rand(seed,24))
 return t
static func _p(d:Vector3,t:Dictionary)->Vector3:
 var rough:=V2._radius(d,t)
 var q:=d.dot(t.window)
 var w:=smoothstep(.57,.94,q)
 # A spalled face has a steep broken lip and two intersecting pressure faces;
 # the lower, abraded side still sits flush on the tray. All in stone space.
 var plane:float=(.70+.036*sin(t.phase)+.024*sin(d.x*7.+t.phase))/maxf(.14,q)
 var shelf:float=(t.step+.045*d.z)/maxf(.14,d.dot(t.ledge))
 var notch:=.13*exp(-pow((d.dot(Vector3(.77,-.39,-.30))+t.warp+.085*sin(4.*d.y+t.phase))/.145,2.))*w
 var r:=minf(rough,minf(plane,shelf))-notch
 var crust:=.018*sin(8.7*d.x-4.1*d.z+t.phase)*sin(7.2*d.y+3.3*d.z-t.phase)
 r+=crust*(1.-w*.8)
 return d*(t.axes as Vector3)*r
static func smooth_normal(t:Dictionary,p:Vector3)->Vector3:
 var n:Vector3=(p/(t.axes as Vector3)).normalized()
 var e:=n.cross(Vector3.UP if absf(n.y)<.85 else Vector3.RIGHT).normalized()
 var f:=n.cross(e).normalized()
 return (_p((n+e*.003).normalized(),t)-_p((n-e*.003).normalized(),t)).cross(_p((n+f*.003).normalized(),t)-_p((n-f*.003).normalized(),t)).normalized()
static func depth(shape:Dictionary,p:Vector3)->float:
 var t:Dictionary=shape.recipe
 var e:Vector3=t.axes;var d:Vector3=(p/e).normalized()
 if d.length_squared()<.01:return minf(e.x,minf(e.y,e.z))
 var rim:=_p(d,t)
 return (rim-p).length() if (rim-p).length()>.034 else maxf(0.,(rim-p).dot(smooth_normal(t,rim)))
static func profile(seed:int,lot:String)->Dictionary:
 if seed<1 or seed>2147483647 or lot!="dew":return {}
 if _cache.has(seed):return (_cache[seed] as Dictionary).duplicate(true)
 var t:=_recipe(seed)
 # Reuse the old sampler's *topology*, not its source positions or volume.
 var old:=V2.profile(seed,lot)
 var ix:PackedInt32Array=old.indices
 var v:=PackedVector3Array()
 for p:Vector3 in old.vertices:v.append(_p((p/(t.axes as Vector3)).normalized(),t))
 var lo:=v[0];var hi:=v[0];var vol:=0.
 for p in v:lo=lo.min(p);hi=hi.max(p)
 var acc:=PackedVector3Array();acc.resize(v.size())
 for i in range(0,ix.size(),3):
  var a:=ix[i];var b:=ix[i+1];var c:=ix[i+2]
  var norm:=(v[c]-v[a]).cross(v[b]-v[a]);acc[a]+=norm;acc[b]+=norm;acc[c]+=norm
  vol+=v[a].dot(v[c].cross(v[b]))/6.
 var normals:Dictionary={}
 for i in v.size():normals[v[i]]=acc[i].normalized()
 var out:={"normal_by_vertex":normals,"version":3,"seed":seed,"lot":lot,"vertices":v,"indices":ix,"volume":vol,
  "extent":lo.abs().max(hi.abs()),"aabb":AABB(lo,hi-lo),"recipe":t}
 if _cache.size()>=CACHE_LIMIT:_cache.erase(_cache.keys().front())
 _cache[seed]=out
 return out.duplicate(true)
