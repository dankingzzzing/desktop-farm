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

static func _fixed_base(rig:Node3D)->void:
 var p=Craft.new()
 _box(p,Vector3(0,.010,.007),Vector3(.820,.019,.592),"WalnutFrame",PLY)
 _box(p,Vector3(0,.027,.005),Vector3(.786,.017,.563),"EnamelBase",TEAL)
 _box(p,Vector3(0,.043,.015),Vector3(.754,.024,.520),"MatteBed",INK)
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
  _box(m,Vector3(x,-.098,.086),Vector3(.027,.195,.032),"GuideShoes",TEAL)
 m.mount(parent,{"GuideRails":_mat(METAL,.38,.46)})

static func _head(parent:Node3D)->void:
 var m=Craft.new()
 _box(m,Vector3(0,.200,.051),Vector3(.084,.047,.096),"CrownCarriage",TEAL)
 _box(m,Vector3(0,.121,.070),Vector3(.042,.162,.041),"CrownCarriage",TEAL)
 _rod(m,Vector3(0,0,.008),Vector3(0,0,.076),.027,"CrownCarriage",TEAL,-1.,12)
 # The round disk is behind an upper guard; the lower working arc is exposed.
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

static func mount(parent:Node3D)->Node3D:
 var rig:=_node(parent,"FreeSawRig")
 _fixed_base(rig)
 var axis:=_node(rig,"ClampFrame")
 _jaw(axis,"JawLeft",-1.)
 _jaw(axis,"JawRight",1.)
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
