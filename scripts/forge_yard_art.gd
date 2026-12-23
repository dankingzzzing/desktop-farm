extends RefCounted

# Workshop-local dressing only; the apron shader, farm, ramp, floor query, pick shape
# and physics fixtures remain the authoritative owners of ground and interaction.
const LAYOUT := preload("res://scripts/ranch_layout.gd")
const ART := preload("res://scripts/art_direction.gd")
const FERN := preload("res://assets/environment/woodland_fern.glb")
const WEED := preload("res://assets/environment/field_weed.glb")
const SHRUB := preload("res://assets/environment/bush.glb")
const CRAFT := preload("res://scripts/mesh_craft.gd")

static func _ground(work: Node3D, land: Node3D, xz: Vector2, lift: float) -> Vector3:
 var absolute := work.to_global(Vector3(xz.x,0,xz.y))
 absolute.y = land.height_at(absolute.x,absolute.z) + lift
 return work.to_local(absolute)

static func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
 var n := (c-a).cross(b-a).normalized()
 for p: Vector3 in [a,b,c]:
  st.set_color(col)
  st.set_normal(n)
  st.add_vertex(p)

static func _mount(st: SurfaceTool,root: Node3D,id: String,translucent: bool=false) -> void:
 var mi := MeshInstance3D.new()
 mi.name=id
 mi.mesh=st.commit()
 var m:=StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 m.roughness=.94
 if translucent:
  m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 m.resource_name=id
 mi.material_override=m
 root.add_child(mi)

# Chipped split-face stone: flat walking surface, varying corner breaks, bevel rim,
# slightly recessed sides. Every corner conforms to the actual site's terrain.
static func _rock(st:SurfaceTool,work:Node3D,land:Node3D,ring:Array[Vector2],seed_index:int,small:bool) -> void:
 var center:=Vector2.ZERO
 for v:Vector2 in ring:center+=v/float(ring.size())
 var color_set: Array[Color]=[Color("b4a48a"),Color("a79983"),Color("b6aa97"),Color("a99c87"),Color("a49b8a")]
 var shade:=color_set[posmod(seed_index,5)]
 var lip:=.019 if small else .026
 var lower:=PackedVector3Array()
 var rim:=PackedVector3Array()
 var top:=PackedVector3Array()
 var crown:=_ground(work,land,center,lip+.003)
 for i in ring.size():
  var p:=_ground(work,land,ring[i],lip)
  lower.append(p-Vector3.UP*.028)
  rim.append(p-Vector3.UP*.009)
  top.append(crown.lerp(p,.92)+Vector3.UP*.0015*sin(i*.86+seed_index))
 for i in top.size():
  var j:int=(i+1)%top.size()
  _face(st,crown,top[i],top[j],shade)
  _face(st,top[i],rim[i],rim[j],shade.darkened(.066))
  _face(st,top[i],rim[j],top[j],shade.darkened(.066))
  _face(st,rim[i],lower[i],lower[j],shade.darkened(.19))
  _face(st,rim[i],lower[j],rim[j],shade.darkened(.19))

static func _slab(st:SurfaceTool,work:Node3D,land:Node3D,center:Vector2,half:Vector2,yaw:float,k:int) -> void:
 var shape:Array[Vector2]=[Vector2(-.98,-.63),Vector2(-.44,-1),Vector2(.57,-.95),Vector2(1,-.48),Vector2(.93,.65),Vector2(.31,.96),Vector2(-.69,.9),Vector2(-1,.4)]
 var ring:Array[Vector2]=[]
 for i in shape.size():
  ring.append(center+(shape[i]*half*(.93+.063*sin(k*7.+i))).rotated(yaw))
 _rock(st,work,land,ring,k,true)

static func _path_cross(nose:Vector2,finish:Vector2,tangent:Vector2,t:float) -> Array[Vector2]:
 # Start parallel to the ramp lip so none of the first flagstones disappear
 # underneath the ramp; smoothly skew entire rows into the bend of the old path.
 # Author the inner/outer edges separately. A swept fixed-width ribbon would
 # fold its inner edge over itself on this tight turn just beyond the sill.
 var end_axis:=Vector2(tangent.y,-tangent.x)
 var left0:=nose-Vector2.RIGHT*.60
 var right0:=nose+Vector2.RIGHT*.60
 var left1:=finish-end_axis*.425
 var right1:=finish+end_axis*.425
 var inside:=left0.bezier_interpolate(left0+Vector2(-.13,.022),left1-tangent*.20,left1,t)
 var outside:=right0.bezier_interpolate(right0+Vector2(0,.68),right1-tangent*.60,right1,t)
 return [inside,outside]

