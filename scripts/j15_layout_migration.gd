extends RefCounted
## Historic epoch 0 / 15 to compact epoch 16 compatibility gate. No scene nodes, saves, property edits or refunds.
## Conservative by design: legacy pasture moves/rotations cannot be preserved
## while retaining the new entrances and fixed kitchen/forge. Stop instead.
const Layout=preload("res://scripts/ranch_layout.gd")
const Yard=preload("res://scripts/farm_yard.gd")
const Journey=preload("res://scripts/ranch_journey.gd")
const Bridge=preload("res://scripts/j10_creek_verge.gd")
const Roads=preload("res://scripts/road_clearance.gd")
const VERSION:=Layout.PASTURE_LAYOUT_VERSION
const KEY:="pasture_layout_version"
const SAVE_KEY:="building_offsets"
const TURN_KEY:="building_turns"
const KNOWN:=["farm","field_extension","field_breeding","field_dew","field_sun","cattle","sheep","pigs","poultry","rabbits","warehouse_pasture","south_pasture","east_pasture","farmhouse","warehouse"]

static func number(v:Variant)->bool:
 return (v is int or v is float) and is_finite(float(v))

static func centered(p:Vector2,half:Vector2)->Rect2:
 return Rect2(p-half,half*2.)

# The original farm's footprint, fixed shed, construction sign and both
# sluices. Other legacy building moves are deliberately not admitted.
static func farm_parts()->Array[Rect2]:
 return [Layout.FARM_RECT,centered(Vector2(8.29,-1.85),Vector2(.24,.24)),
  centered(Vector2(15.62,-4.15),Vector2(.54,.56)),
  centered(Vector2(15.88,-1.23),Vector2(.27,.26)),
  centered(Vector2(15.88,4.04),Vector2(.27,.26))]

static func farm_support()->Rect2:
 var area:=Layout.FARM_RECT
 for part:Rect2 in farm_parts():area=area.merge(part)
 return area

# Deliberately over-bound new structure, equipment, attached wings, paths and
# door aprons. Optional living court and pickup canopy already independently
# withhold their geometry on player-property conflicts.
static func protected_parcels()->Dictionary:
 var result:Dictionary={}
 for id:String in Layout.SITE_SHIFTS:
  var data:Dictionary=Layout.zone_data(id)
  result[id]=Rect2(data.rect).grow(1.65)
 result["forge_and_gallery"]=Layout.FORGE_FLOOR_BOUNDS.merge(Layout.FORGE_GALLERY_BOUNDS).merge(centered(Layout.FORGE_APRON_CENTER,Layout.FORGE_APRON_HALF)).grow(1.25)
 # Master kitchen: main 5x3.6m deck, facade, roof eaves, north ramp,
 # southern glazed prep wing, serving desk and separate construction board.
 result["kitchen"]=Rect2(1.10,-5.95,6.10,6.03)
 result["duck_house_and_ramp"]=Layout.duck_rect(Rect2(-2.02,-.40,4.04,Layout.DUCK_HOME.ramp_end+.6))
 result["duck_feed"]=centered(Layout.ZONES.pond.feed,Vector2(.62,.62))
 result["compost"]=centered(Layout.COMPOST,Vector2(.86,.86))
 result["egg_cabinet"]=centered(Layout.EGG_CABINET,Vector2(.60,.57))
 result["feed_counter"]=centered(Layout.FEED_COUNTER,Vector2(.86,.75))
 result["pickup_bay"]=centered(Layout.PICKUP,Layout.PICKUP_HALF+Vector2(.25,.25))
 result["new_street_lamp"]=centered(Vector2(6.25,7.85),Vector2(.28,.28))
 result["mailbox"]=Rect2(.43,-7.79,.86,.86)
 return result

static func _corridors()->Array:
 var routes:Array=[[Layout.PASTURE_SPINE,.725],[Layout.HOME_PASTURE_LINK,.6],[Layout.FORGE_TRAIL,Layout.FORGE_PATH_WIDTH*.5],[Layout.pickup_route(),1.37]]
 for road in load("res://scripts/farm_service_roads.gd").route_sections():routes.append([road[0],float(road[1])*.5])
 for route in Layout.PASTURE_WALKS+Layout.OUTPOST_PATHS:routes.append([route,.55])
 return routes

