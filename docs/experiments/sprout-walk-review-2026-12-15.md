# 芽芽漫步：从小路走进农场

## 设计取舍

俯视和第三人称负责看清经营全局；第一人称负责让人愿意停下来。步行实地模式按 **C** 切换，默认视角不变。不让相机随着步子上下摆，也不为了表现拔菜而强制扭转镜头。遇到需要鼠标的面板或专用镜头，应退出漫步，以免继续夺取鼠标。

第一人称以准星旁的提示为准；以真实的经营操作作为动作反馈的起点。右键可指定摸摸，即使它正有牛奶等产出，仍不会误收。漫步时隐藏无法点击的工具栏，只保留时刻、库存、必要提示和提示字幕。第三人称看芽芽转身或伸手，第一人称只让袖口和手套短暂进入下缘，避免盖住目标。没有额外掉落，也不会因为切换视角而扣材料。

晴天靠清透的远景分层，暮色让天际暖色牵引视线，夜晚留给星星和窗灯。雨天不增加屏幕雨滴覆盖层，而把眼前过近的粗雨线柔化；原有收音、屋檐落水和水面涟漪照常工作。

## 手动试玩路线

1. 从营地或农舍门口开走。默认保持实地第三人称，按 C 后抬头看天，再沿小路前进。
2. 看向近处栅栏门后互动。关门时不能隔着栅栏采收被挡住的作物；打开栅栏，看准相邻两畦中的一畦再收，动作应落在选中的那一畦。
3. 和可接近的小动物互动。留意芽芽或下缘手套的反馈，再按 C 或 Esc 切回原镜头确认动作不抢视角。
4. 切换桌面陪伴、打开管理界面或切出程序时，原有窗口和鼠标操作仍应可用。骑乘、工坊和远征沿用各自的视角。初版钓鱼和划船也使用专用全景；此后已增加第一人称，见[新版水上视角与操作](farm-on-foot-and-afloat-2026-12-16.md)。

## 验证方式

- `tests/first_person_walk.gd`：真实农场主场景与按键入口，覆盖门、相邻作物、动物、镜头与输入。夹具包含隔栏负例，以及提示没更新时把视线移向另一畦的负例。
- `tests/field_gestures.gd` 与 `tests/animal_attention.gd`：区分推门、播种、浇水、双手收获和摸摸；对照 30、60、120 Hz，并检查动物只做短时反应，不改变行走或常规动作。
- `tests/valley_sky.gd`：比较时段、天气与剧情状态；另在 Windows Godot 4.7.2 Vulkan 渲染查看拂晓、暮色、雨天与星空。截图不代表长时间实玩舒适度。


## 实现参考

- [Godot 捕获鼠标时的 screen_relative](https://docs.godotengine.org/en/stable/classes/class_inputeventmousemotion.html#class-inputeventmousemotion-property-screen-relative)
- [Godot 天空着色器](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/sky_shader.html)
- [Xbox 游戏辅助功能指南：运动与视觉干扰](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/117)
