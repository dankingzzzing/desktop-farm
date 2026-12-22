# J8.3｜雨跨过工坊街，也落到湖的另一岸

天气仍由存档中的 `Farm.weather` 决定。没有重置角色、作物或经济数据，也没有另建一套天气模拟。下面所有图片来自实际 Godot 主场景，不是概念图、Blender 渲染或屏幕特效合成。

![降雨中的工坊街：远处有雨幕、近处有斜雨，路上逐步积水](screenshots/j8-global/weather/storm-street.webp)

## 找到的问题

原来的 2,600 个粒子从固定世界坐标 `(-3,12.2,-7)` 周围出生，发射面的南端到 z=14.5，物流车已经在 z=21.58。把粒子移到摄像机还不够：顶部碰撞图不区分地面、屋顶和植被展示网格，雨会过早消失。原版在面向外侧的东、西边界，三分区雨开/关的像素差 **均为零**。在同一东侧视点对照旧图层规则与临时关闭碰撞，后者才恢复雨滴。最终方案**保留碰撞**，只把真正承雨的几何送入高度图，不是删除碰撞让雨穿屋。

## 实际改了什么

- **雨从哪里来**：三个世界空间分层由活动 Viewport 的 Camera3D 驱动，随第一人称、自由观察和 F8 镜头变化；按相机高度和视线前移中、远区，按 ±55° 风向把出生面放在上风方。近/中/远各用 1,450 / 2,160 / 1,700 滴，有重叠的距离衰减和包含最大寿命漂移的 AABB，不在屏幕蒙板上画斜线。保留已有远景天气雾及云层明暗过渡。
- **雨落在哪里**：132 × 118 m、1024 分辨率的静态碰撞图涵盖可玩地块。将地面、水面、适用建筑和屋顶加入独立承雨层；不将整片树叶卡或草片误用作防水棚。近雨实际碰撞才发地面水花。切换气候、重新建造工坊、移动已登记屋檐时才重取高度；不是每帧重绘。
- **路面**：保留泥路、草地随雨湿润后缓慢变干的旧曲线。玩家实际铺设的石板、青石、鹅卵石会变深，并在不规则低洼处表现更低粗糙度；木板以吸水变暗为主。两工坊门外和货运道另有三块贴地水洼；旧水洼的反射纹理范围以外使用天空色反射和局部雨滴波纹，不拉伸最后一行旧纹理冒充新地区倒影。不是全地图流体模拟。
- **屋顶和檐口**：既有可切换屋顶 Shader 接入天气；珠宝工坊和铸剑工坊的实际屋面材质随雨改变粗糙度，晾干后回到原值。新增两工坊的滴水线取自当前模型瓦面最外顶点，并变换到建筑坐标；不会从固定的旧建筑坐标滴水。大型单坡棚仅在低侧排水，铸剑工坊区分主坡与门廊前缘。装饰梁、宝石和室内家具不会被一并抛亮。并非每一件庭院摆设都有独立排水管。
- **桌面模式**：正交相机仍用同一天气。场景深度为空的桌面背景不显示雨线和碰撞水花，岛外三片新增水洼随外景隐藏。F8 返回后恢复；不改变桌面存档。
- **游戏行为**：保留原作物雨天补水、灌溉雨天跳过、动物避雨、农场蜂群的天气节奏。庭院既有访客在雨天营业时有专属一句对白，不动订单、奖励和库存；不虚称面板商人具有新增的 3D 避雨寻路。

## 同机位逐项验收

以下对照使用相同视点、姿态、风向、原有光照及 1120×700 窗口。方法：在同一运行中只暂时隐藏三层可见雨，**天气、雾、地表湿度、摄像机不变**；对画面左、中、右分别测亮度差。相邻两张无条纹图测动画噪声。升级版每区必须 > 背景噪声 + 0.000014。不是拿两张不同天气/不同曝光照片比较。

