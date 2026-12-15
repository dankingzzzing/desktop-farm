extends RefCounted

# Extends the warehouse's existing mesh batch, not the footprint or pickup target.
# +Z faces the path. The raised flask reads even when the door is seen at an angle.
const EDGE="HatchWalnut"
const DARK=Color("543927")
const LIP="HatchOakLip"
const OAK=Color("cf9154")
const METAL="HatchBrass"
const BRASS=Color("efbd64")
const ENAMEL="HatchEnamel"
const PETROL=Color("246968")
const GLASS="HatchPorcelain"
const IVORY=Color("fff0bc")

static func build(craft: RefCounted) -> void:
 for side in [-1.,1.]:
  craft.rounded_box(Vector3(side*.362,0,.079),Vector3(.067,1.047,.121),.011,EDGE,DARK)
  craft.box(Vector3(side*.345,0,.144),Vector3(.013,1.006,.012),LIP,OAK)
  craft.rounded_box(Vector3(0,side*.5,.084),Vector3(.783,.083,.125),.01,LIP,OAK)
  craft.box(Vector3(0,side*.465,.147),Vector3(.693,.013,.014),EDGE,DARK)
  # A nested hinge pin with two ferrules, seated on the existing cross straps.
  var pin:=Vector3(-.324,.30*side,.14)
  craft.rod(pin-Vector3.UP*.077,pin+Vector3.UP*.077,.025,METAL,BRASS)
  for cap in [-1.,1.]:
   craft.rod(pin+Vector3.UP*.044*cap,pin+Vector3.UP*.064*cap,.032,EDGE,DARK)
  for x in [-.24,.24]:
   var stud:=Vector3(x,side*.30,.134)
   craft.rod(stud,stud+Vector3.BACK*.022,.026,METAL,BRASS,.019)
   craft.box(stud+Vector3.BACK*.022,Vector3(.026,.004,.003),EDGE,DARK)
  craft.box(Vector3(0,side*.276,.125),Vector3(.56,.008,.008),METAL,BRASS)
 for i in 4:
  var x: float=(float(i)-1.5)*.142
  craft.box(Vector3(x,0,.098),Vector3(.009,.925,.006),EDGE,DARK)
  craft.box(Vector3(x+.009,0,.098),Vector3(.006,.925,.005),LIP,OAK)
 # Two interlocking brass feet give the pull clearance from the lock plate.
 var handle:=Vector3(.19,-.045,.214)
 craft.rounded_box(Vector3(.19,-.045,.173),Vector3(.148,.21,.029),.01,ENAMEL,PETROL)
 for side in [-1.,1.]:
  var boss: Vector3=handle+Vector3.UP*side*.067
  craft.rod(boss-Vector3.BACK*.03,boss,.032,METAL,BRASS,.017,10)
  craft.egg(boss,Vector3.ONE*.042,METAL,BRASS,Basis.IDENTITY,8)
 craft.rod(handle-Vector3.UP*.067,handle+Vector3.UP*.067,.016,METAL,BRASS)
 _flask_badge(craft)

static func _flask_badge(craft: RefCounted) -> void:
 var hub:=Vector3(-.092,.022,.101)
 craft.rod(hub,hub+Vector3.BACK*.025,.207,EDGE,DARK,.203,32)
 craft.rod(hub+Vector3.BACK*.024,hub+Vector3.BACK*.049,.197,METAL,BRASS,.185,32)
 craft.rod(hub+Vector3.BACK*.048,hub+Vector3.BACK*.057,.161,ENAMEL,PETROL,-1.,32)
 for i in 8:
  var a:=TAU*(i+.5)/8.
  var stud:=hub+Vector3(.173*cos(a),.173*sin(a),.049)
  craft.rod(stud,stud+Vector3.BACK*.007,.0085,EDGE,DARK)
 var center:=hub+Vector3.BACK*.064
 var outline:=PackedVector2Array([Vector2(-.045,.095),Vector2(-.027,.095),Vector2(-.027,.024),Vector2(-.089,-.072),Vector2(-.08,-.086),Vector2(.08,-.086),Vector2(.089,-.072),Vector2(.027,.024),Vector2(.027,.095),Vector2(.045,.095)])
 for i in outline.size()-1:
  var a: Vector2=outline[i]
  var b: Vector2=outline[i+1]
  craft.rod(center+Vector3(a.x,a.y,0),center+Vector3(b.x,b.y,0),.011,GLASS,IVORY)
 craft.rod(center+Vector3(-.026,.095,0),center+Vector3(.026,.095,0),.011,GLASS,IVORY)
 craft.rod(center+Vector3(0,-.064,0),center+Vector3(0,-.031,0),.061,METAL,BRASS,.036,12)
 for p in [Vector2(.009,-.009),Vector2(-.008,.031),Vector2(.064,.068)]:
  craft.egg(center+Vector3(p.x,p.y,0),Vector3.ONE*.021,METAL,BRASS,Basis.IDENTITY,8)
