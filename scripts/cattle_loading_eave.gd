extends RefCounted
## Static cattle hay-loading hood. The eave is above the old six sleeping
## spaces and attached only at the existing side frames, never at a new post.
const Craft:=preload("res://scripts/mesh_craft.gd")
const Trim:=preload("res://scripts/homestead_trim.gd")
const OAK:=Color("825235")
const SAWN:=Color("bd8958")
const SOFFIT:=Color("684936")
const LIME:=Color("dfbe91")
const TILE:=Color("ad654d")
const EDGE:=Color("ce8669")
const IRON:=Color("4c5551")
const DOWEL:=Color("b38c4c")
const FRONT:=4.733
const REAR:=3.59

# Both roof slopes change pitch: broad, nearly flat wings meet a taller,
# deep central gable. Every face is part of a single cached material batch.
static func fit(c:Craft)->void:
 var shoulder:=PackedFloat32Array([0.0,.40,1.26,2.55])
 var heights:=PackedFloat32Array([3.39,3.20,2.70,2.21])
 var rear_heights:=PackedFloat32Array([3.13,3.01,2.64,2.19])
 var drop:=Vector3.DOWN*.079
 for side:float in [-1.,1.]:
  for i in range(shoulder.size()-1):
   var a:=Vector3(side*shoulder[i],heights[i],FRONT)
   var b:=Vector3(side*shoulder[i+1],heights[i+1],FRONT)
   var d:=Vector3(b.x,rear_heights[i+1],REAR)
   var e:=Vector3(a.x,rear_heights[i],REAR)
   # Measured old gable disappears underneath as the cap recedes.
   Trim._quad(c,a,b,d,e,TILE.lightened(.028*i))
   Trim._quad(c,a+drop,e+drop,d+drop,b+drop,SOFFIT)
   Trim._quad(c,a+drop,b+drop,b,a,EDGE)
   if i==shoulder.size()-2:Trim._quad(c,b,d,d+drop,b+drop,SAWN)
   Trim._quad(c,d,e,e+drop,d+drop,TILE.darkened(.17))
   _beam(c,a+Vector3(0,-.059,-.023),b+Vector3(0,-.059,-.023),.059,.105,SAWN)
   for k in [0.31,0.69]:
    var aa:=a.lerp(b,k)+Vector3(0,.007,-.012)
    var bb:=e.lerp(d,k)+Vector3(0,.007,.012)
    _rod(c,aa,bb,.023,"StandingTile",EDGE,.020,6)
  # A girder, jamb saddle and two knee braces carry the canopy at its sides.
  # The lower shoes abut the old cattle post; the wide lift frontage stays open.
  c.box(Vector3(side*2.46,1.976,4.42),Vector3(.152,.28,.31),"Oak",OAK)
  _beam(c,Vector3(side*2.47,1.825,4.44),Vector3(side*2.00,2.21,4.63),.132,.136,SAWN)
  _beam(c,Vector3(side*2.47,1.86,3.68),Vector3(side*2.46,2.15,4.52),.113,.121,OAK)
  _rod(c,Vector3(side*2.44,1.937,4.567),Vector3(side*2.44,1.937,4.595),.036,"Pinned",DOWEL,.036,8)
  # Framed central opening; the old loft shutters stay visible below it.
  _beam(c,Vector3(side*1.19,2.63,4.652),Vector3(side*.46,3.08,4.652),.111,.127,SAWN)
  c.box(Vector3(side*1.18,2.53,4.609),Vector3(.106,.25,.133),"Oak",OAK)
  for j in 4:
   var x:=.19+j*.228
   var roof_y:=3.39-x*.535
   var bottom:=2.684
   c.box(Vector3(side*x,(roof_y+bottom)*.5-.052,4.593),Vector3(.087,roof_y-bottom-.102,.068),"GableSlats",LIME)
  _beam(c,Vector3(side*.40,3.14,REAR+.09),Vector3(side*.40,3.19,FRONT-.07),.078,.070,OAK)
 c.box(Vector3(0,2.15,4.63),Vector3(4.97,.165,.177),"Crowntie",OAK)
 c.box(Vector3(0,2.207,4.703),Vector3(4.96,.048,.036),"GirderLip",SAWN)
 c.box(Vector3(0,2.633,4.64),Vector3(2.53,.117,.141),"CrossRail",SAWN)
 c.box(Vector3(0,2.925,4.618),Vector3(.134,.53,.125),"KingPost",SAWN)
 _rod(c,Vector3(0,3.133,REAR+.017),Vector3(0,3.389,FRONT-.003),.054,"RidgeRoll",EDGE,.055,8)
 # A fixed iron ring on the king post identifies a working hayloft, not a
 # usable hoist: no animated load, rope through the passage or action hint.
 var ring:=TorusMesh.new()
 ring.inner_radius=.058;ring.outer_radius=.091;ring.rings=12;ring.ring_segments=5
 c.add(ring,Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0,2.635,4.684)),"Iron",IRON)

static func _beam(c:Craft,a:Vector3,b:Vector3,width:float,depth:float,tint:Color)->void:
 var mesh:=BoxMesh.new()
 mesh.size=Vector3(width,b.distance_to(a),depth)
 var along:=(b-a).normalized()
 var front:=Vector3.BACK if absf(along.dot(Vector3.BACK))<.96 else Vector3.UP
 var right:=along.cross(front).normalized()
 var basis:=Basis(right,along,right.cross(along).normalized())
 c.add(mesh,Transform3D(basis,(a+b)*.5),tint.to_html(false),tint)

static func _rod(c:Craft,a:Vector3,b:Vector3,r:float,label:String,tint:Color,top:float,n:int)->void:
 # Straight lengths do not need the stock cylinder's intermediate axial rings.
 var m:=CylinderMesh.new()
 m.bottom_radius=r;m.top_radius=top;m.height=b.distance_to(a);m.radial_segments=n;m.rings=0
 c.add(m,Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),(a+b)*.5),label,tint)