static func _walkstone(st:SurfaceTool,work:Node3D,land:Node3D,row0:Array[Vector2],row1:Array[Vector2],edge0:float,edge1:float,k:int) -> void:
 var a:=row0[0].lerp(row0[1],edge0)
 var b:=row0[0].lerp(row0[1],edge1)
 var c:=row1[0].lerp(row1[1],edge0)
 var d:=row1[0].lerp(row1[1],edge1)
 var m:float=.07+.021*sin(k+.25)
 var facets:Array[Vector2]=[Vector2(m,.035),Vector2(.81,.034),Vector2(.976,.19),Vector2(.967,.80),Vector2(.84,.974),Vector2(.17,.966),Vector2(.024,.79),Vector2(.033,.20)]
 var ring:Array[Vector2]=[]
 for uv:Vector2 in facets:
  ring.append(a.lerp(b,uv.x).lerp(c.lerp(d,uv.x),uv.y))
 _rock(st,work,land,ring,k,false)

static func _soil_vertex(st:SurfaceTool,p:Vector3,col:Color,alpha:float) -> void:
 col.a=alpha
 st.set_color(col)
 st.set_normal(Vector3.UP)
 st.add_vertex(p)

# Three asymmetric patches, not a rectangular plinth: alpha falls to zero at
# the meadow edge. Everything lies BELOW the physical ramp and outside the deck.
static func _soil(st:SurfaceTool,work:Node3D,land:Node3D,c:Vector2,r:Vector2,yaw:float,k:int) -> void:
 var skin:=Color("8f805f")
 var core:=_ground(work,land,c,.014)
 var inner:=PackedVector3Array()
 var outer:=PackedVector3Array()
 for i in 16:
  var a:=TAU*float(i)/16.
  var q:=(Vector2(cos(a),sin(a))*r*(.95+.065*sin(a*3.+k)+.035*sin(a*5.+k*.37))).rotated(yaw)
  inner.append(_ground(work,land,c+q*.58,.014))
  outer.append(_ground(work,land,c+q,.013))
 for i in 16:
  var j: int=(i+1)%16
  _soil_vertex(st,core,skin,.73);_soil_vertex(st,inner[i],skin,.58);_soil_vertex(st,inner[j],skin,.58)
  _soil_vertex(st,inner[i],skin,.58);_soil_vertex(st,outer[i],skin,0.);_soil_vertex(st,outer[j],skin,0.)
  _soil_vertex(st,inner[i],skin,.58);_soil_vertex(st,outer[j],skin,0.);_soil_vertex(st,inner[j],skin,.58)

static func _plant(root:Node3D,land:Node3D,work:Node3D,packed:PackedScene,x:float,z:float,scale_factor:float,yaw:float) -> void:
 var prop:=packed.instantiate() as Node3D
 prop.position=_ground(work,land,Vector2(x,z),-.012)
 prop.rotation.y=yaw
 prop.scale=Vector3.ONE*scale_factor
 root.add_child(prop)
 land._adapt_materials(prop)

static func _oriented_face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,outside:Vector3,tint:Color) -> void:
 if (c-a).cross(b-a).dot(outside)>0.0:_face(st,a,b,c,tint)
 else:_face(st,a,c,b,tint)

