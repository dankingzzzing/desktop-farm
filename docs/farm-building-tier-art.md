# 农场建筑 Q 版改造 · 仓库、农舍工坊与畜棚

**这轮改的是外观的体块、入口和连接方式，不是另做经营规则。** 把画面缩小或降低色彩，仍应看得出是哪个建筑、升到了哪一档。玩家从老入口仍能进院、交货和添料；不增加新的库存、派工或制作系统。这里的「工坊」指农舍的门廊和工作厢，与铸剑工坊无关。

## 三档怎么辨认

以下有九张主图和两张近景，均取自游戏内。

| 对象 | I · 基础 | II · 可辨认的升级 | III · 完整功能形体 | 证据 |
| --- | --- | --- | --- | --- |
| 仓库 | 木板仓库，重点是一眼认得货门和檐口 | 装卸仓库，增加有实体梁柱的装卸门面，保留车道 | 溪谷转运站，独立可读的分拣厢，与原仓顶和货门相连 | [仓库三档](screenshots/building-q-01-warehouse.jpg) |
| 农舍工坊 | 杉木小屋，无独立工坊，不提前出现工作厢 | 暖灯农舍，有顶门廊增加挂架与木工托盘，不新增操作点 | 晴窗农舍，带窗工作厢有实体屋顶、墙体与窗内工作台；屋顶可先装好，完工才升至 III 档 | [农舍正面](screenshots/building-q-02b-house-front.jpg)、[施工与完工](screenshots/building-q-02-workshop-phases.jpg) |
| 鸡舍 | 木瓦鸡舍，圆木入口梁衬托原鸡坡道 | 通风鸡舍，新增浅青卷檐，原集蛋点保留 | 暖巢鸡舍，原保温厢旁可见圆蛋造型风帽 | [鸡舍三档](screenshots/building-q-03-coop.jpg) |
| 牛、羊、猪、兔棚、外围草地棚 | 避雨畜棚：圆弧入口与圆榫，保留各自净空 | 干燥畜舍：加厚的独立卷檐，保留各点足高 | 连槽牧舍：棚顶额外的通风冠，各住区仍有各自的体型与冠部 | [牛棚](screenshots/building-q-04-cattle.jpg)、[羊棚](screenshots/building-q-05-sheep.jpg)、[猪棚](screenshots/building-q-06-pigs.jpg)、[兔棚](screenshots/building-q-07-rabbits.jpg)、[草地棚](screenshots/building-q-08-meadow.jpg) |

正式档位与本地名称来自 [homestead_buildings.gd](../scripts/homestead_buildings.gd)；原布局与入口见 [ranch_layout.gd](../scripts/ranch_layout.gd)。场景从 [homestead_sites.gd](../scripts/homestead_sites.gd) 读取正式档位并组装，[homestead_rooflines.gd](../scripts/homestead_rooflines.gd) 只负责仓库分拣厢和厨房厢顶；农舍屋顶归工作厢专项。本轮新增 [仓库形体](../scripts/homestead_warehouse_art.gd)、[农舍工作厢形体](../scripts/workshop_annex_q.gd)、[畜棚形体](../scripts/shelter_exterior_q.gd)。旧作业点和碰撞是唯一交互依据，新增造型不能当工作点。鸡舍和各处畜棚的专属形体、避雨点与模型取舍，详见[圈舍外立面专项](shelter-exterior-q.md)。

## 参考怎样落到这个项目

