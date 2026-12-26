extends Node3D

const Rules := preload("res://scripts/homestead_buildings.gd")
const Layout := preload("res://scripts/ranch_layout.gd")
const Craft := preload("res://scripts/mesh_craft.gd")
const Trim := preload("res://scripts/homestead_trim.gd")
const HouseWing := preload("res://scripts/farmhouse_wing.gd")
const Rooflines := preload("res://scripts/homestead_rooflines.gd")
const WorkshopQ := preload("res://scripts/workshop_annex_q.gd")
const YardTrim := preload("res://scripts/yard_trim.gd")
const Kitchen := preload("res://scripts/garden_kitchen.gd")
const Supplies := preload("res://scripts/warehouse_supplies.gd")
const WarehouseArt := preload("res://scripts/homestead_warehouse_art.gd")
const Workstations := preload("res://scripts/homestead_workstations.gd")
const CompostYard := preload("res://scripts/compost_yard_model.gd")
const Contact := preload("res://scripts/model_contact.gd")
const Picker := preload("res://scripts/prop_picker.gd")
const WATER_TANK := preload("res://assets/environment/homestead_tank_cc0.glb")
const SILO := preload("res://assets/environment/homestead_silo_cc0.glb")
const FONT := preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
const INK := Color("526459")
const WOOD := Color("9b704f")
const PALE := Color("d4ac76")
const STONE := Color("afa58b")
const SAGE := Color("6f9281")
const CLAY := Color("b56d54")
const BLUE := Color("475f69")
const FIELD_TANK := Layout.FARM_STORAGE_TANK
const MILL_SILO := Layout.MILL+Vector2(-2.03,-.31)
const HOUSE_WING := Layout.HOUSE+Vector2(-1.21,-2.42)
const KITCHEN_WING := Kitchen.POSITION+Vector2(-2.02,-.42)
const WAREHOUSE_WING := Layout.WAREHOUSE+Vector2(2.81,1.56)
const FUTURE_FOOTPRINTS := [
 Rect2(HOUSE_WING-Vector2(.66,1.06),Vector2(1.32,2.12)),
 Rect2(KITCHEN_WING-Vector2(.45,1.25),Vector2(.90,2.50)),
 Rect2(WAREHOUSE_WING-Vector2(.84,1.10),Vector2(1.68,2.20)),
 Rect2(FIELD_TANK-Vector2(.54,.56),Vector2(1.08,1.12)),
 Rect2(MILL_SILO-Vector2(.98,.64),Vector2(1.96,1.28)),
]
const MARKS := {
 "house":Vector2(1.12,-7.04),"fields":Layout.FARM_WORK_SIGN,"coop":Vector2(-28.40,-1.35),
 "warehouse":Vector2(10.04,-5.81),"barns":Vector2(-31.40,-1.00),"kitchen":Kitchen.POSITION+Vector2(1.05,3.05),
 "mill":Layout.MILL+Vector2(1.55,1.19)
}
const SITE_MODELS := {
 "Farmhouse":"house","FarmhouseWindowsLight":"house",
 "FarmWarehouse":"warehouse",
 "GardenKitchenModel":"kitchen","Windmill":"mill","WindmillWindowsLight":"mill","WindmillStoneFooting":"mill"
}

var world: Node3D
var sites: Dictionary={}
var gather_sites: Dictionary={}
var workstations: Node3D
var farmhouse_door: Node3D
var compost_yard: Node3D
var pen_litter:Node3D
var trades:=preload("res://scripts/homestead_trades.gd").new()
var interaction_ids: Array=[]
var obstacles: Array[Dictionary]=[]
var revision := 0
var _signature := ""
var _try_on: Dictionary={}
var _skin_preview: String=""
var _foreground:=preload("res://scripts/farm_foreground.gd").new()
var _progress_badge: Label3D
var _exclude: Array[Rect2]=[]

var clearance_owner: Dictionary={}

func reserve(land: Node3D) -> void:
 world=land
 name="HomesteadSites"
 for id in MARKS:
  var point: Vector2=MARKS[id]
  var rect:=Rect2(point-Vector2.ONE*.24,Vector2.ONE*.48)
  _exclude.append(rect)
  world.dressing_clearance.append(rect)
  clearance_owner[rect]=building_id(id)
 for spec in Rules.GATHER_NODES.values():
  var size:=Vector2.ONE*(1.68 if int(spec["hits"])>3 else 1.22)
  var rect:=Rect2(Vector2(spec["point"])-size*.5,size)
  _exclude.append(rect)
  world.dressing_clearance.append(rect)
  if spec.has("site"):clearance_owner[rect]=spec.site
 for spec in Workstations.STATIONS.values():
  var half: Vector2=spec["half"]+Vector2.ONE*.10
  var rect:=Rect2(Vector2(spec["point"])-half,half*2.)
  _exclude.append(rect)
  world.dressing_clearance.append(rect)
  clearance_owner[rect]=building_id(spec.site)
 for i in FUTURE_FOOTPRINTS.size():
  clearance_owner[FUTURE_FOOTPRINTS[i]]=["farmhouse","","warehouse","farm",""][i]
 _exclude.append_array(FUTURE_FOOTPRINTS)
 world.dressing_clearance.append_array(FUTURE_FOOTPRINTS)
 # Keep the proposed wing free of generated vegetation; the placement
 # resolver owns its real foundation only after all saved poses load.
 _exclude.append(HouseWing.reserve_rect())
 world.dressing_clearance.append(HouseWing.reserve_rect())
 var compost_bed:=Rect2(CompostYard.FOOT-CompostYard.DRESSING_HALF,CompostYard.DRESSING_HALF*2.)
 _exclude.append(compost_bed)
 world.dressing_clearance.append(compost_bed)

func clears_grass(point: Vector2) -> bool:
 for rect in _exclude:
  if rect.has_point(point):return true
 return false

# Shared construction sites use the same local origin as their movable building.
func building_id(site: String) -> String:
 return {"house":"farmhouse","fields":"farm","coop":"poultry","barns":"cattle"}.get(site,site)

func upgrade_model(building: String) -> Node3D:
 if building in Rules.BARN_ZONES:
  return sites.barns.variants.get_node_or_null(NodePath(building))
 for id in sites:
  if id!="barns" and building_id(id)==building:return sites[id].variants
 return null

func sync_layout() -> void:
 _signature=""
 for site in sites.values():site.stamp=""
 refresh()

func _shift_blocks(blocks: Array,start: int,shift: Vector3) -> void:
 for i in range(start,blocks.size()):
  blocks[i].rect.position+=Vector2(shift.x,shift.z)
  blocks[i].top_y+=shift.y

func setup() -> void:
 _foreground.setup(world,self)
 for id in Rules.ORDER:
  var sign:=_at(MARKS[id],id.capitalize()+"Plans")
  _work_table(sign,id)
  world.buildings.track(building_id(id),sign)
  sites[id]={"marker":sign,"variants":Node3D.new(),"blockers":[],"stamp":""}
  add_child(sites[id]["variants"])
 for id in Rules.GATHER_NODES:
  var spec: Dictionary=Rules.GATHER_NODES[id]
  var node:=_at(spec["point"],id.capitalize()+"Supply")
  if spec.has("site"):world.buildings.track(spec.site,node)
  else:node.scale=Vector3(1.38,1.30,1.48)
  var stock:=Supplies.build(node,spec.material=="wood",spec.has("site"))
  var full: AABB=world._geometry_bounds(node)
  var empty: AABB=world._geometry_bounds(node.get_child(0))
  var lower:=node.position-full.position
  var upper:=full.end-node.position
  var half:=Vector2(maxf(lower.x,upper.x),maxf(lower.z,upper.z))
  gather_sites[id]={"node":node,"stock":stock,"half":half,"loaded":upper.y,"empty":empty.end.y-node.position.y}
 workstations=Workstations.new()
 add_child(workstations)
 workstations.setup(world)
 compost_yard=CompostYard.new()
 add_child(compost_yard)
 compost_yard.setup(world)
 pen_litter=preload("res://scripts/field_pen_litter.gd").new()
 add_child(pen_litter)
 pen_litter.setup(world)
 interaction_ids=MARKS.keys()+Rules.GATHER_NODES.keys()+Workstations.STATIONS.keys()+["farmhouse_entry"]
 refresh()

