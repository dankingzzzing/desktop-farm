extends RefCounted

# Expanded wilderness. The authored island meshes stay untouched: this script
# grows new land beyond the existing coastline and lets the island's own ground
# sit on top of it, so nothing has to be re-cut or welded.
#
# The expansion uses radial ground rows ending at the embankment lip.
# Its surface sits three centimetres below the authored island. Every vertex reads
# world.height_at(), so the meadow, the stream valley and the new mountain ring
# (baked into assets/terrain/wilds_lift.png) share one continuous surface.

const Land = preload("res://scripts/compact_land.gd")
const STREAM = preload("res://scripts/valley_stream.gd")

const CENTRE := Vector2(-2.74, -9.78)
# Radial growth of the map per compass direction: tallest country to the north,
# a short apron to the south so the farm still reads from the default camera.
const GROW := [
 [0.0, 1.80], [40.0, 1.80], [70.0, 1.72], [100.0, 1.62], [130.0, 1.70],
 [165.0, 1.95], [200.0, 2.30], [235.0, 2.62], [270.0, 2.95],
 [305.0, 2.78], [335.0, 2.40], [360.0, 1.80]]
const MESH_SCALE := 1.06
const GRID_MIN := Vector2(-59.0, -57.0)
const GRID_MAX := Vector2(47.0, 35.0)
const SURFACE_DROP := .03
const SHORE_STEPS := 256
const LANDING_ANGLE := 1.22

const LAKE_CENTRE := Vector2(-12.0, -38.0)
const LAKE_A := 34.0
const LAKE_B := 13.5
const LAKE_ROT := -0.10
const LAKE_Y := 2.72
const OUTLET := Vector2(-20.67,-21.97)

# One analytic outline shared by the water surface, the shoreline dressing and
# the scattering filters, so the three can never disagree.
static func lake_radius(theta: float) -> float:
 var phi := theta - LAKE_ROT
 var span := 1.0 / sqrt(pow(cos(phi) / LAKE_A, 2.0) + pow(sin(phi) / LAKE_B, 2.0))
 span *= (1.0 + 0.085 * sin(3.0 * theta + 1.1) + 0.042 * sin(5.0 * theta - 0.4) + 0.022 * sin(7.0 * theta + 2.2))
 # A lobe toward the creek head reaches into the dug outlet channel, so the lake
 # surface itself runs into the stream instead of stopping at a bank.
 var to_outlet := angle_difference(theta, 2.30)
 return span + 5.0 * exp(-pow(to_outlet / 0.24, 2.0))

static func signed_shore(p: Vector2) -> float:
 var offset:=p-LAKE_CENTRE
 if absf(offset.x)>43. or absf(offset.y)>22.:return 30.
 return offset.length()-lake_radius(offset.angle())

static func in_lake(p: Vector2) -> bool:
 return signed_shore(p)<=0.

static func in_lake_margin(p: Vector2,margin: float) -> bool:
 return signed_shore(p)<=margin

static func level(p: Vector2) -> float:
 var distance:=p.distance_to(OUTLET)
 if distance>4.5:return LAKE_Y
 var stream:=STREAM.sample(p)
 var channel:=1.-smoothstep(.08,.78,stream.x)
 var approach:=1.-smoothstep(.85,4.5,distance)
 return lerpf(LAKE_Y,stream.y,channel*approach)

static func landing_deck(distance: float) -> float:
 return LAKE_Y+lerpf(.94,.49,clampf(distance/3.65,0.,1.))

static func shape_bed(p: Vector2,original: float) -> float:
 var bed:=_ungraded_bed(p,original)
 # Keep the harbor approach an even grade across the terrain mesh beneath the boards.
 if absf(p.x+5.)>10. or absf(p.y+20.)>9.:return bed
 var outward:=Vector2.from_angle(LANDING_ANGLE)
 var along: Vector2=p-shore_point()
 var distance: float=-along.dot(outward)
 var lateral:=absf(along.dot(Vector2(-outward.y,outward.x)))
 var corridor: float=(1.-smoothstep(1.55,3.20,lateral))*smoothstep(-4.4,-1.8,distance)*(1.-smoothstep(5.6,6.6,distance))
 if corridor<=0.:return bed
 # Match the first plank to the path, then leave room below the deck for terrain triangles.
 var grade:=landing_deck(distance)-lerpf(.10,.34,smoothstep(-.38,.72,distance))
 if distance>.0:grade=lerpf(grade,minf(bed,grade),smoothstep(.02,.80,distance))
 return lerpf(bed,grade,corridor)

