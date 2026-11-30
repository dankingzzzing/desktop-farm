# 桌面农场 · A Little Meadow

在溪谷种菜、养动物、研究食材和接单送货。信箱里忽然多了一封来自月亮的信。你从一份番茄炒蛋做起，开着皮卡追查月亮越吃越大的原因。

![溪谷农场实机全景](docs/screenshots/farm.jpg)

## 从哪里开始

1. 克隆仓库，把下文列出的授权动物素材补进 assets/animals。
2. 用 **Godot 4.7.2** 导入 project.godot，等资源扫描结束后按 **F5**。短片停在漫画分镜上后即可点 **开始游戏**。游戏默认全屏，按 **F11** 可以切换窗口。
3. 进入农场后点左侧任务卡上的 **月亮来信**，或走到信箱旁按 **E**。想继续日常经营，可以在 **经营手账** 打开厨房、行情、订单、实验台和图鉴。

## 主线《月亮饿了》

| 章节 | 本章玩法与完成条件 | 实机 |
| --- | --- | --- |
| 第一章 · 四百年没吃饭 | 收番茄和鸡蛋，经过切料、搅拌和翻炒做出一份番茄炒蛋。皮卡送达后读回信，抬头看月亮第一次变大。缺货时可领一次首单备料。 | [接单](docs/screenshots/01_first_letter.jpg) · [手动料理](docs/screenshots/02_first_cooking.jpg) · [月亮异变](docs/screenshots/03_moon_growth.jpg) |
| 第二章 · 旧桥拦车 | 从信箱或停在农场的皮卡进入旧桥。守卫冲撞前地面会亮起预警，侧闪后趁停顿反击，最后收起古印。 | [旧桥遭遇](docs/screenshots/04_old_bridge.jpg) |
| 第三章 · 古印下的封印 | 阅读三块石碑，与守护者交谈。回实验台用一份胡萝卜和一份小麦检验样本，研磨、过滤后从检测仪上判断能量要流向哪一侧。 | [遗迹](docs/screenshots/05_ruins.jpg) · [样本检测](docs/screenshots/06_moon_sample.jpg) |
| 第四章 · 一份安全的晚饭 | 用首趟备料做月牙蜜派。击退运输路上的影子，再走在皮卡旁护送到传送门。交付成功才结算蜜派。 | [蜜派摆盘](docs/screenshots/07_moon_pie_plate.jpg) · [护送](docs/screenshots/08_delivery_portal.jpg) |
| 第五章 · 月心的封印 | 在铁砧累计三次有效落锤，铸成封印剑。进入月心后稳定供餐回路，切断三处紫色连接，再躲避饕影的冲撞和震波，完成封印。 | [铸剑](docs/screenshots/09_forge.jpg) · [月心回路](docs/screenshots/10_core_connections.jpg) · [终战](docs/screenshots/11_core_fight.jpg) |
| 尾声 · 仍有晚饭 | 月亮恢复原来的大小。信箱按游戏日轮换三道晚饭，每天可接送一份。经营、钓鱼和委托照常开放。 | [月亮复原](docs/screenshots/12_finale.jpg) · [尾声订单](docs/screenshots/13_epilogue.jpg) |

远征走独立场景，进入时暂停农场时间，皮卡有其他送货任务时会等它返程。可以备一份南瓜浓汤抵挡受击，或带香煎溪鱼缩短闪避冷却。关卡胜利结算时扣除所选补给，失败可从入口重试。主线在章节节点保存，第一章已完成的旧档可直接去旧桥。

![旧桥地面标出了守卫即将冲撞的方向](docs/screenshots/04_old_bridge.jpg)

## 农场里能做什么

