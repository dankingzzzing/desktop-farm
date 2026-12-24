# J11 实际运行错误专项：脚步材质与 Vulkan 日志

## 确认原因
- J10 实玩日志（Godot 4.7.2、RTX4060 Laptop、Vulkan Forward+）明确记录 `meadow_footfalls.gd:92` 的脚本错误：字典无 `cobble` 键。
- 院路可铺设 stone、bluestone、cobble、brick、timber；`surface()` 正确提供对应存档与地面材质 ID，脚步音色库却只有 grass、dirt、timber、stone、brick、wet。原代码直接查音色字典，踩新路面时中断 tick。不能把道路材质存档降级为 stone。
- 修复：bluestone、cobble 复用既有 stone 脚步音色；未知临时材质回退既有 dirt，音色数组缺失时安全结束 tick。仍保留原 ID、铺设价格、地面识别优先级、音量、静音及原有音色。

## 实际运行回归
| 测试 | 结果 | 可核验运行日志 |
|---|---|---|
| 修复前：真实铺9格鹅卵石，C 进入第一人称，Space 跳跃落地 | 5/6，exit 1，精确复现脚本错误 | footfall-baseline2/engine.log |
| 修复后：真实铺5种合法材质，实际跳跃落地、移动与已存在脚步音色播放检查；未知材质、新存档重载 | 31/31，exit 0 | footfall-fixed-all/engine.log |
| 原有脚步、踩湿地、水坑、静音、碰撞、走跑、桌面模式、钓鱼、划船和原有铺路事务全套检查（原测试不改） | 36/36，exit 0 | footfall-original-regression/engine.log |

均在独立工作树和空的专用测试存档内运行真实 Godot 场景，实际脚本输入 C、Space，并逐帧推进角色移动；非手工直接调用单独音色选择函数。头部不显示窗口，未修改正式存档。音频回归只复用已有音色，不新增音频资产。独立脚步回归脚本：tests/j11_footfall_surfaces.gd。

控制台/游戏 PID：负控 8564/15200、修复后 22080/16416、原脚步 30424/20056，均自然退出。

## 旧铺路 UI 试验的独立结论
- 原封不动的 tests/yard_paving_types.gd：39/48，exit 1；console PID13652 / Godot PID10228，均自然退出（footfall-yard-regression/engine.log）。九项失败涉及铺设格数、计价、路口、退款和旋转复用，不是脚步脚本错误。
- 源码核对：yard_editor.gd:35 当前 road_width=2，即两格 1.5m，而该旧试验不明确选宽度，直接期待三条单格宽道路共15格、支出50金币。
- 在证据目录的临时副本只增加触发实际 RoadWidth1 按钮并检查 road_width=1（0.75m），全部旧断言保持不变：48/48，exit 0；console PID12980 / Godot PID28532，均自然退出（footfall-yard-width1/engine.log 与 explicit_width.gd）。保留原始39/48结果，不把临时校准后的48/48当作原测试无更改通过。此次不改默认路宽，不更改原测试。

## 必须区分的另一类错误
日志另有 250 次 Vulkan swap_chain_resize 无法取得 surface capabilities，VkResult=-1000000000。按 [Khronos Vulkan 规范](https://registry.khronos.org/vulkan/specs/latest/html/vkspec.html)，该数值是 VK_ERROR_SURFACE_LOST_KHR（呈现表面已丢失/不可用），不是独立的 GDScript 字典错误，也不是单凭该日志即可确认的建筑闪烁原因。可能关联窗口或显卡/显示驱动状态；仅凭该日志不能确认根因。Windows Godot 可通过官方 [ProjectSettings 文档](https://docs.godotengine.org/en/4.6/classes/class_projectsettings.html) 所述的 D3D12 渲染驱动单独验证对照；替代后端验证不能等同于原 Vulkan 表面丢失已修复。此次脚步修复既不隐藏 GPU 错误，也不改变项目渲染后端。
