extends RefCounted
## A bounded, contact-time imprint of the currently rendered weapon. Each flake
## samples its corners directly from nearby triangles of ONE real material
## surface; UV/UV2, normal and vertex tint are interpolated at those points.
## No full fitting, prefab rubble or intact cross-section is carried forward.
const COUNT:=62
const BUDGET_GRIP:=14
const CORNERS:=5

class SourceSurfaceData:
 var p:PackedVector3Array
 var n:PackedVector3Array
 var uv:PackedVector2Array
 var uv2:PackedVector2Array
 var c:PackedColorArray
 var idx:PackedInt32Array
 var tris:int
 func load_surface(mesh:Mesh,si:int)->void:
  var a:=mesh.surface_get_arrays(si)
  if a.is_empty() or a[Mesh.ARRAY_VERTEX]==null:return
  p=a[Mesh.ARRAY_VERTEX]
  if a[Mesh.ARRAY_NORMAL]!=null:n=a[Mesh.ARRAY_NORMAL]
  if a[Mesh.ARRAY_TEX_UV]!=null:uv=a[Mesh.ARRAY_TEX_UV]
  if a[Mesh.ARRAY_TEX_UV2]!=null:uv2=a[Mesh.ARRAY_TEX_UV2]
  if a[Mesh.ARRAY_COLOR]!=null:c=a[Mesh.ARRAY_COLOR]
  if a[Mesh.ARRAY_INDEX]!=null:idx=a[Mesh.ARRAY_INDEX]
  tris=(idx.size() if not idx.is_empty() else p.size())/3
 func ids(t:int)->Vector3i:
  var i:=t*3
  return Vector3i(i,i+1,i+2) if idx.is_empty() else Vector3i(idx[i],idx[i+1],idx[i+2])

class Source:
 var mesh:Mesh
 var mat:Material
 var xf:Transform3D
 var si:int
 var box:AABB
 var gross:float
 var used:int
 var key:String
 var tint:=Color.WHITE
 var skin:SourceSurfaceData
 var shadow:=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

static func _collect(group:Array,root:Node3D,inv:Transform3D)->void:
 if root==null:return
 var nodes:Array[Node]=root.find_children("*","MeshInstance3D",true,false)
 if root is MeshInstance3D:nodes.append(root)
 for src:MeshInstance3D in nodes:
  if src.mesh==null or not src.is_visible_in_tree():continue
  var xf:=inv*src.global_transform
  _surfaces(group,src.mesh,xf,src,Color.WHITE)
 for src:MultiMeshInstance3D in root.find_children("*","MultiMeshInstance3D",true,false):
  var mm:=src.multimesh
  if mm==null or mm.mesh==null or not src.is_visible_in_tree():continue
  var total:=mm.instance_count if mm.visible_instance_count<0 else mm.visible_instance_count
  # Use representative actual instances, at their current planted/animated poses.
  for k in mini(total,5):
   var ix:=floori(float(k)*total/mini(total,5))
   _surfaces(group,mm.mesh,inv*src.global_transform*mm.get_instance_transform(ix),src,mm.get_instance_color(ix) if mm.use_colors else Color.WHITE)

static func _surfaces(group:Array,m:Mesh,xf:Transform3D,src:GeometryInstance3D,tint:Color)->void:
 if absf(xf.basis.determinant())<.00000001:return
 var box:AABB=xf*m.get_aabb()
 var v:=box.size
 var area:=v.x*v.y+v.x*v.z+v.y*v.z
 if area<.000015:return
 var sum_weights:=0.
 var w:=PackedFloat32Array()
 for j in m.get_surface_count():
  # Native triangle arrays are fetched only for surfaces that eventually win a
  # sample, rather than reading back every leaf and vein in a terminal weapon.
  var count:=1.
  if m is ArrayMesh:
   if m.surface_get_primitive_type(j)!=Mesh.PRIMITIVE_TRIANGLES:
    w.append(0.)
    continue
   count=sqrt(maxf(1.,float(m.surface_get_array_len(j))))
  w.append(count)
  sum_weights+=count
 for j in m.get_surface_count():
  if w[j]<=0.:continue
  var s:=Source.new()
  s.mesh=m;s.xf=xf;s.si=j;s.box=box;s.tint=tint;s.shadow=src.cast_shadow
  s.key=str(src.name)+":"+str(j)
  s.mat=src.material_override if src.material_override else m.surface_get_material(j)
  if src is MeshInstance3D:s.mat=src.get_active_material(j)
  s.gross=pow(area,.77)*w[j]/maxf(1.,sum_weights)
  group.append(s)

