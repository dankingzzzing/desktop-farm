# 农场建筑图鉴与验收清单｜K33

新版：[逐栋来源、真实交互和待拍镜头（K34）](farm-k34-buildings.md)。

**先分清升级和换装。** 从帐篷建成小屋，是升级：能进屋了，屋顶和空间都不同。把建好的家打扮成自己的样子，是换装：门槛、通道、室内和原有经营能力不该改变。最值得花钱的外观应当在傍晚回家时一眼就看得出，而不是等玩家凑近找颜色差异。

这份清单从实际生成入口盘点 K32 基线，再单列 K33 新工坊。表中的“实拍”均链接已有的游戏画面；**旧实拍不是本轮重拍，源码列出动作也不等于动作已重验**。单位为游戏米；“占地”“主体外框”“台面”“保留净空”分别标注，不能互相替代。同一房子每根柱子、六种角度、三处复用不算六种模型。

## 一、能升级的农场建筑

农庄工程由 [homestead_buildings.gd](../scripts/homestead_buildings.gd) 定义七个升级键，其中 `fields` 是地块工程，`barns` 同时管理五种棚。鸟舍不跟这五棚共用等级。场景在 [world_builder.gd](../scripts/world_builder.gd)、[homestead_sites.gd](../scripts/homestead_sites.gd) 和 [ranch_additions.gd](../scripts/ranch_additions.gd) 装配。**GLB** 指项目已有网格文件，不等于新抓取、第三方作者或者 CC0；**程序构造**指由本作脚本搭几何。

| 编号 / 对象 | 从远处能看见的结构与模型来源 | 真正会发生的动作 / 不能挡住的地方 | 游戏画面与检查余项 |
|---|---|---|---|
| A01 农舍、附属木工间 | 0 帆布营地 → I 杉木小屋 → II 带顶工作门廊 → III 晴窗侧厢。基础 cottage.glb；门、挂架、工作厢程序构造，工作台复用既有 Kenney 模型。移动占地基准 4.36 × 4.55 再乘 1.05，III 侧厢另有 1.32 × 2.12 预留。 | 真实门扇开启，第一人称能进入独立室内，也要能从搬家后的同一门口回来。木工间不是铸剑坊；窗内的台子不是新制作点。 | [三档正面](screenshots/building-q-02b-house-front.jpg) · [开门](screenshots/farm-k19-02-door-opening.jpg) · [三级室内](screenshots/farm-k19-06-cottage-III-workroom.jpg) · [搬迁回程](screenshots/farm-k19-07-cottage-III-moved-door-return.jpg) |
| A02 仓库、装卸雨棚、分拣厢 | 0 露天收货 → I 木板仓 → II 圆拱装卸口 → III 独立分拣厢与高屋顶；farm_warehouse.glb 加程序梁架。移动基准 5.10 × 3.98，侧厢另留 1.68 × 2.20。 | 分箱、预留和出货在原作业点；必须让推车、材料和玩家分别有空间。货口可读并不等于可进入室内。 | [三档](screenshots/building-q-01-warehouse.jpg) · [货厢近景](screenshots/building-q-01b-warehouse-annex.jpg) |
| A03 庭院厨房、出餐台、设备厢 | 0 待建 → I 木棚 → II 砖炉山墙 → III 高侧窗餐坊；开放工作面、厨具、檐顶都是程序构造。底板 3.45 × 2.75，前坡道半宽 0.78。 | 走上原坡道，在灶台操作；锅盖、匙、蒸汽与炉火保留真实烹饪状态。这里是敞口灶房，不虚构一扇门。 | [一级](screenshots/kitchen-shell-1.jpg) · [二级](screenshots/kitchen-shell-2.jpg) · [三级](screenshots/kitchen-shell-3.jpg) · [三级台面](screenshots/kitchen-worktop-3.jpg) |
| A04 风车磨坊、磨台、粮塔 | 0 废磨台 → I 木磨坊 → II 连轴风车 → III 石磨粮仓。windmill.glb 自带 Rotor；基脚、升阶件、磨盘另组装，III 塔仓用项目现有 CC0 GLB。锚点 (−25.5, −17.4)，塔仓另留 1.96 × 1.28。 | 分清迎风的风翼和实际磨粉作业；投料口在磨坊外，不是可进屋的地窖。新屋檐不能扫到风翼。 | [规则与视觉装配](../scripts/homestead_sites.gd) · **缺正、侧两角度的同机位分级专拍**。 |
| A05 可搬花房 | 独立于农庄七键：I 育苗花台 → II 玻璃暖房 → III 蔷薇花房。程序构造，底座 2.04 × 1.57；场地登记半径 1.36。 | 播种到开花由真实盆栽表现；搬迁、旋转和收花与室内通行是两回事。无花时不要用假盛花表现收益。 | [从花房外看成熟鸢尾](screenshots/flower-house-botany-exterior.jpg) · [花卉实拍及模型](flower-house-botany-art.md) |

