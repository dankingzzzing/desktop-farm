# R11 · 作物真的从田里收起来

原先收获只剩角色动作与入仓图标。成熟作物已经分进 `CropDetailNear/Far`，旧效果还只查田畦的直接子节点，因此启动了动效，却没有任何作物模型可播放。移动过的田地也不能只复用网格而丢掉父层位移。

本轮恢复手动收获的真实 3D 过渡。拔胡萝卜、卷心菜时保留整株轮廓，其他作物只抬起实际成熟果实，不把番茄桩、树干和田间害虫一起举走。动效从当时可见的细节级别与实际田畦坐标起步，复用原网格和材质，包括异色果实，不另外生成粒子版收获物。一次“收获本区”最多在镜头附近回放四畦，仓库仍按全部地块的实际数量入账。

## 观察参考

- [Lightyear Frontier · 1.0 Farming & Tool Improvements](https://lightyearfrontier.com/1-0-farming-tool-improvements-frontier-news/)：从可以看到作物脱离土壤的演示，取「先看见实际作物、再读入仓」的动作顺序，不复制玩法、模型或素材。
- [Farm Together 2 · Tractor and Tools](https://www.milkstonestudios.com/2024/03/enhance-your-farm-tractor-and-tools/)：批量农事需要短而明确的反馈；本项目保留原手收、农机和产量规则，不移植对方的操作。

## 验收

测试入口 `tests/farm_r11_harvest_review.gd`。测试从正式 `scenes/main.tscn` 启动，用隔离空档，检查第一人称按 C、瞄准、按 E 后触地收获，以及菜畦面板和整区收获。以胡萝卜、番茄、异色风铃花为三个对照，核对近远细节、田区位移、原材质、暂停和消失，与仓库数量和回执一致。额外验证不成熟/已空地块无法领取及收割机仍使用独立的自动事务；手动收获的存档时机没有改，也不从动效推断写盘。
