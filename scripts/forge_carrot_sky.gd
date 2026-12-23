
extends Node3D
## +27 diorama; no dependency on the geometry or timing of other forge profiles.
const Craft=preload("res://scripts/mesh_craft.gd")
const CLAY:=Color("dc6119")
const OCHRE:=Color("f29131")
const DARK:=Color("9e3f17")
const GRASS:=Color("78952c")
const LEAF:=Color("5b7825")
const LIME:=Color("9fba47")
const STONE:=Color("a18360")
const WOOD:=Color("9d6135")
const HEMP:=Color("d8a96e")
const ROOF:=Color("b33722")
const CREAM:=Color("ebcb88")

var _islands: Array[Node3D]=[]
var _bases: Array[Vector3]=[]
var _wheels: Array[Node3D]=[]
var _bridges: Array[Dictionary]=[]
var _clouds: Array[MeshInstance3D]=[]
var _cloud_bases: Array[Vector3]=[]
var _clock:=0.
var _particles: MultiMeshInstance3D
var _water: ShaderMaterial

static func dress(parent: Node3D) -> void:
 var sky:=new()
 sky.name="CarrotSkyArchipelago"
 parent.add_child(sky)
 sky._construct()

func _construct() -> void:
 _water=_water_material()
 var main:=_island(Vector3(.085,.220,-.045),Vector2(.456,.249),.325,0)
 var left:=_island(Vector3(-.191,.137,.465),Vector2(.184,.132),.222,1)
 var right:=_island(Vector3(.910,.324,-.295),Vector2(.173,.139),.231,2)
 _bridge(main,Vector3(-.258,.025,.147),left,Vector3(.021,.022,-.105))
 _bridge(main,Vector3(.374,.027,-.084),right,Vector3(-.134,.021,.046))
 _waterfall(main,[Vector3(.211,.030,-.116),Vector3(.197,.018,.041),Vector3(.210,.013,.217),Vector3(.213,-.06,.275),Vector3(.221,-.372,.277),Vector3(.255,-.478,.271)],.051)
 _waterfall(left,[Vector3(-.036,.033,.037),Vector3(-.023,.013,.110),Vector3(-.017,-.048,.142),Vector3(-.011,-.232,.148),Vector3(-.039,-.319,.149)],.029)
 _waterfall(right,[Vector3(.028,.027,.019),Vector3(.047,.010,.122),Vector3(.046,-.048,.152),Vector3(.059,-.230,.161),Vector3(.084,-.337,.154)],.037)
 for i in 8:
  var a:=TAU*float(i)/8.+.41
  _cloud(self,Vector3(.34+cos(a)*.50,-.066+.05*sin(a*2.9),sin(a)*.43),.086+.048*float(i%3))
 _stars()
 _process(0.)