func try_finish(id: String="",tier: int=0,color: String="sage") -> void:
 _skin_preview=""
 var update_soil: bool=id=="fields" or _try_on.has("fields")
 _try_on.clear()
 if id!="":_try_on[id]={"tier":tier,"color":color}
 refresh()
 if update_soil:world.garden.preview_soil(Rules.FIELD_COUNTS[visual_level("fields")])

# Never project a level or a finish for a cosmetic purchase preview.
func preview_house_skin(skin: String) -> void:
 if skin not in ["base","firefly"]:return
 var reset_soil:=_try_on.has("fields")
 _try_on.clear()
 _skin_preview=skin
 refresh()
 if reset_soil:world.garden.preview_soil(Rules.FIELD_COUNTS[visual_level("fields")])

# A projection only changes geometry. Prices, plot access and collisions always
# come from the built site, including while a higher tier is on screen.
func visual_level(id: String) -> int:
 var actual: int=Farm.construction.level(id)
 return maxi(actual,int(_try_on[id].tier)+1) if _try_on.has(id) else actual

func refresh() -> void:
 var rules=Farm.construction
 var job: Dictionary=rules.active_job()
 for id in gather_sites:
  var stock: Node3D=gather_sites[id].stock
  var ready: bool=rules.ready_in(id)<=0.
  if stock.visible!=ready:
   stock.visible=ready
   _signature="" # The vacant cradle supports a lower landing than a full load.
 var active: String=job.get("id","")
 var waiting: bool=rules.awaiting_materials()
 var phase:=_phase(rules.progress()) if active!="" and not waiting else 0
 var stamp:=str([rules.data()["levels"],active,phase,world.background_land.visible,Farm.yard.state().finishes,_try_on,Farm.yard.house_skin(),_skin_preview])
 if stamp!=_signature:
  _signature=stamp
  _apply_structure_visibility()
  obstacles.clear()
  for id in sites:_update_site(id,active,phase)
  for row in gather_sites.values():
   # This anchor already includes the F9 elevation; never sample the old terrain.
   var at: Vector3=row.node.position
   var half: Vector2=world.buildings.oriented_half(row.node.get_meta("ranch_building",""),row.half)
   var top: float=row.loaded if row.stock.visible else row.empty
   obstacles.append({"rect":Rect2(Vector2(at.x,at.z)-half,half*2.),"top_y":at.y+top})
  workstations.refresh(obstacles)
  revision+=1
 workstations.update_indicators()
 if is_instance_valid(compost_yard):compost_yard.update_from_farm()
 if is_instance_valid(_progress_badge):
  _progress_badge.text="等建材" if waiting else "%s  %d%%"%[_phase_name(phase),mini(99,roundi(rules.progress()*100.))]

func _apply_structure_visibility() -> void:
 var rules=Farm.construction
 if world.kitchen:world.kitchen.fit_interior(visual_level("kitchen"))
 for name_key in SITE_MODELS:
  var node:=world.get_node_or_null(name_key) as Node3D
  var site: String=SITE_MODELS[name_key]
  if node:node.visible=visual_level(site)>0 and (site!="mill" or world.background_land.visible)
 for zone in world.shelter_nodes:
  world.shelter_nodes[zone].visible=visual_level("coop" if zone=="poultry" else "barns")>0
 for entry in world.facilities:
  var zone: String=entry["zone"]
  if zone=="poultry" or zone in Rules.BARN_ZONES:
   entry["node"].visible=rules.built("coop" if zone=="poultry" else "barns")
 for lamp in world.details.lanterns:
  var role: String=lamp["role"]
  if not role.ends_with("_house"):continue
  var built: bool=rules.built("coop" if role.begins_with("poultry") else "barns")
  lamp["node"].visible=built
  lamp["light"].visible=built

func _update_site(id: String,active: String,phase: int) -> void:
 var spec: Dictionary=sites[id]
 var tier:=visual_level(id)
 var preview:=_try_on.has(id)
 var working:=id==active and not preview
 var step:=phase if working else 0
 var marker: Node3D=spec["marker"]
 marker.visible=not preview and (tier<Rules.SITES[id]["stages"].size() or working) and (id!="mill" or world.background_land.visible)
 var marker_text: Label3D=marker.get_node("Label")
 marker_text.visible=working
 if working:
  _progress_badge=marker_text
 else:
  if _progress_badge==marker_text:_progress_badge=null
 var parent: Node3D=spec["variants"]
 parent.visible=id!="mill" or world.background_land.visible
 var finish: Dictionary=_try_on.get(id,Farm.yard.finish(id))
 var skin: String=(_skin_preview if _skin_preview!="" else Farm.yard.house_skin()) if id=="house" and tier>=1 else "base"
 var current:=str([tier,step,finish,preview,skin])
 if spec["stamp"]!=current:
  spec["stamp"]=current
  for child in parent.get_children():
   parent.remove_child(child)
   child.queue_free()
  var blocks: Array=[] if preview else spec["blockers"]
  blocks.clear()
  var building:=building_id(id)
  parent.transform=Transform3D.IDENTITY if id=="barns" else world.buildings.pose_for(building)
  _compose(parent,blocks,id,tier,step)
  trades.fit(world,parent,id,tier+int(step==3))
  YardTrim.new().apply(world,parent,id,finish)
  if skin=="firefly":preload("res://scripts/house_firefly_window.gd").fit(parent,world.ground_position(Layout.HOUSE))
  if not preview:
   if world.buildings.turns(building)==0:_shift_blocks(blocks,0,parent.position)
   else:
    for block in blocks:
     block.rect=world.buildings.translated_rect(building,block.rect)
     block.top_y+=world.buildings.displacement(building).y
 if parent.visible:obstacles.append_array(spec["blockers"])

func _compose(parent: Node3D,blocks: Array,id: String,tier: int,phase: int) -> void:
 if id=="fields":
  _fields(parent,blocks,tier,phase)
  return
 if id=="barns":
  for zone in Rules.BARN_ZONES:
   var wing:=Node3D.new()
   wing.name=zone
   parent.add_child(wing)
   wing.position=world.buildings.displacement(zone)
   var start:=blocks.size()
   _barn(wing,blocks,zone,tier,phase)
   _shift_blocks(blocks,start,wing.position)
  return
 var position: Vector2
 var size: Vector2
 var eave: float
 var color:=SAGE
 match id:
  "house":
   position=Layout.HOUSE+Vector2(0,.22)
   size=Vector2(3.46,3.37)
   eave=2.36
   color=CLAY
  "warehouse":
   position=Layout.WAREHOUSE+Vector2(0,1.78)
   size=Vector2(4.42,3.37)
   eave=2.29
  "kitchen":
   position=Kitchen.world_point(Vector2(0,-.33))
   size=Vector2(2.4,4.87)
   eave=1.92
  "mill":
   position=Layout.MILL
   size=Vector2(1.82,1.75)
   eave=2.18
   color=Color("7a9975")
  _:
   var data: Dictionary=Layout.SHELTERS["poultry"]
   position=Vector2(data["position"])+Vector2(0,float(data["depth"])*.5)
   size=Vector2(data["width"],data["depth"])*.93
   eave=1.46
 if tier==0:
  if phase>0:_frame(parent,blocks,position,size,eave,color,phase)
  elif id=="house":_camp(parent,blocks,position)
  elif id=="warehouse":_stockyard(parent,blocks,position)
  else:
   _stakes(parent,position,size)
   _foreground.fallow(parent,id)
 else:
  # The next grade's landmark appears only with the closing roof course.
  var final_trim:=tier>=3 or (tier==2 and phase>=3)
  match id:
   "house":
    Trim.cottage(_at(Layout.HOUSE,"HouseJoinery",parent),final_trim,world.window_material)
    if tier>=2 and world.buildings.house_wing_enabled:
     var wing:=HouseWing.mount(parent,world,tier)
     var area:=HouseWing.exterior(tier)
     blocks.append({"rect":Rect2(Layout.HOUSE+area.position,area.size),"top_y":wing.position.y+3.12})
   "warehouse":Trim.warehouse(_at(Layout.WAREHOUSE,"DispatchBay",parent),false)
   "coop":
    Trim.coop_joinery(_at(Layout.SHELTERS.poultry.position,"CoopEntrance",parent))
    preload("res://scripts/shelter_exterior_q.gd").fit(parent,"poultry",tier,world.ground_position(Layout.SHELTERS.poultry.position))
  if tier>=2 or phase>0:_expansion(id,parent,blocks,3 if tier>=2 else phase)
  if tier>=3 or tier==2 and phase>0:_specialize(id,parent,blocks,3 if tier>=3 else phase)
  if id=="warehouse":WarehouseArt.fit(parent,mini(3,tier+int(phase==3)))

