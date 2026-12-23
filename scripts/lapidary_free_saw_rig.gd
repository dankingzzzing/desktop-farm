extends RefCounted
## Original in-game guarded lapidary carriage. The blade follows the same plane
## the caller gives to the geometry engine; it never computes damage or cuts.
const Craft=preload("res://scripts/mesh_craft.gd")
const FreeCut=preload("res://scripts/lapidary_free_cut.gd")
const KERF_HALF:=FreeCut.KERF_M*.5
const DECK_TOP:=.055
const BLADE_RADIUS:=.150
const PLY:=Color("835c46")
const METAL:=Color("aeb4aa")
const INK:=Color("2f3939")
const TEAL:=Color("47716b")
const BRASS:=Color("c99457")
const CREAM:=Color("e9dcc2")
const MOSS:=Color("566e57")
const CLAY:=Color("a76b53")
const CONTROL_PLACES:Dictionary={
 "AngleMinus":Vector3(-.338,.073,.326),"AnglePlus":Vector3(-.218,.073,.326),
 "OffsetMinus":Vector3(-.090,.073,.326),"OffsetPlus":Vector3(.030,.073,.326),
 "Clamp":Vector3(.180,.073,.326),"Feed":Vector3(.320,.073,.326),
 "PiecePrev":Vector3(-.218,.060,.424),"PieceNext":Vector3(-.090,.060,.424),
 "Exit":Vector3(.245,.060,.424)}
const KEY_NAMES:Dictionary={"AngleMinus":"角−","AnglePlus":"角+","OffsetMinus":"偏−","OffsetPlus":"偏+",
 "Clamp":"夹具","Feed":"进给","PiecePrev":"上件","PieceNext":"下件","Exit":"离台"}
const CONTROL_HALF:=Vector3(.047,.034,.036)
const DEFAULT_ORIGIN:=Vector3(0,.200,0)
const DEFAULT_BOUNDS:=AABB(Vector3(-.225,-.145,-.167),Vector3(.45,.29,.334))

static func _box(c,at:Vector3,size:Vector3,key:String,col:Color,lean:float=0.)->void:
 var mesh:=BoxMesh.new()
 mesh.size=size
 c.add(mesh,Transform3D(Basis(Vector3.RIGHT,lean),at),key,col)

static func _rod(c,a:Vector3,b:Vector3,r:float,key:String,col:Color,top:float=-1.,detail:int=8)->void:
 var delta:=b-a
 if delta.length_squared()<.00000001:return
 var mesh:=CylinderMesh.new()
 mesh.bottom_radius=r
 mesh.top_radius=r if top<0. else top
 mesh.height=delta.length()
 mesh.radial_segments=detail
 mesh.rings=0
 c.add(mesh,Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized())),(a+b)*.5),key,col)

static func _mat(color:Color,roughness:float,metallic:float=0.)->StandardMaterial3D:
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=color
 mat.roughness=roughness
 mat.metallic=metallic
 return mat

static func _node(parent:Node3D,key:String,at:Vector3=Vector3.ZERO)->Node3D:
 var item:=Node3D.new()
 item.name=key
 item.position=at
 parent.add_child(item)
 return item

static func _cap_label(anchor:Node3D,key:String)->void:
 var label:=Label3D.new()
 label.name="CapLegend"
 label.text=KEY_NAMES.get(key,"")
 label.font=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
 label.font_size=26
 label.outline_size=0
 label.pixel_size=.00076
 label.modulate=CREAM if key in ["Clamp","Feed"] else INK
 label.position=Vector3(0,.0035,0)
 label.rotation.x=-PI*.5
 label.double_sided=false
 anchor.add_child(label)