func _island(p:Vector3,r:Vector2,depth:float,id:int) -> Node3D:
 var island:=Node3D.new()
 island.name=["CentralCarrotIsland","FarmhouseSatellite","WindmillSatellite"][id]
 add_child(island)
 island.position=p
 _islands.append(island)
 _bases.append(p)
 _ground(island,r,depth,id)
 var g:=Craft.new()
 if id==0:
  _join_grip(g)
  _peak(g,Vector3(.047,.014,-.075))
  _farm(g,Vector3(-.175,.016,.075),5,2,.034)
  _fence(g,Vector3(-.241,.012,.175),Vector3(.060,.014,.180),8)
  _house(g,Vector3(.233,.025,-.105),1.03)
  _wheel(island,Vector3(.280,.050,.143),.063,false)
  for i in range(6):
   var u:=float(i)/5.
   g.egg(Vector3(lerpf(-.061,.236,u),.017,lerpf(.119,.028,u)),Vector3(.079,.016,.047),"MainFlagstones",STONE,Basis.IDENTITY,7)
  _tree(g,Vector3(.337,.005,-.099),.95)
  _tree(g,Vector3(-.309,.005,-.023),.82)
 elif id==1:
  _house(g,Vector3(-.078,.018,-.024),.85)
  _farm(g,Vector3(.059,.015,.026),3,2,.028)
  _tree(g,Vector3(.020,.004,-.073),.70)
  _fence(g,Vector3(-.120,.011,.079),Vector3(.092,.015,.087),6)
 else:
  _windmill(g,island,Vector3(.030,.013,-.026),.86)
  _farm(g,Vector3(-.065,.015,.042),3,2,.024)
  _tree(g,Vector3(-.071,.007,-.075),.7)
  _fence(g,Vector3(-.128,.013,.063),Vector3(.101,.015,.086),6)
 for i in range(6 if id==0 else 3):
  var a:=.8+float(i)*1.72
  var at:=Vector3(cos(a)*r.x*.85,-.021,sin(a)*r.y*.85)
  var end:=at+Vector3(-at.x*.08,-depth*(.31+.09*float(i%3)),-at.z*.10)
  g.rod(at,at.lerp(end,.54),.007,"HangingRoot",Color("896226"),.004,5)
  g.rod(at.lerp(end,.54),end,.0045,"HangingRoot",Color("896226"),.001,5)
  g.leaf(at.lerp(end,.56),at.lerp(end,.78)+Vector3(.010,.008,.009),end+Vector3(.018,0.,.008),.012,"RootLeaves",LEAF)
 if id==0:
  _underroots(g,r,depth)
 for mesh in g.mount(island):
  if mesh.name=="GoldCoreBranches":
   var lum:=mesh.material_override as StandardMaterial3D
   lum.emission_enabled=true
   lum.emission=Color("f5a737")
   lum.emission_energy_multiplier=.53
 return island

func _underroots(g:RefCounted,r:Vector2,depth:float) -> void:
 # The roots splay over the front of the inverted cone instead of stopping
 # as painted lines at the island's grass edge.
 var join:=Vector3(-.110,-depth*.89,r.y*.37)
 var yellow:=Color("f5a844")
 for j in 5:
  var t:=float(j)/4.
  var u:=Vector3(lerpf(-.277,.304,t),-.079,r.y*(.91-.19*absf(t-.5)))
  var elbow:=join.lerp(u,.49)+Vector3(.027,.013,.042)
  g.rod(join,elbow,.0051,"GoldCoreBranches",yellow,.0039,6)
  g.rod(elbow,u,.0042,"GoldCoreBranches",yellow,.0013,6)
  g.rod(elbow,elbow.lerp(u,.62)+Vector3(-.025,.014,.016),.0027,"GoldCoreBranches",yellow,.0012,5)

func _ground(parent:Node3D,r:Vector2,depth:float,id:int) -> void:
 # Angular rings form the terraced carrot-rock, with no mesh between the islands.
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var y_levels: Array=[.009,-.018,-.050,-.099,-.137,-depth*.66,-depth*.87,-depth]
 var radius: Array=[.98,1.,.98,.87,.77,.58,.32,.035]
 var palettes: Array=[GRASS,Color("637d20"),OCHRE,CLAY,Color("b84d17"),OCHRE,DARK,Color("7e3817")]
 var ridges: Array=[]
 for row in 8:
  var edge: Array[Vector3]=[]
  for i in 18:
   var a:=TAU*float(i)/18.
   var noise:=1.+.082*sin(a*5.+float(id)*1.72)+.028*cos(a*7.+float(row)*.83)
   var k: float=radius[row]*noise
   var y: float=y_levels[row]+sin(a*3.+float(row)*.35)*.012*k
   var shift:=float(row)*float(row)*.0008
   edge.append(Vector3(r.x*cos(a)*k-shift,y,r.y*sin(a)*k+shift*.24))
  ridges.append(edge)
 for row in 7:
  for i in 18:
   var j: int=(i+1)%18
   var shade: Color=palettes[row].lightened(.105*sin(float(i)*2.32+.73*row))
   var phi: float=TAU*(float(i)+.5)/18.
   var normal:=Vector3(cos(phi),.33,sin(phi))
   _triangle(surface,ridges[row][i],ridges[row][j],ridges[row+1][j],normal,shade)
   _triangle(surface,ridges[row][i],ridges[row+1][j],ridges[row+1][i],normal,shade.darkened(.075))
 for i in 18:
  var j: int=(i+1)%18
  _triangle(surface,Vector3(0.,.011,0.),ridges[0][i],ridges[0][j],Vector3.UP,GRASS.lightened(.08*sin(float(i)*2.7)))
  _triangle(surface,Vector3(-.036,-depth-.005,.01),ridges[7][i],ridges[7][j],Vector3.DOWN,DARK)
 surface.index()
 var mesh:=MeshInstance3D.new()
 mesh.name="CarvedCarrotStrata"
 mesh.mesh=surface.commit()
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=.81
 mesh.material_override=mat
 parent.add_child(mesh)