static func _ungraded_bed(p: Vector2,original: float) -> float:
 var shore:=signed_shore(p)
 if shore>2.0:return original
 var water:=level(p)
 var bed: float
 if shore<=0.:
  var depth:=lerpf(.025,2.25,smoothstep(0.,6.0,-shore))
  bed=water-depth
 else:
  var shelf:=water+.025+shore*.36
  bed=lerpf(shelf,maxf(original,shelf),smoothstep(.20,2.0,shore))
 var mouth_distance:=p.distance_to(OUTLET)
 if mouth_distance<4.4:
  var stream:=STREAM.sample(p)
  var channel: float=(1.-smoothstep(-.05,.65,stream.x))*(1.-smoothstep(1.5,4.4,mouth_distance))
  # Keep a submerged cut across the shore. Otherwise the shallow shelf becomes a dam.
  bed=lerpf(bed,minf(bed,stream.y-.38),channel)
 return bed

static var _coast := PackedVector2Array()
static var _rim := PackedVector2Array()

static func _growth(deg: float) -> float:
 var a := fposmod(deg, 360.0)
 for i in GROW.size() - 1:
  var s: Array = GROW[i]; var e: Array = GROW[i + 1]
  if a >= float(s[0]) and a <= float(e[0]):
   return lerpf(float(s[1]), float(e[1]), smoothstep(float(s[0]), float(e[0]), a))
 return float(GROW[0][1])

static func coast() -> PackedVector2Array:
 if _coast.is_empty():
  for p in Land.data()["background"]["outline"]:
   _coast.append(Vector2(p[0], p[1]))
 return _coast

# Outer coastline as a star polygon around the island centre. Each bearing gets
# the furthest the authored coast reaches in that direction, so the outline is
# always closed, simple and outside the old island.
static func rim() -> PackedVector2Array:
 if not _rim.is_empty():return _rim
 var points := coast()
 var radii := PackedFloat32Array()
 radii.resize(SHORE_STEPS)
 for b in SHORE_STEPS:
  var dir := Vector2.from_angle(TAU * b / SHORE_STEPS)
  var best := 0.0
  for p in points:
   best = maxf(best, (p - CENTRE).dot(dir))
  radii[b] = maxf(best, 8.0)
 for _pass in 5:
  var copy := radii.duplicate()
  for b in SHORE_STEPS:
   radii[b] = (copy[(b - 1 + SHORE_STEPS) % SHORE_STEPS] + copy[b] * 2.0
    + copy[(b + 1) % SHORE_STEPS]) * .25
 var lowest := INF
 var furthest := 0.0
 for b in SHORE_STEPS:
  var dir := Vector2.from_angle(TAU * b / SHORE_STEPS)
  var growth := _growth(rad_to_deg(TAU * b / SHORE_STEPS))
  var reach := maxf(radii[b] * growth * MESH_SCALE, 3.0)
  var limit_x: float=(GRID_MAX.x-2.-CENTRE.x)/dir.x if dir.x>.001 else (GRID_MIN.x+2.-CENTRE.x)/dir.x if dir.x<-.001 else INF
  var limit_z: float=(GRID_MAX.y-2.-CENTRE.y)/dir.y if dir.y>.001 else (GRID_MIN.y+2.-CENTRE.y)/dir.y if dir.y<-.001 else INF
  var corner_blend:=clampf(.5+.5*(limit_z-limit_x)/6.,0.,1.)
  var limit:=minf(limit_x,limit_z)
  if is_finite(limit_x) and is_finite(limit_z):
   limit=lerpf(limit_z,limit_x,corner_blend)-6.*corner_blend*(1.-corner_blend)
  var blend:=clampf(.5+.5*(limit-reach)/4.5,0.,1.)
  reach=lerpf(limit,reach,blend)-4.5*blend*(1.-blend)
  lowest = minf(lowest, reach)
  furthest = maxf(furthest, reach)
  _rim.append(CENTRE + dir * reach)
 print("[wilds] outline radius %.1f..%.1f" % [lowest, furthest])
 return _rim

