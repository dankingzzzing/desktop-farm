# 池塘里的乌龟：划水、滑行与晒背

这一轮只整理农舍旁原池塘。三只龟保留原寻路、作息、体型与栖息点；不增加鱼、奖励或玩家下水入口，不搬鸭屋、栈板和池塘边界。

## 这次改了什么

- **划水与步行分开。** 深水时壳顶跟随池塘水位，不跟着池底坡度。左右对角足先伸、推水、收回，再留一个短滑行拍；浅水时脚重新找真实池底，爬到晒石后四脚落稳。进入划水和退出使用不同深度门槛（34／24 厘米），避免卡在水线来回抖。
- **晒石不再是一道台阶。** 两块原晒石保留位置，周边斜肩收进原池床；可见石面与龟脚高度用同一个剖面，外缘埋到地形下面，水线附近的表面更深、粗糙度稍低。沿岸睡莲重新分组，池中央和鸭屋斜坡前保留可观察的水面。
- **尾迹跟着游动，不跟着镜头。** 尾迹只在真实移动且远离浅岸时出现，顺龟的朝向渐隐；停下或爬上石头就不再拖尾。鱼的路线没有改；鸭沿用原行动逻辑，用看得见的龟体高度核对接触，足够高时可以错层。

## 实机图

| 对照 | 看什么 |
| --- | --- |
| [池塘修前](screenshots/farm-turtle-pond-before.jpg) · [池塘修后](screenshots/farm-turtle-pond-01-overview.jpg) | 同相机，原先游姿贴底，修后能看见龟和池底投影分开；睡莲之间留出中央水面。 |
| [划水](screenshots/farm-turtle-pond-02-deep.jpg) · [收足滑行](screenshots/farm-turtle-pond-03-glide.jpg) | 同相机、同一只龟，伸开的前足与滑行时收紧的轮廓可比。 |
| [游近](screenshots/farm-turtle-pond-04-rock-approach.jpg) · [搭上斜肩](screenshots/farm-turtle-pond-05-rock-climb.jpg) · [晒背](screenshots/farm-turtle-pond-06-rock-bask.jpg) | 同相机的三格，观察水线、石面以及足端。 |
| [下雨时](screenshots/farm-turtle-pond-07-rain.jpg) · [岸上第一人称](screenshots/farm-turtle-pond-08-bank-first-person.jpg) | 雨天仍沿原路线离开晒石。走到岸边按 C，再把龟纳入视野，按 N 可记到溪谷写生。 |

截图来自 Windows RTX 的正式游戏场景，使用隔离测试存档。前后全景同相机；修后测试档额外养了一只鸭，用于验收真实接触。近景为实际角色在固定阶段取景，不是一段连续录像。自然状态迁移另用未强制摆姿的游戏时钟检查。

## 参考与回归

- 玩法参考：[《A Short Hike》开发者资料](https://www.ashorthike.com/press/index.html#features)的可停留岸边，[《Alba: A Wildlife Adventure》官网](https://www.albawildlife.com/)的观察和记录；动作参考 [Rivera 等人的淡水龟游动研究](https://pmc.ncbi.nlm.nih.gov/articles/PMC3052254/)。没有提取其他游戏的素材。
- 龟保留仓库既有的 `river_turtle.glb`，避免把公开 CC0 [陆龟模型](https://kernelcad.com/catalog/characters/turtle/)的陆行比例强套在水龟上；旧模型没有独立 CC0 授权记录。本轮新增的是动作及岸边材质，不导入外部模型。
- `tests/turtle_pond_review.gd` 校验实际池塘游动、坐底与陆脚、上石与退回、雨天、鸭的真实接触区，以及 C 键进入岸上第一人称。`tests/aquatic_sampling.gd` 复核鱼群和龟的既有行为；使用 `--test` 和明确的新空 `--save-dir`。实际拍摄另加 `--turtle-photos`，勿在玩家正使用的桌面直接启动渲染。
- 独立回归：无窗口 16/16，水生动物 2475/2475；实际 RTX 26/26。5,723 个完整游姿采样中，没有池底撑脚或足端穿地；实测身体单步最大高度变化约 2.14 厘米，晒背落脚基准高出石面约 8 毫米。验收不是帧率承诺。
