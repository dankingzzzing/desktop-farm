extends RefCounted

# Before the first build, low banks of annuals grow on surveyed land.
# Each drift is a sweep, not a random fill: centre x/z, length/half-width,
# heading in degrees, scale, flower. Paths to gates and the staking corners
# are deliberately empty. The last four narrow borders survive construction.
const Layout=preload("res://scripts/ranch_layout.gd")
enum { OAT, LUPINE, DAISY, COSMOS, MARIGOLD }
const SWEEPS:={
 "FallowCattle":[
  [-5.94,2.55,3.37,.57,-6.,1.04,OAT],[-4.17,2.77,1.19,.32,19.,.92,DAISY],
  [-7.41,4.49,1.92,.42,83.,1.20,LUPINE],[-6.89,5.16,1.45,.35,24.,.84,DAISY],
  [-4.76,5.22,1.46,.27,-24.,1.06,OAT],[-3.81,5.49,.67,.20,14.,.81,COSMOS],
  [-5.83,8.02,2.73,.48,-28.,1.03,DAISY],[-4.80,7.72,1.55,.29,-15.,.89,OAT]],
 "FallowSheep":[
  [-6.78,-4.43,2.87,.35,3.,1.06,LUPINE],[-5.48,-3.89,1.44,.41,48.,.87,DAISY],
  [-8.40,-2.83,1.39,.34,68.,.92,DAISY],[-7.25,-1.08,2.45,.36,-9.,.91,LUPINE],
  [-4.81,-.85,1.27,.27,23.,1.14,DAISY],[-2.72,-4.32,1.19,.27,-39.,.76,OAT]],
 "FallowPigs":[
  [4.17,-4.76,2.12,.50,-14.,1.02,COSMOS],[5.52,-4.39,2.20,.38,48.,1.16,OAT],
  [6.34,-3.33,1.45,.33,71.,.99,DAISY],[3.52,-1.19,2.22,.39,-11.,.88,MARIGOLD],
  [1.40,-4.87,.86,.28,8.,.77,COSMOS]],
 "FallowCoop":[
  [5.25,2.40,2.28,.31,5.,1.17,MARIGOLD],[5.86,3.35,1.24,.37,69.,1.0,OAT],
  [4.77,3.51,.96,.23,-26.,.86,DAISY],[4.48,5.84,2.85,.52,-22.,1.0,COSMOS],
  [2.74,6.07,1.10,.25,9.,.84,MARIGOLD]],
 "FallowKitchen":[[3.45,-3.68,1.07,.32,25.,.96,DAISY],[5.25,-3.65,1.25,.39,-16.,1.11,LUPINE]],
 "RibbonCattle":[[-1.91,6.75,2.50,.08,90.,1.13,DAISY],[-1.92,8.59,.77,.06,90.,.85,LUPINE],
  [-5.22,10.47,1.10,.06,0.,.96,OAT],[-2.11,10.47,.52,.06,7.,.81,DAISY]],
 "RibbonSheep":[[-3.43,-.23,2.64,.07,0.,1.06,DAISY],[-1.93,-.74,.62,.08,87.,.81,LUPINE]],
 "RibbonPigs":[[2.24,-.20,2.42,.06,0.,1.15,COSMOS],[7.00,-.12,.54,.05,-4.,1.16,MARIGOLD]],
 "RibbonPoultry":[[.93,4.87,1.36,.06,90.,1.15,MARIGOLD],[.92,6.97,.89,.06,90.,.87,DAISY],
  [1.95,7.49,1.51,.07,-1.,1.03,COSMOS],[5.53,7.48,1.68,.07,1.,.88,MARIGOLD]]
}

# Separate strokes per dormant vegetable row; never place a plant in a
# cultivated bed or repeat the same stencil across the nine empty plots.
const ROWS:=[
 [[3,-.21,.05,1.10,.32,64.,.66,DAISY],[5,-.08,-.17,1.31,.28,-13.,.83,OAT]],
 [[6,.01,-.09,1.27,.30,-25.,.80,LUPINE],[7,-.36,.22,.66,.24,14.,.60,DAISY],
  [8,.00,.15,1.34,.34,33.,.72,OAT],[10,.05,-.19,1.27,.37,9.,.74,MARIGOLD],
  [11,-.31,.04,.98,.29,76.,.68,DAISY]]]

var _world: Node3D
var _mat:=ShaderMaterial.new()
var _cache: Dictionary={}
var _st:=SurfaceTool.new()
var _rng:=RandomNumberGenerator.new()
var _root: Vector3

func setup(world: Node3D,parent: Node3D) -> void:
 _world=world
 _mat.shader=preload("res://shaders/farm_foreground.gdshader")
 world._foliage_materials.append(_mat)
 for zone in ["cattle","poultry","sheep","pigs"]:
  var key: String="Ribbon"+zone.capitalize()
  world.buildings.track(zone,_patch(parent,key,_translated(SWEEPS[key],zone)))

func fallow(parent: Node3D,zone: String) -> void:
 var key: String="Fallow"+zone.capitalize()
 if SWEEPS.has(key):_patch(parent,key,_translated(SWEEPS[key],"poultry" if zone=="coop" else zone))

func _translated(rows:Array,zone:String)->Array:
 var result:=rows.duplicate(true)
 var d:=Layout.site_shift(zone)
 for row in result:
  row[0]+=d.x;row[1]+=d.y
 return result

func unused_rows(parent: Node3D,open: int) -> void:
 for i in ROWS.size():
  var sweeps: Array=[]
  for row in ROWS[i]:
   if row[0]<open:continue
   var p:=Layout.plot_center(row[0])
   sweeps.append([p.x+row[1],p.y+row[2],row[3],row[4],row[5],row[6],row[7]])
  if not sweeps.is_empty():_patch(parent,"FallowFields%d"%i,sweeps)

