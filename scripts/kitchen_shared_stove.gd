extends RefCounted
## Visual-only layer shared by the three wok activities. No dish, inventory, score or input writes.
const MEAL = preload("res://assets/ui/crayon/shared_stove/common_skillet_vegetables.png")
const CARROT = preload("res://assets/ui/crayon/shared_stove/toss_carrot.png")
const LEAF = preload("res://assets/ui/crayon/shared_stove/toss_leaf.png")
const MUSHROOM = preload("res://assets/ui/crayon/shared_stove/toss_mushroom.png")
const PIECES = [CARROT, LEAF, MUSHROOM]
const SALT_SHAKER = preload("res://assets/ui/crayon/shared_stove/salt_shaker_crayon.png")
const PALM_FAN = preload("res://assets/ui/crayon/shared_stove/palm_fan_crayon.png")
const PAN = Vector2(450,253)
const PORTS = [Vector2(264,326),Vector2(277,348),Vector2(324,381),Vector2(570,380),Vector2(608,351),Vector2(624,328)]
# The actual inner pan on the scene is centered at (450,246). Every band and moving accent
# stays inside conservative inner-rim ellipse radii (183,148), with free margin for the brass edge.
const FOOD_CENTER = Vector2(450,246)
const BANDS = [Vector4(0,-77,228,PI-.17),Vector4(-6,-30,309,.16),Vector4(5,32,305,PI+.08),Vector4(3,78,219,-.23)]
const EDGE = [Vector4(-122,-24,55,-.95),Vector4(117,-30,55,.60),Vector4(-108,53,52,1.27),Vector4(104,64,48,-1.30),Vector4(-26,-101,54,-.48),Vector4(12,98,46,.54)]
const EDGE_TYPES = [0,1,2,0,2,1]
const TOSSED = [Vector4(-72,1,54,1.1),Vector4(35,-25,52,-.60),Vector4(58,27,55,-.34),Vector4(-20,45,50,2.30)]
const TOSS_TYPES = [1,2,0,2]
const OIL = Color("dcaa5352")

static func _sprite(c:Control, tex:Texture2D, at:Vector2, width:float, angle:float, tint:=Color.WHITE) -> void:
 var scale_xy:Vector2=tex.get_size()*width/maxf(1.,tex.get_width())
 c.draw_set_transform(at,angle)
 c.draw_texture_rect(tex,Rect2(-scale_xy*.5,scale_xy),false,tint)
 c.draw_set_transform(Vector2.ZERO)

static func _ellipse(c:Control,at:Vector2,radius:Vector2,col:Color) -> void:
 c.draw_set_transform(at,0.,radius)
 c.draw_circle(Vector2.ZERO,1.,col,true,-1,true)
 c.draw_set_transform(Vector2.ZERO)

static func _shape(c:Control, source:Array, fill:Color, stroke:Color, border:float) -> void:
 var pts:=PackedVector2Array(source)
 c.draw_colored_polygon(pts,fill)
 if border>0.:
  pts.append(pts[0])
  c.draw_polyline(pts,stroke,border,true)

static func _glow(c:Control, time:float, heat:float) -> void:
 # Exposed hot spots BETWEEN the pan rim and stone blocks (not on the food).
 for j in PORTS.size():
  var p:Vector2=PORTS[j]
  var a:float=sin(time*7.+j*2.5)
  var pulse:float=.55+.2*sin(time*9.+j)+heat*.42
  var inward:Vector2=(PAN-p).normalized()
  var tangent:Vector2=inward.orthogonal()
  var w:float=(4.+4.*heat)*pulse
  var h:float=3.+(6.+2.*a)*heat
  c.draw_circle(p,3.+5.*heat,Color(1.,.49,.10,.08+.15*heat),true,-1,true)
  _shape(c,[p-tangent*w,p-tangent*w*.6+inward*h*.70,p+inward*h+tangent*a*1.4,p+tangent*w*.34+inward*h*.44,p+tangent*w,p-inward*2.],Color(1.,.43+.14*heat,.08,.42+.52*heat),Color.TRANSPARENT,0.)
  c.draw_line(p-tangent*w*.43,p+tangent*w*.43+inward*2.,Color(1.,.85,.35,.5+.37*heat),1.7,true)

static func _steam(c:Control,t:float,heat:float) -> void:
 for j in 4:
  var f:=fposmod(t*(.33+.19*heat)+j*.249,1.)
  var edge:=sin(f*PI)
  var x:float=PAN.x-75.+j*45.+sin(t*.9+j)*5.
  var y:float=PAN.y-18.-f*(47.+31.*heat)
  var pts:=PackedVector2Array()
  for i in 8:
   var u:=i/7.
   pts.append(Vector2(x+sin(u*5.2+f*3.+j)*4.6+u*6.,y-u*(15.+5.*heat)))
  c.draw_polyline(pts,Color(.98,.93,.78,edge*(.11+.25*heat)),1.8+heat*1.15,true)

