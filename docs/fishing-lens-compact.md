# 第一人称看漂 · 900 × 600 实机对照

第一人称浮钓实际抛竿后，按 **V** 拉近同一颗浮漂，再按 **V** 还原。看漂时照常按左键提竿，不需要先退出。沉底钓看竿尖、拟饵钓看亮片，不提供浮漂观察。

| 地点 | 常规（66°） | 按 V 看漂（46°） |
| --- | --- | --- |
| 溪岸 | ![溪岸常规，能看见钓竿、浮漂和两侧水岸](screenshots/k23-fishing-lens-compact/creek_wait.png) | ![溪岸看漂，同一红白浮漂放大，钓线仍在水面上可读](screenshots/k23-fishing-lens-compact/creek_wait_look.png) |
| 北湖船上 | ![船上常规画面，同框可见双桨、船头与落点](screenshots/k23-fishing-lens-compact/lake_wait.png) | ![船上看漂，眼位仍在船内，远处地平线不倾斜，真实浮漂未被提示挡住](screenshots/k23-fishing-lens-compact/lake_wait_look.png) |

这组专门验证镜头的截图早于同轮水纹合并；最终水纹以综合验收为准。每对截图来自同一次等待、同一钓点，固定玩法状态后切换真实游戏镜头，并非裁图。V 只改变镜头视场，约 0.26 秒过渡；不追鱼、不移动玩家，不改变鱼种、鱼长、等待时间或抽取状态。咬钩时保留当前镜头，提竿进入搏鱼自动回到常规视野。切换到全景、收竿、再抛均不继承上一次放大。

**验收：** Windows RTX 4060 私有桌面，900 × 600 Vulkan 实机（岸、船两个完整路径）192/192；无窗口同一路径 174/174。测试 `tests/farm_k23_fishing_lens.gd` 使用独立空存档，检查浮漂投影放大超过 1.4 倍、无反向过冲、眼位与方向不变、鼠标不锁定、正常上鱼、放流、再抛和收竿。窄屏备竿时另检查落点不被右侧渔具面板盖住。

参照：[《Call of the Wild: The Angler》开发者 Steam 介绍](https://store.steampowered.com/app/1408610/Call_of_the_Wild_The_Angler/)、[《Fishing Planet》开发者 Steam 介绍](https://store.steampowered.com/app/380600/)。借鉴按钓法区分观察对象，不使用外部游戏素材；V 键与此处具体镜头参数是本项目自己的设计。