### 六个常住圈舍，逐栋而不是按贴图计数

[六种基础网格](../assets/environment)（shelter_*.glb）配合[升阶外装](../scripts/shelter_exterior_q.gd)。I 露出圆弧入口，II 加厚卷檐，III 增设专属通风冠；零档为空场。下面的数是**棚体宽 × 深，不是围院尺寸**。[地面、净高、动物床位](../scripts/ranch_layout.gd) 和[避雨入棚顺序](../scripts/rain_shelters.gd)仍是动作依据。

| 编号 / 对象 | 占地、结构差别 | 逐栋复核的动作 | 历史实拍 |
|---|---|---|---|
| A06 鸡舍（coop 独立） | 3.445 × 2.625；高架入口、坡道长 1.1875、暖巢风帽。 | 坡底接地，鸡能依次归巢；二级外部集蛋点不被卷檐挡住。 | [鸡舍](screenshots/building-q-03-coop.jpg) |
| A07 牛棚 | 5.40 × 4.60；五棚最大，净高 1.72。 | 牛能进入后排休息位，前方不会被其他牛堵死。 | [牛棚](screenshots/building-q-04-cattle.jpg) |
| A08 羊棚 | 4.40 × 3.00；净高 1.96。 | 左右床位能抵达；装饰不穿羊毛、不压低原净空。 | [羊棚](screenshots/building-q-05-sheep.jpg) |
| A09 猪棚 | 4.20 × 3.40；低檐，前口净宽 3.30。 | 猪转入地面休息点时不蹭前墙；泥区留在棚外。 | [猪棚](screenshots/building-q-06-pigs.jpg) |
| A10 兔棚 | 5.80 × 2.60；宽而浅，净高 1.40。 | 前后两排要能进出；不让装饰塞进兔子落脚区。 | [兔棚](screenshots/building-q-07-rabbits.jpg) |
| A11 草地棚 / 羊驼棚 | 3.60 × 2.60；净高 2.20，高头动物的开放檐口。 | 保留头顶和转身余量；不能把它和三个外牧场的复用棚算成四种新网格。 | [草地棚](screenshots/building-q-08-meadow.jpg) |

**从旧实拍看到的差距。** 把六张对照图缩小，牛棚的大跨度、猪棚的低拱和兔棚的窄长还认得出；但三级猪棚和兔棚右檐的蓝金管件很像，升级时眼睛仍先看到屋顶附件。下一轮宜先改一栋兔棚：从侧面能看见分窝的小龛和间隔的落脚平台，同时保留原来六个睡位。牛棚则适合把装草檐做深、露出宽梁，不再复用兔棚的做法。这两项是建议，不是本轮已经重做。

## 二、另外的建筑，不给它们伪造升级档

