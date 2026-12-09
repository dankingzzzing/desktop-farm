# 桌面农场 · A Little Meadow

在溪谷种菜、养动物、研究食材和接单送货。信箱里忽然多了一封来自月亮的信。你从一份番茄炒蛋做起，开着皮卡追查月亮越吃越大的原因。

![溪谷农场实机全景](docs/screenshots/farm.jpg)

## 从哪里开始

1. 克隆仓库，把下文列出的授权动物素材补进 assets/animals。
2. 用 **Godot 4.7.2** 导入 project.godot，等资源扫描结束后按 **F5**。短片停在漫画分镜上后即可点 **开始游戏**。游戏默认全屏，按 **F11** 可以切换窗口。
3. 进入农场后点左侧任务卡上的 **月亮来信**，或走到信箱旁按 **E**。想继续日常经营，可以在 **经营手账** 打开厨房、行情、订单、实验台和图鉴。

首次导入完成后，也可以双击「启动桌面农场.cmd」运行。Godot 按 F5 前会保存已打开的脚本。编辑使用单空格缩进的脚本时，可在「编辑器设置」中启用「高级设置」，再到「文本编辑器 → 行为 → 文件」关闭「保存时转换缩进」，以保留原有缩进。

## 主线《月亮饿了》

在「经营手账 → 主线记录」切换《月亮饿了》与「溪谷复兴」。每章都可查看解锁条件、完成条件和奖励。月亮来信和扩建田也有直接入口。

| 章节 | 本章玩法与完成条件 | 实机 |
| --- | --- | --- |
| 第一章 · 四百年没吃饭 | 收番茄和鸡蛋，切配后用炒锅调味、翻炒，再摆盘做出第一份番茄炒蛋。皮卡送达后读回信，抬头看月亮第一次变大。缺货时可领一次首单备料。 | [接单](docs/screenshots/01_first_letter.jpg) · [手动料理](docs/screenshots/02_first_cooking.jpg) · [月亮异变](docs/screenshots/03_moon_growth.jpg) |
| 第二章 · 旧桥拦车 | 从信箱或停在农场的皮卡进入旧桥。守卫冲撞前地面会亮起预警，侧闪后趁停顿反击，最后收起古印。 | [旧桥遭遇](docs/screenshots/04_old_bridge.jpg) |
| 第三章 · 古印下的封印 | 阅读三块石碑，与守护者交谈。回实验台用一份胡萝卜和一份小麦检验样本，研磨、过滤后从检测仪上判断能量要流向哪一侧。 | [遗迹](docs/screenshots/05_ruins.jpg) · [样本检测](docs/screenshots/06_moon_sample.jpg) |
| 第四章 · 一份安全的晚饭 | 用首趟备料做月牙蜜派。击退运输路上的影子，再走在皮卡旁护送到传送门。交付成功才结算蜜派。 | [蜜派摆盘](docs/screenshots/07_moon_pie_plate.jpg) · [护送](docs/screenshots/08_delivery_portal.jpg) |
| 第五章 · 月心的封印 | 进入农田南侧带铜锤标志的工坊，用封印坯铸成 B 级及以上的封印剑。进入月心后稳定供餐回路，切断三处紫色连接，再躲避饕影的冲撞和震波，完成封印。 | [铸剑](docs/screenshots/09_forge.jpg) · [月心回路](docs/screenshots/10_core_connections.jpg) · [终战](docs/screenshots/11_core_fight.jpg) |
| 尾声 · 仍有晚饭 | 月亮恢复原来的大小。信箱按游戏日轮换三道晚饭，每天可接送一份。经营、钓鱼和委托照常开放。 | [月亮复原](docs/screenshots/12_finale.jpg) · [尾声订单](docs/screenshots/13_epilogue.jpg) |

远征走独立场景，进入时暂停农场时间，皮卡有其他送货任务时会等它返程。可以备一份南瓜浓汤抵挡受击，或带香煎溪鱼缩短闪避冷却。关卡胜利结算时扣除所选补给，失败可从入口重试。主线在章节节点保存，第一章已完成的旧档可直接去旧桥。

![旧桥地面标出了守卫即将冲撞的方向](docs/screenshots/04_old_bridge.jpg)

## 农场里能做什么

