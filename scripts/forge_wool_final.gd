extends RefCounted
## Wool as living landscape, not ornaments on a steel sword. Local front = +Z.
const CREAM := Color("dcbda6")
const BLUSH := Color("c49a9d")
const SHADE := Color("947a90")
const LIGHT := Color("efcfb0")
const DARK := Color("281f35")
const TEAL := Color("258485")
const GOLD := Color("b67b3d")

class TurningWorld extends Node3D:
 func _process(delta:float) -> void:
  rotation.y += delta*.22

class Clay:
 var pts := PackedVector3Array()
 var cols := PackedColorArray()
 var norms := PackedVector3Array()
 func tri(a:Vector3,b:Vector3,c:Vector3,col:Color,hint:Vector3) -> void:
  var n:Vector3=(c-a).cross(b-a)
  if n.length_squared()<0.000000000001:return
  if n.dot(hint)<0.:
   var swap:=b
   b=c
   c=swap
   n=-n
  n=n.normalized()
  for v:Vector3 in [a,b,c]:
   pts.append(v)
   cols.append(col)
   norms.append(n)
 func send(parent:Node3D,tag:String,glow:float=0.) -> void:
  if pts.is_empty():return
  var ar:Array=[]
  ar.resize(Mesh.ARRAY_MAX)
  ar[Mesh.ARRAY_VERTEX]=pts
  ar[Mesh.ARRAY_NORMAL]=norms
  ar[Mesh.ARRAY_COLOR]=cols
  var mesh:=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
  var m:=StandardMaterial3D.new()
  m.vertex_color_use_as_albedo=true
  m.vertex_color_is_srgb=true
  m.roughness=.92
  m.metallic_specular=.18
  if glow>0:
   m.emission_enabled=true
   m.emission=Color("ffa420")
   m.emission_energy_multiplier=glow
  var inst:=MeshInstance3D.new()
  inst.name=tag
  inst.mesh=mesh
  inst.material_override=m
  parent.add_child(inst)
 func loft(path:Array, widths:Array, tone:Color,depth:float=.82,facets:int=7,steps:int=3,flute:float=0.) -> void:
  var line:Array[Vector3]=[]
  var radii:Array[float]=[]
  for i in range(path.size()-1):
   var a:Vector3=path[maxi(0,i-1)]
   var b:Vector3=path[i]
   var c:Vector3=path[i+1]
   var d:Vector3=path[mini(i+2,path.size()-1)]
   for k in steps:
    var t:=float(k)/steps
    line.append(b.cubic_interpolate(c,a,d,t))
    radii.append(lerpf(float(widths[i]),float(widths[i+1]),t))
  line.append(path[-1])
  radii.append(widths[-1])
  var rows:Array=[]
  for i in line.size():
   var tangent=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
   var side:Vector3=tangent.cross(Vector3(0,0,1))
   if side.length_squared()<.001:side=tangent.cross(Vector3(1,0,0))
   side=side.normalized()
   var top:Vector3=side.cross(tangent).normalized()
   var row:=PackedVector3Array()
   var r:float=radii[i]*(1.+flute*sin(i*1.87))
   for j in facets:
    var angle:=TAU*j/facets+.12
    row.append(line[i]+side*r*cos(angle)+top*depth*r*sin(angle))
   rows.append(row)
  for i in range(line.size()-1):
   for j in facets:
    var k:=(j+1)%facets
    var a:Vector3=rows[i][j]
    var b:Vector3=rows[i+1][j]
    var c:Vector3=rows[i+1][k]
    var d:Vector3=rows[i][k]
    var h:Vector3=(a+b+c+d)*.25-(line[i]+line[i+1])*.5
    var tint:=tone.darkened(.026*(1.+sin(i*.84+j*1.57))+.030*(1.+cos(j*2.9)))
    tri(a,b,c,tint,h)
    tri(a,c,d,tint,h)
  for j in facets:
   var k:=(j+1)%facets
   tri(line[0],rows[0][j],rows[0][k],tone,line[0]-line[1])
   tri(line[-1],rows[-1][j],rows[-1][k],tone,line[-1]-line[-2])
 func orb(p:Vector3,rad:Vector3,tone:Color,seg:int=13,rings:int=7) -> void:
  var rows:Array=[]
  for i in range(rings+1):
   var row:=PackedVector3Array()
   var lat:float=PI*i/rings-PI*.5
   for j in seg:
    var lon:float=TAU*(j+.22*(i%2))/seg
    row.append(p+rad*Vector3(cos(lat)*cos(lon),sin(lat),cos(lat)*sin(lon)))
   rows.append(row)
  for i in rings:
   for j in seg:
    var k:=(j+1)%seg
    var a:Vector3=rows[i][j]
    var b:Vector3=rows[i+1][j]
    var c:Vector3=rows[i+1][k]
    var d:Vector3=rows[i][k]
    var tint:=tone.darkened(.039*(1.+sin(i*6.7+j*8.5)))
    tri(a,b,c,tint,(a+b+c)/3.-p)
    tri(a,c,d,tint,(a+c+d)/3.-p)

