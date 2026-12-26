extends RefCounted
## One display vocabulary for two independent kinds of development.
## This never grants land, charges money or changes a saved field.
const Layout=preload("res://scripts/ranch_layout.gd")
const Buildings=preload("res://scripts/homestead_buildings.gd")

static func open_beds(farm: Node,section: int)->int:
 var count:=0
 for index in Layout.field_plots(section):
  if farm.construction.plot_open(index):count+=1
 return count

static func total_beds(farm: Node)->int:
 var count:=0
 for section in Layout.FIELD_SECTIONS.size():count+=open_beds(farm,section)
 return count

static func canal_capacity(tier: int)->int:
 # Exact scope of homestead_operations.irrigate, not of purchased pumps.
 return 12 if tier>=3 else 6 if tier==2 else 0

static func opening_caption(tier: int)->String:
 var beds:int=Buildings.FIELD_COUNTS[clampi(tier,0,Buildings.FIELD_COUNTS.size()-1)]
 var canal:=canal_capacity(tier)
 return "原菜园 %d 畦 · 单闸最多补浇 %d 畦"%[beds,canal] if canal>0 else "原菜园 %d 畦 · 手动浇水"%beds

static func opening_change(tier: int)->String:
 var next:=mini(tier+1,Buildings.FIELD_COUNTS.size()-1)
 var before:int=Buildings.FIELD_COUNTS[tier]
 var after:int=Buildings.FIELD_COUNTS[next]
 var old_canal:=canal_capacity(tier)
 var new_canal:=canal_capacity(next)
 var parts:=PackedStringArray()
 if after!=before:parts.append("土地 %d→%d 畦（+%d）"%[before,after,after-before])
 else:parts.append("土地仍为 %d 畦"%before)
 if old_canal!=new_canal:parts.append("单闸补浇 %d→%d 畦"%[old_canal,new_canal])
 if new_canal==old_canal and new_canal>0:parts.append("单闸最多补浇 %d 畦"%new_canal)
 return " · ".join(parts)

static func title(level: int,choice: String)->String:
 match level:
  0:return "未开垦"
  1:return "手作田"
  2:return "蓄水田"
  3:return "精品田" if choice=="quality" else "育种田"
  4:return "沃土田"
  5:return "晶埂田"
 return ""

static func effects(level: int,choice: String)->String:
 var parts:=PackedStringArray()
 if level>=2:parts.append("一次储水补浇")
 if level>=3:parts.append("湿润洁净作物更易获高星" if choice=="quality" else "巨果模式概率 +3 个百分点")
 if level>=4:parts.append("后续播种生长速度 +20%")
 if level>=5:parts.append("后续元素播种每畦多收 1 份")
 return " · ".join(parts) if not parts.is_empty() else "人工播种、浇水、收获"
