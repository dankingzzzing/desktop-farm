extends RefCounted

const INK := "#39483e"
const WEAPONS := {
 "iron":["#aeb7c4","#ac784d","M32 5 L43 18 L40 43 L24 43 L21 18 Z"],
 "wheat":["#e8bf67","#8d945b","M32 5 L47 39 L39 35 L32 43 L24 35 L17 39 Z"],
 "honey":["#eeb26a","#9f673e","M32 6 L46 15 L46 32 L38 43 L26 43 L18 32 L18 15 Z"],
 "fish":["#78bdc6","#407d80","M44 6 Q32 28 38 43 L26 43 Q22 31 25 20 L16 14 Z"],
 "moon":["#b5d3ec","#6a799f","M43 6 Q29 32 38 43 L24 43 Q19 24 34 11 Z"],
 "carrot_rapier":["#f09b58","#809b62","M32 5 L37 22 L35 44 L29 44 L27 22 Z"],
 "ember_pepper_blade":["#e74831","#7ea037","M36 5 Q47 18 39 32 Q34 45 21 48 Q30 35 27 27 Q25 17 36 5 Z"],
 "streamfish_blade":["#75afce","#987047","M34 5 C42 11 44 23 37 33 L36 37 L41 43 L31 40 L22 43 L26 36 C20 25 23 14 34 5 Z"],
 "world_tree_blade":["#c28842","#8a572a","M32 4 C28 9 15 18 15 28 C15 39 23 43 32 43 C41 43 49 39 49 28 C49 18 36 9 32 4 Z"],
 "milk_blade":["#fff0cf","#cba34a","M24 5H40V12L43 18Q46 21 46 25V37Q46 42 41 43H23Q18 42 18 37V25Q18 21 21 17L24 12Z"],
 "wool_blade":["#e5b7a5","#389785","M32 4 C23 0 15 10 18 18 Q12 26 22 31 Q16 38 25 43 Q32 47 39 43 Q48 39 42 30 Q53 19 43 14 Q44 4 32 4 Z"],
 "egg_blade":["#e3bb87","#d58a22","M32 4 C24 4 17 21 17 29 C17 39 24 44 32 44 C40 44 47 39 47 29 C47 21 40 4 32 4 Z"],
 "milk_tea_blade":["#dda260","#6a8c47","M35 3 L41 4 L38 15 L48 15 L46 20 L41 42 L24 42 L19 20 L17 15 L32 15 Z"],
 "pumpkin_blade":["#efa046","#7e912e","M31 9 C20 5 12 14 12 24 C12 35 21 42 32 40 C43 42 52 34 52 24 C52 15 44 7 35 9 L36 4 L31 2 L28 8 Z"],
 "cabbage_blade":["#91bb79","#5d885c","M32 5 Q46 16 43 20 Q49 27 43 30 Q44 39 36 44 L28 44 Q20 39 21 30 Q15 26 21 20 Q18 16 32 5 Z"],
 "starberry_saber":["#ad91d7","#765caa","M44 6 Q29 17 35 30 L41 42 L31 45 Q17 31 20 20 Q24 10 44 6 Z"],
 "mill_twin":["#ecd7a8","#b49b6b","M19 6 L31 23 L32 30 L34 22 L45 6 L43 34 L37 43 L27 43 L21 34 Z"],
 "reed_spear":["#e3c776","#8c9b64","M32 4 L40 15 L38 27 L34 32 L34 58 L30 58 L30 32 L26 27 L24 15 Z"],
 "field_shield":["#8ab384","#edcb87","M32 5 L51 13 L54 32 Q50 50 32 58 Q14 50 10 32 L13 13 Z"],
 "mill_hammer":["#c8bba4","#986d48","M13 9 H51 V26 H36 L35 57 H29 L28 26 H13 Z"],
 "pumpkin":["#f3a762","#9bac6a","M32 6 C40 2 54 11 53 22 C54 32 43 36 36 34 L35 57 H29 L28 34 C13 37 6 26 11 17 C13 10 25 5 32 6 Z"],
 "tomato":["#e88068","#76a267","M41 6 Q29 24 41 38 L32 46 Q18 40 17 26 Q18 13 41 6 Z"],
 "corn":["#f0d381","#8d9d5a","M32 4 L43 21 L39 32 L34 35 L34 58 L30 58 L30 35 L25 32 L21 21 Z"],
 "strawberry":["#ec96ad","#81a66c","M32 8 C40 0 51 10 47 22 Q44 31 37 41 L33 54 L29 54 L27 41 Q17 30 16 20 C13 10 24 1 32 8 Z"],
 "moonpumpkin":["#c6afe6","#9799ba","M51 7 Q19 6 18 22 Q17 30 36 30 L35 57 H29 L27 36 Q5 34 9 18 Q13 3 51 7 Z"],
}

