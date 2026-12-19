extends RefCounted
## The board reads the same eligible inventory as shipment; the field view is
## just a present-tense count of unlocked beds. No yield/quality promises,
## reservations, automatic harvest/plant, signals, or save writes.
const Layout:=preload("res://scripts/ranch_layout.gd")

static func read(farm: Node,index: int) -> Dictionary:
 if not is_instance_valid(farm):return {}
 var orders: Array=farm.progress_data.get("orders",[])
 if index<0 or index>=orders.size() or not orders[index] is Dictionary:return {}
 var order:Dictionary=orders[index]
 var id:=str(order.get("id",""))
 var cargo: Variant=order.get("cargo")
 if id.is_empty() or not cargo is Dictionary or cargo.is_empty():return {}
 var keys:Array=cargo.keys()
 keys.sort()
 var minimum:=int(order.get("minimum_stars",1))
 var feature:=str(order.get("feature",""))
 var ready:=true
 var rows:Array[Dictionary]=[]
 var open_plots:=_open_plots(farm)
 var empty_plots:Array[int]=[]
 for plot:int in open_plots:
  if str(farm.plots[plot].get("crop","")).is_empty():empty_plots.append(plot)
 for key:String in keys:
  var needed:=int(cargo[key])
  var eligible:int=farm.lots.eligible_readonly(key,minimum,feature)
  var shortage:=maxi(0,needed-eligible)
  ready=ready and shortage==0
  var row:={"key":key,"needed":needed,"eligible":eligible,"shortage":shortage,
   "minimum_stars":minimum,"feature":feature,"is_crop":farm.CROP_DATA.has(key),
   "crop_lock_reason":"","planted":0,"ripe":0,"fields":[],"empty_plots":[],"empty":0,
   "seed_cost":0,"seeds_available":0,"plant_hint":"not_crop"}
  if row.is_crop:_read_crop(row,farm,open_plots,empty_plots)
  rows.append(row)
 return {"order_id":id,"order_name":str(order.get("name","")),"status":str(order.get("status","")),
  "rows":rows,"inventory_ready":ready}

static func _open_plots(farm: Node) -> Array[int]:
 var plots:Array[int]=[]
 for section in Layout.FIELD_SECTIONS.size():
  if not farm.fields.is_open(section):continue
  for index:int in Layout.field_plots(section):
   if index<farm.plots.size() and farm.construction.plot_open(index):plots.append(index)
 return plots

static func _read_crop(row: Dictionary,farm: Node,open_plots: Array[int],empty_plots: Array[int]) -> void:
 var key:String=row.key
 var sections:Dictionary={}
 for index:int in open_plots:
  var plot:Dictionary=farm.plots[index]
  if plot.get("crop","")!=key:continue
  var section:=Layout.field_for_plot(index)
  if not sections.has(section):
   sections[section]={"section":section,"name":Layout.FIELD_SECTIONS[section].name,
    "planted":0,"ripe":0,"plots":[],"ripe_plots":[]}
  var group:Dictionary=sections[section]
  group.planted+=1
  group.plots.append(index)
  row.planted+=1
  if float(plot.get("progress",0.))>=1.:
   row.ripe+=1
   group.ripe+=1
   group.ripe_plots.append(index)
 row.fields=sections.values()
 row.empty_plots=empty_plots.duplicate()
 row.empty=empty_plots.size()
 row.crop_lock_reason=farm.crop_lock_reason(key)
 var mode:int=farm.cultivation.seed_mode(key,farm.planting_mode)
 row.seed_cost=farm.cultivation.seed_cost(key,mode)
 row.seeds_available=farm.seeds
 if not row.crop_lock_reason.is_empty():row.plant_hint="locked"
 elif row.empty==0:row.plant_hint="no_empty"
 elif row.seeds_available<row.seed_cost:row.plant_hint="need_seeds"
 else:row.plant_hint="available"