static func _box(group:Array)->AABB:
 var b:AABB=group[0].box
 for s:Source in group:b=b.merge(s.box)
 return b

static func _source(group:Array,rng:RandomNumberGenerator,want:Vector3,span:AABB)->Source:
 # A Poisson-like coverage preference: separate the pommel, wrap, guard, blade,
 # and outer ornaments in space, while preserving large material families.
 var best:Source
 var high:=-1.
 for s:Source in group:
  var b:=s.box
  var d:=want.clamp(b.position,b.end)-want
  var scale:=Vector3(maxf(span.size.x,.15),maxf(span.size.y,.15),maxf(span.size.z,.15))
  var weight:=s.gross/(1.+8.*s.used)/(1.+48.*(d/scale).length_squared())
  var score:=weight/maxf(.07,-log(maxf(.0001,rng.randf())))
  if score>high:
   high=score
   best=s
 return best

static func _closest(p:Vector3,a:Vector3,b:Vector3,c:Vector3)->Vector3:
 # Closest barycentric point on nondegenerate triangle (Voronoi regions).
 var ab:=b-a
 var ac:=c-a
 var ap:=p-a
 var d1:=ab.dot(ap)
 var d2:=ac.dot(ap)
 if d1<=0. and d2<=0.:return Vector3(1,0,0)
 var bp:=p-b
 var d3:=ab.dot(bp)
 var d4:=ac.dot(bp)
 if d3>=0. and d4<=d3:return Vector3(0,1,0)
 var vc:=d1*d4-d3*d2
 if vc<=0. and d1>=0. and d3<=0.:
  var v:=d1/(d1-d3)
  return Vector3(1.-v,v,0)
 var cp:=p-c
 var d5:=ab.dot(cp)
 var d6:=ac.dot(cp)
 if d6>=0. and d5<=d6:return Vector3(0,0,1)
 var vb:=d5*d2-d1*d6
 if vb<=0. and d2>=0. and d6<=0.:
  var v:=d2/(d2-d6)
  return Vector3(1.-v,0,v)
 var va:=d3*d6-d5*d4
 if va<=0. and d4>=d3 and d5>=d6:
  var v:=(d4-d3)/((d4-d3)+(d5-d6))
  return Vector3(0,1.-v,v)
 var d:=va+vb+vc
 if absf(d)<1e-20:return Vector3(.34,.33,.33)
 return Vector3(va,vb,vc)/d