static func contains(point: Vector2) -> bool:
 return Geometry2D.is_point_in_polygon(point, rim())

static func _slope(world: Node3D, p: Vector2) -> float:
 var e := .6
 var dx: float = world.height_at(p.x - e, p.y) - world.height_at(p.x + e, p.y)
 var dz: float = world.height_at(p.x, p.y - e) - world.height_at(p.x, p.y + e)
 return Vector2(dx, dz).length() / (2.0 * e)

static func build(world: Node3D) -> void:
 var outline := rim()
 if outline.size() < 8:return
 # Radial rows share the exact outer vertices with the embankment.
 var vertices:=PackedVector3Array()
 var normals:=PackedVector3Array()
 var uvs:=PackedVector2Array()
 var indices:=PackedInt32Array()
 var count:=outline.size()
 const ROWS:=54
 var outside_heights:=PackedFloat32Array()
 for row in ROWS+1:
  var fraction:=maxf(.0001,float(row)/ROWS)
  for point in outline:
   var at:=CENTRE.lerp(point,fraction)
   var y: float=world.height_at(at.x,at.y)-SURFACE_DROP
   vertices.append(Vector3(at.x,y,at.y))
   normals.append(world.meadow_normal(at.x,at.y))
   uvs.append(at*.15)
   if row==ROWS:outside_heights.append(y)
 for row in ROWS:
  for i in count:
   var next:=(i+1)%count
   var a:=row*count+i
   var b:=(row+1)*count+i
   var c:=(row+1)*count+next
   var d:=row*count+next
   indices.append_array(PackedInt32Array([a,b,c,a,c,d]))
 var arrays := []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_TEX_UV] = uvs
 arrays[Mesh.ARRAY_INDEX] = indices
 var mesh := ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
 var node := MeshInstance3D.new()
 node.name = "WildsGround"
 node.mesh = mesh
 node.material_override = world.ground_material
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 world.ground_root.add_child(node)
 _desktop_pasture(world,vertices,indices)
 # J9: carry the full-mode ground into real rolling hills, instead of ending
 # the camera view at the playable map's sheer cutaway.
 preload("res://scripts/j9_valley_apron.gd").build(world,outline,outside_heights,CENTRE)
 world.creek_crossing=preload("res://scripts/j9_creek_crossing.gd").new()
 world.ground_root.add_child(world.creek_crossing);world.creek_crossing.build(world)
 _lake(world,vertices)

# Clip the real wilderness triangles to the desktop farm envelope; no
# duplicated support in full-world view, and no flat floating island.
static func _clip_desktop(poly:Array[Vector3],axis:int,limit:float,sign_value:float)->Array[Vector3]:
 var result:Array[Vector3]=[]
 if poly.is_empty():return result
 var previous:Vector3=poly[-1];var prev_inside:bool=(previous[axis]-limit)*sign_value>=0.
 for current:Vector3 in poly:
  var current_inside:bool=(current[axis]-limit)*sign_value>=0.
  if current_inside!=prev_inside:
   result.append(previous.lerp(current,clampf((limit-previous[axis])/(current[axis]-previous[axis]),0.,1.)))
  if current_inside:result.append(current)
  previous=current;prev_inside=current_inside
 return result

static func _desktop_pasture(world:Node3D,vertices:PackedVector3Array,indices:PackedInt32Array)->void:
 var mesh:=SurfaceTool.new();mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(0,indices.size(),3):
  var tri:Array[Vector3]=[vertices[indices[i]],vertices[indices[i+1]],vertices[indices[i+2]]]
  var bounds:Rect2=world.Layout.WEST_PASTURE_BOUNDS
  if tri.all(func(p):return p.x>bounds.end.x) or tri.all(func(p):return p.x<bounds.position.x) or tri.all(func(p):return p.z<bounds.position.y) or tri.all(func(p):return p.z>bounds.end.y):continue
  tri=_clip_desktop(tri,0,bounds.position.x,1.)
  tri=_clip_desktop(tri,0,bounds.end.x,-1.)
  tri=_clip_desktop(tri,2,bounds.position.y,1.)
  tri=_clip_desktop(tri,2,bounds.end.y,-1.)
  for j in range(1,tri.size()-1):
   for p in [tri[0],tri[j],tri[j+1]]:
    mesh.set_uv(Vector2(p.x,p.z)*.15)
    mesh.add_vertex(p)
 mesh.generate_normals()
 var ground:=MeshInstance3D.new();ground.name="DesktopWestPasture"
 ground.mesh=mesh.commit();ground.material_override=world.ground_material;ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 world.ground_root.add_child(ground);world.desktop_pasture_ground=ground;ground.hide()

