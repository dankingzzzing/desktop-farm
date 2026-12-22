extends RefCounted
## Five readable rooflines on the same checked ground. Tier III is the
## unchanged pre-J5 Art.build() shell; this module deliberately emits none at III.
## Lower upper-tier columns use the exact rectangles trusted by field movement.
const MeshCraft=preload("res://scripts/mesh_craft.gd")
const Footprint=preload("res://scripts/lapidary_workshop_footprint.gd")
const CEDAR:=Color("78553f")
const PINE:=Color("b1845f")
const PLASTER:=Color("e0d3b2")
const STONE:=Color("888575")
const RUST:=Color("b17959")
const CLAY:=Color("9e6552")
const TEAL:=Color("679089")
const PATINA:=Color("4e786f")
const COPPER:=Color("c09862")
const BRASS:=Color("d5ae71")
const GLASS:=Color(.65,.85,.80,.23)
const GREEN:=Color("749570")

static func _box(c,p:Vector3,size:Vector3,key:String,col:Color,pitch:float=0.,roll:float=0.)->void:
 var mesh:=BoxMesh.new()
 mesh.size=size
 c.add(mesh,Transform3D(Basis(Vector3.FORWARD,roll)*Basis(Vector3.RIGHT,pitch),p),key,col)

static func _rod(c,a:Vector3,b:Vector3,r:float,key:String,col:Color,sides:int=7)->void:
 var delta:=b-a
 if delta.length_squared()<.00000001:return
 var mesh:=CylinderMesh.new()
 mesh.bottom_radius=r
 mesh.top_radius=r
 mesh.height=delta.length()
 mesh.radial_segments=sides
 mesh.rings=0
 c.add(mesh,Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized())),(a+b)*.5),key,col)

static func _roof_yz(c,x:float,w:float,a:Vector2,b:Vector2,thickness:float,key:String,col:Color)->void:
 var delta:=b-a # x of Vector2 is Z; y is world height
 _box(c,Vector3(x,(a.y+b.y)*.5,(a.x+b.x)*.5),Vector3(w,thickness,delta.length()),key,col,-atan2(delta.y,delta.x))

static func _quad(st:SurfaceTool,points:Array[Vector3],outward:Vector3)->void:
 var normal:Vector3=(points[2]-points[0]).cross(points[1]-points[0]).normalized()
 var order:=[0,1,2,0,2,3]
 if normal.dot(outward)<0.:
  normal=-normal
  order=[0,2,1,0,3,2]
 for i:int in order:
  st.set_normal(normal)
  st.add_vertex(points[i])

static func _roof_xy(c,z:float,d:float,a:Vector2,b:Vector2,thickness:float,key:String,col:Color)->void:
 # Author exact panel profile endpoints, rather than rotating a box via
 # FORWARD (-Z): neighboring segments share their whole longitudinal edge.
 var nz:=z-d*.5
 var fz:=z+d*.5
 var h:=thickness*.5
 var lt0:=Vector3(a.x,a.y+h,nz);var lt1:=Vector3(a.x,a.y+h,fz)
 var rt0:=Vector3(b.x,b.y+h,nz);var rt1:=Vector3(b.x,b.y+h,fz)
 var lb0:=Vector3(a.x,a.y-h,nz);var lb1:=Vector3(a.x,a.y-h,fz)
 var rb0:=Vector3(b.x,b.y-h,nz);var rb1:=Vector3(b.x,b.y-h,fz)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 _quad(st,[lt0,rt0,rt1,lt1],Vector3.UP)
 _quad(st,[lb0,lb1,rb1,rb0],Vector3.DOWN)
 _quad(st,[lt0,lb0,rb0,rt0],Vector3.FORWARD)
 _quad(st,[lt1,rt1,rb1,lb1],Vector3.BACK)
 _quad(st,[lt0,lt1,lb1,lb0],Vector3.LEFT)
 _quad(st,[rt0,rb0,rb1,rt1],Vector3.RIGHT)
 st.index()
 c.add(st.commit(),Transform3D.IDENTITY,key,col)

static func _perch(c,x:float,z:float,top:float,thickness:float=.126)->void:
 _box(c,Vector3(x,(top-.285)*.5,z),Vector3(thickness,top+.285,thickness),"TimberPosts",CEDAR)
 _box(c,Vector3(x,.160,z),Vector3(thickness+.033,.28,thickness+.033),"StoneFoot",STONE)