# Splayed weatherboard sections, in one painted mesh. The upper wall used to
# show the reverse side of a single flat board when viewed from the pasture.
# Each course has a rain-shedding lip and differently placed end joins.
static func _weatherboards(root:Node3D) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row in 9:
  var y0:=1.065+row*.147
  var left:float=-3.095
  var sequence:=0
  while left<3.08:
   var breadth:=minf(3.096-left,1.43+.43*sin(row*2.19+sequence*1.73)+.21*cos(row*.62+sequence*2.3))
   if 3.096-left-breadth<.44:breadth=3.096-left
   var col:=Color("937054").lerp(Color("ad8b68"),.40+.22*sin(row*1.81+sequence))
   var z:float=-1.951
   var profile:Array[Vector2]=[Vector2(y0+.002,z-.018),Vector2(y0+.014,z-.039),Vector2(y0+.132,z-.017),Vector2(y0+.146,z-.010),Vector2(y0+.145,z+.003),Vector2(y0+.002,z+.003)]
   var a:=PackedVector3Array();var b:=PackedVector3Array()
   for p:Vector2 in profile:
    a.append(Vector3(left+.002,p.x,p.y))
    b.append(Vector3(left+breadth-.002,p.x,p.y))
   for j in a.size():
    var jj:int=(j+1)%a.size()
    var outward:=a[j].lerp(a[jj],.5)-Vector3(left+.002,y0+.074,z-.005)
    var tint:=col.darkened(.11 if j==0 else .04 if j==2 else .0)
    _oriented_face(st,a[j],b[j],b[jj],outward,tint)
    _oriented_face(st,a[j],b[jj],a[jj],outward,tint)
   for j in range(1,a.size()-1):
    _oriented_face(st,a[0],a[j],a[j+1],Vector3.LEFT,col.darkened(.14))
    _oriented_face(st,b[0],b[j],b[j+1],Vector3.RIGHT,col.darkened(.14))
   left+=breadth
   sequence+=1
 _mount(st,root,"LappedOakWeatherboards")

static func _rear_window(root:Node3D) -> void:
 # Narrow storm louver on the outer rear face, not on the chalkboard side.
 # Slats are angled; spacing, end grain, forged hinges and the rain drip cap
 # allow this to read from three-quarter views, not merely as a painted decal.
 var c:=CRAFT.new()
 var x:=1.77
 var y:=1.69
 var z:=-2.006
 var oak:=Color("815d42")
 var cap:=Color("9c7955")
 var iron:=Color("534e42")
 c.box(Vector3(x,y,z),Vector3(.90,.64,.045),"Recess",Color("423e34"))
 for side:float in [-1.,1.]:
  c.box(Vector3(x+side*.477,y,z-.026),Vector3(.061,.745,.108),"Stiles",oak)
 for i in 5:
  var slat:=BoxMesh.new()
  slat.size=Vector3(.895,.092,.043)
  c.add(slat,Transform3D(Basis(Vector3.RIGHT,-.48),Vector3(x,y-.246+i*.123,z-.061)),"Louvers",cap)
 for yy:float in [y+.342,y-.34]:
  c.box(Vector3(x,yy,z-.059),Vector3(1.02,.072,.108),"Stiles",oak)
 c.box(Vector3(x,y+.40,z-.066),Vector3(1.12,.046,.182),"RainCap",cap)
 for yy:float in [y-.20,y+.20]:
  c.rod(Vector3(x+.472,yy-.045,z-.095),Vector3(x+.472,yy+.045,z-.095),.021,"Hinges",iron,.021,7)
  c.rod(Vector3(x+.44,yy,z-.103),Vector3(x+.43,yy,z-.115),.012,"Pins",Color("947240"),.011,6)
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=iron
 mat.metallic=.50
 mat.roughness=.66
 c.mount(root,{"Hinges":mat})

