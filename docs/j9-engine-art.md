# J9 统一美术材质与环境照明

本页记录共享材质、湖面及技术约束。**美术是否放行另见独立审查，不以工程检查结果替代。**

- 延用 `scripts/art_direction.gd`、`world_builder.gd::_apply_sky` 的单日夜时钟和原天气权威。没有增加第二个太阳或将晨雾写入存档。材质工厂 `family_color(family,variant)`、`family_material(family,variant)` 采用锁定的 [Art Bible](j9-art-bible.md) 配色；暗/中/亮三种阶值、明确的金属度/粗糙度、真实透明玻璃，返回独有实例，批处理方可自行缓存。
- 原建筑的世界空间木纹/泥地/雨水材质保留；新结构按实际尺度选材，避免对所有资产无差别改色。默认 ACES 曝光 0.97→0.94，SSAO 0.85→0.91，阴影半影角度 0.9°→1.15°，泛光阈值不变，强度/泛光比例 0.26/0.035→0.20/0.024。温暖晨光、冷中性填光使用同一曲线，不把全场罩黄。
- 湖面原有恒相位与几何位移、钓鱼接触波、雨天风强、浅滩透明度保持。仅重新组织风浪纹的连续相位扰动、局部短浪的取样和色亮度。原因：J8 高处图片重复的长白纹主导构图，近处像画线。不是新物理水体或海洋模拟，原捕鱼/游泳机制保持。
- 两个纯工程测试已在隔离 Godot 验证：`j9_art_direction.gd` 131/131，`valley_sky.gd` 16/16，且正式调试档副本 J8 兼容测试35/35，原件散列与时间戳相同。湖面原生最终对照和整体性能见最终报告，不以开发中争用计时作为结果。

## 参考（只研究设计原则和工程文档，无 Steam 原资产提取）

- [Godot: Environment and post-processing](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html) — 环境光、色调映射、雾、局部后处理。
- [Tiny Glade 官方 Steam](https://store.steampowered.com/app/2198150/Tiny_Glade/) — 有层次的精巧田园建筑、自然衔接与庭院构图。
- [Farm Together 2 官方 Steam](https://store.steampowered.com/app/2418520/Farm_Together_2/) — 经营区布局优先、可辨识的农作和花园。
- [Gemporium 官方 Steam](https://store.steampowered.com/app/2836100/Gemporium/) — 治愈工位与经营节奏；该游戏是 2D，作为氛围参考而不是3D资产模板。