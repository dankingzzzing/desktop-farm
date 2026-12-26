extends Node3D
## Six planted beds frame a real through-way and the pond-side apple court. Four posts
## form an open-sided wisteria trellis, not a fake workstation. All scenery
## yields to the owner's own paving, furniture and moved buildings.
const Stamp=preload("res://scripts/j9_asset_copse.gd")
const GardenWind=preload("res://scripts/j20_garden_wind.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const CourtArt=preload("res://scripts/j18_courtyard_art.gd")
const Roads=preload("res://scripts/road_clearance.gd")
const Yard=preload("res://scripts/farm_yard.gd")
const Plan=preload("res://scripts/j19_homestead_plan.gd")
static var BEDS:Array[Rect2]=[Plan.bounds(0),Plan.bounds(1),Plan.bounds(2),Plan.bounds(3),Plan.bounds(4),Plan.bounds(5)]
const TRELLIS_X:=2.80
const TRELLIS_Z:=1.98
const POSTS: Array[Vector2]=[Vector2(1.70,1.43),Vector2(3.90,1.43),Vector2(1.70,2.53),Vector2(3.90,2.53)]
const POST_RADIUS:=.13
var land: Node3D
var farm: Node
var bed_nodes: Array[Node3D]=[]
var trellis: Node3D
var live_rects: Array[Rect2]=[]
var open_posts: Array[Vector2]=[]
var _finger:=""
var _flower_finger:=""
var cultivated:Array[Node3D]=[null,null]
var rim_marks:MeshInstance3D
var _soil_material:StandardMaterial3D
var _rim_material:StandardMaterial3D
func build(world:Node3D)->void:
 land=world;farm=land.get_node("/root/Farm");name="FlowerCourt"
 _soil_material=_vertex_surface(.98,true);_rim_material=_vertex_surface(.93)
 for i in BEDS.size():
  var bed:=Node3D.new();bed.name="FlowerBed_%d"%i;add_child(bed);bed_nodes.append(bed)
  _bed(bed,BEDS[i],i)
 trellis=Node3D.new();trellis.name="OpenFlowerTrellis";add_child(trellis);_trellis()
 rim_marks=preload("res://scripts/j20_garden_setts.gd").new()
 add_child(rim_marks);rim_marks.setup(world)
 farm.changed.connect(refresh)
 refresh()

func _height(p:Vector2)->float:return land.height_at(p.x,p.y)
func _pt(p:Vector2,lift:=0.)->Vector3:return Vector3(p.x,_height(p)+lift,p.y)
func _stone_palette()->Array[Color]:
 return [Color("b4a88e"),Color("c7b79b"),Color("a99c84"),Color("b8ae98"),Color("bdb395")]

func _bed(parent:Node3D,_r:Rect2,index:int)->void:
 # Radial terrain-following strips are real soil; no false rectangular corners.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in Plan.ARC_STEPS:
  var u:=float(i)/Plan.ARC_STEPS;var w:=float(i+1)/Plan.ARC_STEPS
  for j in 4:
   var v:=float(j)*.25;var t:=float(j+1)*.25
   var a:=Plan.petal_point(index,u,v);var b:=Plan.petal_point(index,u,t)
   var c:=Plan.petal_point(index,w,t);var d:=Plan.petal_point(index,w,v)
   for p:Vector2 in [a,b,c,a,c,d]:
    st.set_color(Color("7e6245").lerp(Color("a08058"),.5+.32*sin(p.x*11.+p.y*7.)))
    st.add_vertex(_pt(p,.038))
 st.generate_normals()
 var soil:=MeshInstance3D.new();soil.name="GroundedGardenSoil";soil.mesh=st.commit()
 soil.material_override=_soil_material;parent.add_child(soil)
 if index<2:return
 # Keep every block and its palette, but not five nodes, five materials and
 # five submissions per ornamental bed. One independently hideable surface.
 var edge:=SurfaceTool.new();edge.begin(Mesh.PRIMITIVE_TRIANGLES)
 var palette:=_stone_palette();var rim:=Plan.outline(index)
 for k in rim.size():
  var a:Vector2=rim[k];var b:Vector2=rim[(k+1)%rim.size()]
  var count:=maxi(1,ceili(a.distance_to(b)/.28));var step:=a.distance_to(b)/count
  var dir:=(b-a).normalized()
  for j in count:
   var p:=a.lerp(b,(float(j)+.5)/count)
   _kerbstone(edge,p,dir,maxf(.02,step-.005),palette[posmod(k+j+index,palette.size())])
 var masonry:=MeshInstance3D.new();masonry.name="FittedPetalRim"
 masonry.mesh=edge.commit();masonry.material_override=_rim_material
 parent.add_child(masonry)
 var rng:=RandomNumberGenerator.new();rng.seed=71519+index*431
 var wild:Array[Transform3D]=[];var daisies:Array[Transform3D]=[];var herbs:Array[Transform3D]=[]
 for i in 5:
  for j in 2:
   var p:=Plan.petal_point(index,(i+.5+rng.randf_range(-.16,.16))/5.,(.5+j+rng.randf_range(-.08,.08))*.5)
   # Low leaves beside the walk, a taller drift behind; repeat a pale ribbon
   # of daisies across adjacent pockets instead of mixing species like confetti.
   var height:=rng.randf_range(.36,.45) if j==1 else rng.randf_range(.55,.68)
   var at:=Stamp.at(_pt(p,.034),Vector3.ONE*height,rng.randf()*TAU)
   var band:=i if index in [2,4] else 4-i
   if j==1 and band<3:herbs.append(at)
   elif band>=2 and band<=3:daisies.append(at)
   else:wild.append(at)
 GardenWind.stamp(parent,"woodland_flowers",wild);GardenWind.stamp(parent,"flowers",daisies);GardenWind.stamp(parent,"kitchen_herbs",herbs)

func _vertex_surface(rough:float,two_sided:=false)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true;m.roughness=rough
 if two_sided:m.cull_mode=BaseMaterial3D.CULL_DISABLED
 return m

func _kerbstone(st:SurfaceTool,p:Vector2,d:Vector2,length_:float,color:Color)->void:
 var u:=d*length_*.5;var v:=Vector2(-d.y,d.x)*.0425
 var top:=PackedVector3Array();var low:=PackedVector3Array();var h:=_height(p)
 for offset:Vector2 in [-u-v,u-v,u+v,-u+v]:
  var q:=p+offset;var cap:=p+offset*.92
  low.append(Vector3(q.x,h-.0095,q.y));top.append(Vector3(cap.x,h+.0855,cap.y))
 _face(st,top[0],top[1],top[2],color);_face(st,top[0],top[2],top[3],color)
 for i in 4:
  var j:=(i+1)%4
  _face(st,low[i],low[j],top[j],color);_face(st,low[i],top[j],top[i],color)

func _face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
 var n:=(c-a).cross(b-a).normalized()
 for p:Vector3 in [a,b,c]:
  st.set_normal(n);st.set_color(col);st.add_vertex(p)

func _trellis()->void:
 var c:=Craft.new()
 var timber:=Color("9c7650");var beam:=Color("6f5139");var stone:=Color("b7ab90")
 var top:=-INF
 for p:Vector2 in POSTS:top=maxf(top,_height(p))
 top+=2.22
 for p:Vector2 in POSTS:
  var h:=_height(p)
  c.box(Vector3(p.x,h+.08,p.y),Vector3(.24,.16,.24),"PostStone",stone)
  c.box(Vector3(p.x,(h+.14+top)*.5,p.y),Vector3(.12,top-h-.14,.12),"TrellisPost",timber)
  # Mortise brace points remain high enough for first-person passage.
  var facing:=signf(TRELLIS_X-p.x)
  c.rod(Vector3(p.x,top-.30,p.y),Vector3(p.x+facing*.27,top-.06,p.y),.034,"KneeBrace",beam,.034,6)
  c.box(Vector3(p.x,top-.08,p.y),Vector3(.155,.06,.155),"JoineryPeg",beam)
  # A climbing stem starts at the planting bed and is tied to its column.
  var stems:=[_pt(p+Vector2(-facing*.10,.09))]
  for i in 12:
   var a:=float(i)*1.42+(p.y-TRELLIS_Z)
   var yy:=lerpf(h+.10,top+.07,float(i+1)/12.)
   var next:=Vector3(p.x+sin(a)*.102,yy,p.y+cos(a)*.102)
   c.rod(stems[-1],next,.015,"LivingVine",Color("698151"),.012,6);stems.append(next)
   for j in 2:
    var offset:=Vector3(.082*cos(a+j*PI),.025,.082*sin(a+j*PI))
    c.egg(next+offset,Vector3(.17,.052,.085),"VineLeaf%d"%j,Color("7c995e").lightened(float(j)*.075),Basis(Vector3.UP,-a-j*PI),8)
   if i%3==1:
    c.rod(next,next+Vector3(.03,-.075,.035),.009,"LivingVine",Color("698151"),.006,5)
    for j in 3:c.egg(next+Vector3(.03*cos(j*TAU/3.),-.085-.028*j,.035+sin(j*TAU/3.)*.028),Vector3(.065,.074,.054),"PinkBuds",Color("d6aab8"),Basis.IDENTITY,8)
 for z:float in [TRELLIS_Z-.55,TRELLIS_Z+.55]:
  c.box(Vector3(TRELLIS_X,top+.015,z),Vector3(2.48,.13,.145),"PortalBeam",beam)
 for x:float in [TRELLIS_X-1.10,TRELLIS_X+1.10]:
  c.box(Vector3(x,top+.10,TRELLIS_Z),Vector3(.13,.115,1.48),"SideRail",timber)
 for i in 9:
  var z:=TRELLIS_Z-.76+float(i)*.19
  c.box(Vector3(TRELLIS_X,top+.165,z),Vector3(2.59,.064,.057),"RoofLattice",timber)
 c.mount(trellis)

func _property(area:Rect2)->bool:
 if Roads.intersects(area,.015,true):return false
 if farm.yard.overlaps(area):return false
 for row:Dictionary in farm.progress_data.get("decor",[]):
  var radius:float=farm.journey.DECOR.get(row.get("key",""),{}).get("radius",.4)
  if area.grow(radius+.05).has_point(Vector2(row.x,row.z)):return false
 for id:String in land.buildings.sites:
  if land.buildings.footprint(id).intersects(area.grow(.08)):return false
 return true

# Only the actual piece of soil (plus its edging) conflicts with saved
# furnishings. Radial petals have overlapping AABB corners, not shared soil.
static func petal_touches(index:int,area:Rect2,padding:=.065)->bool:
 var r:=area.grow(padding)
 if not BEDS[index].intersects(r):return false
 var outline:=PackedVector2Array(Plan.outline(index))
 var box:=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
 return not Geometry2D.intersect_polygons(outline,box).is_empty()

func _petal_clear(index:int)->bool:
 for cell:Vector2i in farm.yard.cells:
  var center:=Yard.center(cell)
  if petal_touches(index,Rect2(center-Vector2.ONE*Yard.TILE*.5,Vector2.ONE*Yard.TILE)):return false
 for row:Dictionary in farm.progress_data.get("decor",[]):
  var radius:float=farm.journey.DECOR.get(row.get("key",""),{}).get("radius",.4)
  var center:=Vector2(float(row.x),float(row.z))
  if petal_touches(index,Rect2(center-Vector2.ONE*(radius+.05),Vector2.ONE*(radius+.05)*2.)):return false
 for id:String in land.buildings.sites:
  if petal_touches(index,land.buildings.footprint(id)):return false
 for p:Vector2 in Plan.outline(index):
  if Roads.all_edge(p)<.045:return false
 return true

func refresh()->void:
 _sync_cultivation()
 var key:=str([farm.yard.cells.hash(),farm.progress_data.get("decor",[]).hash(),farm.progress_data.get(land.buildings.SAVE_KEY,{}).hash(),farm.progress_data.get(land.buildings.TURN_KEY,{}).hash()])
 if _finger==key:return
 _finger=key;live_rects.clear();open_posts.clear()
 rim_marks.sync_owner()
 for i in bed_nodes.size():
  # Each flower bed independently yields if a player builds or paves here.
  var free:=_petal_clear(i)
  bed_nodes[i].visible=free
  if free:live_rects.append(BEDS[i])
 var fit:=true
 for p:Vector2 in POSTS:
  fit=fit and _property(Rect2(p-Vector2.ONE*POST_RADIUS,Vector2.ONE*(2.*POST_RADIUS)))
 trellis.visible=fit
 if fit:open_posts.assign(POSTS)
 _sync_grass()

func _sync_grass()->void:
 var boxes:=PackedVector4Array();boxes.resize(6)
 for i in live_rects.size():
  var r:=live_rects[i];var mid:=r.get_center()
  boxes[i]=Vector4(mid.x,mid.y,r.size.x*.5,r.size.y*.5)
 for mat:ShaderMaterial in [land.grass_material,land.forest_grass_material]:
  if not is_instance_valid(mat):continue
  mat.set_shader_parameter("center_garden_grass_rects",boxes)
  mat.set_shader_parameter("center_garden_grass_count",live_rects.size())

func blocks(p:Vector2,previous:Vector2,r:float)->bool:
 if not is_visible_in_tree():return false
 for post:Vector2 in open_posts:
  if post.distance_to(p)<r+POST_RADIUS and post.distance_squared_to(p)<post.distance_squared_to(previous):return true
 return false


# Only enabled, visible sockets are real interaction candidates. Never let
# a scenic bed underneath a private road/piece of furniture be interacted with.
func available(id:int)->bool:
 if id<0 or id>9:return false
 var bed:=id%2
 if not is_instance_valid(bed_nodes[bed]) or not bed_nodes[bed].is_visible_in_tree():return false
 return id>=6 or farm.yard.courtyard.unlocked(id)

func offerings()->Array[Dictionary]:
 var candidates:Array[Dictionary]=[]
 var book:RefCounted=farm.yard.courtyard
 for id in 10:
  if not available(id):continue
  var p:Vector2
  var label:String
  var height:float
  var half:Vector3
  if id<6:
   p=CourtArt.slot_position(id)
   var phase:int=book.phase(id)
   label="播种花苗" if phase==0 else ("剪花或欣赏" if phase==3 else "查看花苗")
   height=.22+.09*int(book.state().level>1)+.08*int(phase>1)
   half=Vector3(.23,.22+.08*int(phase>1),.22)
  elif id<8:
   p=CourtArt.display_position(id-6)
   height=.54+.095*float(int(book.state().level)-1)
   label="布置花瓶";half=Vector3(.24,.27,.21)
  else:
   p=CourtArt.station_position(id-8)
   height=.26 if int(book.state().level)==1 else (.39 if int(book.state().level)==2 else .56)
   label="升级与布置花园";half=Vector3(.18,.17,.16)
  candidates.append({"kind":"court_flower","id":id,"point":_pt(p,height),"label":label,"reach":1.65,"half":half})
 return candidates

func activate(id:int,hud:CanvasLayer)->void:
 if not available(id):return
 var panel:PanelContainer=hud.root.get_node_or_null("CourtyardFlowers")
 if not is_instance_valid(panel):
  panel=preload("res://scripts/j18_courtyard_ui.gd").new()
  panel.name="CourtyardFlowers"
  hud.root.add_child(panel)
 panel.open(self,hud,id)

func _sync_cultivation()->void:
 var book:RefCounted=farm.yard.courtyard
 var state:Dictionary=book.state()
 var visual:Array=[state.level,state.frame,state.displays]
 for i in 6:visual.append([book.species(i),book.phase(i)])
 var key:=str(visual)
 if key==_flower_finger:return
 _flower_finger=key
 for i in 2:
  if is_instance_valid(cultivated[i]):
   bed_nodes[i].remove_child(cultivated[i])
   cultivated[i].queue_free()
  var n:=Node3D.new();n.name="CultivatedFlowerBed"
  bed_nodes[i].add_child(n);cultivated[i]=n
  CourtArt.build(self,n,i,BEDS[i],book)