static func _controls(rig:Node3D,c)->void:
 var bank:=_node(rig,"Controls")
 var index:Dictionary={}
 for key:String in CONTROL_PLACES:
  var at:Vector3=CONTROL_PLACES[key]
  var anchor:=_node(bank,key,at)
  anchor.set_meta("j3_saw_action",key)
  anchor.set_meta("j3_saw_hit_half",CONTROL_HALF)
  index[key]=anchor
  var round_key:bool=key.begins_with("Angle") or key=="Clamp"
  var cap_color:Color=CREAM
  if key=="Feed":cap_color=CLAY
  elif key=="Clamp":cap_color=MOSS
  elif key.begins_with("Offset"):cap_color=BRASS
  var group:String="Cap"+cap_color.to_html(false)
  if round_key:
   _rod(c,at-Vector3(0,.030,0),at-Vector3(0,.004,0),.037,"Trim",BRASS,-1.,10)
   _rod(c,at-Vector3(0,.013,0),at+Vector3(0,.001,0),.029,group,cap_color,-1.,10)
  else:
   _box(c,at-Vector3(0,.014,0),Vector3(.084,.026,.062),"Trim",BRASS)
   _box(c,at-Vector3(0,.004,0),Vector3(.071,.012,.051),group,cap_color)
  _cap_label(anchor,key)
 rig.set_meta("controls",index)

static func _fixed_base(rig:Node3D,parked:=false)->void:
 var p=Craft.new()
 _box(p,Vector3(0,.010,.007),Vector3(.820,.019,.592),"WalnutFrame",PLY)
 _box(p,Vector3(0,.027,.005),Vector3(.786,.017,.563),"EnamelBase",TEAL)
 # Recess the actual catch basin; the indexing turntable is the work surface.
 _box(p,Vector3(0,.036,.015),Vector3(.754,.014,.520),"MatteBed",Color("67786e"))
 for side:float in [-1.,1.]:
  _box(p,Vector3(side*.369,.049,.014),Vector3(.012,.028,.512),"WetReturn",TEAL)
 for z:float in [-.240,.267]:
  _box(p,Vector3(0,.049,z),Vector3(.748,.027,.012),"WetReturn",TEAL)
 # Shallow screened sump returning to reservoir on the rear side.
 _rod(p,Vector3(.305,.041,-.164),Vector3(.305,.047,-.164),.034,"WetReturn",TEAL,-1.,12)
 for dx:float in [-.016,0.,.016]:
  _box(p,Vector3(.305+dx,.0479,-.164),Vector3(.006,.002,.039),"MatteBed",INK)
 _rod(p,Vector3(.35,.029,-.181),Vector3(.395,.029,-.181),.015,"WetReturn",TEAL,-1.,8)
 _rod(p,Vector3(.395,.029,-.181),Vector3(.395,.018,-.257),.014,"WetReturn",TEAL,-1.,8)
 var pivot:=_node(rig,"IndexedTurntable");var tc=Craft.new()
 _rod(tc,Vector3(0,.037,0),Vector3(0,.050,0),.248,"IndexRim",BRASS,-1.,40)
 _rod(tc,Vector3(0,.0499,0),Vector3(0,DECK_TOP,0),.241,"TurntableTop",Color("b1ae98"),-1.,40)
 for i in 24:
  var dir:=Vector3(cos(i*TAU/24.),0,sin(i*TAU/24.))
  _rod(tc,dir*.242+Vector3.UP*.0507,dir*(.251 if i%6==0 else .248)+Vector3.UP*.0507,.0013,"IndexTicks",INK,-1.,4)
 tc.mount(pivot,{"IndexRim":_mat(BRASS,.39,.52),"TurntableTop":_mat(Color("b1ae98"),.72,.03)})
 # The surround is only 0.2 mm under the rotating plate. The contour
 # seats wide asymmetric pieces, without coplanar/z-fighting decorative pads.
 var wings:=SurfaceTool.new();wings.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 64:
  var va:=Vector3(cos(j*TAU/64.),0,sin(j*TAU/64.));var vb:=Vector3(cos((j+1)*TAU/64.),0,sin((j+1)*TAU/64.))
  var ra:=minf(.346/maxf(.00001,absf(va.x)),.252/maxf(.00001,absf(va.z)))
  var rb:=minf(.346/maxf(.00001,absf(vb.x)),.252/maxf(.00001,absf(vb.z)))
  var y:=Vector3.UP*(DECK_TOP-.0002)
  _quad(wings,va*.250+y,va*ra+y,vb*rb+y,vb*.250+y,Vector3.UP)
 p.add(wings.commit(),Transform3D.IDENTITY,"RestWing",Color("a8a791"))
 # Four rigid joints for the flexible feed. update_geometry() bridges the
 # fixed valve and the moving nozzle rather than leaving two open pipes.
 var joint:=_node(rig,"Hose");var tube:=CylinderMesh.new();tube.top_radius=.006;tube.bottom_radius=.006;tube.height=1.;tube.radial_segments=7;tube.rings=0
 var rubber:=_mat(Color("47796e"),.62,.04)
 for j in 4:
  var link:=MeshInstance3D.new();link.name="Hose"+str(j);link.mesh=tube;link.material_override=rubber;joint.add_child(link)
 # Soft return line is intentionally behind the table, never through the stone.
 var rear:=[Vector3(-.37,.065,-.215),Vector3(-.381,.188,-.233),Vector3(-.365,.345,-.215),Vector3(-.318,.398,-.216)]
 for i in range(rear.size()-1):_rod(p,rear[i],rear[i+1],.009,"CoolantFeed",Color("4c847d"),-1.,8)
 _rod(p,rear[0]-Vector3.UP*.025,rear[0]+Vector3.UP*.018,.016,"Trim",BRASS,-1.,8)
 # The black workface directly supports the active stone; engraved rulers and
 # chips of brass live off its support plane.
 for x:float in [-.365,.365]:
  _box(p,Vector3(x,.053,.008),Vector3(.021,.016,.496),"EnamelBase",TEAL)
  for j in 11:
   var z:float=-.18+j*.037
   _box(p,Vector3(x,.063,z),Vector3(.016 if (j%5)==0 else .011,.003,.0024),"Trim",BRASS)
 _box(p,Vector3(0,.041,.340),Vector3(.790,.042,.136),"EnamelBase",TEAL,-.11)
 _box(p,Vector3(0,.028,.415),Vector3(.632,.031,.086),"WalnutFrame",PLY)
 for x:float in [-.381,.381]:
  _box(p,Vector3(x,.024,.282),Vector3(.033,.037,.045),"Trim",BRASS)
  _box(p,Vector3(x,.053,-.225),Vector3(.053,.031,.049),"Trim",BRASS)
  _box(p,Vector3(x,.233,-.225),Vector3(.032,.363,.034),"EnamelBase",TEAL)
  _box(p,Vector3(x,.370,-.188),Vector3(.027,.105,.030),"EnamelBase",TEAL,.70)
 _box(p,Vector3(0,.417,-.222),Vector3(.790,.029,.050),"EnamelBase",TEAL)
 for x in [-.27,.27]:
  _box(p,Vector3(x,.428,-.222),Vector3(.042,.018,.051),"Trim",BRASS)
 _controls(rig,p)
 if parked:
  rig.get_node("Controls").hide() # Physical caps stay; legends lit for the operator only.
 p.mount(rig,{"Trim":_mat(BRASS,.40,.45),"EnamelBase":_mat(TEAL,.43,.13)})