static func _lake_bank(theta: float,offset: float) -> Vector2:
 return LAKE_CENTRE+Vector2.from_angle(theta)*(lake_radius(theta)+offset)

static func _lake(world: Node3D,land: PackedVector3Array) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var steps:=160
 var rings:=20
 for ring in range(rings+1):
  var radius_factor:=maxf(.0001,float(ring)/rings)
  for i in steps:
   var theta:=TAU*i/steps
   var point:=LAKE_CENTRE+Vector2.from_angle(theta)*lake_radius(theta)*radius_factor
   var y:=level(point)
   var depth:=clampf(y-world.height_at(point.x,point.y),0.,2.5)
   st.set_color(Color(radius_factor,depth/2.5,0.))
   st.set_uv(point*.16)
   st.set_normal(Vector3.UP)
   st.add_vertex(Vector3(point.x,y,point.y))
 for ring in rings:
  for i in steps:
   var next:=(i+1)%steps
   var a:=ring*steps+i
   var b:=(ring+1)*steps+i
   var c:=(ring+1)*steps+next
   var d:=ring*steps+next
   for index in [a,b,c,a,c,d]:st.add_index(index)
 var node:=MeshInstance3D.new()
 node.name="WildsLake"
 node.mesh=st.commit()
 node.material_override=world.lake_water_material
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 world.add_child(node)
 var margin:=preload("res://scripts/lake_margins.gd").new(_lake_bank,LAKE_Y,CENTRE,rim(),land)
 _lake_shore(world,margin)
 margin.mount(node)
 _natural_bend(world)
 _mill_terrace(world)

# A pebbly, planted shoreline sells the water edge better than a bare cut.
static func _lake_shore(world: Node3D,margin: RefCounted) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = 771203
 for i in 44:
  var theta := TAU * i / 44.0 + rng.randf_range(-.03, .03)
  var r := lake_radius(theta) + rng.randf_range(.25, .95)
  var p: Vector2 = LAKE_CENTRE + Vector2(cos(theta), sin(theta)) * r
  if world.height_at(p.x, p.y) < LAKE_Y + .28:continue
  # keep the stream mouth clear so lake and creek read as one water body
  if STREAM.sample(p).x < 1.15:continue
  if rng.randf() < .30:
   var bush: Node3D = world.model("bush", world.ground_position(p), rng.randf_range(.42, .72),
    rng.randf() * TAU)
   bush.name = "LakeBush%d" % i
  else:
   var rock: Node3D = world.model("rock_%d" % (i % 3),
    world.ground_position(p) - Vector3(0, .05, 0), rng.randf_range(.30, .68), rng.randf() * TAU)
   rock.scale.y *= .72
   rock.name = "LakeStone%d" % i
   if p.distance_to(shore_point())>8. and p.distance_to(OUTLET)>6.:margin.socket(theta,rock)

# Bend the GLB at its root as a single silhouette. The trunk and the two leaf
# meshes must agree; the gameplay parent retains its exact position and radius.
# A world-space lean points to the light even on a randomly rotated tree.
static func tree_habit(tree: Node3D, height: float, spread: float, lean: Vector2) -> void:
 var profile := Basis(Vector3.RIGHT*spread,Vector3(lean.x,height,lean.y),Vector3.BACK*spread)
 var shape := Transform3D(tree.basis.inverse()*profile*tree.basis,Vector3.ZERO)
 for part in tree.get_children():
  if part is Node3D:part.transform=shape*part.transform

