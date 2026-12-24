# J11 Windows 渲染表面异常与窗口回归

用户实际 2026-12-24 08:05 的游戏日志存在一条 `meadow_footfalls` 脚本异常与 250 条相同 `Couldn't get Vulkan surface capabilities (VkResult error -1000000000)`；后者为底层图形窗口 surface lost，并非250种GDScript异常。该错误的发生原因不能从同一条回溯断定，也没有证据说脚步错误本身导致 Vulkan 表面丢失。

在 Windows RTX 4060 Laptop、Godot 4.7.2 的私有桌面，以真实主场景和正常输入 `F11×3往返`、`F8进入/恢复` 测试（原默认模式、透明小窗和分辨率恢复）：

| 渲染驱动 | 实际运行 | 验收 |
|---|---|---|
| Vulkan Forward+ | PID34276，正常exit0，无脚本/驱动错误 | 12/12 |
| Direct3D12 Forward+ | PID5520，正常exit0，无脚本/驱动错误 | 12/12 |

驾驶硬件/窗口系统的暂时失效未能在该隔离场景复现，不宣称已补丁修复 Vulkan 引擎内部；保留现有默认 Vulkan 及质量设置。若仍发生黑屏/闪窗/窗口 surface lost，可关闭游戏，利用原启动器启动同一个项目的 Direct3D12 Forward+ 窗口模式（不新建存档或安装副本），例如从项目目录 PowerShell 运行：

```powershell
& '.\启动桌面农场.cmd' --windowed --rendering-driver d3d12
```

D3D12 首次着色器编译比热缓存更慢；这是可验证的备用入口，不是强制降级至 Compatibility。F11仍可切换全屏。若两种驱动都出错，应保留新日志、核对显卡驱动与显示器状态，不忽略/过滤错误。

参考：[Godot ProjectSettings 渲染驱动](https://docs.godotengine.org/en/4.6/classes/class_projectsettings.html)、[Godot 命令行参数](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html)、[Khronos Vulkan 规范](https://registry.khronos.org/vulkan/specs/latest/html/vkspec.html)。测试脚本 `tests/j11_window_modes.gd` 使用隔离档与真实输入；未接触正式档。两个 PID 均自然退出，无前台切换。
