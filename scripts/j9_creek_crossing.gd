extends Node3D
## One dry crossing of the existing stream. The cross section produces the actual
## visible arch, walk-support height and physics collision from the same samples.
const Stream=preload("res://scripts/valley_stream.gd")
const Verge=preload("res://scripts/j10_creek_verge.gd")
const Yard=preload("res://scripts/farm_yard.gd")
const SAMPLE:=Verge.SAMPLE
const REACH:=Verge.REACH
const WIDTH:=Verge.WIDTH
const STEPS:=17
var farm:Node
var land:Node3D
var centre:Vector2
var axis:Vector2
var along:Vector2
var levels:=Vector2.ZERO
var crest:=0.
var deck:Node3D
var body:StaticBody3D
var seat:Node3D
var owner_clear:=false
var reservation:Rect2
var seat_reservation:Rect2
var _last:=""
func build(w:Node3D)->void:
 farm=w.get_node('/root/Farm');land=w;name="OrchardCreekCrossing"
 var rows:Array=Stream.data().samples;var a:Dictionary=rows[SAMPLE];var b:Dictionary=rows[SAMPLE+1]
 centre=Vector2(a.x,a.z);along=centre.direction_to(Vector2(b.x,b.z));axis=Vector2(along.y,-along.x)
 var left:=centre-axis*REACH;var right:=centre+axis*REACH
 levels=Vector2(w.height_at(left.x,left.y),w.height_at(right.x,right.y))+Vector2(.018,.018)
 crest=maxf(maxf(levels.x,levels.y)+.13,float(a.y)+.72)
 deck=Node3D.new();deck.name="MasonsSpan";add_child(deck)
 var mesh:=SurfaceTool.new();mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rng:=RandomNumberGenerator.new();rng.seed=913
 var colours:=[Color("949181"),Color("A6A08D"),Color("8E8B79"),Color("A7A38E"),Color("817E72")]
 for i in STEPS:
  var x0:=lerpf(-REACH,REACH,float(i)/STEPS);var x1:=lerpf(-REACH,REACH,float(i+1)/STEPS)
  var c:Color=colours[rng.randi_range(0,4)];var b0:=_soffit(x0);var b1:=_soffit(x1)
  var y0:=_height(x0);var y1:=_height(x1);var wid:=WIDTH*.5
  _quad(mesh,_p(x0,-wid,y0),_p(x1,-wid,y1),_p(x1,wid,y1),_p(x0,wid,y0),c)
  # The structural deck and collider stay continuous. Lay coursed stone faces
  # over the arch rather than seventeen full-width grey bars. Joints follow
  # the exact bridge slope, with only four millimetres over the walk surface.
  var stagger:=[-wid+.07,-.10+.035*sin(i*1.7),wid-.07] if i%2==0 else [-wid+.07,-.33,.20+.028*cos(i*1.1),wid-.07]
  for j in stagger.size()-1:
   var u:=x0+.008;var v:=x1-.008;var z0:=float(stagger[j])+.007;var z1:=float(stagger[j+1])-.007
   var shade:=Color("aaa690").lerp(Color("8e927e"),.18+.48*(.5+.5*sin(i*4.19+j*1.77)))
   _quad(mesh,_p(u,z0,_height(u)+.004),_p(v,z0,_height(v)+.004),_p(v,z1,_height(v)+.004),_p(u,z1,_height(u)+.004),shade)
  for sign_:float in [-1.,1.]:
   var n:=sign_*wid
   _quad(mesh,_p(x0,n,y0),_p(x1,n,y1),_p(x1,n,b1),_p(x0,n,b0),c.darkened(.16))
   # Proud keystone and tapered sandstone voussoirs around the opening.
   var reveal:=n+sign_*.025
   var arch:=.115+(.047 if i==8 else 0.)
   _quad(mesh,_p(x0+.007,reveal,b0),_p(x1-.007,reveal,b1),_p(x1-.007,reveal,b1+arch),_p(x0+.007,reveal,b0+arch),c.lightened(.056))
   # A shallow coping (not a waist-high wall) keeps the channel readable to the
   # seated and standing eye. The walkable span already excludes these 12 cm.
   var outer:=n+sign_*.047;var inner:=n-sign_*.092
   var lift:=.073+(.027 if i in [0,1,15,16] else 0.)
   var a0:=x0+.009;var a1:=x1-.009
   var top:=c.lightened(.073)
   _quad(mesh,_p(a0,inner,y0+lift),_p(a1,inner,y1+lift),_p(a1,outer,y1+lift),_p(a0,outer,y0+lift),top)
   _quad(mesh,_p(a0,outer,y0-.032),_p(a1,outer,y1-.032),_p(a1,outer,y1+lift),_p(a0,outer,y0+lift),c)
   _quad(mesh,_p(a0,inner,y0),_p(a0,inner,y0+lift),_p(a1,inner,y1+lift),_p(a1,inner,y1),c)
   _quad(mesh,_p(a0,inner,y0),_p(a0,outer,y0),_p(a0,outer,y0+lift),_p(a0,inner,y0+lift),c.darkened(.12))
   _quad(mesh,_p(a1,inner,y1),_p(a1,outer,y1),_p(a1,outer,y1+lift),_p(a1,inner,y1+lift),c.darkened(.09))
  _quad(mesh,_p(x0,-wid,b0),_p(x0,wid,b0),_p(x1,wid,b1),_p(x1,-wid,b1),c.darkened(.26))
 mesh.generate_normals();var model:=MeshInstance3D.new();model.name="ArchAndDeck";model.mesh=mesh.commit()
 var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true;mat.roughness=.89;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;model.material_override=mat;deck.add_child(model)
 body=StaticBody3D.new();body.name="WalkSurface";deck.add_child(body)
 var faces:=PackedVector3Array()
 for i in STEPS:
  var x0:=lerpf(-REACH,REACH,float(i)/STEPS);var x1:=lerpf(-REACH,REACH,float(i+1)/STEPS)
  var l:=WIDTH*.5;var p0:=_p(x0,-l,_height(x0));var p1:=_p(x1,-l,_height(x1))
  var p2:=_p(x1,l,_height(x1));var p3:=_p(x0,l,_height(x0))
  faces.append_array(PackedVector3Array([p0,p1,p2,p0,p2,p3]))
 var shape:=ConcavePolygonShape3D.new();shape.set_faces(faces);shape.backface_collision=true
 var cs:=CollisionShape3D.new();cs.shape=shape;body.add_child(cs)
 var spot:=Verge.seat_point()
 seat=w.model("bench",w.ground_position(spot),.85,atan2(axis.x,axis.y),deck)
 seat.name="CreekSeat"
 var seat_box:AABB=w._geometry_bounds(seat)
 seat_reservation=Rect2(Vector2(seat_box.position.x,seat_box.position.z),Vector2(seat_box.size.x,seat_box.size.z)).grow(Verge.SEAT_MARGIN)
 reservation=seat_reservation
 for corner:Vector2 in Verge.deck_polygon():reservation=reservation.expand(corner)
 visibility_changed.connect(_layers)
 farm.changed.connect(_refresh)
 _refresh.call_deferred()
