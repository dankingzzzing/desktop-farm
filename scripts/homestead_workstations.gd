extends Node3D

const Craft := preload("res://scripts/mesh_craft.gd")
const Trim := preload("res://scripts/homestead_trim.gd")
const Layout := preload("res://scripts/ranch_layout.gd")
const Kitchen := preload("res://scripts/garden_kitchen.gd")
const WOOD := Color("92724e")
const OAK := Color("c4a477")
const IRON := Color("596568")
const BRASS := Color("ae8b50")
const STONE := Color("aba294")
const SAGE := Color("699181")
const CREAM := Color("eee3bb")
const STATIONS := {
 "foundation_delivery":{"point":Vector2(2.55,-7.39),"site":"house","tier":0,"half":Vector2(.46,.36),"height":.37,"label":"把建材放上托盘"},
 "sluice_north":{"point":Layout.FARM_SLUICE_NORTH,"site":"fields","tier":2,"half":Vector2(.17,.16),"height":.405,"label":"开北渠 · 前六畦"},
 "sluice_south":{"point":Layout.FARM_SLUICE_SOUTH,"site":"fields","tier":2,"half":Vector2(.17,.16),"height":.405,"label":"开南渠 · 后六畦"},
 "packing":{"point":Vector2(12.55,-6.44),"site":"warehouse","tier":1,"half":Vector2(.58,.33),"height":.87,"label":"分箱预留货物"},
 "egg_cabinet":{"point":Layout.EGG_CABINET,"site":"coop","tier":2,"half":Vector2(.46,.43),"height":.90,"label":"打开集蛋柜"},
 "feed_counter":{"point":Layout.FEED_COUNTER,"site":"barns","tier":2,"half":Vector2(.72,.61),"height":.89,"label":"给畜棚集中添料"},
 "serving":{"point":Kitchen.POSITION+Vector2(-1.94,1.36),"site":"kitchen","tier":2,"half":Vector2(.54,.28),"height":.86,"label":"查看出餐台委托"},
 "grist":{"point":Layout.MILL+Vector2(-1.41,1.68),"site":"mill","tier":1,"half":Vector2(.68,.49),"height":1.30,"label":"投两份小麦 · 磨面粉"}
}

var world: Node3D
var models: Dictionary={}
var sluices: Dictionary={}
var reserve_stock: Node3D
var reserve_capacity_slots:Array[Node3D]=[]
var reserve_batch_markers:Array[Node3D]=[]
var loading_rack: Node3D
var egg_tray: Node3D
var nest_window: MeshInstance3D
var nest_gallery: MeshInstance3D
var grindstone: Node3D
var flour_sack: Node3D
var _clock := 0.

func setup(land: Node3D) -> void:
 world=land
 name="WorkingUpgrades"
 for id in STATIONS:
  var model:=Node3D.new()
  model.name=id
  model.position=world.ground_position(STATIONS[id]["point"])
  if id=="serving":
   model.position.y=world.kitchen.walk_height(STATIONS[id]["point"],model.position.y)
   model.rotation.y=Kitchen.YAW
  # The egg drawer faces the open southern court; neither workstation occupies the cross lane.
  add_child(model)
  models[id]=model
  world.buildings.track(world.homestead.building_id(STATIONS[id].site),model)
  match id:
   "foundation_delivery":_pallet(model)
   "sluice_north","sluice_south":_gate(model,id.trim_prefix("sluice_"))
   "packing":_packing(model)
   "egg_cabinet":_egg_cabinet(model)
   "feed_counter":_feed_counter(model)
   "serving":_serving(model)
   "grist":_grist(model)

func refresh(blocks: Array[Dictionary]) -> void:
 var rules=Farm.construction
 for id in STATIONS:
  var spec: Dictionary=STATIONS[id]
  var model: Node3D=models[id]
  model.visible=rules.awaiting_materials() if id=="foundation_delivery" else rules.level(spec["site"])>=int(spec["tier"])
  if id=="grist":model.visible=model.visible and world.background_land.visible
  if id=="egg_cabinet":
   nest_gallery.visible=rules.level("coop")>=3
   nest_window.visible=not nest_gallery.visible
  if not model.visible:continue
  var half: Vector2=world.buildings.oriented_half(world.homestead.building_id(spec.site),spec["half"])
  var height: float=1.20 if id=="packing" and rules.level("warehouse")>=2 else spec["height"]
  blocks.append({"rect":Rect2(Vector2(model.position.x,model.position.z)-half,half*2.),"top_y":model.position.y+height})

