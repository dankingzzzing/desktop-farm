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
 var deck_faces:=PackedVector3Array()
 var forge_structure:=PackedVector3Array()
 for node:Node in root.find_children("*","MeshInstance3D",true,false):
  var n:=node as MeshInstance3D
  var id:=String(n.name).to_lower()
  # Materials explicitly opt in, or belong to existing shingle / exposed
  # roof batches. Do not wet interior beams, glass, stone specimens or tools.
  # Team roof is a single GLB mesh. Only its six exposed clay surfaces and
  # ridge are wettable; the underside provides the measured structural eaves.
  var joined:=forge and id=="forgeroof_art"
  if not (joined or n.get_meta("weather_roof",false) or id=="roof" or id.begins_with("shingle") or id.begins_with("roofclay") or id in ["roofpatina","rooftimber","rooftimberlight","vaultpatina","vaultclay"]):continue
  if not n.mesh:continue
  n.layers|=owner.get_parent().RAIN_RECEIVER
  if not forge and id=="roof" and n.get_meta("weather_roof",false):
   var relative:Transform3D=root.global_transform.affine_inverse()*n.global_transform
   for v in n.mesh.get_faces():deck_faces.append(relative*v)
  for j in n.mesh.get_surface_count():
   var mat:=n.get_active_material(j) as StandardMaterial3D
   var surface:=String(mat.resource_name).to_lower() if mat else ""
   if joined and surface!="under" and surface not in ["tile0","tile1","tile2","tile3","tile4","tile5","ridge"]:continue
   if mat and not (joined and surface=="under"):
    if joined and not n.get_surface_override_material(j):
     # Do not modify the imported shared resource or dry stock elsewhere.
     mat=mat.duplicate() as StandardMaterial3D;n.set_surface_override_material(j,mat)
    if not mat.has_meta("wx_dry"):mat.set_meta("wx_dry",mat.roughness);mat.set_meta("wx_dry_spec",mat.metallic_specular)
    coatings.append({"material":mat,"dry":mat.get_meta("wx_dry"),"specular":mat.get_meta("wx_dry_spec")})
   if joined and surface!="under":continue
   var vs:PackedVector3Array=n.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX]
   var t:=root.global_transform.affine_inverse()*n.global_transform
   for v in vs:points.append(t*v)
   if joined and surface=="under":
    var ids:PackedInt32Array=n.mesh.surface_get_arrays(j)[Mesh.ARRAY_INDEX]
    if ids.is_empty():
     for v in vs:forge_structure.append(t*v)
    else:
     for ix in ids:forge_structure.append(t*vs[ix])
 if points.size()<4:return
 # The porch runs off its forward edge; don't extend pitched side elevations
 # under the porch deck. Both rectangles are measured from live geometry.
 if forge and not forge_structure.is_empty() and _joined_forge_eaves(owner,root,forge_structure,role):return
 if forge:
  var main:=PackedVector3Array();var porch:=PackedVector3Array()
  for p in points:
   if p.z<1.65 or p.y>2.49:main.append(p)
   if p.z>1.65 and p.y<2.53:porch.append(p)
  _edge_at(owner,root,main,0,-1.,role);_edge_at(owner,root,main,0,1.,role)
  _edge_at(owner,root,porch,2,1.,role)
 elif deck_faces.size() and _deck_eaves(owner,root,deck_faces,role):
  pass
 else:
  var xx:=_edge_heights(points,0);var zz:=_edge_heights(points,2)
  var axis:=0 if minf(xx.x,xx.y)<=minf(zz.x,zz.y)+.05 else 2
  var hh:=xx if axis==0 else zz
  # The Level I shed only drains its low side.
  if hh.x<=hh.y+.30:_edge_at(owner,root,points,axis,-1.,role)
  if hh.y<=hh.x+.30:_edge_at(owner,root,points,axis,1.,role)