func _barn(parent: Node3D,blocks: Array,zone: String,tier: int,phase: int) -> void:
 var data: Dictionary=Layout.SHELTERS[zone]
 var at:=Vector2(data["position"])+Vector2(0,float(data["depth"])*.5)
 var size:=Vector2(data["width"],data["depth"])*.91
 if tier==0:
  if phase==0:
   _stakes(parent,at,size)
   _foreground.fallow(parent,zone)
  else:_frame(parent,blocks,at,size,float(data["clearance"])*.82,SAGE,phase)
 elif tier>=2 or phase>0:
  var roof: AABB=world._geometry_bounds(world.shelter_nodes[zone])
  _barn_vent(parent,Vector3(at.x,roof.end.y-parent.position.y,at.y-.12),zone,phase if tier<2 else 3)
  if tier>=3 or tier==2 and phase>0:
   var corner:=Vector2(data["position"])+Vector2(size.x*.40,.40)
   _barn_water(parent,blocks,corner,3 if tier>=3 else phase)
 if tier>0:preload("res://scripts/shelter_exterior_q.gd").fit(parent,zone,tier,world.ground_position(data.position))

func _at(p: Vector2,label: String,parent: Node3D=null) -> Node3D:
 var anchor:=Node3D.new()
 anchor.name=label
 (parent if parent else self).add_child(anchor)
 anchor.position=world.ground_position(p)
 return anchor

# Each builder carries a different elevation on the same portable trestle.
# Stroke pairs are centimetres on the worktop; no atlas or floating signs.
const DRAWINGS:={
 "house":[[-11,0,-1,-7,10,0],[-9,-1,-9,6,8,6,8,-1],[-5,6,-5,0,-1,0,-1,6],[2,1,5,1,5,4,2,4,2,1],[4,-4,4,-7,6,-7,6,-3]],
 "kitchen":[[-11,6,-11,-1,-5,-4,4,-4,10,-1,10,6,-11,6],[-3,6,-3,2,-1,0,1,0,3,2,3,6],[-6,-4,-6,-8,-3,-8,-3,-4],[-10,-1,9,-1],[5,2,8,2]],
 "coop":[[-10,-2,-3,-7,5,-2],[-8,-3,-8,3,3,3,3,-3],[-7,3,-7,7],[2,3,2,7],[-3,3,-3,-1,1,-1,1,3],[1,3,10,7],[0,3,9,7],[4,4,3,5],[7,5,6,6]],
 "fields":[[-11,6,-8,-6,10,-6,8,6,-11,6],[-5,-6,-8,6],[0,-6,-2,6],[5,-6,3,6],[-8,-3,9,-3],[-10,3,8,3],[-8,0,9,0]],
 "warehouse":[[-11,-1,-6,-5,6,-5,11,-1,-11,-1],[-9,-1,-9,6,9,6,9,-1],[-6,6,-6,1,6,1,6,6],[-6,1,0,6,6,1],[0,1,0,6]],
 "barns":[[-11,6,-11,0,-7,-5,0,-7,7,-5,11,0,11,6,-11,6],[-5,6,-5,2,-3,0,3,0,5,2,5,6],[-2,-2,-2,-4,2,-4,2,-2,-2,-2]],
 "mill":[[-6,7,-3,-2,0,-5,4,-2,6,7,-6,7],[-8,-7,8,5],[-8,5,8,-7],[-8,-7,-10,-5,-6,-2,-4,-4],[8,-7,10,-5,6,-2,4,-4],[-8,5,-10,3,-6,0,-4,2],[8,5,10,3,6,0,4,2]]
}

func _blueprint(c: Craft,id: String) -> void:
 var tilt:=Basis(Vector3.UP,.125*sin(Rules.ORDER.find(id)*1.8+.6))
 var pose:=Transform3D(tilt,Vector3(-.044,.492,0))
 var sheet:=BoxMesh.new()
 sheet.size=Vector3(.285,.005,.234)
 c.add(sheet,pose,"Paper",Color("386782"))
 c.rod(pose*Vector3(-.141,.014,-.121),pose*Vector3(-.141,.014,.121),.017,"Curl",Color("648b9e"),.017,7)
 var lines:=SurfaceTool.new()
 lines.begin(Mesh.PRIMITIVE_TRIANGLES)
 lines.set_normal(Vector3.UP)
 for path in DRAWINGS[id]:
  var a:=Vector3(path[0]*.01,.0045,path[1]*.01)
  for j in range(2,path.size(),2):
   var b:=Vector3(path[j]*.01,.0045,path[j+1]*.01)
   var normal:=Vector3.UP.cross(b-a).normalized()*.0036
   for point in [a-normal,a+normal,b+normal,a-normal,b+normal,b-normal]:lines.add_vertex(point)
   a=b
 lines.index()
 c.add(lines.commit(),pose,"Chalk",Color("ffebc8"))

func _work_table(parent: Node3D,id: String) -> void:
 var c:=Craft.new()
 for x in [-.211,.211]:
  for z in [-.137,.137]:
   c.box(Vector3(x,.235,z),Vector3(.055,.47,.058),"PlanBenchFrame",WOOD)
   c.box(Vector3(x,.046,z),Vector3(.060,.068,.062),"Foot",Color("76513c"))
  c.box(Vector3(x,.203,0),Vector3(.052,.053,.324),"PlanBenchFrame",WOOD)
 for z in [-.135,0.,.135]:
  var tint:=PALE.lightened(z*.7)
  c.box(Vector3(0,.463,z),Vector3(.567,.053,.127),tint.to_html(),tint)
 c.box(Vector3(0,.278,.137),Vector3(.448,.066,.041),"PlanBenchFrame",WOOD)
 c.rod(Vector3(-.197,.282,.135),Vector3(.12,.446,.135),.023,"PlanBenchFrame",WOOD,-1.,4)
 _blueprint(c,id)
 # A small brass square with a contrasting stock and a carpenter's pencil.
 c.box(Vector3(.179,.496,-.015),Vector3(.026,.013,.246),"Rule",Color("b99660"))
 c.box(Vector3(.202,.498,.109),Vector3(.104,.017,.024),"Stock",Color("88583d"))
 for i in 6:
  c.box(Vector3(.172,.503,-.119+i*.035),Vector3(.012,.002,.004),"Mark",Color("734432"))
 c.rod(Vector3(-.038,.498,.16),Vector3(.106,.498,.144),.009,"Pencil",Color("b3482d"),-1.,6)
 c.rod(Vector3(-.061,.498,.163),Vector3(-.037,.498,.16),.002,"Wood",Color("ecce9c"),.009,6)
 Trim._mount(parent,c,"PlanBenchLid")
 var letters:=Label3D.new()
 letters.name="Label"
 letters.font=FONT
 letters.font_size=31
 letters.outline_size=7
 letters.outline_modulate=Color("333b30")
 letters.modulate=Color("f5e9cc")
 letters.pixel_size=.00245
 letters.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 letters.position=Vector3(0,.702,.038)
 letters.hide()
 parent.add_child(letters)

func _stakes(parent: Node3D,at: Vector2,size: Vector2,prepared: bool=false) -> void:
 var anchor:=_at(at,"SurveyedGround",parent)
 var c:=Craft.new()
 for x in [-1.,1.]:
  for z in [-1.,1.]:
   var post:=Vector3(x*size.x*.44,0,z*size.y*.43)
   c.box(post+Vector3.UP*.13,Vector3(.073,.26,.073),"SurveyStake",WOOD)
   c.box(post+Vector3.UP*.245,Vector3(.078,.08,.078),"StakePaint",Color("e6bf73"))
   if z>0.:
    c.box(post+Vector3(-x*.092,.192,0),Vector3(.18,.05,.014),"StakePaint",Color("e6bf73"))
 if prepared:
  # Furrows are only a visual marker. The real plot still opens at the roof milestone.
  for row in [-1,0,1]:
   c.box(Vector3(row*size.x*.25,.012,0),Vector3(size.x*.19,.074,size.y*.75),"PreparedRows",Color("956245"))
 Trim._mount(anchor,c,"SurveyStake")