func update_indicators() -> void:
 var kept:int=Farm.construction.operations.kept_total()
 reserve_stock.visible=kept>0
 var grade:=clampi(Farm.construction.level("warehouse"),0,3)
 loading_rack.visible=grade>=2
 # One slot indicates eight available reservation places, not eight fabricated sacks.
 var capacity:int=[0,1,3,5][grade]
 for i in reserve_capacity_slots.size():
  reserve_capacity_slots[i].visible=i<capacity
  reserve_batch_markers[i].visible=i<capacity and kept>i*8
 # Actual harvestable hen eggs, capped at the three visible tray places.
 var eggs:=0
 for a in Farm.animals:
  if a.type=="chicken" and not Farm.is_baby(a):
   eggs+=maxi(0,int(a.get("ready",0)))
   if eggs>=3:break
 egg_tray.visible=eggs>0
 for i in egg_tray.get_child_count():(egg_tray.get_child(i) as Node3D).visible=i<eggs
 flour_sack.visible=int(Farm.inventory.get("flour",0))>0 or not Farm.construction.operations.mill_batch().is_empty()

func animate(delta: float) -> void:
 if Farm.paused:return
 _clock+=delta
 var ops=Farm.construction.operations
 world.homestead.trades.animate(delta,ops)
 for side in sluices:
  var visual: Dictionary=sluices[side]
  if not visual["gate"].get_parent().visible:continue
  var flowing: bool=ops.flow_left(side)>0.
  var gate: Node3D=visual["gate"]
  gate.position.y=move_toward(gate.position.y,.092 if flowing else 0.,delta*.21)
  var wheel: Node3D=visual["wheel"]
  wheel.rotation.z=gate.position.y*23.
  var stream: Node3D=visual["stream"]
  stream.visible=flowing
  if flowing:stream.get_node("GlidingRills").position.z=fposmod(_clock*.29,.12)-.06
 if grindstone.get_parent().visible and not ops.mill_batch().is_empty():grindstone.rotation.y=fposmod(grindstone.rotation.y+delta*4.2,TAU)

func interaction(id: String) -> Dictionary:
 if not models.has(id) or not models[id].visible:return {}
 var spec: Dictionary=STATIONS[id]
 var label: String=spec["label"]
 if id.begins_with("sluice_") and Farm.construction.level("fields")>=3:label="打开联渠 · 给十二畦补水"
 if id.begins_with("sluice_") and Farm.construction.operations.flow_left(id.trim_prefix("sluice_"))>0.:
  label="水渠通水中"
 if id=="feed_counter" and Farm.construction.level("barns")>=3:label="给畜棚集中补水添料"
 if id=="serving" and Farm.construction.level("kitchen")>=3:label="查看溪谷晚宴委托"
 if id=="grist" and not Farm.construction.operations.mill_batch().is_empty():label="石磨正在转动"
 var half:Vector2=world.buildings.oriented_half(world.homestead.building_id(spec.site),Vector2(spec["half"].x,spec["half"].y+.10))
 return {"kind":"farm_work","id":id,"point":models[id].position+Vector3.UP*float(spec["height"])*.68,
  "label":label,"half":Vector3(half.x,float(spec["height"])*.58,half.y)}

func _pallet(anchor: Node3D) -> void:
 var c:=Craft.new()
 for side in [-.31,.31]:c.box(Vector3(side,.041,0),Vector3(.095,.08,.66),"PalletFeet",WOOD)
 for i in 6:
  c.box(Vector3((i-2.5)*.143,.11,0),Vector3(.132,.065,.64),"PalletPlanks",OAK)
 for i in 5:
  c.box(Vector3(-.18+i%2*.16,.19+floorf(i/2.)*.064,-.07),Vector3(.14,.061,.46),"TimberOrder",WOOD)
 for i in 3:
  c.egg(Vector3(.15+(i%2)*.16,.18+i*.023,.11-i*.095),Vector3(.24,.15,.25),"FoundationStones",STONE,Basis(Vector3.UP,i*2.21),7)
 c.mount(anchor)