static func v(x:float,y:float,z:float)->Vector3:return Vector3(x,y,z)
static func build(parent:Node3D,form:int)->void:
 if form==6:_pasture(parent)
 elif form==7:_ram(parent)

static func _eyes(parent:Node3D,x:float,y:float,z:float,s:float)->void:
 var g:=Clay.new()
 for dir:float in [-1.,1.]:
  var p:=Vector3(x,y,z)
  var a:=p+v(.027*dir,-.035,.0)*s
  var b:=p+v(.232*dir,.055,-.02)*s
  var c:=p+v(.152*dir,-.047,.008)*s
  var d:=p+v(.091*dir,-.060,.013)*s
  g.tri(a,b,c,Color("ffb018"),Vector3.BACK)
  g.tri(a,c,d,Color("ffce31"),Vector3.BACK)
 g.send(parent,"WoolAmberGaze",.72)

static func _pasture(parent:Node3D)->void:
 var wool:=Clay.new()
 var soil:=Clay.new()
 var town:=Clay.new()
 var house:=Clay.new()
 # A rolled meadow: read the turf *between* turns, not as an applique on the wool.
 wool.orb(v(.04,.84,-.13),v(.48,.46,.26),SHADE)
 wool.orb(v(-.035,1.02,.066),v(.40,.23,.218),DARK)
 _eyes(parent,-.045,1.06,.301,.89)
 wool.loft([v(-.48,.86,.012),v(-.40,1.13,.07),v(-.15,1.29,.07),v(.18,1.30,.045),v(.37,1.18,.05),v(.40,1.10,.045)],[.022,.119,.16,.145,.090,.008],BLUSH)
 wool.loft([v(-.54,.95,.09),v(-.37,1.17,.17),v(-.11,1.22,.18),v(.14,1.29,.10),v(.33,1.28,.082),v(.40,1.20,.084)],[.009,.13,.14,.113,.073,.012],CREAM)
 wool.loft([v(-.52,.87,.10),v(-.29,1.04,.22),v(-.11,1.117,.238),v(.16,1.16,.14),v(.38,1.22,.07),v(.46,1.33,.02)],[.012,.088,.072,.084,.06,.004],LIGHT,.82)
 wool.loft([v(-.28,1.21,-.01),v(-.46,1.33,-.01),v(-.56,1.23,.01),v(-.54,1.13,.016),v(-.48,1.15,.023)],[.07,.06,.05,.03,.006],BLUSH)
 wool.loft([v(.04,.007,-.025),v(.07,.16,-.02),v(.22,.37,-.10),v(.32,.61,-.14)],[.025,.133,.23,.215],BLUSH)
 # Central grassy roll with generous lip and ridged wool in a true spiral.
 var center:=v(.28,.58,.072)
 soil.orb(center,v(.425,.475,.25),Color("627522"),19,10)
 var path:Array=[]
 var widths:Array=[]
 for i in range(39):
  var t:=i/38.
  var a:=PI*.62-t*TAU*1.87
  var r:=lerpf(.467,.018,t)
  path.append(center+v(cos(a)*r*.91,sin(a)*r,.285+.054*t))
  widths.append(lerpf(.077,.019,t))
 wool.loft(path,widths,CREAM,.74,7,2)
 var outer:Array=[]
 for i in range(21):
  var a:=lerpf(-PI*.55,PI*.68,i/20.)
  outer.append(center+v(.421*cos(a),.486*sin(a),.015))
 var thick:Array=[]
 for i in outer.size():thick.append(.091)
 wool.loft(outer,thick,BLUSH,1.,8,2)
 # Broad ribbon under the unrolled landscape, curling up toward main roll.
 wool.loft([v(-.725,.225,.22),v(-.66,.29,.23),v(-.45,.259,.23),v(-.22,.234,.23),v(.005,.284,.22),v(.153,.48,.242),v(.224,.705,.26),v(.384,.894,.234),v(.58,.96,.09)],[.012,.055,.055,.064,.080,.098,.095,.091,.013],LIGHT,1.22)
 wool.loft([v(-.61,.56,-.045),v(-.735,.63,-.04),v(-.72,.74,-.03),v(-.62,.76,-.02),v(-.45,.81,-.03),v(-.31,.94,-.06)],[.009,.035,.028,.026,.052,.086],BLUSH)
 wool.loft([v(-.48,.71,-.05),v(-.29,.777,.08),v(-.01,.865,.18),v(.27,.991,.17),v(.49,1.036,.12),v(.60,.997,.08)],[.017,.079,.100,.078,.063,.010],CREAM)
 wool.loft([v(-.06,.827,.24),v(.10,.909,.272),v(.29,.970,.255),v(.47,.991,.20),v(.566,.981,.118)],[.012,.025,.030,.028,.009],TEAL,.85,6,3,.045)
 # Wavy terrace top, raised toward the spiral; front edge has genuine thickness.
 var front:Array=[]
 var back:Array=[]
 for i in range(12):
  var t:=float(i)/11.
  var x:=lerpf(-.682,.19,t)
  var y:=.307+.02*cos(t*4.4)+.103*pow(t,2)
  front.append(v(x,y,.25-.074*t))
  back.append(v(x+.04,y+.086,.024))
 for i in range(11):
  var a:Vector3=front[i]
  var b:Vector3=front[i+1]
  var c:Vector3=back[i+1]
  var d:Vector3=back[i]
  var grass:=Color("859c39").darkened(.048*(i%3))
  soil.tri(a,b,c,grass,Vector3.UP)
  soil.tri(a,c,d,grass,Vector3.UP)
  soil.tri(a,b,b-v(0,.055,0),Color("80603f"),Vector3.BACK)
  soil.tri(a,b-v(0,.055,0),a-v(0,.055,0),Color("98764a"),Vector3.BACK)
 # Cottage with sloped asymmetric roof, framed door and actual front gable.
 var p:=v(-.275,.386,.104)
 var fr:=v(0,0,.071)
 var bk:=v(0,0,-.058)
 var run:=.119
 var h:=.130
 for face:Vector3 in [fr,bk]:
  var normal:=Vector3.BACK if face==fr else Vector3.FORWARD
  house.tri(face-v(run,0,0),face+v(run,0,0),face+v(run,h,0),Color("e3ba87"),normal)
  house.tri(face-v(run,0,0),face+v(run,h,0),face+v(-run,h,0),Color("d7aa7a"),normal)
  house.tri(face+v(-run,h,0),face+v(0,h+.084,0),face+v(run,h,0),Color("e7be8b"),normal)
 for s:float in [-1.,1.]:
  var e:=v(s*(run+.026),h-.012,0)
  var ridge:=v(0,h+.089,0)
  var a:=fr+e+v(0,0,.025)
  var b:=bk+e-v(0,0,.024)
  var c:=bk+ridge-v(0,0,.024)
  var d:=fr+ridge+v(0,0,.025)
  house.tri(a,b,c,Color("994729"),v(s,1,0))
  house.tri(a,c,d,Color("a95632"),v(s,1,0))
  house.tri(fr+v(s*run,0,0),bk+v(s*run,0,0),bk+v(s*run,h,0),Color("ab805f"),v(s,0,0))
  house.tri(fr+v(s*run,0,0),bk+v(s*run,h,0),fr+v(s*run,h,0),Color("b98d67"),v(s,0,0))
  house.loft([fr+v(s*(run+.02),h-.01,.025),fr+v(0,h+.089,.025)],[.009,.009],Color("733c2e"),.8,5,1)
 house.loft([fr+v(-.023,.005,.003),fr+v(-.023,.083,.003)],[.024,.024],Color("644732"),.4,5,1)
 for sx in [-.072,.067]:
  house.orb(fr+v(sx,.083,.008),v(.019,.025,.004),Color("46707c"),7,4)
 house.loft([v(.064,.146,-.01),v(.064,.236,-.01)],[.019,.018],Color("8d654e"),.95,4,1)
 var cottage:=Node3D.new()
 cottage.name="RedRoofCottage"
 cottage.position=p
 cottage.rotation.y=-.34
 cottage.rotation.x=.23
 parent.add_child(cottage)
 house.send(cottage,"GabledCottage")
 for i in range(8):
  var t:=i/7.
  var post:=v(-.663+.76*t,.33+.064*t*t+.009*cos(t*4),.245-.038*t)
  town.loft([post,post+v(.002,.058+.009*sin(i*2.),0)],[.008,.007],Color("70472e"),1.,5,1)
  if i<7:
   var t2:float=(i+1)/7.
   var end:=v(-.663+.76*t2,.33+.064*t2*t2+.009*cos(t2*4),.245-.038*t2)
   town.loft([post+v(0,.038,0),end+v(0,.038,0)],[.006,.006],Color("99653d"),1.,5,1)
 for base:Vector3 in [v(-.526,.374,.068),v(.035,.412,.026)]:
  var amt:=1. if base.x<0 else .72
  town.loft([base,base+v(.006,.142,0)*amt],[.019*amt,.011*amt],Color("685031"),1.,7,2)
  for j in 4:
   var a:=TAU*j/3.
   var offset:=v(.049*cos(a),.125+.034*j,.031*sin(a))*amt
   town.orb(base+offset,v(.064,.066,.054)*amt,Color("7e9b32").lightened(.045*j),9,5)
 wool.send(parent,"RolledWoolMantle")
 soil.send(parent,"UnrolledGreenPasture")
 town.send(parent,"FencedShepherdCottage")

static func _ram(parent:Node3D)->void:
 # Stack from the horn roots to the swept mouth rim and finally the orbiting toy world.
 preload("res://scripts/forge_wool_ram_horns.gd").build(parent)
 preload("res://scripts/forge_wool_ram_face.gd").build(parent)
 preload("res://scripts/forge_wool_ram_globe.gd").build(parent)
