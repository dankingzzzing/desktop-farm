extends RefCounted
## Small, transparently backed medallions for the workshop's two fusion origins.
## Fish combines the existing farm fish illustration with a water wreath.
const Goods := preload("res://scripts/cartoon_art.gd")
const TREE := "world_tree_blade"
const FISH := "streamfish_blade"
static var _cache: Dictionary = {}

const _HEAD := """<svg xmlns="http://www.w3.org/2000/svg" width="144" height="76" viewBox="0 0 144 76">"""
const _END := "</svg>"
const _TREE_ART := """
<defs>
 <linearGradient id="leaf" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#dbdf6c"/><stop offset=".49" stop-color="#78ae48"/><stop offset="1" stop-color="#3c7046"/></linearGradient>
 <linearGradient id="shell" x1="0" y1="0" x2=".9" y2="1"><stop stop-color="#fff098"/><stop offset=".33" stop-color="#ebb052"/><stop offset=".64" stop-color="#a65a23"/><stop offset="1" stop-color="#613a26"/></linearGradient>
 <radialGradient id="heart"><stop stop-color="#fff7a5"/><stop offset=".55" stop-color="#ffc33d"/><stop offset="1" stop-color="#ef8727"/></radialGradient>
</defs>
<g fill="none" stroke-linecap="round" stroke-linejoin="round">
 <path d="M72 63 C48 64 27 57 19 45 C12 34 17 25 33 20 M73 64 C100 63 124 55 125 38 Q126 27 111 20" stroke="#416741" stroke-width="3.1"/>
 <path d="M69 62 C44 59 25 54 19 40 M75 64 Q96 60 110 51 Q122 43 124 36" stroke="#d1b04b" stroke-width="1.35"/>
 <path d="M37 56 Q20 53 10 43 M107 52 Q127 49 135 37" stroke="#739243" stroke-width="1.4"/>
</g>
<g fill="url(#leaf)" stroke="#617c38" stroke-width=".65" stroke-linejoin="round">
 <path d="M25 49 Q11 49 8 38 Q19 39 25 49Z M19 39 Q10 34 12 27 Q20 28 19 39Z M22 30 Q19 20 26 16 Q29 23 22 30Z M27 25 Q31 14 39 14 Q37 22 27 25Z"/>
 <path d="M32 54 Q29 46 30 42 Q37 45 37 56Z M36 56 Q26 56 21 62 Q32 62 38 57Z M47 60 Q43 51 46 49 Q53 53 53 62Z"/>
 <path d="M93 60 Q96 51 100 49 Q102 55 97 59Z M104 55 Q113 55 117 60 Q109 61 102 56Z M114 49 Q113 39 116 35 Q122 42 117 47Z"/>
 <path d="M123 43 Q132 33 138 34 Q135 43 123 45Z M124 34 Q129 26 129 22 Q121 24 122 33Z M120 26 Q121 17 116 13 Q112 20 118 26Z M114 22 Q106 20 103 14 Q112 13 115 22Z"/>
</g>
<ellipse cx="72" cy="62" rx="16" ry="2.8" fill="#d7b250" opacity=".24"/>
<path d="M72 9 C68 19 51 27 50 41 C48 52 57 59 69 62 Q72 63 75 62 C88 57 96 48 92 36 C90 25 77 18 72 9Z" fill="url(#shell)" stroke="#e5b552" stroke-width="1.6"/>
<path d="M59 52 Q47 39 65 23 Q55 36 59 52Z" fill="#fff09a" opacity=".74"/>
<path d="M82 24 Q102 47 77 59 Q89 44 82 24Z" fill="#ba6b31"/>
<path d="M72 15 C73 27 62 32 62 42 C62 51 70 55 72 60 C77 52 83 46 82 38 C80 29 74 23 72 15Z" fill="url(#heart)" stroke="#ffe393" stroke-width="1.1"/>
<path d="M72 24 C74 34 65 37 67 45 Q68 50 72 52 C71 45 78 43 75 37Z" fill="#fff4a5"/>
<path d="M56 34 Q59 28 63 25" fill="none" stroke="#fff9ca" stroke-width="1.1" stroke-linecap="round"/>
<g fill="#ffe88e"><path d="M39 17 l1-4 1 4 3 1 -3 1 -1 4 -1-4 -3-1Z M99 30 l.8-3 .9 3 2 .6 -2 .8 -.9 3 -.8-3 -2-.8Z"/><circle cx="47" cy="26" r="1.4"/><circle cx="106" cy="43" r="1"/></g>
"""
const _WATER_BACK := """
<defs><linearGradient id="water" x1="0" y1="0" x2="1" y2=".85"><stop stop-color="#89e6ed"/><stop offset=".34" stop-color="#3e9ab6"/><stop offset=".73" stop-color="#286390"/><stop offset="1" stop-color="#6dd1d8"/></linearGradient></defs>
<g stroke-linecap="round" stroke-linejoin="round">
 <path d="M10 48 C15 60 48 68 82 66 C113 64 135 48 131 33 Q129 24 113 22 Q122 22 125 17 Q121 18 116 16 Q123 11 129 15 C141 23 140 36 134 47 C122 63 97 70 72 70 C42 70 16 63 10 48Z" fill="url(#water)" opacity=".95"/>
 <path d="M12 46 C5 28 29 17 46 14 Q51 13 57 9 Q55 15 49 17 Q61 17 66 13 Q61 20 49 20 C26 20 17 29 15 37 Q14 42 17 44 Q13 44 12 46Z" fill="url(#water)"/>
 <path d="M31 23 Q46 16 59 18 M121 54 C133 44 134 33 130 28 M39 62 Q64 69 89 64" fill="none" stroke="#c2f7ec" stroke-width="1.3"/>
 <path d="M77 12 Q93 9 106 18 Q102 12 96 10 Q107 11 112 17 M17 48 Q21 55 34 58" fill="none" stroke="#5db6ca" stroke-width="1.4"/>
 <path d="M21 27 Q13 26 11 31 Q11 24 17 22 Q23 20 21 27Z M115 17 Q114 10 109 9 Q117 8 119 12 Q121 16 115 17Z" fill="#76d0df"/>
</g><g fill="#91ddec"><circle cx="24" cy="16" r="2.3"/><circle cx="34" cy="11" r="1.25"/><circle cx="137" cy="23" r="1.6"/><circle cx="106" cy="7" r="1.3"/><circle cx="9" cy="38" r="1.1"/></g>
"""