func _gate(anchor: Node3D,side: String) -> void:
 var c:=Craft.new()
 for x:float in [-.142,.142]:
  c.rod(Vector3(x,.03,0),Vector3(x,.246,0),.029,"GateFork",IRON,.025,8)
 c.box(Vector3(0,.248,0),Vector3(.341,.040,.075),"ElmCrossBeam",OAK)
 c.rod(Vector3(0,.067,0),Vector3(0,.345,0),.013,"LiftScrew",IRON)
 c.mount(anchor)
 var gate:=Node3D.new()
 gate.name="SluiceBlade";anchor.add_child(gate)
 c=Craft.new()
 c.box(Vector3(0,.125,0),Vector3(.23,.117,.034),"PlanedSluiceBoard",WOOD)
 c.box(Vector3(0,.158,.018),Vector3(.19,.022,.016),"GateStraps",IRON)
 c.mount(gate)
 var wheel:=Node3D.new()
 wheel.name="BrassHandwheel";anchor.add_child(wheel)
 wheel.position=Vector3(0,.322,.044)
 c=Craft.new()
 for i in 12:
  var a:=Vector2.from_angle(TAU*i/12.)*.075
  var b:=Vector2.from_angle(TAU*(i+1)/12.)*.075
  c.rod(Vector3(a.x,a.y,0),Vector3(b.x,b.y,0),.011,"WheelRim",BRASS,.011,8)
  if i%4==0:c.rod(Vector3.ZERO,Vector3(a.x,a.y,0),.008,"WheelSpoke",IRON)
 c.rod(Vector3(0,0,-.01),Vector3(0,0,.024),.018,"Hub",IRON)
 c.mount(wheel)
 var stream:=Node3D.new()
 stream.name="WaterGlints";anchor.add_child(stream)
 c=Craft.new()
 # Flow is shown only while this specific legacy sluice's transaction is live.
 # Keep water inside its bed, with the same terrain slope as the short channel.
 var location:Vector2=STATIONS["sluice_"+side].point
 var datum:float=world.height_at(location.x,location.y)
 for k in 3:
  var za:=.065+k*.15
  var zb:=za+.15
  var start:=Vector3(0,float(world.height_at(location.x,location.y+za))-datum+.082,za)
  var end:=Vector3(0,float(world.height_at(location.x,location.y+zb))-datum+.082,zb)
  var along:=start.direction_to(end)
  var surface:=BoxMesh.new();surface.size=Vector3(.236,.008,start.distance_to(end)+.004)
  c.add(surface,Transform3D(Basis(Vector3.RIGHT,along.cross(Vector3.RIGHT).normalized(),along),(start+end)*.5),"FlowingWater",Color("779c90"))
 c.mount(stream)
 var rills:=Node3D.new();rills.name="GlidingRills";stream.add_child(rills)
 c=Craft.new()
 for i in 3:
  var z:=.15+i*.13
  var y:=float(world.height_at(location.x,location.y+z))-datum+.09
  var x:float=[-.052,.04,-.029][i]
  c.rod(Vector3(x,y,z),Vector3(x+.025,y,z+.046),.004,"Rill",Color("b5c8b5"),.002,5)
 c.mount(rills);stream.hide()
 sluices[side]={"gate":gate,"wheel":wheel,"stream":stream}

func _legs(c: RefCounted,width: float,depth: float,height: float) -> void:
 for x in [-width*.41,width*.41]:
  for z in [-depth*.36,depth*.36]:
   c.box(Vector3(x,height*.5,z),Vector3(.086,height,.087),"PeggedLegs",WOOD)
 c.box(Vector3(0,height*.34,-depth*.32),Vector3(width*.91,.061,.071),"BenchBrace",WOOD)