func _camp(parent: Node3D,blocks: Array,at: Vector2) -> void:
 var tent:=_at(at,"CanvasCamp",parent)
 var c:=Craft.new()
 c.box(Vector3(0,.027,0),Vector3(2.35,.054,1.82),"CampMat",Color("c3a071"))
 for z in [-.78,.78]:
  c.rod(Vector3(0,0,z),Vector3(0,1.11,z),.038,"CampPoles",WOOD)
 _roof(c,Vector3(0,1.10,0),2.23,1.90,.63,Color("c8ab71"),.034)
 for side in [-1.,1.]:
  c.box(Vector3(side*1.07,.174,0),Vector3(.036,.27,1.79),"CanvasSkirt",Color("b78d59"))
  for z in [-.88,.88]:
   c.rod(Vector3(side*1.07,.29,z),Vector3(side*1.32,.027,signf(z)*1.02),.012,"GuyRope",Color("dfcfaa"),-1.,6)
   c.rod(Vector3(side*1.32,0,signf(z)*1.02),Vector3(side*1.32,.123,signf(z)*1.02),.026,"CampPoles",WOOD,-1.,6)
  c.rod(Vector3(side*1.07,.29,.892),Vector3(0,1.074,.892),.034,"CampPoles",WOOD)
 c.box(Vector3(.77,.201,.65),Vector3(.34,.31,.36),"CampKit",WOOD)
 c.box(Vector3(.77,.368,.65),Vector3(.365,.05,.38),"CampMat",Color("c3a071"))
 c.box(Vector3(-.42,.098,.10),Vector3(.58,.10,1.13),"WovenBedroll",SAGE)
 c.rod(Vector3(-.70,.194,.58),Vector3(-.14,.194,.58),.09,"WovenBedroll",SAGE)
 for x in [-.596,-.244]:
  c.rod(Vector3(x-.027,.194,.58),Vector3(x+.027,.194,.58),.096,"GuyRope",Color("dfcfaa"))
 Trim.camp(tent,c)
 _surface_block(blocks,at,Vector2(1.10,.83),1.15)

func _stockyard(parent: Node3D,blocks: Array,at: Vector2) -> void:
 var yard:=_at(at,"OpenStockyard",parent)
 var c:=Trim.FreightCraft.new()
 # Follow the grade at all four edges; only the central cargo rises past
 # the original 11 cm landing. Keep the surrounding apron clear to walk.
 _foundation(c,at,Vector2(1.10,.76),.062)
 _coping(c,Vector2(2.22,1.55),.062)
 Trim.stockyard(yard,c)
 _surface_block(blocks,at-Vector2(0,.13),Vector2(.60,.36),.87)

# Lay full courses with a constant reveal, even on the narrow mill extension.
# MeshCraft batches by key, so the second stone tone needs its own key.
func _coping(c: RefCounted,size: Vector2,top: float) -> void:
 var edge:=.18
 # Recess the edge slightly to avoid coplanar faces against the slab.
 var course:=size-Vector2.ONE*.022
 for front in [true,false]:
  var span: float=course.x if front else course.y-2.*edge
  var count:=maxi(2,roundi(span/.49))
  var step:=span/count
  var dims:=Vector3(step-.018,.075,edge) if front else Vector3(edge,.075,step-.018)
  for sign_side in [-1.,1.]:
   for i in count:
    var offset: float=(i+.5)*step-span*.5
    var x: float=offset if front else sign_side*(course.x-edge)*.5
    var z: float=sign_side*(course.y-edge)*.5 if front else offset
    c.box(Vector3(x,top+.011,z),dims,"FoundationCoping" if i%2 else "CutStone",STONE.lightened(.13 if i%2 else .035))

func _frame(parent: Node3D,blocks: Array,at: Vector2,size: Vector2,height: float,roof_color: Color,phase: int) -> void:
 var anchor:=_at(at,"ConstructionWork",parent)
 var origin: Vector3=anchor.position
 var c:=Craft.new()
 c.box(Vector3(0,.04,0),Vector3(size.x,.16,size.y),"RubbleFoundation",STONE)
 _coping(c,size,.12)
 if phase==1:
  # Prepared timbers lie flat on the slab before the frame is raised.
  for i in 3:
   c.box(Vector3(0,.157,(i-1)*.15),Vector3(size.x*(.62+.033*i),.074,.132),"WallPlates",WOOD)
  for side in [-1.,1.]:
   c.box(Vector3(side*size.x*.19,.166,0),Vector3(.06,.068,.457),"BundleStraps",PALE)
 if phase>=2:
  var run:=minf(size.y*.31,.59)
  var rise:=minf(height*.4,.61)
  for x in [-size.x*.44,size.x*.44]:
   for z in [-size.y*.42,size.y*.42]:
    var top:=Vector3(x,height,z)
    c.box(Vector3(x,height*.5+.06,z),Vector3(.135,height,.15),"StructuralPosts",WOOD)
    # Both ends seat in timber, not in the air below the wall plate.
    c.rod(top-Vector3.UP*rise,top-Vector3.BACK*signf(z)*run,.051,"DiagonalBraces",PALE,-1.,4)
    c.box(Vector3(x,.20,z),Vector3(.196,.13,.194),"CutStone",STONE.lightened(.035))
   c.box(Vector3(x,height,0),Vector3(.128,.15,size.y*.92),"WallPlates",WOOD)
  var crest:=height+size.x*.20
  for z in [-size.y*.43,size.y*.43]:
   c.box(Vector3(0,height,z),Vector3(size.x*.94,.14,.14),"BentBeam",WOOD)
   c.box(Vector3(0,(height+crest)*.5,z),Vector3(.104,crest-height,.10),"BentBeam",WOOD)
   if phase<3:
    for side in [-1.,1.]:
     c.rod(Vector3(side*size.x*.46,height,z),Vector3(0,crest,z),.069,"ExposedRafter",PALE,-1.,4)
  if phase==2:
   c.box(Vector3(0,crest,0),Vector3(.10,.11,size.y*.93),"RidgeRail",WOOD)
  else:
   # First courses of siding enclose the sides; keep the entrance and truss readable.
   var board:=minf(.19,height*.137)
   for x in [-size.x*.44,size.x*.44]:
    for row in 3:
     var pos:=Vector3(x,.16+(row+.5)*board,0)
     c.box(pos,Vector3(.077,board-.012,size.y*.835),"DiagonalBraces",PALE)
   _roof(c,Vector3(0,crest,0),size.x+.19,size.y+.20,.39,roof_color)
 c.mount(anchor)
 blocks.append({"rect":Rect2(at-size*.5,size),"top_y":origin.y+(height+.55 if phase>=2 else .20)})

func _roof(c: RefCounted,at: Vector3,width: float,depth: float,pitch: float,tint: Color,thickness: float=.09) -> void:
 var length:=width*.5/cos(pitch)+.03
 var seams:=maxi(2,roundi(depth/.62))
 var band:=tint.lightened(.24)
 for side in [-1.,1.]:
  var mesh:=BoxMesh.new()
  mesh.size=Vector3(length,thickness,depth)
  var position:=at+Vector3(side*width*.25,-tan(pitch)*width*.25,0)
  var slope:=Transform3D(Basis(Vector3.BACK,-side*pitch),position)
  c.add(mesh,slope,"RoofPanels",tint)
  var strip:=BoxMesh.new()
  strip.size=Vector3(length-.03,.025,.043)
  for i in range(1,seams):
   var offset:=Vector3(0,thickness*.5,depth*(float(i)/seams-.5))
   c.add(strip,slope.translated_local(offset),"RoofBindings",band)
  var trim:=BoxMesh.new()
  trim.size=Vector3(length,thickness+.021,.049)
  for z in [-1.,1.]:
   c.add(trim,slope.translated_local(Vector3(0,0,z*depth*.5)),"RoofBindings",band)
 c.box(at+Vector3.UP*.029,Vector3(.091,.076,depth+.09),"RidgeCap",tint.darkened(.17))