static func _tier_front_posts(shell:Node3D,c,tier:int,y:float)->void:
 var rects:=Footprint.front_post_rects(tier)
 for i in rects.size():
  var rect:Rect2=rects[i]
  var m=MeshCraft.new()
  var middle:=rect.get_center()
  _box(m,Vector3(middle.x,(y-.285)*.5,middle.y),Vector3(rect.size.x,y+.285,rect.size.y),
   "J5FrontPostLeft" if i==0 else "J5FrontPostRight",CEDAR)
  m.mount(shell)
  # Stone foot inset, deliberately no wider than the authoritative solid post.
  _box(c,Vector3(middle.x,.17,middle.y),Vector3(rect.size.x-.014,.274,rect.size.y),
   "StoneFoot",STONE)
  var to_center:float=.29 if i==0 else -.29
  _rod(c,Vector3(middle.x,y-.30,middle.y),Vector3(middle.x+to_center,y-.016,middle.y),
   .048 if tier==4 else .054,"Truss",CEDAR,6)
  _box(c,Vector3(middle.x,y+.016,middle.y),Vector3(rect.size.x+.06,.060,rect.size.y+.07),
   "CarvedCornice",PINE)
  var head_y:=2.528 if tier==4 else 2.622
  _box(c,Vector3(middle.x,(y+head_y)*.5,middle.y),Vector3(rect.size.x*.79,head_y-y,rect.size.y*.83),"Truss",CEDAR)

static func _rear(c,intervals:Array[Vector2],bottom:float,top:float,height:float,window_bars:int=1)->void:
 var cursor:float=-1.83
 var z:float=-.841
 _box(c,Vector3(0,.04,z),Vector3(3.72,.52,.111),"StoneFoot",STONE)
 _box(c,Vector3(0,(.28+bottom)*.5,z),Vector3(3.66,bottom-.28,.092),"PlasterWall",PLASTER)
 _box(c,Vector3(0,(top+height)*.5,z),Vector3(3.66,height-top,.092),"PlasterWall",PLASTER)
 for interval:Vector2 in intervals:
  if interval.x>cursor+.003:
   _box(c,Vector3((cursor+interval.x)*.5,(bottom+top)*.5,z),Vector3(interval.x-cursor,top-bottom,.092),"PlasterWall",PLASTER)
  cursor=interval.y
  var width:=interval.y-interval.x
  var x:=(interval.x+interval.y)*.5
  for y in [bottom,top]:
   _box(c,Vector3(x,y,z+.024),Vector3(width+.076,.057,.119),"WindowJamb",CEDAR)
  for vx in [interval.x,interval.y]:
   _box(c,Vector3(vx,(bottom+top)*.5,z+.024),Vector3(.055,top-bottom,.117),"WindowJamb",CEDAR)
  _box(c,Vector3(x,bottom-.021,z+.05),Vector3(width+.101,.043,.183),"WindowSill",PINE)
  if window_bars>0:
   _box(c,Vector3(x,(bottom+top)*.5,z+.026),Vector3(width,.024,.054),"WindowJamb",CEDAR)
   for i in range(1,window_bars+1):
    var xx:=lerpf(interval.x,interval.y,float(i)/float(window_bars+1))
    _box(c,Vector3(xx,(bottom+top)*.5,z+.026),Vector3(.025,top-bottom,.049),"WindowJamb",CEDAR)
   _box(c,Vector3(x,(bottom+top)*.5,z),Vector3(width-.027,top-bottom-.027,.012),"J5RearGlass",GLASS)
 if cursor<1.829:
  _box(c,Vector3((cursor+1.83)*.5,(bottom+top)*.5,z),Vector3(1.83-cursor,top-bottom,.092),"PlasterWall",PLASTER)
 _box(c,Vector3(0,.808,z+.021),Vector3(3.73,.071,.114),"WindowSill",PINE)