func _triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,out:Vector3,color:Color) -> void:
 var normal:=(c-a).cross(b-a).normalized()
 if normal.length_squared()<.5:return
 var seq: Array[Vector3]=[a,b,c]
 if normal.dot(out)<0.:
  normal=-normal
  seq=[a,c,b]
 for p in seq:
  st.set_normal(normal)
  st.set_color(color)
  st.add_vertex(p)

func _join_grip(g:RefCounted) -> void:
 var start:=Vector3(-.527,-.220,.045)
 var end:=Vector3(-.155,-.147,.018)
 g.rod(start,end,.045,"RootToHilt",DARK,.078,9)
 for i in 5:
  var z:=float(i-2)*.031
  var b:=end+Vector3(.046,.064,z)
  g.rod(start+Vector3(.075,0.,z*.47),b,.018,"RootBranches",CLAY,.011,7)

func _peak(g:RefCounted,p:Vector3) -> void:
 var a:=p+Vector3(-.029,.005,0.)
 var b:=p+Vector3(.209,.316,-.035)
 g.rod(a,b,.141,"MountainBloodOrange",CLAY,.004,11)
 var axis:=(b-a).normalized()
 var side:=axis.cross(Vector3.FORWARD).normalized()
 var across:=side.cross(axis).normalized()
 var last_center:=Vector3.ZERO
 var last_outer:=Vector3.ZERO
 var last_top:=Vector3.ZERO
 var s:=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(65):
  var t:=float(i)/64.
  var theta:=TAU*(2.37*t-.18)
  var radial:=side*cos(theta)+across*sin(theta)
  var r:=(1.-t)*.133+.003
  var center:=a.lerp(b,t)
  var inner:=center+radial*r*.81
  var outer:=center+radial*(r+.057*(1.-.70*t))-axis*.028*(1.-t)
  var top:=outer+axis*.025*(1.-t)
  if i>0:
   _triangle(s,last_center,last_top,top,axis,OCHRE)
   _triangle(s,last_center,top,inner,axis,Color("ee7725"))
   _triangle(s,last_top,last_outer,outer,radial,CLAY)
   _triangle(s,last_top,outer,top,radial,CLAY)
  last_center=inner
  last_outer=outer
  last_top=top
 s.index()
 g.add(s.commit(),Transform3D.IDENTITY,"SpiralMountain",OCHRE)

func _farm(g:RefCounted,p:Vector3,cols:int,rows:int,step:float) -> void:
 for row in rows:
  var o:=Vector3(0.,0.,float(row)*step*.92)
  g.egg(p+o+Vector3(step*(cols-1)*.5,-.001,0.),Vector3(step*cols+.025,.022,step*.70),"SeedSoil",Color("754132"),Basis.IDENTITY,7)
  for col in cols:
   var q:=p+o+Vector3(float(col)*step,.006,0.)
   g.egg(q,Vector3(.015,.020,.015),"MiniCrop",Color("ed7522"),Basis.IDENTITY,7)
   for j in 3:
    var a: float=TAU*float(j)/3.+float(row)*.82+float(col)*.7
    g.leaf(q,q+Vector3(cos(a)*.008,.018,sin(a)*.008),q+Vector3(cos(a)*.013,.019,sin(a)*.013),.0047,"MiniCropLeaves",LIME if j==0 else LEAF)

