# 桌面农场 · Q 版模型整改清单

另见[金穗会馆的模型与动作工作清单](casino-model-worklist.md)：三层、六桌、人物岗位、门外交通与五区原生实例盘点。

清单按**玩家能在游戏里看到的模型族**整理。远景代理、同个模型的颜色变体和技术节点不重复计数。本次只做农场视觉，不动赌场、战斗、经济或植物生长规则，也不改玩家存档。

## 造型和验收规则

- **先看轮廓，再看细节。** 路和泥畦是背景，门、把手、喷头是操作线索，作物、动物和房屋才是主角。缩成缩略图仍应认得门口、通道和每种设施。
- **Q 在形体，不在滤镜。** 畦肩、立柱顶、把手做圆润、有厚度；铰链放在真正的转轴旁，阀头沿实际水路。草绿、暖木、浅陶做大色块，少量黄铜提示部件；不要满地亮边和机械重复的道具阵列。
- **美术不改地块契约。** 保留地块锚点、土表接触、碰撞和行走净宽。门开闭都应符合实际交互；喷头只在真实供水时喷；升级装饰不夸大档位能力。
- **先查开放模型，再查参考，最后自制。** 记录原作者、许可、源文件、尺度、转轴、材质和实际适配。商业游戏只看官方实机与设计说明，不提取模型、贴图或声音。
- **每个已验项目配实机图。** 同机位、同光照、同状态作前后对照；有工作状态的模型再附对应实拍。未见证据不标完成，不拿概念稿当实机。

## A 批：先把农田动线做顺

| 项目 | 正式实现入口 | 验收要点 | 状态与证据 |
| --- | --- | --- | --- |
| 主路与田间便道 | [world_builder.gd](../scripts/world_builder.gd)、[ranch_layout.gd](../scripts/ranch_layout.gd) | 主路连续，碎石/草仅在边缘；旧田及扩建田的路口净宽不变 | 已验收：[田道](screenshots/farm-q-field-02-path.jpg)、[主路](screenshots/farm-q-field-02b-main-road.jpg) |
| 空畦、土缘与耕作面 | [garden.gd](../scripts/garden.gd)、[farm_soil_art.gd](../scripts/farm_soil_art.gd)、[cultivated_soil.gdshader](../shaders/cultivated_soil.gdshader) | 空畦的土缘看起来有软坡；干湿有区分，根点不浮、不埋断 | 已验收：[平视](screenshots/farm-q-field-03-soil.jpg)、[俯视](screenshots/farm-q-field-03b-soil-aerial.jpg) |
| 菜地围栏与门扇 | [ranch_gates.gd](../scripts/ranch_gates.gd)、[gate_joinery.gd](../scripts/gate_joinery.gd)、[ranch_fence_art.gd](../scripts/ranch_fence_art.gd) | 厚木件、圆顶和铰链清楚；开、关两态不遮原门道，拐角不穿地 | 已验收：[关门](screenshots/farm-q-field-04-fence-gate.jpg)、[开门](screenshots/farm-q-field-04b-open-gate.jpg)；动物圈和牧场另见下方图库 |
| 路缘与小装饰 | [world_builder.gd](../scripts/world_builder.gd)、[ranch_details.gd](../scripts/ranch_details.gd)、[boundary_work_props.gd](../scripts/boundary_work_props.gd) | 装饰有尺寸、间距变化，中间留路；不把一处拍摄当全部杂物验收 | 已验三种圆角肩石：[田道](screenshots/farm-q-field-02-path.jpg)；其余杂物待重修 |
| 门前庭院铺石 | [ranch_polish.gd](../scripts/ranch_polish.gd)、[ranch_courtyard_pavers.gd](../scripts/ranch_courtyard_pavers.gd) | 石缝不压门槛，单块轮廓略有差异；自铺砖坐标维持不变 | 已验收：[24 块铺石](screenshots/farm-q-field-07-courtyard.jpg)、[CC0 来源](farm-courtyard-paver-provenance.md) |
| 阀组、支管与喷头 | [farm_irrigation_pipes.gd](../scripts/farm_irrigation_pipes.gd)、[farm_pipe_network_scene.gd](../scripts/farm_pipe_network_scene.gd) | 沿进水、阀、出水口可以认出接管方向；供水反馈仍依真实作业 | 先前系统美术保留；A 批只核其周围地景 |
| 机具与小帮手 | [farm_automation_machinery.gd](../scripts/farm_automation_machinery.gd)、[farm_automation_bee.gd](../scripts/farm_automation_bee.gd)、[farm_care_stand.gd](../scripts/farm_care_stand.gd) | 原有档位、停靠和活动区别保留；只有看得见的改动才计入本轮 | 先前系统美术保留；A 批只核其周围地景 |

