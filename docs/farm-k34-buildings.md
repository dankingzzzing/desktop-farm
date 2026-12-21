# 农场建筑总册：从门口看见用途｜K34

想比较模型而不是材质，先看房屋的黑色剪影，再从玩家眼高看入口。仓库满级应能看见货棚和分拣厢，兔舍的入口却应贴近地面；两者都挂一排灯，不等于两者都升级了。

**盘点结果：20 个建筑地点，11 个具备分档外观，另 9 个为固定形态、开垦地块或独立目的地。** 这是按玩法地点去重的数目，不是 20 个独立 GLB、20 栋可入房屋或 20 项本轮重制。三座外牧棚和草地棚复用同一 `shelter_meadow.glb`。主屋与其工作厢、厨房与出餐台、会馆与其三层分别只算一次；农田与水塔另列为基础设施。此处核对的是源码注册/生成与已有图证，不能当作逐处游玩过的报告。

[机器可读清单（TSV）](farm-k34-building-index.tsv) · [尺寸、迁移与 K33 对照照](farm-k33-buildings.md) · [建筑包实测尺寸与许可](farm-building-tier-art.md) · [会馆内部另册](casino-model-worklist.md)

## 按地点核对

卡点写的是可重复的验收动作，不代表这次已经录下了动物的每个动作。“旧图”只证明其拍到的内容。完整档位名、入口净宽与施工状态对照见 K33 的对应编号。

| 地点 | 结构状态 | 玩家怎么核对 | 证据 |
|---|---|---|---|
| **A01 农舍与附属木工间** | 0／I–III；另有萤铃花窗皮肤 | 玩家开正门进入独立室内，再由同门返回；核满级工作厢侧面。[代码](../scripts/farmhouse_visit.gd) | [外观分档](screenshots/k33-farm-buildings/house-tiers.webp) |
| **A02 仓库、卸货雨棚与分拣厢** | 0／I–III | 前场预留与出货；看得见仓门不等于有可走入的室内。[代码](../scripts/homestead_sites.gd) | [旧档附厢](screenshots/building-q-01b-warehouse-annex.jpg) |
| **A03 庭院厨房及设备厢** | 0／I–III | 踏上平台到操作台，下厨看同一空间中的炉具；不切到虚构的屋内。[代码](../scripts/garden_kitchen.gd) | [III级旧图](screenshots/kitchen-shell-3.jpg) |
| **A04 风车磨坊与粮塔** | 0／I–III | 从坡路抵磨台；让叶轮运行，磨台与附属粮仓同时可见。[代码](../scripts/homestead_sites.gd) | [K34 实景，I–III 见下](screenshots/k34-building-catalog/A04-mill-3.webp) |
| **A05 可搬花房** | 单座 I–III；可收起 | 在朝向改变的位置种花、成熟、采收；种植前不能显示盛花。[代码](../scripts/flower_house.gd) | [现存外观](screenshots/flower-house-botany-exterior.jpg) |
| **A06 鸡舍与育雏厢** | 0／I–III；独立鸡舍等级 | 鸡走坡道、归巢与外侧收蛋；查接地点、坡道及檐高。[代码](../scripts/rain_shelters.gd) | [K34 三级巢窗](screenshots/k34-farm-buildings/coop-after-3.webp) |
| **A07 奶牛棚** | 0／I–III；共享畜棚等级 | 牛饮水与入棚，站在正门和侧面看出干草棚用途；不另造喂料触发。[代码](../scripts/homestead_sites.gd) | [K34 三档实景](screenshots/k34-farm-buildings/cattle-tiers.webp) |
| **A08 绵羊棚** | 0／I–III；共享畜棚等级 | 回到各自卧位；侧墙不能盖住羊毛轮廓。[代码](../scripts/homestead_sites.gd) | [旧等级图](screenshots/building-q-05-sheep.jpg) |
| **A09 猪棚** | 0／I–III；共享畜棚等级 | 离开泥地转回低檐休息位，不能穿前墙。[代码](../scripts/homestead_sites.gd) | [旧等级图](screenshots/building-q-06-pigs.jpg) |
| **A10 兔棚** | 0／I–III；共享畜棚等级 | 以兔的眼高看入口与落脚，再以玩家眼高看低檐；不堵原先避雨槽位。[代码](../scripts/homestead_sites.gd) | [K34 院外实景](screenshots/k34-farm-buildings/rabbit-yard-after.webp) |
| **A11 草地棚（羊驼棚）** | 0／I–III；共享畜棚等级 | 长颈动物抬头和转身时不碰新增构件；保护高檐与通道。[代码](../scripts/homestead_sites.gd) | [旧等级图](screenshots/building-q-08-meadow.jpg) |
| **B01 独立铸剑坊** | 固定开放棚 | 从实路进棚，走到工作台使用；台面、熔炉与淬水区可区分。[代码](../scripts/forge_workshop.gd) | [第一人称旧图](screenshots/forge_first_person.jpg) |
| **B02 仓后奶山羊牧场棚** | 未开／开垦；共用基础棚壳 | 核地块服务柜、入口与奶山羊饮水位；未开垦仅见未开发物。[代码](../scripts/outpost_view.gd) | [K34 仓后棚现场](screenshots/k34-building-catalog/B02-warehouse_pasture.webp) |
| **B03 南原牛牧场棚** | 未开／开垦；共用基础棚壳 | 从南原本区入口走到牛饮水处，勿用奶山羊照片代替。[代码](../scripts/outpost_view.gd) | [K34 南原棚现场](screenshots/k34-building-catalog/B03-south_pasture.webp) |
| **B04 东坡绵羊牧场棚** | 未开／开垦；共用基础棚壳 | 从东坡门口观察实际归棚路径；不把同壳记成第四种模型。[代码](../scripts/outpost_view.gd) | [K34 东坡棚现场](screenshots/k34-building-catalog/B04-east_pasture.webp) |
| **B05 猫窝** | 固定 | 由门前伴宠区拍猫到自己休息位的动作；不属于玩家可进室内。[代码](../scripts/world_builder.gd) | [K34 猫窝近景](screenshots/k34-building-catalog/B05-cat.webp) |
| **B06 犬舍** | 固定 | 单独拍犬转身、归窝；不拿猫窝截图充数。[代码](../scripts/world_builder.gd) | [K34 犬舍近景](screenshots/k34-building-catalog/B06-dog.webp) |
| **B07 岸边鸭舍及便道** | 固定 | 鸭子游近、落脚、上岸入舍；贴水与坡面不断层。[代码](../scripts/world_builder.gd) | [K34 岸边鸭舍](screenshots/k34-building-catalog/B07-duck.webp) |
| **B08 金穗会馆** | 室外、门厅、三层；并非三级建造 | 抵达、入场、按电梯、由同层行走；会籍与解锁不另计新楼。[代码](../scripts/casino_visit.gd) | [既有电梯动作](screenshots/k32-casino-model-index/lift-key-contact.webp) |
| **B09 玉石切割工坊** | 固定，七个候选落点 | 沿实际道路走到棚台看石、切割、鉴定；没空地则隐藏，不强挤。[代码](../scripts/lapidary_workshop.gd) | [棚台动作](screenshots/k33-farm-buildings/05-workshop-appraised.webp) |

