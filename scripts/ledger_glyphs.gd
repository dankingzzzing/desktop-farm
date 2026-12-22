extends RefCounted

# One small vector atlas for the ledger, not fourteen unrelated item portraits.
const PATHS := {
 "OpenRoadPlanner":"M4 20L9 4m6 0 5 16m-9-2 .3-2m.5-4 .3-2m.4-4 .1-1",
 "OpenBuildingEditor":"M3 11l9-7 9 7M6 10v10h12V10m-8 10v-6h4v6",
 "OpenGardenStudio":"M5 19c4-6 6-8 12-14m-9 9c-4 0-6-3-5-6 4 0 7 2 5 6zm4-4c0-4 3-7 8-7 0 4-3 8-8 7z",
 "OpenHomesteadJournal":"M3 5q5-2 9 1 4-3 9-1v14q-5-2-9 1-4-3-9-1zm9 1v14",
 "OpenRanchJournal":"M5 8h14l-1 12H6zm3 0q0-5 4-5t4 5m-7 6 2 2 4-4",
 "OpenOutpostManagement":"M5 16l4-8 4 8m-9 4h16m-8-4 4-10 5 10",
 "OpenPickupGarage":"M2 6h12v10H2zm12 4h4l3 4v2h-7m-6 2a2 2 0 1 1-4 0 2 2 0 1 1 4 0m12 0a2 2 0 1 1-4 0 2 2 0 1 1 4 0",
 "OpenValleyStory":"M3 18l6-9 4 5 3-8 5 12zm2-13h4",
 "OpenKitchen":"M4 12h14v4q0 4-4 4H8q-4 0-4-4zm14 1h4M8 8c-2-2 2-2 0-5m5 5c-2-2 2-2 0-5",
 "LocateForgeWorkshop":"M2 8h20l-4 5h-5l1 4 3 2H6l3-2 1-4H6z",
 "OpenFishingBook":"M3 12q6-9 14 0-8 9-14 0zm14 0 5-5v10zM7 11h.1",
 "OpenFishingMerchant":"M3 20l12-14q3-3 5 0v9q0 4-3 4-3 0-3-3l2 1",
 "OpenTownNewspaper":"M3 6h18v13H3zm1 1 8 6 8-6",
 "OpenMarketQuotes":"M4 4v16h17M7 15l4-5 4 2 6-7"
}
static var _icons: Dictionary={}
static func get_icon(route: String) -> Texture2D:
 if _icons.is_empty():
  var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="672" height="48" viewBox="0 0 336 24"><g fill="none" stroke="#526d59" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">'
  var col:=0
  for id in PATHS:
   svg+='<path transform="translate(%d 0)" d="%s"/>'%[col*24,PATHS[id]]
   col+=1
  svg+='</g></svg>'
  var img:=Image.new()
  if img.load_svg_from_string(svg)!=OK:return null
  var atlas:=ImageTexture.create_from_image(img)
  col=0
  for id in PATHS:
   var piece:=AtlasTexture.new()
   piece.atlas=atlas;piece.region=Rect2(col*48,0,48,48);piece.filter_clip=true
   _icons[id]=piece
   col+=1
 return _icons.get(route)