const COOKWARE := {
 "pan":'<path d="M39 32L54 19Q59 18 57 23L43 37" fill="#c69563"/><ellipse cx="27" cy="36" rx="19" ry="13" fill="#7e9891"/><ellipse cx="27" cy="34" rx="14" ry="8" fill="#455c59"/>',
 "griddle":'<path d="M12 19H51L58 42Q54 48 50 48H15Q9 48 7 42Z" fill="#72928a"/><path d="M16 22H48L51 39H13Z" fill="#435650"/><path d="M22 25L19 35M33 25V35M44 25L46 35" stroke="#d6af72"/>',
 "wok":'<path d="M42 36L57 25Q60 22 56 19L40 29" fill="#bd8558"/><path d="M8 30Q11 52 28 52Q43 52 48 30Z" fill="#6f8b85"/><ellipse cx="28" cy="29" rx="21" ry="10" fill="#455d57"/><path d="M14 29Q24 33 36 29" fill="none" stroke="#b9cfc0"/>',
 "fry":'<path d="M13 28Q8 28 8 35H17M45 34H55Q57 27 48 27" fill="#ba945f"/><path d="M15 26H49L47 46Q44 52 32 52Q18 52 17 46Z" fill="#b9aa78"/><path d="M23 26V16H41V26M21 32H43M21 39H43M23 46H41M26 29V47M32 29V48M38 29V47" fill="none" stroke-width="2"/>',
 "pot":'<path d="M17 35Q5 34 6 28Q6 24 17 27M47 35Q58 34 58 28Q57 24 47 27" fill="#bc8d60"/><path d="M15 24H49L46 48Q45 53 32 53Q20 53 18 48Z" fill="#80a394"/><path d="M12 25Q18 16 32 16Q45 16 52 25Z" fill="#a9c1ad"/><path d="M28 16V12H36V16" fill="#bd8b58"/>',
 "claypot":'<path d="M12 33H19M45 33H53" stroke-width="6"/><path d="M16 26H48L46 45Q45 51 32 52Q20 51 18 45Z" fill="#b88062"/><path d="M13 27Q20 16 32 17Q44 17 51 27Z" fill="#d39f75"/><path d="M29 17V12H35V17" fill="#87614a"/>',
 "steam":'<path d="M11 26H53V46Q49 53 32 54Q16 53 11 46Z" fill="#d6ab6b"/><path d="M10 26Q15 18 32 18Q49 18 54 26Q51 32 32 33Q14 32 10 26Z" fill="#eed19a"/><path d="M16 39Q32 45 48 39M28 19V13H36V19" fill="none" stroke="#866747"/>',
 "oven":'<rect x="10" y="14" width="44" height="39" rx="5" fill="#bc8065"/><rect x="17" y="21" width="30" height="24" rx="3" fill="#465956"/><path d="M21 35H43" stroke="#f4ca85"/><path d="M18 48H45" stroke="#cf9672"/><circle cx="48" cy="18" r="2" fill="#f0c173" stroke="none"/>',
 "mix":'<path d="M9 31Q13 53 32 54Q51 53 55 31Z" fill="#9ab2a8"/><ellipse cx="32" cy="30" rx="23" ry="10" fill="#d5ddd0"/><path d="M38 12L48 15L33 40L25 35Z" fill="#c39868"/><path d="M21 43Q32 49 42 43" fill="none" stroke="#cad9cb"/>',
 "mortar":'<path d="M13 33Q15 54 32 55Q49 54 51 33Z" fill="#9ca395"/><ellipse cx="32" cy="31" rx="20" ry="8" fill="#6c8276"/><path d="M36 10Q43 7 48 13L35 40Q30 44 24 40L24 35Z" fill="#bbc0aa"/>',
}

static var _cache: Dictionary={}

static func _texture(id: String,art: String) -> Texture2D:
 if _cache.has(id):return _cache[id]
 var raw:=Image.new()
 var drawing:="<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128' viewBox='0 0 64 64'><g stroke='%s' stroke-width='2.5' stroke-linejoin='round' stroke-linecap='round'>%s</g></svg>"%[INK,art]
 if raw.load_svg_from_string(drawing)!=OK:return null
 var stamp:=raw.get_region(raw.get_used_rect())
 var scale_value:=104./maxf(stamp.get_width(),stamp.get_height())
 stamp.resize(roundi(stamp.get_width()*scale_value),roundi(stamp.get_height()*scale_value),Image.INTERPOLATE_LANCZOS)
 var tile:=Image.create(128,128,false,Image.FORMAT_RGBA8)
 tile.fill(Color.TRANSPARENT)
 tile.blit_rect(stamp,Rect2i(Vector2i.ZERO,stamp.get_size()),(tile.get_size()-stamp.get_size())/2)
 var result:=ImageTexture.create_from_image(tile)
 _cache[id]=result
 return result

