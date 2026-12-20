# K29 · 让会馆员工的手和动作看得见

基线：K28（3320405）。这一轮做角色轮廓与工作氛围，不改玩法、结果、余额或会员门槛。

| 轮次 | 先核对什么 | 只改什么 | 怎么验收 |
| --- | --- | --- | --- |
| 一 · NPC 掌型 | 9 名员工原有双臂，但末端收得太细；部分闲手还低于桌沿 | 保留原生菌菇、绒荚、贝壳外形，每类重做抓握与空闲两种掌型；不替换原有鸟、兔、狐和门卫 | 正常第一人称与斜侧站位，核对掌、桌沿、道具的关系 |
| 二 · 角色动作 | 二楼发牌员原本带着一扇纸牌做通用扫动 | 抬腕翻出牌背，短停再复位，进行中的真实回放优先 | 同机位比较休息与举牌，确认不遮实体按钮、不显示牌面或结果 |
| 三 · 一楼空间 | 前台被罩棚压暗；弹珠已有 K28 近台罩灯 | 重配一盏既有灯，把光落到前台的工作面，不铺亮全厅 | 同机位比较账本、员工和边框；复查弹珠台、通道与原有操作 |

参考：[Gamble With Your Friends](https://store.steampowered.com/app/3892270/Gamble_With_Your_Friends/) 的分区主题、[The Coin Game](https://store.steampowered.com/app/598980/The_Coin_Game/) 的功能场所与角色搭配，以及 [Valve 的角色轮廓设计](https://cdn.steamstatic.com/apps/valve/2007/NPAR07_IllustrativeRenderingInTeamFortress2.pdf#page=2)。[Quaternius 的 CC0 餐厅包](https://quaternius.com/packs/sushirestaurantkit.html) 属于可用授权资源，但其角色比例和现有非人类员工不符，本轮使用原创与原有网格，不导入参考游戏资产。


## 实机结果（Windows · RTX 4060 · Vulkan）

- 三层 9 个岗位，实走 264.0 m，独立核验 158/158；18 只手均在至少一个正常可达站位有可见像素。不是说所有角度都能看到两只手：弹珠机正面会挡住机修员，走到机柜侧面才能看到；二楼茶侍有一只手也从东侧才清楚。
- 掌部与道具底面接触、腕部相接和账本不穿页的几何回归 397/397。前台实走 21.2 m，灯光专项 14/14；同镜头逐像素检查两页可写内区均无手部透出。灯数与阴影预算未增加。
- 二楼牌桌走访 33.9 m，牌背展示专项 24/24。展示的是 NPC 原有的道具牌，不是实际牌面，也不触发下注。
- 原岗位与电梯走访 190/190、弹珠实体控件到落槽 93/93。原 K28 六桌全宽含图 75/75、窄屏 66/66；43 个实体操作点可用，三层自由起跳仍正常。原三层总几何阈值仍各有一项超限；每层净增 3 个独立表面，实例批次数不变，不作帧率保证。
- 本轮 29 个 Godot 测试/资源导入进程全部自行退出（包括用来发现悬浮、遮挡的中间失败），无强停、无遗留调试窗口；未切换玩家前台，未触碰正式存档。

## 同机位截图

- 三层九岗位：[一楼](screenshots/k29-casino-cast/f1-staff-comparison.webp) · [二楼](screenshots/k29-casino-cast/f2-staff-comparison.webp) · [三楼](screenshots/k29-casino-cast/f3-staff-comparison.webp)
- 二楼发牌员：[动作三帧对比](screenshots/k29-casino-cast/card-compare.webp) · [完整主桌画面](screenshots/k29-casino-cast/card-shown.webp)
- 一楼收银台：[站定之前](screenshots/k29-casino-cast/before-cashier.webp) → [站定之后](screenshots/k29-casino-cast/after-cashier.webp)；[走近之前](screenshots/k29-casino-cast/before-cashier-approach.webp) → [走近之后](screenshots/k29-casino-cast/after-cashier-approach.webp)（后两张同站位与机位，实时动作可能不同）

这轮解决员工“像没手”与岗位不显眼。大厅中景仍有大块白墙和空地，不把局部光与角色修正当成整厅重做。
