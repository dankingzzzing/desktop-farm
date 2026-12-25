extends Node3D
## Rain swale and public dispatch counter. Neither is a source of farm inventory.
const Layout:=preload("res://scripts/ranch_layout.gd")
const DESK:=Vector2(12.,23.55)+Layout.FREIGHT_SHIFT
const FURNITURE:=Rect2(Vector2(11.61,23.20)+Layout.FREIGHT_SHIFT,Vector2(.78,.70))
const BED:=Rect2(Vector2(17.49,22.01)+Layout.FREIGHT_SHIFT,Vector2(6.82,1.78))
const Yard=preload("res://scripts/farm_yard.gd")
const SWALE=preload("res://shaders/freight_rain_garden.gdshader")
var land:Node3D
var farm:Node
var garden:Node3D
var desk:Node3D
var packages:Node3D
var physics_body:StaticBody3D
var note:Node3D
var _materials:Dictionary={}
var _garden_ok:=false
var _desk_ok:=false
var _full:=true
var _state:=""
var _goods:=""
func build(world:Node3D)->void:
 name="FreightGarden";land=world;farm=get_node("/root/Farm")
 garden=Node3D.new();garden.name="RainGarden";add_child(garden)
 desk=Node3D.new();desk.name="DispatchPallet";add_child(desk)
 desk.position=land.ground_position(DESK)
 _swale()
 _loading()
 refresh()
 farm.changed.connect(refresh)
func _available(r:Rect2)->bool:
 if farm.yard.overlaps(r):return false
 for d:Dictionary in farm.progress_data.get("decor",[]):
  var radius:float=farm.journey.DECOR.get(d.get("key",""),{}).get("radius",.38)
  if r.grow(radius).has_point(Vector2(d.x,d.z)):return false
 for id:String in land.buildings.sites:
  if land.buildings.footprint(id).intersects(r):return false
 return true
func _visibility()->void:
 garden.visible=_garden_ok;desk.visible=_desk_ok
 physics_body.collision_layer=1 if _full and _desk_ok else 0
func refresh()->void:
 # Follow farm facts: no phantom stacks after selling, on an empty estate or en route.
 var key:=str([farm.yard.cells.hash(),farm.progress_data.get("decor",[]).hash(),farm.progress_data.get(land.buildings.SAVE_KEY,{}).hash(),farm.progress_data.get(land.buildings.TURN_KEY,{}).hash()])
 if key!=_state:
  _state=key;_garden_ok=_available(BED);_desk_ok=_available(FURNITURE)
  _visibility()
 var cargo:=str([farm.inventory.hash(),farm.delivery.is_empty(),farm.pickup.selected(),farm.pickup.capacity(),farm.inventory_lots.hash()])
 if cargo!=_goods:
  _goods=cargo;packages.visible=not farm.inventory.is_empty() and farm.delivery.is_empty() and int(farm.pickup.preview_bulk().get("units",0))>0
func set_full_view(enabled:bool)->void:
 _full=enabled;_visibility()
func offering()->Dictionary:
 if not _desk_ok or not _full or not is_visible_in_tree():return {}
 return {"kind":"freight_counter","id":"freight_counter","label":"核对运单与装车货物","point":note.global_position,"reach":1.78}
func blocks(p:Vector2,prior:Vector2,feet_y:float,radius:float)->bool:
 if not _full or not _desk_ok or feet_y>desk.position.y+.66:return false
 var r:=FURNITURE.grow(radius);return r.has_point(p) and not r.has_point(prior)
func _mat(c:String)->StandardMaterial3D:
 if _materials.has(c):return _materials[c]
 var m:=StandardMaterial3D.new();m.albedo_color=Color(c);m.roughness=.90;_materials[c]=m;return m
func _box(parent:Node3D,id:String,at:Vector3,size:Vector3,c:String)->MeshInstance3D:
 var n:=MeshInstance3D.new();n.name=id;var m:=BoxMesh.new();m.size=size
 n.mesh=m;n.material_override=_mat(c);parent.add_child(n);n.position=at;return n