static func _gem(c,at:Vector3,width:float,key:String,col:Color)->void:
 var border:=[Vector3(-.50,.16,0),Vector3(-.26,.47,0),Vector3(.26,.47,0),Vector3(.50,.16,0),Vector3(0,-.56,0)]
 var tip:=at+Vector3(.05,.07,.087)*width
 for i in 5:
  var a:Vector3=at+border[i]*width
  var b:Vector3=at+border[(i+1)%5]*width
  _rod(c,a,b,.012,key,col,5)
  if i in [0,2,4]:_rod(c,tip,a,.009,key,col,5)

static func _tier_i(c)->void:
 # An exposed farmer's lean-to: slats carry rain back over the hand tool wall.
 for x:float in [-1.84,1.84]:
  _perch(c,x,-.800,2.33,.134)
  _perch(c,x,.337,1.987,.121)
  _rod(c,Vector3(x,1.74,.337),Vector3(x*.82,1.984,.337),.044,"Truss",PINE)
  _rod(c,Vector3(x,1.79,.337),Vector3(x,2.114,-.141),.043,"Truss",CEDAR)
 for j in 17:
  var x:float=-2.036+float(j)*.252
  var a:=Vector2(-1.029,2.434+.014*sin(float(j)*1.4))
  var b:=Vector2(.644+.022*sin(float(j)*2.1),2.018+.011*sin(float(j)*1.4))
  _roof_yz(c,x,.258,a,b,.083,"RoofTimber" if j%4 else "RoofTimberLight",CEDAR if j%4 else PINE)
 _box(c,Vector3(0,2.000,.384),Vector3(3.86,.098,.109),"Truss",CEDAR)
 _box(c,Vector3(0,1.764,-.833),Vector3(3.66,.058,.091),"WindowSill",PINE)
 _box(c,Vector3(0,1.112,-.831),Vector3(3.68,.063,.094),"WindowSill",PINE)
 for i in 13:
  var x:float=-1.74+float(i)*.29
  var h:float=.51+.10*sin(float(i)*3.1)
  _box(c,Vector3(x,1.10+h*.5,-.836),Vector3(.229,h,.075),"RackingSlats" if i%3 else "WindowSill",CEDAR if i%3 else PINE)
 _gem(c,Vector3(-1.21,1.867,.418),.117,"GemBadge",GREEN)

static func _tier_ii(c)->void:
 # A front-facing gable and projecting roof bed are plainly unlike the first
 # lean-to. An open rear panel lights the original cutting counter.
 for x:float in [-1.864,1.864]:
  for z:float in [-.775,.353]:_perch(c,x,z,2.06)
  _box(c,Vector3(x,1.067,-.291),Vector3(.094,.490,1.125),"StoneKneeWall",STONE)
  _box(c,Vector3(x,1.322,-.291),Vector3(.119,.045,1.143),"WindowSill",PINE)
 var ridge:=Vector2(-.21,2.728)
 var edge_l:=Vector2(-2.128,2.071)
 var edge_r:=Vector2(2.103,2.111)
 _roof_xy(c,-.059,1.986,edge_l,ridge,.092,"RoofClay",CLAY)
 _roof_xy(c,-.059,1.986,ridge,edge_r,.096,"RoofClay",CLAY)
 for j in 12:
  var z:float=-.908+j*.160
  _roof_xy(c,z,.091,edge_l+Vector2(0,.048),ridge+Vector2(0,.049),.037,"RoofClayEdge",RUST)
  _roof_xy(c,z,.091,ridge+Vector2(0,.049),edge_r+Vector2(0,.048),.037,"RoofClayEdge",RUST)
 _rod(c,Vector3(ridge.x,2.794,-1.048),Vector3(ridge.x,2.794,.963),.051,"RoofClayEdge",RUST,10)
 for z:float in [-.61,.675]:
  _rod(c,Vector3(-1.93,2.119,z),Vector3(ridge.x,2.66,z),.059,"Truss",CEDAR,6)
  _rod(c,Vector3(ridge.x,2.66,z),Vector3(1.93,2.135,z),.059,"Truss",CEDAR,6)
  _box(c,Vector3(0,2.10,z),Vector3(3.88,.105,.119),"Truss",CEDAR)
 _rod(c,Vector3(ridge.x,2.11,.702),Vector3(ridge.x,2.65,.702),.055,"Truss",CEDAR,7)
 _gem(c,Vector3(ridge.x,2.392,.757),.213,"GemBadge",COPPER)
 var windows:Array[Vector2]=[Vector2(-.56,.59)]
 _rear(c,windows,1.327,1.911,2.08,0)