static func _intersects_route(rect:Rect2)->bool:
 for row in _corridors():
  var route:Array=row[0]
  var r:=rect.grow(float(row[1])+.11)
  var corners:=[r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
  for i in route.size()-1:
   var a:Vector2=route[i];var b:Vector2=route[i+1]
   if r.has_point(a) or r.has_point(b):return true
   for j in 4:
    if Geometry2D.segment_intersects_segment(a,b,corners[j],corners[(j+1)%4])!=null:return true
 return false

static func _conflict(rect:Rect2,parcels:Dictionary)->String:
 if Bridge.protects(rect):return "stone_bridge"
 for id:String in parcels:
  if rect.intersects(parcels[id]):return id
 return "new_route" if _intersects_route(rect) else ""

static func _reject(label:String)->Dictionary:
 return {"ok":false,"reason":label,"needs_ground":false}

static func inspect(progress:Variant)->Dictionary:
 if not progress is Dictionary:return _reject("旧档布局数据无法读取。")
 var version:Variant=progress.get(KEY,0)
 if not number(version) or float(version)!=floorf(float(version)) or float(version)<0:return _reject("旧档布局版号无效。")
 if int(version)>VERSION:return _reject("存档布局版本比本程序更新。")
 if int(version)==VERSION:return {"ok":true,"legacy":false,"needs_ground":false}
 # Epoch 15 had different pen/transport origins; nonzero pen offsets must
 # never be applied to the new origins. The unchanged farm is the only
 # explicitly surveyed movable legacy site supported in both epochs.
 if int(version) not in [0,15]:return _reject("无法识别的历史场景布局版本；原档和备份保留。")
 var raw:Variant=progress.get(SAVE_KEY,{})
 var rotations:Variant=progress.get(TURN_KEY,{})
 if not raw is Dictionary or not rotations is Dictionary:return _reject("旧档包含无法安全辨识的手动布局。")
 # Reinterpret no old manual rotations: refusing them also accounts for the
 # complete rotated attachments, not just the building center.
 for id in rotations:
  var value:Variant=rotations[id]
  if not id in KNOWN or not number(value) or float(value)!=0.:return _reject("旧档含手动旋转建筑「%s」，此轮尚不能安全迁移。" % str(id))
 var offsets:Dictionary=raw.duplicate(true)
 var farm_shift:=Vector2.ZERO
 for id in raw:
  var d:Variant=raw[id]
  if not id in KNOWN or not d is Array or d.size()!=3:return _reject("旧档建筑位置无法可靠识别：「%s」。"%str(id))
  for coordinate in d:
   if not number(coordinate):return _reject("旧档建筑坐标不是有效数值。")
  if absf(float(d[1]))>16. or absf(float(d[0]))>120. or absf(float(d[2]))>120.:return _reject("旧档建筑坐标超界。")
  var delta:=Vector3(d[0],d[1],d[2])
  if delta==Vector3.ZERO:continue
  # Explicitly limited to the unchanged east field template and a surveyed
  # small east shift. No guessing about historic moved pig/cow/duck shelters,
  # nor rotated house, warehouse and their attached service areas.
  if id!="farm" or not is_zero_approx(delta.z) or delta.x<0. or delta.x>.50001 or is_zero_approx(delta.x):
   return _reject("旧档有尚未支持的自定义建筑「%s」；原档保留，请在原版本调整后再升级。"%str(id))
  farm_shift=Vector2(delta.x,delta.z)
 var parcels:=protected_parcels()
 # Also check the whole actual unchanged crop site, its tank/plan sign/sluices
 # under any admitted offset against all new fixed envelopes.
 if farm_shift!=Vector2.ZERO:
  for part:Rect2 in farm_parts():
   var r:=Rect2(part.position+farm_shift,part.size).grow(.11)
   var clash:=_conflict(r,parcels)
   if not clash.is_empty():return _reject("自移菜园与新场景「%s」重叠。"%clash)
   for section in range(Layout.field_for_plot(Layout.STARTING_PLOTS),Layout.FIELD_SECTIONS.size()):
    if r.intersects(Rect2(Layout.FIELD_SECTIONS[section].rect).grow_individual(.48,.08,.08,.08)):
     return _reject("自移菜园及附属设施占到了扩展田。")
 var yard:Variant=progress.get("yard",{})
 if not yard is Dictionary:return _reject("旧档铺路数据无法识别。")
 var roads:Variant=yard.get("roads",[])
 if not roads is Array:return _reject("旧档铺路列表无法识别。")
 if roads.size()>Yard.MAX_ROADS:return _reject("旧档铺路超过安全容量，未截断。")
 var seen_cells:Dictionary={}
 for row in roads:
  if not row is Array or row.size()!=3 or not number(row[0]) or not number(row[1]) or not row[2] is String:return _reject("旧档含无法辨识的路块。")
  # Check the exact serialized cells before the yard loader casts them to
  # integers, clamps/rejects bounds, deduplicates or truncates the list.
  var x:float=float(row[0]);var z:float=float(row[1])
  if x!=floorf(x) or z!=floorf(z) or absf(x)>100. or absf(z)>100.:return _reject("旧档道路不是有效的整数网格，未归一化。")
  if not Yard.PAVING.has(row[2]):return _reject("旧档道路材质未知，未删除。")
  var cell:=Vector2i(int(x),int(z))
  if seen_cells.has(cell):return _reject("旧档有重复道路格，未覆盖原值。")
  seen_cells[cell]=true
  var r:=centered(Yard.center(cell),Vector2.ONE*Yard.TILE*.5)
  var clash:=_conflict(r,parcels)
  if not clash.is_empty():return _reject("已铺道路与新场景「%s」重叠；未删除路块。"%clash)
  if farm_shift!=Vector2.ZERO:
   for part:Rect2 in farm_parts():
    if r.intersects(Rect2(part.position+farm_shift,part.size)):return _reject("已铺道路与自移菜园范围重叠。")
 var decor:Variant=progress.get("decor",[])
 if not decor is Array:return _reject("旧档装饰列表无法识别。")
 if decor.size()>Yard.MAX_DECOR:return _reject("旧档装饰超过安全容量，未截断。")
 var glasshouse_seen:=false
 for row in decor:
  if not row is Dictionary or not number(row.get("x")) or not number(row.get("z")):return _reject("旧档装饰坐标无法可靠识别。")
  if absf(float(row.x))>100. or absf(float(row.z))>100.:return _reject("旧档装饰坐标超界，未删除。")
  var key:Variant=row.get("key")
  if not key is String or not Journey.DECOR.has(key):return _reject("旧档有未知装饰，未删除。")
  if key=="glasshouse":
   if glasshouse_seen:return _reject("旧档有多个花房，未丢弃任何实例。")
   glasshouse_seen=true
  # The largest legal current decor radius is the nursery 1.36m; use a 1.55m
  # envelope for every legacy decoration. False-positive stops are preferable
  # to silently removing a paid furnishing.
  var r:=centered(Vector2(row.x,row.z),Vector2.ONE*1.55)
  var clash:=_conflict(r,parcels)
  if not clash.is_empty():return _reject("玩家装饰与新场景「%s」重叠；未移动装饰。"%clash)
  # Paid paving can legitimately overlay an ordinary dirt route. A solid
  # paid furnishing cannot block the new wider public/external field lanes.
  # Use its actual catalog radius here, without altering any owned item.
  var radius:float=Journey.DECOR[key].get("radius",.4)
  var actual:=centered(Vector2(row.x,row.z),Vector2.ONE*radius)
  var routes:Array=Layout.road_sections()
  routes.append_array(Roads.field_sections({"farm":farm_shift},[0,1,2,3,4,5]))
  for route in routes:
   var line:Array=route[0];var expanded:=actual.grow(float(route[1])*.5+Roads.EDGE_BUFFER)
   for i in line.size()-1:
    if Roads._segment_rect(line[i],line[i+1],expanded):return _reject("玩家装饰阻断新公共道路；原装饰保留。")
  if farm_shift!=Vector2.ZERO:
   for part:Rect2 in farm_parts():
    if r.intersects(Rect2(part.position+farm_shift,part.size)):return _reject("不能安全区分自移菜园的附属装饰与独立装饰。")
 return {"ok":true,"legacy":true,"source_version":int(version),"needs_ground":farm_shift!=Vector2.ZERO,"farm_shift":farm_shift,"offsets":offsets}