func _expansion(id: String,parent: Node3D,blocks: Array,phase: int) -> void:
 match id:
  "house":
   _canopy(parent,blocks,Layout.HOUSE+Vector2(0,2.51),Vector2(2.90,1.54),2.56,Color("537e72"),phase)
  "warehouse":
   _canopy(parent,blocks,Layout.WAREHOUSE+Vector2(0,3.98),Vector2(3.12,1.13),2.23,Color("587a85"),phase,true)
  "kitchen":
   var chimney: Vector3=world.kitchen.to_global(Vector3(-1.,2.71,-.65))
   var stack:=Node3D.new()
   parent.add_child(stack)
   stack.position=chimney
   var c:=Craft.new()
   for layer in range(1 if phase==1 else (4 if phase==2 else 7)):
    for side in [-1.,1.]:
     var y:=float(layer)*.064
     var brick:=CLAY.lerp(Color("d28f69"),.20*float(layer%3))
     c.box(Vector3(side*.157,y,0),Vector3(.062,.060,.378),"Masonry%d"%(layer%3),brick)
     c.box(Vector3(0,y,side*.157),Vector3(.25,.060,.062),"Masonry%d"%(layer%3),brick)
   if phase>=3:
    # Oversailing brick cap leaves the flue open.
    for side in [-1.,1.]:
     c.box(Vector3(side*.17,.442,0),Vector3(.095,.067,.436),"MasonryBand",Color("e1ab76"))
     c.box(Vector3(0,.442,side*.17),Vector3(.246,.067,.095),"MasonryBand",Color("e1ab76"))
    Rooflines.drying_rail(stack)
   c.mount(stack)
  "mill":
   var at:=Layout.MILL+Vector2(1.13,-.25)
   _frame(parent,blocks,at,Vector2(1.53,1.42),1.24,SAGE,phase)
  "coop":
   var box: AABB=world._geometry_bounds(world.shelter_nodes["poultry"])
   var at: Vector2=Layout.SHELTERS["poultry"]["position"]
   _roof_vent(parent,Vector3(at.x,box.end.y-parent.position.y,at.y+1.06),1.23,phase)

# Match the ventilation upgrade to the shell beneath it. The same three build
# phases expose a curb, a breathable frame, then a weather cap in every case.
func _barn_vent(parent: Node3D,at: Vector3,zone: String,phase: int) -> void:
 var ridge:=Node3D.new()
 ridge.name="RaisedRoofVent"
 parent.add_child(ridge)
 ridge.position=at
 var c:=Craft.new()
 match zone:
  "cattle":
   # A long clerestory ventilates the centre aisle, parallel to the ridge.
   c.box(Vector3(0,-.101,0),Vector3(.816,.253,2.477),"Curb",WOOD)
   if phase>=2:
    for s in [-1.,1.]:
     for z in [-1.175,-.381,.399,1.175]:
      c.box(Vector3(s*.347,.197,z),Vector3(.085,.381,.081),"Frame",PALE)
     for i in 4:
      c.box(Vector3(s*.35,.069+i*.081,0),Vector3(.06,.047,2.296),"Grille",BLUE)
     c.box(Vector3(0,.2,s*1.176),Vector3(.615,.352,.069),"LoftDoor",CLAY)
     c.rod(Vector3(-.30,.05,s*1.228),Vector3(.30,.355,s*1.228),.039,"Frame",PALE,-1.,4)
   if phase>=3:_roof(c,Vector3(0,.598,0),1.13,2.668,.444,CLAY.darkened(.20),.079)
  "sheep":
   # Cap the hipped thatch with an octagonal wicker lantern.
   c.rod(Vector3.DOWN*.258,Vector3.UP*.048,.517,"Curb",WOOD,.46)
   if phase>=2:
    for i in 8:
     var post:=Vector3(.409,0,0).rotated(Vector3.UP,TAU*i/8.)
     c.rod(post,post+Vector3.UP*.31,.039,"Frame",PALE,-1.,5)
    for i in 3:
     var base:=Vector3.UP*(.072+i*.082)
     c.rod(base,base+Vector3.UP*.046,.426,"Weave",Color("9c6234"))
   if phase>=3:
    c.rod(Vector3.UP*.295,Vector3.UP*.601,.612,"CombedThatch",Color("bc904a"),.097)
    c.rod(Vector3.UP*.533,Vector3.UP*.695,.228,"TiedReeds",WOOD,.048)
  "pigs":
   # Two short glazed cowls follow the barrel vault; no flat bar across it.
   for s in [-1.,1.]:
    var foot:=Vector3(0,0,s*.614)
    c.rod(foot-Vector3.UP*.135,foot+Vector3.UP*.084,.31,"Fireclay",CLAY,.263,10)
    if phase>=2:
     c.rod(foot+Vector3.UP*.08,foot+Vector3.UP*.191,.271,"Coping",PALE,.221,10)
     for i in 4:
      var p:=foot+Vector3(.177,.171,0).rotated(Vector3.UP,TAU*i/4.)
      c.rod(p,p+Vector3.UP*.173,.038,"Fireclay",CLAY,-1.,5)
    if phase>=3:
     c.rod(foot+Vector3.UP*.329,foot+Vector3.UP*.439,.331,"GlazedCap",CLAY.darkened(.29),.109,10)
  "rabbits":
   # A low, asymmetric shed light keeps the hutch ridge visually quiet.
   c.box(Vector3(0,-.102,0),Vector3(2.28,.269,.675),"Curb",WOOD)
   if phase>=2:
    for x in [-1.076,-.524,.021,.598,1.076]:
     c.box(Vector3(x,.122,.284),Vector3(.062,.216,.063),"Frame",PALE)
     c.box(Vector3(x,.067,-.278),Vector3(.062,.137,.063),"Frame",PALE)
    for i in 2:
     c.box(Vector3(0,.067+.088*i,.254),Vector3(2.19,.035,.042),"Slats",BLUE)
   if phase>=3:
    var lid:=BoxMesh.new()
    lid.size=Vector3(2.519,.067,.862)
    var slope:=Transform3D(Basis(Vector3.RIGHT,-.179),Vector3(0,.194,0))
    c.add(lid,slope,"Shade",SAGE.darkened(.16))
    for x in [-1.156,-.518,.593,1.153]:
     var edge:=BoxMesh.new()
     edge.size=Vector3(.041,.045,.861)
     c.add(edge,slope.translated_local(Vector3(x,.043,0)),"Binding",SAGE.lightened(.37))
  "meadow":
   c.box(Vector3(0,-.108,0),Vector3(.702,.278,.87),"Curb",WOOD)
   if phase>=2:
    for s in [-1.,1.]:
     c.box(Vector3(s*.286,.173,0),Vector3(.075,.323,.837),"Frame",PALE)
     for i in 3:
      c.box(Vector3(0,.078+i*.088,s*.354),Vector3(.628,.038,.073),"Slats",WOOD.darkened(.3))
   if phase>=3:_roof(c,Vector3(0,.588,0),.956,1.046,.655,SAGE,.064)
 Trim._mount(ridge,c,"RidgeCraft_"+zone)

func _roof_vent(parent: Node3D,at: Vector3,width: float,phase: int) -> void:
 var ridge:=Node3D.new()
 ridge.name="RaisedRoofVent"
 parent.add_child(ridge)
 ridge.position=at
 var c:=Craft.new()
 # Seat the side edges on the pitched roof instead of balancing a flat strip on the ridge.
 c.box(Vector3(0,-.124,0),Vector3(width-.04,.279,.49),"VentSill",WOOD)
 c.box(Vector3(0,-.021,0),Vector3(width+.09,.091,.55),"VentPosts",PALE)
 if phase>=2:
  for x in [-width*.44,width*.44]:
   for z in [-.21,.21]:c.box(Vector3(x,.113,z),Vector3(.087,.32,.088),"VentPosts",PALE)
  for i in 4:
   for z in [-.235,.235]:
    c.box(Vector3(0,.05+i*.067,z),Vector3(width*.93,.027,.067),"VentLouvers",SAGE.darkened(.27))
 if phase>=3:_roof(c,Vector3(0,.40,0),width+.23,.66,.26,SAGE,.065)
 if phase>=2:
  for x in [-width*.44,width*.44]:
   c.box(Vector3(x,.144,0),Vector3(.086,.226,.422),"VentLouvers",SAGE.darkened(.27))
 c.mount(ridge)