| 系统 | 玩法 | 实机 |
| --- | --- | --- |
| 种植与图鉴 | 点击或走近田块按 E 收获成熟作物，空地选择种子。水分逐步消耗，可浇水、除草、捉虫。育种模式、照料和星级影响收成，还能收集巨果、异色作物以及月牙南瓜、奶茶树等奇异植物。 | [成熟巨型南瓜](docs/screenshots/giant_crop.jpg) |
| 牧场与养蜂 | 给动物添粮加水、摸摸增进亲密、从蛋窝和动物处收取产品。可以开关围栏门、骑乘部分动物、照料幼崽并收集异色。仓库前两座蜂箱成熟后可分别采蜜。 | [异色动物](docs/screenshots/rare_coat.jpg) · [蜂箱](docs/screenshots/apiary.jpg) |
| 家常料理与探索 | 厨房已有 28 道正选菜谱。自行组合食材探索，结果成功后记进手账；失败会得到像素大杂烩。手作包含切料、搅拌、控温、翻炒和摆盘，食材星级会影响成品，熟练菜谱可走快捷制作。 | [手作摆盘](docs/screenshots/07_moon_pie_plate.jpg) |
| 钓鱼、划船与收集 | 溪流、池塘和湖泊共 8 种鱼。可以从码头划船到湖心，挑战只在湖里出现的银瀑鳟和夜潮鲤。以左键控张力，用反方向键化解冲刺，择机抬竿或放线。钓鱼经验、鱼竿和饵料会影响手感与鱼获。 | [收线搏鱼](docs/screenshots/fishing.jpg) · [湖泊图鉴](docs/screenshots/fish_book.jpg) |
| 实验台 | 从仓库实验台进入。教学引导把样品移到设备槽、托盘和检测槽，读出成分与体积，再按要求操作研磨、萃取、加热、过滤、蒸发等装置。成品可用于钓鱼、种植和繁育，主线另外有一份守护者样本。 | [常规实验台](docs/screenshots/lab.jpg) · [主线分流](docs/screenshots/06_moon_sample.jpg) |
| 行情与报纸 | 分类查看商品买卖报价和 7、21、60 天走势。每日有小幅波动，报纸事件会进一步影响对应品类。结合仓库决定买入、存货、装车出售，价格随订单锁定并在送达后结算。 | [分类行情](docs/screenshots/market.jpg) · [每日晨报](docs/screenshots/newspaper.jpg) |
| 邻里订单与料理委托 | 牧场小日记提供普通、精品和收藏订单。信箱另有带需求和时效的料理委托，接单时可核对奖励，装车后等送达。 | [料理委托](docs/screenshots/commission.jpg) |
| 溪谷复兴与丰收祭 | 用作物、料理、蜂蜜完成三步复兴，解锁更长的浇水湿润时间、风车缩短烹饪时间和丰收祭。每日可按偏好与料理品质争取名次。照料与交单累积牧场经验，解锁庭院装饰。 | [溪谷复兴](docs/screenshots/valley.jpg) |
| 林间探索与桌面模式 | 从农场走过果园、林道、小溪和码头。日夜与天气改变光线、水面和雨景，观景模式可以移动镜头；切换桌面模式可以把牧场放在桌面一角。 | [开场菜单](docs/screenshots/prologue.jpg) · [码头](docs/screenshots/harbor.jpg) |

![溪流甩竿后，观察右侧张力和收线进度](docs/screenshots/fishing.jpg)

## 常用操作

| 场景 | 操作 |
| --- | --- |
| 牧场 | **WASD** 移动，**Shift** 奔跑，**E** 就近交互。**空格** 暂停或继续。 |
| 镜头 | 滚轮缩放，右键拖拽转向，观景时中键拖拽平移。**F7** 切换实地与观景，**F8** 切换桌面模式，**F11** 切换全屏，**Tab** 切换 HUD。 |
| 远征 | **WASD** 移动，**WASD + Shift** 闪避，**左键 / 空格** 攻击，**E** 收印、读碑、落锤或稳定供餐回路。**Esc** 离开。 |
| 钓鱼 | 到钓点按 **E**，咬钩时按左键；收线时按住或松开左键维持张力。**Q** 逗饵，**空格** 抬竿，**R** 放线，鱼跑线时用反方向扳回。 |
| 划船 | 码头旁按 **E** 上船，**WASD** 划船，湖中按 **E** 抛竿，**F** 回港。 |

## 本地动物素材

牧场动物使用了 SURIYUN 的 Cute Pet 模型和纹理。公开工程保留导入配置和游戏数据。运行前需要准备项目已转换好的 GLB、配套 PNG 和 coats 子目录的贴图，保持原文件名。所需 GLB 如下。

- alpaca.glb、cat.glb、chick.glb、chicken.glb、cow.glb、dog.glb
- duck.glb、goata.glb、horse.glb、pig.glb、rabbit.glb、sheep.glb

已有完整工程的团队成员可以从原工程复制 assets/animals 中缺少的文件。Unity 素材包中的 FBX 需先转换并保留工程所用的动画名，单独下载素材包后应先完成此步骤。 [素材来源](https://assetstore.unity.com/packages/3d/characters/animals/mammals/cute-pet-96976)

## 工程入口

- scenes/main.tscn 和 scripts/main.gd 负责启动以及农场、远征和界面之间的切换。
- scripts/farm_state.gd 管理存档、种植、养殖和经营状态。scripts/moon_story.gd 管理章节条件及结算，scripts/moon_expedition.gd 与 scripts/moon_route_site.gd 负责远征战斗和场景。
- assets 与 shaders 存放美术、音频和着色器。字体许可在 assets/ui/fonts。截图采自独立验收存档，位于 docs/screenshots。