func _fence(g:RefCounted,a:Vector3,b:Vector3,count:int) -> void:
 for i in count:
  var q:=a.lerp(b,float(i)/(count-1))
  q.z+=sin(float(i)*.58)*.017
  g.rod(q,q+Vector3.UP*.035,.0065,"SmallFence",HEMP,.006,6)
  if i==0:continue
  var last:=a.lerp(b,float(i-1)/(count-1))
  last.z+=sin(float(i-1)*.58)*.017
  for h:float in [.012,.024]:g.rod(last+Vector3.UP*h,q+Vector3.UP*h,.0035,"SmallFenceRail",WOOD,.0035,5)

func _tree(g:RefCounted,p:Vector3,s:float) -> void:
 g.rod(p,p+Vector3.UP*.085*s,.010*s,"TreeWood",WOOD,.005*s,7)
 for i in 5:
  var a:=float(i)*2.34
  var v:=p+Vector3(cos(a)*.033,.079+float(i%2)*.027,sin(a)*.027)*s
  g.egg(v,Vector3(.071,.071,.064)*s,"GardenCrown%d"%(i%2),GRASS if i%2==0 else LIME,Basis.IDENTITY,8)

func _house(g:RefCounted,p:Vector3,s:float) -> void:
 g.box(p+Vector3.UP*.040*s,Vector3(.122,.079,.090)*s,"PlasterHouse",CREAM)
 for side:float in [-1.,1.]:
  var roof:=BoxMesh.new()
  roof.size=Vector3(.147,.016,.061)*s
  for j in 3:
   var dz:=float(j)*.009
   g.add(roof,Transform3D(Basis(Vector3.RIGHT,-side*.56),p+Vector3(0.,.099-dz,side*(.025+dz))*s),"RedTileRoof",ROOF.lightened(.10))
  g.box(p+Vector3(.037*side,.048,.049)*s,Vector3(.022,.028,.0065)*s,"AmberWindows",Color("ffd782"))
 g.box(p+Vector3(0.,.025,.048)*s,Vector3(.033,.049,.006)*s,"FarmDoor",WOOD)
 g.box(p+Vector3(-.038,.122,-.012)*s,Vector3(.023,.044,.023)*s,"Chimney",STONE)

func _windmill(g:RefCounted,parent:Node3D,p:Vector3,s:float) -> void:
 g.rod(p,p+Vector3.UP*.131*s,.051*s,"WindTower",CREAM,.032*s,9)
 g.rod(p+Vector3.UP*.123*s,p+Vector3.UP*.184*s,.052*s,"WindRoof",ROOF,.004*s,9)
 g.box(p+Vector3(0.,.029,.044)*s,Vector3(.029,.050,.010)*s,"FarmDoor",WOOD)
 _wheel(parent,p+Vector3(0.,.126,.054)*s,.100*s,true)

func _wheel(parent:Node3D,p:Vector3,r:float,wind:bool) -> void:
 var pivot:=Node3D.new()
 pivot.name="SkyWindmillRotor" if wind else "SkyWaterwheel"
 pivot.position=p
 parent.add_child(pivot)
 _wheels.append(pivot)
 var g:=Craft.new()
 var n:=4 if wind else 12
 g.rod(Vector3(0.,0.,-.016),Vector3(0.,0.,.014),r*.14,"WheelHub",WOOD,r*.14,9)
 for i in n:
  var a:=TAU*float(i)/n
  var b:=TAU*float(i+1)/n
  var tip:=Vector3(cos(a),sin(a),0.)*r
  var other:=Vector3(cos(b),sin(b),0.)*r
  g.rod(Vector3.ZERO,tip,.0049,"Spokes",WOOD,.0049,6)
  if wind:
   var sail:=BoxMesh.new()
   sail.size=Vector3(r*.63,r*.24,.006)
   g.add(sail,Transform3D(Basis(Vector3.BACK,a),tip*.72),"CreamSails",CREAM)
  else:
   g.rod(tip,other,.0053,"PaddleRim",HEMP,.0053,6)
   g.box(tip,Vector3(.013,.010,.025),"WheelPaddles",WOOD)
 g.mount(pivot)

