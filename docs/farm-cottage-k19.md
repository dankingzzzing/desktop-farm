# K19 · 农舍推门与三级步行室内

现有农舍模型只有外壳，绿色门后是整块石灰墙，室外玩家碰撞也把整栋房子当作实体。为了保留户外的行走、门廊、建筑搬迁和旧存档，本轮没有打穿旧模型。原门扇和铜把手按实物铰链向外转开；看见短门槛后，镜头进入独立的真实 3D 室内。原农场不会重载，建造、产量、时间和存档字段不变。

- **I 杉木小屋**：单间、床、桌灯，走到桌边按 E 开关灯。
- **II 暖灯农舍**：前方增加连通的有顶玄关，能走过门框、绕开长凳，不只换颜色。
- **III 晴窗农舍**：再增加后侧可进入的窗边工作厢；真实书桌读取当前施工和木石库存，不修改这些数值。

靠近农舍正门后按 E；屋内 WASD 移动、鼠标环顾、E 互动、Esc 返回。离开时回到当前农舍位置的门外安全落脚处，不回初始安装地。光照是当次访问表现，不是新的进度或存档。

## 来源

- [Stardew Valley 1.6 官方更新](https://www.stardewvalley.net/stardew-valley-1-6-update-full-changelog/)：参考房屋升级确实拓展不同用途的室内空间，以及房屋搬迁后仍能使用。
- [Farm Together 2 开发者页面](https://www.milkstonestudios.com/games/farm-together-2/)：把房屋作为可进去放松、布置和使用的小空间。不复制模型或机制。
- 单人床：[Quaternius · Bed Single](https://poly.pizza/m/ianC28eMOF)，CC0 1.0；[发布的原 GLB](https://static.poly.pizza/eac4fc76-244d-44ff-8848-ef0348379bf6.glb)，SHA-256 `7ffe6eaa695b1f3517c734eda4dc1bdb53dc38ab27a97be508ac8ee8b06e3952`。536 三角，原文件未改；游戏内适配底部、尺寸和占地。其余室内构件与铰链适配为本项目制作。

## 验收

`tests/farm_k19_cottage.gd` 从正式游戏场景进入，用新的隔离空档。真实输入包括 C、望向门把、E、室内 E 和 Esc；以生产移动规则核对走过新增房间、墙和家具阻挡、灯与施工簿、移动并重新载入的农舍、外部碰撞和存档不变。可在不切换 Windows 当前桌面的私有验证环境增加 `--cottage-photos` 获取实景。

## Windows 实景

| 位置 | 实拍 |
| --- | --- |
| 原农舍门扇与把手 | [合门](screenshots/farm-k19-01-door-closed.jpg) · [从正门推开](screenshots/farm-k19-02-door-opening.jpg) |
| I · 杉木小屋 | [床、地毯和暖灯](screenshots/farm-k19-03-cottage-I.jpg) · [亲手关灯后](screenshots/farm-k19-04-cottage-I-lamp-off.jpg) |
| II · 暖灯农舍 | [从新增门廊跨向主屋](screenshots/farm-k19-05-cottage-II-porch.jpg) |
| III · 晴窗农舍 | [走到窗边操作施工簿](screenshots/farm-k19-06-cottage-III-workroom.jpg) · [回到搬迁后的门外，面朝农场](screenshots/farm-k19-07-cottage-III-moved-door-return.jpg) |

Godot 4.7.2：无窗 56/56，既有第一人称回归 35/35；RTX 4060 Vulkan Forward+ 上正式入口 63/63。屋内只绘制室内，户外模拟仍继续；离开后恢复户外绘制。截图来自隔离存档上的实机，不是概念图。
