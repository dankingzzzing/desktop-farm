# 金穗会馆 · 电梯与怪诞职员

本轮是会馆导航和氛围改进。非人角色优先用有机剪影和岗位道具辨认，不用真人脸或机械骨架来呈现。模型、道具和岗位动作不参与赔率、结算或存档，也不替玩家下注。

![从入口向右看：东墙电梯井、门侧按键和引导吊牌](screenshots/casino_lift_location.jpg)

![第一人称演示：实体电梯、楼层面板及三层非人 NPC](screenshots/casino_staff_lift.jpg)

## 演示顺序

1. 从「经营手账 → 运货车库 → 开车去会馆」进门。朝前会看到吊牌「电梯 →」；往右前方走到贴东墙的电梯井。双扇门嵌在井道正面，1F／2F／3F 按钮在门右边的立柱上。每层位置一致。
2. 准星对着门旁的实体楼层键，再按 **E** 或左键。按钮写明当前层、可达或锁定。锁定时会打开选层面板说明条件；不会换楼或扣费。
3. 不瞄准按钮时，靠近按 **E** 直接打开选层面板。鼠标可点击整行，键盘可用 **1–3**，也可用方向键选中、**Enter** 确认、**Esc** 退出。本层和未解锁层不能提交；正式切换前仍重新核对实时资产。
4. 三层分开走访：观察一楼柜台/维修区、二楼牌桌/茶席、三楼轮盘与观星区。到桌前可以查规则，工作人员会响应靠桌互动；不必实际开一局。

## 模型、动作与参考

| 楼层 | 在岗角色 | 站位与动作 |
| --- | --- | --- |
| 1F | 骰桌荷官、收银员、维修工 | 骰杯、点筹码和修理工具；收银员站在抬高格栅后的窗口 |
| 2F | 牌桌荷官、茶侍、迎宾 | 牌面手势、水平托盘与迎宾登记簿 |
| 3F | 轮盘荷官、木驹赛务员、观星讲解员 | 准备轮盘、记录木驹赛况、在仪器台边看星图 |

- 先找作者公开分发且许可证明确的角色，不从 Steam 游戏提取任何模型。模型来源、许可证和适配说明见 [NPC 资源说明](../assets/casino_staff/CREDITS.md)。
- [Casino Simulator（Steam）](https://store.steampowered.com/app/2898270/Casino_Simulator/) 用作柜台、荷官及服务分工参考；[Card Shark（Steam）](https://store.steampowered.com/app/1371720/Card_Shark/) 用作桌面手势和道具辨识参考。不复制对方资产、角色或规则。
- [Botanicula（Steam）](https://store.steampowered.com/app/207690/Botanicula/) 提供不靠人形来设计角色的参考：用自然形态、剪影和动作区分住民，不复用角色造型或文件。
- 实体按钮的到站反馈参考 [U.S. Access Board 电梯按钮反馈 §407.4.7.1.4](https://www.access-board.gov/ada/chapter/ch04/)，只转译到游戏交互，不表示现实设施合规。

## 近景验收：三层都有人在做事

![三层人物、实体桌面和访客区域的 Windows 原生实拍](screenshots/casino_staff_review.jpg)

参照 [《Gamble With Your Friends》Steam 官方实机](https://store.steampowered.com/app/3892270/Gamble_With_Your_Friends/) 中桌边角色的站位：人员居两侧，桌面保留视线，玩家靠近柜台可以看到正在工作的手。原游画面只用于构图对照；未导入其模型或音频。

九位老职员分别有菌帽、绒翅、螺冠装束和对应工具。六个桌边岗位在本桌的实体回放运行时才抬手看桌，不根据输赢换动作。新增的六个驻场角色使用三件独立下载、记录来源的 CC0 模型：勤务员守在非主通路，折耳兔在前两层等候，赤狐在三楼窗边。现场还加入离手部道具越远越轻的账页、茶杯和纸张拟音。

Windows Vulkan 从门口实走三层 240.7 米、15 个原生镜位，人物与服饰通过开关网格的画面像素比对，所有 204 项通过；另补拍正面收银台。独立动作 66/66、音频 91/91、场景预算 86/86，通过隔离存档验证，未改正式档案。

## 免费素材筛选

| 素材库 | 适合会馆的用途 | 本轮处理 |
| --- | --- | --- |
| [Quaternius · Ultimate Monsters](https://quaternius.com/packs/ultimatemonsters.html)（CC0） | 带骨骼的非人角色，适合低多边形近景 | 采用 Bunny、Birb，按大厅眼高重定尺寸，只保留待机并打包为离线资源。逐件链接、源文件校验值见 [角色资源许可](../assets/casino_staff/CHARACTER_CREDITS.md)。 |
| [Quaternius · Fox](https://poly.pizza/m/Bc97C66HKi)（CC0） | 四足角色适合望夜景，不勉强当荷官 | 采用为三楼观景客；只保留安静待机。 |
| [Quaternius · Cute Animated Monsters](https://quaternius.com/packs/cutemonsters)（CC0） | 可备选功能角色；轮廓跨度较大 | 仅对照，未整包导入。 |
| [KayKit · Furniture Bits](https://kaylousberg.itch.io/furniture-bits) 和 [Board Game Bits](https://kaylousberg.itch.io/board-game-bits)（免费版 CC0） | 长凳、休息区配饰和静态桌游道具 | 保留为后续候选。实际复核了 Furniture Bits 原仓库包内 CC0 许可、桌灯 glTF、BIN 和贴图；未替换六桌实体道具。 |

公开浏览不等于可再分发。店页标为免费但授权含糊、只有预览图、或与既有剪影不契合的素材不入库；不下载来源不明的脚本或提取 Steam 游戏包。

## 自测

用原项目启动器运行 `res://tests/casino_staff_lift.gd`，参数是 `-- --test --save-dir=<新建空区>`；图形模式再加 `--shots`。测试档会为锁定和已解锁状态填入固定的模拟资产，不读取或改写正式存档。

Windows · RTX 4060 · Godot 4.7.2 Vulkan 验收：113/113，穿过新门洞后第一人称实际行走 144.8 米，九个镜位截图。每层均检查实体井道接东墙、楼层按钮物理瞄准、限额门槛、鼠标选层、键盘返回、非人网格和触须道具动作。原场景 85/85、到访 62/62 无窗口回归通过。