static func _jaw(parent:Node3D,key:String,flank:float)->Node3D:
 var jaw:=_node(parent,key)
 var m=Craft.new()
 _box(m,Vector3(flank*.031,-.017,0),Vector3(.062,.084,.067),"JawCasting",TEAL)
 _box(m,Vector3(flank*.060,-.044,0),Vector3(.090,.037,.077),"JawCasting",TEAL)
 _box(m,Vector3(flank*.005,0,0),Vector3(.010,.051,.058),"PaddedFace",MOSS)
 for z:float in [-.017,0.,.017]:
  _box(m,Vector3(flank*.0006,0,z),Vector3(.0015,.040,.003),"PadGrooves",INK)
 _rod(m,Vector3(flank*.055,-.022,0),Vector3(flank*.101,-.022,0),.010,"Pinions",BRASS,-1.,8)
 var arm_at:=Vector3(flank*.105,-.022,0)
 _rod(m,arm_at-Vector3(0,.033,0),arm_at+Vector3(0,.033,0),.005,"Pinions",BRASS,-1.,6)
 for y:float in [-.033,.033]:
  _rod(m,arm_at+Vector3(-.003,y,0),arm_at+Vector3(.003,y,0),.007,"Pinions",BRASS,-1.,7)
 m.mount(jaw,{"Pinions":_mat(BRASS,.38,.42),"JawCasting":_mat(TEAL,.44,.13)})
 return jaw