- [《Coral Island》Steam 官方页](https://store.steampowered.com/app/1158160/CoralIsland/)／[Stairway 2023 年 8 月开发日志](https://blog.stairwaygames.com/post/august-2023-dev-update)：同一级房子可以有多种样式，畜棚和鸡舍也可单独换样式。因此这里把**换皮**与**升级带来的体块**分开，不把换颜色算成新档。
- [Stairway 1.4 公告](https://blog.stairwaygames.com/post/coral-island-1-4-update-available-now)把储物棚增大写成真实扩建；[鸡舍开发日志](https://blog.stairwaygames.com/post/coral-island-october-2020-dev-update)明确完工前的建造过程。这里沿用自己的预留量、工作点、施工进度和占地，不照搬对方格数。
- [《Dinkum》Steam 官方页](https://store.steampowered.com/app/1062520/Dinkum/)及[开发者建筑展示](https://store.steampowered.com/news/posts/?appids=1062520&enddate=1654238504&feed=steam_community_announcements)：通过门面和顶形先看出设施用途。仓库入口按本作宽货门；工坊更靠近人的操作高度；不套同一个壳。
- [《My Time at Sandrock》Steam 官方页](https://store.steampowered.com/app/1084600/My_Time_at_Sandrock/)和[《Fae Farm》Steam 官方页](https://store.steampowered.com/app/2230110/Fae_Farm/)用于看工作场地与农舍外观塑造；工坊让实际工作表面可见，门廊更柔和。对标游戏的模型、贴图与声音均未取用。
- [Stairway 联合美术总监访谈](https://blog.stairwaygames.com/post/swag-crew-damas-nawanda-co-art-director)：借鉴大小形体层级及温和不规则的轮廓。做法是厚木檐、柔和屋脊和少量檐灯，不满屋加相同的饰件。

## 开放模型筛选

先核对发布页 CC0，再读取官方 CDN 的源 GLB。下表的网格数、动画数、三角面及哈希来自**实际读到的源字节**，未将这些文件放入游戏。尺寸按发布页（有明确标注时）记录；门/窗分网格不等于已有游戏需要的门轴、碰撞或档位。

| CC0 候选 | 源文件实读 | 取舍 |
| --- | --- | --- |
| [3DAssets.dev Gable Barn](https://3dassets.dev/assets/cozy-farm-and-homestead-gable-barn-8ae6a2dd) | 9,964 B，172 面，2 网格，0 动画。6.429 × 5.249 × 6.50 m。SHA-256: 5de6d8594751931c64e2eea7d191220bb35188f43b50ecd1d230d376bd56896a | 封闭大体块比现有最大牛棚 5.40 × 4.60 m 的占地还宽深，没有按各畜种的出入口、坡面和设施分层要求。只参考有辨识度的屋脊。 |
| [3DAssets.dev Open Equipment Shed](https://3dassets.dev/assets/cozy-farm-and-homestead-open-equipment-shed-3565b36b) | 5,816 B，84 面，2 网格，0 动画。4.828 × 4.402 × 4.00 m。SHA-256: b9b0cf7ee5e69b48274556a86dc3efc6b8f7c5c2bb0794b5e87a468cf5c1e62e | 通透正面值得参考，但整个独立棚远大于农舍现工作厢约 1.22 × 1.94 m，不能压缩成里面还有窗和工作台的部件。 |
| [3DAssets.dev Henhouse](https://3dassets.dev/assets/cozy-farm-and-homestead-henhouse-10c84eda) | 11,264 B，184 面，3 网格，0 动画。2.928 × 3.252 × 4.025 m。SHA-256: b2d1ff6915ee1783530ad9ce6fd2948067ec7d06c19e9d991b2ec8c13be7f5e2 | 深度超出本鸡舍 2.625 m，替换会错开 1.1875 m 坡道与鸡的脚点。仅参考抬高和分离的坡道结构。 |
| [Quaternius Barn](https://poly.pizza/m/vSqQNA7ez6) / [Big Barn](https://poly.pizza/m/q1N3xn2SpC) | 128,692 B / 187,260 B，2,910 / 4,220 面，均 5 网格、0 动画，分别有两扇门和两组窗。SHA-256: c7e19b37ecc74f24e121c822116b125f7a7eea6473943650ca05faca3ebdebc3 / ff8421485e91a392d64e32784f1aba3aa85150641ec7feeeeb130c346be1ccf5 | 比外形时可分别观察门扇和窗，但仓门、整车动线、畜棚坡面以及既有三档并不对应。暂不直接替换。 |
| [Quaternius Open Barn](https://poly.pizza/m/ZIdWHxYsUv) | 75,416 B，1,612 面，1 网格、0 动画。SHA-256: 3a49b4ce98b433c5b75cf94bbc7e4545e3cfafbd7767c976e4354450516ce2c7 | 单网格适合整体外观研究，不能直接抽取可独立显示的柱、门廊和施工构件。 |
| [Quaternius ChickenCoop](https://poly.pizza/m/DM0F8siLam) | 47,872 B，单节点、1 网格、5 个材质、0 动画。 | 坡板和围笼是固定几何；不能同时吻合本作垫台、加坡方向和鸡群通行脚点。独立读取并实查，未导入。 |
| [Quaternius 官方 Farm Buildings Pack](https://quaternius.com/packs/farmbuildings.html)／[创作者发布](https://quaternius.itch.io/lowpoly-farm-buildings) | 公开 13 件、CC0；上列条目是其中可逐件查验的同作者发布，未整体导入。 | 后续如试用独立谷仓或水塔，也须逐件比对尺度、角色净空、来源和运行时材质。 |

现有基础建筑优先保留。仓库、畜棚的新升阶外装按本作尺寸制作；农舍工作间复用项目内已有的 [Kenney Workbench（CC0）](../assets/casino_open/CREDITS.md#workbench--service_bench)，仅运行时处理这个展示实例的退化三角形，原文件不变。不新增外部建筑壳文件；资产结构、真实尺寸与施工兼容性优先于直接换包。

## 游戏内实拍

| 图组 | 用这张图看什么 |
| --- | --- |
| [仓库 I / II / III](screenshots/building-q-01-warehouse.jpg) | 看单木雨眉、卷檐装卸门和百叶脊，再看阶梯采光顶与分拣厢。 |
| [工作厢施工与完工](screenshots/building-q-02-workshop-phases.jpg) | 从基础、墙架到覆顶，屋顶装好不等于已升为 III 档。 |
| [农舍正面三档](screenshots/building-q-02b-house-front.jpg) | 从无工坊到带木工挂架的门廊，再到原屋与新工作厢的关系。 |
| [鸡舍 I / II / III](screenshots/building-q-03-coop.jpg) | 原坡道不动；比较圆木入口、浅青卷檐和圆蛋形风帽。 |
| [牛棚 I / II / III](screenshots/building-q-04-cattle.jpg) | 宽跨门梁、高开间雨檐、左右两条通风冠。 |
| [绵羊棚 I / II / III](screenshots/building-q-05-sheep.jpg) | 矮拱门梁、厚檐与两个低圆通风冠。 |
| [猪棚 I / II / III](screenshots/building-q-06-pigs.jpg) | 低拱与翻卷陶色檐，III 档有两只圆烟囱形风帽。 |
| [兔棚 I / II / III](screenshots/building-q-07-rabbits.jpg) | 低雨檐与矮短格栅阁，不把牛棚缩小套用。 |
| [外围草地棚 I / II / III](screenshots/building-q-08-meadow.jpg) | 留开放入口；独立一侧更高的阁顶可辨。 |

另有两张近景：[III 级仓库分拣厢](screenshots/building-q-01b-warehouse-annex.jpg)看双坡采光顶和窗框，保留画面中原有树叶的局部遮挡；[农舍工作厢开窗](screenshots/building-q-02c-workshop-window.jpg)可从窗外看见工作台侧缘，不代表新增可进入的房间。

九张主图由正式场景的固定实机镜头拼接。分档照片拍的是 I、II、III 实际结算完毕的状态；工作厢另拍实际施工的基础、框架、覆顶和最终验收。不是旧提交与新提交的对照，也不是概念图。

## 游戏内验收

- 逐个用**相同眼位、构图、时刻和光照**拍完工 I / II / III；不拿斜着拍和滤镜来夸大档差。农舍工作厢追加施工段落和完工态，避免把临时支撑误认成最终模型。
- 仓库原收货点、鸡进出坡道、牲畜入口与地面比对；檐柱不占旧通道，基础变厚也不制造隐形挡路面。
- 用正式场景和隔离测试槽，不迁移玩家存档。贴图/材质预算与渲染帧率是两件事，没有性能实测不宣称提速。

- [Windows RTX 实拍验收](../tests/farm_building_q_visual.gd) **136/136**，日志无错误或警告。使用正式场景和真实建造按钮的同一处理路径，构建、交料、读取档位，再定机位留下证据。
- [圈舍独立验收](../tests/shelter_exterior_q.gd) **265/265**，覆盖鸡舍与五处畜棚，核对原入口、实体外檐和各档剪影。
- 新增无窗口建筑阶段验收 [336/336](../tests/farm_q_building_phases.gd)：通过正式建造处理扣款、按阶段显示、仓库预留档位、六处动物入口和避雨点、F9 搬迁、存档重载，并回查独立的铸剑工坊入口没有受本轮外装影响。
- 兼容组分别是旧屋顶/房屋与 F9 **191/191**、仓库预留及搬迁 **102/102**、独立铸剑室原功能 **35/35**，都在无窗口隔离档测试。测试覆盖有交集，不相加。
