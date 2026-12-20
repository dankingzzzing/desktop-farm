extends RefCounted
# A plated portion, not a bonus ingredient. Keep one coloured mesh and one
# draw call per visible portion. The chamber and the plate build the same shape.
const Worktop:=preload("res://scripts/cooking_worktop.gd")
const COLORS:={"strawberry":"bb304d","starberry":"5d4892","tomato":"e75932","carrot":"e99039","pumpkin":"efad4e","moonpumpkin":"c2a3d2"}

static func stage(progress:float)->int:
 return 2 if progress>=.80 else (1 if progress>=.34 else 0)

static func family(item:String)->String:
 if item in ["strawberry","starberry"]:return "preserve"
 return "crushed" if item=="tomato" else "mash"

# Several low swept rings make a smooth spoonful; a coarse mortar instead
# leaves separate uneven cut faces, peel and angular lumps.
static func dollop(t:Worktop,s:SurfaceTool,at:Vector3,r:Vector2,h:float,c:Color,angle:float,points:int,lobes:int)->void:
 var ring:=t.food_ring(at,r*.67,points,.042,lobes,angle)
 t._band(s,t.food_ring(at,Vector2.ZERO,points),ring,c.darkened(.17))
 for row:Vector3 in [Vector3(.95,.12,0),Vector3(1.,.34,.02),Vector3(.78,.74,.08),Vector3(.39,.97,.14),Vector3(0.,1.,.19)]:
  var p:=at+Vector3(row.z*r.x,h*row.y,-row.z*r.y)
  var next:=t.food_ring(p,r*row.x,points,.06,lobes,angle)
  t._band(s,ring,next,c.lightened(row.y*.12))
  ring=next

static func make(table:Worktop,id:String,phase:int)->Node3D:
 var group:=table.holder(Vector3.ZERO)
 group.name="PestlePortion"
 group.set_meta("produce",id)
 group.set_meta("grind_stage",phase)
 var s:=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 var tint:=Color(COLORS[id])
 var kind:=family(id)
 var juice:=kind!="mash"
 if phase==1:
  for i in 5:
   var a:=i*2.4+.3
   var p:=Vector3(cos(a),0.,sin(a)*.8)*(.07+.047*i)
   var r:=Vector2(.138,.114) if juice else Vector2(.112,.131)
   dollop(table,s,p,r,.11+(i%3)*.027,tint.lightened(.033*i),a,8 if juice else 5,3)
   if juice:
    table.food_dot(s,p+Vector3.UP*(.113+(i%3)*.027),Vector2(.020,.012),Color("f5cd9c"),a,.003)
 else:
  if kind=="mash":
   # Three elongated overlapping ridges with a changing taper.
   for i in 3:
    var p:=Vector3((i-1)*.108,0.,.025*abs(i-1))
    dollop(table,s,p,Vector2(.126,.256-i*.018),.151-.026*abs(i-1),tint.lightened(i*.043),-.24,22,3)
  else:
   # Berry preserve sits higher and seed-speckled; tomato spreads in a
   # flatter, wider pool punctuated by two bent strips of skin.
   var tomato:=kind=="crushed"
   var h:=.075 if tomato else .121
   dollop(table,s,Vector3.ZERO,Vector2(.351,.237) if tomato else Vector2(.286,.237),h,tint,.31,32,5)
   for i in (2 if tomato else 7):
    var a:=i*2.41+.74
    var p:=Vector3(cos(a)*.128,h*.97,sin(a)*.102)
    table.food_dot(s,p,Vector2(.087,.017) if tomato else Vector2(.014,.009),
     tint.darkened(.24) if tomato else Color("f0c688"),a,.004)
 table._finish_craft(group,s,.36 if juice else .67)
 return group