static func _gantry(parent:Node3D)->void:
 var m=Craft.new()
 for z:float in [.039,.071]:
  _rod(m,Vector3(-.441,.0,z),Vector3(.441,.0,z),.009,"GuideRails",METAL,-1.,9)
 for x:float in [-.432,.432]:
  _box(m,Vector3(x,0,.055),Vector3(.039,.053,.079),"GuideShoes",TEAL)
  _rod(m,Vector3(x-.006,.004,.049),Vector3(x+.006,.004,.049),.012,"GuideScrews",BRASS,-1.,8)
 # A short coaxial radial collar supports both guide rods from above.
 _box(m,Vector3(0,.012,.055),Vector3(.043,.032,.058),"GuideShoes",TEAL)
 m.mount(parent,{"GuideRails":_mat(METAL,.38,.46)})

static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3)->void:
 var vs:=[a,b,c,a,c,d] if (c-a).cross(b-a).dot(n)>0. else [a,c,b,a,d,c]
 for v:Vector3 in vs:st.set_normal(n);st.add_vertex(v)

static func _head(parent:Node3D)->void:
 var m=Craft.new()
 _box(m,Vector3(0,.200,.051),Vector3(.084,.047,.096),"CrownCarriage",TEAL)
 _box(m,Vector3(0,.121,.070),Vector3(.042,.162,.041),"CrownCarriage",TEAL)
 _rod(m,Vector3(0,0,.008),Vector3(0,0,.076),.027,"CrownCarriage",TEAL,-1.,12)
 # A curved solid stamped guard covers only the upper arc. Leave the exposed
 # working quadrant readable; this is not a cage of free-floating rods.
 var shell:=SurfaceTool.new();shell.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 24:
  var a:=lerpf(.14,PI-.14,float(i)/24.);var b:=lerpf(.14,PI-.14,float(i+1)/24.)
  var d:=Vector3(cos(a),sin(a),0);var e:=Vector3(cos(b),sin(b),0)
  for side:float in [-1.,1.]:
   var off:=Vector3(0,0,side*.026)
   _quad(shell,d*.162+off,e*.162+off,e*.103+off,d*.103+off,Vector3(0,0,side))
  _quad(shell,d*.162+Vector3.BACK*.026,d*.162-Vector3.BACK*.026,e*.162-Vector3.BACK*.026,e*.162+Vector3.BACK*.026,(d+e).normalized())
 m.add(shell.commit(),Transform3D.IDENTITY,"GuardSkin",Color("648a76"))
 # Downward angled brass nozzle; active coolant still requires true disc contact.
 var tip:=[Vector3(-.058,.177,.06),Vector3(-.095,.132,.04),Vector3(-.11,.071,.017)]
 for j in 2:_rod(m,tip[j],tip[j+1],.009 if j==0 else .006,"CoolantFeed",BRASS,-1.,8)
 # Rolled safety edge on the upper guard.
 for i in 12:
  var a:float=.16+2.78*float(i)/12.
  var b:float=.16+2.78*float(i+1)/12.
  for z:float in [-.021,.024]:
   var q:=Vector3(cos(a)*.153,sin(a)*.153,z)
   var r:=Vector3(cos(b)*.153,sin(b)*.153,z)
   _rod(m,q,r,.012,"Guard",TEAL,-1.,6)
   if z<0.:
    _rod(m,q,q+Vector3(0,0,.046),.011,"Guard",TEAL,-1.,5)
 m.mount(parent,{"CrownCarriage":_mat(TEAL,.4,.20),"Guard":_mat(TEAL,.36,.2)})
 var blade:=_node(parent,"Blade")
 var d=Craft.new()
 _rod(d,Vector3(0,0,-KERF_HALF),Vector3(0,0,KERF_HALF),BLADE_RADIUS,"BladeSteel",METAL,-1.,36)
 _rod(d,Vector3(0,0,-.008),Vector3(0,0,.008),.031,"Hub",BRASS,-1.,12)
 for i in 12:
  var a:=TAU*float(i)/12.
  var axis:=Vector3(cos(a),sin(a),0)
  var tap:=Vector3(-sin(a),cos(a),0)
  for sign_:float in [-1.,1.]:
   var shift:=Vector3(0,0,(KERF_HALF+.00035)*sign_)
   _rod(d,axis*.113+shift,axis*.094+tap*.011+shift,.0018,"SpinMarks",INK,-1.,4)
 d.mount(blade,{"BladeSteel":_mat(METAL,.32,.65),"Hub":_mat(BRASS,.42,.38)})

