extends RefCounted

# A small shared field avoids checking every animal against millions of grass vertices.
const WIDTH := 160
const HEIGHT := 100
const BOUNDS := Vector4(-11.5,-10.9,20.2,20.7)
const STEP := 1.0/15.0
var texture: ImageTexture
var _image: Image
var _pixels := PackedByteArray()
var _bend_x := PackedFloat32Array()
var _bend_z := PackedFloat32Array()
var _pressure := PackedFloat32Array()
var _previous: Dictionary = {}
var _elapsed := 0.0
var _active: Dictionary={}
var updated_cells=0
var bounds:=BOUNDS

func _init(field_bounds: Vector4=BOUNDS) -> void:
 bounds=field_bounds
 _pixels.resize(WIDTH*HEIGHT*4)
 _bend_x.resize(WIDTH*HEIGHT)
 _bend_z.resize(WIDTH*HEIGHT)
 _pressure.resize(WIDTH*HEIGHT)
 _image = Image.create(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8)
 clear()
 texture = ImageTexture.create_from_image(_image)

func clear() -> void:
 _bend_x.fill(0.0)
 _bend_z.fill(0.0)
 _pressure.fill(0.0)
 _previous.clear();_active.clear()
 for i in _pressure.size():_pixels[i*4]=128;_pixels[i*4+1]=128;_pixels[i*4+2]=0;_pixels[i*4+3]=255
 _upload()

func update(delta: float,animals: Array) -> void:
 _elapsed += delta
 if _elapsed < STEP:return
 var elapsed := _elapsed
 _elapsed = 0.0
 var decay := exp(-elapsed/.60)
 for i in _active.keys():
  _bend_x[i] *= decay;_bend_z[i] *= decay;_pressure[i] *= decay
  if _pressure[i]<.002:
   _bend_x[i]=0.;_bend_z[i]=0.;_pressure[i]=0.;_active.erase(i);_pixels[i*4]=128;_pixels[i*4+1]=128;_pixels[i*4+2]=0
 for animal in animals:
  var p := Vector2(animal.position.x,animal.position.z)
  var last: Vector2 = _previous.get(animal.animal_id,p)
  var moved := p-last
  _previous[animal.animal_id] = p
  var walking := moved.length() > .012
  var direction := moved.normalized()
  var radius: float = animal.radius*(1.20 if walking else .84)+.15
  var strength := .95 if walking else .46
  var left := clampi(floori((p.x-radius-bounds.x)/bounds.z*WIDTH),0,WIDTH-1)
  var right := clampi(ceili((p.x+radius-bounds.x)/bounds.z*WIDTH),0,WIDTH-1)
  var top := clampi(floori((p.y-radius-bounds.y)/bounds.w*HEIGHT),0,HEIGHT-1)
  var bottom := clampi(ceili((p.y+radius-bounds.y)/bounds.w*HEIGHT),0,HEIGHT-1)
  for y in range(top,bottom+1):
   for x in range(left,right+1):
    var cell := Vector2(bounds.x+(x+.5)/WIDTH*bounds.z,bounds.y+(y+.5)/HEIGHT*bounds.w)
    var outward := cell-p
    var distance := outward.length()
    if distance >= radius:continue
    var weight := (1.0-smoothstep(radius*.16,radius,distance))*strength
    var index := y*WIDTH+x
    if weight <= _pressure[index]:continue
    var bend := outward.normalized()*.83+direction*.33
    _bend_x[index] = bend.x*weight
    _bend_z[index] = bend.y*weight
    _pressure[index] = weight;_active[index]=true
 _upload()

func _upload() -> void:
 updated_cells=_active.size()
 for i in _active:
  _pixels[i*4] = clampi(roundi(128.0+_bend_x[i]*127.0),0,255)
  _pixels[i*4+1] = clampi(roundi(128.0+_bend_z[i]*127.0),0,255)
  _pixels[i*4+2] = clampi(roundi(_pressure[i]*255.0),0,255)
  _pixels[i*4+3] = 255
 _image.set_data(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8,_pixels)
 if texture:texture.update(_image)

func sample_at(position: Vector3) -> Vector3:
 var x := clampi(floori((position.x-bounds.x)/bounds.z*WIDTH),0,WIDTH-1)
 var y := clampi(floori((position.z-bounds.y)/bounds.w*HEIGHT),0,HEIGHT-1)
 var index := y*WIDTH+x
 return Vector3(_bend_x[index],_bend_z[index],_pressure[index])
