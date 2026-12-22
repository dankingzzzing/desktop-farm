extends RefCounted
## Roof edits/rebuilds replace meshes. Re-read the actual outer vertices once
## per exterior revision so rotated, upgraded and relocated halls drip at gutters.
var land:Node3D
var stamp:=Vector2i(-1,-1)
var coatings:Array[Dictionary]=[]
var _last_wet:=-1.

func sync(owner:Node3D,wet:float)->void:
 var hall:Node3D=land.lapidary_workshop
 var forge:Node3D=land.forge_workshop
 var arch:Node3D=hall.architecture if is_instance_valid(hall) and hall.placed else null
 var tiles:Node3D=forge.get_node_or_null("WorkshopRoof") if is_instance_valid(forge) else null
 var now:=Vector2i(arch.get_instance_id()%2147483647 if is_instance_valid(arch) else 0,tiles.get_instance_id()%2147483647 if is_instance_valid(tiles) else 0)
 if now!=stamp:
  stamp=now
  coatings.clear();_last_wet=-1.
  for i in range(owner.edges.size()-1,-1,-1):
   if owner.edges[i].role in ["j8_forge","j8_lapidary"]:
    owner._rate-=float(owner.edges[i].rate)
    owner.edges.remove_at(i)
  if is_instance_valid(arch):_sample(owner,arch,"j8_lapidary",false)
  if is_instance_valid(tiles):_sample(owner,tiles,"j8_forge",true)
  if is_instance_valid(owner.get_parent().impact_field):owner.get_parent().refresh_collision()
 if absf(wet-_last_wet)<.008 and wet!=0. and wet!=1.:return
 if wet==_last_wet:return
 _last_wet=wet
 for item in coatings:
  var mat:StandardMaterial3D=item.material
  mat.roughness=lerpf(item.dry,maxf(.24,float(item.dry)*.46),wet)
  mat.metallic_specular=lerpf(item.specular,.58,wet)

func _sample(owner:Node3D,root:Node3D,role:String,forge:bool)->void:
 var points:=PackedVector3Array()
 for node:Node in root.find_children("*","MeshInstance3D",true,false):
  var n:=node as MeshInstance3D
  var id:=String(n.name).to_lower()
  # Materials explicitly opt in, or belong to existing shingle / exposed
  # roof batches. Do not wet interior beams, glass, stone specimens or tools.
  if not (n.get_meta("weather_roof",false) or id=="roof" or id.begins_with("shingle") or id.begins_with("roofclay") or id in ["roofpatina","rooftimber","rooftimberlight","vaultpatina","vaultclay"]):continue
  if not n.mesh:continue
  n.layers|=owner.get_parent().RAIN_RECEIVER
  for j in n.mesh.get_surface_count():
   var mat:=n.get_active_material(j) as StandardMaterial3D
   if mat:
    if not mat.has_meta("wx_dry"):mat.set_meta("wx_dry",mat.roughness);mat.set_meta("wx_dry_spec",mat.metallic_specular)
    coatings.append({"material":mat,"dry":mat.get_meta("wx_dry"),"specular":mat.get_meta("wx_dry_spec")})
   var vs:PackedVector3Array=n.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX]
   var t:=root.global_transform.affine_inverse()*n.global_transform
   for v in vs:points.append(t*v)
 if points.size()<4:return
 # The porch runs off its forward edge; don't extend pitched side elevations
 # under the porch deck. Both rectangles are measured from live geometry.
 if forge:
  var main:=PackedVector3Array();var porch:=PackedVector3Array()
  for p in points:
   if p.z<1.65 or p.y>2.49:main.append(p)
   if p.z>1.65 and p.y<2.53:porch.append(p)
  _edge_at(owner,root,main,0,-1.,role);_edge_at(owner,root,main,0,1.,role)
  _edge_at(owner,root,porch,2,1.,role)
 else:
  var xx:=_edge_heights(points,0);var zz:=_edge_heights(points,2)
  var axis:=0 if minf(xx.x,xx.y)<=minf(zz.x,zz.y)+.05 else 2
  var hh:=xx if axis==0 else zz
  # The Level I shed only drains its low side.
  if hh.x<=hh.y+.30:_edge_at(owner,root,points,axis,-1.,role)
  if hh.y<=hh.x+.30:_edge_at(owner,root,points,axis,1.,role)

func _edge_heights(pts:PackedVector3Array,axis:int)->Vector2:
 var lo:=INF;var hi:=-INF
 for v in pts:lo=minf(lo,v[axis]);hi=maxf(hi,v[axis])
 var a:=INF;var b:=INF
 for v in pts:
  if v[axis]<=lo+.04:a=minf(a,v.y)
  if v[axis]>=hi-.04:b=minf(b,v.y)
 return Vector2(a,b)

func _edge_at(owner:Node3D,root:Node3D,pts:PackedVector3Array,axis:int,side:float,role:String)->void:
 if pts.size()<4:return
 var other:=2 if axis==0 else 0
 var edge:=-INF;var lo:=INF;var hi:=-INF
 for v in pts:edge=maxf(edge,v[axis]*side)
 var y:=INF
 for v in pts:
  if v[axis]*side<edge-.055:continue
  y=minf(y,v.y);lo=minf(lo,v[other]);hi=maxf(hi,v[other])
 if not y<INF or hi-lo<.08:return
 var a:=Vector3.ZERO;var b:=a
 a[axis]=(edge+.018)*side;a.y=y-.014;a[other]=lo+.03
 b=a;b[other]=hi-.03
 owner._edge(root.to_global(a),root.to_global(b),role)
 owner.edges[-1].anchor=root;owner.edges[-1].local_a=a;owner.edges[-1].local_b=b
