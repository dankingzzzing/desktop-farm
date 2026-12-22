extends RefCounted
## Fixed hall dimensions in local metres. The old tool bench, cameras and
## specimens are not scaled or moved. The doorway faces the existing forge.
const Craft:=preload("res://scripts/mesh_craft.gd")
const DECK:=Rect2(-3.30,-3.63,6.60,5.42)
const RESERVE:=Rect2(-3.49,-3.71,6.98,5.95)
const RAMP_END:=2.23
const DOOR_HALF:=1.24
const WOOD:=Color("805d48")
const OAK:=Color("bc946c")
const WALL:=Color("e0d0b2")
const PLINTH:=Color("9d9887")
const TEAL:=Color("517b73")
const CLAY:=Color("9a6854")
const BRASS:=Color("ba9964")
const GLASS:=Color(.70,.84,.78,.18)
const SLATE:=Color("51615b")
const FELT:=Color("56736b")

static func wall_rects()->Array[Rect2]:
 # The only front opening is the actual entrance (2.48m), not a decor card.
 return [
  Rect2(DECK.position,Vector2(DECK.size.x,.16)),
  Rect2(-3.30,-3.47,.16,5.26),Rect2(3.14,-3.47,.16,5.26),
  Rect2(-3.14,1.63,1.90,.16),Rect2(1.24,1.63,1.90,.16),
  Rect2(-2.73,-3.38,2.1,.65),Rect2(.63,-3.38,2.1,.65),
 ]

static func reserve_at(at:Vector2,yaw:float)->Rect2:
 return preload("res://scripts/lapidary_workshop_footprint.gd").aligned_rect(at,RESERVE,yaw)

static func ramp_distance(x:float,z:float)->float:
 if z<DECK.end.y or z>RAMP_END or absf(x)>DOOR_HALF:return 0.
 return 1.-inverse_lerp(DECK.end.y,RAMP_END,z)

static func _box(c,at:Vector3,size:Vector3,key:String,col:Color,rotation:=Basis.IDENTITY)->void:
 var m:=BoxMesh.new();m.size=size
 c.add(m,Transform3D(rotation,at),key,col)
static func _wall_point(r:Rect2,y:float)->Vector3:return Vector3(r.get_center().x,y,r.get_center().y)
static func _wall_box(c,r:Rect2,y:float,h:float,key:String,col:Color)->void:
 _box(c,_wall_point(r,y),Vector3(r.size.x,h,r.size.y),key,col)
static func _rod(c,a:Vector3,b:Vector3,r:float,key:String,col:Color,sides:=8)->void:
 var v:=b-a
 if v.length_squared()<.000001:return
 var m:=CylinderMesh.new();m.height=v.length();m.bottom_radius=r;m.top_radius=r;m.rings=0;m.radial_segments=sides
 c.add(m,Transform3D(Basis(Quaternion(Vector3.UP,v.normalized())),(a+b)*.5),key,col)
static func _glass()->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=GLASS;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.roughness=.21
 return m

static func _floor(c)->void:
 _wall_box(c,DECK,-.067,.12,"FloorUnderside",PLINTH)
 for row in 16:
  var y:=DECK.position.y+.17+row*.339
  # Alternating timber shades and two believable butt joints per board.
  var joint:float=[-.82,.71,-.17,1.32][row%4]
  for bounds:Vector2 in [Vector2(-3.29,joint-.005),Vector2(joint+.005,3.29)]:
   var r:=Rect2(bounds.x,y-.166,bounds.y-bounds.x,.332)
   _wall_box(c,r,-.019,.033,"Board"+str(row%3),OAK.lerp(WOOD,float(row%3)*.073))
 # Inlaid pale-green approach strips separate the aisle from work surfaces.
 for x:float in [-.96,.96]:
  _box(c,Vector3(x,-.001,1.23),Vector3(.027,.006,1.06),"Enamel",TEAL)
 for x:float in [-2.60,2.60]:
  _box(c,Vector3(x,-.001,-.81),Vector3(.022,.006,3.53),"Enamel",TEAL)