围栏各型的具体造型和实查过的 CC0 候选见[栅栏与门专项](ranch-fence-art.md)。

## 农场模型总表

已有实拍的老功能单独标为**先前验收**，不能记成这轮重做；**待**表示这次全域 Q 版还没验。表里列的是资产族和生产入口，不是改动完成数量。

| 轮序 / 模型族 | 正式入口与盘点 | 验收标准 | 审查及证据 |
| --- | --- | --- | --- |
| A · 地表与路网 | world_builder.gd、compact_land.gd、wilds_terrain.gd、ranch_layout.gd、yard_paving.gd：高程、主路、田埂、坡地、碎石、铺石 | 低机位和俯视均能走读，地表不闪、不抬高碰撞面 | 主路、田道和庭院已验；外围野地待 |
| A · 菜畦与种植配件 | garden.gd、field_trim.gd、cultivated_soil.gdshader、assets/environment/field_bed.glb：土床、畦标、种植槽、支撑件 | 干湿/空畦不混，畦间留通道，作物根点与土面吻合 | 耕作面已验；各档配件待 |
| A · 围栏与隔间 | ranch_gates.gd、gate_joinery.gd、world_builder.gd、rabbit_enclosure.gd；菜地木栏、羊栏、猪矮墙、禽网、兔网 | 匹配门轴和门高；牲畜可在对应围栏内正常活动 | 菜地及牲畜围栏已验；圈舍建筑另列 |
| A · 小型环境配件 | ranch_details.gd、ranch_polish.gd、ranch_additions.gd、boundary_work_props.gd：邮箱、箱桶、灯笼、草捆、稻草人、工具架、碎石 | 背景不抢焦点，拍摄能看出落地而非悬浮，走路不受阻 | 路肩石和庭院铺石已验；其余逐件待 |
| A · 灌溉 | farm_irrigation_pipes.gd、farm_pipe_network_scene.gd、farm_irrigation_regulator.gd、farm_irrigation_flow.gd：主线、喷头、阀、调节柜、水流 | 固定/自铺不混，待命/真喷可区分，管线有实际连接依据 | [先前管道实拍](farm-irrigation-pipeworks.md)；A 批保留设备，地景实拍不算设备重建 |
| A · 自动化和手持农具 | farm_automation_machinery.gd、farm_automation_bee.gd、farm_care_stand.gd、field_watering.gd：车、蜂、停靠座、工具台、手持浇水 | 保留升级档差和实际作业回执，手部道具不穿模 | [先前自动照料实拍](farm-automation-settings.md)；A 批保留设备，地景实拍不算机具重建 |
| B · 生产建筑外立面 | homestead_sites.gd、homestead_rooflines.gd、homestead_workstations.gd、homestead_gathering.gd、warehouse_supplies.gd：仓库、工作棚、塔仓、水罐、木料石料堆 | 在同角度能凭充实的轮廓分辨各级屋顶/入口，货物靠仓且不堵道 | B 批 [仓库外观](farm-building-tier-art.md)，[三级实拍](screenshots/building-q-01-warehouse.jpg)；塔仓与物料堆未重建 |
| B · 主屋与庭院建筑 | ranch_buildings.gd、homestead_buildings.gd、roof_visibility.gd、flower_house.gd：主屋、花房、门廊、风车、窗檐、可开顶 | 屋内可见时镜头不穿梁；外立面和等级差不靠换颜色 | B 批 [农舍门廊与工作厢](farm-building-tier-art.md)，[正面三档](screenshots/building-q-02b-house-front.jpg)与[施工](screenshots/building-q-02-workshop-phases.jpg)已拍；花房与风车独立待办 |
| B · 棚圈和喂养装备 | shelter_joinery.gd、rain_shelters.gd、nest_harvest.gd、trough_levels.gd、trough_trim.gd：牛猪兔禽居所、雨棚、窝、饲槽和饮水器 | 动物不踩空或卡入口，水量和饲料分清 | B 批 [鸡舍和五处畜棚](farm-building-tier-art.md)，六处三档已验，证据见专页；喂养器具仍待 |
| C · 室内家具与厨房 | garden_kitchen.gd、kitchen_joinery.gd、cooking_worktop.gd、cooking_tool_rack.gd、cooking_tools.gd、cooking_serving_art.gd；assets/workbench：家具、锅盘、器具、切配和装盘 | 第一人称伸手能到台面，切配到装盘都能看见真实接触，不增加限制 | 待从家具尺度和厨房内外对照开始 |
| C · 可摆放庭院道具 | yard_editor.gd、yard_catalog.gd、yard_paving.gd、yard_trim.gd、ranch_decorating.gd：地砖、屋饰、庭院家具和摆件 | 旋转后贴格、不重叠，旧档位置不变 | [旧院落说明](yard.md)；待逐类新实拍 |
| C · 肥料和收储配件 | compost_yard_model.gd、warehouse_supplies.gd、farm_storage.gd；assets/farm_compost：堆肥、筐、托盘、货堆、容器 | 盖子避开铰链，空/满靠实际状态；货物落在容器内 | [先前堆肥实拍](farm-field-art.md)；仓储和其他容器待 |
| D · 野外植被与地景 | world_builder.gd、forest_garden.gd、meadow_margins.gd、lake_margins.gd；assets/environment：草、灌木、树、野果菇、岩石、蕨与落叶 | 先做树冠剪影，与草和地面层次分开；远处不呈重复栅条、不过量重叠 | 待从已核对地表基线做树冠与低植被 |
| D · 作物、果园和采收物 | crop_meshes.gd、crop_*_art.gd、garden.gd、fruit_forms.gd、apiary_scene.gd：14 种四期、变体、果树、采收物、杂草和虫 | 阶段/品种要能一眼区分，保留根点和田埂宽度；奇幻作物不被通用库替换 | [原 14 种四阶段实拍](crop-rebuild.md)已先前验收；不算这两批重建。果园与采收物待 |
| E · 人物、衣着与手部 | field_avatar.gd、farmer_clothes.gd、field_wardrobe.gd、field_gestures.gd、skeletal_gait.gd：玩家、衣装、一/三人称手部与姿态 | 用已稳定地表做站、走、跑、转身和实际劳作相机对照 | 待，地表和场景比例确认后再做 |
| E · 动物与伴宠 | animal.gd、coat_geometry.gd、family_follow.gd、duck_locomotion.gd、companion_work_pose.gd；assets/animals：牛羊、羊驼、山羊、猪、鸡/小鸡、鸭、兔、狗猫、马、鹿 | 幼崽形体不能只是成体同比缩小；走路、进窝和跟随均要验脚点 | 待，先确认圈舍尺度与动物动作基线 |
| F · 水岸、桥船与生物 | valley_stream.gd、lake_harbor.gd、duck_waterways.gd、water_sleeves.gd、puddle_reflections.gd：池塘、河岸、桥栈、水草、船、浪、雨地 | 日夜/雨天都不穿岸，不把水面反射代理拍成实物 | 待同机位核对岸、船、水面 |
| F · 钓鱼和水生道具 | fishing_fish_model.gd、fish_school.gd、river_turtles.gd、fishing_creel.gd、fishing.gd；assets/fishing：原鱼、鱼群、龟、竿、饵、鱼篓 | 水下与上岸尺寸一致，握杆和鱼到篓的接触清楚 | 待按钓鱼阶段与水域验 |
| F · 交通及外围服务点 | pickup_visual.gd、pickup_contact.gd、pickup_garage.gd、town_market.gd、outpost_view.gd：皮卡、载货、车库、城镇市集、农场分站 | 轮胎贴地、可装卸，第一人称能辨入口，车辆和道路容量不缩水 | 待验证实车动线和各处分站 |

