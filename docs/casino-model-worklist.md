# 金穗会馆｜从门口到桌面的模型与动作清单

要检查「荷官有手却看不清」之类的问题，请先找到下面的**人物与手持物**，再看该桌的机件。手掌存在、被灯照亮、在玩家眼里真的露出来，是三件不同的事。本表按玩家能辨认的形体编目；同一盏灯重复 16 次不算 16 种新设计。

**边界。** 本页是赌场（门外、两种抵达、三层、六桌）的索引，不是整个农场都已重做的声明。农田、道路、房舍、动物等见[农场模型清单](farm-model-worklist.md)。原生树盘点只证明部件存在；历史实机图不是本轮重拍，静止照片不是完整动作验收。只有附本轮图、测试及差异说明的单项才算本轮交付。角色共 **18 个岗位/落点**，不是18套骨架：9 名岗位职员、3 个共用模板的门卫、6 个常客/勤务员。六桌之外的练习、旁观不是新赌桌。

## K32：这次真正改了什么

| 单项 | 原来有什么问题 → 现在怎样 | 本轮游戏实拍与复验 |
|---|---|---|
| **N14/N16 · 同一折耳兔骨架** | 原有 Idle 和转头没有表现「侧耳听」。现在只在听的那一小段，让靠近声音的一侧从耳根开始折动，中节稍后跟上，耳尖保留自然下垂；不是让两耳循环抽动。 | 1F [原待机](screenshots/k32-casino-model-index/ear-f1-neutral.png) / [听声](screenshots/k32-casino-model-index/ear-f1-attend.png)；2F [原待机](screenshots/k32-casino-model-index/ear-f2-neutral.png) / [听声](screenshots/k32-casino-model-index/ear-f2-attend.png)。同一待机相位，耳尖分别移动约 7.7 / 8.2 厘米。 |
| **A07 · 电梯实体楼层键** | 原来按下后只见状态变，看不出指令落在哪个键上。现在键帽连同编号和状态字下沉 8 毫米再回弹，射线命中区保持原位；启用减弱动效时没有位移。没有给门扇虚构升降动画。 | [同机位按前 / 按下](screenshots/k32-casino-model-index/lift-key-contact.webp)；实走 17.5 米，21/21 项通过。 |
| **G04 · 寻花茶盏** | 原先杯口已经升高，下面却空着，花晚一拍突然出现。现在有效回执里的花由真实陶瓷杯沿遮住，杯缘抬高才逐渐露出；未付费的观盏不提前泄露。 | 相同相机、相同回放时点：[之前](screenshots/k32-casino-model-index/cup-before.png) / [之后](screenshots/k32-casino-model-index/cup-after.png)。回放进度 16% 仍看不见，64% 从 0 变为 2,486 个可见花像素；原生复验 72/72、逻辑 67/67。 |

上面是当次改动；下文图片是逐类查找用的**历史实机资料**。补图前不把一张全景当作每个角色动作均已验收。

## 从玩家的眼睛开始

![三层入口的已有实机对照；从低矮木作到拱幕再到高处观景廊](screenshots/k26-casino-layout/compare-entry.webp)