func _packing(anchor: Node3D) -> void:
 var c:=Trim.FreightCraft.new()
 _legs(c,1.12,.59,.47)
 for i in 6:
  c.box(Vector3((i-2.5)*.18,.48,0),Vector3(.174,.075,.61),"Deck%d"%(i%2),OAK.darkened(.09*(i%2)))
 for x in [-.48,.48]:
  c.box(Vector3(x,.460,.301),Vector3(.108,.1,.041),"Corner",IRON)
  var stud:=Vector3(x,.46,.318)
  c.rod(stud,stud+Vector3.BACK*.013,.021,"Stud",Trim.HONEY,-1.,8)
 # The left half is for weighing and wrapping. The right crate remains
 # empty until the player actually reserves goods through the packing UI.
 _scale(c)
 Trim._mount(anchor,c,"PackingBench")
 world.model("farm_crate",Vector3(.24,.52,0),.62,.08,anchor)
 reserve_stock=Node3D.new()
 reserve_stock.name="ReservedGoods"
 anchor.add_child(reserve_stock)
 world.model("feed_sack_cc0",Vector3(.14,.59,.02),.35,-.22,reserve_stock)
 loading_rack=Node3D.new()
 loading_rack.name="UpgradeLoadingRack"
 anchor.add_child(loading_rack)
 c=Trim.FreightCraft.new()
 for x in [-.48,.48]:c.box(Vector3(x,.59,-.25),Vector3(.072,1.18,.075),"RackUprights",WOOD)
 c.box(Vector3(0,.89,-.19),Vector3(1.01,.065,.23),"SortingShelf",OAK)
 for i in 3:
  var edge:=Vector3(-.249+i*.24,.999,-.174)
  c.rod(edge-Vector3.RIGHT*.115,edge+Vector3.RIGHT*.115,.079,"Roll%d"%i,[Trim.TEAL,Trim.VANILLA,Trim.BRICK][i],-1.,10)
  c.rod(edge-Vector3.RIGHT*.025,edge+Vector3.RIGHT*.025,.083,"Band",BRASS,-1.,10)
 Trim._mount(loading_rack,c,"WrappingShelf")
 # Low inspection strip at the rear of the bench, out of the loading aisle.
 # Capacity is physically readable at I / II / III (1 / 3 / 5 eight-unit bays).
 # A small active marker means at least one reserved unit in that batch.
 for i in 5:
  var slot:=Node3D.new()
  slot.name="ReserveCapacitySlot%d"%i
  anchor.add_child(slot)
  slot.position=Vector3(-.438+i*.17,.586,-.263)
  reserve_capacity_slots.append(slot)
  var trim:=Craft.new()
  trim.box(Vector3(0,.105,0),Vector3(.145,.21,.028),"Recess",Trim.SHADE)
  trim.box(Vector3(0,.009,.018),Vector3(.151,.018,.064),"TagLedge",OAK)
  for x:float in [-.069,.069]:
   trim.box(Vector3(x,.105,.02),Vector3(.017,.219,.045),"TagEdge",WOOD)
  trim.mount(slot)
  var marker:=Node3D.new();marker.name="ReservedBatchMarker";slot.add_child(marker)
  var card:=Craft.new()
  card.box(Vector3(0,.098,.022),Vector3(.105,.156,.018),"CreamManifest",CREAM)
  for y:float in [.074,.111]:card.box(Vector3(0,y,.034),Vector3(.072,.009,.005),"InkLine",SAGE)
  card.mount(marker)
  reserve_batch_markers.append(marker)

func _scale(c: Craft) -> void:
 var foot:=Vector3(-.277,.517,-.021)
 c.box(foot+Vector3.UP*.027,Vector3(.357,.058,.24),"Enamel",Trim.TEAL)
 c.rod(foot+Vector3.UP*.047,foot+Vector3.UP*.235,.108,"Enamel",Trim.TEAL,.072,10)
 var dial:=foot+Vector3(0,.141,.066)
 c.rod(dial,dial+Vector3.BACK*.060,.119,"Brass",Trim.HONEY,-1.,16)
 dial.z+=.060
 c.rod(dial,dial+Vector3.BACK*.013,.102,"Ivory",Trim.VANILLA,-1.,16)
 for i in 7:
  var d:=Vector3.UP.rotated(Vector3.BACK,(i-3)*.54)
  c.rod(dial+d*.074+Vector3.BACK*.015,dial+d*.093+Vector3.BACK*.015,.006,"Iron",Trim.SHADE,-1.,4)
 c.rod(dial+Vector3.BACK*.019,dial+Vector3(.038,.062,.019),.013,"Needle",Trim.BRICK,.004,5)
 c.rod(dial+Vector3.BACK*.021,dial+Vector3.BACK*.026,.016,"Iron",Trim.SHADE,-1.,8)
 c.rod(foot+Vector3.UP*.22,foot+Vector3.UP*.274,.021,"Stem",IRON,-1.,8)
 var rim:=foot+Vector3.UP*.31
 c.rod(foot+Vector3.UP*.26,rim,.073,"Brass",Trim.HONEY,.172,12)
 c.rod(rim,rim+Vector3.UP*.009,.153,"Ivory",Trim.VANILLA,-1.,12)
 # Stacked slips leave the front edge clear, with one receipt ready to stamp.
 c.box(Vector3(-.215,.526,.209),Vector3(.218,.019,.118),"Ivory",Trim.VANILLA)
 c.box(Vector3(-.269,.537,.209),Vector3(.027,.005,.124),"Enamel",Trim.TEAL)
 c.rod(Vector3(-.085,.528,.207),Vector3(-.065,.528,.095),.011,"Needle",Trim.BRICK,-1.,6)