func _height(s:float)->float:
 var t:=clampf((s+REACH)/(2.*REACH),0.,1.)
 var linear:=lerpf(levels.x,levels.y,t)
 return linear+sin(PI*t)*(crest-lerpf(levels.x,levels.y,.5))
func _soffit(s:float)->float:
 var t:=absf(s)/1.60
 return _height(s)-.18-.91*(1.-sqrt(maxf(0.,1.-minf(1.,t*t))))
func _p(s:float,z:float,h:float)->Vector3:
 var p:=centre+axis*s+along*z;return Vector3(p.x,h,p.y)
func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color)->void:
 for q:Vector3 in [a,b,c,a,c,d]:st.set_color(col);st.add_vertex(q)
func deck_height(p:Vector2)->float:
 if not owner_clear or not is_visible_in_tree():return -INF
 var delta:=p-centre;var x:=delta.dot(axis)
 if absf(x)>REACH or absf(delta.dot(along))>WIDTH*.5-.13:return -INF
 # Match the piecewise planar rendered/physics deck instead of an ideal spline.
 var n:=clampf((x+REACH)*STEPS/(2.*REACH),0.,STEPS-.00001);var i:=floori(n)
 return lerpf(_height(lerpf(-REACH,REACH,float(i)/STEPS)),_height(lerpf(-REACH,REACH,float(i+1)/STEPS)),n-i)
func _layers()->void:
 if is_instance_valid(body):body.collision_layer=1 if owner_clear and is_visible_in_tree() else 0
func protection_intersects(rect:Rect2)->bool:
 return Verge.protects(rect,seat_reservation)

func refresh_after_layout()->void:
 # Initial deferred refresh may run before F9 restore. Force one check
 # against the final actual attached buildings, not merely the saved hash.
 _last=""
 _refresh()

func _refresh()->void:
 var key:=str([farm.yard.cells.hash(),farm.progress_data.get("decor",[]).hash(),farm.progress_data.get(land.buildings.SAVE_KEY,{}).hash(),farm.progress_data.get(land.buildings.TURN_KEY,{}).hash()])
 if key==_last:return
 _last=key;owner_clear=true
 for cell:Vector2i in farm.yard.cells:
  var p:=Yard.center(cell)
  if protection_intersects(Rect2(p-Vector2.ONE*Yard.TILE*.5,Vector2.ONE*Yard.TILE)):
   owner_clear=false;break
 if owner_clear:
  for row:Dictionary in farm.progress_data.get("decor",[]):
   var rr:float=farm.journey.DECOR.get(row.get("key",""),{}).get("radius",.38)
   if protection_intersects(Rect2(Vector2(row.x,row.z)-Vector2.ONE*rr,Vector2.ONE*rr*2.)):
    owner_clear=false;break
 if owner_clear:
  for id:String in land.buildings.sites:
   var spec:Dictionary=land.buildings.sites[id]
   for part:Rect2 in spec.get("parts",[spec.footprint]):
    if protection_intersects(land.buildings.translated_rect(id,part)):
     owner_clear=false;break
   if not owner_clear:break
 deck.visible=owner_clear;_layers()