static func _tier_iv(shell:Node3D,c)->void:
 # Two staggered roof levels form a real vertical glazed north-facing strip.
 # The front eave covers part of the existing approach, no enclosed extra room.
 for x:float in [-1.865,1.865]:
  _perch(c,x,-.796,2.456,.158)
  _box(c,Vector3(x,1.080,-.291),Vector3(.105,.51,1.105),"StoneKneeWall",STONE)
 _tier_front_posts(shell,c,4,2.372)
 _box(c,Vector3(0,2.427,.88),Vector3(3.97,.109,.148),"Truss",CEDAR)
 var front:=Vector2(1.587,2.274)
 var low:=Vector2(.245,2.776)
 var high:=Vector2(.240,3.382)
 var back:=Vector2(-1.058,2.488)
 _roof_yz(c,0,4.248,low,front,.097,"RoofPatina",PATINA)
 _roof_yz(c,0,4.171,back,high,.102,"RoofPatina",PATINA)
 for i in 15:
  var x:float=-1.991+i*.284
  _roof_yz(c,x,.059,low+Vector2(0,.049),front+Vector2(0,.049),.060,"StandingSeams",TEAL)
  _roof_yz(c,x,.059,back+Vector2(0,.050),high+Vector2(0,.050),.064,"StandingSeams",TEAL)
 for z in [front.x,back.x]:_box(c,Vector3(0,front.y if z==front.x else back.y,z),Vector3(4.23,.094,.075),"CarvedCornice",PINE)
 var strip_bottom:=2.809
 var strip_top:=3.328
 for y in [strip_bottom,strip_top]:
  _box(c,Vector3(0,y,.239),Vector3(4.0,.053,.094),"J5Clerestory",CEDAR)
 for i in 10:
  var x:float=-1.984+i*.441
  _box(c,Vector3(x,(strip_bottom+strip_top)*.5,.239),Vector3(.045,strip_top-strip_bottom,.058),"J5Clerestory",CEDAR)
 for i in 9:
  var x:float=-1.765+i*.441
  _box(c,Vector3(x,(strip_bottom+strip_top)*.5,.230),Vector3(.393,strip_top-strip_bottom-.034,.016),"J5ClerestoryGlass",GLASS)
 var windows:Array[Vector2]=[Vector2(-1.53,-.63),Vector2(.47,1.57)]
 _rear(c,windows,1.257,2.142,2.487,1)
 _gem(c,Vector3(-1.36,2.386,.939),.158,"GemBadge",COPPER)