# Each stand has a sheltered high side, an open shoulder and one low scallop
# facing the meadow. Suppress the second crown when two roots grow very close.
static func _woodline(tree: Node3D,p: Vector2,centre: Vector2,edge: Vector2,roots: Array[Vector2]) -> void:
 var delta:=p-centre
 var shelter:=1.-smoothstep(1.2,7.7,delta.length()+delta.dot(edge)*.42)
 var gap:=smoothstep(1.1,3.6,absf(delta.dot(edge.orthogonal())-1.6))
 var light:=delta.normalized()
 var separation:=2.0
 for other in roots:
  var distance:=other.distance_to(p)
  if distance>=separation:continue
  separation=distance
  light=other.direction_to(p)
 var room:=smoothstep(.22,1.85,separation)
 var age:=(.26+.74*shelter)*(.62+.38*gap)*(.26+.74*room)
 tree_habit(tree,.59+.65*age,.57+.50*age,(light*.073+edge*.022)*(1.1-age*.50))
 roots.append(p)

# Only loose, low relief gravel below large outcrops. The parent boulder
# remains the sole solid object. Gravity gives the chips a direction.
static func _scree(world: Node3D,p: Vector2,radius: float,route: PackedVector2Array) -> void:
 var downhill:=Vector2(world.height_at(p.x-.5,p.y)-world.height_at(p.x+.5,p.y),
  world.height_at(p.x,p.y-.5)-world.height_at(p.x,p.y+.5)).normalized()
 var across:=downhill.orthogonal()
 for chip: Vector3 in [Vector3(.83,.30,1.18),Vector3(.94,.06,.78),Vector3(1.30,.38,.53)]:
  var at:=p+(downhill*chip.x+across*chip.y)*radius
  if not contains(at) or Land.contains(at) or in_lake_margin(at,.9) or STREAM.sample(at).x<.5:continue
  if world.Layout.FIELD_LAND.grow(.45).has_point(at) or world.Layout.outpost_reserved(at) or _compact_road_keepout(world,at):continue
  if harbor_route_distance(at,route)<1.3 or _slope(world,at)>.55:continue
  var pebble: Node3D=world.model("verge_pebble_1",world.ground_position(at)-Vector3.UP*.05,
   chip.z,downhill.angle()+chip.x)
  pebble.set_meta("batchable",true)

static func _compact_road_keepout(world:Node3D,p:Vector2)->bool:
 # Keep newly available woodland behind player-owned paths and furnishings.
 var account:=world.get_node_or_null("/root/Farm")
 if account:
  if account.yard.overlaps(Rect2(p-Vector2.ONE*1.25,Vector2.ONE*2.5)):return true
  for item:Dictionary in account.progress_data.get("decor",[]):
   var radius:float=account.journey.DECOR.get(item.get("key",""),{}).get("radius",.4)
   if p.distance_to(Vector2(item.x,item.z))<radius+1.25:return true
 # Freight and pasture circulation now leave the original island. Woodland
 # roots are selected outside their actual public road envelope.
 if p.x< -42. or p.x>34. or p.y< -15. or p.y>22.:return false
 return preload("res://scripts/road_clearance.gd").edge_distance(p)<1.15