| 编号 / 对象 | 模型 / 占地 | 真实使用、证据和待查 |
|---|---|---|
| B01 独立铸剑坊 | [程序建造](../scripts/forge_workshop.gd)，柴堆、货箱与桶用原 GLB；实体平台 6.60 × 5.42，朝西接路。 | 玩家可沿坡上台，进入观察区自动切顶，使用工作台；没有 I–III 建筑扩容链。是已存在的铸剑坊，不是本轮新切石坊。[外观](screenshots/forge_exterior.jpg) · [第一人称](screenshots/forge_first_person.jpg)。 |
| B02 仓后奶山羊牧场棚 | 地块 7.28 × 6.10，复用既有 meadow 棚；[建成/未建](../scripts/outpost_view.gd)是两种地块状态，非三级房。 | 从西侧门进入，奶山羊有自己的遮雨落脚位。[外牧场旧图，仅作同类参照](screenshots/farm-q-field-08f-outpost.jpg)；待单独补雨天图。 |
| B03 南原牛牧场棚 | 地块 8.04 × 6.45，同款 3.60 × 2.60 开敞棚，位置独立。 | 牛的出入与水槽通道需逐点检查；不能把 B02 一张照片当作本棚实拍。待补。 |
| B04 东坡绵羊牧场棚 | 地块 7.38 × 6.00，同款 3.60 × 2.60 开敞棚，位置独立。 | 羊的下坡进棚、夜间归位和与露水田相邻的门道需单独补图。 |
| B05 猫窝 | home_cat.glb；1.90 × 1.80，入口 1.45。 | 伴侣动物能找到自己窝的落脚位，不是玩家能进的小屋。[源码落点](../scripts/rain_shelters.gd)；待猫进出双态图。 |
| B06 犬舍 | home_dog.glb；2.10 × 1.85，入口 1.65。 | 狗走自己的路线，不能用猫窝缩放冒充。待狗休息、转身离窝图。 |
| B07 岸边鸭舍及入水便道 | home_duck.glb；3.38 × 2.0625，前口 3.068，地坪高 0.12。 | 鸭从水面游向岸、爬坡归舍；坡道和水面交接处要无断层。[池岸全景，非鸭舍动作特写](screenshots/farm-turtle-pond-01-overview.jpg)。 |
| B08 金穗会馆 | 跨地图建筑：抵达外立面、门厅、电梯和三层内装；三层是不同空间，不是农舍的三个升级档。 | [逐个模型、门口、六桌和电梯动作清单](casino-model-worklist.md)有对应实机图；本轮不重做或挪动赌场。 |
| B09 新玉石切割工坊 | [独立棚台](../scripts/lapidary_workshop.gd)，预留场地 4.34 × 3.10，旧建筑、铺路或摆设占位时换候选空地。不是铸剑坊的鉴价牌。 | 玩家在同一台面查看原石，顺纹/横纹切开，再鉴定入册。[3 种石料 × 2 个切面](../scripts/lapidary_domain.gd)有固定对应，不是随机赔率；[工作面与鉴定记录实拍](screenshots/k33-farm-buildings/appraise.webp)。新工坊不据此获得虚构的三个建筑等级。 |

### 边界设施也登记，但不计为可进房屋

- **田门廊、田间蓄水塔**：菜田 I–III 是扩田/供水，不是农舍。末级水塔和磨坊粮塔分别为 homestead_tank_cc0.glb 与 homestead_silo_cc0.glb，前者保留 1.08 × 1.12、后者 1.96 × 1.28；[管道实拍与供水验证](farm-irrigation-pipeworks.md)。门廊见[庭院田门](screenshots/yard-fields.jpg)。
- **蜂场两座蜂箱**：orchard_beehive.glb 加把手、支撑和落脚板；蜂群进出、真有蜂蜜才可收。它不等同于自动播种蜜蜂的停靠座。[蜂场](screenshots/apiary.jpg)｜[工蜂停靠](screenshots/care-bee-01-dock.jpg)。
- **溪流水车 / 支架、北湖码头 / 栈桥**：溪中 stream_waterwheel.glb 配独立静止支撑，不能把溪轮与山坡磨坊混成一栋。北湖程序栈桥长 5.95，登舟、下船和回到岸上用同一套落点。[溪谷](screenshots/valley.jpg)｜[北湖码头](screenshots/farm-k16-05-dock-control-after.jpg)。
- **围栏、门、堆肥箱、育苗台、料柜、农具架和停车位**：是有功能的附属设施，不为补数量假列新屋。[围栏关门](screenshots/farm-q-field-04-fence-gate.jpg)／[开门](screenshots/farm-q-field-04b-open-gate.jpg)；其余见[原模型族索引](farm-model-worklist.md)。庭院工坊/皮卡车库/小镇市场面板不等于一栋玩家可进入的建筑；真实花房、实车与会馆另列。