static func _post(c,x:float,z:float,h:float)->void:
 _box(c,Vector3(x,.137,z),Vector3(.23,.274,.23),"Limestone",PLINTH)
 _box(c,Vector3(x,h*.5,z),Vector3(.147,h,.147),"Timber",WOOD)
 _box(c,Vector3(x,h-.085,z),Vector3(.226,.143,.226),"HoneyOak",OAK)

static func _section(c,center:Vector3,length:float,axis_x:bool,tier:int)->void:
 var along:=Vector3.RIGHT if axis_x else Vector3.BACK
 var by:=Vector3.BACK if axis_x else Vector3.RIGHT
 var cross_length:=.13
 # Continuous wainscot, actual dirt under the eaves; no open texture doorway.
 _box(c,center+Vector3.UP*.195,Vector3(1,.39,1)* (along*length+by*cross_length+Vector3.UP),"Limestone",PLINTH)
 var p:=center+Vector3.UP*.766
 var scale:=along*length+by*.109+Vector3.UP*.72
 _box(c,p,scale,"Plaster",WALL)
 var b:=1.137;var t:=2.382 if tier>=3 else 2.145
 for y:float in [b,t]:
  _box(c,center+Vector3.UP*y,along*length+by*.172+Vector3.UP*.080,"HoneyOak",OAK)
 var divisions:=maxi(1,roundi(length/1.08))
 for j in divisions+1:
  _box(c,center+along*((float(j)/divisions-.5)*(length-.05))+Vector3.UP*((b+t)*.5),by*.135+along*.065+Vector3.UP*(t-b),"Timber",WOOD)
 if tier>=2:
  for j in divisions:
   _box(c,center+along*((float(j+.5)/divisions-.5)*(length-.05))+Vector3.UP*((b+t)*.5),by*.009+along*((length-.05)/divisions-.059)+Vector3.UP*(t-b-.082),"Glass",GLASS)
  if tier>=3:
   _box(c,center+Vector3.UP*lerpf(b,t,.68),by*.104+along*length+Vector3.UP*.037,"HoneyOak",OAK)
 else:
  for j in divisions:
   # I has real open bays. Slatted backs temper the sun without pretending
   # there is glass in the lowest stage.
   var x:float=((float(j+.5)/divisions-.5)*(length-.05))
   for k in 2:
    _box(c,center+along*(x+(k-.5)*.23)+Vector3.UP*(b+.25),by*.038+along*.072+Vector3.UP*.45,"HoneyOak",OAK)

static func _roof(c,tier:int)->void:
 # The section is assembled from real, distinct roof planes, not resized
 # template colours. Rear ridge is lower, front entry is crowned.
 var xs:Array[float];var ys:Array[float]
 match tier:
  1:xs=[-3.51,3.51];ys=[3.11,2.48]
  2:xs=[-3.51,-.42,3.51];ys=[2.55,3.62,2.58]
  3:xs=[-3.51,-1.10,1.10,3.51];ys=[2.67,3.83,3.83,2.67]
  4:xs=[-3.51,-1.22,-1.22,1.62,3.51];ys=[2.70,3.37,3.96,3.61,2.67]
  _:xs=[-3.51,-2.87,-1.97,-.86,.86,1.97,2.87,3.51];ys=[2.70,3.30,3.74,4.02,4.02,3.74,3.30,2.70]
 for j in xs.size()-1:
  var a:=Vector2(xs[j],ys[j]);var b:=Vector2(xs[j+1],ys[j+1]);var d:=b-a
  var center:=Vector3((a.x+b.x)*.5,(a.y+b.y)*.5,-.95)
  var tilt:=Basis(Vector3.BACK,atan2(d.y,d.x))
  var strip:=tier==4 and d.x==0.
  if strip:
   _box(c,center,Vector3(d.length(),.043,5.58),"Glass",GLASS,tilt)
   for i in 9:_box(c,Vector3(center.x,center.y,-3.49+float(i)*.645),Vector3(.09,d.length()+.02,.047),"Timber",WOOD)
  else:
   _box(c,center,Vector3(d.length()+.018,.075,5.94),"Roof",CLAY if tier<=2 else TEAL,tilt)
  if not strip:
   for i in 11:
    var ridge:=Vector3(0.,.055,-2.80+float(i)*.56)
    _box(c,center+tilt*ridge,Vector3(d.length()+.05,.048,.062),"Seams",CLAY.lightened(.12) if tier<=2 else TEAL.lightened(.17),tilt)
  for z:float in [1.97,-3.91]:
   _rod(c,Vector3(a.x,a.y,z),Vector3(b.x,b.y,z),.044,"Timber",WOOD)
   # Gable infill below the beams is structural air/clerestory, keeping the
   # sight from the road open. Higher tiers articulate real visible ribs.
   if tier>=3:
    _rod(c,Vector3(a.x,2.49,z),Vector3(a.x,a.y,z),.039,"Timber",WOOD)
 if tier==3:
  _box(c,Vector3(0,4.01,-.91),Vector3(1.65,.12,3.29),"HoneyOak",OAK)
  for side:float in [-1.,1.]:
   _box(c,Vector3(side*.64,3.92,-.91),Vector3(.060,.23,3.18),"Glass",GLASS)
   for i in 7:_box(c,Vector3(side*.64,3.92,-2.43+float(i)*.50),Vector3(.115,.24,.049),"Timber",WOOD)

