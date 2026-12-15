extends RefCounted

static func pumpkin(c,detailed: bool,giant: bool=false,moon: bool=false) -> void:
 var vine=Color("5c7e45");var leaf=Color("648c4c")
 for arm in 4:
  var a=Vector3.ZERO;var angle=arm*2.399
  for j in 7:
   var t=(j+1)/7.;var b=Vector3(cos(angle)*t*.38,.035+sin(t*PI)*.025,sin(angle)*t*.38)
   c.rod(a,b,.009,"MAT_Pumpkin_vine",vine,.006);a=b
   if j in [2,5]:
    var out=Vector3(cos(angle+.8),.1,sin(angle+.8))
    c.leaf(b,b+out*.10+Vector3.UP*.12,b+out*.24,.12,"MAT_Pumpkin_heart_leaf",leaf)
 var centre=Vector3(.04,.22 if not giant else .35,.02);var radius=.25*(1.78 if giant else 1.)
 if moon:
  # Curved fruit with a broad belly and tapered tips; unmistakably a crescent.
  for i in 16:
   var t=i/15.;var angle=lerpf(-1.22,1.22,t);var r=radius*(.17+.55*sin(t*PI))
   var p=centre+Vector3(sin(angle)*radius*.9,cos(angle)*radius*.55,0)
   c.egg(p,Vector3(r*1.4,r*1.55,r*1.3),"MAT_Produce_MoonPumpkin",Color("d1b8dc"),Basis(Vector3.FORWARD,-angle),12 if detailed else 8)
 else:
  var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var sides=48 if detailed else 24;var bands=16 if detailed else 8
  for y in bands:
   for x in sides:
    for idx in [Vector2i(x,y),Vector2i(x+1,y+1),Vector2i(x+1,y),Vector2i(x,y),Vector2i(x,y+1),Vector2i(x+1,y+1)]:
     var phi=PI*(.008+.984*idx.y/float(bands));var angle=TAU*idx.x/sides
     var rib=1.+.065*cos(angle*10.);var v=Vector3(sin(phi)*cos(angle)*rib,cos(phi)*.74,sin(phi)*sin(angle)*rib)*radius
     v.y-=radius*.035*pow(absf(cos(phi)),8.)
     var rib_derivative=-.65*sin(angle*10.)
     var along=Vector3(sin(phi)*(rib_derivative*cos(angle)-rib*sin(angle)),0,sin(phi)*(rib_derivative*sin(angle)+rib*cos(angle)))
     var down=Vector3(cos(phi)*cos(angle)*rib,-sin(phi)*.74,cos(phi)*sin(angle)*rib)
     st.set_normal(along.cross(down).normalized());st.set_uv(Vector2(idx.x/float(sides),idx.y/float(bands)));st.add_vertex(centre+v)
  c.add(st.commit(),Transform3D.IDENTITY,"MAT_Produce_Pumpkin_ribs",Color("dd8b38"))
 var top=centre+Vector3.UP*radius*.74
 c.rod(top,top+Vector3(.025,.085,0),.026,"MAT_Pumpkin_cork",Color("8c8150"),.019,10)
 c.rod(top+Vector3(.025,.085,0),top+Vector3(.07,.12,.015),.018,"MAT_Pumpkin_cork",Color("8c8150"),.010,10)
 if detailed:
  var last=top+Vector3(.015,.04,0)
  for i in 18:
   var t=i/17.;var at=top+Vector3(.11+t*.025,.065+sin(t*TAU*1.5)*.025,cos(t*TAU*1.5)*.025)
   c.rod(last,at,.002,"MAT_Pumpkin_tendril",vine,.0018,5);last=at