func _canopy(parent: Node3D,blocks: Array,at: Vector2,size: Vector2,height: float,tint: Color,phase: int,freight: bool=false) -> void:
 var porch:=_at(at,"FrontCanopy",parent)
 var c:=Craft.new()
 for side in [-1.,1.]:
  var foot:=at+Vector2(side*(size.x*.5-.12),size.y*.40)
  var clearance: Vector3=world.ground_position(foot)
  var bottom:=clearance.y-porch.position.y
  var x: float=foot.x-at.x
  var z: float=foot.y-at.y
  c.box(Vector3(x,bottom+.081,z),Vector3(.30,.19,.31),"PierStone",STONE)
  if phase>=2:
   c.box(Vector3(x,(height+bottom)*.5,z),Vector3(.114,height-bottom,.12),"CanopyPost",WOOD)
   c.rod(Vector3(x,height-.39,z),Vector3(x-side*.45,height-.02,z),.045,"Brace",PALE)
   c.box(Vector3(x,bottom+.237,z),Vector3(.196,.149,.192),"CanopyPost",WOOD)
   for y in [bottom+.321,height-.431]:
    c.box(Vector3(x,y,z),Vector3(.167,.059,.166),"Brace",PALE)
  _surface_block(blocks,foot,Vector2(.16,.16),height+.13 if phase>=2 else .193)
 if phase>=2:
  c.box(Vector3(0,height-.067,size.y*.40),Vector3(size.x,.14,.14),"EaveBeam",WOOD)
  c.box(Vector3(0,height+.13,-size.y*.50),Vector3(size.x,.14,.12),"WallBeam",WOOD)
  for i in [-1,0,1]:
   var x: float=i*(size.x*.5-.12)
   c.rod(Vector3(x,height-.021,size.y*.40),Vector3(x,height+.162,-size.y*.5),.067,"Brace",PALE,-1.,4)
 if phase>=3:
  if not freight:
   var mesh:=BoxMesh.new()
   mesh.size=Vector3(size.x+.21,.086,size.y+.26)
   c.add(mesh,Transform3D(Basis(Vector3.RIGHT,.18),Vector3(0,height+.16,0)),"CoveredEntry",tint)
   for i in 8:
    var x: float=(i-3.5)*(size.x/8.)
    var rib:=BoxMesh.new()
    rib.size=Vector3(.031,.034,size.y+.23)
    c.add(rib,Transform3D(Basis(Vector3.RIGHT,.18),Vector3(x,height+.211,0)),"RoofSeams",tint.lightened(.16))
  # A soft-edged home porch and a clear loading rail share only their frame.
  # Keep the rail and both lamps above the pedestrian entrance.
  var front: float=cos(.18)*(size.y+.26)*.5
  c.box(Vector3(0,height-.040,front-.076),Vector3(size.x+.12,.110,.181),"EaveBeam",WOOD)
  if freight:
   Rooflines.freight_rail(porch,height,front,size.x+.12)
  else:
   c.box(Vector3(0,height+.032,front+.013),Vector3(size.x+.237,.051,.047),"Linen",Color("f9dfab"))
   for i in 13:
    var x: float=(i-6)*size.x/13.
    var color:=Color("f9dfab") if i%2==0 else tint.lightened(.19)
    var tag: String="Linen" if i%2==0 else "Canvas"
    c.box(Vector3(x,height-.079,front),Vector3(size.x/13.,.138,.035),tag,color)
    c.egg(Vector3(x,height-.148,front),Vector3(size.x/13.,.107,.035),tag,color,Basis.IDENTITY,8)
   for side in [-1.,1.]:
    var x: float=side*(size.x*.5-.38)
    var top:=Vector3(x,height-.064,front-.144)
    c.rod(top,top-Vector3.UP*.24,.014,"LampHook",WOOD)
    c.rod(top-Vector3.UP*.24,top-Vector3.UP*.44,.087,"HoneyGlass",Color("ffc472"),.069,6)
    c.rod(top-Vector3.UP*.19,top-Vector3.UP*.25,.043,"LampCap",Color("76513b"),.114,6)
    c.rod(top-Vector3.UP*.44,top-Vector3.UP*.47,.091,"LampCap",Color("76513b"),.066,6)
 var materials: Dictionary={}
 if phase>=3 and not freight:
  var glow:=StandardMaterial3D.new()
  glow.albedo_color=Color("ffd688")
  glow.emission_enabled=true
  glow.emission=Color("ffad49")
  glow.emission_energy_multiplier=.57
  materials["HoneyGlass"]=glow
  WorkshopQ.porch(porch,size,height)
 c.mount(porch,materials)

func _fields(parent: Node3D,blocks: Array,tier: int,phase: int) -> void:
 var usable: int=Rules.FIELD_COUNTS[tier]
 var count: int=Rules.FIELD_COUNTS[mini(tier+1,3)] if phase>0 else usable
 _foreground.unused_rows(parent,count)
 if tier==0 and phase==0:return
 if phase>0 and tier<2:
  for i in range(usable,count):
   if phase<3:_stakes(parent,Layout.plot_center(i),Vector2(1.52,1.59),phase==2)
 var top_stage:=tier>=2 or tier==1 and phase>=3
 var connected:=tier>=3
 var woodwork:=_at(Vector2(Layout.FARM_SLUICE_NORTH.x,3.20),"GardenIrrigation",parent)
 var c:=Craft.new()
 # The old elevated, ten-metre open race competed with both crops and pump.
 # Keep both sluice leases; their supply is now a shallow covered field drain.
 if tier>0 or phase>=2:
  var n:=10 if top_stage else 3
  var cross_z:float=(Layout.field_rect(0).end.y+Layout.field_rect(1).position.y)*.5
  if top_stage:
   # The crosswalk now lies in the real 1.40m gap between independent
   # courts. Do not leave raised old sluice boards under a new fence.
   for j in 5:
    var board:Vector3=world.ground_position(Vector2(Layout.FARM_SLUICE_NORTH.x,cross_z+(j-2)*.180))-woodwork.position
    c.box(board+Vector3.UP*.024,Vector3(.48,.055,.171),"CanalCrossing",PALE)
  for i in n:
   var point:=Vector2(Layout.FARM_SLUICE_NORTH.x,-2.85+i*1.24)
   for j in 4:
    # Individually follow the grade at both ends; never bridge the slope
    # with a level trough that has a floating uphill/downhill end.
    var z:=point.y+(j-1.5)*.31
    var q:=Vector2(point.x,z)
    var base:Vector3=world.ground_position(q)-woodwork.position
    var next:Vector3=world.ground_position(q+Vector2(0,.155))-woodwork.position
    var prev:Vector3=world.ground_position(q-Vector2(0,.155))-woodwork.position
    var axis:Vector3=prev.direction_to(next)
    var up:=axis.cross(Vector3.RIGHT).normalized()
    var basis:=Basis(Vector3.RIGHT,up,axis)
    var service:=absf(z-Layout.FARM_SLUICE_NORTH.y)<.37 or absf(z-Layout.FARM_SLUICE_SOUTH.y)<.37
    var half_width:=.154 if top_stage else .132
    var clay:=Color("a28668") if top_stage else Color("80684d")
    c.rod(prev+Vector3.DOWN*.10,next+Vector3.DOWN*.10,.055,"BuriedRace",Color("504e44"),.055,8)
    # Ground-level access lids stay clear of the crosswalk and the new rails.
    if absf(z-cross_z)<.60 or absf(z-Layout.field_rect(0).end.y)<.22 or absf(z-Layout.field_rect(1).position.y)<.22:continue
    if service:
     # Matte empty bed when shut; the moving water belongs to the operating gate.
     c.box(base+up*.032,Vector3(half_width*2.,.062,.321),"RaceBed",clay.darkened(.24))
     for side:float in [-1.,1.]:
      var mesh:=BoxMesh.new();mesh.size=Vector3(.044,.095,prev.distance_to(next)+.006)
      c.add(mesh,Transform3D(basis,base+Vector3.RIGHT*side*half_width+up*.066),"RaceStone",clay)
    elif j==1 and i%2==0:
     var lid:=CylinderMesh.new();lid.top_radius=.119;lid.bottom_radius=.128;lid.height=.035;lid.radial_segments=12;lid.rings=0
     c.add(lid,Transform3D(basis,base+up*.026),"ServicePlugs",Color("677069"))
     c.rod(base-Vector3.RIGHT*.032+up*.049,base+Vector3.RIGHT*.032+up*.049,.006,"LiftSlots",Color("424f47"))
 c.mount(woodwork)
 if connected or tier==2 and phase>0:_specialize("fields",parent,blocks,3 if connected else phase)