static func build(work:Node3D,land:Node3D) -> void:
 if work.has_node("ForgeSiteDressing"):return
 var yard:=Node3D.new()
 yard.name="ForgeSiteDressing"
 work.add_child(yard)
 var stone:=SurfaceTool.new()
 stone.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Travel follows the authoritative trail FROM its final bend TO the ramp nose.
 # Non-colliding crowns sit only 2.9 cm above the walking surface.
 var nose:Vector2=LAYOUT.FORGE_TRAIL[-2]
 var bend:Vector2=LAYOUT.FORGE_TRAIL[-3]
 var previous:Vector2=LAYOUT.FORGE_TRAIL[-4]
 var beyond:=bend.lerp(previous,.57)
 var wn:=work.to_local(Vector3(nose.x,work.global_position.y,nose.y))
 var we:=work.to_local(Vector3(beyond.x,work.global_position.y,beyond.y))
 var wb:=work.to_local(Vector3(bend.x,work.global_position.y,bend.y))
 var start:=Vector2(wn.x,wn.z+.028)
 var finish:=Vector2(we.x,we.z)
 var tangent:=(finish-Vector2(wb.x,wb.z)).normalized()
 for i in 5:
  var row0:=_path_cross(start,finish,tangent,float(i)/5.)
  var row1:=_path_cross(start,finish,tangent,float(i+1)/5.)
  var part:=.47+.075*sin(i*1.9+.2)
  _walkstone(stone,work,land,row0,row1,.0,part,i*13)
  _walkstone(stone,work,land,row0,row1,part,1.,i*13+1)
 # Darker earth, a few eroded stones, bare grass between groupings. No tall
 # outside props occupy unblocked player space; heavy stock is on existing racks.
 for group:Vector4 in [Vector4(3.43,-1.56,1.22,.15),Vector4(LAYOUT.FORGE_GALLERY_DECK.position.x-.34,.72,.95,1.81),Vector4(2.46,-2.04,.78,2.61)]:
  for i in 4:
   var a:=i*2.32+group.w
   var pos:=Vector2(group.x+.15*cos(a),group.y+.32*sin(a))
   var size:=.054+.024*(.5+.5*cos(i+group.w))
   _slab(stone,work,land,pos,Vector2(size*1.38,size),a,7*i+13)
 _mount(stone,yard,"BrokenEdgeFlagstone")
 var soil:=SurfaceTool.new()
 soil.begin(Mesh.PRIMITIVE_TRIANGLES)
 _soil(soil,work,land,Vector2(3.35,-1.37),Vector2(.57,1.04),.12,5)
 _soil(soil,work,land,Vector2(LAYOUT.FORGE_GALLERY_DECK.position.x-.22,.50),Vector2(.46,1.03),-.08,9)
 _soil(soil,work,land,Vector2(2.23,-2.02),Vector2(1.10,.43),.07,3)
 _mount(soil,yard,"FeatheredEarth",true)
 _plant(yard,land,work,FERN,3.42,-1.55,.80,1.12)
 _plant(yard,land,work,FERN,LAYOUT.FORGE_GALLERY_DECK.position.x-.46,.94,.59,2.35)
 _plant(yard,land,work,SHRUB,2.64,-2.12,.35,1.80)
 _plant(yard,land,work,WEED,3.43,-1.04,.53,.40)
 _plant(yard,land,work,WEED,LAYOUT.FORGE_GALLERY_DECK.position.x-.43,.51,.59,2.11)
 _weatherboards(yard)
 _rear_window(yard)

# Isolated halo: fades with the existing farm day curve; never alters the sky,
# the work lamp, the furnace, the weapon's materials or lighting elsewhere.
static func _update_lights(parent:Node3D,lamps:Array[OmniLight3D],bounce:SpotLight3D) -> void:
 if not is_instance_valid(parent) or not parent.is_inside_tree():return
 var clock:=parent.get_node_or_null("/root/Farm")
 if clock==null:return
 var sun:=ART.daylight(float(clock.get("minute"))/60.)
 var energy:=.39*pow(1.-sun,1.20)
 # Diffuse-only sky bounce under the front eaves is far from the work blade.
 # Never stack it with the focused station's own work light.
 var work:Node=parent.get_parent()
 var active_view:=work.get_node_or_null("AnvilCamera") as Camera3D
 bounce.visible=sun>.06 and (active_view==null or not active_view.current)
 bounce.light_energy=.32*sun
 for lamp in lamps:
  lamp.visible=energy>.012
  lamp.light_energy=energy

static func light(work:Node3D) -> void:
 if work.has_node("ForgeLanternPools"):return
 var pair:=Node3D.new()
 pair.name="ForgeLanternPools"
 work.add_child(pair)
 var lamps:Array[OmniLight3D]=[]
 for sign_value:float in [-1.,1.]:
  var lamp:=OmniLight3D.new()
  lamp.name="AmberPool"
  lamp.position=Vector3(sign_value*3.16,1.43,3.651)
  lamp.light_color=Color("ffcf94")
  lamp.light_specular=.13
  lamp.omni_range=2.38
  lamp.omni_attenuation=1.50
  lamp.shadow_enabled=false
  pair.add_child(lamp,true)
  lamps.append(lamp)
 var bounce:=SpotLight3D.new()
 bounce.name="EaveSkyBounce"
 bounce.light_color=Color("ffedcf")
 bounce.light_specular=0.0
 bounce.spot_range=2.95
 bounce.spot_angle=62.
 bounce.spot_attenuation=1.1
 bounce.shadow_enabled=false
 bounce.position=Vector3(.22,2.17,1.80)
 pair.add_child(bounce)
 bounce.look_at_from_position(pair.to_global(bounce.position),pair.to_global(Vector3(.1,.47,1.04)),Vector3.UP)
 var timer:=Timer.new()
 timer.wait_time=1.0
 timer.timeout.connect(_update_lights.bind(pair,lamps,bounce))
 pair.add_child(timer)
 timer.start()
 _update_lights(pair,lamps,bounce)