## 三、怎么花钱才看得出变化

现有 **庭院工坊 → 精修** 已覆盖农舍、田、鸡舍、仓库、畜棚、厨房和风车；原来已有分两次付费的外装及调色，并非 K33 首创。[价格与资格](../scripts/farm_yard.gd)和[窗篷、花箱、冠部等装配](../scripts/yard_trim.gd)是旧功能。本轮的新皮肤是**农舍「萤铃花窗」**，不是每栋新开一个商店。农舍 I 起可用 120 农场金币购买一次，之后随时换回原貌。东窗添六片薄荷色折檐、两盏错落纸灯和香草窗箱，正门山墙添镂空木扇；II 级门廊和 III 级工作厢仍由原升级决定。[新增的实际几何](../scripts/house_firefly_window.gd)。新玉石工坊是独立的固定造型，不对它虚构付费款式。

![K33 同一机位：三列为真实建筑等级，上排原貌、下排装备萤铃花窗。](screenshots/k33-farm-buildings/house-tiers.webp)

[看购买前的东窗近景与 120 金币按钮](screenshots/k33-farm-buildings/house-skin-shop.webp)。试穿时不扣款；实际切换后可再看同一座房的正门、门廊和第三档工作厢。

| 轮次 | 做什么 | 看哪组证据才算交付 |
|---|---|---|
| 1 · 清点旧房 | 按迁移占地、实际几何、工作动作与截图分组；标出缺图。 | 旧档的正式等级、围院位置、设施 ID 不变；不给码头、宠物窝和铸剑棚增假档位。 |
| 2 · 农舍 / 工坊外观 | 门口一眼能找到、侧面能分辨用途：农舍暖窗与门廊；工坊用工作面、原石和鉴定灯讲清用途。 | 同一房、同一档、同一镜位和光照拍原貌/新装；再拍玩家眼高的门口，试穿可取消，扣款失败不能换装。 |
| 3 · 新工坊路线 | 从农场主路走到棚台，在同一工作面买石、选切面、鉴定入册；不要用文字箭头掩饰断路。 | 原石是一次购买、一次揭面，鉴定可复核；退场、读档和余额不足不重复扣款/结算。 |
| 4 · 下一批逐栋 | 仓库的存货处与宽货口优先，厨房的炉火与出餐台其次；再补磨坊和猫狗鸭舍各自动作图。 | 每栋一张同机位等级对照、一张玩家眼高的实际动作；未验项保留，不伪报升级。 |

### 模型选择依据

先看开放资产是否真正适配，再看工作面与构图，最后才重做几何。[Quaternius 农场建筑包](https://quaternius.com/packs/farmbuildings.html)适合比较屋顶和 barn 轮廓，现有[逐件检查与许可记录](farm-building-tier-art.md)说明了为何不能把整栋硬塞进原有畜舍。可对照 [Kenney 的 Godot 城建 GitHub 示例](https://github.com/KenneyNL/Starter-Kit-City-Builder)：以独立构件拼出建筑；本图鉴没有导入该仓库代码或网格。[CoffeeBotGames 的 Low Poly Gems](https://coffebotgames.itch.io/low-poly-gems)能对照粗石、晶簇与切面：作者标注 CC0，提供 GLB，单件 10–120 三角面、宽约 25 厘米，原点在底部。它是候选库，不把核过下载页写成已将 700 个文件导入游戏。

[《Tiny Glade》官方页面](https://store.steampowered.com/app/2198150/Tiny_Glade/)用自然衔接的门、墙和屋顶塑造小屋，让细节贴着结构而不是满墙贴花；[《Farm Together 2》](https://store.steampowered.com/app/2418520/Farm_Together_2/)让农事、建筑布置与个性化并存；[《Gemporium》](https://store.steampowered.com/app/2836100/Gemporium/)的采集、精炼、销售分工适合作为工坊动线参照。这里采用设计思路，不取用商业游戏的模型、截图纹理或声音。