static func _cabins(c,tier:int)->void:
 for side:float in [-1.,1.]:
  var x:=side*1.68
  # In use: broad rear benches/feet sit wholly inside the wall collision.
  _box(c,Vector3(x,.73,-3.04),Vector3(2.07,.153,.61),"HoneyOak",OAK)
  for edge:float in [-.92,.92]:
   _box(c,Vector3(x+edge,.36,-3.03),Vector3(.094,.72,.545),"Timber",WOOD)
  _box(c,Vector3(x,.177,-3.02),Vector3(1.87,.067,.55),"HoneyOak",OAK)
  for j in 3:
   var q:=Vector3(x+(j-1)*.58,.831,-3.05)
   _box(c,q,Vector3(.428,.053,.413),"Enamel" if side<0 else "Limestone",TEAL if side<0 else PLINTH)
   for s:float in [-1.,1.]:
    _box(c,q+Vector3(s*.20,.042,0.),Vector3(.025,.074,.390),"Timber",WOOD)
   if side<0:
    for k:int in range(2+tier):
     var p:=q+Vector3((k%3-1)*.083,.060,float(k/3)*.096-.039)
     c.egg(p,Vector3(.11+.009*k,.073+.005*k,.101),"RawSamples",PLINTH, Basis(Vector3.UP,j*1.1+k*.6),5)
   else:
    _rod(c,q+Vector3(.018,.043,0),q+Vector3(.018,.087,0),.133,"Wheel",SLATE,10)
    _rod(c,q+Vector3(.018,.084,0),q+Vector3(.018,.093,0),.082,"Hardware",BRASS,10)
   if tier>=3:
    _box(c,q+Vector3(0,.47,-.27),Vector3(.49,.13,.055),"Backboard",WOOD)
    for k in 3:
     _rod(c,q+Vector3((k-1)*.09,.47,-.237),q+Vector3((k-1)*.09,.368,-.223),.011,"Hardware",BRASS,5)
  if tier>=4:
   _box(c,Vector3(x,1.26,-3.36),Vector3(1.89,.06,.28),"HoneyOak",OAK)
   for idx in 5:
    _box(c,Vector3(x-.77+.265*idx,1.365,-3.34),Vector3(.195,.155,.171),"FeltPouch",FELT)
 # A stepped engraved gable emblem (ornament, no fake clickable text).
 for i in 5:
  var a:=Vector3(sin(float(i)*TAU/5.)*.219,2.61+cos(float(i)*TAU/5.)*.182,1.883)
  var j:=float(i+1)*TAU/5.
  _rod(c,a,Vector3(sin(j)*.219,2.61+cos(j)*.182,1.883),.016,"Hardware",BRASS,6)

