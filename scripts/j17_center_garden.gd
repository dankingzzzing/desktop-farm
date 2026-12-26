extends Node3D
## Six planted beds frame a real through-way and the pond-side apple court. Four posts
## form an open-sided wisteria trellis, not a fake workstation. All scenery
## yields to the owner's own paving, furniture and moved buildings.
const Stamp=preload("res://scripts/j9_asset_copse.gd")
const Craft=preload("res://scripts/mesh_craft.gd")
const CourtArt=preload("res://scripts/j18_courtyard_art.gd")
const Roads=preload("res://scripts/road_clearance.gd")
const BEDS: Array[Rect2]=[
 Rect2(1.61,2.38,1.53,1.94),Rect2(5.10,2.38,1.50,1.94),
 Rect2(1.85,6.48,2.15,.90),Rect2(4.51,6.48,2.10,.90),
 Rect2(-7.85,2.08,3.08,.65),Rect2(-7.80,6.80,1.57,1.21)]
const TRELLIS_X:=4.12
const TRELLIS_Z:=3.35
const POSTS: Array[Vector2]=[Vector2(3.03,2.80),Vector2(5.21,2.80),Vector2(3.03,3.90),Vector2(5.21,3.90)]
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
func build(world:Node3D)->void:
 land=world;farm=land.get_node("/root/Farm");name="FlowerCourt"
 for i in BEDS.size():
  var bed:=Node3D.new();bed.name="FlowerBed_%d"%i;add_child(bed);bed_nodes.append(bed)
  _bed(bed,BEDS[i],i)
 trellis=Node3D.new();trellis.name="OpenFlowerTrellis";add_child(trellis);_trellis()
 farm.changed.connect(refresh)
 refresh()

func _height(p:Vector2)->float:return land.height_at(p.x,p.y)
func _pt(p:Vector2,lift:=0.)->Vector3:return Vector3(p.x,_height(p)+lift,p.y)
func _stone_palette()->Array[Color]:
 return [Color("b4a88e"),Color("c7b79b"),Color("a99c84"),Color("b8ae98"),Color("bdb395")]

func _bed(parent:Node3D,r:Rect2,index:int)->void:
 # Real soil surface, sampled to match the lawn instead of a flat board
 # that floats on its corners. Small masonry borders remain stepable.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var nx:=ceili(r.size.x/.22);var nz:=ceili(r.size.y/.22)
 for iz in nz:
  for ix in nx:
   var a:=r.position+r.size*Vector2(float(ix)/nx,float(iz)/nz)
   var b:=r.position+r.size*Vector2(float(ix+1)/nx,float(iz)/nz)
   var c:=r.position+r.size*Vector2(float(ix+1)/nx,float(iz+1)/nz)
   var d:=r.position+r.size*Vector2(float(ix)/nx,float(iz+1)/nz)
   for p:Vector2 in [a,b,c,a,c,d]:
    st.set_color(Color("866944").lerp(Color("a18057"),.5+.35*sin(p.x*11.+p.y*7.)))
    st.add_vertex(_pt(p,.034))
 st.generate_normals()
 var soil:=MeshInstance3D.new();soil.name="GroundedGardenSoil";soil.mesh=st.commit()
 var earth:=StandardMaterial3D.new();earth.vertex_color_use_as_albedo=true;earth.vertex_color_is_srgb=true;earth.roughness=.98;earth.cull_mode=BaseMaterial3D.CULL_DISABLED
 soil.material_override=earth;parent.add_child(soil)
 # East beds provide true player soil, not prefab flowers.
 if index<2:return
 var c:=Craft.new();var palette:=_stone_palette()
 var q:=r.grow(-.065)
 var rim:=[q.position,Vector2(q.end.x,q.position.y),q.end,Vector2(q.position.x,q.end.y)]
 for side in 4:
  var start:Vector2=rim[side];var stop:Vector2=rim[(side+1)%4]
  var length:=start.distance_to(stop);var count:=maxi(2,ceili(length/.28));var step:=length/float(count)
  var axis:=(stop-start).normalized();var angle:=atan2(-axis.y,axis.x)
  for j in count:
   var p:=start.lerp(stop,(float(j)+.5)/count)
   var m:=BoxMesh.new();m.size=Vector3(step-.012,.114,.13)
   var at:=_pt(p,.033)
   # Width and height stay below the real step-height; no collision boxes
   # over the public passage. Grounded base extends 2.4 cm into turf.
   c.add(m,Transform3D(Basis(Vector3.UP,angle),at),"BedStone_%d"%posmod(j+side+index,palette.size()),palette[posmod(j+side+index,palette.size())])
 c.mount(parent)
 var rng:=RandomNumberGenerator.new();rng.seed=71519+index*431
 var wild:Array[Transform3D]=[];var daisy:Array[Transform3D]=[];var herbs:Array[Transform3D]=[];var fern:Array[Transform3D]=[]
 var cols:=3 if index<2 or index==5 else (7 if index==4 else 5)
 var rows:=4 if index<2 else (1 if index==4 else (3 if index==5 else 2))
 for iz in rows:
  for ix in cols:
   var p:=r.position+Vector2((ix+.5)*r.size.x/cols,(iz+.5)*r.size.y/rows)
   p+=Vector2(rng.randf_range(-.06,.06),rng.randf_range(-.055,.055))
   var s:=rng.randf_range(.57,.78)
   var k:=posmod(ix*2+iz+index,5)
   var at:=Stamp.at(_pt(p,.034),Vector3.ONE*s,rng.randf_range(-PI,PI))
   if k==0:herbs.append(at)
   elif k==1:fern.append(at)
   elif k==2 or k==3:wild.append(at)
   else:daisy.append(at)
 Stamp.place(parent,"woodland_flowers",wild);Stamp.place(parent,"flowers",daisy)
 Stamp.place(parent,"kitchen_herbs",herbs);Stamp.place(parent,"woodland_fern",fern)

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
 for z:float in [2.8,3.9]:
  c.box(Vector3(TRELLIS_X,top+.015,z),Vector3(2.48,.13,.145),"PortalBeam",beam)
 for x:float in [3.03,5.21]:
  c.box(Vector3(x,top+.10,TRELLIS_Z),Vector3(.13,.115,1.48),"SideRail",timber)
 for i in 9:
  var z:=2.59+float(i)*.19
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

func refresh()->void:
 _sync_cultivation()
 var key:=str([farm.yard.cells.hash(),farm.progress_data.get("decor",[]).hash(),farm.progress_data.get(land.buildings.SAVE_KEY,{}).hash(),farm.progress_data.get(land.buildings.TURN_KEY,{}).hash()])
 if _finger==key:return
 _finger=key;live_rects.clear();open_posts.clear()
 for i in bed_nodes.size():
  # Each flower bed independently yields if a player builds or paves here.
  var free:=_property(BEDS[i])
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
