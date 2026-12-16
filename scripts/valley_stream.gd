extends RefCounted

static func bank_point(index: int,edge_distance: float=.36) -> Vector2:
 var rows: Array=data()["samples"];var a: Dictionary=rows[index];var b: Dictionary=rows[index+1]
 var tangent=Vector2(b["x"]-a["x"],b["z"]-a["z"]).normalized();var bank=Vector2(tangent.y,-tangent.x)
 var p=Vector2(a["x"],a["z"])+bank*(float(a["width"])+edge_distance)
 for i in 4:p+=bank*clampf(edge_distance-sample(p).x,-.12,.12)
 return p

const FIELD:=Rect2(-26,-30,15,34)
static var _pixels:=PackedByteArray()
static var _width:=0
static var _height:=0
static var _source: Dictionary={}
static var _inlet_pixels:=PackedByteArray()
static var _inlet_width:=0
const INLET_FIELD:=Rect2(-18,-2.5,7,6)

static func inlet_distance(p: Vector2) -> float:
 if not INLET_FIELD.has_point(p):return 2.0
 if _inlet_pixels.is_empty():
  var texture: Texture2D=load("res://assets/terrain/inlet_field.png")
  var image:=texture.get_image();image.convert(Image.FORMAT_R8);_inlet_width=image.get_width();_inlet_pixels=image.get_data()
 var uv: Vector2=(p-INLET_FIELD.position)/INLET_FIELD.size*_inlet_width-Vector2(.5,.5)
 var x:=clampi(floori(uv.x),0,_inlet_width-2);var y:=clampi(floori(uv.y),0,_inlet_width-2)
 var a:=lerpf(_inlet_pixels[y*_inlet_width+x],_inlet_pixels[y*_inlet_width+x+1],clampf(uv.x-x,0,1))
 var b:=lerpf(_inlet_pixels[(y+1)*_inlet_width+x],_inlet_pixels[(y+1)*_inlet_width+x+1],clampf(uv.x-x,0,1))
 return (lerpf(a,b,clampf(uv.y-y,0,1))/255.0-.5)*4.0

static func inlet_ground(point: Vector2,current: float) -> float:
 var d:=inlet_distance(point)
 if d>=.60:return current
 var bed: float=-.17-lerpf(.67,.045,smoothstep(-.75,0,d))
 # This local excavation texture ends inside the pond at z=3.5 and x=-11.
 # Its old hard rectangle raised the bed by up to 28 cm in one centimetre,
 # forcing fish to jump upwards. Fade the excavation into the common pond
 # bed before every texture edge; surface water and bank positions stay shared.
 var edge:=minf(minf(point.x-INLET_FIELD.position.x,INLET_FIELD.end.x-point.x),minf(point.y-INLET_FIELD.position.y,INLET_FIELD.end.y-point.y))
 var merge:=smoothstep(0.,.90,edge)
 return lerpf(current,minf(current,lerpf(bed,current,smoothstep(-.02,.60,d))),merge)

static func data() -> Dictionary:
 if _source.is_empty():_source=JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/valley_stream.json"))
 return _source

static func _texel(x: int,y: int) -> Vector2:
 var i: int=(y*_width+x)*4
 return Vector2((_pixels[i]/255.0-.5)*4.0,(_pixels[i+1]*256.0+_pixels[i+2])/65535.0*3.5-.25)

static func sample(point: Vector2) -> Vector2:
 if not FIELD.has_point(point):return Vector2(2.0,0)
 if _pixels.is_empty():
  var texture: Texture2D=load("res://assets/terrain/stream_field.png")
  var image:=texture.get_image();image.convert(Image.FORMAT_RGBA8)
  _width=image.get_width();_height=image.get_height();_pixels=image.get_data()
 var uv: Vector2=(point-FIELD.position)/FIELD.size*Vector2(_width,_height)-Vector2(.5,.5)
 var x:=clampi(floori(uv.x),0,_width-2);var y:=clampi(floori(uv.y),0,_height-2)
 var a:=_texel(x,y).lerp(_texel(x+1,y),clampf(uv.x-x,0,1))
 var b:=_texel(x,y+1).lerp(_texel(x+1,y+1),clampf(uv.x-x,0,1))
 return a.lerp(b,clampf(uv.y-y,0,1))

static func valley_hills(point: Vector2) -> float:
 if point.x> -13.0 or point.y> -12.0:return 0.0
 var west:=exp(-pow((point.x+24)/3.0,2)-pow((point.y+23)/7.5,2))*3.15
 var east:=exp(-pow((point.x+16.5)/2.8,2)-pow((point.y+25)/6.5,2))*2.05
 var shoulder:=exp(-pow((point.x+22.8)/2.0,2)-pow((point.y+15.5)/3.5,2))*.65
 return west+east+shoulder

# Below the start of the bank blend the ground is determined solely by
# the channel. Callers can skip terrain and pad evaluation there.
const BANK_BLEND_START:=.10

static func ground_level(point: Vector2,current: float,field: Vector2=Vector2.INF) -> float:
 if field==Vector2.INF:field=sample(point)
 var d:=field.x
 if d>=2.6:return current
 # A broad bank connects the excavated bed to the hill. Blending directly
 # into the full hill height within 62 cm made an almost vertical green wall.
 var bank:=lerpf(field.y+.14,current,smoothstep(BANK_BLEND_START,2.6,d))
 # The bank has full weight beyond the channel blend.
 if d>=.62:return bank
 # A rounded deep channel with shallow margins. Keep the authored descending
 # surface and the common pond inlet unchanged; only the bed is excavated.
 var deep:=exp(-pow((point.y+21.5)/1.7,2))+exp(-pow((point.y+11.7)/1.4,2))+exp(-pow((point.y+3.2)/1.35,2))
 var riffle:=exp(-pow((point.y+19.3)/.55,2))+exp(-pow((point.y+14.1)/.55,2))+exp(-pow((point.y+9.7)/.48,2))
 var pool:=.64+minf(1.,deep)*.22-minf(1.,riffle)*.16
 var bed:=field.y-lerpf(pool,.045,smoothstep(-.72,0,d))
 return lerpf(bed,bank,smoothstep(-.015,.62,d))