static func _sample(s:Source,cache:Dictionary,target:Node3D,rng:RandomNumberGenerator,want:Vector3,rad:float,ordinal:int,domain:String)->Dictionary:
 # RID/instance IDs are 64-bit; use the resource itself as the first cache key.
 if s.skin==null:
  var by_surface:Dictionary=cache.get(s.mesh,{})
  if not by_surface.has(s.si):
   var data:=SourceSurfaceData.new()
   data.load_surface(s.mesh,s.si)
   by_surface[s.si]=data
   cache[s.mesh]=by_surface
  s.skin=by_surface[s.si]
 var a:=s.skin
 if a.tris<=0:return {}
 var xf:=s.xf
 var tri:=-1
 var center:=Vector3.ZERO
 var norm:=Vector3.ZERO
 var best:=INF
 # Stratified selection over large authored sources; small or end-on triangles
 # are disfavoured, but not invisible. No array-wide vertex/cut pass.
 for j in 16:
  var t:=rng.randi_range(0,a.tris-1)
  var ii:=a.ids(t)
  var p:=xf*a.p[ii.x]
  var q:=xf*a.p[ii.y]
  var r:=xf*a.p[ii.z]
  var raw:=(r-p).cross(q-p)
  var mag:=raw.length()
  if mag<.0000002:continue
  var bc:=Vector3(rng.randf_range(.16,.65),rng.randf_range(.16,.65),rng.randf_range(.16,.65))
  bc/=bc.x+bc.y+bc.z
  var at:=p*bc.x+q*bc.y+r*bc.z
  var cost:=at.distance_squared_to(want)+.007*rad/maxf(.04,sqrt(mag))+.04*rad*(1.-absf(raw.normalized().y))
  if cost<best:
   best=cost;tri=t;center=at;norm=raw/mag
 if tri<0:return {}
 var seed:=a.ids(tri)
 var u:=(xf.basis*(a.p[seed.y]-a.p[seed.x])).normalized()
 u=u.rotated(norm,rng.randf_range(-1.65,1.65))
 var v:=norm.cross(u).normalized()
 var candidates:Array[Vector3i]=[]
 var coords:=PackedVector3Array()
 for step in range(-24,25):
  var t:=tri+step
  if t<0 or t>=a.tris:continue
  var ix:=a.ids(t)
  var p:=xf*a.p[ix.x]
  var q:=xf*a.p[ix.y]
  var r:=xf*a.p[ix.z]
  var nr:=(r-p).cross(q-p)
  if nr.length_squared()<.000000000000035 or norm.dot(nr.normalized())<.35:continue
  var b:=AABB(p,Vector3.ZERO).expand(q).expand(r).grow(rad*1.45)
  if not b.has_point(center):continue
  candidates.append(ix);coords.append(p);coords.append(q);coords.append(r)
 if candidates.is_empty():return {}
 var front:=PackedVector3Array()
 var fn:=PackedVector3Array()
 var fuv:=PackedVector2Array()
 var fuv2:=PackedVector2Array()
 var fc:=PackedColorArray()
 var local_n:=(xf.basis.transposed()*norm).normalized()
 # Five asymmetric sample targets, then projected back to the real surface.
 # A jagged shoulder, one long point and a slender heel avoid square confetti.
 var narrow:=rng.randf_range(.35,.72)
 var profile:=[Vector2(1.00,-.07),Vector2(rng.randf_range(-.12,.24),-.72*narrow),Vector2(-.94,-.25*narrow),Vector2(-.47,.41*narrow),Vector2(.05,.86*narrow)]
 var inv:=xf.affine_inverse()
 for corner:Vector2 in profile:
  var goal:=center+(u*corner.x+v*corner.y)*rad
  var nearest:=INF
  var selected:=0
  var blend:=Vector3.ZERO
  var pos:=Vector3.ZERO
  for j in candidates.size():
   var p:=coords[j*3]
   var q:=coords[j*3+1]
   var r:=coords[j*3+2]
   var w:=_closest(goal,p,q,r)
   var sample:=p*w.x+q*w.y+r*w.z
   var diff:=sample.distance_squared_to(goal)
   if diff<nearest:
    nearest=diff;selected=j;blend=w;pos=sample
    if diff<.00000001:break
  var ii:=candidates[selected]
  if not front.is_empty() and front[-1].distance_squared_to(pos)<.00000002:continue
  if not front.is_empty() and front[0].distance_squared_to(pos)<.00000002:continue
  front.append(pos)
  fn.append(local_n if a.n.is_empty() else (a.n[ii.x]*blend.x+a.n[ii.y]*blend.y+a.n[ii.z]*blend.z).normalized())
  if not a.uv.is_empty():fuv.append(a.uv[ii.x]*blend.x+a.uv[ii.y]*blend.y+a.uv[ii.z]*blend.z)
  if not a.uv2.is_empty():fuv2.append(a.uv2[ii.x]*blend.x+a.uv2[ii.y]*blend.y+a.uv2[ii.z]*blend.z)
  var color:=Color.WHITE if a.c.is_empty() else a.c[ii.x]*blend.x+a.c[ii.y]*blend.y+a.c[ii.z]*blend.z
  fc.append(color*s.tint)
 var n:=front.size()
 if n<3:return {}
 var actual:=Vector3.ZERO
 var mid:=Vector3.ZERO
 for j in n:
  actual+=(front[(j+1)%n]-front[0]).cross(front[j]-front[0])
  mid+=front[j]
 mid/=float(n)
 if actual.length_squared()<.000000000004:return {}
 if actual.dot(norm)<0.:
  front.reverse();fn.reverse();fuv.reverse();fuv2.reverse();fc.reverse()
 var bounds:=AABB(front[0],Vector3.ZERO)
 for x in front:bounds=bounds.expand(x)
 var size:=bounds.size.length()
 var thick:=clampf(size*rng.randf_range(.032,.078),.0003,.011)
 var support:=front.duplicate()
 var points:=PackedVector3Array()
 var normals:=PackedVector3Array()
 var uv:=PackedVector2Array()
 var uv2:=PackedVector2Array()
 var colors:=PackedColorArray()
 for side in 2:
  for j in n:
   var pos:=front[j] if side==0 else front[j].lerp(mid,.12)-norm*thick
   if side==1:support.append(pos);bounds=bounds.expand(pos)
   points.append(inv*pos)
   normals.append(fn[j] if side==0 else -fn[j])
   if not fuv.is_empty():uv.append(fuv[j])
   if not fuv2.is_empty():uv2.append(fuv2[j])
   colors.append(fc[j] if side==0 else fc[j]*Color(.82,.84,.86,1.))
 var ids:=PackedInt32Array()
 for j in range(1,n-1):
  ids.append_array(PackedInt32Array([0,j,j+1,n,n+j+1,n+j]))
 for j in n:
  var t:=(j+1)%n
  ids.append_array(PackedInt32Array([j,n+j,n+t,j,n+t,t]))
 var arr:Array=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=points
 arr[Mesh.ARRAY_NORMAL]=normals
 arr[Mesh.ARRAY_COLOR]=colors
 arr[Mesh.ARRAY_INDEX]=ids
 if not uv.is_empty():arr[Mesh.ARRAY_TEX_UV]=uv
 if not uv2.is_empty():arr[Mesh.ARRAY_TEX_UV2]=uv2
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 if s.mat:mesh.surface_set_material(0,s.mat)
 var node:=Node3D.new()
 node.name="Sliver%02d"%ordinal
 var draw:=MeshInstance3D.new()
 draw.mesh=mesh;draw.transform=xf;draw.cast_shadow=s.shadow
 node.add_child(draw)
 target.add_child(node)
 return {"node":node,"bounds":bounds,"support":support,"used":true,"fixed":false,"source_group":domain,"source_key":s.key,"source_mat":s.mat}
