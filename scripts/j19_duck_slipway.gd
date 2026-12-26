extends RefCounted
## The fallen plank effect used to come from drawing a straight line through
## a convex bank. The rendered deck and walking duck now sample one dry-to-wet
## cross section. No change to the stream, save format, or feeding/shelter IDs.
const Layout=preload("res://scripts/ranch_layout.gd")
const Stream=preload("res://scripts/valley_stream.gd")
const BOARDS:=14
const THICK:=.054
const REVEAL:=.0045
const TOE_BLEND:=.38
var levels:=PackedFloat32Array()

static func start_z()->float:return float(Layout.DUCK_HOME.depth)-.025
static func end_z()->float:return float(Layout.DUCK_HOME.ramp_end)
static func half_width(z:float)->float:
 var t:=clampf(inverse_lerp(start_z(),end_z(),z),0.,1.)
 return lerpf(1.39,.70,smoothstep(.12,.85,t))
static func contains(q:Vector2)->bool:
 return q.y>=start_z() and q.y<=end_z() and absf(q.x)<=half_width(q.y)
func fit(world:Node3D)->void:
 levels.resize(BOARDS+1)
 var anchor:Vector2=Layout.DUCK_HOME.position
 var head:float=world.height_at(anchor.x,anchor.y)+float(Layout.DUCK_HOME.floor)+.07
 var toe:=Stream.sample(Layout.duck_world(Vector2(0.,end_z()))).y+.012
 # Fit cross-sections, not just the center. Each actual plank edge clears
 # the dry bank as its width tapers into the channel. The nose meets the
 # water surface, not an arbitrary adult duck's submerged pivot.
 for i:int in BOARDS+1:
  var u:=float(i)/BOARDS
  var z:=lerpf(start_z(),end_z(),u)
  var height:=lerpf(head,toe,smoothstep(.12,1.,u))
  for k:int in 9:
   var at:=Layout.duck_world(Vector2(half_width(z)*lerpf(-1.,1.,k/8.),z))
   height=maxf(height,world.height_at(at.x,at.y)+.09)
  levels[i]=height
 for i:int in range(BOARDS-1,-1,-1):levels[i]=maxf(levels[i],levels[i+1])
func surface(z:float)->float:
 var f:=clampf(inverse_lerp(start_z(),end_z(),z)*BOARDS,0.,float(BOARDS))
 var i:=mini(floori(f),BOARDS-1)
 return lerpf(levels[i],levels[i+1],f-i)
func install(world:Node3D)->void:
 fit(world)
 var mesh:=SurfaceTool.new();mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var width:=end_z()-start_z()
 for i:int in BOARDS:
  var z0:=start_z()+width*i/BOARDS+REVEAL*.5
  var z1:=start_z()+width*(i+1)/BOARDS-REVEAL*.5
  var w0:=half_width(z0);var w1:=half_width(z1)
  var y0:=surface(z0);var y1:=surface(z1)
  var tint:=Color("b38c59").lerp(Color("97764c"),.16+.40*(.5+.5*sin(i*4.86))+.18*float(i)/BOARDS)
  _piece(mesh,Vector3(-w0,y0,z0),Vector3(w0,y0,z0),Vector3(w1,y1,z1),Vector3(-w1,y1,z1),THICK,tint)
  # Two continuous oak stringers follow the graded rather than straight bed.
  var za:=start_z()+width*i/BOARDS;var zb:=start_z()+width*(i+1)/BOARDS
  for side:float in [-1.,1.]:
   var xa:=side*half_width(za)*.68;var xb:=side*half_width(zb)*.68
   var ya:=surface(za)-THICK+.001;var yb:=surface(zb)-THICK+.001
   _piece(mesh,Vector3(xa-.043,ya,za),Vector3(xa+.043,ya,za),Vector3(xb+.043,yb,zb),Vector3(xb-.043,yb,zb),.085,Color("77593e"))
 # Posts terminate below the sampled bank/bed; the transition is not hovering.
 for u:float in [.16,.56,.94]:
  var z:=lerpf(start_z(),end_z(),u)
  for side:float in [-1.,1.]:
   var x:=side*half_width(z)*.68;var at:=Layout.duck_world(Vector2(x,z))
   var cap:=surface(z)-THICK-.065
   var bottom:float=world.height_at(at.x,at.y)-.10
   if cap-bottom>.025:
    _piece(mesh,Vector3(x-.06,cap,z-.06),Vector3(x+.06,cap,z-.06),Vector3(x+.06,cap,z+.06),Vector3(x-.06,cap,z+.06),cap-bottom,Color("725638"))
 var deck:=MeshInstance3D.new();deck.name="DuckhouseShoreWalk"
 deck.mesh=mesh.commit()
 var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true;mat.roughness=.94
 deck.material_override=mat;deck.rotation.y=Layout.DUCK_YAW
 var anchor:Vector2=Layout.DUCK_HOME.position
 deck.position=Vector3(anchor.x,0.,anchor.y)
 world.add_child(deck)

func _piece(m:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,h:float,col:Color)->void:
 var drop:=Vector3.DOWN*h
 var center:=(a+b+c+d)*.25+drop*.5
 _face(m,a,b,c,d,center,col)
 _face(m,d+drop,c+drop,b+drop,a+drop,center,col.darkened(.17))
 _face(m,a,a+drop,b+drop,b,center,col.darkened(.13))
 _face(m,b,b+drop,c+drop,c,center,col.darkened(.08))
 _face(m,c,c+drop,d+drop,d,center,col.darkened(.12))
 _face(m,d,d+drop,a+drop,a,center,col.darkened(.08))
func _face(m:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,center:Vector3,col:Color)->void:
 var normal:=(b-a).cross(c-a).normalized()
 var verts:PackedVector3Array
 if normal.dot((a+b+c+d)*.25-center)>0.:
  verts=PackedVector3Array([a,c,b,a,d,c])
 else:
  normal=-normal;verts=PackedVector3Array([a,b,c,a,c,d])
 for p:Vector3 in verts:
  m.set_normal(normal);m.set_color(col);m.add_vertex(p)
