# K26 · 金穗会馆空间重整

以本地离线单人模式为准。本轮解决「站在第一人称入口，看见空地多、能分辨用途的空间少」，不加游戏桌、悬浮标牌、会员规则或任何新的下注机制。中轴和横向分流留空，不把卫生间、仓库或不可玩的假游戏机塞进路线。

## 对照与取舍

- [Gamble With Your Friends · Steam 官方页](https://store.steampowered.com/app/3892270/Gamble_With_Your_Friends/) 的四个主题层给了一个设计依据：换楼层要换空间气质，不只是材质。我们的三个楼层、单人节奏和布局与其独立；不提取或重用该作内容。
- [Prominence Poker · 首席设计师说明](https://blog.playstation.com/archive/2016/08/18/free-to-play-multiplayer-gambling-rpg-prominence-poker-hits-ps4-next-week/)：从不同场所的建筑与陈设建立辨识度。我们借鉴的是先看出功能，再看细节；不借用任何模型。
- 初筛 [Quaternius CC0 木箱](https://poly.pizza/m/3OEFd1AWfa)、[Kenney CC0 衣架](https://poly.pizza/m/8jXUm32dKW)、[CreativeTrio CC0 望远镜](https://poly.pizza/m/RjyTCQvA8b)。原有工棚维护、座椅、星仪资产已覆盖这些物件的用途，真正缺的是与场地尺度匹配的柜架、座架和墙体轮廓，故采用原创建模，不导入候选；既有模型[许可与署名](../assets/casino_open/CREDITS.md)不变。

## 分轮安排

| 次序 | 观察到的结构缺口 | 施工与验收 |
| --- | --- | --- |
| 1F · 工棚候客区 | 东侧旧长凳太低，客人附近没有成组的空间形状 | 给旧凳加开放木架、包裹位与局部百叶，功能像候客区；保护入口到桌与电梯的路径。 |
| 2F · 绯绒厅 | 西侧有靠垫却无承托，东侧茶席已完整；两侧不宜做成镜像 | 补西侧看向钢琴的听琴厢座；看得到承坐、护屏与上檐关系，座席不能横断中轴。 |
| 3F · 观星厅 | 后部已有星仪、唱片和夜景；由电梯看向前半场缺过渡 | 用前西侧低至中高的展陈与休息空间引向主厅；保留窗景以及现有可玩桌的视觉主位。 |
| 公区 · 电梯 | 从侧面看只见平墙，但它是返回和换层的地标 | 东侧电梯旁以工棚百叶、会客扇窗、观星拱饰区分三层；不改按钮、守卫与门的行为。 |
| 复核 | 结构可能影响碰撞、可见性与性能 | 使用同玩家眼高的新旧对照；验门、桌和电梯入口，走实际胶囊路线；公布模型批次与旧测试限制。 |


## 已有模型预算的对照

旧静态检查 `tests/casino_salons.gd` 在未改的基线 **83/86**，本轮同为 **83/86**。三项旧失败均为「可渲染材质面 + 实例组 ≤180」；这三层旧版已经为 **309、293、295**，新版为 **312、293、304**，没有放宽测试。分开计数，新版三层实例组 **84、56、71**，都低于原有的 115 实例组上限。组数不是帧率；这些数不能证明任何机器上的 FPS。

原有功能保护：会员/前台/门卫与上下楼回归 **41/41**（175.1 米）；实际六张 3D 游戏桌回归 **116/116**（136.2 米）。这两组使用自己的合成测试档，没有改任何正式存档。新空间走访夹具不下注，使用游戏实景的第一人称相机。

## 自己走一遍

在游戏里从「经营手账 → 运货车库 → 开车去会馆」进入。进门看右侧一楼旧长凳的位置；上二楼后往钢琴方向看西边的厢座；三楼出电梯看向前厅西侧，不必走到星窗才看到新的展柜。各层都可以转身看原电梯门卫身后的墙面。老会员卡、楼层出入条件、六桌操作照旧。

## 同机位验收图

每一层用真玩家眼高、相同焦距，对照入口、具体装修和电梯侧面。保留原图像素；NPC 停在原来的区域，不靠动角色来填空。对比图将同一机位的旧版放左侧、新版放右侧。

| 楼层 | 主要装修 | 电梯侧墙 | 走进大厅 |
| --- | --- | --- | --- |
| 一楼 | [旧长凳](screenshots/k26-casino-layout/before-f1-venue.webp) → [木作候客架](screenshots/k26-casino-layout/after-f1-venue.webp) | [旧](screenshots/k26-casino-layout/before-f1-lift.webp) → [百叶](screenshots/k26-casino-layout/after-f1-lift.webp) | [旧](screenshots/k26-casino-layout/before-f1-entry.webp) → [新](screenshots/k26-casino-layout/after-f1-entry.webp) |
| 二楼 | [旧软垫](screenshots/k26-casino-layout/before-f2-venue.webp) → [西侧听琴席](screenshots/k26-casino-layout/after-f2-venue.webp) | [旧](screenshots/k26-casino-layout/before-f2-lift.webp) → [扇形拱窗](screenshots/k26-casino-layout/after-f2-lift.webp) | [旧](screenshots/k26-casino-layout/before-f2-entry.webp) → [新](screenshots/k26-casino-layout/after-f2-entry.webp) |
| 三楼 | [旧前厅](screenshots/k26-casino-layout/before-f3-venue.webp) → [银月展柜](screenshots/k26-casino-layout/after-f3-venue.webp) | [旧](screenshots/k26-casino-layout/before-f3-lift.webp) → [蓝釉星盘](screenshots/k26-casino-layout/after-f3-lift.webp) | [旧](screenshots/k26-casino-layout/before-f3-entry.webp) → [新](screenshots/k26-casino-layout/after-f3-entry.webp) |

![三层装修同机位合辑](screenshots/k26-casino-layout/compare-venue.webp)

[三个入口的合辑](screenshots/k26-casino-layout/compare-entry.webp) · [三层电梯的合辑](screenshots/k26-casino-layout/compare-lift.webp)

### 实机结论

- Windows / RTX 4060 / Vulkan，游戏画面 **1920×1200**。基线同路线 **144/144**，新版 **150/150**；新版走了 **227.5 米**，打开并关掉六张实际 3D 游戏桌，电梯上到三楼又回一楼。此组纯走访，余额未变。
- 新版所有楼层各有一盏投影灯，实际房间实例组增量为 **+2 / 0 / +8**。三个装修近景的可见绘制调用对照为 **227→232、26→29、82→86**。这些是固定机位的实测样本，不等于全程 FPS 或所有场景性能。
- 走访脚本：[casino_k26_space_review.gd](../tests/casino_k26_space_review.gd)。只对空的临时测试档运行，不修改正式存档。

进程清理：本轮 12 次 Godot 测试相关启动均自行退出，9 次退出码 0。另 3 次为两版共通的旧静态预算断言，以及第一次夹具遇到原有门柱；改走合法路线后重测。未强制结束、未保留窗口、无本轮残留进程，测试未切换用户的前台桌面。