## The imported solid comprises a gable, two separate low lean-to skirts and
## a higher central porch. A bounding-box span bridges open air between them.
## Instead read each actual level low edge of a sloping structural triangle.
## Opposite high vertex rejects ridges and thin vertical fascia faces. The two
## skins of each board have the same plan endpoints; drain the lower one.
func _joined_forge_eaves(owner:Node3D,roof:Node3D,tri:PackedVector3Array,role:String)->bool:
 var lips:Dictionary={}
 for i in range(0,tri.size(),3):
  for j in 3:
   var a:=tri[i+j];var b:=tri[i+(j+1)%3];var c:=tri[i+(j+2)%3]
   if absf(a.y-b.y)>.012 or c.y-maxf(a.y,b.y)<.14 or a.distance_to(b)<1.00:continue
   if a.x>b.x+.001 or (absf(a.x-b.x)<.001 and a.z>b.z):
    var tmp:=a;a=b;b=tmp
   var key:=Vector4i(roundi(100.*a.x),roundi(100.*a.z),roundi(100.*b.x),roundi(100.*b.z))
   if not lips.has(key) or a.y<float(lips[key][0].y):lips[key]=[a,b]
 for pair:Array in lips.values():
  var a:Vector3=pair[0];var b:Vector3=pair[1]
  var x:=a.move_toward(b,.03)-Vector3.UP*.009;var z:=b.move_toward(a,.03)-Vector3.UP*.009
  owner._edge(roof.to_global(x),roof.to_global(z),role)
  owner.edges[-1].anchor=roof;owner.edges[-1].local_a=x;owner.edges[-1].local_b=z
 return not lips.is_empty()

## Use the continuous structural deck, not the scatter of decorative slate
## nose tips. A gable spans the same bounding box as a gutter, but no *single
## actual triangle edge* runs across its peaks or gaps. Keep each chosen
## segment's exact XYZ endpoints (including slope) in the live roof frame.
func _deck_eaves(owner:Node3D,root:Node3D,faces:PackedVector3Array,role:String)->bool:
 var bounds:=AABB(faces[0],Vector3.ZERO)
 for p in faces:bounds=bounds.expand(p)
 var best:Array=[]
 var best_span:=-1.
 for ax:int in [0,2]:
  var along:=2 if ax==0 else 0
  var pair:Array=[[],[]]
  var lowest:=[INF,INF]
  for i in range(0,faces.size(),3):
   for j in 3:
    var a:=faces[i+j];var b:=faces[i+(j+1)%3]
    if absf(a[ax]-b[ax])>.025 or absf(a.y-b.y)>.04:continue
    if absf(a[along]-b[along])<bounds.size[along]*.64:continue
    for side in 2:
     var border:float=bounds.position[ax] if side==0 else bounds.end[ax]
     if maxf(absf(a[ax]-border),absf(b[ax]-border))>.105:continue
     var elevation:float=(a.y+b.y)*.5
     if elevation<lowest[side]:lowest[side]=elevation;pair[side]=[a,b]
  if pair[0].is_empty() or pair[1].is_empty():continue
  var coverage:float=minf(pair[0][0].distance_to(pair[0][1]),pair[1][0].distance_to(pair[1][1]))/bounds.size[along]
  if coverage>best_span:best=pair;best_span=coverage
 if best.is_empty():return false
 for k in 2:
  var s:Array=best[k];var a:Vector3=s[0];var b:Vector3=s[1]
  var other:Array=best[1-k]
  if a.y+b.y>other[0].y+other[1].y+.60:continue
  # Skip a few centimetres at each fascia end. Do not lower an entire edge
  # to the minimum Y of unrelated corners as the old AABB fit did.
  var x:=a.move_toward(b,.03)-Vector3.UP*.009
  var z:=b.move_toward(a,.03)-Vector3.UP*.009
  owner._edge(root.to_global(x),root.to_global(z),role)
  owner.edges[-1].anchor=root;owner.edges[-1].local_a=x;owner.edges[-1].local_b=z
 return true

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
