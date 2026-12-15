extends RefCounted

# A fixed support and a removable load share one draw each. Only the load
# empties while the matching source cools down; neither is inventory art.
const Craft := preload("res://scripts/mesh_craft.gd")
const Trim := preload("res://scripts/homestead_trim.gd")
const OAK := Color("925438")
const CUT := Color("f6c177")
const PIN := Color("314c4e")
const BAND := Color("59847c")
const CORD := Color("ebbe7a")
const BARK := [Color("925232"),Color("683e31"),Color("b46939")]
const SHALE := [Color("728492"),Color("9ba6a4"),Color("b0a490"),Color("607788")]

static func build(anchor: Node3D,wood: bool,yard: bool) -> Node3D:
 var base:=Craft.new()
 var loadout:=Craft.new()
 if yard:
  _skids(base,wood)
 else:
  # The two remote sources are still part of the landscape, not cloned racks.
  _slab(base,Vector3(0,-.09,0),Vector3(.76,.135,.59),.11,7,Color("867f62"))
  for i in 3:
   var v:=Vector3(.26+i*.033,.017,-.15)
   base.leaf(v,v+Vector3(.01,.21,.01),v+Vector3(.076,.125+i*.05,(i-1)*.14),.049,"Fern",Color("778442"))
 if wood:_timber(base,loadout,yard)
 else:_quarry(base,loadout,yard)
 Trim._mount(anchor,base,"TimberCradle" if wood else "SlateBed")
 var stock:=Node3D.new()
 stock.name="GatherableLoad"
 anchor.add_child(stock)
 Trim._mount(stock,loadout,"EndGrain" if wood else "SplitShale")
 return stock

static func _skids(c: Craft,wood: bool) -> void:
 for x in [-.305,.305]:
  c.box(Vector3(x,-.010,0),Vector3(.105,.182,.654),"Sleepers",OAK.darkened(.27))
 for i in 5:
  var p:=Vector3(0,.099,(i-2)*.13)
  c.box(p,Vector3(.832,.05,.12),"Pine%d"%(i%2),OAK.lightened(.11 if i%2 else .26))
  if i not in [0,4]:continue
  for x in [-.305,.305]:
   var pin:=p+Vector3(x,.023,0)
   c.rod(pin,pin+Vector3.UP*.007,.013,"Pin",PIN,-1.,6)
 for side in [-1.,1.]:
  if wood:
   for z in [-.211,.211]:
    var foot:=Vector3(side*.373,.114,z)
    c.box(foot+Vector3.UP*.134,Vector3(.063,.29,.07),"Oak",OAK)
    c.box(foot+Vector3.UP*.243,Vector3(.078,.058,.084),"Band",BAND)
    for y in [.051,.071]:
     c.box(foot+Vector3.UP*y,Vector3(.077,.017,.082),"Lashing",CORD)
  else:
   # Low cheek boards leave the cleavage faces visible on the yard side.
   c.box(Vector3(side*.384,.203,0),Vector3(.054,.173,.573),"Oak",OAK)
   for z in [-.20,.20]:
    c.box(Vector3(side*.385,.162,z),Vector3(.078,.246,.053),"Band",BAND)
    var pin:=Vector3(side*.42,.224,z)
    c.rod(pin,pin+Vector3.RIGHT*side*.012,.014,"Pin",PIN,-1.,6)

static func _timber(base: Craft,c: Craft,yard: bool) -> void:
 # Logs nest in the hollows of the preceding course. Slightly stagger the
 # cuts, not the centre of balance, so none of the upper rounds floats.
 var count:=4 if yard else 3
 var r:=.085 if yard else .093
 var floor_y:=.124 if yard else .038
 for row in 3:
  for column in count-row:
   var i:=row*count+column
   var p:=Vector3((2*column+row-count+1)*r,floor_y+r*(1.+row*1.71),0)
   var a:=p+Vector3(0,0,-.304+sin(2.47*i)*.03)
   var b:=p+Vector3(0,0,.295+cos(1.96*i)*.037)
   var radius:=r*(1.014+.018*sin(i*1.83))
   c.rod(a,b,radius,"Bark%d"%(i%3),BARK[i%3],radius*.98,10)
   for side in [-1.,1.]:
    var end: Vector3=a if side<0 else b
    var out: Vector3=Vector3.BACK*side
    var heart:=end+Vector3(sin(i),cos(i),0)*.008
    _grain(c,end+out*.002,r*.81,side,CUT)
    _grain(c,heart+out*.004,r*(.48+.052*cos(i)),side,Color("b96c37"))
    _grain(c,heart+out*.006,r*(.33+.055*sin(i*1.4)),side,Color("f1b364"))
    if i%3!=1:
     var crack:=Vector3.UP.rotated(out,i*2.38+.54)*r
     c.rod(end+out*.007+crack*.86,end+out*.008+crack*.36,.005,"Furrow",BARK[1],.001,4)
   if row==2 or column==0 or column==count-row-1:
    var seam:=p+Vector3.UP.rotated(Vector3.BACK,.63 if column==0 else -.63)*(radius*.97)
    c.rod(seam+Vector3.FORWARD*.19,seam+Vector3.BACK*.12,.009,"Furrow",BARK[1],.003,5)
 # A few curls remain when the last load has gone.
 for i in 5:
  var chip:=Vector3(.20-.09*i,floor_y+.004,.233+.041*sin(i*2.6))
  base.rod(chip,chip+Vector3(.048,.005,.036*cos(5.*i)),.013,"Cut",CUT,.003,4)

