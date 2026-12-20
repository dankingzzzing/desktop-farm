# R13 · 北湖低视角水纹

本轮只改北湖水面的表现：天气改变风纹强度，不让已运行很久的风纹换一条相位；贴水游泳时，近处仍看得见短纹，远处看宽浪而不让极细高光挤成闪线。原溪床、湖床、码头、鱼群、游泳边界和蜻蜓接触使用的 `lake_swell` 均未修改。

## 为什么是这两处

- 原先雨天把 `wind_strength` 从 1.0 调为 1.4，长风纹同时用「已运行秒数 × 当前速度」。时间较长时，切换天气会移动一个已有的波纹，而不只是改变它的清晰度。现在用原晴天速度推进连续相位，晴雨仍分别改变纹路强度和法线表现。
- 贴水视角下，远处一个像素会盖住更大范围的湖面。短纹和密集高光按投影尺度与掠视角衰减；宽的风纹和基础湖面起伏保留。滤波器对连续相位求导而不是对 `sin(相位)` 求导，避免恰在波峰梯度瞬间接近零、却错误保留过细亮纹。此处只改片元表现，不改实际水面高度。

## 生产镜头验收

实际按 C 并通过游戏行走控制从 B 岸进入游泳。固定镜头在水面上方 **0.27 m**（FOV 63°），画面均从 Godot Forward+ 的同一场景取出。为了单独对比风纹，晴／雨只切换正式水材质从游戏收到的 **1.0／1.4** 风量：同一照明、隐藏 HUD 和随机落雨颗粒。图中的「雨档」是受控水面状态，不是完整雨景预告。

![同一真实游泳镜头的旧版、只改相位和终版，晴雨对照](screenshots/lake-r13-phase.jpg)

- 基线着色器取自 `5b01b92`；第二列用内存着色器只换一个相位速度项；第三列用项目自己的终版。三列共用同一片湖水、机位、材质纹理和时刻 **611.30 s**。
- 解析模型：旧公式在这个时刻切雨，最短相位差 **2.75427 rad**；新公式是 **0 rad**，正常 60 FPS 相邻帧仍前进约 **0.00883 rad**。这不是对物理水面位移的量测。
- 实帧水面中央区：同晴同相位负对照平均亮度差 **0.000368**；同雨只换相位时为 **0.012089**，**18.0%** 的采样点变化超过 0.018。同雨只修相位→终版的局部亮度二阶差：近场 **0.002126 → 0.002066**、远场 **0.015638 → 0.016444**。这里抽样两个固定屏幕区域，近场略降、远场这个小区域略升，不能据此声称远处每一带的亮度变化都降低，也不把它当作抗闪烁通过阈值。图像差值只是帧缓冲中可见变化的证据，不是浪速、物理高度或全场性能指标。

![相同雨档中三张连续实机帧](screenshots/lake-r13-motion.jpg)

终版在 611.30、611.58、611.86 秒继续流动，相邻帧中央水域平均亮度差为 **0.008848／0.009567**。

![以游戏实际控制走到码头旁和浅溪后的两个机位](screenshots/lake-r13-shores.jpg)

从北湖原 B 岸可走到浅水和浮水；另从 C 岸真实走进原溪水，观察上游。溪材质在测试前后都是独立原对象，不替换、不借改湖产生新的溪流承诺。

## 测试与依据

- `tests/farm_r13_water_lens.gd`：无窗口 **8/8**，Windows RTX 4060 私有 Vulkan 桌面 **33/33**。可选 `--r13-shots` 出图，默认不抓帧；场景必须用新的绝对临时存档。可选历史对照目录含 `lake-before.gdshader` 和 `lake-phase-only.gdshader`，后者必须与原版仅相位表达式不同。不会覆盖生产着色器、打开前台窗口或使用正式存档。
- [《A Short Hike》开发者 Steam 页](https://store.steampowered.com/app/1055540/A_Short_Hike/)参照可达岸线；[USGS 的溪流浅滩和静潭](https://pubs.usgs.gov/circ/1437/cir1437.pdf#page=26)参照二者不同的流动；[CIGLR 的湖上风程观察](https://ciglr.seas.umich.edu/listening-storm-waves-beneath-lake-ontario-blog-7/)支持开阔水面上的较长风纹。均未复制商业游戏模型、纹理或着色器。
- 表现层技术参照 [Valve 的《Water Flow in Portal 2》](https://cdn.fastly.steamstatic.com/apps/valve/2010/siggraph2010_vlachos_waterflow.pdf) 对流纹脉跳与纹理重复的区分，以及 [Mark Finch 的 Effective Water Simulation from Physical Models](https://developer.nvidia.com/gpugems/gpugems/part-i-natural-effects/chapter-1-effective-water-simulation-physical-models) 对几何起伏与纹理波纹分层的建议。
- 渲染范围：本轮证据只覆盖桌面 Forward+；旧溪面深度重建沿用 Vulkan 的 NDC。OpenGL Compatibility 的深度计算要按 [Godot 深度纹理文档](https://docs.godotengine.org/en/stable/tutorials/shaders/advanced_postprocessing.html#depth-texture) 分支处理，不能从本次验收推断跨渲染器兼容。
