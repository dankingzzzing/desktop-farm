extends RefCounted
## User-requested removal of the old south T-junction's paid 4x6 cobble.
## Only loaded saves reach retire(). The receipt rides the same atomic save as
## both the updated roads and the refund; no separate filesystem writes.
const KEY := "j18_south_cobble_retired"
const COST := 3
const COUNT := 24

static func mark_new(progress:Dictionary)->void:
 progress[KEY]="new"

static func retire(progress:Dictionary)->int:
 if progress.has(KEY):return 0
 var yard:Variant=progress.get("yard")
 if not yard is Dictionary or not yard.get("roads") is Array:
  progress[KEY]="not_matched";return 0
 var rows:Array=yard.roads
 var target:Dictionary={}
 var retained:Array=[]
 for row in rows:
  if not row is Array or row.size()!=3:
   progress[KEY]="not_matched";return 0
  var x:Variant=row[0];var z:Variant=row[1]
  if not (x is float or x is int) or not (z is float or z is int) or not is_finite(float(x)) or not is_finite(float(z)) or x!=floorf(float(x)) or z!=floorf(float(z)):
   progress[KEY]="not_matched";return 0
  var in_patch:bool=x>=-4 and x<=-1 and z>=16 and z<=21
  if in_patch:
   var cell:=Vector2i(int(x),int(z))
   if row[2]!="cobble" or target.has(cell):
    progress[KEY]="not_matched";return 0
   target[cell]=true
  else:
   # If the original island is extended with cobble, preserve it wholesale.
   var along_x:bool=(x==-5 or x==0) and z>=16 and z<=21
   var along_z:bool=(z==15 or z==22) and x>=-4 and x<=-1
   if row[2]=="cobble" and (along_x or along_z):
    progress[KEY]="not_matched";return 0
   retained.append(row)
 if target.size()!=COUNT:
  progress[KEY]="not_matched";return 0
 yard.roads=retained
 progress[KEY]="retired"
 # Existing FarmYard.quote("") credits the full tile material price (3).
 return COUNT*COST