static func dress(world: Node3D, rng: RandomNumberGenerator) -> void:
 var island := coast()
 var fields: Rect2=world.Layout.FIELD_LAND.grow(.45)
 var trees := 0
 var rocks := 0
 var limit := 144
 var harbor_path:=harbor_route()
 var centres: Array[Vector2] = []
 for attempt in 1400:
  if centres.size() >= 11:break
  var p := Vector2(rng.randf_range(GRID_MIN.x, GRID_MAX.x),
   rng.randf_range(GRID_MIN.y, GRID_MAX.y))
  if not contains(p):continue
  if _compact_road_keepout(world,p):continue
  if fields.has_point(p) or world.Layout.outpost_reserved(p) or Geometry2D.is_point_in_polygon(p, island):continue
  if in_lake(p):continue
  var h: float = world.height_at(p.x, p.y)
  if h < 1.4 or h > 13.0:continue
  if _slope(world, p) > .50:continue
  var spaced := true
  for c in centres:
   if c.distance_to(p) < 10.0:spaced = false;break
  if spaced:centres.append(p)
 for centre in centres:
  if trees >= limit:break
  var roots: Array[Vector2]=[]
  var edge:=centre.direction_to(CENTRE)
  for j in 52:
   if trees >= limit:break
   var p: Vector2 = centre + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 7.5
   if not contains(p):continue
   if _compact_road_keepout(world,p):continue
   if fields.has_point(p) or world.Layout.outpost_reserved(p) or Geometry2D.is_point_in_polygon(p, island):continue
   if in_lake(p):continue
   var h: float = world.height_at(p.x, p.y)
   if h < 1.0 or h > 17.0:continue
   if _slope(world, p) > .78:continue
   if rng.randf() < .18:continue
   var size := rng.randf_range(.72, 1.40) * lerpf(1.0, .72, clampf(h / 18.0, 0.0, 1.0))
   if p.distance_to(world.Layout.MILL)<3.8:continue
   var tree: Node3D = world.model("oak_%d" % (rng.randi() % 3),
    world.ground_position(p), size, rng.randf() * TAU)
   tree.name = "WildsTree%d" % trees
   _woodline(tree,p,centre,edge,roots)
   # Local fern colonies, not another uniform carpet. Their feet follow the
   # slope and steer clear of the cultivated land, path and shoreline.
   if roots.size() in [2,7,14,24]:
    var fan:=centre.direction_to(p)
    for offset in [Vector2(.39,.16),Vector2(.69,-.06),Vector2(.42,-.29)]:
     var toe: Vector2=p+fan*offset.x+fan.orthogonal()*offset.y
     if not contains(toe) or fields.has_point(toe) or world.Layout.outpost_reserved(toe):continue
     if Land.contains(toe) or in_lake_margin(toe,1.) or STREAM.sample(toe).x<.65:continue
     if _slope(world,toe)>.45 or harbor_route_distance(toe,harbor_path)<1.25:continue
     world.model("woodland_fern",world.ground_position(toe),1.36-offset.x+offset.y,fan.angle()+offset.y*4.)
   for mesh in tree.find_children("*","MeshInstance3D",true,false):
    mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   trees += 1
 for attempt in 2600:
  if rocks >= 80:break
  var p := Vector2(rng.randf_range(GRID_MIN.x, GRID_MAX.x),
   rng.randf_range(GRID_MIN.y, GRID_MAX.y))
  if not contains(p):continue
  if _compact_road_keepout(world,p):continue
  if fields.has_point(p) or world.Layout.outpost_reserved(p) or Geometry2D.is_point_in_polygon(p, island):continue
  if in_lake(p):continue
  var h: float = world.height_at(p.x, p.y)
  if h < 5.0:continue
  if _slope(world, p) < .25:continue
  if rng.randf() < .55:continue
  var rock: Node3D = world.model("rock_%d" % (rng.randi() % 3),
   world.ground_position(p) - Vector3(0, .06, 0), rng.randf_range(.55, 1.5), rng.randf() * TAU)
  rock.name = "WildsRock%d" % rocks
  if rock.scale.x>.94:_scree(world,p,rock.scale.x,harbor_path)
  rocks += 1
 print("[wilds] forest patches %d trees %d rocks %d" % [centres.size(), trees, rocks])

 preload("res://scripts/valley_outlook.gd").new().build(world,tree_habit)

 # Sparse woodland sward. The farm keeps its own denser meadow; the far slopes
 # only need enough tufts to stop the ground reading as bare paint.
 var blade: Mesh = world._short_grass_mesh(8)
 var chunk_size := 16.0
 for cz in 6:
  for cx in 6:
   var transforms: Array[Transform3D] = []
   for j in 110:
    var p := Vector2(GRID_MIN.x + cx * chunk_size + rng.randf() * chunk_size,
     GRID_MIN.y + cz * chunk_size + rng.randf() * chunk_size)
    if not contains(p):continue
    if fields.has_point(p) or world.Layout.outpost_reserved(p) or Geometry2D.is_point_in_polygon(p, island):continue
    if in_lake(p) or (p.x>-15. and p.x<1. and p.y>-30. and p.y<-6. and harbor_route_distance(p,harbor_path)<1.03):continue
    var h: float = world.height_at(p.x, p.y)
    if h < .6 or h > 16.0:continue
    if _slope(world, p) > .70:continue
    if rng.randf() > clampf(1.0 - (h - 2.0) / 18.0, .16, .92):continue
    var size := rng.randf_range(.85, 1.35)
    transforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(
     Vector3(size, size * .85, size)), Vector3(p.x, h - .006, p.y)))
   if transforms.is_empty():continue
   var chunk: MultiMeshInstance3D = world._instances(transforms, blade, world.forest_grass_material, false)
   chunk.name = "WildsSward_%d_%d" % [cx, cz]
   chunk.extra_cull_margin = .5
   world.grass_chunks.append(chunk)

