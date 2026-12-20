extends RefCounted

const Fish=preload("res://scripts/fish_catalog.gd")

# Counts stay compatible with old saves; metadata travels with each physical lot.
var farm: Node
func setup(owner_farm: Node) -> void:
 farm=owner_farm
 for row in farm.inventory_lots.get("fish",[]):
  var tags:=fish_tags(row)
  row.erase("species")
  row.erase("length")
  row.merge(tags)
 reconcile()
func reconcile() -> void:
 reconcile_data(farm.inventory,farm.inventory_lots)

static func reconcile_data(inventory: Dictionary,lots: Dictionary) -> void:
 for key in lots.keys():
  if int(inventory.get(key,0))<=0:lots.erase(key)
 for key in inventory:
  var count:=maxi(0,int(inventory[key]));var rows: Array=lots.get(key,[]);var total:=0
  for row in rows:
   row["qty"]=maxi(0,int(row.get("qty",0)));row["stars"]=clampi(int(row.get("stars",1)),1,5);row["variant"]=String(row.get("variant","plain"));row["giant"]=bool(row.get("giant",false));total+=row["qty"]
  if total<count:rows.append({"qty":count-total,"stars":1,"variant":"plain","giant":false})
  elif total>count:
   var extra:=total-count
   for i in range(rows.size()-1,-1,-1):
    var n:=mini(extra,rows[i]["qty"]);rows[i]["qty"]-=n;extra-=n
    if extra==0:break
  lots[key]=rows.filter(func(row):return int(row["qty"])>0)
func add(key: String,amount: int,meta: Dictionary={}) -> void:
 if amount<=0:return
 reconcile()
 add_reconciled(key,amount,meta)

# For synchronous batches with no intervening callbacks or inventory edits.
func add_reconciled(key: String,amount: int,meta: Dictionary) -> void:
 if amount<=0:return
 var row={"qty":amount,"stars":clampi(int(meta.get("stars",1)),1,5),"variant":meta.get("variant","plain"),"giant":bool(meta.get("giant",false))}
 if key=="fish":row.merge(fish_tags(meta))
 var rows: Array=farm.inventory_lots.get(key,[]);var merged:=false
 for old in rows:
  if _same_lot(old,row):old["qty"]+=amount;merged=true;break
 if not merged:rows.append(row)
 farm.inventory_lots[key]=rows;farm.inventory[key]=int(farm.inventory.get(key,0))+amount
static func fish_tags(row: Dictionary) -> Dictionary:
 var species: String=str(row.get("species",""))
 if not Fish.SPECIES.has(species):return {}
 var length: Variant=row.get("length")
 if not (length is float or length is int) or not is_finite(float(length)):return {}
 var span: Vector2=Fish.SPECIES[species]["length"]
 return {"species":species,"length":snappedf(clampf(float(length),span.x,span.y),.1)}

func _same_lot(a: Dictionary,b: Dictionary) -> bool:
 return a["stars"]==b["stars"] and a["variant"]==b["variant"] and a["giant"]==b["giant"] and a.get("species","")==b.get("species","") and a.get("length",0.)==b.get("length",0.)
func eligible(key: String,minimum: int=1,feature: String="") -> int:
 reconcile()
 return _eligible_rows(farm.inventory_lots.get(key,[]),minimum,feature)

# Reconcile the requested product on a detached copy so displaying the board
# cannot rewrite legacy/unbalanced metadata in RAM or reserve stock for an order.
func _readonly_rows(key: String) -> Array:
 var counts:Dictionary={}
 var lots:Dictionary={}
 if farm.inventory.has(key):counts[key]=farm.inventory[key]
 if farm.inventory_lots.has(key):lots[key]=farm.inventory_lots[key].duplicate(true)
 reconcile_data(counts,lots)
 return lots.get(key,[])

func eligible_readonly(key: String,minimum: int=1,feature: String="") -> int:
 return _eligible_rows(_readonly_rows(key),minimum,feature)

func _eligible_rows(rows: Array,minimum: int,feature: String) -> int:
 var n:=0
 for row in rows:
  if _matches(row,minimum,feature):n+=int(row["qty"])
 return n