# Flat end grain only needs a single fan, not a stack of capped cylinders.
static func _grain(c: Craft,center: Vector3,radius: float,side: float,tint: Color) -> void:
 var fan:=SurfaceTool.new()
 fan.begin(Mesh.PRIMITIVE_TRIANGLES)
 fan.set_normal(Vector3.BACK*side)
 for i in 10:
  fan.add_vertex(center)
  for j in [i,i+1]:
   fan.add_vertex(center+Vector3.RIGHT.rotated(Vector3.BACK,-side*TAU*j/10.)*radius)
 c.add(fan.commit(),Transform3D.IDENTITY,"Grain"+tint.to_html(),tint)

static func _quarry(base: Craft,c: Craft,yard: bool) -> void:
 var y:=.124 if yard else .036
 # Broken courses bridge the lower joints; the slate is flat on top and
 # narrows at each shoulder, rather than growing like a pile of spheres.
 var lower:=Vector3(0,y,0)
 for i in 4:
  var p:=lower+Vector3(.169 if i%2 else -.169,0,.143 if i>=2 else -.143)
  _slab(c,p,Vector3(.339,.169,.29),.13*sin(i*4.),i,SHALE[i])
 for i in 2:
  var p:=lower+Vector3(.025,.168,.12 if i==0 else -.115)
  _slab(c,p,Vector3(.581,.16,.251),.064 if i==0 else -.057,5+i,SHALE[3-i])
 var crown:=lower+Vector3(-.065,.326,.029)
 _slab(c,crown,Vector3(.39,.124,.31),-.24,9,SHALE[1])
 _slab(c,lower+Vector3(.206,.326,-.04),Vector3(.135,.073,.186),.17,8,SHALE[0])
 for i in 4:
  _slab(base,lower+Vector3((i-2)*.115,0,-.29+.012*sin(i)),Vector3(.064,.024,.04),i*.37,i,SHALE[i])

# Three irregular octagons give each piece a chipped top and planar sides.
static func _slab(c: Craft,foot: Vector3,size: Vector3,yaw: float,seed_index: int,tint: Color) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var b:=Basis(Vector3.UP,yaw).scaled_local(size)
 var ring: Array[Vector3]=[]
 for i in 8:
  var notch:=.27+.105*sin(i*4.91+seed_index*3.17)
  var p:=Vector3(.5,0,notch if i%2 else -notch).rotated(Vector3.UP,-PI*.5*floorf(i*.5))
  ring.append(p)
 for i in 8:
  var j:=(i+1)%8
  var a:=foot+b*ring[i]
  var d:=foot+b*ring[j]
  var h:=foot+b*(ring[i]+Vector3.UP*(.73+.14*sin(i*3.+seed_index)))
  var k:=foot+b*(ring[j]+Vector3.UP*(.73+.14*sin(j*3.+seed_index)))
  var u:=foot+b*(ring[i]*.78+Vector3.UP)
  var v:=foot+b*(ring[j]*.78+Vector3.UP)
  for triangle in [[foot,d,a],[a,d,h],[h,d,k],[h,k,u],[u,k,v],[foot+Vector3.UP*size.y,u,v]]:
   var normal: Vector3=(triangle[2]-triangle[0]).cross(triangle[1]-triangle[0]).normalized()
   st.set_normal(normal)
   for vertex in triangle:st.add_vertex(vertex)
 c.add(st.commit(),Transform3D.IDENTITY,"Strata"+tint.to_html(),tint)