static func shore_point() -> Vector2:
 var direction:=Vector2.from_angle(LANDING_ANGLE)
 return LAKE_CENTRE+direction*(lake_radius(LANDING_ANGLE)+2.9)

static func harbor_route() -> PackedVector2Array:
 var berth:=shore_point()
 var outward:=Vector2.from_angle(LANDING_ANGLE)
 return PackedVector2Array([
  Vector2(-.50,-6.35),Vector2(-2.18,-6.45),Vector2(-2.28,-8.19),Vector2(-2.28,-11.76),Vector2(-2.57,-13.98),
  Vector2(-3.57,-16.12),berth+outward*3.21,berth+outward*1.58,berth-outward*.18
 ])

static func harbor_route_distance(point: Vector2,route: PackedVector2Array) -> float:
 var distance:=INF
 for i in route.size()-1:
  var near:=Geometry2D.get_closest_point_to_segment(point,route[i],route[i+1])
  distance=minf(distance,point.distance_to(near))
 return distance

static func _natural_bend(world: Node3D) -> void:
 for i in 24:
  var theta:=LANDING_ANGLE-.26+i*.023
  var direction:=Vector2.from_angle(theta)
  var point:=LAKE_CENTRE+direction*(lake_radius(theta)+.30+sin(i*1.6)*.35)
  if not contains(point):continue
  if i%4==0:
   world.model("bank_reeds",world.ground_position(point),.57+sin(i)*.11,i*.61)
  elif i%4==1:
   var stone: Node3D=world.model("rock_%d"%(i%3),world.ground_position(point)-Vector3.UP*.08,.31+i%3*.09,i*.70)
   stone.scale.y*=.58
  elif i%4==2:
   var dry:=point+direction*.82
   world.model("woodland_fern",world.ground_position(dry),.55,i*.85)
 var outline:=rim()
 for i in range(9,outline.size(),17):
  var point: Vector2=outline[i].lerp(CENTRE,.052+sin(i*.2)*.013)
  if in_lake_margin(point,1.0):continue
  var stone: Node3D=world.model("rock_%d"%(i%3),world.ground_position(point)-Vector3.UP*.10,.45+.12*sin(i),i*.7)
  stone.scale*=Vector3(1.30,.63,.81)
  var inward:=point.lerp(CENTRE,.026)
  world.model("woodland_fern",world.ground_position(inward),.55,i*.31)

static func _mill_terrace(world: Node3D) -> void:
 var mill: Vector2=world.Layout.MILL
 for i in 11:
  var angle:=.22+float(i)*.45
  var radius:=2.0+sin(i*1.2)*.18
  var p:=mill+Vector2.from_angle(angle)*radius
  if p.y>mill.y+.85 and absf(p.x-mill.x)<1.25:continue
  var rock: Node3D=world.model("rock_%d"%(i%3),world.ground_position(p)-Vector3.UP*.18,.56+i%4*.085,-angle+.3)
  rock.name="MillTerraceStone%d"%i
  rock.scale*=Vector3(1.50,.67,.72)
 for centre in [mill+Vector2(-2.75,1.6),Vector2(-30.1,-12.8),Vector2(-31.8,-19.3),Vector2(20.7,-23.3)]:
  for i in 5:
   var p: Vector2=centre+Vector2.from_angle(i*2.4)*(.40+i*.27)
   if in_lake_margin(p,.4) or not contains(p):continue
   world.model("woodland_flowers" if i%2==0 else "woodland_fern",world.ground_position(p),.45+i*.055,i*.78)
 var lookout:=Vector2(-29.2,-14.5)
 world.model("bench",world.ground_position(lookout),.84,2.45)
 world.model("forest_log",world.ground_position(lookout+Vector2(-1.7,-.95)),.76,.38)