func _egg_cabinet(anchor: Node3D) -> void:
 const Window:=preload("res://scripts/coop_nest_window.gd")
 nest_window=Window.make(anchor,false)
 nest_gallery=Window.make(anchor,true)
 egg_tray=Node3D.new()
 egg_tray.name="ReadyEggs"
 anchor.add_child(egg_tray)
 Window.fill(egg_tray)

func _feed_counter(anchor: Node3D) -> void:
 var c:=Craft.new()
 _legs(c,1.06,.52,.37)
 c.box(Vector3(0,.41,0),Vector3(1.04,.10,.58),"FeedSlattedBase",OAK)
 for z in [-.24,.24]:
  c.box(Vector3(0,.53,z),Vector3(1.06,.20,.072),"FeedBinRails",WOOD)
 for i in 2:
  c.box(Vector3(-.55+i*1.10,.52,0),Vector3(.071,.19,.58),"FeedBinEnds",WOOD)
 c.egg(Vector3(.36,.49,.03),Vector3(.29,.17,.34),"LooseGrain",CREAM)
 c.mount(anchor)
 world.model("feed_sack_cc0",Vector3(-.24,.46,-.01),.56,.14,anchor)
 world.model("feed_sack_cc0",Vector3(-.46,0,.35),.64,-.28,anchor)

func _serving(anchor: Node3D) -> void:
 var c:=Craft.new()
 _legs(c,1.05,.52,.63)
 c.box(Vector3(0,.66,0),Vector3(1.1,.074,.57),"PickupCounter",OAK)
 c.box(Vector3(0,.52,-.19),Vector3(1.06,.16,.087),"CounterApron",SAGE)
 for i in 3:
  var at:=Vector3(-.25,.72+i*.023,.04)
  c.rod(at,at+Vector3.UP*.023,.167,"StackedCeramic",CREAM,.175,20)
 for i in 2:
  c.box(Vector3(.15+i*.19,.74,.06-i*.075),Vector3(.18,.095,.25),"MealBoxes",WOOD)
  c.box(Vector3(.15+i*.19,.793,.06-i*.075),Vector3(.183,.021,.254),"PackedMealLids",SAGE)
 c.mount(anchor)

func _grist(anchor: Node3D) -> void:
 var c:=Craft.new()
 for i in 3:
  var x: float=(i-1)*.47
  c.box(Vector3(x,-.10,0),Vector3(.461,.22,.92),"MillFoundation",STONE.darkened(.11))
 for x in [-.48,.48]:
  c.box(Vector3(x,.026,0),Vector3(.14,.068,.79),"BenchSleepers",OAK)
 _legs(c,1.19,.68,.42)
 c.box(Vector3(0,.44,0),Vector3(1.25,.090,.71),"MillBench",WOOD)
 c.rod(Vector3(-.13,.482,-.07),Vector3(-.13,.69,-.07),.329,"Bedstone",STONE,.321,24)
 for x in [-.46,.20]:c.box(Vector3(x,.86,-.076),Vector3(.077,.77,.084),"FeedHopperStand",OAK)
 c.rod(Vector3(-.13,.93,-.07),Vector3(-.13,1.26,-.07),.098,"TaperedWoodenHopper",WOOD,.34,4)
 c.rod(Vector3(-.13,1.265,-.07),Vector3(-.13,1.281,-.07),.30,"WheatInHopper",CREAM,.304,4)
 c.rod(Vector3(.14,.69,.07),Vector3(.42,.48,.26),.07,"FlourChute",OAK,.093,6)
 c.mount(anchor)
 grindstone=Node3D.new()
 grindstone.name="RunnerStone"
 anchor.add_child(grindstone)
 grindstone.position=Vector3(-.13,.72,-.07)
 c=Craft.new()
 c.rod(Vector3(0,-.04,0),Vector3(0,.071,0),.317,"Runner",STONE.lightened(.085),.322,24)
 for i in 7:
  var spoke:=Vector3(cos(i*TAU/7.),0,sin(i*TAU/7.))
  c.rod(spoke*.08+Vector3.UP*.073,spoke*.28+Vector3.UP*.073,.009,"StoneDressing",IRON)
 c.mount(grindstone)
 flour_sack=world.model("feed_sack_cc0",Vector3(.37,0,.36),.64,-.24,anchor)
