extends RefCounted

# Sheltered reed beds alternate with gravel fans and long breaks of clear bank.
# Bearing, angular half-width and number of sedge roots; a negative count marks
# a gravel bar where a branch has washed up. No solid props or per-frame nodes.
const BEDS := [
 Vector3(.085,.061,8), Vector3(.32,.042,4), Vector3(.53,.088,-6),
 Vector3(.803,.067,11), Vector3(1.672,.070,8),
 Vector3(2.347,.069,-5), Vector3(2.73,.086,13), Vector3(3.08,.043,4),
 Vector3(3.31,.069,-4), Vector3(3.86,.114,11), Vector3(4.20,.087,5),
 Vector3(4.43,.146,16), Vector3(4.98,.087,-4), Vector3(5.28,.104,8),
 Vector3(5.72,.060,9), Vector3(6.01,.055,-3)
]
const NORTH_SHELF:=4.43
var _rng:=RandomNumberGenerator.new()
var _write_faces:=true
var _tool:=SurfaceTool.new()
var _centre: Vector2
var _rim: PackedVector2Array
var _land: PackedVector3Array
var _shore: Callable
var _water: float

func _init(shore: Callable,water: float,centre: Vector2,rim: PackedVector2Array,land: PackedVector3Array) -> void:
 _shore=shore
 _water=water
 _centre=centre
 _rim=rim
 _land=land
 _rng.seed=708241
 _tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 for bed in BEDS:
  if not is_equal_approx(bed.x,NORTH_SHELF):
   _pocket(bed.x,bed.y,int(bed.z))
   continue
  # Consume the old pocket's placement draws but not its triangles. Other
  # coves and sockets keep exactly their original deterministic positions.
  _write_faces=false
  _pocket(bed.x,bed.y,int(bed.z))
  _write_faces=true
  var shoreline_rng:=_rng
  _rng=RandomNumberGenerator.new()
  _rng.seed=850173
  _quiet_north_shelf()
  _rng=shoreline_rng

func mount(lake: MeshInstance3D) -> void:
 _tool.index()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.roughness=.94
 var margin:=MeshInstance3D.new()
 margin.name="LakeMargins"
 margin.mesh=_tool.commit()
 margin.material_override=mat
 margin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 lake.add_child(margin)

# The rendered bank is a fan of rings, not the continuous height field.
# Interpolate the exact two triangles cut along a-c in Wilds.build; otherwise
# stems can float over the toe of a steep bank or vanish into a ridge.
func _foot(p: Vector2) -> Vector3:
 var d:=p-_centre
 var n:=_rim.size()
 var i:=floori(fposmod(d.angle(),TAU)*n/TAU)%n
 var j:=(i+1)%n
 var a:=_rim[i]-_centre
 var b:=_rim[j]-_centre
 var rows:=floori(float(_land.size())/n)-1
 var scale:=float(rows)/a.cross(b)
 var side:=a.cross(d)*scale
 var distance:=d.cross(b)*scale+side
 var row:=floori(distance)
 assert(row>0 and row<rows)
 var f:=distance-row
 var low:=_land[row*n+i].y
 var high:=_land[(row+1)*n+j].y
 var split:=f*(row+1)
 var y:=lerpf(low,high,f)
 if side<split:
  y+=(_land[(row+1)*n+i].y-high)*(split-side)/(row+1)
 else:
  y+=(_land[row*n+j].y-low)*(side-split)/row
 return Vector3(p.x,y,p.y)

func _pocket(angle: float,span: float,count: int) -> void:
 var lush:=count>0
 # Gravel fans stay open where the wave line comes ashore. Sedge roots
 # cluster in the adjacent inlets rather than surrounding the entire lake.
 var density:=count if lush else maxi(2,floori(absi(count)*.5))
 var height:=_rng.randf_range(.85,1.22) if lush else .37
 for i in density:
  var u:=(i+_rng.randf_range(.12,.88))*2./density-1.
  var t:=u+.085*sin(PI*3.*u)
  var theta:=angle+t*span
  var point: Vector2=_shore.call(theta,_rng.randf_range(.14,.59))
  var base:=_foot(point)
  if base.y>_water+.42:continue
  var tangent: Vector2=_shore.call(theta+.002,0.)-_shore.call(theta-.002,0.)
  var along:=Vector3(tangent.x,0.,tangent.y).normalized()
  var upright:=height*(1.-.39*absf(t+.19))*_rng.randf_range(.76,1.16)
  _tuft(base,along,upright,lush and _rng.randf()<.55)
 var stones:=_rng.randi_range(3,5) if lush else _rng.randi_range(7,11)
 var shoulder:=angle-span*.64 if lush else angle+span*.42
 for i in stones:
  var theta:=shoulder+span*_rng.randf_range(-.57,.62)
  var tangent: Vector2=_shore.call(theta+.002,0.)-_shore.call(theta-.002,0.)
  var radius:=_rng.randf_range(.40,.68) if i==0 else _rng.randf_range(.09,.36)
  var point: Vector2=_shore.call(theta,.19+radius*.65+_rng.randf_range(.0,.49))
  var base:=_foot(point)
  if base.y<=_water+.61:_shingle(base,Vector3(tangent.x,0.,tangent.y).normalized(),radius)
 if not lush:
  var start:=_foot(_shore.call(angle-span*.70,.32))
  var end:=_foot(_shore.call(angle+span*.18,.39))
  if maxf(start.y,end.y)>_water+.59:return
  var bend:=start.lerp(end,.46)+Vector3.UP*.13
  _stem(bend,start,.098,.122,Color("825d42"),7,true)
  _stem(bend,end,.098,.065,Color("a47954"),7,true)
  var tip:=bend+(end-bend)*.26+Vector3.UP*.32
  _stem(bend,tip,.071,.038,Color("93643c"),6)
  _stem(tip,tip+Vector3.UP*.034,.038,.021,Color("f4c889"),6,true)