func _specialize(id: String,parent: Node3D,blocks: Array,phase: int) -> void:
 match id:
  "house":_workshop_annex(parent,blocks,phase)
  "warehouse":_glazed_wing(parent,blocks,id,WAREHOUSE_WING,Vector2(1.55,2.08),2.09,BLUE,phase,"SortingAnnex")
  "kitchen":_glazed_wing(parent,blocks,id,KITCHEN_WING,Vector2(2.39,.90),1.99,CLAY,phase,"KitchenPrepWing")
  "coop":
   var roof: Node3D=world.shelter_nodes["poultry"]
   var shelter: AABB=world._geometry_bounds(roof)
   var location: Vector2=Layout.SHELTERS["poultry"]["position"]
   var nest:=Node3D.new()
   nest.name="InsulatedBrooder"
   parent.add_child(nest)
   var above:=Vector3(location.x+.77,shelter.end.y+.40,location.y+1.96)+Vector3(parent.position.x,0,parent.position.z)
   var depth:=Picker.distance(roof,above,Vector3.DOWN,2.)
   nest.position=above-parent.position-Vector3.UP*(depth+.02)
   var c:=Craft.new()
   # Each shelf has a skirt deep enough to meet the declining right slope.
   c.box(Vector3(0,-.117,0),Vector3(.76,.304,.68),"BrooderBraces",WOOD)
   for x in [-.265,.265]:
    c.box(Vector3(x,-.028,0),Vector3(.084,.153,.716),"BrooderBraces",WOOD)
   if phase>=2:
    c.box(Vector3(0,.215,0),Vector3(.68,.39,.58),"WarmWall",PALE)
    c.box(Vector3(0,.221,.298),Vector3(.427,.194,.032),"GlassStrip",Color("678d8d"))
    c.box(Vector3(0,.108,.312),Vector3(.553,.048,.082),"BrooderBraces",WOOD)
    for x in [-.13,0.,.13]:c.box(Vector3(x,.224,.319),Vector3(.02,.21,.027),"GlazingBars",PALE)
   if phase>=3:_roof(c,Vector3(0,.52,0),.83,.76,.36,CLAY,.064)
   c.mount(nest,{"GlassStrip":world.window_material} if world.window_material else {})
  "fields":_utility_tower(parent,blocks,FIELD_TANK,WATER_TANK,Vector2(.50,.53),2.35,phase,true)
  "mill":_utility_tower(parent,blocks,MILL_SILO,SILO,Vector2(.91,.55),2.86,phase,false)

func _workshop_annex(parent:Node3D,blocks:Array,phase:int) -> void:
 const EXTENT:=Vector2(1.22,1.94)
 const HEIGHT:=1.97
 var anchor:=_at(HOUSE_WING,"WorkshopAnnex",parent)
 var c:=Craft.new()
 _foundation(c,HOUSE_WING,EXTENT*.5,.122)
 _coping(c,EXTENT,.122)
 Trim._mount(anchor,c,"QWorkshopFoundation")
 if phase>=2:WorkshopQ.wall(anchor,HEIGHT+.25-tan(.36)*EXTENT.x*.45,world.window_material)
 if phase>=3:WorkshopQ.shelter(anchor)
 # Same occupied ground as the existing finished room; no independent
 # forge route, physics or progression is introduced here.
 _surface_block(blocks,HOUSE_WING,EXTENT*.5,HEIGHT+.37 if phase>=2 else .12)

func _glazed_wing(parent: Node3D,blocks: Array,site: String,at: Vector2,extent: Vector2,height: float,tint: Color,phase: int,node_name: String) -> void:
 var anchor:=_at(at,node_name,parent)
 var turned:=site=="kitchen"
 if turned:anchor.rotation.y=Kitchen.YAW
 var c:=Craft.new()
 _foundation(c,at,extent*.5,.122,turned)
 _coping(c,extent,.122)
 var eave:=height+.25-tan(.36)*extent.x*.45
 if phase>=2:
  # The frame and its roof share one eave even on the widest bay.
  for x in [-extent.x*.44,extent.x*.44]:
   for z in [-extent.y*.43,extent.y*.43]:
    var post_height:=minf(height,eave)
    c.box(Vector3(x,post_height*.50,z),Vector3(.106,post_height,.102),"AnnexPosts",WOOD)
  c.box(Vector3(0,.46,0),Vector3(extent.x*.91,.76,extent.y*.89),"LowerSiding",tint.darkened(.12))
  c.box(Vector3(0,1.16,0),Vector3(extent.x*.88,.62,extent.y*.89),"WindowRibbon",Color("769397"))
  for x in [-extent.x*.30,0.,extent.x*.30]:
   c.box(Vector3(x,1.16,extent.y*.455),Vector3(.039,.68,.048),"Casement",PALE)
  c.box(Vector3(0,1.54,0),Vector3(extent.x*.97,.14,extent.y*.97),"AnnexLintel",PALE)
  # Continue the clerestory up to the eave; narrow wings previously had daylight
  # between the lintel and the underside of the roof.
  c.box(Vector3(0,(eave+1.60)*.5,0),Vector3(extent.x*.89,eave-1.60,extent.y*.88),"LowerSiding",tint.darkened(.12))
  for z in [-extent.y*.43,extent.y*.43]:
   c.box(Vector3(0,eave,z),Vector3(extent.x*.91,.072,.075),"AnnexLintel",PALE)
 if phase>=3:
  Rooflines.annex(anchor,site,extent,eave)
  for x in [-extent.x*.38,extent.x*.38]:
   c.box(Vector3(x,.745,extent.y*.452),Vector3(.20,.13,.064),"CopperHinges",Color("9a805b"))
  for side in [-1.,1.]:
   var x: float=side*extent.x*.457
   c.box(Vector3(x,.803,0),Vector3(.145,.121,extent.y*.90),"Sill",WOOD)
   for row in [-1.,0.,1.]:
    c.box(Vector3(x,1.16,row*extent.y*.30),Vector3(.056,.64,.041),"Casement",PALE)
 # Share the same day/night response as the cottage rather than baking noon into the windows.
 c.mount(anchor,{"WindowRibbon":world.window_material} if world.window_material else {})
 var half:=Vector2(extent.y,extent.x)*.5 if turned else extent*.5
 _surface_block(blocks,at,half,height+.37 if phase>=2 else .12)