| 眼位 | 旧版原图 | 升级版原图 | 同次 GPU 中位，旧 → 新 |
|---|---|---|---:|
| 工坊街，z=24.6，风 +40° | [旧](screenshots/j8-global/weather/street-before.webp) | [新](screenshots/j8-global/weather/street-after.webp) | 4.545 → 4.542 ms |
| 北湖，z=−45.7，风 −55° | [旧](screenshots/j8-global/weather/lake-before.webp) | [新](screenshots/j8-global/weather/lake-after.webp) | 4.547 → 4.464 ms |
| 东缘，向东，风 +55° | [旧](screenshots/j8-global/weather/east-before.webp) | [新](screenshots/j8-global/weather/east-after.webp) | 0.965 → 1.019 ms |
| 西缘，向西，风 −35° | [旧](screenshots/j8-global/weather/west-before.webp) | [新](screenshots/j8-global/weather/west-after.webp) | 1.245 → 1.295 ms |
| 高 31 m 俯视，风 0° | [旧](screenshots/j8-global/weather/high-before.webp) | [新](screenshots/j8-global/weather/high-after.webp) | 4.505 → 4.773 ms |

[自然雨云明暗下的东侧实景](screenshots/j8-global/weather/storm-east.webp) · [F8 透明岛屿原始游戏帧](screenshots/j8-global/weather/rain-desktop.webp) · [基线完整测量](screenshots/j8-global/weather/wx-baseline.json) · [升级版测量](screenshots/j8-global/weather/wx-field04.json) · [独立复测](screenshots/j8-global/weather/wx-independent.json)

Godot 4.7.2 / Forward+ / RTX 4060 Laptop；隔离的本地存档和私有桌面。主验证 PID 2772，自然退出，**51/51**，控制台无脚本或 Shader 报错；覆盖 5 机位×3 分区、打开和离开 F8、屋檐来源与屋面变湿/恢复、暂停、干燥。以 15 帧中位数比较同机同场景的 **GPU 渲染时间**；不把它称为系统整帧耗时或所有设备上锁 60 fps。最大观测差约 +0.27ms。雾本身没有算进可见雨滴信号。

独立原生复跑同一套测试 **51/51**，PID 20588，零警告、零报错。另有一项材质验收：在隔离存档中按实价购买三种路面各三格，固定光照、机位并隐藏空中雨线，分别在完全干燥和完全湿润时拍摄同一瓦面和同一铺装。随后实际保存、重载，逐格核对材质与余额。窗口验收 **19/19**（PID 20516，正常退出），无窗口逻辑预验 15/15。没有把测试钱款或样例存档带回正式游戏。

| 材料近景 | 干 | 湿 |
|---|---|---|
| 工坊的实际屋面 | [原始帧](screenshots/j8-global/weather/roof-dry.webp) | [原始帧](screenshots/j8-global/weather/roof-wet.webp) |
| 石板 / 青石 / 鹅卵石 | [原始帧](screenshots/j8-global/weather/pavers-dry.webp) | [原始帧](screenshots/j8-global/weather/pavers-wet.webp) |

## 复核入口

- 生产：`scripts/weather_effects.gd`、`scripts/j8_rain_field.gd`、`scripts/roof_drips.gd`、`scripts/j8_workshop_runoff.gd`；材质参数为 `farm_surface_weather` 和 `farm_weather_compact`，不是存档字段。
- 测试：`tests/j8_weather_native.gd`，需要 **全新空目录**，按 `Godot --path <隔离项目> --script res://tests/j8_weather_native.gd -- --test --j8-weather-upgraded --save-dir=<空目录绝对路径>` 启动。加 `--wx-surfaces` 是额外的实际铺路/材料/存读档验收。`--headless` 仅作逻辑预验，不能代替上面的实机截图。
- 引擎依据：[GPUParticles3D 的可见范围和碰撞范围](https://docs.godotengine.org/en/stable/classes/class_gpuparticles3d.html)、[高度场碰撞与更新方式](https://docs.godotengine.org/en/stable/classes/class_gpuparticlescollisionheightfield3d.html)。高度场只保留同一竖线的最高层，不宣称重建了所有洞口或多层室内流体；风吹向雨棚开口的斜雨也不是建筑漏雨模拟。