func _quiet_north_shelf()->void:
 # Two unequal reed wings, a low fan of shoreline stones, one clear view
 # into the lake. Neither the boat nor the two swimming lanes are near here.
 var wings:=[Vector3(-.129,.047,.94),Vector3(.116,.053,.72)]
 for wing:Vector3 in wings:
  var count:=5 if wing.x<0. else 4
  for i in count:
   var angle:=NORTH_SHELF+wing.x+wing.y*(float(i)/maxi(1,count-1)-.50)*1.66
   var root:=_foot(_shore.call(angle,.23+float(i%3)*.13))
   var tangent:Vector2=_shore.call(angle+.002,0.)-_shore.call(angle-.002,0.)
   if root.y>_water+.46:continue
   var along:=Vector3(tangent.x,0.,tangent.y).normalized()
   _tuft(root,along,wing.z*(.74+.26*sin(PI*float(i+1)/(count+1))),i%2==0)
 # Sort the gravel by water distance: inner line of small washed stones,
 # a displaced middle line, two heavier shoulders that frame the low gap.
 for lane in 3:
  for i in range(5-lane):
   var arc:=float(i)*.024-(4.-lane)*.012+_rng.randf_range(-.008,.008)+lane*.010
   var angle:=NORTH_SHELF+arc
   var root:=_foot(_shore.call(angle,.27+lane*.17+_rng.randf_range(-.045,.045)))
   var tangent:Vector2=_shore.call(angle+.002,0.)-_shore.call(angle-.002,0.)
   var along:=Vector3(tangent.x,0.,tangent.y).normalized()
   if root.y<=_water+.53:_shingle(root,along,_rng.randf_range(.080,.165)+lane*.019)
 for shoulder:float in [-.071,.084]:
  var angle:=NORTH_SHELF+shoulder
  var root:=_foot(_shore.call(angle,.61 if shoulder<0. else .49))
  var tangent:Vector2=_shore.call(angle+.002,0.)-_shore.call(angle-.002,0.)
  var along:=Vector3(tangent.x,0.,tangent.y).normalized()
  if root.y<=_water+.57:_shingle(root,along,.225 if shoulder<0. else .267)
 var twig0:=_foot(_shore.call(NORTH_SHELF+.081,.52))
 var twig1:=_foot(_shore.call(NORTH_SHELF+.111,.57))
 if maxf(twig0.y,twig1.y)<=_water+.59:
  var drift:=twig0.lerp(twig1,.48)+Vector3.UP*.064
  _stem(drift,twig0,.047,.064,Color("8a7053"),6,true)
  _stem(drift,twig1,.047,.021,Color("987757"),6,true)