# Preview/cancel and F9 refresh frequently rebuild the site hierarchy.
# Keep generated geometry once per site, not once per preview or flower.
func _patch(parent: Node3D,key: String,sweeps: Array) -> MeshInstance3D:
 if not _cache.has(key):
  _st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for row in sweeps:
   _sweep(Vector2(row[0],row[1]),row[2],row[3],deg_to_rad(row[4]),row[5],row[6])
  _st.index()
  _cache[key]=_st.commit()
  _st.clear()
 var patch:=MeshInstance3D.new()
 patch.name=key
 patch.mesh=_cache[key]
 patch.material_override=_mat
 patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 patch.extra_cull_margin=.14
 parent.add_child(patch)
 return patch

func _sweep(center: Vector2,span: float,width: float,angle: float,size: float,kind: int) -> void:
 _rng.seed=hash(center)^19253
 var count:=ceili(span*(5.+width*10.))
 var lean:=_rng.randf_range(-.58,.58)
 for j in count:
  var t:=(j+_rng.randf_range(.05,.95))*2./count-1.
  var side:=width*(sin(t*3.14)*lean+sin(j*2.40)*sqrt(1.-t*t))
  var p:=center+Vector2(t*span*.5,side).rotated(angle)
  _root=_world.ground_position(p)-Vector3.UP*.048
  var scale_factor:=size*(1.-.42*t*t)*_rng.randf_range(.80,1.21)
  var bearing:=_rng.randf()*TAU
  var hue:=Color("507951").lerp(Color("a0b34c"),_rng.randf_range(.07,.84))
  if kind==OAT:hue=hue.lerp(Color("c0b653"),.48)
  elif kind==LUPINE:hue=hue.lerp(Color("427c62"),.58)
  for k in 4:
   var out:=Vector3.RIGHT.rotated(Vector3.UP,bearing+2.4*k)
   var s:=scale_factor*_rng.randf_range(.66,1.15)
   var shoulder:=_root+(out*.105+Vector3.UP*.228)*s
   var tip:=_root+(out*.258+Vector3.UP*_rng.randf_range(.085,.31))*s
   var wing:=out.cross(Vector3.UP)*s*(.041 if kind==OAT else .094)
   var ridge:=shoulder+Vector3.UP*.042*s
   _tri(_root,shoulder-wing,ridge,hue)
   _tri(ridge,shoulder-wing,tip,hue.lightened(.14))
   _tri(_root,ridge,shoulder+wing,hue.darkened(.18))
   _tri(shoulder+wing,ridge,tip,hue)
  if j%3==1 and kind!=OAT:continue
  var dir:=Vector3.RIGHT.rotated(Vector3.UP,bearing)
  var top:=_root+(Vector3.UP*_rng.randf_range(.36,.57)+dir*.092)*scale_factor
  var stem:=Color("67823b")
  for axis in [dir,dir.cross(Vector3.UP)]:
   var v: Vector3=axis*.009*scale_factor
   _tri(_root-v,_root+v,top+v,stem)
   _tri(_root-v,top+v,top-v,stem)
  if kind==OAT or kind==LUPINE:_ear(top,dir,scale_factor,kind==OAT)
  else:_flower(top,dir,scale_factor,kind)

func _ear(at: Vector3,dir: Vector3,s: float,golden: bool) -> void:
 var color:=Color("eac05f") if golden else Color("8368bd")
 var side:=dir.cross(Vector3.UP)
 var start:=at
 for j in 4:
  var next:=start+(Vector3.UP*(.056-.006*j)+dir*(.009+.011*j))*s
  var tint:=color.lightened(.13*j)
  var radius: float=(.033 if golden else .059)*(1.-.15*j)*s
  for v in [dir,side]:
   var edge: Vector3=v*radius
   var lip:=next+Vector3.UP*.011*s
   _tri(start,next-edge,lip+edge*.32,tint)
   _tri(start,lip+edge,next-edge*.28,tint.darkened(.09))
  start=next

func _flower(at: Vector3,dir: Vector3,s: float,kind: int) -> void:
 var hue:=Color("fff7d8")
 var heart:=Color("efaf34")
 if kind==MARIGOLD:
  hue=Color("ffc139")
  heart=Color("975124")
 if kind==COSMOS:
  hue=Color("ec6871").lerp(Color("ffaca3"),_rng.randf())
 var tilt:=_rng.randf_range(.26,.96)
 var up:=(Vector3.UP+dir*tilt).normalized()
 var forward:=up.cross(dir.cross(Vector3.UP)).normalized()
 var radius:=s*_rng.randf_range(.075,.114)
 var petals:=6 if kind==COSMOS else 7
 for i in petals:
  var step:=TAU/petals
  var ray:=forward.rotated(up,i*step)*radius
  var edge:=ray.cross(up)*(.42 if petals==6 else .36)
  var base:=at+ray.rotated(up,step*.5)*.28
  var last:=at+ray.rotated(up,-step*.5)*.28
  var curl:=at+ray*.76+up*radius*.21
  var tip:=at+ray+up*radius*.17
  _tri(at+up*radius*.22,base,last,heart.lightened(.11*float(i%2)))
  _tri(base,curl-edge,last,hue.darkened(.11))
  _tri(last,curl-edge,tip,hue)
  _tri(last,tip,curl+edge,hue.darkened(.05))

func _tri(a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
 _st.set_color(tint.srgb_to_linear())
 _st.set_uv2(Vector2(_root.x,_root.z))
 for point in [a,b,c]:
  _st.set_uv(Vector2(point.y-_root.y,0.))
  _st.add_vertex(point)
