extends RefCounted

const DATA := {
 "carrot":{"name":"胡萝卜","grow_seconds":85.0,"price":9,"yield":3,"height":.61,"color":"de782f","tip":"羽状叶子下藏着橙色根茎。浇水后长得更快，别忘了拔掉旁边的杂草。"},
 "pumpkin":{"name":"南瓜","grow_seconds":125.0,"price":18,"yield":3,"height":.51,"color":"cf842e","tip":"矮矮的藤叶和有棱的果实。生长期较长，果皮转橙后就能收获。"},
 "wheat":{"name":"小麦","grow_seconds":90.0,"price":8,"yield":4,"height":.91,"color":"c8aa57","tip":"细长叶片托起金色麦穗。成片种植能看到麦浪，成熟后收下麦粒。"},
 "corn":{"name":"玉米","grow_seconds":115.0,"price":14,"yield":4,"height":1.04,"color":"e6bb38","tip":"高高的茎、宽叶和包着玉米棒的苞叶。留意叶间的小虫。"},
 "tomato":{"name":"番茄","grow_seconds":100.0,"price":13,"yield":4,"height":.66,"color":"cd493c","tip":"枝条上挂着一串串果实。幼果偏绿，成熟时渐渐变红。"},
 "cabbage":{"name":"卷心菜","grow_seconds":95.0,"price":11,"yield":3,"height":.38,"color":"91ac57","tip":"层层叶片抱成一颗菜心。杂草和虫子只会减缓生长，不会让作物突然枯死。"},
 "strawberry":{"name":"草莓","grow_seconds":110.0,"price":16,"yield":3,"height":.28,"color":"cb4b61","tip":"贴近地面的叶丛里藏着小果实。成熟后红红的，适合在前排观察。"},
 "milk_tea_tree":{"name":"奶茶树","grow_seconds":900.,"price":45,"yield":7,"height":1.30,"color":"b78555","fantasy":true,"seed_cost":5,"level":2,"tip":"幻想作物。叶盖下结出珍珠奶茶；耗时长，适合留一块长期培育田。"},
 "bread_tree":{"name":"面包树","grow_seconds":1200.,"price":52,"yield":8,"height":1.45,"color":"d49a50","fantasy":true,"seed_cost":6,"level":3,"tip":"幻想作物。枝头长出带割纹的小面包，叶子像一只托盘。"},
 "starberry":{"name":"星灯莓","grow_seconds":1600.,"price":76,"yield":6,"height":.70,"color":"6776cb","fantasy":true,"seed_cost":7,"level":3,"tip":"五角小浆果在夜色里泛着微光，长时间照料更容易得到高星品质。"},
 "moonpumpkin":{"name":"月牙南瓜","grow_seconds":2000.,"price":110,"yield":5,"height":.64,"color":"c0aad5","fantasy":true,"seed_cost":9,"level":4,"tip":"藤上结出奶紫色月牙。巨果试验有机会长成特别大的弯月。"},
 "ember_pepper":{"name":"炽焰椒","grow_seconds":105.,"price":23,"yield":3,"height":.62,"color":"e37943","fantasy":true,"seed_cost":3,"element":"fire","tip":"在向阳田多收 1 份。备战时可换成炽火斩，在敌人停顿时造成 2 点伤害。"},
 "dew_mint":{"name":"露滴薄荷","grow_seconds":90.,"price":18,"yield":3,"height":.46,"color":"75c5b4","fantasy":true,"seed_cost":2,"element":"water","tip":"在露水田多收 1 份。备战时可凝成露水护盾，挡住下一次命中。"},
 "wind_bell":{"name":"风铃花","grow_seconds":115.,"price":25,"yield":3,"height":.70,"color":"a89adb","fantasy":true,"seed_cost":3,"element":"wind","tip":"高处的小花随风摇晃。备战时可施展清风步，进行一段更长的闪避。"}
}
const DEMO := ["carrot","pumpkin","wheat","carrot","pumpkin","wheat","corn","tomato","cabbage","strawberry","corn","tomato"]