### 为什么不能照着资产目录数房子

1. [建造规则](../scripts/homestead_buildings.gd)有七个键：`house/fields/coop/warehouse/barns/kitchen/mill`；其中一个是农田，`barns`一次控制五处动物棚，鸡舍另算。[视觉层](../scripts/homestead_sites.gd)分清已竣工程度、施工阶段与预览；试穿更高档外形不能改变入住、工作或通行资格。
2. [世界生成](../scripts/world_builder.gd)循环装载六种圈舍、两种伴宠窝及独立鸭舍；[外牧地](../scripts/outpost_view.gd)分别生成三处 `Developed` 子树，未开垦时只显示清理前布景。外牧棚同时受其父地块可见性与基础畜棚外观状态影响，不是三条独立三级升级链。
3. [花房](../scripts/flower_house.gd)是可搬动且至多一处的特殊庭院建筑；收起与未摆放都不等于升级丢失。[石坊](../scripts/lapidary_workshop.gd)优先复用已选的安全落点，再尝试其余候选；七处都受阻时不生成可操作建筑。
4. 山坡磨坊有真实叶轮和操作点；**没有可进入的房间就不标“可进”**。铸剑坊和庭院厨房是实际可走上去的开放式工作棚。农舍是可通过正门进入的独立室内；会馆则有独立抵达与楼层流程。精修试穿与材料预览都不算新的建筑地点。

## 也要做，但不要算作又一栋房