func _water_material() -> ShaderMaterial:
 var shader:=Shader.new()
 shader.code="""shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
void fragment(){
 float v=UV.y;
 float bend=sin(v*10.0)*.029;
 float streak=fract((UV.x+bend)*8.7);
 float rip=fract(v*3.5-TIME*1.26+streak*.67);
 float crest=(1.0-smoothstep(.09,.37,streak))*(.17+.68*smoothstep(.54,.94,rip));
 float foam=max(1.0-smoothstep(.012,.064,UV.x),smoothstep(.936,.988,UV.x))*.59;
 ALBEDO=mix(vec3(.034,.35,.60),vec3(.72,.94,.99),max(foam,crest));
 EMISSION=vec3(.018,.23,.36)*(crest*.32+.16);
 ALPHA=(1.0-smoothstep(.65,1.0,v))*(.71+crest*.12+foam*.12);
 ROUGHNESS=.24;
}"""
 var mat:=ShaderMaterial.new()
 mat.shader=shader
 return mat

func _waterfall(parent:Node3D,points:Array[Vector3],width:float) -> void:
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(points.size()-1):
  var a:=points[i]
  var b:=points[i+1]
  # All flow strips use the same transverse frame. Recomputing the perpendicular
  # on each steep segment twists the two strips apart at the cliff lip.
  var side:=Vector3.RIGHT
  var start:=float(i)/(points.size()-1)
  var finish:=float(i+1)/(points.size()-1)
  var r:=width*(.51+.18*start)
  var q:=width*(.51+.18*finish)
  for row in [[a-side*r,Vector2(0,start)],[b-side*q,Vector2(0,finish)],[b+side*q,Vector2(1,finish)],[a-side*r,Vector2(0,start)],[b+side*q,Vector2(1,finish)],[a+side*r,Vector2(1,start)]]:
   st.set_uv(row[1])
   st.add_vertex(row[0])
 st.generate_normals()
 var model:=MeshInstance3D.new()
 model.name="AnimatedWaterfall"
 model.mesh=st.commit()
 model.material_override=_water
 model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(model)
 _cloud(parent,points[-1]+Vector3(.008,.027,.013),width*1.7)

func _cloud(parent:Node3D,p:Vector3,span:float) -> void:
 var g:=Craft.new()
 for i in 4:
  var t:=float(i)
  g.egg(Vector3((t-1.5)*span*.25,.013*sin(t*3.1),.009*sin(t*2.)),Vector3(span*(.53+.1*sin(t)),span*(.25+.055*cos(t*2.1)),span*.40),"Cloud",Color("c4dfe4"),Basis.IDENTITY,7)
 var mats:=g.mount(parent)
 var inst:=mats[0] as MeshInstance3D
 var mat:=inst.material_override as StandardMaterial3D
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_color.a=.28 if parent==self else .47
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 inst.position=p
 _clouds.append(inst)
 _cloud_bases.append(p)

func _plain(parent:Node3D,mesh:Mesh,mat:Material,node_name:String) -> MeshInstance3D:
 var part:=MeshInstance3D.new()
 part.name=node_name
 part.mesh=mesh
 part.material_override=mat
 parent.add_child(part)
 return part

func _bridge(a:Node3D,p:Vector3,b:Node3D,q:Vector3) -> void:
 var group:=Node3D.new()
 group.name="FlexibleSuspensionBridge"
 add_child(group)
 var plank:=BoxMesh.new()
 plank.size=Vector3(.056,.010,.022)
 var boards:=StandardMaterial3D.new()
 boards.albedo_color=WOOD.lightened(.19)
 var rope:=CylinderMesh.new()
 rope.height=1.
 rope.radial_segments=5
 rope.rings=0
 rope.top_radius=.0028
 rope.bottom_radius=.0028
 var thread:=StandardMaterial3D.new()
 thread.albedo_color=HEMP
 var planks:Array[MeshInstance3D]=[]
 var lines:Array[MeshInstance3D]=[]
 var posts:Array[MeshInstance3D]=[]
 for i in 12:
  planks.append(_plain(group,plank,boards,"BridgePlank"))
  if i<11:
   for rope_index in 4:lines.append(_plain(group,rope,thread,"SaggingRope"))
  if i%3==0 or i==11:
   for post in 2:posts.append(_plain(group,rope,boards,"RopePost"))
 _bridges.append({"a":a,"p":p,"b":b,"q":q,"planks":planks,"ropes":lines,"posts":posts})