static func _food(c:Control,k:String,t:float,heat:float,phase:float,success:bool,contact:bool,dir:Vector2) -> void:
 var pulse:=sin(phase*PI) if contact else 0.
 var toss:=pulse if k=="flip" and success else 0.
 var nudge:=pulse*.14 if k=="flip" and not success else 0.
 var salt:=pulse if k=="salt" and success else 0.
 # The full-pantry mound follows the round wok, rather than fitting a long, narrow sprite.
 # Back/middle/front bands have different sizes, silhouettes, and orientations. The pan remains fixed.
 var motion:=dir*(4.*toss+1.5*nudge)+Vector2(0,-2.*toss+1.5*salt)
 _ellipse(c,FOOD_CENTER+Vector2(0,8),Vector2(156,102),Color("39271648"))
 for j in 20:
  var a:=j*2.39996+.17
  var pos:=FOOD_CENTER+Vector2(cos(a)*(139.+8.*sin(j)),sin(a)*(95.+3.*cos(j)))
  var f:=fposmod(t*(.55+heat*.65)+j*.249,1.)
  if f<.68:
   var alpha:=sin(f/.68*PI)*(.14+.24*heat)
   c.draw_arc(pos,.9+f*(2.8+heat),.34,5.6,12,Color(.99,.81,.47,alpha),1.1,true)
 for j in 4:
  var band:Vector4=BANDS[j]
  var stagger:=sin(t*2.6+j*1.9)*heat*.60
  var offset:=Vector2(band.x,band.y)+motion*(.65+j*.12)+Vector2(stagger,-salt*.65*(j%2))
  var tilt:float=band.w+dir.x*toss*.020*(j%2*2.-1.)
  _sprite(c,MEAL,FOOD_CENTER+offset,band.z,tilt,Color.WHITE)
 # Edge vegetables break up the main bands and create an irregular natural silhouette.
 for j in EDGE.size():
  var piece:Vector4=EDGE[j]
  var resting:=Vector2(piece.x,piece.y)+motion*.55+Vector2(sin(t*2.7+j)*heat*.75,-salt*(.4+j%3*.70))
  _sprite(c,PIECES[EDGE_TYPES[j]],FOOD_CENTER+resting,piece.z,piece.w+.015*sin(t*1.4+j))
 # Only these central pieces are lifted; the whole pile remains within the inner rim.
 # Staggered, direction-dependent arcs prevent identical trajectories and no edge piece flies out of the pan.
 for j in TOSSED.size():
  var piece:Vector4=TOSSED[j]
  var st:=clampf((phase-.055*j)/(1.-.055*j),0.,1.)
  var arc:=sin(PI*st) if k=="flip" and success and contact else 0.
  var local:=Vector2(piece.x,piece.y)
  var push:=dir*arc*(23.+j*5.5)+Vector2((j-1.5)*4.*arc,-arc*(18.+5.*j))
  var settle:=Vector2(sin(t*4.+j)*heat*.65,-salt*(1.5+j*.65))
  var pos:=FOOD_CENTER+local+push+settle
  if arc>.08:_ellipse(c,FOOD_CENTER+local+dir*arc*10.+Vector2(0,6),Vector2(11.+j*1.5,3.+j*.6),Color(0.16,0.11,0.08,.33*(1.-arc*.55)))
  _sprite(c,PIECES[TOSS_TYPES[j]],pos,piece.z,piece.w+arc*(.45+.25*j)*(-1. if j%2==1 else 1.))

static func _cruet(c:Control,at:Vector2,angle:float) -> void:
 # The source is transparent art and the pivot is the cap's visible outlet.
 # Salt particle path starts at this same world position.
 var extent:Vector2=SALT_SHAKER.get_size()*70./SALT_SHAKER.get_width()
 c.draw_set_transform(at,angle)
 c.draw_texture_rect(SALT_SHAKER,Rect2(-extent*Vector2(.98,.48),extent),false)
 c.draw_set_transform(Vector2.ZERO)
static func _salt(c:Control,t:float,phase:float,contact:bool,success:bool) -> void:
 var active:=sin(PI*phase) if contact else 0.
 var at:=Vector2(369,175)+Vector2(sin(phase*TAU*2.5)*5.,-sin(phase*TAU*2.)*3.)*active
 var tilt:=.38+.055*sin(t*1.6)+active*(.22+.14*sin(phase*TAU*2.5))
 _cruet(c,at,tilt)
 if not contact:return
 var land:=PAN+(Vector2.ZERO if success else Vector2(-83,-4))
 for j in (21 if success else 7):
  var lag:float=fmod(j*.179,1.)*.31
  var u:=clampf((phase-lag)/(.62+fmod(j*.111,1.)*.06),0.,1.)
  if u<=0. or u>=1.:continue
  var endp:=land+Vector2(sin(j*2.39996)*33.,cos(j*2.39996)*16.)
  var pos:=at.lerp(endp,u)+Vector2(sin(j*3.1)*5.*sin(PI*u),-sin(PI*u)*10.)
  var col:=Color("f9e8bf") if j%4==0 else Color("fff9e0")
  c.draw_line(pos-Vector2(.5,1.2),pos+Vector2(.7,.8),Color("745a49"),2.6,true)
  c.draw_line(pos-Vector2(.4,1.6),pos+Vector2(.6,.3),col,1.9,true)

static func _draught(c:Control,t:float,held:bool) -> void:
 if not held:return
 for j in 3:
  var f:=fposmod(t*2.6+j*.32,1.)
  var at:=Vector2(688,307+j*8)-Vector2(36.*f,2.*f)
  var line:=PackedVector2Array([at,at+Vector2(-7,-1),at+Vector2(-15,1),at+Vector2(-21,3)])
  c.draw_polyline(line,Color(.90,.93,.77,.45*sin(f*PI)),1.7,true)

static func draw_underlay(c:Control,k:String,t:float,phase:float,success:bool,contact:bool,dir:Vector2,heat_value:float) -> void:
 var thermal:=clampf(heat_value,0.,1.) if k=="heat" else .49
 _glow(c,t,thermal)
 _food(c,k,t,thermal,phase,success,contact,dir)
 _steam(c,t,thermal)

static func draw_salt_tool(c:Control,t:float,phase:float,contact:bool,success:bool) -> void:
 _salt(c,t,phase,contact,success)
static func draw_air(c:Control,t:float,held:bool) -> void:
 _draught(c,t,held)