static func mount(parent:Node3D,parked:=false)->Node3D:
 var rig:=_node(parent,"FreeSawRig")
 _fixed_base(rig,parked)
 var axis:=_node(rig,"ClampFrame")
 _jaw(axis,"JawLeft",-1.)
 _jaw(axis,"JawRight",1.)
 var stem:=MeshInstance3D.new();stem.name="AdjustableTrackLink"
 var stock:=CylinderMesh.new();stock.height=1.;stock.top_radius=.012;stock.bottom_radius=.012;stock.radial_segments=8;stock.rings=0
 stem.mesh=stock;stem.material_override=_mat(METAL,.45,.42);rig.add_child(stem)
 _gantry(_node(rig,"PlaneTrack"))
 _head(_node(rig,"BladeHead"))
 set_pose(rig,Vector3.FORWARD,0.,0.,false)
 return rig

static func marker(rig:Node3D,key:String)->Vector3:
 var index:Dictionary=rig.get_meta("controls",{})
 var hit:=index.get(key) as Node3D
 return hit.global_position if is_instance_valid(hit) else rig.global_position

static func _limits(points:PackedVector3Array,axis:Vector3)->Vector2:
 var low:=INF
 var high:=-INF
 for p in points:
  var u:=p.dot(axis)
  low=minf(low,u)
  high=maxf(high,u)
 return Vector2(low,high)

static func _view_axes(n:Vector3)->Basis:
 var high:=Vector3.UP-n*n.y
 if high.length_squared()<.0001:high=Vector3.BACK-n*n.z
 var v:=high.normalized()
 return Basis(v.cross(n).normalized(),v,n)


# Fixed gantry to reversible rotary/linear guide. There are no loose legs in
# front of the work. Re-seat the flexible coolant hose for each carriage pose.
static func _linkage(rig:Node3D,head:Node3D,rail:Node3D)->void:
 var port:=head.transform*Vector3(-.058,.177,.060)
 var anchor:=Vector3(-.318,.398,-.216)
 var path:=[anchor,anchor.lerp(port,.24)+Vector3(0,.022,-.018),anchor.lerp(port,.52)+Vector3(0,.030,-.028),anchor.lerp(port,.80)+Vector3(0,.022,-.016),port]
 var hose:=rig.get_node("Hose")
 for i in 4:
  var line:Vector3=path[i+1]-path[i]
  var joint:=hose.get_child(i) as Node3D
  joint.visible=line.length_squared()>.0000001
  if joint.visible:joint.transform=Transform3D(Basis(Quaternion(Vector3.UP,line.normalized())).scaled_local(Vector3(1.,line.length(),1.)),(path[i+1]+path[i])*.5)
 var joint_a:=Vector3(0,.417,-.222);var joint_b:=rail.transform*Vector3(0,.026,.055)
 var bar:=rig.get_node("AdjustableTrackLink") as MeshInstance3D
 var length_:Vector3=joint_b-joint_a
 if length_.length()>.0005:
  bar.transform=Transform3D(Basis(Quaternion(Vector3.UP,length_.normalized())).scaled_local(Vector3(1.,length_.length(),1.)),(joint_a+joint_b)*.5)

# Pure absolute interpolation: capture one working frame and keep it intact
# through repeated samples of the same reveal. set_pose starts a fresh cycle.
# First lift the disc straight off its ending path; only then swing and stow
# into the upper rear-left bay, away from both displayed children and clamps.
static func set_receiving_park(rig:Node3D,weight:float)->void:
 var head:=rig.get_node("BladeHead") as Node3D;var rail:=rig.get_node("PlaneTrack") as Node3D
 if not rig.has_meta("receiving_base"):rig.set_meta("receiving_base",[head.transform,rail.transform])
 var base:Array=rig.get_meta("receiving_base")
 var start:Transform3D=base[0];var track:Transform3D=base[1]
 var t:=clampf(weight,0.,1.);var lift:=smoothstep(0.,.38,t);var slide:=smoothstep(.38,.84,t);var lower:=smoothstep(.84,1.,t)
 var top_y:=maxf(start.origin.y+.115,.426)
 var dest:=Vector3(-.318,top_y,-.222)
 var raised:=start.origin+Vector3.UP*(top_y-start.origin.y)*lift
 var at:=raised.lerp(dest,slide)
 at.y-=.047*lower
 var orient:=start.basis.slerp(_view_axes(Vector3.RIGHT),slide).orthonormalized()
 head.transform=Transform3D(orient,at)
 # Keep blade/track rolling on the guide. Relative travel along it retracts
 # during the sideways slew, rather than translating an orphaned blade.
 var offset:Vector3=start.basis.inverse()*(track.origin-start.origin)
 var shift:=offset.lerp(Vector3(.130,.200,0),slide)
 rail.transform=Transform3D(orient,at+orient*shift)
 _linkage(rig,head,rail)