func _tuft(p: Vector3,along: Vector3,h: float,head: bool) -> void:
 var dry:=Vector3.UP.cross(along)
 var root:=p-Vector3.UP*.083
 var hue:=Color("588451").lerp(Color("a1ad59"),_rng.randf())
 # Curved leaves with a fine tapered tip and a dark socket.
 for i in 6:
  var s:=i*2.40+_rng.randf_range(-.23,.23)
  var fan:=(along*cos(s)+dry*absf(sin(s))*.62).normalized()
  var wing:=Vector3.UP.cross(fan)*_rng.randf_range(.022,.042)
  var rise:=Vector3.UP*h*_rng.randf_range(.43,.89)
  var bend:=fan*_rng.randf_range(.14,.43)*h
  var mid:=root+rise*.56+bend*.14
  var fold:=root+rise*.88+bend*.52
  var tip:=root+rise+bend
  var leaf:=hue.lightened(_rng.randf_range(0.,.13))
  var shade:=leaf.darkened(.29)
  _face(root-wing*.68,mid-wing,mid+wing,shade,leaf,leaf)
  _face(root-wing*.68,mid+wing,root+wing*.68,shade,leaf,shade)
  _face(mid-wing,fold-wing*.61,fold+wing*.61,leaf)
  _face(mid-wing,fold+wing*.61,mid+wing,leaf)
  _face(fold-wing*.61,tip,fold+wing*.61,leaf,leaf.lightened(.14),leaf)
  if i%2==0:
   var side:=root+fan*.053+along*.017
   var low:=side+rise*.28+bend*.39
   var end:=side+rise*.38+bend*.94
   _face(side,low-wing,low+wing,shade,leaf,leaf)
   _face(low-wing,end,low+wing,leaf,leaf.lightened(.09),leaf)
 if head:
  var axis:=Vector3.UP*h+along*_rng.randf_range(-.12,.12)
  _stem(root,p+axis*.83,.015,.011,Color("79914e"),4)
  _stem(p+axis*.81,p+axis*.85,.011,.034,Color("763f23"),5)
  _stem(p+axis*.85,p+axis*1.013,.034,.031,Color("8c4623"),5)
  _stem(p+axis*1.013,p+axis*1.043,.031,.009,Color("ac683b"),5)
  _stem(p+axis*1.043,p+axis*1.097,.009,.003,Color("ebba69"),3,true)

# The original GLBs are solid obstacles, located from the analytical field.
# Tuck a rock foot into visible gaps without moving their collision bounds.
func socket(theta: float,rock: Node3D) -> void:
 var point:=Vector2(rock.position.x,rock.position.z)
 var foot:=_foot(point)
 var lift:=rock.position.y-foot.y
 if lift<-.035 or foot.y>_water+1.1:return
 var tangent: Vector2=_shore.call(theta+.002,0.)-_shore.call(theta-.002,0.)
 _shingle(foot,Vector3(tangent.x,0.,tangent.y).normalized(),rock.scale.x*.77,lift+.14)

func _shingle(p: Vector3,along: Vector3,size: float,lift: float=0.) -> void:
 var across:=Vector3.UP.cross(along)*_rng.randf_range(.47,.68)
 var height:=maxf(lift,size*_rng.randf_range(.33,.66))
 var tint:=Color("7a8378").lerp(Color("b2a185"),_rng.randf())
 var wet:=1.-smoothstep(_water+.035,_water+.41,p.y)
 var waterline:=tint.lerp(Color("565d53"),wet*.68)
 var ring:=PackedVector3Array()
 var toes:=PackedVector3Array()
 for i in 6:
  var angle:=TAU*i/6.+_rng.randf_range(-.14,.14)
  var offset:=(along*cos(angle)+across*sin(angle))*size*_rng.randf_range(.74,1.)
  var toe:=_foot(Vector2(p.x+offset.x,p.z+offset.z))
  toe.y=minf(p.y,toe.y)-size*.24
  toes.append(toe)
  ring.append(offset)
 var apex:=p+Vector3.UP*height+along*size*.12
 for i in 6:
  var a:=ring[i]
  var b:=ring[(i+1)%6]
  var high:=p.lerp(apex,.65)
  var next:=toes[(i+1)%6]
  var worn:=tint.lerp(Color("889388"),wet*.28)
  _face(toes[i],high+a*.77,next,waterline.darkened(.20),worn.darkened(.08),waterline.darkened(.20))
  _face(next,high+a*.77,high+b*.77,waterline,worn,worn)
  _face(high+a*.77,apex,high+b*.77,worn,worn.lightened(.12),worn)

func _stem(a: Vector3,b: Vector3,base: float,tip: float,tint: Color,n: int,cap: bool=false) -> void:
 var axis:=(b-a).normalized()
 var side:=axis.cross(Vector3.RIGHT if absf(axis.x)<.85 else Vector3.FORWARD).normalized()
 var prev:=side
 for i in range(1,n+1):
  var next:=side.rotated(axis,TAU*i/n)
  _face(a+prev*base,b+prev*tip,a+next*base,tint)
  _face(a+next*base,b+prev*tip,b+next*tip,tint)
  if cap:_face(b,b+next*tip,b+prev*tip,tint.lightened(.26))
  prev=next

func _face(a: Vector3,b: Vector3,c: Vector3,tint: Color,mid: Color=Color.TRANSPARENT,end: Color=Color.TRANSPARENT) -> void:
 if not _write_faces:return
 _tool.set_normal((c-a).cross(b-a).normalized())
 _tool.set_color(tint)
 _tool.add_vertex(a)
 if mid.a>0.:_tool.set_color(mid)
 _tool.add_vertex(b)
 if end.a>0.:_tool.set_color(end)
 _tool.add_vertex(c)
