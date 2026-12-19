# 自动照料 · 按田区配置与工单预览

从 **播种 → 田区管理 → 自动照料** 进入。先选田区，再决定把浇水、收获、补种、巡护中的哪些工作交给设备。每块田区单独设置；手动接手只暂停本区，不抹掉配置，也不会补跑接手期间错过的工作。

## 读懂设置、预览和回执

- **开关**是长期设置，只表示这一项可以交给设备，不表示已经开工。
- **工单预览**回答“如果现在轮到本区的这一项，会处理哪几畦、需要几颗种子”。预览与调度使用同一套选择规则，不会提前扣种或锁田，也不承诺这项一定比别区的作业先做。畦号与田区卡片采用同一套全场编号。邻近田畦可以一部分可派工、一部分仍缺种或未接管，这两件事会分别显示。
- **完成记录**只收成功写入的事实。正在手动收割的田畦会让行，不再被自动工单抢占并误报为写入失败。暂停、手动接手、存档故障等区别展示，失败不会显示已完成。

## 决定先铺管，还是先升工位

当前喷灌仍须接通水源并开阀。未开始自行铺管时保留现有浇水设备，不会因为点了开关就凭空出现管线。点 **管网与阀门** 查看实际连通和阀门，点 **工位升级** 看当前和下一档能力。按钮只定位，不会买设备、开阀或更改设置。II 级仍为每块田区 120 金币，不改变全农场 8 秒派工间隔。

- **浇水**：原喷灌车仍一次只浇同一排；安装管网的 II 级工位才有跨两排能力。
- **收获**：II 级最多同排两畦同种成熟作物，只入库存。
- **补种**：II 级最多同排两畦同种、同种植档；余量只够一畦时预览和执行都只选一畦。
- **巡护**：II 级可选启用，每单处理一畦生长中作物的杂草和虫害，不施肥。启用后，田边会出现窄工具架；接手时工具闩横上，成功除草、除虫时会分别翻起叶片或甲虫标记。模型不增加碰撞或效率。

## 参考怎么转成实际设计

- [Rusty's Retirement · Steam](https://store.steampowered.com/app/2666510/Rustys_Retirement/) 的可升级助手分别承担种、浇、收。这里让四种工作在同一清单独立控制，不把各种状态塞进一个总开关。
- [Autonauts · Steam](https://store.steampowered.com/app/979120/Autonauts) 让玩家知道机器人在重复什么动作。这里用候选田畦、本单种子预算和持久化回执解释自动化，不引入编程界面。
- [Farm Together 2 · Milkstone 更新 #37](https://www.milkstonestudios.com/2024/08/farm-together-2-early-access-update-37/) 让施工设备与材料条件就地反馈。这里把管网与开阀入口放在设置附近，不照搬它的铺设距离或美术资产。

巡护工具架保留 CreativeTrio 的 [CC0 手耙](https://poly.pizza/m/svzOLCZ74s)，其他木架、网袋和机械翻片按农场的泊位另做。扫网参照[密西西比昆虫博物馆的实物说明](https://mem.org.msstate.edu/collecting.preparation.methods/Insect.nets.htm)，没有使用其中的图片或模型。[模型来源及校验](../assets/farm_automation/CREDITS.md)

## 实机图

截图来自 Windows 上运行的游戏，用独立测试存档。设置面板通过游戏入口进入；工位图使用同场景、同机位、同光照对照。检查翻片和工具在真实地形中是否遮挡，不把仅在场景树里出现的模型算作验收。

![自动照料的入口与四项设置](screenshots/farm-auto-settings-01-settings.jpg)

![巡护工位同机位实拍对比](screenshots/farm-auto-settings-15-rack-comparison.jpg)

| 验收画面 | 内容 |
| --- | --- |
| [01](screenshots/farm-auto-settings-01-settings.jpg) | 四个作业开关与三个设置入口 |
| [02](screenshots/farm-auto-settings-02-batches.jpg) | 真实批次：浇水、收获、补种及巡护 |
| [03](screenshots/farm-auto-settings-03-pipeline.jpg) | 跳转到管网，不会触发铺管或开阀 |
| [04](screenshots/farm-auto-settings-04-upgrade-I.jpg) | I 级工位：价格、当前能力和升级效果 |
| [05](screenshots/farm-auto-settings-05-upgrade-II.jpg) | 实际升级后的喷灌容量与巡护选项 |
| [06](screenshots/farm-auto-settings-06-station-I.jpg) | 同机位，I 级田埂没有巡护架 |
| [07](screenshots/farm-auto-settings-07-station-II-off.jpg) | 同机位，II 级未启用巡护时仍无工具架 |
| [08](screenshots/farm-auto-settings-08-station-II-ready.jpg) | 同机位，启用巡护后出现实体工具架 |
| [09](screenshots/farm-auto-settings-09-manual.jpg) | 手动接手：保留设置、不派工 |
| [10](screenshots/farm-auto-settings-10-station-working.jpg) | 实做巡护后，叶片和甲虫翻牌 |
| [11](screenshots/farm-auto-settings-11-receipt.jpg) | 真实完成回执 |
| [12](screenshots/farm-auto-settings-12-station-manual.jpg) | 手动接手：实体横闩表明待命 |
| [13](screenshots/farm-auto-settings-13-mixed.jpg) | 部分可安排、部分缺种的真实提示 |
| [14](screenshots/farm-auto-settings-14-compact.jpg) | 900 × 600 窄窗，四项开关同屏 |
| [15](screenshots/farm-auto-settings-15-rack-comparison.jpg) | 同机位对比：未启用、待命与实际完成 |

## 回归范围

- 900 × 600 真实入口：四项开关同屏，三个快捷入口可用键盘操作，无误购买、无误开阀；南区预览、田畦和真实回执使用同一编号。
- 真实作业与存档：缺种预算、混合阻塞、断管、手动接手、暂停、在途手收、读旧档、未来版本存档保护和写入失败后恢复。
- 实体工位：六区空间与旧水槽核验，四档表现对照（不架设、待命、接手、完成），只重放真实结束的工作，不新增碰撞或任务。原灌溉、收割机和工蜂仍用既有流程。

最终实机：1360 × 900 为 **56/56**，900 × 600 为 **57/57**；独立派工与正式入口 **57/57**，部分受阻 **14/14**，巡护模型与六区净空 **77/77**，原有工位升级 **111/111**。各组有交叉覆盖。所有验收只用临时存档，没有在用户桌面切换游戏窗口。
