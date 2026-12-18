# 金穗会馆装修 · 演示验收

本轮仅改装修、配饰和陈设。原来的六种桌面玩法、楼层门槛、筹码、存档规则不变。

## 三层应该凭什么区分

| 楼层 | 入场时先看到 | 走近能看清 |
| --- | --- | --- |
| 1F 旧工棚街机 | 裸露木桁架、平直水泥地、实际售票格栅与装卸百叶 | 木作长方桌、维修台、手推车和弹珠机 |
| 2F 绯绒读书会 | 压低两侧的木饰面、绒布入口、偏轴壁炉与书柜 | 扶手椅围坐、茶几和三折屏，能透过格栅看见另一区域 |
| 3F 星穹观测厅 | 石柱连拱和八角肋拱穹顶下的天文仪 | 轮盘围合的罗盘镶地、星图台和仪器区 |

![原版、改版、统一材质白模（同入口机位）](screenshots/casino_fitout_compare.jpg)

原版与改版均使用无标记的同一个入口视角。白模关闭表面配色和发光标识，对照厅的轮廓和空间结构，不靠名字、地毯颜色或道具贴图辨认。

![用真实玩家相机沿路线走访各层](screenshots/casino_fitout_walk.jpg)

## 怎么复验

- 实机入口：经营手账 → 运货车库 → 开车去会馆。进场后先检查天花、门洞和家具布局，再操作主桌、副桌、电梯和返家。
- 自动验收脚本：`tests/casino_salons.gd` 核对模型、碰撞、路线、拍摄和渲染批预算；`tests/casino_fitout_walk.gd` 用真实玩家胶囊、交互键、两次换楼实走，不下注。分别指定空的临时目录，不能指向正式存档。
- 截图：为任一脚本加 `--shots`，需使用正常图形窗口（不能同时传 `--headless`）。以下命令可在仓库根目录的 PowerShell 运行；第二个脚本要重新建一个空目录。

```powershell
$check = New-Item -ItemType Directory (Join-Path $env:TEMP ("farm-fitout-" + [guid]::NewGuid()))
.\启动桌面农场.cmd --script res://tests/casino_fitout_walk.gd --log-file "$($check.FullName).log" -- --test "--save-dir=$($check.FullName)" --shots
```

## Windows 实机记录

- Windows · RTX 4060 · Godot 4.7.2 Vulkan：场景和截图 103/103，实际第一人称游览 41/41，共 145.8 米。
- 无窗口回归：经济规则 46/46，小游戏 13/13，到访 62/62。上述均使用隔离测试存档。

## 参考与使用边界

- [Arcade Paradise（Steam）](https://store.steampowered.com/app/1388870/Arcade_Paradise/)：借鉴工作空间留下日常痕迹的思路，不使用其资产。
- [The Sexy Brutale（开发商）](https://www.cavaliergamestudios.co.uk/index.html) 和 [The Met 的哥特复兴书房](https://www.metmuseum.org/about-the-met/collection-areas/the-american-wing/period-rooms/gothic-revival-library)：借鉴不同房间的尺度分区，以及书柜、护墙、壁炉和座位关系。不复制展品照片或关卡。
- [The Room Three 的官方同机位对比](https://www.fireproofgames.com/theroomthree_comparison) 和 [皇家格林威治天文台八角厅](https://prints.rmg.co.uk/collections/landscapes-and-buildings/products/octagon-room-flamsteed-house-at-royal-observatory-greenwich-d7054)：采用同机位验收的方法，并借鉴天文厅的高窗和穹顶节奏。
- 优先查找作者直发、允许再分发和改造且能在低多边形场景使用的模型。已导入模型的作者、文件和许可见 [会馆资产清单](../assets/casino_open/CREDITS.md)。不从 Steam 游戏提取模型，运行时不联网。
