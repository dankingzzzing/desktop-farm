# 两位新的会馆常客与小职员

两件角色均为 **Quaternius** 的 [Ultimate Monsters](https://quaternius.com/packs/ultimatemonsters.html) 中的免费模型。作者在[整包发布页](https://poly.pizza/bundle/x-5oyGWAmOB6)和下表的单模型发布页均声明 **[CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)**。作者允许包括商业发行在内的使用与改编。此处自愿保留来源；不表示原作者参与或认可本游戏。未从 Steam 游戏提取模型、动画或纹理。

| 项目内资源 | 作者发布页 / 可复查的原始 GLB | 原始模型 |
| --- | --- | --- |
| `velvet_bunny.tscn`（折耳萝卜兔） | [Bunny](https://poly.pizza/m/irZjWFARyl) · [GLB](https://static.poly.pizza/084b5ebe-c3eb-4e64-9b17-06e2d1e3da5d.glb) | 538,360 字节；8,284 三角面；原始 SHA-256：`4a71eb8a80a573560fd93b39cd3c547c978d54ddd288b63000667df757dd50a2` |
| `birb.tscn`（尖耳鸭嘴小职员） | [Birb](https://poly.pizza/m/gZ2ExU9OAB) · [GLB](https://static.poly.pizza/05dac745-bdd0-4169-9e64-f497ca21f69a.glb) | 170,792 字节；3,164 三角面；原始 SHA-256：`63719ca3ebae056716b7e5380d4294b3a3dcc39f6a4f54dc3e5d1af962c3ca1f` |

**适配。** 保留作者网格、原色、骨骼及循环待机；将原材质 0.4 金属度归零，毛羽采用柔和漫反射，眼睛与喙分别保留不同光泽；去掉所有攻击、受击、死亡及其他非待机动画，只在模型实际入树时自动播放 `Idle`。萝卜与叶子以握持点为中心缩短，避免穿地。两件角色都在脚底定原点，面朝本地 +Z；按站姿蒙皮实际顶点计算，兔高 1.18 m，鸭嘴小职员高 0.86 m。Godot 原生 `.scn` 内嵌依赖，外层 `.tscn` 供场景布置，不要求运行时联网、安装编辑器或预生成导入缓存。楼层布置及岗位装饰为本项目创作。

## 观星厅的赤狐来客

**Quaternius · Fox**，出自作者的 [Ultimate Animated Animal Pack](https://quaternius.com/packs/ultimateanimatedanimals.html)。[单模型发布页](https://poly.pizza/m/Bc97C66HKi)标注 [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)，[作者发布页引用的原始 GLB](https://static.poly.pizza/e18e86df-1692-48d8-ac6e-1e25ab4ad574.glb)为 960,228 字节、1,848 三角面，SHA-256 为 `9917771e1414c46557b011cbaaee6de82a827605008227a364c3862f0be62ddc`。项目中的 `window_fox.tscn` 按实际蒙皮姿态适配为脚底 Y=0、面朝本地 +Z、耳尖高 0.76 m；仅保留自然循环待机，毛发改成哑光，保留眼睛的柔和光泽。原生场景内嵌骨骼、模型和材质，不含脚本、灯光或碰撞。