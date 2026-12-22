extends Control

# Text and input remain native; only the landscape is baked into the artwork.
const COVER := "res://assets/startup/farm_dawn.webp"
const FALLBACK := "res://assets/intro/dawn.png"
const PAPER := Color("fff3d5")
const GOLD := Color("f1ce8a")
const SIZE := Vector2(1920.,1080.)
const TITLE_FACE: Font = preload("res://assets/ui/fonts/ZCOOLKuaiLe-Regular.ttf")
const BODY_FACE: Font = preload("res://assets/ui/fonts/LXGWWenKaiScreen.ttf")
var elapsed := 0.
var reveal := 0.
var illustration: Texture2D
var veil := GradientTexture2D.new()
var used_cover := false
var loading_page := false

func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 if ResourceLoader.exists(COVER):illustration=load(COVER) as Texture2D
 # The Windows launcher starts the runtime, not the editor. A freshly synced
 # source checkout may not have imported this one new WebP yet.
 if not illustration and FileAccess.file_exists(COVER):
  var image:=Image.new()
  if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(COVER))==OK:
   illustration=ImageTexture.create_from_image(image)
 used_cover=illustration!=null
 if not used_cover:illustration=load(FALLBACK) as Texture2D
 var ramp:=Gradient.new()
 ramp.offsets=PackedFloat32Array([0.,.18,.43,.67,1.])
 ramp.colors=PackedColorArray([Color("152f29f5"),Color("18342ddb"),Color("17372f94"),Color("17372f19"),Color("17372f00")])
 veil.gradient=ramp
 veil.width=768
 veil.height=2
 veil.fill_from=Vector2(0.,0.)
 veil.fill_to=Vector2(1.,0.)

func seek(time:float,amount:float) -> void:
 elapsed=time
 reveal=clampf(amount,0.,1.)
 queue_redraw()

func _draw() -> void:
 if not illustration:return
 # Cover, never stretch: the same doorway remains the focus on the title page.
 var extent:=illustration.get_size()
 var crop:=extent
 if crop.aspect()>SIZE.aspect():crop.x=crop.y*SIZE.aspect()
 else:crop.y=crop.x/SIZE.aspect()
 var breathing:=.008*(.5+.5*sin(elapsed*.21))
 crop*=1.-breathing-.018*(1.-reveal)
 var at:=(extent-crop)*Vector2(.56,.5)
 draw_texture_rect_region(illustration,Rect2(Vector2.ZERO,SIZE),Rect2(at,crop))
 draw_texture_rect(veil,Rect2(Vector2.ZERO,SIZE),false)
 if loading_page:
  draw_line(Vector2(114,715),Vector2(160,715),GOLD,2.0,true)
  draw_string(BODY_FACE,Vector2(178,725),"溪谷来信",HORIZONTAL_ALIGNMENT_LEFT,-1,25,GOLD)
  draw_string(TITLE_FACE,Vector2(110,824),"正在打开农场",HORIZONTAL_ALIGNMENT_LEFT,-1,68,PAPER)
  draw_string(BODY_FACE,Vector2(116,892),"准备田野、建筑与伙伴…",HORIZONTAL_ALIGNMENT_LEFT,-1,29,PAPER)
  return
 var baseline:=(1.-smoothstep(0.,.78,reveal))*18.
 var paper:=Color(PAPER,reveal)
 var gold:=Color(GOLD,reveal)
 draw_set_transform(Vector2(0,baseline))
 draw_line(Vector2(114,395),Vector2(152,395),gold,2.,true)
 draw_string(BODY_FACE,Vector2(166,403),"溪谷生活手记",HORIZONTAL_ALIGNMENT_LEFT,-1,23,gold)
 draw_string(TITLE_FACE,Vector2(108,531),"桌面农场",HORIZONTAL_ALIGNMENT_LEFT,-1,104,paper)
 draw_string(BODY_FACE,Vector2(116,607),"沿着自己铺的路，走进农场。",HORIZONTAL_ALIGNMENT_LEFT,-1,32,paper)
 draw_set_transform(Vector2.ZERO)
 # Distant moving pollen; keep the action and title completely stationary.
 for i in 10:
  var t:=fposmod(float(i)*.173+elapsed*(.026+float(i%3)*.006),1.)
  var p:=Vector2(880.+float((i*199)%900)+20.*sin(t*TAU+float(i)),862.-t*380.+float(i%4)*25.)
  draw_circle(p,2.+float(i%3),Color(.99,.87,.62,.36*sin(t*PI)*reveal),true,-1.,true)