static func texture(id: String) -> Texture2D:
 if id!=TREE and id!=FISH:return null
 if _cache.has(id):return _cache[id]
 var image:=Image.new()
 var art:String=_TREE_ART if id==TREE else _WATER_BACK
 if image.load_svg_from_string(_HEAD+art+_END,2.)!=OK:return null
 if id==FISH:
  var goods:Texture2D=Goods.texture("fish")
  var fish:Image=goods.get_image() if goods!=null else null
  if fish!=null and not fish.is_empty():
   var used:=fish.get_used_rect()
   if used.has_area():
    fish=fish.get_region(used)
    var k:=minf(153.0/float(fish.get_width()),90.0/float(fish.get_height()))
    fish.resize(maxi(1,roundi(fish.get_width()*k)),maxi(1,roundi(fish.get_height()*k)),Image.INTERPOLATE_LANCZOS)
    if fish.get_format()!=Image.FORMAT_RGBA8:fish.convert(Image.FORMAT_RGBA8)
    image.blend_rect(fish,Rect2i(Vector2i.ZERO,fish.get_size()),Vector2i(143,76)-fish.get_size()/2)
 image.fix_alpha_edges()
 image.generate_mipmaps()
 var badge:=ImageTexture.create_from_image(image)
 _cache[id]=badge
 return badge