| 附属空间／设施 | 从哪里生成 | 需要拍什么 |
|---|---|---|
| 三档菜田的门廊、田间水塔及阀门、水管和喷头 | [建筑表现](../scripts/homestead_sites.gd)、[铺设记录](farm-irrigation-pipeworks.md) | 区分管道未接通、阀门关和通水；水塔不是磨坊旁的粮塔。 |
| 溪流水车与独立支架、北湖栈桥与停船点 | [溪流](../scripts/valley_garden.gd)、[栈桥](../scripts/lake_harbor.gd) | 同镜头核转轮与静止支架，分别拍真正的上船和靠岸点；不画一座游戏里不存在的跨溪桥。 |
| 蜂场蜂箱、田间自动化设备座、堆肥箱、农具架 | [蜂场](../scripts/apiary_scene.gd)、[堆肥](compost-workface-k22.md)、[其他设施](farm-model-worklist.md) | 蜜蜂进出、真有蜂蜜才收；工蜂泊位不是蜂箱。物料状态的变化只按真实数量表现。 |
| 围栏与门、地块道路、仓库堆垛、谷仓和蓄水配件 | [围栏](pasture-gate-crests.md)、[铺装](../scripts/yard_paving.gd)、[仓库](../scripts/homestead_warehouse_art.gd) | 从门外走到屋内或工作点；保留畜种净空，以及旧档迁移后的可达性。 |
| 鸢尾喷泉与蔷薇花车 | [物品注册](../scripts/ranch_journey.gd)、[独立造型](../scripts/flower_house_view.gd) | 这是庭院里可摆放的真实 3D 景观：花房、花车与带水面的喷泉使用同一个工厂的不同分支，不可将它们一并宣传为可住花房。 |
| 车库、小镇市场、庭院工坊菜单 | [车库 UI](../scripts/pickup_garage.gd)、[市场](../scripts/town_market.gd)、[庭院目录](../scripts/yard_catalog.gd) | 车库有实际停车位和车，但不能从 UI 名推断存在可进入的车库；同理不虚构整座可步行的市场。 |

## 素材决策：先看合适的公开模型，再考虑自己画

