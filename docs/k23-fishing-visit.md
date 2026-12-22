# 溪岸到湖心：第一人称钓鱼实机验收

![从溪岸抛竿、观察浮漂、顺应鱼的横冲，到北湖操纵实体渔轮](screenshots/k23-fishing-first-person/00_fishing_sequence.webp)

**同一条农场存档中的两种钓法。** 在小溪使用开局的芦苇手竿；在北湖从码头登船、实际划到可钓水域、停船，使用已解锁的柳木轮竿。这组截图来自同一次 Windows RTX 4060、Godot 4.7.2 Forward+ 运行的生产游戏主场景，不是概念图，也不是改版前后拼图。分图保留 1920×1080 原帧，WebP 无损压缩。

| 玩家能验证什么 | 对照截图 |
| --- | --- |
| 抛投先有甩竿动作，浮漂真正落水后出现散开的水环；静候时水环消退，鱼漂仍在 | [挥竿](screenshots/k23-fishing-first-person/01_creek_cast.webp) · [约 0.32 秒的触水](screenshots/k23-fishing-first-person/02_creek_contact.webp) · [静候](screenshots/k23-fishing-first-person/03_creek_wait.webp) |
| 普通观察与 V 看漂保持同一时刻、同一落点、同一镜头位置和朝向，只有视野收窄；微动时按左键不会直接中鱼，真咬口才给提竿窗口 | [普通视野](screenshots/k23-fishing-first-person/03_creek_wait.webp) · [V 看漂](screenshots/k23-fishing-first-person/04_creek_observe.webp) · [真实咬口](screenshots/k23-fishing-first-person/05_creek_bite.webp) |
| 溪鱼自然向左冲，鼠标向右带竿后，竿身弯曲并出现「拉回中 · 稳住竿」；符合条件的横移不强制收线 | [横向反牵](screenshots/k23-fishing-first-person/09_creek_counter.webp) |
| 柳木轮竿有实体线杯、摇柄和跟随扶手；下列为同一次船钓中按住左键、相隔 14 个模拟帧的两个姿态 | [开始收线](screenshots/k23-fishing-first-person/06_lake_crank.webp) · [摇柄继续转动](screenshots/k23-fishing-first-person/06b_lake_crank_turn.webp) |
| 自然遛鱼上岸后，在船上得到处置窗口。入仓或放流均由原有记录结算，重复点不增加鱼获 | [北湖的实钓结果](screenshots/k23-fishing-first-person/08_lake_result.webp) |

### 方法和边界

- 生产代码底版 `1d8188e`。独立存档，固定晴天、时刻、种子；测试把角色放到溪岸起点和码头，预先解锁第二支竿，不声称跑过整段农场路或自然解锁装备。视角与交互走主游戏处理器。不向系统发送鼠标操作、不碰玩家存档。
- 原生测试在独立的 Windows 桌面运行。抛竿通过正式 E 按下/松手；有焦点时按生产逻辑逐步蓄力，无焦点回归则只预置蓄力采样，再走同一抛竿判定和模拟步。等待、鱼种、张力、能量、横冲、上鱼结果均由游戏自然推进，不注入或提前跳到成功。
- 终版实机 **84/84**，无窗口完整钓程 **64/64**；另跑涉水边界回归 **62/62**。覆盖暂停不偷跑、不受错误横移影响、R 冷却不重复放线、取消不产生钓获、结果按钮防重复、隔离主存档重载保留记录、船归码头，包含扣除 HUD 区域的鼠标输入。
- 这次实机溪岸抛投实际落点距目标约 3.1 cm；按 V 后实测视野 46.06°，真正提竿后回到 65.99°。比较使用**投出后**的位置，不把蓄力指向误作浮漂的实际位置。
- 上述不是人工连续游玩评测，不推断平均帧率、所有显卡兼容性或所有鱼种平衡。该完整钓程的原生进程正常退出，退出日志未出现脚本或渲染错误。

在本项目根目录运行独立验收（目录必须为空，不要传自己的存档目录）：

```text
godot --headless --path . --script res://tests/k23_fishing_visit.gd -- --test --save-dir=<空目录的绝对路径>
```

加 `--k23-shots` 并以 Forward+、1920×1080 在独立桌面运行可得到原始 PNG。常规无窗口验证不必启动游戏窗口。
