extends RefCounted
## Physical viewing station. Only the session is allowed to ask Farm to buy.
const Craft=preload("res://scripts/mesh_craft.gd")
const FONT=preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
const ACTIONS:=["Previous","Next","RotateLeft","RotateRight","Inspect","Lamp","Quote","Confirm","Exit"]
const CAPS:={"Previous":"上一块","Next":"下一块","RotateLeft":"左转","RotateRight":"右转","Inspect":"近观","Lamp":"斜光","Quote":"报价","Confirm":"长按购买","Exit":"离台"}
const CONTROL_HALF:=Vector3(.070,.027,.041)
const LIGHT_LAYER:=1 << 17
const SAMPLE_AT:=Vector3(0,.124,-.075)
const BRASS:=Color("b98e58")
const WALNUT:=Color("81563f")
const INNER:=Color("443e36")
const TEAL:=Color("54796e")
const DEEP:=Color("34554d")
const FELT:=Color("436356")
const PAPER:=Color("e8dbb4")

static func material(color:Color,roughness:float=.53)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=color
 m.roughness=roughness
 return m

static func _box(parent:Node3D,key:String,size:Vector3,at:Vector3,color:Color)->MeshInstance3D:
 var b:=BoxMesh.new();b.size=size
 var mesh:=MeshInstance3D.new();mesh.name=key;mesh.mesh=b
 mesh.material_override=material(color);mesh.position=at
 parent.add_child(mesh)
 return mesh

static func label(parent:Node3D,key:String,words:String,at:Vector3,font_size:int,pixel_size:float,tint:Color,lean:float=0.)->Label3D:
 var t:=Label3D.new()
 t.name=key;t.font=FONT;t.font_size=font_size;t.pixel_size=pixel_size
 t.text=words;t.modulate=tint;t.outline_size=0;t.position=at;t.rotation.x=lean
 parent.add_child(t)
 return t

static func _control(parent:Node3D,key:String,at:Vector3)->Node3D:
 var button:=Node3D.new()
 button.name=key;button.position=at
 parent.add_child(button)
 button.set_meta("half",CONTROL_HALF)
 _box(button,"Housing",Vector3(.134,.010,.073),Vector3(0.,-.003,0.),WALNUT)
 var color:=Color("61746b")
 if key=="Quote":color=Color("6d7568")
 if key=="Confirm":color=Color("8d6b42")
 var top:=_box(button,"Cap",Vector3(.128,.011,.066),Vector3(0.,.005,0.),color)
 label(top,"Glyph",CAPS[key],Vector3(0,.010,.013),22 if key=="Confirm" else 24,.00123,Color("fff4d7"),-1.10)
 return button