func _utility_tower(parent: Node3D,blocks: Array,at: Vector2,asset: PackedScene,half: Vector2,height: float,phase: int,water: bool) -> void:
 var anchor:=_at(at,"CanalWaterTower" if water else "MillGrainSilo",parent)
 var craft:=Craft.new()
 _foundation(craft,at,half*1.08,.13)
 for x in [-half.x*.66,half.x*.66]:
  for z in [-half.y*.66,half.y*.66]:
   craft.box(Vector3(x,.132,z),Vector3(.181,.081,.181),"CutStone",STONE.lightened(.13))
 if phase==2:
  for x in [-half.x*.66,half.x*.66]:
   for z in [-half.y*.66,half.y*.66]:
    craft.box(Vector3(x,.57,z),Vector3(.10,.98,.10),"TowerFramework",WOOD)
    craft.rod(Vector3(x,.29,z),Vector3(-x,.99,z),.032,"CrossBrace",PALE)
   craft.box(Vector3(x,1.033,0),Vector3(.114,.094,half.y*1.32),"TowerFramework",WOOD)
  for z in [-half.y*.66,half.y*.66]:
   craft.box(Vector3(0,1.035,z),Vector3(half.x*1.60,.106,.116),"TowerFramework",WOOD)
 if phase>=3:
  var piece:=asset.instantiate() as Node3D
  anchor.add_child(piece)
  var bounds:=Contact.bounds(piece)
  piece.scale=Vector3(half.x*2.,height,half.y*2.)/bounds.size
  piece.position=Vector3(-bounds.get_center().x*piece.scale.x,.13-bounds.position.y*piece.scale.y,-bounds.get_center().z*piece.scale.z)
  if water:
   for path in [[Vector3(.26,.47,.18),Vector3(.26,.82,.18)],[Vector3(.26,.78,.18),Vector3(.26,.78,1.26)]]:
    craft.rod(path[0],path[1],.055,"CanalFeedPipe",Color("889397"))
   craft.rod(Vector3(.26,.78,1.26),Vector3(.26,.51,1.26),.076,"FeedSpout",BLUE)
   for z in [.57,1.15]:
    craft.rod(Vector3(.26,.78,z),Vector3(.26,.78,z+.041),.071,"FeedSpout",BLUE)
 craft.mount(anchor)
 var size_factor:=.72 if water else 1.
 anchor.scale=Vector3.ONE*size_factor
 _surface_block(blocks,at,(half+Vector2(.06,.06))*size_factor,(height+.16 if phase>=3 else (1.11 if phase==2 else .13))*size_factor)

func _barn_water(parent: Node3D,blocks: Array,at: Vector2,phase: int) -> void:
 var anchor:=_at(at,"SteadyFlowTrough",parent)
 var c:=Craft.new()
 c.box(Vector3(0,.08,0),Vector3(.65,.16,.38),"TroughStone",STONE)
 if phase>=2:
  for x in [-.288,.288]:
   c.box(Vector3(x,.21,0),Vector3(.071,.23,.39),"TroughEnds",WOOD)
  for z in [-.162,.162]:
   c.box(Vector3(0,.21,z),Vector3(.505,.23,.075),"TroughSides",WOOD)
 if phase>=3:
  c.box(Vector3(0,.219,0),Vector3(.50,.02,.245),"LowWater",Color("94bcb0"))
  # The floating ball is linked to the inlet, inside the stone footprint.
  c.rod(Vector3(.26,.36,-.12),Vector3(.188,.244,.052),.009,"FloatArm",PALE)
  c.rod(Vector3(.188,.228,.052),Vector3(.188,.265,.052),.041,"CopperFloat",Color("bd7543"),.029,10)
  for side in [-1.,1.]:
   for x in [-.19,.19]:
    var face:float=side*.187
    c.box(Vector3(x,.219,face),Vector3(.044,.195,.028),"TroughStrap",Color("425f5e"))
    for y in [.152,.278]:
     c.rod(Vector3(x,y,side*.198),Vector3(x,y,side*.205),.011,"StrapRivet",PALE)
  c.rod(Vector3(.26,.123,-.12),Vector3(.26,.45,-.12),.040,"FloatPipe",BLUE)
  c.rod(Vector3(.26,.45,-.12),Vector3(.10,.45,-.12),.039,"Inlet",BLUE)
  c.rod(Vector3(.10,.45,-.12),Vector3(.10,.402,-.12),.035,"Inlet",BLUE)
  c.rod(Vector3(.10,.416,-.12),Vector3(.10,.392,-.12),.045,"BrassCollar",PALE)
  c.rod(Vector3(.26,.40,-.12),Vector3(.26,.495,-.12),.048,"BrassCollar",PALE)
 c.mount(anchor)
 _surface_block(blocks,at,Vector2(.33,.20),.45 if phase>=3 else (.32 if phase==2 else .16))

func _foundation(craft: RefCounted,at: Vector2,half: Vector2,top: float,turned:=false) -> void:
 var center: float=world.height_at(at.x,at.y)
 var bottom:=center-.10
 for x in [-1,0,1]:
  for z in [-1,0,1]:
   var off:=Vector2(x*half.x,z*half.y)
   if turned:off=off.rotated(-Kitchen.YAW)
   bottom=minf(bottom,world.height_at(at.x+off.x,at.y+off.y)-.09)
 var depth:=center+top-bottom
 craft.box(Vector3(0,top-depth*.5,0),Vector3(half.x*2.,depth,half.y*2.),"GroundedStonePlinth",STONE)

func _surface_block(blocks: Array,point: Vector2,half: Vector2,height: float) -> void:
 var floor_y: float=world.height_at(point.x,point.y)
 blocks.append({"rect":Rect2(point-half,half*2.),"top_y":floor_y+height})

func plot_visible(index: int) -> bool:
 var rules=Farm.construction
 var job: Dictionary=rules.active_job()
 return rules.plot_open(index) or (job.get("id","")=="fields" and rules.progress()>=.66 and index<Rules.FIELD_COUNTS[int(job["target"])])

func point(id: String) -> Vector3:
 if id=="farmhouse_entry":return farmhouse_door.point() if is_instance_valid(farmhouse_door) and Farm.construction.built("house") else Vector3.INF
 if Workstations.STATIONS.has(id):return workstations.models[id].position
 if gather_sites.has(id):return gather_sites[id]["node"].position
 return sites[id].marker.position if sites.has(id) else Vector3.INF

func interaction(id: String) -> Dictionary:
 if id=="farmhouse_entry":
  var entry:=point(id)
  if not entry.is_finite():return {}
  var actor: Node3D=world.get_parent().get("field_control")
  if not is_instance_valid(actor) or not farmhouse_door.approach(actor.global_position):return {}
  var radius:Vector2=world.buildings.oriented_half("farmhouse",Vector2(.45,.105))
  return {"kind":"farmhouse","id":id,"point":entry,"half":Vector3(radius.x,.60,radius.y),"reach":1.47,"label":"推门进农舍"}
 if Workstations.STATIONS.has(id):return workstations.interaction(id)
 if gather_sites.has(id):
  var spec: Dictionary=Rules.GATHER_NODES[id]
  var remaining: float=Farm.construction.ready_in(id)
  var label: String=("%s · %s"%[spec["name"],"劈木" if spec["material"]=="wood" else "凿石"]) if remaining<=0. else "%s待更新 · %d 秒"%[spec["name"],ceili(remaining)]
  var row: Dictionary=gather_sites[id]
  var radius: Vector2=world.buildings.oriented_half(row.node.get_meta("ranch_building",""),row.half)+Vector2.ONE*.018
  var height: float=maxf(.12,(row.loaded if row.stock.visible else row.empty)*.5)
  return {"kind":"material","id":id,"point":point(id)+Vector3.UP*(height+.15),"label":label,"half":Vector3(radius.x,height+.015,radius.y)}
 if not MARKS.has(id):return {}
 if not sites[id]["marker"].visible:return {}
 if id=="house" and Farm.construction.awaiting_materials():
  var half:Vector2=world.buildings.oriented_half("farmhouse",Vector2(.32,.24))
  return {"kind":"farm_work","id":"foundation_delivery","point":point(id)+Vector3.UP*.57,"label":"交付建材","half":Vector3(half.x,.31,half.y)}
 var marker_half:Vector2=world.buildings.oriented_half(building_id(id),Vector2(.32,.24))
 return {"kind":"construction","id":id,"point":point(id)+Vector3.UP*.57,"label":"查看%s工地"%Rules.SITES[id]["name"],"half":Vector3(marker_half.x,.31,marker_half.y)}

func hit(origin: Vector3,direction: Vector3,before: float=INF) -> Dictionary:
 var nearest:=before
 var found: Dictionary={}
 for id in interaction_ids:
  var item:=interaction(id)
  if item.is_empty():continue
  var half: Vector3=item.get("half",Vector3(.43,.36,.39) if gather_sites.has(id) else Vector3(.27,.36,.15))
  var center: Vector3=item["point"]-Vector3.UP*.15
  var contact: Variant=AABB(center-half,half*2.).intersects_ray(origin,direction)
  if contact==null:continue
  var distance:=origin.distance_to(Vector3(contact))
  if distance>=nearest:continue
  nearest=distance
  found=item
 return found

func _phase(progress: float) -> int:
 return 1 if progress<.30 else (2 if progress<.66 else 3)

func _phase_name(phase: int) -> String:
 return ["","打地基","立框架","上顶收尾"][phase]