| 系统 | 玩法 | 实机 |
| --- | --- | --- |
| 种植与图鉴 | 点击或走近田块按 E 收获成熟作物，空地选择种子。水分逐步消耗，可浇水、除草、捉虫。育种模式、照料和星级影响收成，还能收集巨果、异色作物以及月牙南瓜、奶茶树等奇异植物。 | [成熟巨型南瓜](docs/screenshots/giant_crop.jpg) |
| 扩田与升级 | 从底栏「播种」或田边告示牌打开田区管理。扩建田、育种试验田、露水田和向阳田各增加 6 畦，最终可开垦 36 畦。田区可建蓄水设施、选择精品或育种专精，再建设沃土与元素晶埂。 | |
| 元素种植与远征 | 开垦扩建田后可种炽焰椒、露滴薄荷与风铃花，也可在小商店领养产山羊奶的牧场山羊。田区管理或月亮信箱可准备一种远征元素，在旧桥、护送和月心战斗中按 Q 使用。 | |
| 外围牧场 | 从「经营手账 → 牧场开发」查看仓后牧场、南原牧场和东坡牧场，也可步行到告示牌按 E。整备后可以从主牧场迁入对应的山羊、奶牛或绵羊，每座可住两只，使用共用补给。 | |
| 建筑搬迁 | 从「经营手账 → 移动建筑」或按 **F9** 进入。蓝色蓝图可放置，红色表示冲突。搬迁会保存建筑与其中的作物、动物、设施和已摆放的装饰。原菜园南北区共用围栏，整体搬迁。 | |
| 牧场与养蜂 | 给动物添粮加水、摸摸增进亲密、从蛋窝和动物处收取产品。可以开关围栏门、骑乘部分动物、照料幼崽并收集异色。仓库前两座蜂箱成熟后可分别采蜜。 | [异色动物](docs/screenshots/rare_coat.jpg) · [蜂箱](docs/screenshots/apiary.jpg) |
| 家常料理与探索 | 33 道菜谱。直接点选台面上的七件三维厨具，自定食材比例、入锅顺序和调味时机。煎、蒸或炸同一份溪鱼，可以发现三道不同的菜。食材星级与操作成绩共同影响成品品质。 | [选厨具](docs/screenshots/kitchen_tools.jpg) · [拖动下料](docs/screenshots/kitchen_drag.jpg) · [装盘](docs/screenshots/service_pan.jpg) |
| 钓鱼、划船与收集 | 溪流、池塘和湖泊共 8 种鱼。可以从码头划船到湖心，挑战只在湖里出现的银瀑鳟和夜潮鲤。以左键控张力，用反方向键化解冲刺，择机抬竿或放线。钓鱼经验、鱼竿和饵料会影响手感与鱼获。 | [收线搏鱼](docs/screenshots/fishing.jpg) · [湖泊图鉴](docs/screenshots/fish_book.jpg) |
| 铸剑工坊 | 在全景点击铜锤工坊，或走到铁砧前按 E。落锤会迸出火星与金属回响。风箱和翻面控制火候，三档淬火可以侧重韧性、卸力或锋利。巨型作物可以锻成锤、枪和匕首，强化后会演变出双锋、环刃和双锤头。 | [工坊入口](docs/screenshots/forge_exterior.jpg) · [落锤](docs/screenshots/forge_sparks.jpg) · [水槽淬火](docs/screenshots/forge_quench_profiles.jpg) |
| 实验台 | 从仓库实验台进入。教学引导把样品移到设备槽、托盘和检测槽，读出成分与体积，再按要求操作研磨、萃取、加热、过滤、蒸发等装置。成品可用于钓鱼、种植和繁育，主线另外有一份守护者样本。 | [常规实验台](docs/screenshots/lab.jpg) · [主线分流](docs/screenshots/06_moon_sample.jpg) |
| 行情与报纸 | 分类查看商品买卖报价和 7、21、60 天走势。每日有小幅波动，报纸事件会进一步影响对应品类。结合仓库决定买入、存货、装车出售，价格随订单锁定并在送达后结算。 | [分类行情](docs/screenshots/market.jpg) · [每日晨报](docs/screenshots/newspaper.jpg) |
| 邻里订单与料理委托 | 牧场小日记提供普通、精品和收藏订单。信箱另有带需求和时效的料理委托，接单时可核对奖励，装车后等送达。 | [料理委托](docs/screenshots/commission.jpg) |
| 溪谷复兴与丰收祭 | 用作物、料理、蜂蜜完成三步复兴，解锁更长的浇水湿润时间、风车缩短烹饪时间和丰收祭。每日可按偏好与料理品质争取名次。照料与交单累积牧场经验，解锁庭院装饰。 | [溪谷复兴](docs/screenshots/valley.jpg) |
| 林间探索与桌面模式 | 从农场走过果园、林道、小溪和码头。日夜与天气改变光线、水面和雨景，观景模式可以移动镜头；切换桌面模式可以把牧场放在桌面一角。 | [开场菜单](docs/screenshots/prologue.jpg) · [码头](docs/screenshots/harbor.jpg) |

