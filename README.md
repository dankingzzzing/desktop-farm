# 桌面农场 · A Little Meadow

在溪谷从三畦菜地起步。种菜、养动物、学做菜，或者去湖上钓鱼，把赚到的钱投回自己的农场。没有必须推进的剧情，不打仗，今天做哪门生意由你决定。

![溪谷农场实机全景](docs/screenshots/farm.jpg)

## 从哪里开始

1. 克隆仓库，把下文列出的授权动物素材补进 assets/animals。
2. 用 **Godot 4.7.2** 导入 project.godot，等资源扫描结束后按 **F5**。短片停在漫画分镜上后即可点 **开始游戏**。游戏默认全屏，按 **F11** 可以切换窗口。
3. 进农场后可以先收成熟的胡萝卜，或按 **B** 打开开荒手账查看建造建议。市场、订单、厨房与运货车库都可以从 **经营手账** 找到；建议不限制你先做哪一项。

首次导入完成后，也可以双击「启动桌面农场.cmd」运行。启动脚本支持环境变量 `FARM_ENGINE` 和 `tmp/godot_path.txt` 中的完整引擎路径，也会查找项目所在盘的 `Godot` 目录。Godot 按 F5 前会保存已打开的脚本。编辑使用单空格缩进的脚本时，可在「编辑器设置」中启用「高级设置」，再到「文本编辑器 → 行为 → 文件」关闭「保存时转换缩进」，以保留原有缩进。

[漫画溪谷：看风、读晨报、对照建筑升级](docs/experiments/comic-valley-pass-2026-12-16.md)

[仓边堆场、各级实景与漫画来访](docs/experiments/warehouse-kitchen-events-2026-12-16.md)

[溪谷慢游：栈桥晴蜓、光景写生和桌面兔院](docs/experiments/valley-small-moments-2026-12-16.md)

[农场细节：溪流、亲手浇水、图鉴和存档保护](docs/experiments/farm-detail-and-save-2026-12-16.md)

[新界面导览：HUD、设置、图鉴和经营窗口](docs/experiments/farm-ui-hierarchy-2026-12-16.md)

[从田埂到湖心：新版第一人称与农场互动](docs/experiments/farm-on-foot-and-afloat-2026-12-16.md) · [第一人称与动物互动：抱起、轻放、让路和圈门实拍](docs/farm-animal-encounters-k21.md)

[有层次的农场：场景丰富度与流畅度复测](docs/experiments/layered-meadow-and-frame-time-2026-12-16.md)

[本轮布局与界面：主路、仓边装卸与 HUD](docs/experiments/farm-layout-flow-2026-12-16.md)

[工坊开屋与自由厨房：玩法、食材变化和实机核对](docs/experiments/craft-room-kitchen-2026-12-16.md)

[空地怎么留：农场场景分层与操作复测](docs/experiments/farm-open-land-2026-12-17.md)

## 从开荒到扩建

新农场从帆布营地、三畦菜田和少量物资起步。收下成熟胡萝卜，按 **B** 打开 **开荒手账**，把一份胡萝卜交给邻居换建材。首次盖农舍时，先在手账备料，再到小屋前的蓝图台按 **E**。观景模式也可以直接点击蓝图台。

首只母鸡会分两次备蛋。你可以卖番茄和鸡蛋，也可以留两份番茄和两枚蛋做番茄炒蛋，再从市集或普通订单出货。赚到的钱可用来扩菜田、建仓库或添运货车。想拓展水渠和风车，再接自愿参与的「溪谷复兴」供货单。