static func mount(parent:Node3D)->Node3D:
 var rig:=Node3D.new();rig.name="MarketIntakeRig";parent.add_child(rig)
 var c=Craft.new()
 c.box(Vector3(0,.025,.044),Vector3(.922,.050,.658),"Oak",WALNUT)
 c.box(Vector3(0,.051,-.063),Vector3(.878,.012,.411),"Enamel",TEAL)
 c.box(Vector3(0,.062,.257),Vector3(.894,.036,.201),"CounterControlRail",WALNUT)
 for x in [-.389,.389]:
  c.rod(Vector3(x,.044,-.256),Vector3(x,.044,.088),.020,"Brass",BRASS,-1.,8)
 # A real felt turntable and indexed brass edge. Sample origin is at felt top.
 var y:=SAMPLE_AT.y
 var z:=SAMPLE_AT.z
 c.rod(Vector3(0,.054,z),Vector3(0,.079,z),.220,"Enamel",DEEP,-1.,20)
 c.rod(Vector3(0,.080,z),Vector3(0,.090,z),.216,"Brass",BRASS,-1.,24)
 c.rod(Vector3(0,.091,z),Vector3(0,y,z),.205,"Felt",FELT,-1.,24)
 for i in 12:
  var a:=TAU*float(i)/12.
  var k:=Vector3(cos(a),0.,sin(a))
  var pin:=Vector3(0,.096,z)+k*.213
  c.rod(pin,pin+Vector3.UP*.006,.008 if i%3==0 else .005,"Brass",BRASS,-1.,5)
 # Brass articulated light. A real shadow-free spot adds local raking light,
 # exclusively to the current specimen; switching never changes its material.
 var l:=Vector3(.362,.385,-.181)
 c.rod(Vector3(.368,.061,-.209),Vector3(.368,.341,-.209),.015,"Brass",BRASS,-1.,8)
 c.rod(Vector3(.368,.341,-.209),l,.014,"Brass",BRASS,-1.,8)
 var target:=Vector3(0.,y+.104,z)
 var beam_dir:=l.direction_to(target)
 c.rod(l-.034*beam_dir,l+.024*beam_dir,.036,"Enamel",DEEP,.047,12)
 c.rod(l+.024*beam_dir,l+.027*beam_dir,.039,"Paper",PAPER,-1.,12)
 # Price card on a little permanent bracket, not a button or hidden fee.
 c.box(Vector3(-.302,.128,-.137),Vector3(.148,.15,.034),"Oak",WALNUT)
 c.box(Vector3(-.302,.130,-.117),Vector3(.136,.121,.009),"Paper",PAPER)
 # A draped grey-linen sweep curves out of the sample tray. Not a vertical
 # rectangular frame: station hardware and high-contrast labels stay secondary.
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var sections:=[Vector2(-.20,.059),Vector2(-.265,.068),Vector2(-.284,.093),
  Vector2(-.306,.145),Vector2(-.329,.250),Vector2(-.370,.332),Vector2(-.420,.371)]
 for j in sections.size()-1:
  var p:Vector2=sections[j];var q:Vector2=sections[j+1]
  var wa:=.400-float(j)*.004;var wb:=wa-.004
  var a:=Vector3(-wa,p.y,p.x);var b:=Vector3(wa,p.y,p.x)
  var d:=Vector3(wb,q.y,q.x);var e:=Vector3(-wb,q.y,q.x)
  var n:Vector3=(b-a).cross(d-a).normalized()
  for v:Vector3 in [a,d,b,a,e,d]:
   st.set_normal(n);st.add_vertex(v)
 c.add(st.commit(),Transform3D.IDENTITY,"LinenSweep",Color("bcb49b"))
 for side:float in [-1.,1.]:
  c.rod(Vector3(side*.294,.061,-.267),Vector3(side*.367,.357,-.423),.008,"Frame",WALNUT,-1.,7)
 c.rod(Vector3(-.380,.372,-.425),Vector3(.380,.372,-.425),.013,"Frame",WALNUT,-1.,8)
 c.mount(rig)
 label(rig,"PriceCard","",Vector3(-.302,.126,-.110),22,.00140,DEEP)
 var pivot:=Node3D.new();pivot.name="SamplePivot";pivot.position=SAMPLE_AT;rig.add_child(pivot)
 var lamp:=SpotLight3D.new()
 lamp.name="IntakeSideLight";lamp.position=l+beam_dir*.031
 lamp.basis=Basis.looking_at(beam_dir,Vector3.UP)
 lamp.light_color=Color("fff7e7");lamp.light_energy=.62;lamp.light_specular=.45
 lamp.shadow_enabled=false;lamp.spot_range=.62;lamp.spot_angle=28.
 lamp.light_cull_mask=LIGHT_LAYER;lamp.visible=false
 rig.add_child(lamp)
 var controls:Dictionary={}
 for i in 6:
  var a:String=ACTIONS[i]
  controls[a]=_control(rig,a,Vector3(-.383+float(i)*.153,.085,.195))
 for i in 3:
  var a:String=ACTIONS[6+i]
  controls[a]=_control(rig,a,Vector3(-.246+float(i)*.246,.085,.321))
 rig.set_meta("controls",controls)
 return rig

static func mount_entry(parent:Node3D,at:Vector3)->Node3D:
 var marker:=Node3D.new();marker.name="MarketIntakePhysicalEntry";marker.position=at;parent.add_child(marker)
 _box(marker,"Plaque",Vector3(.254,.112,.045),Vector3.ZERO,DEEP)
 _box(marker,"BrassFrame",Vector3(.221,.083,.010),Vector3(0,0,.025),BRASS)
 _box(marker,"Face",Vector3(.208,.070,.008),Vector3(0,0,.031),DEEP)
 label(marker,"Title","看料",Vector3(0,0,.036),28,.00172,PAPER)
 return marker

## A matched pair of farm work gloves cups the lower sides only. Fingers sweep
## underneath, leaving the rind and the inspection light's path visible.
static func pickup_gloves(parent:Node3D)->Node3D:
 var pair:=Node3D.new();pair.name="Turner'sGloves";parent.add_child(pair)
 for side:float in [-1.,1.]:
  var hand:=Node3D.new();hand.name="Left" if side<0. else "Right";pair.add_child(hand)
  var leather:=Color("ac8366");var stitch:=Color("c8a88b");var cuff:=Color("5f7a70")
  var c=Craft.new()
  c.rod(Vector3(side*.067,-.018,.160),Vector3(side*.038,-.003,.088),.036,"Cuff",cuff,.032,10)
  c.rod(Vector3(side*.047,-.006,.097),Vector3(side*.035,-.003,.083),.034,"Welt",stitch,.033,10)
  c.egg(Vector3(side*.021,.003,.054),Vector3(.070,.043,.108),"Suede",leather,Basis(Vector3.UP,side*.28),10)
  for finger in 4:
   var k:=float(finger)
   var x:=side*(.013-.012*k);var extra:=.006*absf(k-1.)
   var a:=Vector3(x,.007,.042+k*.007);var b:=Vector3(x-side*.021,.012-.003*k,-.006+k*.009+extra)
   c.rod(a,b,.009,"Suede",leather,.0065,7)
   c.egg(b,Vector3(.014,.014,.018),"Suede",leather,Basis.IDENTITY,8)
  c.rod(Vector3(side*.036,.008,.065),Vector3(side*.031,.035,.028),.012,"Suede",leather,.008,8)
  c.mount(hand)
 pair.hide();return pair
