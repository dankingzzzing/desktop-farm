extends RefCounted

# Elliptical drifts (x, z, long radius, cross radius). Leave gaps between
# them: the banks describe the turn before the landing, not a hedge or fence.
const Layout=preload("res://scripts/ranch_layout.gd")
const Wilds=preload("res://scripts/wilds_terrain.gd")
const NORTH := [
 Vector4(-3.6,-10.91,.63,.27), Vector4(-1.06,-11.69,1.02,.36),
 Vector4(-3.86,-13.63,1.20,.47), Vector4(-4.58,-14.41,.50,.29),
 Vector4(-1.39,-14.68,1.51,.54), Vector4(-.30,-15.24,.92,.42),
 Vector4(-4.76,-16.06,.67,.42), Vector4(-2.33,-17.31,1.02,.38),
 Vector4(-6.50,-17.94,1.10,.56), Vector4(-4.51,-19.25,.69,.26),
 Vector4(2.68,-16.61,1.37,.61), Vector4(3.94,-16.96,.78,.34)]
const EAST := [
 Vector4(17.91,-5.92,.98,.22), Vector4(16.02,-5.38,.73,.31),
 Vector4(17.96,-7.01,.42,.23), Vector4(19.83,-5.29,1.14,.19),
 Vector4(20.96,-3.76,.70,.17), Vector4(23.77,-3.81,1.54,.22),
 Vector4(23.86,-5.28,.72,.23), Vector4(26.60,-3.83,.96,.26),
 Vector4(28.60,-4.34,1.72,.41), Vector4(31.97,-4.72,1.16,.38),
 Vector4(16.19,8.50,.87,.35), Vector4(17.94,8.06,.70,.23),
 Vector4(18.98,9.34,1.36,.48), Vector4(22.85,8.32,1.93,.52),
 Vector4(24.08,9.42,.95,.36), Vector4(26.98,8.92,1.52,.72),
 Vector4(29.06,8.43,.78,.37), Vector4(16.74,11.07,1.57,.58),
 Vector4(17.68,12.60,.84,.33)]
# Cooler, overlapping hummocks beyond the paddocks counter the cultivated
# rectangles. Low enough to see over, with breaks toward the mountain ridge.
const FRINGE := [
 Vector4(28.45,-4.88,1.20,.31), Vector4(32.82,-4.17,1.19,.39),
 Vector4(35.45,-3.88,1.72,.74), Vector4(36.22,-5.23,1.23,.62),
 Vector4(34.99,6.43,.96,.39), Vector4(32.51,9.14,2.19,.64),
 Vector4(30.48,9.92,1.43,.56), Vector4(28.54,11.35,1.07,.52),
 Vector4(16.19,12.38,.83,.41)]
const SHADOW := Color("4f7142")
const LIGHT := Color("a8bb60")
const STEM := Color("81934a")

var rng:=RandomNumberGenerator.new()
var surface:=SurfaceTool.new()
var route:=Wilds.harbor_route()
var anchor: Vector3

func build(world: Node3D,parent: Node3D) -> ShaderMaterial:
 var mat:=ShaderMaterial.new()
 mat.shader=preload("res://shaders/meadow_margins.gdshader")
 world._foliage_materials.append(mat)
 _bank(world,parent,mat,false)
 _bank(world,parent,mat,true)
 return mat

func _bank(world: Node3D,parent: Node3D,mat: ShaderMaterial,east: bool) -> void:
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for drift in (EAST+FRINGE if east else NORTH):
  var outer:=east and FRINGE.has(drift)
  var center:=Vector2(drift.x,drift.y)
  # Local seeds: adding a tuft cannot change any other bank or gameplay RNG.
  rng.seed=hash(center)^937062
  var angle:=rng.randf_range(-.25,.25)
  if not east or center.x<18.1:angle+=PI*.42
  var size:=rng.randf_range(.85,1.18)
  var palette:=rng.randf_range(.38,.80) if east else rng.randf_range(.04,.37)
  if outer:
   palette=.04
   size*=1.72
  var count:=roundi(5.+drift.z*6.)
  for i in count:
   var spread:=Vector2.from_angle(i*2.40)*sqrt(float(i)/count)
   var p:=center+(spread*Vector2(drift.z,drift.w)).rotated(angle)
   if not _clear(world,p,east):continue
   # The outer valley is triangulated more coarsely and slightly below the
   # island. Bury the root; do not raise the terrain or add a second floor.
   anchor=world.ground_position(p)-Vector3.UP*(.100 if east else .065)
   var scale_value:=size*lerpf(1.,.65,spread.length_squared())*rng.randf_range(.87,1.15)
   _tuft(scale_value,palette,east and not outer,not outer and (i%3==0 or i==1))
 var patch:=MeshInstance3D.new()
 patch.name="EastFieldMeadow" if east else "NorthLaneMeadow"
 surface.index()
 patch.mesh=surface.commit()
 patch.material_override=mat
 patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 patch.extra_cull_margin=.22
 # Individual tufts fade first. Include the batch radius so culling its
 # centre never pops a tuft that is still close to the walking camera.
 patch.visibility_range_end=26.+patch.mesh.get_aabb().size.length()*.5
 parent.add_child(patch)
 surface.clear()