static func _tier_v(shell:Node3D,c)->void:
 # The gem hall has a genuine faceted barrel roof, gallery fan and deeper
 # walk-under front eave. Exposed ribs transfer to paired front posts.
 for x:float in [-1.866,1.866]:
  _perch(c,x,-.791,2.456,.167)
  _box(c,Vector3(x,1.077,-.278),Vector3(.102,.585,1.075),"StoneKneeWall",STONE)
  _box(c,Vector3(x,1.510,-.708),Vector3(.105,.64,.229),"PlasterWall",PLASTER)
  _box(c,Vector3(x,1.395,-.272),Vector3(.137,.071,1.151),"WindowSill",PINE)
 _tier_front_posts(shell,c,5,2.430)
 _box(c,Vector3(0,2.463,1.04),Vector3(3.988,.112,.150),"Truss",CEDAR)
 var ribs:Array[Vector2]=[Vector2(-2.130,2.369),Vector2(-1.723,2.820),Vector2(-1.178,3.183),
  Vector2(-.56,3.454),Vector2(0,3.558),Vector2(.56,3.454),Vector2(1.178,3.183),
  Vector2(1.723,2.820),Vector2(2.130,2.369)]
 for i in ribs.size()-1:
  var a:=ribs[i]
  var b:=ribs[i+1]
  var glass:bool=i in [3,4]
  var key:String="J5VaultGlass" if glass else ("RoofCopper" if i%2==0 else "RoofCopperWarm")
  var col:Color=GLASS if glass else (COPPER if i%2==0 else Color("ae865b"))
  _roof_xy(c,.281,2.685,a,b,.090,key,col)
  # External copper caps lap the roof sheets. Inside, three full profiled
  # ribs actually touch the sheets; from the porch their undersides read
  # as continuous wood arches rather than unattached decorative slats.
  for z in [-.984,-.584,.196,1.090,1.581]:
   _roof_xy(c,z,.070,a+Vector2(0,.049),b+Vector2(0,.049),.044,"VaultRibs",RUST)
  for z in [-.820,.117,1.040,1.550]:
   _roof_xy(c,z,.071,a-Vector2(0,.081),b-Vector2(0,.081),.097,"VaultInnerRibs",CEDAR)
  if i>0:_rod(c,Vector3(a.x,a.y+.047,-1.047),Vector3(a.x,a.y+.047,1.626),.018,"VaultRibs",RUST,6)
  if glass:
   var mid:=(a+b)*.5
   _rod(c,Vector3(mid.x,mid.y+.044,-1.055),Vector3(mid.x,mid.y+.044,1.618),.016,"VaultRibs",RUST,6)
 var top_mid:=Vector3(0,3.548,1.621)
 _rod(c,top_mid,top_mid+Vector3.UP*.130,.026,"VaultRibs",COPPER,8)
 var foot:=Vector3(0,2.477,1.571)
 for i in range(1,ribs.size()-1):
  var p:=ribs[i]
  _rod(c,foot,Vector3(p.x,p.y-.042,1.572),.032,"J5GalleryFan",CEDAR,6)
 _box(c,Vector3(0,2.479,1.570),Vector3(3.998,.095,.089),"J5GalleryFan",CEDAR)
 for i in range(1,ribs.size()-2):
  var a:=ribs[i]
  var b:=ribs[i+1]
  # Inset fan-shaped glazing leaves a narrow real mullion gap. The capital
  # upper wedges follow the curved roof rather than rectangular overlays.
  var pad:=Vector3(foot.x,foot.y,1.551)
  var l:=Vector3(a.x,a.y-.065,1.551)
  var r:=Vector3(b.x,b.y-.065,1.551)
  var aa:=l.lerp(r,.046)
  var bb:=r.lerp(l,.046)
  var points:=[pad.lerp(aa,.16),pad.lerp(aa,.96),pad.lerp(bb,.96),pad.lerp(bb,.16)]
  var glazing:=SurfaceTool.new()
  glazing.begin(Mesh.PRIMITIVE_TRIANGLES)
  for index in [0,1,2,0,2,3]:
   glazing.set_normal(Vector3.BACK)
   glazing.add_vertex(points[index])
  c.add(glazing.commit(),Transform3D.IDENTITY,"J5FanGlass",GLASS)
 var windows:Array[Vector2]=[Vector2(-1.47,-.62),Vector2(.15,.95),Vector2(1.04,1.68)]
 _rear(c,windows,1.241,2.110,2.486,2)
 _gem(c,Vector3(0,2.630,1.642),.211,"GemBadge",BRASS)

static func mount(parent:Node3D,tier:int)->Node3D:
 var shell:=Node3D.new()
 shell.name="WorkshopTierShell"
 shell.set_meta("workshop_tier",clampi(tier,1,5))
 parent.add_child(shell)
 var c=MeshCraft.new()
 match clampi(tier,1,5):
  1:_tier_i(c)
  2:_tier_ii(c)
  4:_tier_iv(shell,c)
  5:_tier_v(shell,c)
  _:return shell
 var m:=StandardMaterial3D.new()
 m.albedo_color=GLASS
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.roughness=.28
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 var groups:=c.mount(shell,{"J5RearGlass":m,"J5ClerestoryGlass":m,"J5FanGlass":m,"J5VaultGlass":m})
 for mi:MeshInstance3D in groups:
  if mi.material_override==m:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return shell

static func local_aabb(shell:Node3D)->AABB:
 var bounds:=AABB()
 var fresh:=true
 for m:MeshInstance3D in shell.find_children("*","MeshInstance3D",true,false):
  if m.mesh==null:continue
  var a:=(shell.global_transform.affine_inverse()*m.global_transform)*m.get_aabb()
  bounds=a if fresh else bounds.merge(a)
  fresh=false
 return bounds