[官方游戏页：《Gamble With Your Friends》](https://store.steampowered.com/app/3892270/Gamble_With_Your_Friends/)是大厅尺度、桌边站位与实体互动的参考，而非模型库；没有使用该作的几何、贴图、动画、声音或截图作为游戏资产。用本人可走到的正常视角与本站历史镜头对照，不把别的游戏中的玩家推定为荷官。

## 一、六种游戏：桌体、手能碰的地方、真正活动的零件

主桌位于 `CasinoLiveTable`，副桌位于 `CasinoLiveSecondary`。脚本 `scripts/casino_world_main.gd`、`casino_world_side.gd` 管桌面物体，`casino_{dice,peg,card,cup,wheel,race}_controls.gd` 管实体点击。带碰撞的按钮可以被准星命中；桌上道具的动画不是物理赌局，也不负责结算。表中实机图是已有证据；新的动作改动仍需重拍。

| ID / 位置 | 玩家面前的形体 | 动作与下一次逐项验收 | 实机 |
|---|---|---|---|
| G01 · 1F 骰桌 | 台毡、大小压键、筹码调节、固定轴掷骰柄、两颗点骰、合计窗 | 手柄围轴落下/回弹；两骰落定后朝上的点与已存回执一致，7 点平局不表现为获利。沿普通眼位能不能同时看清握杯掌和两骰？ | [骰桌][dice] |
| G02 · 1F 弹珠机 | 三个投口、送料叉、释放杆与簧、四排钉、七个落袋、练习翻牌 | 实际选择投口→压杆→球沿真实路径落袋。练习卡失败后保留题目，不替玩家再次投珠；球不可穿木边。 | [弹珠][peg] · [练习过程][practice] |
| G03 · 2F 绯红牌桌 | 两个选位、出牌靴/滚轴/压脚、两张结果牌、花色与点数 | 靴口和双牌在翻开前后不互穿，牌值可读，不能让手里常驻的牌扇代替结果牌。 | [牌桌][card] |
| G04 · 2F 寻花茶席 | 三只同纹茶盏和碟沿、藏花、观盏铃/簧锤、揭盏匙、结果牌 | 免费观盏→跟换位→明确选碟→揭盏；同纹不能用材质泄露藏花，盏底揭开才见花。| [茶席][cup] |
| G05 · 3F 观星轮盘 | 外轮、分隔轮与球、37 槽、单号微调、号码显示、开盘件 | 手动调号不下注；球和转盘落定格要对上实际回执。高亮钢圈不该盖住号码；站姿比宣传图更重要。 | [轮盘][wheel] |
| G06 · 3F 星轨木驹 | 三条跑道、三匹带编号鞍布的木驹、联动闸/铃、终点旗与双窗 | 从闸带起落到终点窗口能读懂冠军；败方也有自然减速，结果只读既有回执。查最近马蹄与台板、末道与墙之间的穿插。 | [木驹][race] |

不把音效或 UI 标牌列作新模型：六桌 `casino_atmo_*`、`casino_hint_*`、`casino_table_atmosphere.gd` 管提示和反馈。筹码档位、赢率、钱包、输赢、存档及 RNG 都不属于美术验收；不能用「差一点」「连胜」的假提示替代可读的动作。

## 二、18 个角色落点：手、道具、站位各算各的

![九个原生职员的岗位表情实拍；不是九个新导入的角色文件](screenshots/k30-casino-velvet/staff-expressions.webp)

九位主职员由 `casino_staff.gd` 的 ROSTER 构建，岗位各有一件工作道具；`casino_staff_motion.gd`、`casino_staff_palms.gd`、`casino_staff_face.gd` 管动作、掌面、眼形与注视。检查 **工作手＋支撑手＋道具在桌边的间隙**，不是让所有人同步挥手。不要让 NPC 注视、表情或环境灯提前泄露结果。

| ID · 岗位（代码角色 ID） | 正常应读出的动作 / 重点复检 | 已有实机图 |
|---|---|---|
| N01 1F 骰桌荷官 `dice_dealer` | 菌帽、掌托骰杯；杯口不穿手，抬杯后不挡两颗实体骰。 | [握杯][n01] |
| N02 1F 收银 `cashier` | 开账簿水平托持，手掌在页下；办卡、兑入、兑出的接待不与空闲手势混淆。 | [账簿][n02] |
| N03 1F 维修工 `mechanic` | 菌冠与叉口扳手；近机件但不能堵住弹珠机按钮，靠近时扳手不离掌。 | [工作侧][n03] |
| N04 2F 牌桌荷官 `card_dealer` | 绒荚、三张牌扇；递牌不是一直抬手，停驻时应露出台上两张结果牌。 | [亮牌][n04] |
| N05 2F 茶侍 `tea_server` | 两只带把小茶杯放在托盘上；端盘、歇腕时杯不漂、盘不盖住揭盏口。 | [茶侍与客席][n05] |
| N06 2F 迎宾 `usher` | 花冠、登记簿；引位时不要用举簿方向误指换层门。 | [引位][n06] |
| N07 3F 轮盘荷官 `croupier` | 螺冠、黄铜 V 形耙；远端耙齿越过毡面但不穿轮槽，停手后不挡球。 | [耙柄][n07] |
| N08 3F 赛务员 `steward` | 赛事记录本；看赛道和记事可区分，稳定位置不暗示冠军。 | [赛台侧面][n08] |
| N09 3F 讲解员 `curator` | 螺冠、指示棒；要指向真实六分仪，不指玩家下注区。 | [讲解员与仪器][n09] |
| N10/11/12 · 1F/2F/3F 门卫 `lift_concierge` | 同一牛蛙按楼层搭配制服；拒绝时前掌拦，获准时侧身礼让，取消与下行不受阻。门侧的实体按键不应被伸手遮住。 | [验卡两态][guard] · [三层门位][lift] |
| N13 · 1F 勤务 `arcade_helper` | Birb 骨架。脚不动，轮流望向同伴及寄存区，不是在修机。 | [结伴对视][looks] |
| N14 · 1F 候座客 `bench_visitor` | Bunny 骨架。与勤务员高度、视线不同；兔耳和手持胡萝卜在长凳前是否清楚。 | [1F 场景][s1] |
| N15 · 2F 衣帽勤务 `coatroom_attendant` | Birb 骨架。视线应跟衣帽区方向，与主桌荷官错开。 | [2F 全景][s2] |
| N16 · 2F 沙龙客 `salon_visitor` | Bunny 骨架。侧看灯具后回到同伴；复用兔模型不应复制相同朝向/节拍。 | [2F 全景][s2] |
| N17 · 3F 观景勤务 `lounge_attendant` | Birb 骨架。向窗外系泊船与赤狐招呼，不应挡住讲解员指向的展具。 | [3F 全景][s3] |
| N18 · 3F 窗边客 `window_visitor` | Fox 骨架。头部叠加在 Idle 上，尾巴和脚不能随头一起旋进围栏。 | [3F 全景][s3] |

N13–18 使用 `casino_guests.gd`：Birb ×3、Bunny ×2、Fox ×1；原生封装的动画在 `.scn` 内，外壳 `.tscn` 没有曲线不代表角色不能动。[原作者、体型、许可和 SHA](../assets/casino_staff/CHARACTER_CREDITS.md)。N03 的菌冠、N06 的花簇另见[两件配饰的来源](../assets/casino_staff/CREDITS.md)。门卫模型和门禁逻辑在不同脚本，重做姿势无需改变通行条件。

## 三、门外、围护、道具和灯：哪些本来就不该动

| ID · 模型族（同类布点不重复报数） | 动/静、碰撞与可检查项目 | 源码定位 · 实机 |
|---|---|---|
| A01 外立面、屋冠、窗列、门廊及实墙门洞 | 静。入口从到站车位步行可达，门框和门楣确实围出通道，不在外墙额外挂一扇假门。| `casino_art.gd::build_exterior`、`casino_model_exterior_detail.gd` · [建筑][arch] |
| A02 车道、挂灯托与门前灯笼、树和迎客外陈设 | 灯体和支架保持静止；树不是路障，灯笼不是路标按钮。查车道尽头与实门距离。| `casino_visit.gd::_arrival_lanterns`、`casino_art.gd` · [门前][arrival] |
| A03 皮卡/接驳车 | 车辆进场、停稳、交接人眼；车身、轮胎、车斗不是三种独立交通方式。查车门侧下车眼高，别把单车镜头当皮卡证据。 | `pickup_visual.gd`、`casino_visit.gd` · [乘车到达][arrival] |
| A04 单车、车轮、脚踏、车撑和骑手 | 自行车是另一路线；曲柄/踏步对齐，落脚后撑开，停车再交还相机。只统计单车子树，不重复门廊。 | `casino_cycle_arrival.gd`、`casino_cycle_rider.gd` · [出发][bike1] / [抵达][bike2] |
| A05 共用三层的地板、外墙、门洞/侧翼、顶棚与柱梁 | 静态承重/阻挡与图案分开；通路以 `ArchitectureCollision` 为准。小装饰不必分别建碰撞。 | `casino_art.gd::_salon_shell` · [大厅通路][arch] |
| A06 东墙电梯井、门框、门板、楼层浮雕/导向件 | 门板为静态造型；并非能看见轿厢从楼底连续升到楼顶。三层站位应一致且无卡入门框。| `casino_art.gd::_lift_door/_landing_relief` · [三层门位][lift] |
| A07 电梯侧柱、三枚楼层键与门卫落点 | 活动部分是可瞄准的实体按键、验卡反馈和切层；指向灯不应误判为行动目标。| `casino_lift_control.gd`、`casino_visit.gd::_travel_floor` · [按键与门卫][guard] |
| A08 1F 机厅水泥/砌墙、木作门框和寄存区 | 大轮廓可辨，不靠设施顶上加名字；拉杆留活动净空，箱架只在墙边。 | `casino_style_floor1.gd`、`casino_floor1_finish.gd` · [1F][s1] |
| A09 1F 修理台、候客长凳、行李架与工作台物件 | 家具保持静态；修理工手里的活动扳手不要与台上工具误认成同物。公开工作台为 Kenney CC0。 | `casino_art.gd::_arcade_bench`、`casino_style_floor1.gd` · [1F][s1] |
| A10 1F 兑换窗、格栅、账票分格柜、读票灯 | 分清柜内静态凭条和收银员手上动态账簿；暖读票灯不能吞掉掌缘。 | `casino_style_floor1.gd`、`casino_art.gd::_exchange_desk` · [旧 / 新][register] |
| A11 2F 绒幕、木拱/中景景框、地毯及卡座 | 门帘不必假装活动；遮挡会直接影响是否看得见荷官与下一张桌。 | `casino_style_floor2.gd`、`casino_depth_portal.gd` · [2F][s2] |
| A12 2F 听琴席/钢琴、座椅、壁炉、茶柜及服务区 | 道具并非音乐或烹饪小游戏；椅子辨明坐面朝向，保留主路净宽。扶手椅采用 Kenney CC0。| `casino_floor2_finish.gd`、`casino_style_floor2.gd` · [厅内][s2] |
| A13 3F 石肋、星穹、地面星盘、深色石护栏及吊饰 | 本体为静态；星顶不是会预告结果的灯，走到近桌时不应只剩地面高光。| `casino_style_floor3.gd`、`casino_floor3_finish.gd` · [入口][s3] |
| A14 3F 观景侧席、壁柜、星图展示台和六分仪 | 六分仪为实体展具，活动的是讲解员指示棒，不是天体解谜机关。Grab3D CC0。 | `casino_model_props_detail.gd`、`casino_style_floor3.gd` · [仪器][n09] |
| A15 3F 琉璃窗饰与灯光组 | 切面装饰是固定件，不随赢输闪灯；检查逆光时球、栅栏、轮盘数字是否仍分开。 | `casino_observatory_glass.gd` · [灯前后][glass] |
| A16 3F 河岸、桥、屋顶与塔；窗外系泊夜船 | 城市是不可达远景，不新增可走镇区。船有独立慢循环；它不移动室内碰撞或驱动桌上赔率。 | `casino_style_floor3.gd::_build_river_vista`、`casino_room_ambience.gd` · [观景厅][s3] |
| A17 分层门口/大厅/侧桌光区、壁灯、吊灯 | 将实际 Light3D、发光材质和装饰灯罩分开检查，别让每颗灯珠多报一种光源。 | `casino_art.gd::_wash/_pendants`、`casino_floor*_finish.gd` · [三厅光区][overview] |
| A18 各桌木/毡/石台基、边缘桌裙与嵌线 | 静壳和实体按键/活动桌面是不同所有者；装饰不能挡射线、碰撞和读数。局部外饰来自许可模型或原创建模。 | `casino_art.gd::_table_profile/_secondary_bay`、`casino_salon_hardware.gd` · [六台][six] |

## 四、资源与动作修改顺序

1. **先查已在游戏内使用的素材。** [Kenney 工作台、扶手椅与 Grab3D 六分仪](../assets/casino_open/CREDITS.md)各有原作者、尺度与适配数据；[PSX Casino Kit 免费示例的两件墙板、壁灯与共享纹理](../assets/casino_psx/CREDITS.md)是 CC BY 4.0，不是 CC0。会员制度、门卫、九名职员、六桌玩法逻辑不来自这些模型。
2. **候选不等于已使用。** [Quaternius 餐厅系列](https://quaternius.com/packs/sushirestaurantkit.html)可看服务角色持物；[Khronos Lantern 原模型/许可](https://github.com/KhronosGroup/glTF-Sample-Assets/blob/main/Models/Lantern/README.md)与[Poly Haven 吊灯](https://polyhaven.com/a/Chandelier_03)可校对灯具；[Kenney 建筑](https://kenney.nl/assets/city-kit-commercial)用于比对天际线。同一个仓库的代码许可不能当模型许可。候选不替换已有手部骨架或临时引入联网下载。
3. **下轮一次验一个模型。** 先从一个普通玩家能站到的位置拍全身/整桌，再拍「准备→动作峰值→复位」三帧；有道具则同时看双手和接点。对可操作件核准星、动作声、动效、实际结果并退出再入；对静态模型核遮挡、碰撞与邻近路线，不为了“每个模型有动作”而让墙壁乱动。相机、FOV、光照、窗口尺寸一致；未补足证据时标「待验」，不能拿历史图算新改动。

## 五、如何重建机器清单

`tests/casino_model_inventory.gd` 在**正式构建器**上启动一次临时访客，枚举皮卡到访的门外、实际切换的三层，以及只包含单车与骑手的替代到访子树。无需启动交互窗口、无需访问个人农场，不下注。请用空临时目录运行：

```text
Godot --headless --path <工程> --script res://tests/casino_model_inventory.gd -- --test --save-dir=<空临时目录> --instances
```

- `casino-model-nodes.tsv`：区、层级路径、角色/机器锚点、Godot 类型、几何及出处等。无任何素材根路径的原生运行时网格仍会列出；内部 `@...` 节点转为“类型[同级索引]”，不以易变的引擎实例号当 ID。
- `casino-model-summary.tsv`：区域分类计数；`casino-model-transforms.tsv`（启用 `--instances`）：每个 MultiMesh 的槽与局部变换。全长表可重建，程序化饰条另列槽位而非伪造手工模型族。每次复验以该版导出为准，不把节点数称作模型种类数。
- 导出是**入场时**的场景树快照：材质和碰撞不等同于肉眼可见；延迟生成的临时音源、气泡、历史回执、回放中才出现的 UI/机件、视锥及遮挡均不由此证明。逐桌状态测试与正常第一视角截图仍需单独做。

### 五区实测索引

[逐节点表（TSV，含实例路径、角色锚点、来源与碰撞类型）](casino-model-nodes.tsv) · [按区计数（TSV）](casino-model-summary.tsv)。表格是实际构建结果，不是从文件名猜测；`visible_in_tree` 和批次可见上限都不能证明像素可见。

| 观察范围 | 树节点（含引擎内部节点） | 分配的有效网格实例 | 树中启用的网格实例 |
|---|---:|---:|---:|
| 门外＋接驳/皮卡 | 114 | 777 | 773 |
| 1F | 614 | 1,751 | 1,675 |
| 2F | 608 | 1,515 | 1,475 |
| 3F | 654 | 1,994 | 1,953 |
| 仅替代骑行子树 | 147 | 99 | 52 |
| **合计（五个快照，不是同时加载数）** | **2,137** | **6,136** | **5,928** |

## 全农场与会馆的分界

农场中有许可边界不同的模型。[农场工作清单](farm-model-worklist.md)是按族索引，不是本轮农场实例普查。SURIYUN Cute Pet 只在有原资源的本地安装核查，不将受限 GLB/PNG 随公开接入清单分发。胡萝卜成熟根部、卷心菜成熟菜心旧网格的授权未独立核实，见[作物重修记录](crop-rebuild.md)，不可因为新绘叶片就把旧网格标为 CC0。若把范围扩到全农场，应另行枚举各作物阶段、建筑等级和存档变体，不能拿这五个会馆快照代替。

[dice]: screenshots/casino_dice_controls_review.jpg
[peg]: screenshots/casino_peg_controls_review.jpg
[practice]: screenshots/k31-peg-practice/practice-sequence.webp
[card]: screenshots/casino_cards_controls_review.jpg
[cup]: screenshots/casino_cup_controls_review.jpg
[wheel]: screenshots/casino_wheel_controls_review.jpg
[race]: screenshots/casino_race_controls_review.jpg
[n01]: screenshots/k29-casino-cast/f1-dealer-after.webp
[n02]: screenshots/k29-casino-cast/f1-cashier-after.webp
[n03]: screenshots/k29-casino-cast/f1-mechanic-service-after.webp
[n04]: screenshots/k29-casino-cast/card-shown.webp
[n05]: screenshots/k29-casino-cast/f2-secondary-side-after.webp
[n06]: screenshots/k29-casino-cast/f2-usher-after.webp
[n07]: screenshots/k29-casino-cast/f3-dealer-after.webp
[n08]: screenshots/k29-casino-cast/f3-secondary-side-after.webp
[n09]: screenshots/k30-casino-velvet/curator-full.webp
[guard]: screenshots/casino_membership_review.jpg
[lift]: screenshots/k26-casino-layout/compare-lift.webp
[looks]: screenshots/k27-casino-depth/guest-look.webp
[s1]: screenshots/k26-casino-layout/after-f1-venue.webp
[s2]: screenshots/k26-casino-layout/after-f2-venue.webp
[s3]: screenshots/k26-casino-layout/after-f3-venue.webp
[arch]: screenshots/casino_architecture.jpg
[arrival]: screenshots/casino_arrival.jpg
[bike1]: screenshots/k18-cycle-departure.jpg
[bike2]: screenshots/k18-cycle-arrival.jpg
[register]: screenshots/k30-casino-velvet/register-compare.webp
[glass]: screenshots/k30-casino-velvet/observatory-light-comparison.webp
[overview]: screenshots/k30-casino-velvet/three-floor-entrance-compare.webp
[six]: screenshots/casino_world_games.jpg


## 合并验收

最终三层门禁与电梯 190/190，六桌完整实走 118/118，真实弹珠练习入口 41/41，900×600 六桌 66/66（44 个实体按键）。折耳兔的双层动作在游戏原生镜头通过 40/40。全部测试使用独立存档。21 个 Godot 导入/测试进程全部退出：20 个自行退出，1 个早期编译失败后挂起的测试进程核对身份后终止，最终无残留，未切换前台，未改正式存档。
