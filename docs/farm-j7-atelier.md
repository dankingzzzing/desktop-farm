# J7 · 珠宝工坊五级美术与第一人称动线

[返回工坊原有五级工程说明](farm-j5-workshop.md) · [全部同机位实机对照](screenshots/j7-atelier/compare.webp)

## 这一轮到底改了什么

同一张约 4 米宽的工作台，不再用五块字牌假装成五间房。观察、实体锯、磨抛、鉴定与档案柜沿用原来的真实操作入口，前方通道和原石仍是视觉中心。温暖的台灯、挂在磨工位置的包边磨布、右侧的小票格和低托盘把工作性质变成看得见的东西。金属使用克制的粗糙度，不给玉石加光圈。

- **I · 木棚**：简易单节台灯、单幅挂布、低矮垫盘。灯座真实落在背面的原木桌上；旧静态料样不再悬在台面上方。
- **II · 山墙工作间**：保留原卡尺架，增加收纳纸封的实物票格以及小幅擦拭布。
- **III · 采光工坊**：保留原采光屋顶与真实柜台，短臂灯升级为双连杆、黄铜轴销及宽口灯罩。高级器具不是给低级灯换颜色。
- **IV · 高窗工坊**：沿用真实抬高的划线台、洗具和前廊；右窗搁架放置一盆有独立叶片、没有面片贴图的扦插苗。三格档案与两块布体现日常使用。
- **V · 珠宝艺廊**：沿用拱形屋顶、前庭、收纳陈列的真实层板；两块原始实木侧墙改为前后木梃、横档与透明侧玻璃。从侧面可以看到柜内；正面没有玻璃挡住操作。盆栽增加垂枝，不在空柜里伪造玩家藏品。

真实房型、体量及行走升级由 J5 提供；J7 没有把外廊扩成另一个房间，也没有改变旧存档建筑的预留面积。观察/切割/打磨等仍按对应真实工位进入，不是五个新碰撞区。

## 美术选择与来源

[《Gemporium》开发者的 Steam 页面](https://store.steampowered.com/app/2836100/) 将采掘、工作台加工、经营出售分开。这里借鉴“每个工作环节在空间里有自己的物件”，不是复刻其美术、债务或计时玩法。[Quaternius Medieval Village MegaKit 官方模型库](https://quaternius.com/packs/medievalvillagemegakit.html) 提供 CC0 的模块化墙、门窗和屋顶，只有部分包免费。本工程已有贴合权威碰撞和光学工位的屋顶，替换整间建筑反而会破坏原本的存档布局；附件按现有比例原创，没有提取 Steam 文件或导入第三方模型。

## 实机证据与测试口径

[同机位比较图](screenshots/j7-atelier/compare.webp) 的左右来自独立 Godot 运行；底图是原生游戏帧，标题/缩放仅用于报告。保留未经拼接的 [I 玩家·前](screenshots/j7-atelier/before-01-player.webp) / [后](screenshots/j7-atelier/after-01-player.webp)、[I 工作台·前](screenshots/j7-atelier/before-01-interior.webp) / [后](screenshots/j7-atelier/after-01-interior.webp)、[V 玩家·前](screenshots/j7-atelier/before-05-player.webp) / [后](screenshots/j7-atelier/after-05-player.webp)、[V 工坊·前](screenshots/j7-atelier/before-05-interior.webp) / [后](screenshots/j7-atelier/after-05-interior.webp)、[V 柜侧近景·前](screenshots/j7-atelier/before-05-case.webp) / [后](screenshots/j7-atelier/after-05-case.webp)。实际玩家图系 F7 进场、C 切第一人称、沿可走路线步行到柜前后取得；模型近照使用独立观察镜头，不将其冒称为玩家眼睛。

- 截图在 Godot 4.7.2 / Vulkan Forward+、RTX 4060 Laptop、1280×800、晴天、游戏时间 11:10 下产生；原版和新版的持久档相互隔离。真实支付 45/90/180/300 农币，测试钱包 1000→385，重读保存、重新加载主场景后仍然是 V 级。
- 几何/动线脚本 `tests/lapidary_j7_atelier.gd -- --test --integrated`：141/141；五级合计 75 条判定线，逐三角检查新增几何没有遮挡进货、锯切、磨抛、结算和典藏位置；没有新碰撞。从未对着空气的假按钮计数。
- `tests/lapidary_j5_fitout.gd`：43/43（包括两个原档展示点确实落在毡面，正面取物无挡）；`tests/j5_workshop_tier_shell.gd`：237/237（屋顶形状、支柱、旧预留尺寸与碰撞保持有效）。
- `tests/lapidary_j7_atelier_native.gd`：原版和最终新版各 36/36。结构重新生成后仍保持钱包、工作台账、所在位置与正常第一人称。
- 新工位静态装饰各档三角数 **696 / 956 / 1076 / 1484 / 1652**（不含复用的原建筑和柜体）；7 / 7 / 7 / 8 / 8 个静态合批 Mesh；每座一盏短半径无阴影工作灯，建筑沙盘不实例化灯。玻璃、布料不用程序每帧重建。台灯只照明白名单家具，不向原石和矿物物理灯层叠加暖色。旧版 J5 的“灯光为零”仍成立于原来的 fitout 分支。
- 本机 60 帧上限、同一真实玩家视野内采 46 个相邻帧；前：中位 16.666 ms，P95 16.688 ms；最终版：中位 16.665 ms，P95 16.702 ms。它不是无上限 FPS、低配 GPU 或整座农场的性能保证。
- 未重写旧槽位和售卖经济；未实测超宽屏或集显。窗和台灯改善的是工作环境，不冒称增加矿石光学效果。

## 复核入口

`scripts/lapidary_atelier_j7.gd`：原创道具、柜侧玻璃、受光白名单；`scripts/lapidary_workshop_fitout.gd`：保留五级柜位并接上透明侧窗；`scripts/lapidary_workshop.gd`：真实工坊随等级构建、沙盘不带灯。运行上面测试时请使用独立测试存档；实机对照需要可绘制的 Godot 桌面，不应使用无图形后端的空帧。