开局就能到仓库工地前、分箱台靠菜园一侧找「仓边落枝堆」和「仓边石料堆」；搬迁仓库时这两处一起移动。靠近后按 **E**，游标进入绿色落点再按 **E** 或左键。附近的材料需要三次动作，林缘粗木和溪岸石脉需要四次，产量也更高。精准一次多收一份，采完后各采集点独立恢复。木料可用于建房或给火炉添燃料，施工越到后期工钱越高。开荒手账可以定位当前有材料的地点。 [采料实机](docs/screenshots/material_gathering.jpg) · [Stardew Valley](https://store.steampowered.com/app/413150/Stardew_Valley/) · [My Time at Sandrock](https://store.steampowered.com/app/1084600/My_Time_at_Sandrock/)

| 工地 | 一级建成 | 二级扩建 | 三级设施 |
| --- | --- | --- | --- |
| 农舍 | 木屋开放鸡舍、仓库和厨房工地 | 添门廊，后续工程缩短 20% | 带窗工作厢，后续工程缩短 30% |
| 菜田 | 三畦扩到六畦 | 双渠灌溉十二畦，每闸管六畦 | 蓄水塔联通双渠，开一道闸即可补水十二畦 |
| 鸡舍 | 迎来第一只母鸡，最多住四只 | 加集蛋柜和通风屋脊，容量增至八只 | 保温育雏厢，鸡蛋可在 4 分 30 秒孵化 |
| 仓库 | 预留八份货物，开放买车 | 装卸雨棚，预留二十四份，批量出货加价 10% | 分拣厢，预留四十份，批量出货加价 15% |
| 畜棚 | 搭起避雨棚，开放牲畜领养 | 粮台集中添料，各棚扩到标准容量 | 连槽饮水系统，集中补水并减缓饥渴 |
| 厨房 | 开放六类厨具和手动作菜 | 添砖砌烟囱和出餐台，开放两份料理的委托 | 备餐厢，开放四份三星料理的晚宴委托，收尾缩短 30% |
| 风车 | 两份小麦磨成两份面粉 | 添建侧棚，一批出三份面粉 | 新增粮塔，一批出四份面粉，谷物生长加快 35% |

施工期间可以继续种植和交货，工地会依次出现地基、木架和屋顶。建好的设施可在手账点 **看设备** 定位，走近按 **E** 或在观景中点击模型使用。装货台的预留箱独立于散卖库存，取回后可以交单或烹饪。已有存档保留设施、耕地和已取得的复兴收益，也可以用 **切换到开荒档** 体验独立的新农场。

**查看升级路线。** 按 **B** 打开开荒手账，选工地后点「升级路线」并切换目标等级，可以查看前置工程、预计成本、库存缺口和图纸入口。预览不会扣款或开工。[本轮设计与验证记录](docs/experiments/homestead-growth-avatar-review-2026-12-15.md)

### 给多块田安排一轮播种

点底栏 **播种 → 田区管理 → 播种计划**，选择作物和培育方式，再点空畦。用同样的选择再点一次可以取消。切换田区会保留本轮安排，点「填满本区空位」或「沿用本区上轮」会跳过已安排的畦。检查总耗种量，点「确认播种」一起种下。种子不足时会显示缺口，关闭面板会放弃草稿。

![两区共七畦的播种计划](docs/screenshots/sowing-plan.png)

邻里订单缺少农作物时，点「缺几份 · 选种」可以直接打开计划。计划上方也能按订单缺口切换作物。异色和巨果只按合格库存计数，选择培育方式并不保证收成一定符合要求。

底栏「收获」会把成熟作物、动物产品和两座蜂箱的蜂蜜一起收入仓库。只想收某一区时，点田区管理里的「收获本区」。

田区列表会提示成熟、可补水或空闲的畦数。预计成熟时间假设当前天气、杂草和虫害保持不变，计入余水、蓄水、灌溉、沃土和风车加速。下雨、浇水或除虫后可查看更新的时间。

### 按田区开启自动照料

打开 **播种 → 田区管理 → 自动照料**，分别开启行级浇水、自动收获和工蜂补种。灌溉车一次最多处理同一排三畦缺水作物，收成进入普通库存。工蜂只在空畦沿用上茬品种与培育方式，并消耗已有种子；换种时先手种一畦。新旧存档默认关闭，离线不补做，随时可切回手动。[迭代清单、参照与资产来源](docs/farm-automation-rounds.md)

需要自己打理某块田时，点 **手动接手**，原有开关保留，其他田区不停。恢复后不会补跑。每项工作下方会解释为什么没开工，**最近完成**只显示本次游玩中已实际完成的作业。[接手、停工提示与真实场景验收](docs/farm-automation-handoff.md)

想自己规划路线，在同一面板点 **进入铺管模式**，从取水口附近逐格接管。按 **1** 铺管（6 金币/节）、**2** 在已铺管的畦边安喷头（8 金币/个）、**3** 拆件，**Esc** 退出。接通水源、打开阀门并启用自动浇水，已接入的缺水畦才会喷水。没开始自建的田区保留原来的浇水车或固定支管。[铺管手册与验收](docs/farm-irrigation-construction.md)

同一块田还可以花 **120 金币**升级 **协作工位 II**：接好管道的喷灌最多从一排扩到两排；收割机和工蜂可以一次处理同排最多两畦同类作物。阀柜、集货机构和工蜂的种袋与停靠站都会变化，但原有派工时间、种子消耗规则和手动操作不变。[升级说明与模型来源](docs/farm-automation-upgrade.md)

铺管前能预览哪几畦将接通、断开或绕行。想知道为什么没喷水，先查工位的实际覆盖，再去阀柜看示流浮子。[田区诊断与实机图解](docs/farm-automation-diagnostics.md)

新版设置把 **作业开关、管网与阀门、工位升级** 分开。可查看本区若轮到该工种会做哪几畦、耗几颗种子，再在「最近完成」核对实际结果。II 级启用巡护后，田边会出现实体工具位。[自动照料设置与实机截图](docs/farm-automation-settings.md)

在 **经营手账 → 邻里订单**，从作物订单点 **去田里看**，把合格库存、还差几份、已种未收的田畦分开看。田间定位只引导镜头，不传送、不花钱、不替你播种或交单。[操作说明与实机图解](docs/farm-order-field.md)

### 从育成到堆肥

在 **作物图鉴 → 作物** 对照 14 种作物的种植路线和实际异色概率。育成与巨果分别判定；堆肥只在外观定型前提高这一茬的异色率。**播种 → 田区管理 → 有机堆肥** 可从合适的圈舍收粪、发酵、收肥，再手动给田畦施用。**协作工位 II** 另可单独开启 **自动巡护**，不改变原有调度或替你施肥。[14 种育成概率、堆肥与巡护](docs/farm-grow-cycle.md) · [田垄与堆肥箱实机图](docs/farm-field-art.md) · [14 种作物四阶段重修图鉴](docs/crop-rebuild.md)

### Q 版农场环境重修

主路、田道、田土、围栏门扇和院间铺石按同一套比例重做，保持原有动线、开垦尺寸和交互。各类模型的进度、素材来源和实际截图见 [农场建模工作清单](docs/farm-model-worklist.md)。

仓库、农舍工作区、畜棚与鸡舍按原有建造阶数重做屋顶、入口和附属结构。想对比等级，可看 [建筑升级实机图鉴](docs/farm-building-tier-art.md)。农舍工作厢不是独立的铸剑工坊。

### 把营地布置成花园

按 **G** 打开 **庭院工坊**。第一次可以选「图纸 → 迎客花径」，在南坡空地点击预览，按 **R** 转向，再按 **Enter** 花 40 金币建好石径、野花和蕨丛。去「迎客」看看邻居今天想买什么，交货可换金币、木料和石料。

可在 **图纸 → 框选存图** 保存四套自定义布局，在 **迎客 → 主题布置** 解锁四款建筑配色。想自己设计，可以在「铺路」拖出一条小路，到「摆设」添长椅和庭灯。工地升到二级、三级后可在「精修」试装门廊、花架和灯饰。按 **F9** 搬迁建筑。建好花房后记得退出工坊，花朵会随农场时间生长。[庭院工坊图解](docs/yard.md)

### 走过第一座小桥

从三畦起步，先把菜田扩到六畦。完成溪谷复兴第一章，拿到图纸后再接通双渠，十二畦就都能种了。走过东门的木桥，花 **150 金币** 清整扩建田。接下来试着收获两种不同的三星以上作物，共六畦，解锁育种试验田。再跟着复兴任务和元素种植目标开出露水田与向阳田，最多可种 **36 畦**。

按 **F9** 预览搬迁时，留意门廊和附属厢占用的空间。仓库移走后，地基、规划台、装货台和碰撞范围都会跟着移动，原址留出的空地可以继续规划。

[三级农舍与工作厢](docs/screenshots/growth_porch.jpg) · [联渠与东门木桥](docs/screenshots/canal_crossing.jpg)

开荒与村庄复兴的节奏参考了 [Fields of Mistria](https://store.steampowered.com/app/2142790/Fields_of_Mistria/)。建筑造型参考 [Quaternius 农场建筑包](https://quaternius.com/packs/farmbuildings)（CC0），本次沿用项目内的程序化模型。

### 运货车库

点击农场停放的车或走近按 **E**，也可以从经营手账打开车库。购置下一档会保留已解锁的车，发货前可以切换。

| 车型 | 载量 | 送达时间 | 满载油费 |
| --- | ---: | ---: | ---: |
| 载货单车 | 8 份 | 14 秒 | 0 金币 |
| 箱斗三轮车 | 14 份 | 10.8 秒 | 6 金币 |
| 溪谷皮卡 | 22–40 份 | 8.6–5.9 秒 | 9–15 金币 |
| 长箱货车 | 52 份 | 12.5 秒 | 21 金币 |

加油按车型和装货量计费，从该趟货款扣除。小订单适合骑单车，大宗订单可以为载量付油费。皮卡可以分别改装动力和车斗。换漆后，农场里的车和车库预览会同步变化。旧存档已购皮卡、改装、涂装和在途运单均可接续。 [车库实机](docs/screenshots/pickup_garage.jpg) · [Farm Together 2 车库与燃料更新](https://store.steampowered.com/news/posts/?enddate=1709902852&feed=steam_community_announcements)

新开荒档的底栏 **加水** 会补满水槽，再浇最干的一畦。其他菜可以走近单独浇水，双渠建好后也可以分两次给全田补水。联渠完工后可从任一水闸给全田补水。 [三级联渠实机](docs/screenshots/connected_canal.jpg)

## 自由经营：赚第一笔钱，再决定怎么花

- **卖原料**：收成熟作物、鸡蛋或蜂蜜，到市集看今日收购价。小批量可以用载货单车发货，不必先买皮卡。
- **做加工**：留一部分食材做成料理，也可以在手作工坊加工后出售。供货单会写明品种、品质与时效，不必为了开店去打关卡。
- **接订单或继续扩建**：普通订单可选接；「溪谷复兴」是解锁水渠、风车等设施的经营供货，不是必过剧情。游玩目标可以是攒钱换车、盖自己的花园，或养出更优质的作物。

已有存档可继续使用：原有金币、库存、作物、动物和设施沿用。旧版已装车的剧情订单按原货物和锁定金额送完；尚未使用的旧远征餐食按原品质归仓，不需要删档重玩。

## 金穗会馆：赚金币，也可以花金币

![金穗会馆实机：开车驶向豪华门廊](docs/screenshots/casino_arrival.jpg)

![会馆实机：立面、真正门洞、共享门厅、桌区与三楼观景窗](docs/screenshots/casino_architecture.jpg)

![同机位实机和灰度对照：旧街机厅、丝绒牌室与三楼观星会所](docs/screenshots/casino_room_style.jpg)

[看三层装修材质](docs/screenshots/casino_floors.jpg) · [看此前装修前后与统一材质白模](docs/screenshots/casino_fitout_compare.jpg) · [看真实第一人称走访](docs/screenshots/casino_fitout_walk.jpg) · [看装修验收与素材来源](docs/casino-fitout.md) · [看三楼轮盘近景](docs/screenshots/casino_observatory.jpg) · [看三楼下注界面](docs/screenshots/casino_wager.jpg)

从 **经营手账 → 运货车库 → 开车去会馆** 出发。没有空闲皮卡时，会馆提供接驳车，不影响在途订单。途中按 **W** 加速、**A/D** 小幅转向；到门口自动停车并播放下车镜头，也可跳过。下车后以第一人称漫游：**WASD** 移动、鼠标观察、**空格** 跳跃、靠近入口或设施按 **E**。**Esc** 可释放鼠标，随后可点「返家」。

会馆电梯有可瞄准的实体楼层键：靠近后用准星对准按钮，再按 **E** 或点击左键；不瞄准直接按 **E** 打开选层面板，也可以用鼠标、数字 **1–3** 或方向键与 **Enter** 选层。楼层按钮显示本层、可达与锁定，换层后从同一侧电梯门外出来，不会跳回正门。一楼是公共区域；在一楼前台免费办银穗卡（可用金币与可兑筹码合计 ≥ 10,000，可上二楼）或金穗卡（≥ 100,000，含二楼权限）。上行仍核对余额，余额下跌不会丢卡，下楼和离场永远不受限制。瞄准实体电梯按钮试图上未开放的楼层时，牛蛙门卫会伸掌拦住并轻推；通过后则欠身请进。柜台和六处桌台旁各有岗位不同的非人职员：一楼是戴围裙的菌菇工班，二楼是绒翅侍应，三楼是披珠饰的海螺荷官。边上的小鸭嘴兽职员、折耳兔来客和三楼靠窗的狐狸也在房间里，不是屏幕头像。看装束、工具和动作认人，没有一排浮动称呼；他们不会自动开局或花费筹码。看准角色按 **E** 可听原创短拟声、读即时气泡；不交谈时没有浮字。

[看门卫验卡与两种态度的实拍](docs/screenshots/casino_membership_review.jpg) · [看一楼收银员实拍](docs/screenshots/casino_cashier_round02.jpg) · [逐角色审查手册](docs/casino-character-review.md) · [看三层荷官与动物来客的第一人称实拍](docs/screenshots/casino_staff_review.jpg) · [看六种真实 3D 桌局的第一人称实拍](docs/screenshots/casino_world_games.jpg) · [看桌局揭晓和氛围实机图](docs/screenshots/casino_round_review.jpg) · [看三轮去浮字后的实机导览](docs/screenshots/casino_wayfinding_review.jpg) · [看暮色入口和桌边氛围对照](docs/screenshots/casino_atmosphere_review.jpg) · [看第一人称近景建模复审](docs/screenshots/casino_model_review.jpg) · [会馆整体构造与动线](docs/casino-architecture.md) · [从入口找电梯](docs/screenshots/casino_lift_location.jpg) · [看电梯与怪诞职员的实机演示](docs/screenshots/casino_staff_lift.jpg) · [看 NPC 模型许可和演示验收](docs/casino-staff-lift.md)


一楼筹码柜台可用金币等额兑换筹码，至少留 **60 金币** 在农场钱包。电梯按 **会员卡等级＋钱包金币与可兑筹码** 判断上行资格，不计农场地产、不要求达成剧情任务。选好金额和选项后，才会开始一局。

| 楼层 | 主桌 | 副桌 | 访问资产 | 每局投入 |
| --- | --- | --- | ---: | ---: |
| **1F 翡翠厅 · 入门** | 两骰猜大小，合计为 7 退回本金 | **金穗弹珠**：选投口，看弹珠沿四排钉落进不同返还格 | 无限制 | 5–30 筹码 |
| **2F 绯红牌室 · 观察** | 各抽一张牌比点数，同点退回本金 | **绯红寻花**：免费观察茶盏换位，确认选中的一盏时才投入筹码 | 银穗卡 · 10,000 | 25–100 筹码 |
| **3F 金顶观星厅 · 进阶** | 37 格轮盘，选颜色、单双、三打（每组 12 个数字）或具体号码 | **星轨木驹**：选三匹木驹之一，看逐拍领跑和冲线 | 金穗卡 · 100,000 | 60–300 筹码 |

每层从门厅前进可到主桌，往右找外形不同的副桌。主桌展示实际骰点、牌面或轮盘落格；副桌的弹珠轨迹、盏位和木驹赛况也来自本局记录。六种主副桌默认操作实体机关：用准星瞄准后按 **E** 或左键，选项与启动键分开。**Tab** 打开键盘备用面板，**F1** 返回实体交互，**Esc** 离桌。[逐轮玩法清单与第一人称验收实拍](docs/casino-physical-games.md)。会馆使用独立的原创分层音景和桌面拟音，沿用农场静音设置；不以不同音效强化胜负。

每次下注前都会重新核对门槛、额度和余额，快捷筹码只填金额，不会开局。确认前可看本局投入、含本金返还和最坏损失；三楼轮盘的实体机台可逐一选 0–36，备用面板可查看覆盖范围；0 不计入单双或区段。二楼寻花可选「从容」观察，不影响结算或奖励。按 R 或点「桌面收据」，可查本次到访最近 8 笔已结算的局。结算余额写入存档；本次回执不承诺退出后恢复。输掉一局不会锁住下楼或返家。可以主动兑回筹码；直接返家也会按 1:1 结清。关游戏再来时，未兑换筹码在原存档内；存档写入失败不会扣除本局筹码。这里只使用本地单机游戏币，不充值、不兑真钱，也不要求进入会馆才能继续经营。

空间的分层参考 [The Four Kings](https://store.steampowered.com/app/260430/The_Four_Kings_Casino_and_Slots/)，桌面的氛围区分参考 [Prominence Poker](https://store.steampowered.com/app/384180/Prominence_Poker/)，牌面与结算信息的层级参考 [Balatro](https://store.steampowered.com/app/2379780/Balatro/)。主要建筑和桌面由项目内几何生成，不从其他游戏提取美术文件；入口使用 [Poly Haven Wooden Lantern 01](https://polyhaven.com/a/wooden_lantern_01)，[CC0](https://polyhaven.com/license)，将贴图缩至 512 px 并封装为本地 GLB，运行时不联网。仓库保留装卸与货仓，原试验台已移除；旧档已有的鱼饵及已生效的单次钓鱼增益仍可正常使用。

装修不再沿用同一大堂换配色。一楼是水泥地、明露木桁架、售票窗与维修台；二楼穿过帷幕才到牌桌，偏轴壁炉、书柜和折屏留出坐下来喝茶的地方；三楼用石柱拱券、八角穹顶与罗盘镶地围住观星区。素材优先使用与风格相符、许可明确的公开模型，其次参考公开展陈，最后补原创几何。

## 农场里能做什么

农场不靠常驻路牌引路：田区有出水阀，牧场入口有养护箱，工地有蓝图台。看向它们可打开原来的管理面板。[建模与复测说明](docs/experiments/farm-landmarks-review-2026-12-15.md)

| 系统 | 玩法 | 实机 |
| --- | --- | --- |
| 种植与图鉴 | 点击或走近田块按 E 收获成熟作物，空地选择种子。水分逐步消耗，可浇水、除草、捉虫。育种模式、照料和星级影响收成，还能收集巨果、异色作物以及月牙南瓜、奶茶树等奇异植物。 | [成熟巨型南瓜](docs/screenshots/giant_crop.jpg) |
| 扩田与升级 | 从底栏「播种」或点击田边的灌溉阀打开田区管理。扩建田、育种试验田、露水田和向阳田各增加 6 畦，最终可开垦 36 畦。田区可建蓄水设施、选择精品或育种专精，再建设沃土与元素晶埂。 | |
| 特色作物 | 开垦扩建田后可种炽焰椒、露滴薄荷与风铃花；选合适的田区种植，收成可进入普通库存和市集。同时可领养产山羊奶的牧场山羊。 | |
| 外围牧场 | 从「经营手账 → 牧场开发」查看仓后牧场、南原牧场和东坡牧场，也可步行到入口旁的养护工具箱按 E。整备后可以从主牧场迁入对应的山羊、奶牛或绵羊，每座可住两只，使用共用补给。 | |
| 溪谷写生 | 在实地模式靠近画面中的生灵或景物，按 **N** 记录目击。原有野生动物习性之外，晴日花蝶、雨中小舟和夜里萤火可各留一页。第一人称把目标放在画面中央附近；按 **F4 → 溪谷写生** 翻看。不发金币，也不要求打卡。 [试玩路线](docs/experiments/valley-small-moments-2026-12-16.md) |
| 建筑搬迁 | 从「经营手账 → 移动建筑」或按 **F9** 进入。蓝色蓝图可放置，红色表示冲突。搬迁会保存建筑与其中的作物、动物、设施和已摆放的装饰。原菜园南北区共用围栏，整体搬迁。 | |
| 牧场与养蜂 | 给动物添粮加水、摸摸增进亲密、从蛋窝和动物处收取产品。实地对着身边的动物按 **T**，可喂食、抱起、让路或投掷少量农作物；符合条件的牲畜可另行确认加工。可以开关围栏门、骑乘部分动物、照料幼崽并收集异色。仓库前两座蜂箱成熟后可分别采蜜。 | [异色动物](docs/screenshots/rare_coat.jpg) · [蜂箱](docs/screenshots/apiary.jpg) |
| 家常料理与探索 | 37 道菜谱，六类带标识的三维厨具对应十种做法。自定食材比例、入锅顺序与调味时机。整蛋敲开后能看到蛋白和蛋黄。食材星级与实际操作成绩共同影响成品品质。 | [选厨具](docs/screenshots/kitchen_tools.jpg) · [拖动下料](docs/screenshots/kitchen_drag.jpg) · [自由摆盘](docs/screenshots/service_free_stack.jpg) |
| 钓鱼、划船与收集 | 溪流、池塘和湖泊共 16 种鱼。按 E 查看落点、剩余鱼群和常见鱼讯，自选浮钓、沉底或拟饵。可以从码头划船到湖心寻找湖泊限定鱼。留鱼按鱼种、体长和星级计价，放流同样记入图鉴。 | [选点配饵](docs/screenshots/fishing_tackle.jpg) · [收线搏鱼](docs/screenshots/fishing.jpg) · [鱼类图鉴](docs/screenshots/fish_book.jpg) |
| 铸剑工坊 | 在全景点击铜锤工坊，或走到铁砧前按 E。低头看坯料，墙上的刻板会更新估价和评级。落锤会迸出火星与金属回响。风箱和翻面控制火候，三档淬火可以侧重韧性、卸力或锋利。巨型作物可以锻成锤、枪和匕首，强化后会演变出双锋、环刃和双锤头。 | [墙上刻板与铁砧](docs/screenshots/forge_workbench.jpg) · [火炉](docs/screenshots/forge_first_person.jpg) · [水桶淬火](docs/screenshots/forge_quench_first_person.jpg) |
| 行情与报纸 | 分类查看商品买卖报价和 7、21、60 个游戏日的收购价走势。点击图上的日期可看对应报道，从晨报的物产提示可回到该品种；当日交易仍按实际运单报价。 | [分类行情](docs/screenshots/market.jpg) · [每日晨报](docs/screenshots/newspaper.jpg) |
| 邻里订单与料理委托 | 牧场小日记提供普通、精品和收藏订单。信箱另有带需求和时效的料理委托，接单时可核对奖励，装车后等送达。 | [料理委托](docs/screenshots/commission.jpg) |
| 溪谷复兴与丰收祭 | 用作物、料理和蜂蜜交单，取得水渠与风车的图纸和建材。设施建成后开始提供对应收益。丰收祭每日可按偏好和料理品质争取名次。 | [溪谷复兴](docs/screenshots/valley.jpg) |
| 林间探索与桌面模式 | 从农场走过果园、林道、小溪和码头。日夜与天气改变光线、水面和雨景，观景模式可以移动镜头；切换桌面模式可以把牧场放在桌面一角。 | [开场菜单](docs/screenshots/prologue.jpg) · [码头](docs/screenshots/harbor.jpg) |

![搏鱼时，观察右侧张力、鱼的体力和收线进度](docs/screenshots/fishing.jpg)

### 钓鱼与渔具

- **看水选点。** 在溪边、池塘栈板或离港的船上按 E，选择岸草、水心或深槽。长按 **E** 或抛竿按钮蓄力，松开时按力度和竿距改变真实落点。轻落会更快等到鱼口，落到岸上可以重新抛。留鱼扣减当地鱼群，次日恢复。 [抛竿实机](docs/screenshots/fishing_tackle.jpg)
- **找鱼群。** 看水面上连续扩散的三圈波纹。鱼群位置按游戏内的日期和四小时时段选定，抛竿期间保持不变。准确度达到 70% 且命中鱼群时，等鱼时间缩短 28%。钓法和水域也匹配时，二星及以上鱼种的相对抽取权重变为 1.85 倍。 [瞄准水纹](docs/screenshots/fishing_school.jpg)
- **按目标配装备。** 岸草浮钓适合谷香团，深槽沉底可以带蚯蚓或发酵谷糟，拟饵可以用可重复使用的铜叶亮片。渔具商人按钓鱼等级开放 6 款鱼竿，竿距、耐磨、控线宽容度和擅长钓法各有差异。厨房可制作谷香团、果蜜饵和发酵谷糟。
- **搏鱼后留鱼。** 绿色张力带中能收线并消耗鱼的体力。线松久了，鱼会恢复体力并可能冲刺。冲刺时往反方向拉，线绷紧时按 R 放线，合适时用空格提竿。鱼累了且收线完成，就能拉上来称重、留鱼或放流。 [水面搏鱼](docs/screenshots/fishing.jpg)
- **每日护溪。** 结算时点「放回水中」。同一天放流两种不同的鱼，可获得木料和石料各 2 份，每天一次。重复鱼种不会重复计数，放流也会记入鱼类图鉴。 [放流结算](docs/screenshots/release_survey.jpg)

落点和鱼种习性参考可自由探索水域与分钓法装备的设计。销售所得可以购置渔具，逐步解锁更远落点。 [Call of the Wild: The Angler](https://store.steampowered.com/app/1408610/Call_of_the_Wild_The_Angler/) · [Fishing Planet](https://store.steampowered.com/app/380600/Fishing_Planet/) · [DREDGE](https://store.steampowered.com/app/1562430/DREDGE/)

## 手作厨房

在「自由下锅」可选**正式出品**和**创意练习**：正式出品按仓库备料，可在 1–10 份间调整；创意练习可以从单食材试做，不扣库存，也不出货或解锁菜谱。选好模式后直接点平底锅、炒锅、炖锅、蒸笼、烤箱或调理碗。厨具下方有名称和图标，选中后再挑铁板、油炸、砂锅炖煮、研磨等做法。选择食材和份量后进入三维操作台，左边拖放食材，右边调火、调味和看熟度。预热、下料、开盖、翻面和调味的时机由你控制。熟度超过约三分之一后再补食材，出品会计入后下食材的熟度损失。

揭盖或打开炉门后才能继续投料，炸篮需要先提起。点调料瓶撒料，拖动炉火调整温度。煎锅、煎板和炒锅里的油会随倒入的份数铺开，油热下料才会听到明显的滋啦声。食材按入锅时机上色和软化，炒锅翻动时，各块食材会分别抛起并落回锅中。参考了《Cooking Simulator》的切、倒、翻反馈，以及《Chef Life》从备菜到自由摆盘的做法。 [Cooking Simulator](https://store.steampowered.com/app/641320/Cooking_Simulator/) · [Chef Life](https://store.steampowered.com/app/1122340/Chef_Life_A_Restaurant_Simulator/)

鸡蛋和鸭蛋整颗上砧板，下锅时蛋壳分开，蛋白摊开并随火候从透亮变为凝固。用锅铲翻拌时，蛋黄和蛋白会散开，受热凝成小块。盛盘时延续出锅时的形态。

| 做法 | 厨具和餐具 | 操作 | 实机 |
| --- | --- | --- | --- |
| 蒸 | 竹蒸笼 → 竹蒸屉 | 补水上屉、盖上蒸熟、揭盖出锅 | [蒸笼](docs/screenshots/kitchen_steam.jpg) · [竹屉](docs/screenshots/service_steam.jpg) |
| 煎 | 铸铁平底锅 → 椭圆煎盘 | 热锅下料，分别照看两面的熟度和煎痕 | [平底锅](docs/screenshots/kitchen_pan.jpg) · [煎盘](docs/screenshots/service_pan.jpg) |
| 铁板 | 铸铁煎板 → 铸铁方盘 | 热板摊开后翻面，用玉米、石磨面粉和鸡蛋制作铁板玉米饼 | [厨具架](docs/screenshots/kitchen_tools.jpg) |
| 烤 | 砖炉烤箱 → 方形烤盘 | 合门预热、入炉复关、看上色出炉 | [烤箱](docs/screenshots/kitchen_oven.jpg) · [烤盘](docs/screenshots/service_oven.jpg) |
| 煮 | 双耳汤锅 → 深口汤碗 | 保持轻沸，间歇搅动并补汤 | [汤锅](docs/screenshots/kitchen_pot.jpg) · [汤碗](docs/screenshots/service_pot.jpg) |
| 炖 | 陶制砂锅 → 釉陶汤钵 | 利用砂锅的蓄热慢炖番茄和牛肉，间歇搅动并补汤 | [砂锅菜摆盘](docs/screenshots/service_free_stack.jpg) |
| 炸 | 提篮炸锅 → 衬纸炸篮 | 热油下篮，金黄后提篮并等沥油 | [提篮](docs/screenshots/kitchen_fry_drain.jpg) · [炸篮](docs/screenshots/service_fry.jpg) |
| 炒 | 圆底炒锅 → 浅口炒菜盘 | 热锅下料，沿锅面划动或点锅铲翻炒 | [炒锅](docs/screenshots/kitchen_wok.jpg) · [菜盘](docs/screenshots/service_wok.jpg) |
| 拌 | 搅拌碗 → 手作餐碗 | 放入配菜或奶昔食材，沿碗边划动让食材拌匀 | [搅拌碗](docs/screenshots/kitchen_mix.jpg) · [餐碗](docs/screenshots/service_mix.jpg) |
| 捣 | 研磨石臼 → 砂岩浅碗 | 点动石杵，把草莓和蜂蜜捣成蜜莓蓉 | [厨具架](docs/screenshots/kitchen_tools.jpg) |

切配、火候、熟度、手法、调味、摆盘分别给分，权重依次为 12%、18%、24%、16%、20%、10%。系统按实际参与的工序折算总分。盐、黑胡椒、蒜末、生抽、米醋等按份加入，过量会扣分，油和葱花还看下料时机。成品星级综合原料与操作。自由试做配法不对，或熟度和成绩未达标时，会得到像素大杂烩。 [评分明细](docs/screenshots/kitchen_grade.jpg)

切配时在完整食材上按住左键划线，松开后沿这条线分开模型并露出新断面。分开的块可用右键拖动，也可以从其他角度再切。右上可换食材，点「切配完成」进入下一步。

摆盘可直接使用刚切下的不同形状。拖到盘内可以叠放，也可以把已放的食物拖回备菜板。滚轮旋转，**Shift + 滚轮** 翻转，右键取消本次移动。摆盘分按主要食材是否齐全结算，同一种食材可以只选喜欢的几块。按 **回车** 确认后，镜头拉近成品再展示评分。首次发现会弹出菜品图和星级，菜谱熟练度达到 100 后可自动烹饪。 [成品近景与评分](docs/screenshots/kitchen_closeup_score.jpg)

## 工坊锻造

从「经营手账」选「铸剑工坊」定位。全景点击带铜锤标志的建筑即可进入。实地模式从菜园南侧沿土路走上宽坡道，可先在木门廊转身，绕到两侧的备料台、柴架和工具台，也可以沿中间石铺道走到铁砧前按 **E**。角色走进室内时会切换到屋顶剖视，走出后恢复完整外观。 [工坊外观](docs/screenshots/forge_exterior.jpg) · [室内走动](docs/screenshots/forge_walkaround.jpg)

木石工坊使用主屋顶、门廊斜顶和贯通炉灶的烟囱，结构参考了开放式铁匠铺。帧率上限在农场「设置 → 画面与声音」统一选择，30、60、120 FPS 档在工坊同样生效。 [开放式铁匠铺参考](https://tevy.dev/models/blacksmith-forge)

常规坯料新增胡萝卜刺剑、卷心菜叶剑、星灯莓弧剑和石磨面粉双叉剑。每种各消耗一份对应的农场原料及金币，拥有独立的刃形、剑柄和进阶名称。巨型作物也可用于改造武器形态。 [云麦并锋 +20](docs/screenshots/forge_farm_blade.jpg)

工位左侧可筛选剑、长枪、盾牌和锤。穗杆长枪用玉米，青垛盾用卷心菜，磨石锤用石磨面粉。强化和评级越高，成品经验越多。出售价格随强化增加并逐步放缓，当天多次出售同类武器会降低采购报价。点「收工结算」可以选择直售、交付公会或次日拍卖。拍卖需付挂牌费，成交另扣 6%。

右上角「工匠公会」可接委托或报名试铸。报名后立刻开始计时，三阶分别限时 78、69、62 秒。考核要求新铸指定的武器，并逐级提高强化与评级要求。中、高阶还要求有效淬火。 [工匠公会实机](docs/screenshots/forge_guild.jpg)

从 +3 起，合格的落锤有小概率点亮虹纹。每次持续约 1.9–3.6 秒，工位顶部显示彩色倒计时。倒计时亮起时可快速点按，应力暂时冻结，碎裂率降为 0%，仍可能出现损伤。时间一到，未落下的连击取消，下一锤恢复常规风险。 [虹纹倒计时](docs/screenshots/rainbow_window.jpg) · [ForgeTax](https://store.steampowered.com/app/5245810/ForgeTax/)

进入工位后从站立第一视角低头看武器。正面墙上的铜边刻板显示武器名、强化等级和估价，成品还会显示当前直售价和锻造经验。需要查看属性和补给时，点左侧的「坯料」。坯料放稳在铁砧后，底边才显示下一锤的四种结果概率。 [估价刻板与铁砧](docs/screenshots/forge_workbench.jpg)

把坯料向左拖入炉膛，接近有效落点时炉火会亮起。常规坯料每次回炉消耗一份木料。按住 **空格** 鼓风，按 **Q** 翻面，观察金属由暗红向橙黄再到亮白变化，按 **E** 取回。 [第一视角炉前](docs/screenshots/forge_first_person.jpg)

把热坯向右拖入水桶，接近水面时桶缘会发亮。观察蒸汽、波纹和金属表面颜色，按 **E** 或 **空格** 提起。入水时机影响随后的锻打，有效淬火还可能留下湖蓝、虹砂或金棱纹路。 [第一视角淬火](docs/screenshots/forge_quench_first_person.jpg)

每次锻打幸存强化 +1。+3、+7、+10 后每升 5 级仍有异变，在 +20、+25、+35、+50 会额外改变轮廓。普通成品强化到 +3 就可按当天采购价出售。

按当前强化等级计算基础碎裂率。+0 到 +3 的基础碎裂率为 0%，+12 为 5%，+25 为 16%，+50 为 32%。火候、应力、脆化、料理和淬火会影响现场显示的概率。铁锤根据坯料实际表面落点，火花从接触处迸出。 [落锤实机](docs/screenshots/forge_sparks.jpg)

仓库里的巨型南瓜、番茄、玉米、草莓或月牙南瓜，可分别锻成瓜棱大锤、花萼弯刀、穗粒长枪、莓心匕首与月瓜弯镰。材料会改变武器模型、护手和柄缠。在工坊中可使用库存料理辅助锻造；成品用于定价、委托和出售。 [+35 双瓜重锤实机](docs/screenshots/forge_giant.jpg)

| 料理 | 接下来三锤的效果 |
| --- | --- |
| 南瓜浓汤 | 每锤应力少增 4，基础碎裂率最多降低 6 个百分点 |
| 香煎溪鱼 | 基础暴击率提高 12 个百分点 |
| 番茄炒蛋 | 每锤幸存时韧性额外 +4 |
| 蜂蜜牛奶 | 每锤幸存时元素共鸣额外 +5 |

## 常用操作

[小游戏、行情和晨报的入口与验证说明](docs/experiments/farm-play-market-2026-12-16.md)

| 场景 | 操作 |
| --- | --- |
| 牧场 | **WASD** 移动，镜头平滑跟随位置并保持当前朝向。起步和刹停有过渡，步幅跟随实际移动距离变化。**Shift** 奔跑，**空格** 跳跃，**E** 就近交互。**P** 暂停或继续。观景时也可用 **空格** 暂停或继续。 |
| 镜头 | 滚轮缩放，右键拖拽转向，观景时中键拖拽平移。**F7** 切换实地与观景，**F8** 切换桌面模式，**F11** 切换全屏，**Tab** 切换 HUD。按 **V** 进入静赏，保留时刻、天气和补给提醒，**V** 或 **Esc** 返回；静赏不改变农场运行速度。[沉浸感设计与验收](docs/experiments/meadow-immersion-review-2026-12-15.md) |
| 芽芽漫步 | 在 **F7** 实地模式步行时按 **C** 进入第一人称。鼠标环顾，看向近处目标后按 **E** 或左键互动；右键摸摸；对准鸡、雏鸡、鸭或兔按 **F** 抱起，按 **F** 或右键轻放。**Shift＋左键** 伸脚让路。按 **C** 或 **Esc** 切回原实地视角。按住 **Shift** 跑时可见双手交替，镜头不会随脚步上下晃。划船、钓鱼也可用 **C** 切换视角，其他专用玩法保留各自镜头。[设计与试玩路线](docs/experiments/farm-on-foot-and-afloat-2026-12-16.md) |
| 建筑搬迁 | **长按左键**拖到目标处，松手放置。也可点选建筑，用 **WASD** 每次移动半米，按 **Enter** 放置。**Esc** 取消预览或退出。在红色位置放置会回到原位。 |
| 庭院工坊 | **G** 打开或退出。**R** 旋转图纸或摆件，**Ctrl+Z** 撤销铺路、摆设或图纸施工，**Ctrl+Y** 重做，**Q / E** 旋转视角。右键或 **Esc** 取消当前操作。 |
| 铸剑 | 全景点铜锤工坊，实地到铁砧前按 **E**。**左键** 点按或长按锤击，拖坯料回炉或淬火。回炉时按住 **空格** 鼓风，**Q** 翻面，**E** 取回。淬火时按 **空格** 取回，**Esc** 返回农场。 |
| 手作料理 | **左键拖动划切**，点厨具模型，拖食材入锅，点调料瓶，拖炉火控温。装盘时可滚轮转向、**Shift + 滚轮** 翻转、右键取消移动。**回车** 看成品和评分。 |
| 采料 | 到落枝堆或石脉旁按 **E**，游标进绿区时按 **E** 或左键挥工具。 |
| 钓鱼 | 到钓点按 **E** 选落点与钓法，再长按 **E** 蓄力、松开抛竿。咬钩时按左键，随后按住或松开左键控张力。**Q** 逗饵，**空格** 抬竿，**R** 放线。鱼挣扎时按反方向键。 |
| 划船 | 码头旁按 **E** 上船，**WASD** 划船，湖中按 **E** 抛竿，**F** 回港。 |

## 本地动物素材

牧场动物使用了 SURIYUN 的 Cute Pet 模型和纹理。公开工程保留导入配置和游戏数据。运行前需要准备项目已转换好的 GLB、配套 PNG 和 coats 子目录的贴图，保持原文件名。所需 GLB 如下。

- alpaca.glb、cat.glb、chick.glb、chicken.glb、cow.glb、dog.glb
- duck.glb、goata.glb、horse.glb、pig.glb、rabbit.glb、sheep.glb

已有完整工程的团队成员可以从原工程复制 assets/animals 中缺少的文件。Unity 素材包中的 FBX 需先转换并保留工程所用的动画名，单独下载素材包后应先完成此步骤。 [素材来源](https://assetstore.unity.com/packages/3d/characters/animals/mammals/cute-pet-96976)

如果启动时弹出缺失模型清单，核对相应的 GLB 文件，然后用 Godot 打开 project.godot，等待导入结束后再试。

## 工程入口

- scenes/main.tscn 和 scripts/main.gd 负责启动、农场世界和界面的装配。
- scripts/farm_state.gd 管理存档、种植、养殖和经营状态。
- assets 与 shaders 存放美术、音频和着色器。字体许可在 assets/ui/fonts。截图采自独立验收存档，位于 docs/screenshots。

## 创建者模式

创建者模式仅在 Godot 编辑器版带 `--creator` 参数启动时启用。在 Windows 开发工程里双击「启动创建者模式.cmd」，进入牧场后按 **F10**，或从设置打开「创建者模式」。从命令行启动时，在引擎参数后加 `-- --creator`。

常用数据和任务页适合快速准备测试场景，完整存档页可分区搜索并编辑 JSON。点击「应用并保存」会先写入 `farm.creator.backup.json`，再保存并重载牧场。「读取上次备份」会将备份载入草稿，可检查后再应用。需要独立测试存档时，可以同时传入 `--save-dir=绝对路径`。

## 厨具和锻造音效素材

- 厨房的平底锅、汤锅、砂锅、搅拌碗、刀和餐盘采用 Kay Lousberg 的 KayKit Restaurant Bits 1.0 模型，许可证为 CC0。项目把模型转为 GLB，并让厨具共用一张原贴图。 [源文件](https://github.com/KayKit-Game-Assets/KayKit-Restaurant-Bits-1.0/tree/153c8a7535b48237854cb54ff6890679f8c574d1/addons/kaykit_restaurant_bits/Assets/gltf) · [许可](https://github.com/KayKit-Game-Assets/KayKit-Restaurant-Bits-1.0/blob/153c8a7535b48237854cb54ff6890679f8c574d1/LICENSE.txt)
- 厨房的整颗鸡蛋和鸭蛋以 Kenney 的 Egg 模型为基础，采用 CC0。蛋壳裂面、蛋白、蛋黄和受热后的小块由游戏生成，煎蛋蛋白轮廓参考 Quaternius 的 CC0 模型。 [整蛋与许可](https://poly.pizza/m/7AertTbq90) · [煎蛋参考](https://poly.pizza/m/NVrB2yd66v)
- 台式铁板保留了 3DAssets.dev 原模型的台面、油槽和控制件，并转成 Godot 可导入的网格。石臼使用 Pixor 的臼体与可移动石杵。两个来源均采用 CC0。 [铁板](https://3dassets.dev/assets/restaurant-kitchen-and-dining-flat-top-griddle-31d78603) · [石臼与石杵](https://pixor.art/library/lab/mortar-pestle/)
- 新剑的握柄和护手比例参考了 Quaternius 的武器模型，刃形随强化变化，由游戏生成。 [Modular Weapons Pack](https://quaternius.com/packs/medievalweapons.html)
- 两条金属回响混入了 rubberduck 发布的 `hammer_02`、`hammer_03`、`metal_hit_02` 和 `metal_hit_05` 样本。源样本采用 CC0。 [OpenGameArt 音效包](https://opengameart.org/content/100-cc0-metal-and-wood-sfx)
- 油锅的滋啦声使用 magnuswaker 的 CC0 录音，按入锅食材和温度调节音量。新盾、锤和长枪借鉴免费模型的轮廓，强化模型由游戏实时生成。 [Sizzler](https://freesound.org/people/magnuswaker/sounds/540080/) · [Quaternius](https://quaternius.com/packs/medievalweapons.html) · [Mint 中世纪模型参考](https://mint.gg/free-3d-models/category/medieval-fantasy)

## 扩建设施的素材

- 磨坊、粮台和仓库所用的粮袋来自 Innerscene，采用 CC0。仓库的托箱复用项目已有木箱。 [粮袋原始模型和许可](https://www.innerscene.com/tools/library/3d-parts/low-poly-farm-feed-sack-d24b1254)
- 联渠蓄水塔和风车粮塔采用 Quaternius 发布的 CC0 模型，并按游戏地形调整尺度与基座。皮卡复用项目的原车型，追加车漆和可见的改装件。 [Water Tank](https://poly.pizza/m/XVB8vUbnZb) · [Silo House](https://poly.pizza/m/ZgstejsAcN)
- 采集斧来自 Quaternius，矿镐来自 CreativeTrio，均采用 CC0，并按角色握点调整尺寸。铁剑使用 Quaternius 模型的护手与缠柄，盾坯使用其盾面网格。 [斧](https://poly.pizza/m/W0UYZPYSXf) · [镐](https://poly.pizza/m/cJp88qPPLc) · [剑](https://poly.pizza/m/9lLmH8Et4K) · [盾](https://poly.pizza/m/srN1KGAO7f)
- 长箱货车取自 Kenney 的 CC0 Car Kit，并把原调色贴图打入 GLB。单车和三轮按货台、转向柱、车架与轮组分别建模。 [Kenney Car Kit](https://kenney.nl/assets/car-kit) · [货运单车参考](https://tevy.dev/models/cargo-bicycle)

## 钓鱼素材

- 鱼获的 GLB 网格和游动、离水动作来自 Quaternius 的 CC0 模型。项目按鱼种调整配色、轮廓比例与尺寸，图鉴使用这些游戏内模型渲染。 [Tetra](https://poly.pizza/m/l6AhogdZHe) · [Goldfish](https://poly.pizza/m/qS6CgsWFAh) · [Koi](https://poly.pizza/m/qyGtRmhgzl) · [Armored Catfish](https://poly.pizza/m/mtd9QK5yCe) · [Flower Horn](https://poly.pizza/m/ExfO0SGWmf) · [Betta](https://poly.pizza/m/Vg8IlYjdZi) · [Piranha](https://poly.pizza/m/F7bCnF1BFf)
- 拟饵使用 Quaternius 的 CC0 模型，铜叶亮片使用单独配色。鱼竿的导环和轮座参考同一作者的素材，竿身分节、弯曲和鱼线连接由角色动画驱动。 [拟饵](https://poly.pizza/m/3PCaOuRgtU) · [鱼竿参考](https://poly.pizza/m/0YAR0Lg58p)
- 磨坊的料斗、上下磨盘和出粉槽参考 Mount Vernon 的磨坊实物资料，模型尺寸按溪谷地形和交互点适配。 [磨坊实物资料](https://www.mountvernon.org/education/wheat-farming-at-mount-vernon/focus-question-3)