| 选型组 | 已有模型／可核的候选 | 为什么这样做 |
|---|---|---|
| 房屋与货口、牛羊猪兔鸡舍及外牧棚 | 本地既有 GLB 见 TSV。[Quaternius 作者包](https://quaternius.com/packs/farmbuildings.html)、[开放棚单件](https://poly.pizza/m/ZIdWHxYsUv)、[3DAssets 山墙谷仓](https://3dassets.dev/assets/cozy-farm-and-homestead-gable-barn-8ae6a2dd)均为候选而非本轮新导入；既有单件核验详见[尺寸表](farm-building-tier-art.md)。 | 开放棚合并为单网格，不能按级分别显隐；候选谷仓比现有牛棚占地更大。保留基础壳与动物休息点，在原节点下加有独立轮廓的结构。既有未附作者记录的 GLB 不改称 CC0。 |
| 操作棚、花房、磨坊和屋内 | [Kenney 的 Godot 模块化 GitHub 示例](https://github.com/KenneyNL/Starter-Kit-City-Builder)用于对照模块拆分；模型包许可与仓库代码许可分别核对。既有风车转子、磨坊粮塔、田间水塔按现有项目入口保留。 | 炉台高度、转轴、推门净空和舞台镜头已经与玩法对齐。没有新几何证据，不写成本轮已改。 |
| 宝石工坊 | [CoffeeBotGames 作者的 Low Poly Gems](https://coffebotgames.itch.io/low-poly-gems)只作为可下载模型候选；现有棚架、台面和鉴定结果仍由项目程序生成。 | 店内显示原石时不能把结果提前露出来。模型导入要先测原点、朝向和尺寸，再接已有状态，不能从素材包的总件数宣称已经全部使用。 |
| 远端会馆与宠物居点 | 会馆详见[角色／器具／房屋另册](casino-model-worklist.md)。猫、狗、鸭等基础壳均列出本地文件，未确认逐件授权前不另行分发为模型包。 | 以原有角色经过、归位、转身姿势选择形体；任何来源不清的新模型不纳入仓库。 |

### 针对本轮三种圈舍的取舍

- **兔棚**：作者发布的 [Innerscene 双层兔舍](https://www.innerscene.com/tools/library/3d-parts/rabbit-hutch-two-tier-deb4d041)（CC0，1.620 × 0.790 × 1.545 m）比本作净高 1.40 m 更高；[带跑道版本](https://www.innerscene.com/tools/library/3d-parts/rabbit-hutch-two-storeys-with-run-6806cce1)虽矮到 1.333 m，网围仍会封住已有动线。保留六个已有卧位，选低矮分窝与错落踏面，整件未导入。
- **牛棚**：Quaternius 开放棚可参照宽梁与深檐，不能把整体导入等同已适配。本作草檐进深从约 0.43 m 变成 1.17 m，侧撑固定在已有边框，原六个休息位不动。[结构生成](../scripts/cattle_loading_eave.gd) · [同机位改前／改后](screenshots/k34-farm-buildings/cattle-eave.webp)。
- **鸡舍**：[Quaternius 作者合集](https://poly.pizza/bundle/Farm-Buildings-Bundle-ppbnhEfNEt)中的 ChickenCoop 用于看坡道、盒体和巢位比例。现有外侧集蛋点与内部睡位是硬约束，不换整栋壳。[集蛋窗生成](../scripts/coop_nest_window.gd) · [二级原貌](screenshots/k34-farm-buildings/coop-before-2.webp)／[本轮](screenshots/k34-farm-buildings/coop-after-2.webp)。
- **石坊下轮**：[《LAPIDARY: Jewel Craft Simulator》Steam 页面](https://store.steampowered.com/app/2539820/)用于看原石到逐面切割的可视反馈；[KayKit 作者 GitHub 模块包](https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0)及其[许可](https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0/blob/main/LICENSE.txt)可用于比较工棚体块。六边形整底座与现有矩形台不合，均未据此新导入。
- **Steam 造型原则**：[《Tiny Glade》](https://store.steampowered.com/app/2198150/Tiny_Glade/)看屋顶、门与墙如何衔接，[《Coral Island》开发者建筑更新](https://blog.stairwaygames.com/post/august-2023-dev-update)区分建筑样式和等级，[《Farm Together 2》](https://store.steampowered.com/app/2418520/Farm_Together_2/)对照农事与布置的关系。这里取设计原则，不把商店页图片混入游戏实拍。

## 同一地点要看清什么

磨坊的窗与叶轮必须完整入画，旁边三级粮塔才不会误认成另一座磨坊。三个档位保持相同镜位：
[一级磨坊](screenshots/k34-building-catalog/A04-mill-1.webp) · [二级磨坊](screenshots/k34-building-catalog/A04-mill-2.webp) · [三级磨坊](screenshots/k34-building-catalog/A04-mill-3.webp)。

![三张磨坊等级、三个外牧棚、猫犬鸭舍的原生场景实拍对照](screenshots/k34-building-catalog/overview.webp)

上排从左至右：磨坊 I／II／III；中排：仓后／南原／东坡三处已开垦的牧棚；下排：猫窝／犬舍／鸭舍。三处外牧棚看起来相同不是漏图：它们在不同坐标使用同一个基础壳，图中围栏、岸线与背景可以对照。**这些是固定观察相机的建筑实景，不是玩家走访、动物入住动画或通关录像。** [独立截图夹具](../tests/k34_building_catalog_photos.gd)使用独立存档、已有建筑状态与实际世界生成代码，拍摄九张 1200 × 800 帧。对照图只排版，不替换画面模型。

兔舍另有[院内通道旧貌](screenshots/k34-farm-buildings/rabbit-aisle-before.webp)／[新版](screenshots/k34-farm-buildings/rabbit-aisle-after.webp)。[独立通行回归](../tests/k34_shelter_entry.gd)对照 K33/K34：兔、牛、鸡的 20 个不同卧位 × 4 档、1,188 个门口碰撞采样与 18.388 m 第一人称步行签名一致，267/267。80 次卧位采样不等于 80 个不同卧位。

## 逐批验收顺序

| 批次 | 优先级与范围 | 不通过就返工的条件 |
|---|---|---|
| 1 · 兔棚／牛棚／鸡舍 | 同一笔“畜棚”升级，在两个物种上有不同用途：兔棚贴地分窝，牛棚有高置深装草檐。独立的鸡舍凭真实集蛋窗与育雏格识别，不复制畜棚手续。 | 各自拍 I／II／III 同角度，并单拍侧脸与通道；如果只能凭颜色辨档、兔子走不过低檐或牛的饮水点被挡，就不能算完成。 |
| 2 · 仓库／厨房／风车 | 依次比较货物、饭菜、谷物如何进入、加工、离开。A04 全三级同机位已补，下一步核对玩家在磨台投料的动作。 | 如果第一人称站在门前看不清实际动作，或转动叶轮扫过路径，不能只拿远景交付。 |
| 3 · 牧棚与小窝 | 逐个核鸡、羊、猪、羊驼；再按三座外牧地、猫、犬、鸭各录一条真实路线。 | 不同地点不借用同张图；现在七处均有建筑实景；鸭舍的新近照仍不能代替鸭子上岸的连续动作。 |
| 4 · 花房、门户与附属设施 | 从种植、成熟、收花拍同一花房；花房旋转和搬家后仍可操作。回看两端的主屋、独立石坊及院内空地。 | 皮肤预览／付款／读档必须与建筑等级分开。没有房间或升级键，不凭设计图编造功能。 |

### 什么算完成

图证分三类：历史实机（上表标注范围）、本轮新实拍（独立注明是造型对比还是仅环境补拍）、尚缺的动态动作。运行树列出了什么与屏幕实际看得见什么不是一回事。拍摄比较须固定镜头高度、视角和日期／光照，保留身份、档位与朝向，另附实际工作动作或可达路径；不得用图库或参考游戏截图冒充本作实拍。