func _elongate(piece:MeshInstance3D,a:Vector3,b:Vector3) -> void:
 var d:=b-a
 if d.length_squared()<.000000001:return
 piece.transform=Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(1.,d.length(),1.)),(a+b)*.5)

func _move_bridge(br:Dictionary) -> void:
 var a:Vector3=br.a.position+br.p
 var b:Vector3=br.b.position+br.q
 var flat:=Vector3(b.x-a.x,0.,b.z-a.z).normalized()
 var side:=Vector3.UP.cross(flat).normalized()
 var points: Array[Vector3]=[]
 for i in 12:
  var t:=float(i)/11.
  var p:=a.lerp(b,t)-Vector3.UP*(.069*sin(PI*t))
  points.append(p)
  var plank:MeshInstance3D=br.planks[i]
  plank.transform=Transform3D(Basis(side,Vector3.UP,flat),p)
 var post_index:=0
 for i in 12:
  for k in 2:
   var off:=side*.030*(-1. if k==0 else 1.)
   if i%3==0 or i==11:
    _elongate(br.posts[post_index],points[i]+off,points[i]+off+Vector3.UP*.049)
    post_index+=1
   if i==11:continue
   for h in 2:
    var offset:=off+Vector3.UP*(.013+.030*h)
    _elongate(br.ropes[4*i+2*k+h],points[i]+offset,points[i+1]+offset)

func _stars() -> void:
 _particles=MultiMeshInstance3D.new()
 _particles.name="GoldMotesAndDriftingStones"
 var multi:=MultiMesh.new()
 multi.transform_format=MultiMesh.TRANSFORM_3D
 var sphere:=SphereMesh.new()
 sphere.radial_segments=5
 sphere.rings=3
 sphere.radius=1.
 sphere.height=2.
 multi.mesh=sphere
 multi.use_colors=true
 multi.instance_count=27
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.emission_enabled=true
 mat.emission=Color("bf650c")
 mat.emission_energy_multiplier=.22
 _particles.multimesh=multi
 _particles.material_override=mat
 _particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(_particles)
 for i in 27:
  multi.set_instance_color(i,Color("9c653f") if i<10 else Color("ffd77a"))

func _process(dt:float) -> void:
 if _islands.size()!=3:return
 _clock+=dt
 for i in 3:
  var a:=.007 if i==0 else (.018 if i==1 else .022)
  _islands[i].position=_bases[i]+Vector3.UP*a*sin(_clock*(.93+float(i)*.30)+float(i)*2.1)
 for i in _bridges.size():_move_bridge(_bridges[i])
 for i in _wheels.size():
  _wheels[i].rotation.z=_clock*(1.07 if i==0 else .79)+.45
 for i in _clouds.size():
  _clouds[i].position=_cloud_bases[i]+Vector3(.023*sin(_clock*.75+i),.016*sin(_clock*.85+i*1.26),.011*cos(_clock*.70+i))
 var multi:=_particles.multimesh
 for i in multi.instance_count:
  var a:=float(i)*2.39996+_clock*(.18 if i<10 else .31)
  var r:=.42+.041*float(i%5)
  var pos:=Vector3(.28+cos(a)*(.55+.05*(i%4)),.025+.019*float(i%11)+sin(a*2.0)*.061,sin(a)*r)
  var d:float=(.017+.004*(i%4)) if i<10 else (.004+.0032*(.5+.5*sin(_clock*2.5+i*3.1)))
  var rot:=Basis.from_euler(Vector3(a*.64,a,a*.44)).scaled_local(Vector3(d,d*.73,d*(.52+.13*(i%3))))
  multi.set_instance_transform(i,Transform3D(rot,pos))