func _matches(row: Dictionary,minimum: int,feature: String) -> bool:
 return int(row["stars"])>=minimum and (feature=="" or feature=="giant" and bool(row["giant"]) or feature=="rare" and row["variant"]!="plain" or feature=="special" and (row["variant"]!="plain" or bool(row["giant"])))
func preview(key: String,amount: int,minimum: int=1,feature: String="",best: bool=false,lowest_stars: bool=false) -> Array:
 reconcile()
 return _select_rows(farm.inventory_lots.get(key,[]).duplicate(true),key,amount,minimum,feature,best,lowest_stars)

func preview_readonly(key: String,amount: int,minimum: int=1,feature: String="",best: bool=false,lowest_stars: bool=false) -> Array:
 return _select_rows(_readonly_rows(key),key,amount,minimum,feature,best,lowest_stars)

# Selection truncates its input lots to the actual quantities; both callers
# provide private arrays and share the same sort/filter/tie semantics.
func _select_rows(rows: Array,key: String,amount: int,minimum: int,feature: String,best: bool,lowest_stars: bool) -> Array:
 rows=rows.filter(func(row):return _matches(row,minimum,feature))
 rows.sort_custom(func(a,b):
  if lowest_stars and a.stars!=b.stars:return int(a.stars)<int(b.stars)
  if key!="fish":return multiplier(a)>multiplier(b) if best else multiplier(a)<multiplier(b)
  return _fish_multiplier(a)>_fish_multiplier(b) if best else _fish_multiplier(a)<_fish_multiplier(b)
 )
 var chosen: Array=[];var remaining:=amount
 for row in rows:
  if remaining<=0:break
  row["qty"]=mini(remaining,int(row["qty"]));remaining-=int(row["qty"]);chosen.append(row)
 return chosen if remaining==0 else []
func take(key: String,amount: int,minimum: int=1,feature: String="",best: bool=false,lowest_stars: bool=false) -> Array:
 var chosen:=preview(key,amount,minimum,feature,best,lowest_stars)
 if amount<1 or chosen.is_empty():return []
 var rows: Array=farm.inventory_lots[key]
 for part in chosen:
  var remaining: int=part["qty"]
  for row in rows:
   if not _same_lot(row,part):continue
   var n:=mini(remaining,int(row["qty"]));row["qty"]-=n;remaining-=n
   if remaining==0:break
 farm.inventory[key]-=amount;farm.inventory_lots[key]=rows.filter(func(row):return int(row["qty"])>0)
 if farm.inventory[key]==0:farm.inventory.erase(key);farm.inventory_lots.erase(key)
 return chosen
func multiplier(row: Dictionary) -> float:
 return [1.,1.12,1.30,1.55,1.85][clampi(int(row.get("stars",1)),1,5)-1]*(1.45 if row.get("variant","plain")!="plain" else 1.)*(1.32 if row.get("giant",false) else 1.)
func _fish_multiplier(row: Dictionary) -> float:
 var grade:=multiplier(row)
 if row.has("species"):
  return grade*Fish.base_value(row["species"],row["length"])/float(farm.PRODUCTS["fish"]["price"])
 return grade

func unit_value(key: String,row: Dictionary) -> int:
 return maxi(1,roundi(farm.unit_price(key)*(_fish_multiplier(row) if key=="fish" else multiplier(row))))

func value(key: String,rows: Array) -> int:
 var n:=0
 for row in rows:n+=unit_value(key,row)*int(row["qty"])
 return n
func all_value() -> int:
 reconcile();var n:=0
 for key in farm.inventory_lots:n+=value(key,farm.inventory_lots[key])
 return n
func note(key: String) -> String:
 reconcile();var parts: Array[String]=[]
 var groups: Dictionary={}
 for row in farm.inventory_lots.get(key,[]):
  var label="★".repeat(int(row["stars"]))
  if key=="fish" and row.has("species"):label=Fish.SPECIES[row["species"]]["name"]+" "+label
  if row.get("variant","plain")!="plain":label+=" 异色"
  if row.get("giant",false):label+=" 巨果"
  groups[label]=int(groups.get(label,0))+int(row["qty"])
 for label in groups:
  if key=="fish" and parts.size()>=4:
   parts.append("另有 %d 类"%(groups.size()-parts.size()))
   break
  parts.append(label+" ×%d"%groups[label])
 return " · ".join(parts)