![溪流甩竿后，观察右侧张力和收线进度](docs/screenshots/fishing.jpg)

## 手作厨房

在「自由下锅」直接点一排模型中的厨具，悬停可查看操作方法。选择食材和份量后进入三维操作台，逐件把食材从砧板拖到锅内，也可以点「全部下料」。预热、下料、开盖、翻面和调味的时机由你控制。熟度超过约三分之一后再补食材，出品会计入后下食材的熟度损失。

揭盖或打开炉门后才能继续投料，炸篮需要先提起。点调料瓶撒料，拖动炉火调整温度。烤盘跟着开门滑出，炸篮和食材一起升降。台面交互借鉴了公开资料中《Cooking Simulator》的自由取用工具，以及《Chef Life》的专用工位。 [Cooking Simulator](https://store.steampowered.com/app/641320/Cooking_Simulator/) · [Chef Life](https://www.nacongaming.com/en-US/chef-life)

| 做法 | 厨具和餐具 | 操作 | 实机 |
| --- | --- | --- | --- |
| 蒸 | 竹蒸笼 → 竹蒸屉 | 补水上屉、盖上蒸熟、揭盖出锅 | [蒸笼](docs/screenshots/kitchen_steam.jpg) · [竹屉](docs/screenshots/service_steam.jpg) |
| 煎 | 铸铁平底锅 → 椭圆煎盘 | 热锅下料，分别照看两面的熟度和煎痕 | [平底锅](docs/screenshots/kitchen_pan.jpg) · [煎盘](docs/screenshots/service_pan.jpg) |
| 烤 | 砖炉烤箱 → 方形烤盘 | 合门预热、入炉复关、看上色出炉 | [烤箱](docs/screenshots/kitchen_oven.jpg) · [烤盘](docs/screenshots/service_oven.jpg) |
| 煮 | 双耳汤锅 → 深口汤碗 | 保持轻沸，间歇搅动并补汤 | [汤锅](docs/screenshots/kitchen_pot.jpg) · [汤碗](docs/screenshots/service_pot.jpg) |
| 炸 | 提篮炸锅 → 衬纸炸篮 | 热油下篮，金黄后提篮并等沥油 | [提篮](docs/screenshots/kitchen_fry_drain.jpg) · [炸篮](docs/screenshots/service_fry.jpg) |
| 炒 | 圆底炒锅 → 浅口炒菜盘 | 热锅下料，沿锅面划动或点锅铲翻炒 | [炒锅](docs/screenshots/kitchen_wok.jpg) · [菜盘](docs/screenshots/service_wok.jpg) |
| 拌 | 搅拌碗 → 手作餐碗 | 放入配菜或奶昔食材，沿碗边划动让食材拌匀 | [搅拌碗](docs/screenshots/kitchen_mix.jpg) · [餐碗](docs/screenshots/service_mix.jpg) |

切配、火候、熟度、手法、调味、摆盘分别给分，权重依次为 12%、18%、24%、16%、20%、10%。系统按实际参与的工序折算总分。盐、黑胡椒、蒜末、生抽、米醋等按份加入，过量会扣分，油和葱花还看下料时机。成品星级综合原料与操作。自由试做配法不对，或熟度和成绩未达标时，会得到像素大杂烩。 [评分明细](docs/screenshots/kitchen_grade.jpg)

把菜拖进对应器皿，可用滚轮旋转，按回车确认摆盘。确认出品后短暂收尾，首次完成时弹出菜品图和星级。已收录的菜谱达到熟练度 100 后可自动烹饪。 [黑椒煎牛排](docs/screenshots/kitchen_steak_discovery.jpg) · [月牙蜜派](docs/screenshots/07_moon_pie_plate.jpg)

## 工坊锻造

从「经营手账」选「铸剑工坊」定位。全景点击带铜锤标志的建筑即可进入，实地模式走到铁砧前按 **E**。帧率上限在农场「设置 → 画面与声音」统一选择，30、60、120 FPS 档在工坊同样生效。

点按铁砧落锤，长按连续锤击。稳铸蓄力 1 点，暴击蓄力 2 点，积满 12 点后的下一锤开启 2.9 秒的「虹纹狂热」。平常每锤间隔至少 0.4 秒，狂热期间至少 0.25 秒，碎裂概率为零。虹纹会流过刃、锤头和柄，狂热结束后重新按下可继续。 [虹纹狂热实机](docs/screenshots/forge_frenzy.jpg)

拖坯料进 **火炉** 后，按住 **空格** 或「风箱」升温。按 **Q** 会把坯料带出炉口翻面，再送回炉内。让两根指针同时稳定在绿色温度带 60–78，均热达到 100% 后按 **E** 取回。坯料会随升温发红和发亮，过热或温差过大都会增加脆化。 [火炉翻面](docs/screenshots/forge_solid_reverse.jpg)

坯料入水后开始计时，按 **空格** 取回。三种效果持续接下来两锤，反复淬同一锤之前的坯料会减少卸力效果。左侧概率板会按当前火候、应力和淬火效果预报下一锤。 [水槽淬火](docs/screenshots/forge_quench_profiles.jpg)

| 淬火 | 浸泡时间 | 效果 |
| --- | --- | --- |
| 柔韧 | 0.42–0.69 秒 | 降低碎裂率和应力增长，幸存时韧性额外 +3 |
| 均衡 | 0.69–1.02 秒 | 本次最大卸力，幸存时锋利、韧性、元素共鸣各额外 +1 |
| 硬锋 | 1.02–1.29 秒 | 锋利额外 +4，暴击概率提高 4 个百分点，坯料更脆 |

每次锻打幸存强化 +1，等级可以继续增长。+3、+7、+10 后每升 5 级仍有异变，在 +20、+25、+35、+50 会额外改变轮廓。高强化和异变会共同放大估价。普通成品强化到 +3 就可按当时估价出售。

按当前强化等级计算基础碎裂率。+0 到 +3 的基础碎裂率为 0%，+12 为 5%，+25 为 16%，+50 为 32%。火候、应力、脆化、料理和淬火会影响现场显示的概率。铁锤根据坯料实际表面落点，火花从接触处迸出。 [落锤实机](docs/screenshots/forge_sparks.jpg)

仓库里的巨型南瓜、番茄、玉米、草莓或月牙南瓜，可分别锻成瓜棱大锤、花萼弯刀、穗粒长枪、莓心匕首与月瓜弯镰。材料会改变武器模型、护手和柄缠。每件装备还可用一份仓库料理强化短期表现。 [+35 双瓜重锤实机](docs/screenshots/forge_giant.jpg)

| 料理 | 接下来三锤的效果 |
| --- | --- |
| 南瓜浓汤 | 每锤应力少增 4，基础碎裂率最多降低 6 个百分点 |
| 香煎溪鱼 | 基础暴击率提高 12 个百分点 |
| 番茄炒蛋 | 每锤幸存时韧性额外 +4 |
| 蜂蜜牛奶 | 每锤幸存时元素共鸣额外 +5 |

## 常用操作

| 场景 | 操作 |
| --- | --- |
| 牧场 | **WASD** 移动，镜头平滑跟随位置并保持当前朝向。**Shift** 奔跑，**空格** 跳跃，**E** 就近交互。**P** 暂停或继续。观景时也可用 **空格** 暂停或继续。 |
| 镜头 | 滚轮缩放，右键拖拽转向，观景时中键拖拽平移。**F7** 切换实地与观景，**F8** 切换桌面模式，**F11** 切换全屏，**Tab** 切换 HUD。 |
| 建筑搬迁 | **长按左键**拖到目标处，松手放置。也可点选建筑，用 **WASD** 每次移动半米，按 **Enter** 放置。**Esc** 取消预览或退出。在红色位置放置会回到原位。 |
| 远征 | **WASD** 移动，**WASD + Shift** 闪避，**左键 / 空格** 攻击，**E** 收印、读碑或稳定供餐回路。**Esc** 离开。 |
| 铸剑 | 全景点铜锤工坊，实地到铁砧前按 **E**。**左键** 点按或长按锤击，拖坯料回炉或淬火。回炉时按住 **空格** 鼓风，**Q** 翻面，**E** 取回。淬火时按 **空格** 取回，**Esc** 返回农场。 |
| 手作料理 | 鼠标点厨具模型，拖食材入锅、点调料瓶撒料、拖炉火控温。按厨具提示操作，拖动食材装盘，滚轮旋转，**回车** 确认摆盘。 |
| 钓鱼 | 到钓点按 **E**，咬钩时按左键；收线时按住或松开左键维持张力。**Q** 逗饵，**空格** 抬竿，**R** 放线，鱼跑线时用反方向扳回。 |
| 划船 | 码头旁按 **E** 上船，**WASD** 划船，湖中按 **E** 抛竿，**F** 回港。 |

## 本地动物素材

牧场动物使用了 SURIYUN 的 Cute Pet 模型和纹理。公开工程保留导入配置和游戏数据。运行前需要准备项目已转换好的 GLB、配套 PNG 和 coats 子目录的贴图，保持原文件名。所需 GLB 如下。

- alpaca.glb、cat.glb、chick.glb、chicken.glb、cow.glb、dog.glb
- duck.glb、goata.glb、horse.glb、pig.glb、rabbit.glb、sheep.glb

已有完整工程的团队成员可以从原工程复制 assets/animals 中缺少的文件。Unity 素材包中的 FBX 需先转换并保留工程所用的动画名，单独下载素材包后应先完成此步骤。 [素材来源](https://assetstore.unity.com/packages/3d/characters/animals/mammals/cute-pet-96976)

如果启动时弹出缺失模型清单，核对相应的 GLB 文件，然后用 Godot 打开 project.godot，等待导入结束后再试。

## 工程入口

- scenes/main.tscn 和 scripts/main.gd 负责启动以及农场、远征和界面之间的切换。
- scripts/farm_state.gd 管理存档、种植、养殖和经营状态。scripts/moon_story.gd 管理章节条件及结算，scripts/moon_expedition.gd 与 scripts/moon_route_site.gd 负责远征战斗和场景。
- assets 与 shaders 存放美术、音频和着色器。字体许可在 assets/ui/fonts。截图采自独立验收存档，位于 docs/screenshots。

## 创建者模式

创建者模式仅在 Godot 编辑器版带 `--creator` 参数启动时启用。在 Windows 开发工程里双击「启动创建者模式.cmd」，进入牧场后按 **F10**，或从设置打开「创建者模式」。从命令行启动时，在引擎参数后加 `-- --creator`。

常用数据和任务页适合快速准备测试场景，完整存档页可分区搜索并编辑 JSON。点击「应用并保存」会先写入 `farm.creator.backup.json`，再保存并重载牧场。「读取上次备份」会将备份载入草稿，可检查后再应用。需要独立测试存档时，可以同时传入 `--save-dir=绝对路径`。

## 厨具和锻造音效素材

- 厨房的平底锅、汤锅、搅拌碗、刀和餐盘来自 Kay Lousberg 的 KayKit Restaurant Bits 1.0，采用 CC0。项目把模型转为 GLB，并让厨具共用一张原贴图。 [源文件](https://github.com/KayKit-Game-Assets/KayKit-Restaurant-Bits-1.0/tree/153c8a7535b48237854cb54ff6890679f8c574d1/addons/kaykit_restaurant_bits/Assets/gltf) · [许可](https://github.com/KayKit-Game-Assets/KayKit-Restaurant-Bits-1.0/blob/153c8a7535b48237854cb54ff6890679f8c574d1/LICENSE.txt)
- 两条金属回响混入了 rubberduck 发布的 `hammer_02`、`hammer_03`、`metal_hit_02` 和 `metal_hit_05` 样本。源样本采用 CC0。 [OpenGameArt 音效包](https://opengameart.org/content/100-cc0-metal-and-wood-sfx)