static func _footing(parent:Node3D,world:Node3D)->void:
 var mesh:=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var points:=[DECK.position,Vector2(DECK.end.x,DECK.position.y),DECK.end,
  Vector2(DOOR_HALF,DECK.end.y),Vector2(-DOOR_HALF,DECK.end.y),Vector2(DECK.position.x,DECK.end.y)]
 for j in points.size():
  if j==3:continue # open threshold; it is supported by the ramp, not a wall
  var a:Vector2=points[j];var b:Vector2=points[(j+1)%points.size()]
  var steps:=maxi(2,ceili(a.distance_to(b)/.42))
  for i in steps:
   var pp:Vector2=a.lerp(b,float(i)/steps)
   var qq:Vector2=a.lerp(b,float(i+1)/steps)
   var p:=Vector3(pp.x,-.037,pp.y)
   var q:=Vector3(qq.x,-.037,qq.y)
   var c:=parent.to_global(p);var d:=parent.to_global(q)
   c.y=world.walk_height_at(c.x,c.z)-.065
   d.y=world.walk_height_at(d.x,d.z)-.065
   c=parent.to_local(c);d=parent.to_local(d)
   var normal:Vector3=(c-p).cross(q-p).normalized()
   for v:Vector3 in [p,q,c,q,d,c]:
    mesh.set_normal(normal);mesh.add_vertex(v)
 var edge:=MeshInstance3D.new();edge.name="StoneFooting"
 edge.mesh=mesh.commit()
 var m:=StandardMaterial3D.new()
 m.albedo_color=PLINTH.darkened(.11);m.roughness=.93;m.cull_mode=BaseMaterial3D.CULL_DISABLED
 edge.material_override=m
 parent.add_child(edge)

static func _threshold(parent:Node3D,world:Node3D)->void:
 var mesh:=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var edge:=DECK.end.y
 for col in 12:
  var a:float=-DOOR_HALF+2.*DOOR_HALF*float(col)/12.
  var b:float=-DOOR_HALF+2.*DOOR_HALF*float(col+1)/12.
  var p:=Vector3(a,0.,edge);var q:=Vector3(b,0.,edge)
  var r:=parent.to_global(Vector3(b,0.,RAMP_END))
  var s:=parent.to_global(Vector3(a,0.,RAMP_END))
  r.y=world.walk_height_at(r.x,r.z)+.005
  s.y=world.walk_height_at(s.x,s.z)+.005
  r=parent.to_local(r);s=parent.to_local(s)
  var n:Vector3=(s-p).cross(q-p).normalized()
  for v:Vector3 in [p,q,s,q,r,s]:
   mesh.set_normal(n);mesh.add_vertex(v)
 var ramp:=MeshInstance3D.new()
 ramp.name="WalkableThreshold"
 ramp.mesh=mesh.commit()
 var m:=StandardMaterial3D.new();m.albedo_color=PLINTH;m.cull_mode=BaseMaterial3D.CULL_DISABLED
 ramp.material_override=m
 parent.add_child(ramp)

static func build(parent:Node3D,tier:int,world:Node3D)->void:
 var c=Craft.new()
 _floor(c)
 var walls:=wall_rects()
 for j in 5:
  var r:=walls[j]
  _section(c,_wall_point(r,0.),r.size.x if j in [0,3,4] else r.size.y,j in [0,3,4],tier)
 for x:float in [-3.22,-1.30,1.30,3.22]:_post(c,x,1.704,2.45)
 for z:float in [-3.55,-1.72,-.03]:
  for x:float in [-3.22,3.22]:_post(c,x,z,2.49)
 # Carry roof separation lines across finished front and side elevations.
 _box(c,Vector3(0,2.44,1.705),Vector3(6.56,.127,.184),"Timber",WOOD)
 for x:float in [-3.225,3.225]:_box(c,Vector3(x,2.45,-.939),Vector3(.161,.123,5.35),"Timber",WOOD)
 _roof(c,tier)
 _cabins(c,tier)
 var brass:=StandardMaterial3D.new();brass.albedo_color=BRASS;brass.metallic=.40;brass.roughness=.41
 for n:MeshInstance3D in c.mount(parent,{"Glass":_glass(),"Hardware":brass}):
  if n.name=="Glass":n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if is_instance_valid(world):
  _footing(parent,world)
  _threshold(parent,world)