## 公开参考与资产取舍

| 参考 | 对这座农场的用法 |
| --- | --- |
| [《Dinkum》Steam 官方页](https://store.steampowered.com/app/1062520/Dinkum/)和[官方农田画面](https://clan.fastly.steamstatic.com/images/35352186/06bdf2f5ae5ab9be2bd99e993972e33fa3044346.png) | 借鉴低机位下耕地、通道、围栏的层次，不照搬澳洲生态或布局。 |
| [《Farm Together 2》Steam](https://store.steampowered.com/app/2418520/Farm_Together_2/)与 Milkstone [#37 路面/喷头](https://www.milkstonestudios.com/2024/08/farm-together-2-early-access-update-37/)和[#90 栅栏朝向](https://www.milkstonestudios.com/2025/05/farm-together-2-early-access-update-90/) | 借鉴扩建区组合的统一性、转弯按实际朝向摆放，不移植其喷头间距。 |
| [《Rusty's Retirement》Steam](https://store.steampowered.com/app/2666510/Rustys_Retirement/) | 浇、收、播的分工清楚。只借机具识别思路，不复制助手造型。 |
| [3DAssets.dev Split Rail Fence](https://3dassets.dev/assets/cozy-farm-and-homestead-split-rail-fence-08048406)、[Farm Gate](https://3dassets.dev/assets/cozy-farm-and-homestead-farm-gate-3e3d5141)、[Raised Field Bed](https://3dassets.dev/assets/cozy-farm-and-homestead-raised-field-bed-170243a9) | 发布页均标 CC0。围栏 2.12 × 1.10 × 0.12 m / 48 三角面；静态门 2.16 × 1.30 × 0.23 m / 72 面；畦床 2.10 × 0.20 × 4.10 m / 60 面。本作田栏高 0.57 m、门口宽 1.35 m，按坡面铰接；长方木框也会变更土缘和根点。用来核对造型，不整件替换。 |
| [3DAssets.dev Harvest Basket](https://3dassets.dev/assets/cozy-farm-and-homestead-harvest-basket-4ad0195c)、[Quaternius Crate](https://poly.pizza/m/oTD0P0yGLG) | 发布页 CC0。约 0.70 × 0.67 m 的篮子（116 三角面）优先考虑放仓库或室内，不往窄田埂塞；木箱待比对现有尺度和材质。二者是候选，不宣称已导入。 |
| [Quaternius Stylized Nature MegaKit](https://quaternius.com/packs/stylizednaturemegakit.html)、[Farm Buildings](https://quaternius.com/packs/farmbuildings.html)、[Farm Animal Pack](https://quaternius.com/packs/farmanimal.html)、[Kenney Nature Kit](https://kenney.nl/assets/nature-kit) | 作者发布的 CC0 候选。树、岩石和低植被逐件比剪影，建筑验门宽地台，动物需比对骨骼和动作，不直接换整包。 |
| 项目已有 CC0 [阀体](../assets/farm_irrigation/CREDITS.md)、[机具与手耙](../assets/farm_automation/CREDITS.md)、[工蜂](../assets/farm_worker/CREDITS.md)、[堆肥桶](../assets/farm_compost/CREDITS.md) | 保留来源记录，优先在已工作的装备上改组合件或外壳。外观变化不等于换掉底盘、动画或工作逻辑。 |

## A 批实机对照

对照基线为 `44913f9`。两侧用同一机位、光照和田区状态，来自 Windows Vulkan 的正式场景；测试只用临时存档。

![全景：围栏、通道与田畦的层次](screenshots/farm-q-field-01-overview.jpg)

![关闭：拱梁、斜撑、铜拉环](screenshots/farm-q-field-04-fence-gate.jpg)

### 全部 14 张图

| 对照 | 看什么 |
| --- | --- |
| [01-overview](screenshots/farm-q-field-01-overview.jpg) | 全景：围栏、通道与田畦的层次 |
| [02-path](screenshots/farm-q-field-02-path.jpg) | 田间浅砂道和圆角路肩石 |
| [02b-main-road](screenshots/farm-q-field-02b-main-road.jpg) | 主路压实双车辙 |
| [03-soil](screenshots/farm-q-field-03-soil.jpg) | 平视圆肩、浅沟与作物接地 |
| [03b-soil-aerial](screenshots/farm-q-field-03b-soil-aerial.jpg) | 俯看空畦、干湿耕地及原有间隔 |
| [04-fence-gate](screenshots/farm-q-field-04-fence-gate.jpg) | 关闭：拱梁、斜撑、铜拉环 |
| [04b-open-gate](screenshots/farm-q-field-04b-open-gate.jpg) | 开启：门扇沿原轴转动，门道净宽不变 |
| [07-courtyard](screenshots/farm-q-field-07-courtyard.jpg) | 农舍门前异形磨圆铺石 |
| [08-sheep](screenshots/farm-q-field-08-sheep.jpg) | 羊栏：圆顶浅拱疏板 |
| [08b-pigs](screenshots/farm-q-field-08b-pigs.jpg) | 猪圈：更低、更密的护板 |
| [08c-poultry](screenshots/farm-q-field-08c-poultry.jpg) | 禽圈：木框经纬网 |
| [08d-rabbits](screenshots/farm-q-field-08d-rabbits.jpg) | 兔院：菱形网 |
| [08e-cattle](screenshots/farm-q-field-08e-cattle.jpg) | 牛栏：厚木双横档 |
| [08f-outpost](screenshots/farm-q-field-08f-outpost.jpg) | 仓后牧场：圆木横档和可用入口 |

## A 批复验和性能边界

- 道路：生产入口 **92/92**，Vulkan 亮度剖面 **28/28**。比较两道压实辙和旁边的泥肩、草心，横道不能抢主路，也不能把路外草面一起染色。
- 田畦：兼容性 **17/17**；117 个采样点与原植株接触面最大偏差 **0.21 mm**。单畦网格从 8,096 降至 3,392 三角面，不等于已测得帧率提升。
- 围栏：生产门轴、点选、通行及各围栏 **76/76**。自动化巡护、六区净空 **77/77**，灌溉世界 **50/50**，搬家 **42/42**，开放农地 **128/128**。
- 庭院：24 块原位石板，5 种共享网格；在实际渲染器下检查单独与合批实例，**101/101**。

A 批没有重做建筑、家具、作物、动物、灌溉或机具。B 批完成仓库、农舍工坊和圈舍各档外立面，见[三档建筑整改与实机图](farm-building-tier-art.md)。再下一批建议先做室内家具与厨房，统一人手高度、台面净空和收纳尺度，再处理树冠、人物和动物。