static func weapon(id: String) -> Texture2D:
 var spec: Array=WEAPONS.get(id,WEAPONS["iron"])
 var art:="<path d='%s' fill='%s'/>"%[spec[2],spec[0]]
 if id=="streamfish_blade":
  art+='<circle cx="35" cy="15" r="2.2" fill="#ffd57b"/><path d="M25 43H39V46H25Z" fill="#d6a44d"/><path d="M29 46H35V55H29Z" fill="#834d34"/><circle cx="32" cy="58" r="4" fill="#4586db"/>'
 elif id=="milk_blade":
  art+='<path d="M24 4H40V10H24Z" fill="#bc4b36"/><path d="M20 23Q28 20 34 23Q39 25 44 22" fill="none" stroke="#d6b87e"/><path d="M28 30Q24 27 24 29Q24 31 27 32L29 36H35L37 32Q40 31 40 29Q40 27 36 30Q32 27 28 30Z" fill="#644032" stroke="none"/><path d="M29 45H35V57H29Z" fill="#915035"/><path d="M23 42H41L39 46H25Z" fill="#d9a747"/><ellipse cx="32" cy="58" rx="4" ry="3" fill="#f4dfb1"/>'
 elif id=="field_shield":
  art+='<path d="M32 12L45 18L47 32Q43 44 32 51Q21 44 17 32L19 18Z" fill="none" stroke="#e5d1a6"/><circle cx="32" cy="30" r="7" fill="#ecc983"/>'
 elif id in ["mill_hammer","pumpkin"]:
  art+='<path d="M20 16H44M20 22H44" fill="none" stroke="#fff1cf"/><path d="M29 41H35M29 47H35" fill="none" stroke="%s"/>'%spec[1]
 elif id in ["reed_spear","corn"]:
  art+='<path d="M32 11V28" fill="none" stroke="#fff4c5"/><path d="M29 36H35M29 42H35" fill="none" stroke="%s"/>'%spec[1]
 elif id=="moonpumpkin":
  art+='<path d="M29 39L35 43M29 46L35 50" fill="none" stroke="%s"/>'%spec[1]
 else:
  art+='<path d="M29 44H35V58H29Z" fill="%s"/><path d="M22 43Q32 37 42 43L40 47L24 47Z" fill="%s"/><path d="M33 17L32 38" stroke="#fff2d5" fill="none"/>'%[spec[1],spec[1]]
 return _texture("weapon_"+id,art)

static func kind(id: String,extent: int=128) -> Texture2D:
 var face: String={"spear":"reed_spear","shield":"field_shield","hammer":"mill_hammer","sword":"iron"}.get(id,"iron")
 if extent==128:return weapon(face)
 var key:="preview_%s_%d"%[face,extent]
 if not _cache.has(key):
  var pixels:=weapon(face).get_image()
  pixels.resize(extent,extent,Image.INTERPOLATE_LANCZOS)
  _cache[key]=ImageTexture.create_from_image(pixels)
 return _cache[key]

static func certificate(tier: int) -> Texture2D:
 var grade:=clampi(tier,0,3)
 var medallion: String=["#9eaca8","#cb946c","#aec7d0","#efd18a"][grade]
 var seal: String=[
  '<path d="M25 29H39M25 34H36" fill="none" stroke="#56716c"/>',
  '<path d="M23 25H40V30H34L32 39H28L30 30H23Z" fill="#9b613e"/>',
  '<path d="M21 32L29 39L43 23" fill="none" stroke="#526d80" stroke-width="4.4"/>',
  '<path d="M32 21L36 28L43 29L38 34L39 41L32 38L25 41L26 34L21 29L28 28Z" fill="#c78837"/>',
 ][grade]
 var art:='<rect x="10" y="6" width="44" height="52" rx="7" fill="#fcf1d6"/><rect x="15" y="11" width="34" height="42" rx="4" fill="none" stroke="#b4ab88"/><circle cx="32" cy="31" r="14" fill="%s"/>%s'%[medallion,seal]
 return _texture("certificate_%d"%grade,art)

static func cookware(method: String) -> Texture2D:
 return _texture("cookware_"+method,COOKWARE.get(method,COOKWARE["pan"]))

static func spice(name_copy: String,color: String) -> Texture2D:
 var art: String
 if name_copy=="oil":
  art='<path d="M25 8H39V15H25Z" fill="#8fa46a"/><path d="M26 15H38V24L45 30V53H19V30L26 24Z" fill="#%s"/><path d="M23 37H41V46H23Z" fill="#efe7c9"/>'%color
 else:
  art='<path d="M18 24Q18 20 24 19H40Q46 20 46 25V52Q46 56 40 56H24Q18 56 18 52Z" fill="#%s"/><rect x="19" y="12" width="26" height="11" rx="5" fill="#c1ad82"/><rect x="23" y="31" width="18" height="14" rx="3" fill="#f1e6c9"/><path d="M28 38H36" fill="none" stroke-width="2"/>'%color
 return _texture("spice_"+name_copy,art)

static func picture(parent: Node,texture: Texture2D,extent: int) -> TextureRect:
 var image:=TextureRect.new()
 image.texture=texture
 image.custom_minimum_size=Vector2.ONE*extent
 image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 image.mouse_filter=Control.MOUSE_FILTER_IGNORE
 image.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 parent.add_child(image)
 return image