func _clear(world: Node3D,p: Vector2,east: bool) -> bool:
 if world.homestead.clears_grass(p):return false
 if preload("res://scripts/road_clearance.gd").all_edge(p)<.28:return false
 if not east:
  return Wilds.harbor_route_distance(p,route)>1.09 and not Wilds.in_lake_margin(p,1.5)
 if not Wilds.contains(p):return false
 if Layout.FIELD_LAND.grow(.09).has_point(p) or Layout.FARM_RECT.grow(.30).has_point(p):return false
 for id in Layout.OUTPOSTS:
  var rect: Rect2=Layout.OUTPOSTS[id].rect
  if rect.grow(.15).has_point(p) or Layout.outpost_service(id).distance_to(p)<.77:return false
 for path in Layout.OUTPOST_PATHS:
  for i in path.size()-1:
   if p.distance_to(Geometry2D.get_closest_point_to_segment(p,path[i],path[i+1]))<.67:return false
 return true

func _tuft(s: float,palette: float,east: bool,flower: bool) -> void:
 var start:=rng.randf()*TAU
 var hue:=SHADOW.lerp(LIGHT,palette)
 if not east:hue=hue.lerp(Color("638858"),.45).lightened(.12)
 # Folded, arching leaves with one facet catching the sky. Broad and cool in
 # the hollow; narrow and bright out by the sunlit pastures.
 for j in 6:
  var direction:=Vector3.FORWARD.rotated(Vector3.UP,start+j*2.4)
  var side:=direction.cross(Vector3.UP)*s*(.024 if east else .046)
  var root:=anchor+direction*.023
  var h:=s*rng.randf_range(.26,.43)
  var droop:=rng.randf_range(.29,.89)
  var tip:=root+direction*h*droop+Vector3.UP*h*(1.08-droop*.57)
  var fold:=root+Vector3.UP*h*.73+direction*h*droop*.39
  var mid:=fold+Vector3.UP*.012
  var tint:=hue.lightened(rng.randf_range(.0,.14))
  _tri(root,fold-side,mid,tint)
  _tri(mid,fold-side,tip,tint.lightened(.07))
  _tri(root,mid,fold+side,tint.darkened(.16))
  _tri(fold+side,mid,tip,tint)
 if not flower:return
 var dir:=Vector3.FORWARD.rotated(Vector3.UP,start)
 var edge:=dir.cross(Vector3.UP)
 var top:=anchor+(Vector3.UP*rng.randf_range(.43,.61)+dir*.09)*s
 for v in [dir,edge]:
  var w: Vector3=v*.007*s
  _tri(anchor-w,anchor+w,top+w,STEM)
  _tri(anchor-w,top+w,top-w,STEM)
 if east:
  # Three bent segments with staggered cream awns, not a hard diamond
  # that could be mistaken for an item to collect.
  var seed:=Color("cf9e50").lerp(Color("eed78a"),rng.randf())
  var base:=top
  for k in 3:
   var next:=base+(Vector3.UP*(.054-k*.01)+dir*(.018+k*.017))*s
   for u in [dir,edge]:
    var width: Vector3=u*s*(.023 if k==1 else .015)
    _tri(base-width,next-width,next+width,seed)
    _tri(base-width,next+width,base+width,seed.darkened(.06))
    _tri(base,next+width*1.9+Vector3.UP*.024*s,next,seed.lightened(.25))
    _tri(base,next,next-width*1.45+Vector3.UP*.016*s,seed.lightened(.14))
   base=next
 else:
  # Little cream umbels gather above the cool foliage, never fruit to pick.
  for j in 5:
   var ray:=dir.rotated(Vector3.UP,j*TAU/5.)
   var bud:=top+(ray*.043+Vector3.UP*rng.randf_range(.014,.038))*s
   var right:=ray.cross(Vector3.UP)*.029*s
   _tri(top,bud+right,bud-right,Color("e6dfb2"))
   _tri(bud-right,bud+right,bud+ray*.025*s+Vector3.UP*.014*s,Color("fff5dd"))

func _tri(a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
 surface.set_color(tint.srgb_to_linear())
 surface.set_uv2(Vector2(anchor.x,anchor.z))
 for vertex in [a,b,c]:
  surface.set_uv(Vector2(anchor.y,vertex.y-anchor.y))
  surface.add_vertex(vertex)