func _loading()->void:
 # Existing project models, scaled by their actual authored bounds. The crate is the
 # permanent writing stand, not a reward. The closed parcel follows the real quote.
 for z:float in [-.22,.22]:
  _box(desk,"Skid",Vector3(0,.039,z),Vector3(.70,.078,.105),"79684e")
 for i in 4:
  _box(desk,"OakSlat",Vector3(0,.093,-.240+.16*i),Vector3(.74,.041,.146),"ad8e67" if i%2==0 else "a38660")
 land.model("farm_crate",Vector3(-.048,.12,-.06),.79,.06,desk)
 var board:=_box(desk,"ManifestBoard",Vector3(.09,.492,-.036),Vector3(.37,.054,.28),"796747");board.rotation_degrees.z=-7.
 note=_box(board,"Paper",Vector3(0,.032,0),Vector3(.253,.008,.202),"dfd4b0")
 _box(note,"BrassClip",Vector3(-.095,.012,0),Vector3(.021,.016,.115),"a88651")
 for i in 3:_box(note,"ReceiptRule",Vector3(.025,.006,-.046+i*.047),Vector3(.12-.014*i,.002,.007),"8a8468")
 packages=Node3D.new();packages.name="ReadyParcel";desk.add_child(packages)
 var parcel:=_box(packages,"Parcel",Vector3(-.17,.226,.184),Vector3(.28,.218,.20),"bda177")
 _box(parcel,"CrossTie",Vector3(0,.112,0),Vector3(.018,.012,.206),"777953")
 _box(parcel,"LongTie",Vector3(0,.118,0),Vector3(.286,.008,.014),"777953")
 var shape:=BoxShape3D.new();shape.size=Vector3(FURNITURE.size.x,.57,FURNITURE.size.y)
 physics_body=StaticBody3D.new();physics_body.name="PalletBody";desk.add_child(physics_body)
 var collider:=CollisionShape3D.new();collider.shape=shape;physics_body.add_child(collider);collider.position.y=.285
func _ground(x:float,z:float,lift:float)->Vector3:
 # The swale is laid out in metres then fitted to the reclaimed shorter bed.
 x=17.49+(x-17.49)*(6.82/10.02)
 var at:=Vector2(x,z)+Layout.FREIGHT_SHIFT
 return Vector3(at.x,land.height_at(at.x,at.y)+lift,at.y)