static func build(owner:Node3D,blade:Node3D,head:Node3D,target:Node3D,hit:Vector3)->Array:
 var inv:=owner.global_transform.affine_inverse()
 var metal:Array=[]
 var ornaments:Array=[]
 var handles:Array=[]
 _collect(metal,blade,inv)
 _collect(ornaments,head,inv)
 _collect(handles,owner.get_node_or_null("WeaponGrip"),inv)
 if metal.is_empty() and ornaments.is_empty() and handles.is_empty():return []
 # Head fittings and scrollwork can live under either source branch. Distinguish
 # smaller fitted surfaces from the dominant blade, without relying on species.
 if not metal.is_empty():
  var top:=0.
  for s:Source in metal:top=maxf(top,s.gross)
  var primary:Array=[]
  for s:Source in metal:
   if s.gross>=top*.12:primary.append(s)
   else:ornaments.append(s)
  metal=primary
 if metal.is_empty():metal=ornaments.duplicate()
 var handlebox:=_box(handles) if not handles.is_empty() else AABB()
 var pommel:Array=[]
 var grip:Array=[]
 var guard:Array=[]
 for s:Source in handles:
  var h:=s.box.get_center().x
  var u:=(h-handlebox.position.x)/maxf(.01,handlebox.size.x)
  var key:=s.key.to_lower()
  if u<.22 or "pommel" in key:pommel.append(s)
  elif u>.71 or "guard" in key:guard.append(s)
  else:grip.append(s)
 var body:Array=metal if not metal.is_empty() else handles
 var allbox:=_box(body)
 if not ornaments.is_empty():allbox=allbox.merge(_box(ornaments))
 if not handles.is_empty():allbox=allbox.merge(handlebox)
 var sections:=[pommel,grip,guard,body,ornaments]
 var names:=["pommel","grip","guard","body","ornament"]
 var boxes:Array=[]
 for g:Array in sections:boxes.append(_box(g) if not g.is_empty() else allbox)
 var rng:=RandomNumberGenerator.new()
 rng.seed=93117+roundi(hit.x*163.)+roundi(hit.z*593.)+body.size()*13
 var cache:Dictionary={}
 var result:Array=[]
 var by_group:Dictionary={}
 var scale:=clampf(allbox.size.length()*.047,.060,.136)
 # Fourteen small fittings, thirty structural flakes and eighteen fitted/decor
 # flakes. Empty groups fall back to the intact blade surface, never a prefab.
 for i in COUNT:
  var part:=0 if i<3 else (1 if i<9 else (2 if i<BUDGET_GRIP else (3 if i<46 else 4)))
  if (sections[part] as Array).is_empty():part=3
  var g:Array=sections[part]
  var b:AABB=boxes[part]
  var want:=b.position+b.size*Vector3(fposmod(.19+i*.61803399,1.),fposmod(.42+i*.41421356,1.),fposmod(.31+i*.73205081,1.))
  var rad:=rng.randf_range(.58,1.36)*scale
  if part<3:rad=clampf(rad*.58,.025,.075)
  for trial in 5:
   var source:=_source(g,rng,want,b)
   var shard:=_sample(source,cache,target,rng,want,rad,result.size(),names[part])
   source.used+=1
   if not shard.is_empty():
    var node:Node3D=shard.node
    node.set_meta("source_group",names[part])
    node.set_meta("source_key",source.key)
    result.append(shard)
    by_group[names[part]]=int(by_group.get(names[part],0))+1
    break
 target.set_meta("source_mesh_count",metal.size()+ornaments.size()+handles.size())
 target.set_meta("whole_burst_sources",by_group)
 target.set_meta("split_mesh_count",result.size())
 return result