static func set_pose(rig:Node3D,normal:Vector3,offset_m:float,progress:float,clamped:bool,
  stone_origin:Vector3=DEFAULT_ORIGIN,piece_bounds:AABB=DEFAULT_BOUNDS,
  piece_vertices:PackedVector3Array=PackedVector3Array())->void:
 if normal.length_squared()<.000001:return
 var n:=normal.normalized()
 var points:=piece_vertices
 if points.is_empty():
  for i in 8:points.append(piece_bounds.get_endpoint(i))
 var t:=clampf(progress,0.,1.)
 var axes:=_view_axes(n)
 # Start opposite the player's +Z edge when the rail spans depth. The
 # parked carriage does not stand between the first-person lens and buttons.
 var u:Vector3=axes.x if axes.x.z>=0. else -axes.x
 var v:=axes.y
 var span:=_limits(points,u)
 var rise:=_limits(points,v)
 var plane_point:=stone_origin+n*offset_m
 var frame_centre:=plane_point+u*(span.x+span.y)*.5+v*maxf(.022,(rise.x+rise.y)*.5+.014)
 # Keep the visible blade at the blade kerf height, not embedded in the
 # tabletop when a very small leftover sits lower than a whole rough.
 var low_centre_y:=DECK_TOP+BLADE_RADIUS*sqrt(maxf(0.,1.-n.y*n.y))-.002
 if v.y>.01 and frame_centre.y<low_centre_y:
  frame_centre+=v*((low_centre_y-frame_centre.y)/v.y)
 var head:=rig.get_node("BladeHead") as Node3D
 head.basis=axes
 head.position=frame_centre+u*(lerpf(span.x-BLADE_RADIUS-.012,span.y+BLADE_RADIUS+.012,t)-(span.x+span.y)*.5)
 var rail:=rig.get_node("PlaneTrack") as Node3D
 rail.transform=Transform3D(axes,frame_centre+v*.200)
 if rig.has_meta("receiving_base"):rig.remove_meta("receiving_base")
 _linkage(rig,head,rail)
 var blade:=head.get_node("Blade") as Node3D
 blade.rotation.z=0. if DisplayServer.accessibility_should_reduce_animation()==1 else -t*TAU*3.4

 var jaw_axis:=Vector3(n.x,0.,n.z)
 if jaw_axis.length_squared()<.0001:jaw_axis=Vector3.RIGHT
 jaw_axis=jaw_axis.normalized()
 if jaw_axis.x<-.0001 or (absf(jaw_axis.x)<=.0001 and jaw_axis.z<0.):jaw_axis=-jaw_axis
 var across:=jaw_axis.cross(Vector3.UP)
 var jaw_root:=rig.get_node("ClampFrame") as Node3D
 jaw_root.basis=Basis(jaw_axis,Vector3.UP,across)
 jaw_root.position=stone_origin
 var turn:=rig.get_node("IndexedTurntable") as Node3D
 turn.basis=jaw_root.basis
 var extrema:=_limits(points,jaw_axis)
 var gap:=.001 if clamped else .073
 for key:String in ["JawLeft","JawRight"]:
  var side:float=-1. if key=="JawLeft" else 1.
  var boundary:float=extrema.x if side<0. else extrema.y
  var tangential:=0.
  var height:=stone_origin.y
  if not piece_vertices.is_empty():
   var match_count:=0
   height=0.
   for p in points:
    if absf(p.dot(jaw_axis)-boundary)<=.006:
     match_count+=1
     tangential+=p.dot(across)
     height+=p.y+stone_origin.y
   if match_count>0:
    tangential/=float(match_count)
    height/=float(match_count)
  var jaw:=jaw_root.get_node(key) as Node3D
  jaw.position=Vector3(boundary+side*gap,maxf(DECK_TOP+.052,height)-stone_origin.y,clampf(tangential,-.12,.12))