static func strawberry(c,detailed: bool,giant: bool=false) -> void:
 for j in 4:
  var angle=j*2.399;var direction=Vector3(cos(angle),0,sin(angle));var leaf_at=direction*.11+Vector3.UP*(.13+.025*sin(j))
  c.rod(Vector3(0,.025,0),leaf_at,.004,"MAT_Strawberry_petiole",Color("728c4b"),.003,6)
  for k in [-1,0,1]:
   var d=direction.rotated(Vector3.UP,k*.78)
   c.leaf(leaf_at,leaf_at+d*.065+Vector3.UP*.035,leaf_at+d*.135,.046,"MAT_Strawberry_trifoliate",Color("548346"))
   if detailed:c.rod(leaf_at,leaf_at+d*.12,.0009,"MAT_Strawberry_leaf_veins",Color("84a55e"),.0005,5)
 for j in 3:
  var angle=j*2.399+1.;var at=Vector3(cos(angle)*.12,.09,sin(angle)*.12)
  c.rod(Vector3(0,.04,0),at+Vector3.UP*.055,.003,"MAT_Strawberry_petiole",Color("728c4b"),.002,6)
  var size=.074*(1.9 if giant else 1.);var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var sides=20 if detailed else 10;var bands=12 if detailed else 6
  for y in bands:
   for x in sides:
    for uv in [Vector2(x,y),Vector2(x+1,y),Vector2(x+1,y+1),Vector2(x,y),Vector2(x+1,y+1),Vector2(x,y+1)]:
     var t=uv.y/bands;var a=TAU*uv.x/sides;var r=pow(sin(t*PI),.65)*(.56+.44*t)*size
     st.set_uv(Vector2(uv.x/sides,t));st.add_vertex(at+Vector3(cos(a)*r,(t-.45)*size*1.6,sin(a)*r))
  st.generate_normals();c.add(st.commit(),Transform3D.IDENTITY,"MAT_Produce_Strawberry_flesh",Color("d85864"))
  var top=at+Vector3.UP*size*.78
  for k in 5:
   var d=Vector3(cos(k*TAU/5.),-.1,sin(k*TAU/5.))*.05
   c.leaf(top,top+d*.6+Vector3.UP*.009,top+d,.010,"MAT_Strawberry_calyx",Color("638a42"))
  if detailed:
   for row in 5:
    var t=.20+row*.13;var r=pow(sin(t*PI),.65)*(.56+.44*t)*size
    for n in 8:
     var a=(n+row*.5)*TAU/8.;var seed_point=at+Vector3(cos(a)*(r+.0015),(t-.45)*size*1.6,sin(a)*(r+.0015))
     c.egg(seed_point,Vector3(.004,.008,.004)*(1.35 if giant else 1.),"MAT_Strawberry_achenes",Color("efd49d"),Basis.IDENTITY,6)
 # Flower separates crop morphology from a generic red fruit shrub.
 var blossom=Vector3(.02,.22,-.10);c.rod(Vector3.ZERO,blossom,.003,"MAT_Strawberry_petiole",Color("728c4b"),.002)
 for j in 5:c.egg(blossom+Vector3(cos(j*TAU/5.)*.018,0,sin(j*TAU/5.)*.018),Vector3(.03,.008,.026),"MAT_Strawberry_flower",Color("fff4d9"),Basis.IDENTITY,8)
 c.egg(blossom+Vector3.UP*.007,Vector3(.018,.012,.018),"MAT_Strawberry_flower_centre",Color("e4bd58"),Basis.IDENTITY,8)

static func fantasy(c,key: String,detailed: bool) -> void:
 var height=1.05 if key!="starberry" else .54
 c.rod(Vector3.ZERO,Vector3(0,height,0),.045,"MAT_Fantasy_"+key+"_trunk",Color("9b8256"),.016,10)
 for arm in 5:
  var direction=Vector3(cos(arm*2.399),0,sin(arm*2.399));var a=Vector3(0,height*(.46+arm*.075),0);var b=a+direction*.30+Vector3.UP*.14
  c.rod(a,b,.017,"MAT_Fantasy_"+key+"_trunk",Color("9b8256"),.008)
  for side in [-1.,1.]:
   var d=direction.rotated(Vector3.UP,side*.7);c.leaf(b-direction*.05,b+d*.12+Vector3.UP*.05,b+d*.24,.09,"MAT_Fantasy_"+key+"_leaf",Color("739b66") if key!="starberry" else Color("7a8f9c"))
  for leaf_index in 3:
   var d=direction.rotated(Vector3.UP,(leaf_index-1)*.95);var leaf_start=b-direction*.025+Vector3.UP*(leaf_index*.022)
   c.leaf(leaf_start,leaf_start+d*.11+Vector3.UP*.07,leaf_start+d*.24-Vector3.UP*.012,.075,"MAT_Fantasy_"+key+"_leaf",Color("739b66") if key!="starberry" else Color("7a8f9c"))
  var fruit=b-Vector3.UP*.16
  c.rod(b,fruit+Vector3.UP*.08,.003,"MAT_Fantasy_"+key+"_trunk",Color("9b8256"),.002)
  if key=="milk_tea_tree":
   c.rod(fruit-Vector3.UP*.06,fruit+Vector3.UP*.06,.052,"MAT_Produce_MilkTea_cup",Color("bd9367"),.062,12)
   c.rod(fruit+Vector3.UP*.06,fruit+Vector3.UP*.072,.066,"MAT_MilkTea_leaf_lid",Color("718b55"),.062,12)
   c.rod(fruit+Vector3(.012,.07,0),fruit+Vector3(.025,.14,0),.006,"MAT_MilkTea_straw",Color("eee0b8"),.006)
   if detailed:
    for pearl in 6:
     var angle=pearl*TAU/6.;c.egg(fruit+Vector3(cos(angle)*.049,-.042,sin(angle)*.049),Vector3.ONE*.017,"MAT_MilkTea_pearls",Color("645445"),Basis.IDENTITY,8)
  elif key=="bread_tree":
   c.egg(fruit,Vector3(.18,.13,.13),"MAT_Produce_Bread_roll",Color("d7a15d"),Basis(Vector3.UP,arm),16 if detailed else 8)
   if detailed:
    for cut in [-1,0,1]:c.rod(fruit+Vector3(cut*.038,.060,-.022),fruit+Vector3(cut*.038+.012,.061,.025),.004,"MAT_Produce_Bread_scores",Color("f0d295"),.004,6)
  else:
   for k in 5:
    var d=Vector3(cos(k*TAU/5.),sin(k*TAU/5.),0)*.055
    c.egg(fruit+d*.55,Vector3(.07,.08,.065),"MAT_Produce_StarBerry",Color("7584c8"),Basis(Vector3.FORWARD,k*TAU/5.),10)
   c.egg(fruit+Vector3(0,0,.038),Vector3.ONE*.020,"MAT_Produce_StarBerry_seed",Color("efdca5"),Basis.IDENTITY,8)
