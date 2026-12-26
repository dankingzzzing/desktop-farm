extends SceneTree
const J=preload("res://scripts/farm_road_junctions.gd")
const P=preload("res://scripts/farm_road_profile.gd")
const R=preload("res://scripts/road_clearance.gd")
const F=preload("res://scripts/farm_road_field.gd")
const L=preload("res://scripts/ranch_layout.gd")
const Bridge=preload("res://scripts/j10_creek_verge.gd")
const Court=preload("res://scripts/j19_homestead_plan.gd")
var failures:Array[String]=[]
var total:=0
var max_error:=0.
func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
 total+=1
 if not ok:failures.append(msg);push_error(msg)
func sample(field:Dictionary,p:Vector2)->float:
 var img:Image=field.image;var b:Vector4=field.bounds
 var uv:Vector2=(p-Vector2(b.x,b.y))/Vector2(b.z,b.w)*Vector2(img.get_size())-Vector2.ONE*.5
 if uv.x<0 or uv.y<0 or uv.x>=img.get_width()-1 or uv.y>=img.get_height()-1:return .5
 var x:=floori(uv.x);var y:=floori(uv.y)
 return lerpf(lerpf(img.get_pixel(x,y).r,img.get_pixel(x+1,y).r,uv.x-x),lerpf(img.get_pixel(x,y+1).r,img.get_pixel(x+1,y+1).r,uv.x-x),uv.y-y)-.5
func run()->void:
 var arm:=[[Vector2(-4,0),Vector2(4,0)],1.5];var stem:=[[Vector2(0,0),Vector2(0,4)],1.0]
 var full:=[[Vector2(0,-4),Vector2(0,4)],1.0];var tee:=[arm,stem];var cross:=[arm,full]
 check(J.compile(tee).size()==2 and J.compile(cross).size()==4,"T two inside banks; X four")
 check(J.compile([arm],[full]).size()==4 and J.compile([],cross).is_empty(),"field raster shares public junctions without drawing public-only roads twice")
 check(J.compile([arm,[[Vector2(-3,2),Vector2(3,2)],1.]]).is_empty(),"separate parallel lanes have no infill")
 check(J.compile([arm,[[Vector2(4.2,0),Vector2(4.2,4)],1.]]).is_empty(),"near but unconnected ends stay disconnected")
 check(J.compile([arm,[[Vector2(-2,-2),Vector2(2,2)],1.]]).is_empty(),"unrelated diagonal/curved route not squarified")
 check(J.compile([arm,[[Vector2(0,-4),Vector2(0,4)],3.2]]).is_empty(),"truck swept path is owned by the vehicle, not cosmetically rewritten")
 var js:=J.compile(tee);var idx:=R.prepared_junctions(tee)
 var tex:=F.raster(tee)
 for x in range(-20,21):
  for y in range(-20,21):
   var v:=Vector2(x,y)*.074
   var d:=R.edge_for(v,tee,idx);var pix:=sample(tex,v)
   var err:=absf(clampf(d,-.5,.5)-pix);max_error=maxf(max_error,err)
   check(err<.079,"CPU/terrain contour disagree "+str([v,d,pix]))
 for j:Vector4 in js:
  var r:=absf(j.z);var signs:=Vector2(signf(j.z),signf(j.w));var corner:=Vector2(j.x,j.y)
  var p:=corner+signs*r*.22
  check(J.edge(p,j)<-.01 and R.edge_for(p,tee,idx)<0.,"inside shoulder now lies on continuous route")
  check(J.intersects(Rect2(p-Vector2.ONE*.003,Vector2.ONE*.006),j),"placement sees added shoulder")
  p=corner+signs*r*.56
  check(J.edge(p,j)>.02 and not J.intersects(Rect2(p-Vector2.ONE*.003,Vector2.ONE*.006),j),"outer meadow is not consumed by the patch's bounding square")
  for t:float in [1.,1.3,1.5,2.]:
   var outer:=corner+signs*r*t
   check(absf(R.edge_for(outer,tee,idx)-r*t)<.00002,"outside tangent, independent distance rises monotonically as nearest straight bank")
   var side:=corner+signs*Vector2(r*t,.22)
   check(absf(R.edge_for(side,tee,idx)-.22)<.00002,"no shoulder halo beside a tangent beyond the corner")
  check(absf(J.edge(corner+Vector2(signs.x*r,0.),j))<.00001,"tangent contact with original straight bank")
 for p:Vector2 in [Vector2(2.88,.75),Vector2(-3.4,-.75),Vector2(.5,2.8)]:
  check(absf(R.edge_for(p,tee,idx))<.00001,"away from node original width remains exact")
 for mode in [0,1]:
  var o:Dictionary={}
  for id in ["farm","field_link","field_extension","field_breeding","field_dew","field_sun"]:o[id]=Vector2(.5*mode,0.)
  var roads:=R.field_sections(o,[0,1,2,3,4,5]);var pub:=L.road_sections(true,true)
  var f:=F.raster(roads,[],pub);var g:=F.raster(pub,L.road_rectangles(true));var n:=0
  R.configure(o,[0,1,2,3,4,5],true)
  for row in roads:
   if row.size()<4 or row[3]!="field_gate":continue
   var a:Vector2=row[0][0];var b:Vector2=row[0][1];var side:=Vector2(0,1);var direction:=a.direction_to(b)
   n+=1
   check(absf(P.gate_edge(b+side*.4,a,b,.5,.4))<.00001 and P.gate_edge(b+direction*.03,a,b,.5,.4)>.029,"gate shoulder tapers to .80 m without cap overrun")
   for t:float in [-.36,-.12,.0,.08,.26]:
    var point:=b+direction*t
    check(R.all_edge(point)<-.37 and minf(sample(f,point),sample(g,point))<-.34,"real gate centre must be soil, never a grass seam at flat caps")
   var free:=b+direction*.32+side*.455
   check(R.all_edge(free)>.025 and not R.intersects(Rect2(free-Vector2.ONE*.003,Vector2.ONE*.006),0.,true),"no false cap reservation through outside gate shoulder")
  var locked:=R.field_sections(o,[])
  for gate_row in locked:
   if gate_row.size()>3:check(is_zero_approx(gate_row[4]),"no locked gate paints past its own boundary")
  check(n>=5,"all eligible east and west connections derive from actual saved field positions: "+str(n))
 Bridge._axes()
 var links:=[L.HOME_PASTURE_LINK,L.PASTURE_SPINE]
 var axes:=[(L.HOME_PASTURE_LINK[-1]-L.HOME_PASTURE_LINK[-2]).normalized(),(L.PASTURE_SPINE[1]-L.PASTURE_SPINE[0]).normalized()]
 for i in 2:
  var bank:Vector2=links[i][-1] if i==0 else links[i][0]
  check(absf(absf((bank-Bridge.centre).dot(Bridge.axis))-Bridge.REACH)<.045,"landing reaches the actual physical bridge deck")
  check(absf(axes[i].dot(Bridge.axis))>.995,"final approach runs with the bridge, not across it")
 for p:Vector2 in [Vector2(-22,-4.9),Vector2(7.875,1.7),Vector2(-25,-12),Vector2(-.75,2.3),L.PICKUP]:check(not Court.STONE_COURT.has_point(p),"rural routes remain earth")
 print("J22 JUNCTION RESULT ",total-failures.size(),"/",total," ; max L8 residual ",max_error," m ; public actual fillets ", J.compile(L.road_sections(true,true)).size())
 quit(int(not failures.is_empty()))