func _face(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
 var n:=(c-a).cross(b-a)
 if n.length_squared()<.00000001:return
 if n.y<0.:
  var t:=b;b=c;c=t;n=-n
 st.set_normal(n.normalized())
 st.set_color(col)
 for v in [a,b,c]:st.add_vertex(v)
func _swale()->void:
 var soil:=SurfaceTool.new();soil.begin(Mesh.PRIMITIVE_TRIANGLES)
 var wet:=SurfaceTool.new();wet.begin(Mesh.PRIMITIVE_TRIANGLES)
 var stone:=SurfaceTool.new();stone.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rng:=RandomNumberGenerator.new();rng.seed=8817
 # A thread of rainwater snakes between earthen shelves and stones. Its width
 # is a function of the deposited earth, not a pair of painted parallel stripes.
 for i in 57:
  var t0:=i/57.;var t1:=(i+1)/57.
  var x0:=lerpf(17.57,27.42,t0);var x1:=lerpf(17.57,27.42,t1)
  var left:=_profile(x0,t0);var right:=_profile(x1,t1)
  for j in left.size()-1:
   var wet_band:bool=j==2
   var surface:=wet if wet_band else soil
   var col:Color=Color("8b876d").lerp(Color("686849"),clampf(float(j%2)*.33+sin(x0*1.8+j)*.055,0.,1.))
   _face(surface,left[j],right[j],right[j+1],col)
   _face(surface,left[j],right[j+1],left[j+1],col)
  if i%9 not in [4,5,6] and i>3 and i<53:
   var v:Vector3=left[1 if i%15<8 else 4]
   var h:=rng.randf_range(.028,.078);var tx:=rng.randf_range(.085,.20);var tz:=rng.randf_range(.07,.14)
   var mid:=v+Vector3(.015,h,0);var col:=Color("908b72").lerp(Color("a7a28a"),rng.randf())
   for k in 6:
    var a:=TAU*k/6.+i*.27;var b:=a+TAU/6.
    _face(stone,mid,v+Vector3(cos(a)*tx,0,sin(a)*tz),v+Vector3(cos(b)*tx,0,sin(b)*tz),col.lightened(float(k%3)*.03))
 _draw(soil,"SwaleGravel",false);_draw(stone,"RiverStone",false);_draw(wet,"RainRunlet",true)
 # Five families of overlapping silhouettes. Existing farmside trees, not
 # decorations, remain the highest layer. All props remain inside the road-free bed.
 _plants("rock_0",[[18.45,22.97,.50,-.25],[19.08,22.75,.36,.8],[21.17,23.08,.62,-.75],[23.32,22.68,.63,.27],[24.62,23.05,.38,.6],[26.49,22.77,.56,1.5]])
 _plants("rock_1",[[18.76,23.06,.40,1.18],[20.89,23.09,.32,.72],[22.97,22.63,.39,-.80],[24.96,23.13,.42,-.34],[26.85,22.92,.32,.64]])
 _plants("bush",[[19.15,22.92,.94,-.2],[20.64,23.08,.74,-.16],[23.55,22.75,.94,-.18],[25.79,22.83,.76,-.2]])
 _plants("bank_reeds",[[18.26,22.71,.69,-.12],[18.56,22.59,1.17,.3],[18.94,22.57,.76,-.35],[20.61,23.22,.88,.4],[21.62,23.16,1.09,-.32],[22.91,22.53,.92,.4],[23.56,22.47,1.03,.1],[25.76,23.18,1.02,.45],[26.13,23.28,.73,.18]])
 _plants("stream_ribbon_grass",[[18.2,22.94,1.1,1.1],[19.28,22.63,1.3,-.44],[19.64,22.73,1.,.52],[20.62,23.32,1.26,.8],[21.54,23.27,.94,-.8],[22.94,22.53,1.32,.4],[24.28,22.50,1.3,-.3],[25.65,23.13,1.12,1.4],[26.36,23.27,1.3,-.32]])
 _plants("woodland_fern",[[18.35,23.13,1.,.24],[19.62,23.10,.93,-.48],[21.32,23.31,.89,-.4],[23.20,22.55,1.03,-.8],[25.16,23.13,.93,1.2],[26.72,22.87,.88,-.23]])
 _plants("woodland_flowers",[[18.60,23.29,.70,-.52],[19.35,23.30,.86,-.42],[21.48,22.65,.69,1.25],[23.79,22.53,.82,.35],[24.17,22.52,.72,.8],[26.42,23.13,.84,-.6]])
func _profile(x:float,t:float)->Array[Vector3]:
 var taper:=pow(maxf(0.,sin(PI*t)),.50)
 var centre:=22.9+taper*(.205*sin(t*12.-.70)+.085*sin(t*25.+.4))
 var bank:=.10+.55*taper
 var pulse:=.5+.5*sin(t*25.+.3)
 var wet:float=taper*(.052+.084*pulse)
 var neg:=maxf(22.045,centre-bank*(.82+.14*cos(t*29.-.3)))
 var pos:=minf(23.755,centre+bank*(.88+.12*sin(t*24.+1.)))
 var y:=.029+.016*taper
 return [_ground(x,neg,.021),_ground(x,lerpf(neg,centre-wet,.52),y+taper*(.045+.092*pulse)),
         _ground(x,centre-wet,y),_ground(x,centre+wet,y),
         _ground(x,lerpf(centre+wet,pos,.52),y+taper*(.135-.077*pulse)),_ground(x,pos,.021)]
func _draw(st:SurfaceTool,id:String,water:bool)->void:
 var n:=MeshInstance3D.new();n.name=id;n.mesh=st.commit();n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if water:
  var m:=ShaderMaterial.new();m.shader=SWALE;n.material_override=m
 else:
  var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.vertex_color_is_srgb=true;m.roughness=.91;n.material_override=m
 garden.add_child(n)
func _plants(asset:String,rows:Array)->void:
 var scene:PackedScene=load("res://assets/environment/%s.glb"%asset)
 var sample:=scene.instantiate() as Node3D
 for mesh_node:MeshInstance3D in sample.find_children("*","MeshInstance3D",true,false):
  var n:=MultiMeshInstance3D.new();n.name="Patch_"+asset
  var batch:=MultiMesh.new();batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.mesh=mesh_node.mesh;batch.instance_count=rows.size()
  var local:=mesh_node.transform;var cursor:=mesh_node.get_parent() as Node3D
  while cursor!=null and cursor!=sample:
   local=cursor.transform*local;cursor=cursor.get_parent() as Node3D
  for i in rows.size():
   var row:Array=rows[i]
   var place:=Transform3D(Basis(Vector3.UP,float(row[3])).scaled(Vector3.ONE*float(row[2])),_ground(row[0],row[1],.018))
   batch.set_instance_transform(i,place*local)
  n.multimesh=batch;garden.add_child(n)
 sample.free()
